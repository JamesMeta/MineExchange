-- Required columns: fills in missing values, then stops new ones being saved.
--
-- Run the whole file in the Supabase SQL editor. It is safe to run again.
--
-- A listing's owner and item are recovered from its orders where possible.
-- When they can't be, they stay null, and so do an inventory row's owner and
-- item. The app shows those rows with placeholders and doesn't let players
-- order from those listings.
--
-- History rows without a value are deleted: there is nothing to show for them.
--
-- To see what will change first, run this query on its own:
--
--   select 'item name' as missing, count(*) from public.valid_market_items where name is null
--   union all select 'item tag', count(*) from public.valid_market_items where minecraft_tag is null
--   union all select 'item picture', count(*) from public.valid_market_items where avatar_url is null
--   union all select 'listing name', count(*) from public.products where name is null
--   union all select 'listing description', count(*) from public.products where description is null
--   union all select 'listing is_sell', count(*) from public.products where is_sell is null
--   union all select 'listing owner', count(*) from public.products where user_id is null
--   union all select 'listing item', count(*) from public.products where market_item_id is null
--   union all select 'inventory quantity', count(*) from public.inventory where quantity is null
--   union all select 'inventory owner', count(*) from public.inventory where user_id is null
--   union all select 'inventory item', count(*) from public.inventory where market_item_id is null
--   union all select 'net worth (deleted)', count(*) from public.networth_history where networth is null
--   union all select 'sold price (deleted)', count(*) from public.market_item_price_history where sold_price is null;

begin;

-- ── Market items ────────────────────────────────────────────────────────────

-- 'minecraft:oak_log' becomes 'Oak Log'
update public.valid_market_items
set name = coalesce(
  nullif(initcap(replace(regexp_replace(minecraft_tag, '^.*:', ''), '_', ' ')), ''),
  'Unknown item'
)
where name is null;

update public.valid_market_items
set avatar_url = ''
where avatar_url is null;

alter table public.valid_market_items
  alter column name set not null,
  alter column avatar_url set default '',
  alter column avatar_url set not null;

-- ── Listings ────────────────────────────────────────────────────────────────

-- process_order treats a missing is_sell as a buy listing, so keep it as one.
update public.products
set is_sell = false
where is_sell is null;

-- The owner is the seller on a sell listing and the buyer on a buy listing.
-- Only recovered when every order on the listing agrees.
update public.products p
set user_id = owners.owner_id
from (
  select o.product_id,
    min(case when l.is_sell then o.seller_id else o.user_id end) as owner_id
  from public.orders o
  join public.products l on l.id = o.product_id
  where l.user_id is null
  group by o.product_id
  having count(distinct case when l.is_sell then o.seller_id else o.user_id end) = 1
) owners
where p.id = owners.product_id
  and p.user_id is null;

update public.products p
set market_item_id = items.market_item_id
from (
  select o.product_id, min(o.market_item_id) as market_item_id
  from public.orders o
  group by o.product_id
  having count(distinct o.market_item_id) = 1
) items
where p.id = items.product_id
  and p.market_item_id is null;

-- After the items are recovered, so the name can come from them
update public.products p
set name = coalesce(
  (select i.name from public.valid_market_items i where i.id = p.market_item_id),
  ''
)
where p.name is null;

update public.products
set description = ''
where description is null;

alter table public.products
  alter column name set not null,
  alter column description set not null,
  alter column is_sell set not null;

-- ── Inventory ───────────────────────────────────────────────────────────────

update public.inventory
set quantity = 0
where quantity is null;

alter table public.inventory
  alter column quantity set default 0,
  alter column quantity set not null;

-- ── History ─────────────────────────────────────────────────────────────────

delete from public.networth_history where networth is null;
alter table public.networth_history alter column networth set not null;

delete from public.market_item_price_history where sold_price is null;
alter table public.market_item_price_history alter column sold_price set not null;

commit;

-- ── Minecraft tags ──────────────────────────────────────────────────────────
-- A missing tag can't be worked out, so this fails if there are any. Everything
-- above is already saved by then. Find them with this query, fill them in, then
-- run this file again:
--
--   select id, name from public.valid_market_items where minecraft_tag is null;

alter table public.valid_market_items alter column minecraft_tag set not null;
