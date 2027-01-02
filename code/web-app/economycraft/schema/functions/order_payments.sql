-- Order payments: placing an order and refunding a cancelled one.
--
-- Run the whole file in the Supabase SQL editor. It is safe to run again.
--
-- Money rules:
--   payment    = what the seller receives, before tax.
--   sales_tax  = payment x the seller's colony's tax rate. Goes to that
--                colony's owner.
--   tariff_tax = payment x the tariff the buyer's colony has placed on the
--                seller's colony. Goes to the buyer's colony's owner.
--   The buyer pays all three. If a colony has no owner, its share is deleted.
--
--   Sell listing: the listing price is the payment, and taxes are added on top.
--   Buy listing:  the listing price is all the buyer pays, and taxes come out
--                 of it before the seller is paid.
--
--   The market dialogs show the same sums before the order is placed, so keep
--   lib/classes/order_price_breakdown.dart in step with this file.

begin;

-- ── Columns ─────────────────────────────────────────────────────────────────
-- The colonies and item are copied onto the order, so its history stays right
-- when a player changes colony or a listing is deleted.

alter table public.orders
  add column if not exists seller_company_id bigint
    references public.companies (id) on delete set null,
  add column if not exists buyer_company_id bigint
    references public.companies (id) on delete set null,
  add column if not exists market_item_id smallint
    references public.valid_market_items (id) on delete set null;

create index if not exists orders_seller_company_idx
  on public.orders (seller_company_id, completed_at);
create index if not exists orders_buyer_company_idx
  on public.orders (buyer_company_id, completed_at);

-- An earlier draft filled these columns with a trigger. process_order now does.
drop trigger if exists orders_set_trade_details on public.orders;
drop function if exists public.set_order_trade_details();

-- ── Place an order ──────────────────────────────────────────────────────────
-- Handles both kinds of listing. The caller is the buyer on a sell listing and
-- the seller on a buy listing; the listing's owner is the other side.
--
-- Everything happens in one transaction: any error undoes all of it.
--
-- p_actor_id is only for the cron jobs (service role), to act for an AI
-- player. Players are always identified by their login.
--
-- p_expected_price is the price of one item the player was shown. If the
-- listing has a different price by now, nothing is ordered. Left out, the price
-- is not checked.
--
-- Errors the app has its own message for carry a reason in their hint. Keep
-- these in step with lib/classes/order_placement_result.dart:
--   own_listing, listing_removed, price_changed, not_enough_left,
--   insufficient_funds, not_enough_items
--
-- Returns the new order's id.

-- The version without p_expected_price. Keeping both would make calls ambiguous.
drop function if exists public.process_order(bigint, bigint, smallint);

create or replace function public.process_order(
  p_product_id bigint,
  p_quantity bigint,
  p_actor_id smallint default null,
  p_expected_price double precision default null
)
returns bigint
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_actor_id smallint;
  v_product public.products%rowtype;
  v_buyer_id smallint;
  v_seller_id smallint;
  v_buyer_company_id bigint;
  v_seller_company_id bigint;
  v_buyer_owner_id smallint;
  v_seller_owner_id smallint;
  v_buyer_money double precision;
  v_unsold bigint;
  v_tax_rate numeric := 0;
  v_tariff_rate numeric := 0;
  v_listing_total numeric;
  v_payment numeric;
  v_sales_tax numeric;
  v_tariff_tax numeric;
  v_order_id bigint;
