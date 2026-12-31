-- Net worth history: records each player's cash minus what they still owe on
-- loans. Loans are paid out in cash, so without subtracting them, borrowing
-- would raise a player's net worth.
--
-- Replaces both functions that write to networth_history, whichever one is
-- scheduled. Only affects points saved from now on: earlier points keep the
-- value they were recorded with, because past debt per player isn't stored.
-- Safe to run again.

begin;

create or replace function public.update_networth_history()
returns void
language plpgsql
as $$
begin
  insert into public.networth_history (user_id, networth)
  select u.id, coalesce(u.money, 0) - coalesce(debts.debt, 0)
  from public.users u
  left join (
    select l.user_id, sum(l.principal) as debt
    from public.loans l
    where l.principal > 0
    group by l.user_id
  ) debts on debts.user_id = u.id;
end;
$$;

-- Kept because it may be the one that is scheduled.
create or replace function public.update_all_user_networths()
returns void
language plpgsql
as $$
begin
  perform public.update_networth_history();
end;
$$;

commit;
