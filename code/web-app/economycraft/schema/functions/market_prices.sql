-- Usual market prices, for the comparison shown on market listings. Reads
-- only, changes nothing.
--
-- Run the whole file in the Supabase SQL editor. It is safe to run again.
--
-- get_usual_prices(p_days) averages what each item sold for over the last
-- p_days days (30 if left out), one entry per item with at least one sale.
--   * Prices are for one item, before tax.
--   * Every sale counts once, however many items were in it.
--   * Cancelled orders still count, because their sales stay in
--     market_item_price_history.
--
-- Returns a JSON array, or [] when nothing was sold. It is JSON rather than
-- rows because Supabase cuts off long row results. Each entry:
--   market_item_id
--   average_price   in dollars, not rounded
--   sale_count

begin;

-- Every visit to the market reads the last 30 days
create index if not exists market_item_price_history_created_at_idx
  on public.market_item_price_history (created_at);

create or replace function public.get_usual_prices(p_days integer default 30)
returns jsonb
language sql
stable
set search_path = ''
as $$
  select coalesce(
    jsonb_agg(
      jsonb_build_object(
        'market_item_id', s.market_item_id,
        'average_price', s.average_price,
        'sale_count', s.sale_count
      )
      order by s.market_item_id
    ),
    '[]'::jsonb
  )
  from (
    select
      h.market_item_id,
      avg(h.sold_price) as average_price,
      count(*) as sale_count
    from public.market_item_price_history h
    where h.created_at >= now() - make_interval(days => p_days)
      and h.market_item_id is not null
    group by h.market_item_id
  ) s;
$$;

revoke execute on function public.get_usual_prices(integer) from public, anon;
grant execute on function public.get_usual_prices(integer) to authenticated;

commit;
