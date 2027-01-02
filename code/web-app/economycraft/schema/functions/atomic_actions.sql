-- Delivering an order, buying a hut and launching an ad campaign.
--
-- Run the whole file in the Supabase SQL editor, after inventory_rows.sql. It
-- is safe to run again, and can be run before the app is deployed.
--
-- Each function does the whole action in one transaction: any error undoes
-- all of it. Players are identified by their login.
--
-- Prices are worked out here. The app sends the total it showed the player,
-- and nothing is charged if the two differ.
--
-- Errors the app has its own message for carry a reason in their hint. Keep
-- these in step with the result enums in lib/classes:
--   order_closed, not_enough_items         order_delivery_result.dart
--   insufficient_funds, price_changed      hut_purchase_result.dart
--   insufficient_funds, price_changed,
--   too_many_campaigns                     ad_campaign_order.dart

begin;

-- Fails with a clear message if inventory_rows.sql hasn't been run
do $$
begin
  if not exists (
    select 1 from information_schema.columns
    where table_schema = 'public'
      and table_name = 'valid_market_items'
      and column_name = 'hut_price'
  ) then
    raise exception 'Run inventory_rows.sql first';
  end if;
end;
$$;

-- ── Deliver an order ────────────────────────────────────────────────────────
-- Moves the items from the seller to the buyer and marks the order delivered.
-- Only the seller can deliver. Cron jobs (service role) can deliver any order.
--
-- The item always comes from the order, never from its listing: the seller can
-- edit or remove the listing after the order was placed.
--
-- refund_order locks the order too, so an order can't be both delivered and
-- cancelled.

-- Older orders only had the item on their listing. Copy it while the listings
-- can still be trusted.
update public.orders o
set market_item_id = p.market_item_id
from public.products p
where p.id = o.product_id
  and o.market_item_id is null
  and p.market_item_id is not null;

create or replace function public.deliver_order(p_order_id bigint)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_caller_id smallint;
  v_order public.orders%rowtype;
  v_market_item_id smallint;
begin
  select * into v_order
  from public.orders o
  where o.id = p_order_id
  for update;

  if not found then
    raise exception 'Order % does not exist', p_order_id
      using hint = 'order_closed';
  end if;

  if (auth.jwt() ->> 'role') is distinct from 'service_role' then
    select u.id into v_caller_id
    from public.users u
    where u.user_id = auth.uid();

    if v_caller_id is null or v_caller_id is distinct from v_order.seller_id then
      raise exception 'Only the seller can deliver this order';
    end if;
  end if;

  if v_order.complete or coalesce(v_order.received, false) then
    raise exception 'Order % has already been delivered', p_order_id
      using hint = 'order_closed';
  end if;
  if v_order.seller_id is null
    or v_order.user_id is null
    or v_order.seller_id = v_order.user_id
  then
    raise exception 'Order % needs a seller and a different buyer', p_order_id;
  end if;
  if v_order.quantity <= 0 then
    raise exception 'Order % has an invalid quantity', p_order_id;
  end if;

  v_market_item_id := v_order.market_item_id;
  if v_market_item_id is null then
    raise exception 'The item for order % is unknown', p_order_id;
  end if;

  insert into public.inventory (user_id, market_item_id, quantity)
  values (v_order.user_id, v_market_item_id, 0)
  on conflict (user_id, market_item_id) do nothing;

  -- Lock both rows, always in id order so two deliveries can't deadlock here
  perform 1
  from public.inventory i
  where i.market_item_id = v_market_item_id
    and i.user_id in (v_order.seller_id, v_order.user_id)
  order by i.id
  for update;

  update public.inventory
  set quantity = quantity - v_order.quantity
  where user_id = v_order.seller_id
    and market_item_id = v_market_item_id
    and quantity >= v_order.quantity;

  if not found then
    raise exception 'The seller does not have % of this item', v_order.quantity
      using hint = 'not_enough_items';
  end if;

  update public.inventory
  set quantity = quantity + v_order.quantity
  where user_id = v_order.user_id
    and market_item_id = v_market_item_id;

  update public.orders set complete = true where id = p_order_id;
