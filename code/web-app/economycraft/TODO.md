# EconomyCraft to-do list

Last updated 2026-12-29. Work through the sections in order. "James" or "Claude" marks who is expected to do an item.

## 1. Switch the app to the new order functions

Until this is done, no tax is charged and orders don't record a colony, so the Economy tab has no trade, GDP or tax data.

- [ ] Commit the current changes
- [x] Place orders with `process_order` instead of `create_order_player` and `create_product_sell_order`
- [x] Cancel orders with `refund_order` instead of `cancel_order`
- [ ] Test: place, deliver and receive an order between two colonies that have a tax and a tariff, then cancel another
- [ ] The next day, check that `company_history` has one row per colony

## 2. Finish the Economy tab

- [x] Claude: SQL function for trade totals by day, item and partner colony (received orders only)
- [x] James: run `schema/functions/colony_trade.sql` in Supabase
- [x] Claude: Economy UI
  - [x] Date range (7D / 30D / 90D / All, opens on 30D) and summary tiles
  - [x] GDP chart with campaign bands and policy change markers
  - [x] Government revenue chart (sales tax and tariffs)
  - [x] Trade balance chart, top surplus and deficit items, and the trade-by-item dialog
  - [x] Colony debt: owner's debt and citizens' debt, history chart, top 5 citizen debts
  - [x] Reputation chart with a feed of what caused each change
  - [x] Weekly GDP change in the colony header
- [x] Module functions (written by Claude, James to review)
  - [x] `getColonyHistory`
  - [x] `getColonyTrade`
  - [x] `fetchAdCampaignsInRange`
  - [x] `fetchPolicyEventsInRange`

## 3. Finish the colony screen

- [x] Overview tab
- [ ] Test every colony tab in the browser
- [ ] Decide how notifications work, then add tariff notifications (TODO in `colony_policy_section.dart`)

## 4. Update the rest of the web app

- [x] Market dialogs: show tax and tariffs as line items when buying and selling
- [x] James: rerun `schema/functions/order_payments.sql` in Supabase, so buy listings take taxes out of the listing price
- [x] Order screens: show sales tax and tariffs in the order tiles and details
- [x] Loan screen: fix `calculateUsersAvgWeeklyIncome`, which uses the removed `orders.company_id`, so the maximum loan payment can't be calculated
- [x] James: run `schema/functions/create_loan.sql` in Supabase
- [x] Loan screens: one weekly payment formula, and a borrowing limit that counts current loans
- [x] James: rerun `schema/functions/create_loan.sql` in Supabase, for the borrowing limit. The New Loan screen can't load until then
- [x] Loan screens and bailouts: fix the remaining bugs from the 2026-12-29 review
- [x] James: run `schema/functions/bail_out_loan.sql` in Supabase. Bailouts fail until then
- [x] Net worth and weekly income: stop counting shares and dividends
- [x] James: run `schema/functions/networth_history.sql` in Supabase. Until then, saved net worth points still include shares
- [x] James: rerun `schema/functions/networth_history.sql` in Supabase, so saved net worth points subtract loans
- [x] Net worth graphs: subtract loans from the current point in `getNetworthvsTime` and `getNetworthvsTimeForUserRowId`
- [x] James: run `schema/functions/inventory_rows.sql` in Supabase and deploy the app at the same time. Starting loan items and hut purchases fail until both are done
- [x] James: run `schema/functions/atomic_actions.sql` in Supabase, after `inventory_rows.sql` and before deploying the app. Deliveries, hut purchases and campaigns fail until then
- [x] James: check players who already took a starting loan, with the query at the end of `inventory_rows.sql`
- [x] James: rerun `schema/functions/atomic_actions.sql` and then `schema/functions/order_payments.sql` in Supabase before deploying My Listings. Buying and selling fail until then
- [ ] James: check in Supabase that players can't change `market_item_id` on `orders`, and can only update and delete their own `products`
- [x] James: rerun `schema/functions/order_payments.sql` and `schema/functions/create_loan.sql` in Supabase. Until then players only see a general message when an order or loan is refused
- [x] James: rerun `schema/functions/order_payments.sql` in Supabase. Until then only the app stops players from selling the same items twice
- [ ] James: run `schema/functions/market_prices.sql` in Supabase. Until then market listings aren't compared with the usual price
- [ ] James: upload a picture for Mystical Site, which uses the Mine's
- [ ] Building huts: set real prices and relevance (`hut_price` and `hut_relevance` in `valid_market_items`)

## 5. After the web app is complete

- [ ] Bot and cron code: update it for the new schema and order functions

## Not doing

- Stock market and shares: removed from the simulation, so broken share code and functions can stay broken.
- Shopping cart screen: deprecated, because every purchase now goes through the market screen's dialogs. Don't fix or update it.
