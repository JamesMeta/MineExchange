-- Colony trade totals for the Economy tab. Reads only, changes nothing.
--
-- Run the whole file in the Supabase SQL editor, after order_payments.sql.
-- It is safe to run again.
--
-- get_colony_trade(p_company_id, p_since) adds up a colony's trade with
-- everyone outside it, one entry per day, item and trading partner.
--   * Only the colony's owner can call it.
--   * Only received orders count, on the UTC day they were received
--     (orders.completed_at), the same as GDP.
--   * Trades between two citizens of the colony are left out: they are neither
--     imports nor exports.
--   * p_since is the first day to include. Leave it out for all history.
--
-- Returns a JSON array, oldest day first, or [] when there is no trade. It is
-- JSON rather than rows because Supabase cuts off long row results. Each entry:
--   trade_date           "2026-12-27"
--   market_item_id, item_name, item_avatar_url
--   partner_company_id, partner_name, partner_avatar_url
--                        the other colony; all null if that player has none
--   export_value         sold to the partner, in dollars before tax
--   export_quantity      items sold
--   import_value         bought from the partner, in dollars before tax
--   import_quantity      items bought
--   sales_tax_collected  this colony's sales tax on the exports
--   export_tariffs       tariffs the partner charged on the exports
--   import_tariffs       tariffs this colony collected on the imports

begin;

create or replace function public.get_colony_trade(
  p_company_id bigint,
  p_since date default null
)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  if not exists (
    select 1
    from public.companies c
    join public.users u on u.id = c.user_id
    where c.id = p_company_id
      and u.user_id = auth.uid()
  ) then
    raise exception 'Only the owner of this colony can see its trade';
  end if;

  return (
    with trades as (
      select
        o.completed_at as trade_date,
        o.market_item_id,
        o.buyer_company_id as partner_company_id,
        o.payment as export_value,
        o.quantity as export_quantity,
        0 as import_value,
        0 as import_quantity,
        coalesce(o.sales_tax, 0) as sales_tax_collected,
        coalesce(o.tariff_tax, 0) as export_tariffs,
        0 as import_tariffs
      from public.orders o
      where o.seller_company_id = p_company_id
        and o.buyer_company_id is distinct from p_company_id
        and o.received
        and o.completed_at >= coalesce(p_since, '-infinity'::date)

      union all

      select
        o.completed_at,
        o.market_item_id,
        o.seller_company_id,
        0,
        0,
        o.payment,
        o.quantity,
        0,
        0,
        coalesce(o.tariff_tax, 0)
      from public.orders o
      where o.buyer_company_id = p_company_id
        and o.seller_company_id is distinct from p_company_id
        and o.received
        and o.completed_at >= coalesce(p_since, '-infinity'::date)
    ),
    totals as (
      select
        t.trade_date,
        t.market_item_id,
        t.partner_company_id,
        round(sum(t.export_value)::numeric, 2) as export_value,
        sum(t.export_quantity) as export_quantity,
        round(sum(t.import_value)::numeric, 2) as import_value,
        sum(t.import_quantity) as import_quantity,
        round(sum(t.sales_tax_collected)::numeric, 2) as sales_tax_collected,
        round(sum(t.export_tariffs)::numeric, 2) as export_tariffs,
        round(sum(t.import_tariffs)::numeric, 2) as import_tariffs
      from trades t
      group by t.trade_date, t.market_item_id, t.partner_company_id
    )
    select coalesce(
      jsonb_agg(
        jsonb_build_object(
          'trade_date', t.trade_date,
          'market_item_id', t.market_item_id,
          'item_name', i.name,
          'item_avatar_url', i.avatar_url,
          'partner_company_id', t.partner_company_id,
          'partner_name', p.name,
          'partner_avatar_url', p.avatar_url,
          'export_value', t.export_value,
          'export_quantity', t.export_quantity,
          'import_value', t.import_value,
          'import_quantity', t.import_quantity,
          'sales_tax_collected', t.sales_tax_collected,
          'export_tariffs', t.export_tariffs,
          'import_tariffs', t.import_tariffs
        )
        order by t.trade_date, i.name, p.name
      ),
      '[]'::jsonb
    )
    from totals t
    left join public.valid_market_items i on i.id = t.market_item_id
    left join public.companies p on p.id = t.partner_company_id
  );
end;
$$;

revoke execute on function public.get_colony_trade(bigint, date)
  from public, anon;
grant execute on function public.get_colony_trade(bigint, date)
  to authenticated;

commit;
