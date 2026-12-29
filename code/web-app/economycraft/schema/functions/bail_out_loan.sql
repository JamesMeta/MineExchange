-- Loans: bailing out a citizen, and counting missed payments from 0.
--
-- Run the whole file in the Supabase SQL editor. It is safe to run again.
--
-- bail_out_loan pays part or all of a citizen's loan from the colony owner's
-- balance, straight away.
--   * Everything happens in one transaction: any error undoes all of it.
--   * Only the owner of the borrower's colony can call it.
--   * Paying at least the missed amount clears the missed payments. Each one
--     cleared counts as a completed payment, so the installments left drop too.
--     The missed amount is an estimate: principal / installments left x missed
--     payments. Keep it in step with estimatedMissedAmount in
--     lib/classes/modals/loan.dart.
--
-- Returns the principal still owed.

begin;

-- ── Missed payments start at 0 ──────────────────────────────────────────────
-- Adding 1 to null gives null, so misses on these loans were never counted.

update public.loans set missed_payments = 0 where missed_payments is null;
alter table public.loans alter column missed_payments set default 0;

-- ── Bail out a loan ─────────────────────────────────────────────────────────

create or replace function public.bail_out_loan(
  p_loan_id bigint,
  p_amount double precision
)
returns double precision
language plpgsql
security definer
set search_path = ''
as $$
declare
  -- Allows for rounding between the app and these checks
  c_tolerance constant double precision := 0.005;
  v_owner_id smallint;
  v_owner_money double precision;
  v_loan public.loans%rowtype;
  v_amount double precision;
  v_missed smallint;
  v_missed_amount double precision;
  v_remaining double precision;
begin
  -- NaN counts as larger than Infinity, so this rejects both
  if p_amount is null
    or p_amount <= 0
    or p_amount >= 'Infinity'::double precision
  then
    raise exception 'The bailout must be above 0';
  end if;

  select u.id, coalesce(u.money, 0) into v_owner_id, v_owner_money
  from public.users u
  where u.user_id = auth.uid()
  for update;

  if v_owner_id is null then
    raise exception 'No player found for this bailout';
  end if;

  select * into v_loan
  from public.loans l
  where l.id = p_loan_id
  for update;

  if not found then
    raise exception 'Loan % does not exist', p_loan_id;
  end if;

  if not exists (
    select 1
    from public.users b
    join public.companies c on c.id = b.linked_colony
    where b.id = v_loan.user_id
      and c.user_id = v_owner_id
  ) then
    raise exception 'You can only bail out citizens of your own colony';
  end if;

  if coalesce(v_loan.principal, 0) <= 0 then
    raise exception 'Loan % is already paid off', p_loan_id;
  end if;
  if p_amount > v_loan.principal + c_tolerance then
    raise exception 'That is more than is still owed';
  end if;

  v_amount := least(p_amount, v_loan.principal);
  if v_owner_money < v_amount then
    raise exception 'You cannot afford this bailout';
  end if;

  v_missed := coalesce(v_loan.missed_payments, 0);
  v_missed_amount := case
    when coalesce(v_loan.remaining_installments, 0) <= 0 then v_loan.principal
    else least(
      v_loan.principal,
      v_loan.principal / v_loan.remaining_installments * v_missed
    )
  end;

  -- Don't leave a fraction of a cent owed
  v_remaining := v_loan.principal - v_amount;
  if v_remaining < c_tolerance then
    v_remaining := 0;
  end if;

  update public.users
  set money = coalesce(money, 0) - v_amount
  where id = v_owner_id;

  update public.loans
  set principal = v_remaining,
      total_paid = coalesce(total_paid, 0) + v_amount
  where id = p_loan_id;

  if v_missed > 0 and v_amount >= v_missed_amount - c_tolerance then
    update public.loans
    set missed_payments = 0,
        remaining_installments =
          greatest(0, coalesce(remaining_installments, 0) - v_missed)
    where id = p_loan_id;
  end if;

  return v_remaining;
end;
$$;

-- ── Permissions ─────────────────────────────────────────────────────────────

revoke execute on function public.bail_out_loan(bigint, double precision)
  from public, anon;
grant execute on function public.bail_out_loan(bigint, double precision)
  to authenticated;

commit;
