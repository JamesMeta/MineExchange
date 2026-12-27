# EconomyCraft to-do list

Last updated 2026-12-27. Work through the sections in order. "James" or "Claude" marks who is expected to do an item.

## 1. Switch the app to the new order functions

Until this is done, no tax is charged and orders don't record a colony, so the Economy tab has no trade, GDP or tax data.

- [ ] Commit the current changes
- [ ] Place orders with `process_order` instead of `create_order_player` and `create_product_sell_order` (TODO in `lib/services/modules/supabase_order.dart`)
- [ ] Cancel orders with `refund_order` instead of `cancel_order` (TODO in the same file; switch both together)
- [ ] Test: place, deliver and receive an order between two colonies that have a tax and a tariff, then cancel another
- [ ] The next day, check that `company_history` has one row per colony

## 2. Finish the Economy tab

- [ ] Claude: SQL function for trade totals by day, item and partner colony (received orders only)
- [ ] Claude: Economy UI
  - [ ] Date range (7D / 30D / 90D / All, opens on 30D) and summary tiles
  - [ ] GDP chart with campaign bands and policy change markers
  - [ ] Government revenue chart (sales tax and tariffs)
  - [ ] Trade balance chart, top surplus and deficit items, and the trade-by-item dialog
  - [ ] Colony debt: owner's debt and citizens' debt, history chart, top 5 citizen debts
  - [ ] Reputation chart with a feed of what caused each change
  - [ ] Weekly GDP change in the colony header
- [ ] James: module functions (Claude leaves a TODO with the exact query for each)
  - [ ] `getColonyHistory`
  - [ ] `getColonyTrade`
  - [ ] `fetchAdCampaignsInRange`
  - [ ] `fetchPolicyEventsInRange`

## 3. Finish the colony screen

- [ ] Overview tab
- [ ] Test every colony tab in the browser
- [ ] Decide how notifications work, then add tariff notifications (TODO in `colony_policy_section.dart`)

## 4. Update the rest of the web app

- [ ] Market: show prices with tax and tariffs before buying
- [ ] Order screens: show sales tax and tariffs in the order details
- [ ] Loan screen: fix `calculateUsersAvgWeeklyIncome`, which uses the removed `orders.company_id`, so the maximum loan payment can't be calculated
- [ ] Shopping cart: fix the "can't order your own product" check (`isProductOwner`), which uses the removed `products.company_id`
- [ ] Building huts: set real prices and relevance in `assets/data/blockhuts.json`

## 5. After the web app is complete

- [ ] Bot and cron code: update it for the new schema and order functions

## Not doing

- Stock market and shares: removed from the simulation, so broken share code and functions can stay broken.
