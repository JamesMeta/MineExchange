-- Daily company_history job: one row per colony per UTC day.
--
-- Run order_payments.sql first, and delete the old test rows in
-- company_history (the unique index below fails if a colony has two rows for
-- one day). Safe to run again.

begin;

-- ── Columns ─────────────────────────────────────────────────────────────────
-- Null means "not recorded", so a missing value isn't charted as $0 of debt.

alter table public.company_history
  add column if not exists owner_debt double precision,
  add column if not exists citizen_debt double precision;

create unique index if not exists company_history_company_day_unique
  on public.company_history (
    company_id,
    ((created_at at time zone 'utc')::date)
  );

-- ── Daily snapshot ──────────────────────────────────────────────────────────
-- An order counts from the day the buyer marks it received, which is when the
-- existing trigger on orders fills in completed_at.
--
-- evaluation   GDP: received sales (before tax) over the 7 days ending p_day
-- tax_revenue  sales tax on orders received on p_day, tariffs not included
-- reputation   the colony's reputation when this runs
-- owner_debt   what the colony's owner still owes on loans when this runs
-- citizen_debt what the colony's other citizens still owe when this runs
--
-- Running it again for the same day only corrects evaluation and tax_revenue.
-- The other three can't be worked out for a past day, so they keep the values
-- from the first run.
--
-- Rows are dated noon UTC on p_day, so the day reads the same in every
-- timezone from UTC-12 to UTC+11.

create or replace function public.record_company_history(
  p_day date default ((now() at time zone 'utc')::date - 1)
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.company_history (
    created_at, company_id, evaluation, reputation, tax_revenue,
    owner_debt, citizen_debt
  )
  select
    (p_day + time '12:00') at time zone 'utc',
    c.id,
    coalesce(sales.gdp, 0),
    c.reputation,
    coalesce(sales.tax_revenue, 0),
    coalesce(owner_loans.debt, 0),
    coalesce(citizen_loans.debt, 0)
  from public.companies c
  left join (
    select
      o.seller_company_id,
      sum(o.payment) as gdp,
      sum(o.sales_tax) filter (where o.completed_at = p_day) as tax_revenue
    from public.orders o
    where o.received
      and o.completed_at between p_day - 6 and p_day
    group by o.seller_company_id
  ) sales on sales.seller_company_id = c.id
  left join (
    select l.user_id, sum(l.principal) as debt
    from public.loans l
    where l.principal > 0
    group by l.user_id
  ) owner_loans on owner_loans.user_id = c.user_id
  left join lateral (
    select sum(l.principal) as debt
    from public.users u
    join public.loans l on l.user_id = u.id
    where u.linked_colony = c.id
      and u.id is distinct from c.user_id
      and l.principal > 0
  ) citizen_loans on true
  on conflict (company_id, ((created_at at time zone 'utc')::date))
  do update set
    evaluation = excluded.evaluation,
    tax_revenue = excluded.tax_revenue;

  -- Keep the figures in the colony header current. Skipped when correcting an
  -- older day.
  if p_day = (now() at time zone 'utc')::date - 1 then
    update public.companies c
    set evaluation = h.evaluation,
        tax_income_daily = h.tax_revenue
    from public.company_history h
    where h.company_id = c.id
      and (h.created_at at time zone 'utc')::date = p_day;
  end if;
end;
$$;

-- Only the scheduled job and the service role may run it.
revoke execute on function public.record_company_history(date)
  from public, anon, authenticated;
grant execute on function public.record_company_history(date) to service_role;

commit;

-- ── Schedule ────────────────────────────────────────────────────────────────
-- 00:05 UTC every day, recording the day that just ended.

create extension if not exists pg_cron;

select cron.schedule(
  'record-company-history',
  '5 0 * * *',
  $$select public.record_company_history();$$
);