begin
  if p_quantity is null or p_quantity <= 0 then
    raise exception 'Quantity must be at least 1';
  end if;

  -- Who is placing the order
  if auth.jwt() ->> 'role' = 'service_role' then
    v_actor_id := p_actor_id;
  else
    select u.id into v_actor_id
    from public.users u
    where u.user_id = auth.uid();

    if p_actor_id is not null and p_actor_id is distinct from v_actor_id then
      raise exception 'You can only place orders for yourself';
    end if;
  end if;
  if v_actor_id is null then
    raise exception 'No player found for this order';
  end if;

  -- Lock the listing so two orders can't take the same stock
  select * into v_product
  from public.products p
  where p.id = p_product_id
  for update;

  if not found then
    raise exception 'Listing % does not exist', p_product_id
      using hint = 'listing_removed';
  end if;
  if v_product.user_id is null then
    raise exception 'Listing % has no owner', p_product_id;
  end if;
  if v_product.user_id = v_actor_id then
    raise exception 'You cannot order from your own listing'
      using hint = 'own_listing';
  end if;
  if p_expected_price is not null
    and v_product.price is distinct from p_expected_price
  then
    raise exception 'The price of listing % is now %',
      p_product_id, v_product.price
      using hint = 'price_changed';
  end if;
  if v_product.quantity < p_quantity then
    raise exception 'Only % left on this listing', v_product.quantity
      using hint = 'not_enough_left';
  end if;
  if v_product.price < 0 or v_product.price = 'NaN'::double precision then
    raise exception 'Listing % has an invalid price', p_product_id;
  end if;

  if coalesce(v_product.is_sell, false) then
    v_buyer_id := v_actor_id;
    v_seller_id := v_product.user_id;
  else
    v_buyer_id := v_product.user_id;
    v_seller_id := v_actor_id;
  end if;

  -- Lock both players, always in id order so two orders can't deadlock here
  perform 1
  from public.users u
  where u.id in (v_buyer_id, v_seller_id)
  order by u.id
  for update;

  -- Items stay in the seller's inventory until they are delivered, so a player
  -- selling to a buy listing can't sell them again. The lock above makes their
  -- other sales wait for this one. One query, so that a delivery finishing
  -- meanwhile is either counted in both sums or in neither. Bots are not
  -- checked.
  if not coalesce(v_product.is_sell, false)
    and (auth.jwt() ->> 'role') is distinct from 'service_role'
  then
    select
      coalesce((
        select sum(i.quantity)
        from public.inventory i
        where i.user_id = v_seller_id
          and i.market_item_id = v_product.market_item_id
      ), 0)
      - coalesce((
        select sum(o.quantity)
        from public.orders o
        where o.seller_id = v_seller_id
          and o.market_item_id = v_product.market_item_id
          and not o.complete
          and not coalesce(o.received, false)
      ), 0)
    into v_unsold;

    if v_unsold < p_quantity then
      raise exception 'The seller only has % of this item left to sell',
        greatest(v_unsold, 0)
        using hint = 'not_enough_items';
    end if;
  end if;

  select u.linked_colony, coalesce(u.money, 0)
  into v_buyer_company_id, v_buyer_money
  from public.users u
  where u.id = v_buyer_id;

  select u.linked_colony into v_seller_company_id
  from public.users u
  where u.id = v_seller_id;

  -- Rates and who collects them. No colony means no rate.
  select c.user_id, coalesce(c.tax_rate, 0)
  into v_seller_owner_id, v_tax_rate
  from public.companies c
  where c.id = v_seller_company_id;

  select c.user_id into v_buyer_owner_id
  from public.companies c
  where c.id = v_buyer_company_id;

  select t.rate into v_tariff_rate
  from public.tariffs t
  where t.company_id = v_buyer_company_id
    and t.target_company_id = v_seller_company_id;

  v_tax_rate := coalesce(v_tax_rate, 0);
  v_tariff_rate := coalesce(v_tariff_rate, 0);

  -- Both rates apply to the payment, the price before tax. Whole cents only.
  v_listing_total := round(v_product.price::numeric * p_quantity, 2);
  if coalesce(v_product.is_sell, false) then
    v_payment := v_listing_total;
    v_sales_tax := round(v_payment * v_tax_rate, 2);
    v_tariff_tax := round(v_payment * v_tariff_rate, 2);
  else
    -- payment + taxes = listing total, so payment = total / (1 + both rates).
    -- Taxes round down, and the seller gets everything that is left.
    v_sales_tax := trunc(
      v_listing_total * v_tax_rate / (1 + v_tax_rate + v_tariff_rate), 2
    );
    v_tariff_tax := trunc(
      v_listing_total * v_tariff_rate / (1 + v_tax_rate + v_tariff_rate), 2
    );
    v_payment := v_listing_total - v_sales_tax - v_tariff_tax;
  end if;

  if v_buyer_money < v_payment + v_sales_tax + v_tariff_tax then
    raise exception 'The buyer cannot afford this order (% needed)',
      v_payment + v_sales_tax + v_tariff_tax
      using hint = 'insufficient_funds';
  end if;

  -- Move the money. Separate updates, because one player can have several
  -- roles (for example a seller who owns their colony).
  update public.users
  set money = coalesce(money, 0) - (v_payment + v_sales_tax + v_tariff_tax)
  where id = v_buyer_id;

  update public.users
  set money = coalesce(money, 0) + v_payment
  where id = v_seller_id;

  if v_sales_tax > 0 then
    update public.users
    set money = coalesce(money, 0) + v_sales_tax
    where id = v_seller_owner_id;
  end if;

  if v_tariff_tax > 0 then
    update public.users
    set money = coalesce(money, 0) + v_tariff_tax
    where id = v_buyer_owner_id;
  end if;

  update public.products
  set quantity = quantity - p_quantity
  where id = p_product_id;

  insert into public.orders (
    product_id, quantity, payment, sales_tax, tariff_tax,
    user_id, seller_id, buyer_company_id, seller_company_id, market_item_id
  )
  values (
    p_product_id, p_quantity, v_payment, v_sales_tax, v_tariff_tax,
    v_buyer_id, v_seller_id, v_buyer_company_id, v_seller_company_id,
    v_product.market_item_id
  )
  returning id into v_order_id;

  -- Feeds the market's price chart: the price of one item, before tax
  if v_product.market_item_id is not null then
    insert into public.market_item_price_history (market_item_id, sold_price)
    values (v_product.market_item_id, v_payment / p_quantity);
  end if;

  return v_order_id;
