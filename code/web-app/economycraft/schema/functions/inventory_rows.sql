-- Market items and inventory rows.
--
-- Run the whole file in the Supabase SQL editor, and deploy the app version
-- that calls add_inventory_items at the same time. It is safe to run again.
--
--   * Every player has exactly one inventory row per market item, with quantity
--     0 until they get some. Rows are created by triggers when a player or a
--     market item is added.
--   * add_inventory_items adds items to the signed-in player's rows.
--   * valid_market_items also holds the price and relevance of building huts.
--     It replaces the app's blockhuts.json.
--
-- How to add a market item: see valid_market_items in ../supabase.sql.

begin;

-- ── Market items: clean up what is typed in ─────────────────────────────────
-- Pasted links and names often bring spaces or a line break along.

create or replace function public.clean_market_item()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.name := btrim(regexp_replace(new.name, '\s+', ' ', 'g'));
  new.minecraft_tag := regexp_replace(new.minecraft_tag, '^\s+|\s+$', '', 'g');
  new.avatar_url :=
    regexp_replace(coalesce(new.avatar_url, ''), '^\s+|\s+$', '', 'g');
  return new;
end;
$$;

drop trigger if exists trg_clean_market_item on public.valid_market_items;
create trigger trg_clean_market_item
  before insert or update on public.valid_market_items
  for each row execute function public.clean_market_item();

-- Saving every row once runs the trigger on it
update public.valid_market_items set name = name;

update public.valid_market_items
set name = 'Shepherd''s Hut'
where name = 'Sherperd''s Hut';

update public.valid_market_items
set name = name || ' (One Per Colony)'
where name in ('Townhall', 'Tavern');

-- ── Market items: huts and rules ────────────────────────────────────────────

do $$
begin
  -- Only filled in when the column is new, so running this file again keeps
  -- the prices that were set since.
  if not exists (
    select 1 from information_schema.columns
    where table_schema = 'public'
      and table_name = 'valid_market_items'
      and column_name = 'hut_price'
  ) then
    alter table public.valid_market_items
      add column hut_price double precision,
      add column hut_relevance smallint not null default 1;

    update public.valid_market_items
    set hut_price = 100,
      hut_relevance = case minecraft_tag
        when 'minecolonies:blockhuttownhall' then 5
        when 'minecolonies:blockhutcitizen' then 4
        when 'minecolonies:blockhutbuilder' then 3
        when 'minecolonies:blockhuttavern' then 3
        when 'minecolonies:blockhutwarehouse' then 3
        when 'minecolonies:blockhutstonemason' then 3
        when 'minecolonies:blockhutcook' then 2
        when 'minecolonies:blockhutdeliveryman' then 2
        when 'minecolonies:blockhutuniversity' then 2
        when 'minecolonies:blockhutsawmill' then 2
        when 'minecolonies:blockhuthospital' then 2
        when 'minecolonies:blockhutfarmer' then 2
        when 'minecolonies:blockhutminer' then 2
        when 'minecolonies:blockhutlumberjack' then 2
        else 1
      end
    where minecraft_tag like 'minecolonies:%';
  end if;
end;
$$;

alter table public.valid_market_items
  drop constraint if exists valid_market_items_name_check,
  drop constraint if exists valid_market_items_minecraft_tag_check,
  drop constraint if exists valid_market_items_hut_price_check,
  drop constraint if exists valid_market_items_minecraft_tag_key;
alter table public.valid_market_items
  add constraint valid_market_items_name_check check (name <> ''),
  add constraint valid_market_items_minecraft_tag_check
    check (minecraft_tag ~ '^[a-z0-9_.-]+:[a-z0-9_./-]+$'),
  add constraint valid_market_items_hut_price_check
    check (hut_price > 0 and hut_price < 'Infinity'::double precision),
  add constraint valid_market_items_minecraft_tag_key unique (minecraft_tag);

-- ── Inventory: one row per player and item ──────────────────────────────────

-- Nothing else may change quantities while duplicates are merged
lock table public.inventory in share row exclusive mode;

-- The oldest row gets the total, then the others are deleted. Rows without an
-- owner or item are left alone: they may not be the same thing.
update public.inventory i
set quantity = d.total
from (
  select min(id) as keep_id, sum(quantity) as total
  from public.inventory
  where user_id is not null and market_item_id is not null
  group by user_id, market_item_id
  having count(*) > 1
) d
where i.id = d.keep_id;

delete from public.inventory i
using public.inventory older
where older.user_id = i.user_id
  and older.market_item_id = i.market_item_id
  and older.id < i.id;

