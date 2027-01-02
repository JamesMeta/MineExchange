-- Loans: the borrowing limit, and taking one out.
--
-- Run the whole file in the Supabase SQL editor. It is safe to run again.
--
-- create_loan adds a loan for the signed-in player and pays the principal into
-- their balance. Used by the New Loan screen and by account setup.
--   * Both happen in one transaction: any error undoes all of it.
--   * The rate comes from the newest economy_metrics row, plus 0.02 for a fixed
--     rate. Without a rate there is no loan, rather than an interest-free one.
--   * Interest is charged weekly by the loan cron, which adds it to principal.
--   * The first payment is due in 7 days.
--
-- Borrowing limit: the weekly payments on all of a player's loans, including
-- the new one, can't be more than half their average weekly income after
-- inflation. Starting loans are exempt, because new players have no income.
--
-- Errors the app has its own message for carry a reason in their hint. Keep
-- these in step with lib/classes/loan_creation_result.dart:
--   over_limit, rate_unavailable

begin;

-- ── Weekly payment ──────────────────────────────────────────────────────────
-- The equal weekly payment that clears a loan in p_weeks, with interest added
-- to the principal every week. Keep in step with lib/classes/loan_calculator.dart.

create or replace function public.loan_weekly_payment(
  p_principal double precision,
  p_weekly_rate double precision,
  p_weeks integer
)
returns double precision
language sql
immutable
set search_path = ''
as $$
  select case
    when coalesce(p_principal, 0) <= 0 then 0
    when coalesce(p_weeks, 0) <= 0 then p_principal
    when coalesce(p_weekly_rate, 0) = 0 then p_principal / p_weeks
    else p_principal * p_weekly_rate
      / (1 - power(1 + p_weekly_rate, -p_weeks::double precision))
  end;
$$;

-- ── Borrowing limit ─────────────────────────────────────────────────────────
-- What a player can still afford to pay each week on a new loan. Internal: the
-- app calls get_max_weekly_payment instead.
--
-- Income is the last 28 days of received sales and sales tax from colonies they
-- own, averaged over the weeks they have history for (at least 1, at most 4).
-- It counts whole days, so the limit doesn't drift while a form is open.

create or replace function public.loan_payment_room(p_user_id smallint)
returns double precision
language plpgsql
stable
set search_path = ''
as $$
declare
  v_income double precision;
  v_first_day date;
  v_weeks double precision;
  v_inflation double precision;
  v_committed double precision;
begin
  select coalesce(sum(i.amount), 0), min(i.day)
  into v_income, v_first_day
  from (
    select o.payment as amount, o.completed_at as day
    from public.orders o
    where o.seller_id = p_user_id
      and o.received
      and o.completed_at >= current_date - 28
    union all
    select coalesce(h.tax_revenue, 0), h.created_at::date
    from public.company_history h
    join public.companies c on c.id = h.company_id
    where c.user_id = p_user_id
      and h.created_at >= current_date - 28
  ) i;

  v_weeks := least(4, greatest(1, coalesce(current_date - v_first_day, 0) / 7.0));

  select m.inflation into v_inflation
  from public.economy_metrics m
  order by m.created_at desc
  limit 1;

  if v_inflation is null then
    raise exception 'The current inflation rate is not available';
  end if;

  select coalesce(sum(public.loan_weekly_payment(
    l.principal, l.current_interest_rate, l.remaining_installments
  )), 0)
  into v_committed
  from public.loans l
  where l.user_id = p_user_id
    and l.principal > 0;

  return greatest(0, v_income / v_weeks * (1 - v_inflation) * 0.5 - v_committed);
end;
$$;

-- The signed-in player's limit, for the New Loan screen.
create or replace function public.get_max_weekly_payment()
returns double precision
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_user_id smallint;
begin
  select u.id into v_user_id
  from public.users u
  where u.user_id = auth.uid();

  if v_user_id is null then
    raise exception 'No player found';
  end if;

  return public.loan_payment_room(v_user_id);
end;
$$;

-- ── Take out a loan ─────────────────────────────────────────────────────────
-- Returns the new loan's id.