end;
$$;

-- ── Cancel and refund an order ──────────────────────────────────────────────
-- Reverses process_order: refunds the buyer in full, takes the money back from
-- the seller and colony owners, restocks the listing and deletes the order.
-- The sale stays in market_item_price_history, which doesn't record the order.
--
-- The buyer, the seller or an admin can cancel, until the order is delivered.
-- The refund always goes through, so a seller or owner who already spent the
-- money ends up with a negative balance.

create or replace function public.refund_order(p_order_id bigint)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_caller_id smallint;
  v_caller_is_admin boolean;
  v_order public.orders%rowtype;
  v_sales_tax double precision;
  v_tariff_tax double precision;
begin
  select * into v_order
  from public.orders o
  where o.id = p_order_id
  for update;

  if not found then
    raise exception 'Order % does not exist', p_order_id;
  end if;

  if (auth.jwt() ->> 'role') is distinct from 'service_role' then
    select u.id, coalesce(u.admin, false)
    into v_caller_id, v_caller_is_admin
    from public.users u
    where u.user_id = auth.uid();

    if v_caller_id is null
      or not (
        v_caller_is_admin
        or v_caller_id is not distinct from v_order.user_id
        or v_caller_id is not distinct from v_order.seller_id
      )
    then
      raise exception 'You cannot cancel this order';
    end if;
  end if;

  if v_order.complete or coalesce(v_order.received, false) then
    raise exception 'Order % has already been delivered', p_order_id;
  end if;

  v_sales_tax := coalesce(v_order.sales_tax, 0);
  v_tariff_tax := coalesce(v_order.tariff_tax, 0);

  perform 1
  from public.users u
  where u.id in (v_order.user_id, v_order.seller_id)
  order by u.id
  for update;

  update public.users
  set money = coalesce(money, 0) + v_order.payment + v_sales_tax + v_tariff_tax
  where id = v_order.user_id;

  update public.users
  set money = coalesce(money, 0) - v_order.payment
  where id = v_order.seller_id;

  update public.users
  set money = coalesce(money, 0) - v_sales_tax
  where v_sales_tax > 0
    and id = (
      select c.user_id from public.companies c
      where c.id = v_order.seller_company_id
    );

  update public.users
  set money = coalesce(money, 0) - v_tariff_tax
  where v_tariff_tax > 0
    and id = (
      select c.user_id from public.companies c
      where c.id = v_order.buyer_company_id
    );

  update public.products
  set quantity = quantity + v_order.quantity
  where id = v_order.product_id;

  delete from public.orders where id = p_order_id;
end;
$$;

-- ── Permissions ─────────────────────────────────────────────────────────────

revoke execute on function
  public.process_order(bigint, bigint, smallint, double precision)
  from public, anon;
grant execute on function
  public.process_order(bigint, bigint, smallint, double precision)
  to authenticated, service_role;

revoke execute on function public.refund_order(bigint) from public, anon;
grant execute on function public.refund_order(bigint)
  to authenticated, service_role;

commit;