end;
$$;

-- ── Buy a hut ───────────────────────────────────────────────────────────────
-- Charges the signed-in player and adds the huts to their inventory.
--   total = hut_price x the newest cost multiplier x quantity, in whole cents

create or replace function public.buy_hut(
  p_market_item_id smallint,
  p_quantity integer,
  p_expected_total double precision
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  -- Same as maxQuantityPerPurchase in blockhut_purchase_dialog.dart
  c_max_quantity constant integer := 64;
  -- Allows for rounding between the app and these checks
  c_tolerance constant double precision := 0.01;
  v_user_id smallint;
  v_money double precision;
  v_hut_price numeric;
  v_cost_multiplier numeric;
  v_total double precision;
begin
  if p_quantity is null or p_quantity < 1 or p_quantity > c_max_quantity then
    raise exception 'Buy between 1 and % huts at a time', c_max_quantity;
  end if;

  select u.id, coalesce(u.money, 0) into v_user_id, v_money
  from public.users u
  where u.user_id = auth.uid()
  for update;

  if v_user_id is null then
    raise exception 'No player found for this purchase';
  end if;

  select m.hut_price::numeric into v_hut_price
  from public.valid_market_items m
  where m.id = p_market_item_id;

  if v_hut_price is null then
    raise exception 'Market item % is not for sale as a hut', p_market_item_id;
  end if;

  -- Through text, so a real keeps every digit the app was sent
  select e.cost_multiplier::text::numeric into v_cost_multiplier
  from public.economy_metrics e
  order by e.created_at desc
  limit 1;

  v_total := round(v_hut_price * v_cost_multiplier * p_quantity, 2);
  if v_total is null or v_total <= 0 or v_total = 'NaN'::double precision then
    raise exception 'The price of this hut could not be worked out';
  end if;
  if p_expected_total is null
    or abs(v_total - p_expected_total) > c_tolerance
  then
    raise exception 'The price is now %', v_total using hint = 'price_changed';
  end if;
  if v_money < v_total - c_tolerance then
    raise exception 'You cannot afford this (% needed)', v_total
      using hint = 'insufficient_funds';
  end if;

  update public.users
  set money = v_money - least(v_total, v_money)
  where id = v_user_id;

  insert into public.inventory as i (user_id, market_item_id, quantity)
  values (v_user_id, p_market_item_id, p_quantity)
  on conflict (user_id, market_item_id)
    do update set quantity = i.quantity + excluded.quantity;
end;
$$;

-- ── Launch an ad campaign ───────────────────────────────────────────────────
-- Charges the colony's owner, books the campaign and adds it to the colony's
-- policy history.
--   cost = the tier's price per day x the newest cost multiplier
--          x (1 + 10% for each citizen above 5) x days, in whole cents
--
-- p_starts_at and p_ends_at are midnights in the owner's time zone. The
-- database doesn't know that zone, so the limits on them leave a day's room.

create or replace function public.launch_ad_campaign(
  p_company_id bigint,
  p_tier text,
  p_starts_at timestamptz,
  p_ends_at timestamptz,
  p_expected_cost double precision
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  -- Same as maxOverlapping in lib/classes/modals/ad_campaign.dart
  c_max_overlapping constant integer := 3;
  -- Allows for rounding between the app and these checks
  c_tolerance constant double precision := 0.01;
  v_owner_id smallint;
  v_money double precision;
  v_population smallint;
  v_daily_cost numeric;
  v_cost_multiplier numeric;
  v_hours numeric;
  v_days integer;
  v_cost double precision;
  v_peak integer;
begin
  -- Locking the owner also stops two launches from passing the overlap check
  -- at the same time
  select u.id, coalesce(u.money, 0) into v_owner_id, v_money
  from public.users u
  where u.user_id = auth.uid()
  for update;

  select coalesce(c.population, 0) into v_population
  from public.companies c
  where c.id = p_company_id
    and c.user_id = v_owner_id;

  if not found then
    raise exception 'Only the colony''s owner can launch a campaign';
  end if;

  -- Same as baseDailyCost in lib/classes/ad_campaign_tier.dart
  v_daily_cost := case p_tier
    when 'minor' then 25
    when 'medium' then 75
    when 'major' then 200
  end;
  if v_daily_cost is null then
    raise exception 'Unknown campaign tier: %', coalesce(p_tier, '(none)');
  end if;

  -- The planner offers today up to 365 days ahead
  if p_starts_at is null
    or p_ends_at is null
    or p_starts_at < now() - interval '26 hours'
    or p_ends_at > now() + interval '366 days'
    or p_ends_at <= p_starts_at
  then
    raise exception 'The campaign dates are not valid';
  end if;

  -- A day is 23 or 25 hours long when the clocks change
  v_hours := extract(epoch from p_ends_at - p_starts_at) / 3600;
  v_days := round(v_hours / 24);
  if v_days < 1 or abs(v_hours - v_days * 24) > 1 then
    raise exception 'A campaign must last a whole number of days';
  end if;

  -- The number running can only reach its peak as the new campaign starts or
  -- as a booked one starts during it. One that ends at that moment is over.
  select coalesce(max(running.total), 0) into v_peak
  from (
    select p_starts_at as moment
    union
    select a.started_at
    from public.ad_campaigns a
    where a.company_id = p_company_id
      and a.started_at > p_starts_at
      and a.started_at < p_ends_at
  ) moments
  cross join lateral (
    select count(*) as total
    from public.ad_campaigns a
    where a.company_id = p_company_id
      and a.started_at <= moments.moment
      and a.ends_at > moments.moment
  ) running;

  if v_peak >= c_max_overlapping then
    raise exception 'There are already % campaigns on some of these days',
      c_max_overlapping
      using hint = 'too_many_campaigns';
  end if;

  -- Through text, so a real keeps every digit the app was sent
  select e.cost_multiplier::text::numeric into v_cost_multiplier
  from public.economy_metrics e
  order by e.created_at desc
  limit 1;

  v_cost := round(
    v_daily_cost * v_cost_multiplier
      * (1 + 0.10 * greatest(0, v_population - 5)) * v_days,
    2
  );
  if v_cost is null or v_cost <= 0 or v_cost = 'NaN'::double precision then
    raise exception 'The price of this campaign could not be worked out';
  end if;
  if p_expected_cost is null or abs(v_cost - p_expected_cost) > c_tolerance then
    raise exception 'The price is now %', v_cost using hint = 'price_changed';
  end if;
  if v_money < v_cost - c_tolerance then
    raise exception 'You cannot afford this (% needed)', v_cost
      using hint = 'insufficient_funds';
  end if;

  update public.users
  set money = v_money - least(v_cost, v_money)
  where id = v_owner_id;

  insert into public.ad_campaigns (
    company_id, tier, started_at, ends_at, cost, population_at_purchase
  )
  values (
    p_company_id, p_tier, p_starts_at, p_ends_at, v_cost, v_population
  );

  insert into public.colony_policy_events (company_id, event_type, new_value)
  values (p_company_id, 'ad_campaign_' || p_tier, v_cost::text);
end;
$$;

-- ── Permissions ─────────────────────────────────────────────────────────────

revoke execute on function public.deliver_order(bigint) from public, anon;
grant execute on function public.deliver_order(bigint)
  to authenticated, service_role;

revoke execute on function
  public.buy_hut(smallint, integer, double precision)
  from public, anon;
grant execute on function
  public.buy_hut(smallint, integer, double precision)
  to authenticated;

revoke execute on function public.launch_ad_campaign(
  bigint, text, timestamptz, timestamptz, double precision
) from public, anon;
grant execute on function public.launch_ad_campaign(
  bigint, text, timestamptz, timestamptz, double precision
) to authenticated;

commit;