create or replace function public.create_loan(
  p_principal double precision,
  p_duration_weeks integer,
  p_fixed_rate boolean,
  p_auto_pay boolean
)
returns bigint
language plpgsql
security definer
set search_path = ''
as $$
declare
  -- Keep both in step with lib/classes/loan_calculator.dart
  c_fixed_rate_premium constant double precision := 0.02;
  c_max_duration_weeks constant integer := 12;
  -- The largest entry in startingLoans, in account_setup_screen.dart
  c_max_starting_loan constant numeric := 10000;
  v_user_id smallint;
  v_is_setup_complete boolean;
  v_principal numeric;
  v_interest_rate double precision;
  v_loan_id bigint;
begin
  -- NaN counts as larger than Infinity, so this rejects both
  if p_principal is null
    or p_principal <= 0
    or p_principal >= 'Infinity'::double precision
  then
    raise exception 'The loan amount must be above 0';
  end if;
  if p_duration_weeks is null
    or p_duration_weeks not between 1 and c_max_duration_weeks
  then
    raise exception 'The loan must last between 1 and % weeks',
      c_max_duration_weeks;
  end if;

  -- Whole cents only
  v_principal := round(p_principal::numeric, 2);
  if v_principal <= 0 then
    raise exception 'The loan amount must be at least 0.01';
  end if;

  -- Lock the player, so two loans at once can't both use the same limit
  select u.id, coalesce(u.account_setup_complete, false)
  into v_user_id, v_is_setup_complete
  from public.users u
  where u.user_id = auth.uid()
  for update;

  if v_user_id is null then
    raise exception 'No player found for this loan';
  end if;

  select m.interest_rate into v_interest_rate
  from public.economy_metrics m
  order by m.created_at desc
  limit 1;

  if v_interest_rate is null then
    raise exception 'The current interest rate is not available'
      using hint = 'rate_unavailable';
  end if;
  if coalesce(p_fixed_rate, false) then
    v_interest_rate := v_interest_rate + c_fixed_rate_premium;
  end if;

  if v_is_setup_complete then
    -- The extra cent allows for rounding between the app and this check
    if public.loan_weekly_payment(v_principal, v_interest_rate, p_duration_weeks)
      > public.loan_payment_room(v_user_id) + 0.01
    then
      raise exception 'This loan is over your borrowing limit'
        using hint = 'over_limit';
    end if;
  else
    -- Account setup: one starting loan. If setup is retried after the loan was
    -- made, return that loan instead of adding another.
    select l.id into v_loan_id
    from public.loans l
    where l.user_id = v_user_id
    order by l.id
    limit 1;

    if v_loan_id is not null then
      return v_loan_id;
    end if;
    if v_principal > c_max_starting_loan then
      raise exception 'A starting loan can be at most %', c_max_starting_loan;
    end if;
  end if;

  insert into public.loans (
    user_id, principal, starting_principal, remaining_installments,
    current_interest_rate, next_payment_due, fixed_rate, auto_pay,
    current_payment_amount, total_paid, missed_payments
  )
  values (
    v_user_id, v_principal, v_principal, p_duration_weeks,
    v_interest_rate, current_date + 7, coalesce(p_fixed_rate, false),
    coalesce(p_auto_pay, false), 0, 0, 0
  )
  returning id into v_loan_id;

  update public.users
  set money = coalesce(money, 0) + v_principal
  where id = v_user_id;

  return v_loan_id;
end;
$$;

-- ── Permissions ─────────────────────────────────────────────────────────────

revoke execute on function
  public.loan_weekly_payment(double precision, double precision, integer)
  from public, anon, authenticated;

revoke execute on function public.loan_payment_room(smallint)
  from public, anon, authenticated;

revoke execute on function public.get_max_weekly_payment() from public, anon;
grant execute on function public.get_max_weekly_payment() to authenticated;

revoke execute on function
  public.create_loan(double precision, integer, boolean, boolean)
  from public, anon;
grant execute on function
  public.create_loan(double precision, integer, boolean, boolean)
  to authenticated;

commit;