do $$
begin
  if not exists (
    select 1 from pg_constraint
    where conname = 'inventory_user_item_key'
      and conrelid = 'public.inventory'::regclass
  ) then
    alter table public.inventory
      add constraint inventory_user_item_key unique (user_id, market_item_id);
  end if;
end;
$$;

-- ── Inventory: create the rows ──────────────────────────────────────────────

create or replace function public.create_inventory_for_player()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.inventory (user_id, market_item_id, quantity)
  select new.id, m.id, 0
  from public.valid_market_items m
  on conflict (user_id, market_item_id) do nothing;
  return new;
end;
$$;

create or replace function public.create_inventory_for_market_item()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.inventory (user_id, market_item_id, quantity)
  select u.id, new.id, 0
  from public.users u
  on conflict (user_id, market_item_id) do nothing;
  return new;
end;
$$;

drop trigger if exists trg_create_inventory_for_player on public.users;
create trigger trg_create_inventory_for_player
  after insert on public.users
  for each row execute function public.create_inventory_for_player();

drop trigger if exists trg_create_inventory_for_market_item
  on public.valid_market_items;
create trigger trg_create_inventory_for_market_item
  after insert on public.valid_market_items
  for each row execute function public.create_inventory_for_market_item();

-- Players and items that already exist. AI players need rows too: real players
-- sell to them.
insert into public.inventory (user_id, market_item_id, quantity)
select u.id, m.id, 0
from public.users u
cross join public.valid_market_items m
where not exists (
  select 1 from public.inventory i
  where i.user_id = u.id and i.market_item_id = m.id
);

-- ── Add items to the signed-in player's inventory ───────────────────────────
-- p_items: [{"minecraft_tag": "minecraft:dirt", "quantity": 1}, ...]
-- Used for starting loan items and hut purchases. Adds every item or, on any
-- error, none. Returns how many rows changed.

create or replace function public.add_inventory_items(p_items jsonb)
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user_id smallint;
  v_unknown_tags text;
  v_changed integer;
begin
  select u.id into v_user_id
  from public.users u
  where u.user_id = auth.uid();

  if v_user_id is null then
    raise exception 'No player found';
  end if;
  if p_items is null
    or jsonb_typeof(p_items) <> 'array'
    or jsonb_array_length(p_items) = 0
  then
    raise exception 'There are no items to add';
  end if;

  if exists (
    select 1
    from jsonb_to_recordset(p_items) as x(quantity bigint)
    where x.quantity is null or x.quantity <= 0
  ) then
    raise exception 'Every quantity must be above 0';
  end if;

  select string_agg(coalesce(x.minecraft_tag, '(no tag)'), ', ')
  into v_unknown_tags
  from jsonb_to_recordset(p_items) as x(minecraft_tag text)
  where not exists (
    select 1 from public.valid_market_items m
    where m.minecraft_tag = x.minecraft_tag
  );
  if v_unknown_tags is not null then
    raise exception 'Not a market item: %', v_unknown_tags;
  end if;

  insert into public.inventory as i (user_id, market_item_id, quantity)
  select v_user_id, m.id, sum(x.quantity)
  from jsonb_to_recordset(p_items) as x(minecraft_tag text, quantity bigint)
  join public.valid_market_items m on m.minecraft_tag = x.minecraft_tag
  group by m.id
  on conflict (user_id, market_item_id)
    do update set quantity = i.quantity + excluded.quantity;

  get diagnostics v_changed = row_count;
  return v_changed;
end;
$$;

revoke execute on function public.add_inventory_items(jsonb) from public, anon;
grant execute on function public.add_inventory_items(jsonb) to authenticated;

commit;

-- ── Check players who already took a starting loan ──────────────────────────
-- Until this change, starting loans gave the wrong items. Each promised item
-- and what was given instead:
--
--   Townhall -> Dirt, Tavern -> Townhall, Guard Tower -> Residence,
--   Residence -> Tavern, Warehouse -> Dining Hall, Courier's Hut -> Warehouse.
--   Only the Builder's Hut was right.
--
-- This lists their first loan and what they hold now. They may have traded or
-- claimed items since, so correct them by hand.
--
--   select u.id, u.minecraft_username, l.starting_principal, l.created_at,
--     (
--       select string_agg(i.quantity || 'x ' || m.name, ', ' order by m.name)
--       from public.inventory i
--       join public.valid_market_items m on m.id = i.market_item_id
--       where i.user_id = u.id and i.quantity > 0
--     ) as items
--   from public.users u
--   join lateral (
--     select * from public.loans where user_id = u.id order by id limit 1
--   ) l on true
--   where l.starting_principal in (1000, 5000, 10000)
--   order by u.id;
