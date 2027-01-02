# Web app review

**I James Mata am reviewing this review and starting all my comments with ** to distinguish them from your comments

2026-12-29, at commit e81b342 on `reimplement-player-overview`. Nothing in the app was changed.

I read all the current app code, the database schema and the SQL functions. I then ran a copy of the app against a fake backend with made-up players, so the live database was never touched. Each finding says how sure it is:

- **Seen**: it happened in the test copy.
- **Code**: it follows from the code, but I didn't trigger it.
- **Check**: it depends on something only you can look up in Supabase.

I skipped the stock market, the shopping cart, the `legacy/` folders and the bot code. I also left out things you have already decided or planned, such as placeholder hut prices, citizen counts on the honour system and alerts that can't be dismissed.

## Fix these first

1. Starting loans hand out the wrong huts, or lock new players out ([1.1](#11-starting-loans-hand-out-the-wrong-huts-or-block-setup)) **Forgot about this will need to configure it correctly
2. Sales can't be delivered to a buyer who has never held that item ([1.2](#12-sales-cant-be-delivered-to-a-buyer-who-has-never-held-the-item)) **Forgot about this aswell, originally planned to add a quantity of zero of each item to the user on account creation
3. Automatic fulfillment is on by default and promised in the help, but nothing carries it out ([1.3](#13-automatic-fulfillment-does-nothing)) **This will be implemented when python cron jobs are implemented
4. Cancelling a profile picture upload deletes the picture ([1.4](#14-cancelling-a-profile-picture-upload-deletes-the-picture))
5. Closing a purchase window early hides that the purchase went through ([1.5](#15-purchase-windows-can-be-closed-while-the-purchase-is-running))
6. Buying huts or a campaign can erase money that arrives at the same moment ([1.6](#16-buying-huts-or-a-campaign-can-erase-incoming-money)) 
7. New accounts can get stuck during sign-up ([1.7](#17-new-accounts-can-get-stuck-during-sign-up)) **There is no email confirmation, this is fine how it is setup I do not plan to accommodate people changing devices during setup. Might be worth just adding before creating a colony if the user has already done so in a previous account setup they never completed same with account linking and starting loan.
8. A failed request looks like an empty account ([1.8](#18-a-failed-request-looks-like-an-empty-account)), and one incomplete row empties a whole screen ([1.10](#110-one-incomplete-row-empties-a-whole-screen))
9. The dashboard keeps showing the old balance after a purchase ([1.18](#118-some-screens-dont-update-after-a-change))
10. Players can't see, change or remove their own listings ([4.1](#41-players-cant-manage-their-own-listings)) **This was an oversight that needs to be addressed

---

## 1. Bugs

### High

#### 1.1 Starting loans hand out the wrong huts, or block setup

The item ids in [account_setup_screen.dart:16](lib/screens/login/account_setup_screen.dart#L16) don't match the ids in [blockhuts.json](assets/data/blockhuts.json), which come from `valid_market_items`:

| Promised | Id used | What that id is | Correct id |
|---|---|---|---|
| Townhall | 1 | not a hut | 2 |
| Tavern | 2 | Townhall | 5 |
| Builder | 3 | Builder's Hut | 3 |
| Guardtower | 4 | Residence | 12 |
| Citizen (Residence) | 5 | Tavern | 4 |
| Warehouse | 6 | Dining Hall | 7 |
| Deliveryman (Courier) | 7 | Warehouse | 8 |

If item 1 exists, players get the wrong huts. If it doesn't, adding the items fails after the loan is already created. The player then sees "Something went wrong while finishing your setup" on every retry and can't enter the app.

**Fix:** look the id up from `minecraft_tag`, which is already in the same list. If anyone has already taken a starting loan, check their inventory.

**Seen**, both ways. **Check** the live ids:

```sql
select id, name, minecraft_tag from valid_market_items where id <= 12 order by id;
```

#### 1.2 Sales can't be delivered to a buyer who has never held the item

The seller presses Deliver and always gets "Could not send the items to the buyer. Nothing was delivered." The buyer has already paid, so the only way out is to cancel. The order test in `TODO.md` will fail this way unless the buyer already has a row for that item.

**Cause:** the transfer only updates an existing inventory row, and gives up if the buyer has none ([supabase_inventory.dart:255](lib/services/modules/supabase_inventory.dart#L255)). Nothing in the database creates that row.

The transfer also takes the seller's items and adds the buyer's in two separate requests. If the connection drops in between, the items are gone.

**Fix:** use one database function that moves the items, creates the buyer's row if needed and marks the order delivered. Add a unique constraint on `user_id` and `market_item_id` in `inventory`, which also solves 1.24.

**I would rather just have each of the needed rows created for the user on account setup. This would show alot of items in inventory with quantity 0 but since there will only be 50 something items tradable its not going to be too overwhelming

**Seen** for the failed delivery, **Code** for the lost items.

#### 1.3 Automatic fulfillment does nothing

The switch saves its setting, but nothing in the repository reads `automatic_order_fulfillment`. The app promises three things I found no code for:

- a backend system that checks orders "a few times per minute" ([orders_how_it_works_dialog.dart:22](lib/screens/order/widgets/orders_how_it_works_dialog.dart#L22))
- orders fulfilled "within 30 seconds" ([market_screen.dart:195](lib/screens/market/market_screen.dart#L195))
- delivered orders closed automatically at the deadline ([orders_how_it_works_dialog.dart:43](lib/screens/order/widgets/orders_how_it_works_dialog.dart#L43))

The switch is on by default, so sellers will wait for something that never happens. Orders that are never marked received also don't count in the GDP and tax income figures.

**Fix:** build the job, or hide the switch and correct the help until it exists.

**As said before this just hasn't been implemented but is planned

**Code.** **Check** that the job doesn't exist only in Supabase:

```sql
select jobname, schedule, command from cron.job;
```

#### 1.4 Cancelling a profile picture upload deletes the picture

Closing the file window without choosing a file saves an empty picture, then shows "Could not update your avatar." A failed upload does the same. Account setup uses the same function.

**Cause:** the upload result is saved without checking that there is one ([supabase_storage.dart:109](lib/services/modules/supabase_storage.dart#L109)).

**Fix:** stop when `url` is null, as `updateCompanyAvatar` already does.

**Seen** for cancelling, **Code** for a failed upload.

#### 1.5 Purchase windows can be closed while the purchase is running

Clicking outside the window or pressing Esc after Buy closes it, but the purchase still goes through. No message appears and the list keeps the old stock and balance, so players are likely to buy again.

This affects:

- market and hut purchases, which share one frame ([market_shared_widgets.dart:854](lib/screens/market/widgets/market_shared_widgets.dart#L854))
- bailouts ([bailout_dialog.dart:119](lib/screens/colony_management/widgets/citizens/bailout_dialog.dart#L119)). In my test the loan had moved to the owner, but the citizen's panel still offered "Bail out".
- placing a tariff ([tariff_editor_dialog.dart:79](lib/screens/colony_management/widgets/policy/tariff_editor_dialog.dart#L79)) and adding a citizen ([add_citizen_dialog.dart:57](lib/screens/colony_management/widgets/settings/add_citizen_dialog.dart#L57))

**Fix:** wrap them in `PopScope(canPop: !_isSubmitting)`, as the new listing window does ([new_product_listing_dialog.dart:250](lib/screens/market/widgets/new_product_listing_dialog.dart#L250)).

**Seen** for market, huts and taking over a loan. **Code** for tariffs and citizens.

#### 1.6 Buying huts or a campaign can erase incoming money

The app reads the balance, subtracts the price in the browser and writes the result back ([colony_buildings_section.dart:248](lib/screens/colony_management/widgets/buildings/colony_buildings_section.dart#L248), [colony_marketing_section.dart:61](lib/screens/colony_management/widgets/marketing/colony_marketing_section.dart#L61)). If a sale pays out between those steps, that money disappears. The refund after a failed purchase has the same problem.

If the connection drops after the charge, the player has paid, got nothing, and is told "you were not charged".

**Fix:** your comments already plan database functions for both. I'd do that before many players are online.

**Code.** The test copy confirmed that the whole balance is overwritten.

#### 1.7 New accounts can get stuck during sign-up

- **Email confirmation is on.** The player row can't be created yet, and that failure is ignored ([signup_screen.dart:152](lib/screens/login/signup_screen.dart#L152)). The player lands on the login page with no mention of checking their email. Nothing creates the row later. The username step still reports success ([supabase_login.dart:172](lib/services/modules/supabase_login.dart#L172)), then creating a colony fails every time.
- **The last save fails.** The error is swallowed ([supabase_login.dart:112](lib/services/modules/supabase_login.dart#L112)). The player sees the welcome message but stays on "Setting up your colony...". Their saved progress is already cleared ([account_setup_screen.dart:398](lib/screens/login/account_setup_screen.dart#L398)), so a refresh restarts setup and adds a second colony and a second set of starting items.
- **The player switches device.** Progress is stored only in the browser, so setup starts over there too.

**Fix:** create the player row with a trigger on `auth.users`. Have both save functions report whether a row changed, and clear the progress only after success. Before creating a colony, check whether the player already owns one.

**Seen** for the first two, **Code** for the third. **Check** in Supabase whether email confirmation is on.

#### 1.8 A failed request looks like an empty account

| Screen | What it says when the request fails |
|---|---|
| Market | "No items currently for sale", balance "$0.00" |
| Orders | "You have not bought anything yet." |
| Inventory | "No items in your inventory" |
| Dashboard, net worth | "No net worth history for this time range yet." |
| Dashboard, colony | "You do not own a colony yet." |

**Cause:** most of these screens have an error message ready, but the service modules return an empty list, 0 or null after an error, so it never shows. Examples: [supabase_product.dart:132](lib/services/modules/supabase_product.dart#L132), [supabase_order.dart:97](lib/services/modules/supabase_order.dart#L97), [supabase_player.dart:119](lib/services/modules/supabase_player.dart#L119).

Smaller cases with the same cause: name checks answer "already taken" ([supabase_company.dart:69](lib/services/modules/supabase_company.dart#L69)), and the tariff picker says there are no other colonies ([tariff_editor_dialog.dart:234](lib/screens/colony_management/widgets/policy/tariff_editor_dialog.dart#L234)).

**Fix:** return null on failure and show "Could not load" with a retry button. Loans, Profile and most colony tabs already handle this well.

**Seen** for the table, **Code** for the smaller cases.

#### 1.9 A short connection problem sends players to the wrong page

- If the version check fails, players see "Your app is out of date!" and stay there after the connection returns, because the page checks only once ([supabase_versioning.dart:20](lib/services/modules/supabase_versioning.dart#L20), [out_of_date_screen.dart:60](lib/screens/out_of_date_screen.dart#L60)).
- If the setup check fails in a new browser, players who finished setup are sent through it again ([supabase_login.dart:81](lib/services/modules/supabase_login.dart#L81), [main.dart:184](lib/main.dart#L184)). They can't leave, and continuing would create a second colony.

**Fix:** treat "couldn't check" differently from "no", and only redirect on a real answer.

**Seen.** Fixed in #159.

#### 1.10 One incomplete row empties a whole screen

- A listing without a name or owner empties the market for everyone, and Orders for anyone with an order on it ([supabase_product.dart:117](lib/services/modules/supabase_product.dart#L117), [product.dart:29](lib/classes/modals/product.dart#L29)).
- An item without a picture empties the inventory of everyone who holds it ([market_item.dart:16](lib/classes/modals/market_item.dart#L16)).
- One empty net worth value blanks that player's graph ([supabase_home.dart:24](lib/services/modules/supabase_home.dart#L24)).

The schema allows all of these to be null.

**Fix:** use fallback values when reading rows, and make the columns `not null`.

**Seen.**

### Medium

#### 1.11 The same items can be sold more than once

Selling to a buy listing says "Successfully fulfilled the buy listing!", but the items stay in your inventory until you press Deliver on the Orders screen. The listing still says "Can fulfill 5 / 9 (5 owned)", so you can sell the same items again and end up with an order you can't deliver ([buy_product_dialog_widget.dart:36](lib/screens/market/widgets/buy_product_dialog_widget.dart#L36)). New sell listings don't check what you hold either ([new_product_listing_dialog.dart:143](lib/screens/market/widgets/new_product_listing_dialog.dart#L143)).

**Fix:** subtract undelivered sales from the amount shown, and change the message to "Sold. Deliver it from the Orders screen."

**Seen** for buy listings, **Code** for new listings. Fixed in #161.

#### 1.12 You can try to buy your own listing, and failures give no reason

The window says "You can buy up to 64 of 64 listed", then "Purchase failed. Please try again." The database does send a reason ("You cannot order from your own listing"), but the app drops it ([supabase_order.dart:69](lib/services/modules/supabase_order.dart#L69)). "Only 3 left on this listing" and "This loan is over your borrowing limit" get lost the same way ([supabase_loan.dart:155](lib/services/modules/supabase_loan.dart#L155)).

**Fix:** mark your own listings and disable Buy on them. Show the database's message for other failures.

**Seen** for your own listing, **Code** for the others.

#### 1.13 Buy and Sell in the inventory window do nothing

Both are visible and clickable, with only a TODO behind them ([inventory_item_dialog_widget.dart:467](lib/screens/inventory/widgets/widgets/inventory_item_dialog_widget.dart#L467)). Hide them until they work. **Seen.**

#### 1.14 Inventory amounts are cut off

In a 1280 px wide window, "x412" reads "x41" and "x640" reads "x64", because the grid always has 10 columns ([view_inventory_screen.dart:173](lib/screens/inventory/view_inventory_screen.dart#L173)).

**Fix:** use `SliverGridDelegateWithMaxCrossAxisExtent` and keep the amount on one line. **Seen.**

#### 1.15 Rates over the limit are saved as the maximum

Typing 999 and pressing "Place tariff" saved a 300% tariff with no warning. The tax field also changes 250 to 100. Leaving the field corrects the number, and the same click then saves it ([rate_percent_input.dart:74](lib/screens/colony_management/widgets/policy/rate_percent_input.dart#L74)).

**Fix:** keep what was typed, show the limit and disable the button. **Seen.**

#### 1.16 The dashboard can hide overdue orders

Each order card shows the four newest open orders, so overdue ones drop off first. "Orders To Fulfil" also spends places on orders you have already delivered ([orders_summary_card.dart:76](lib/screens/home/widgets/orders_summary_card.dart#L76)).

**Fix:** sort overdue first, then by deadline, and leave out delivered orders for sellers. **Seen.**

#### 1.17 Market search misses items by their real name

Searching "cooked beef" doesn't find a Cooked Beef listing titled "TestMiner steaks". Only the title and the tag (`cooked_beef`) are searched ([market_screen.dart:313](lib/screens/market/market_screen.dart#L313)).

**Fix:** also match `product.marketItem.name`. **Seen.** Fixed in #168.

#### 1.18 Some screens don't update after a change

- **The dashboard** keeps its old balance, orders and loans when you come back from another screen. After I bought one Iron Ingot, the market showed $12,444.25 but the dashboard still said $12,450.75. It stays loaded underneath the other screens and only updates with its refresh button ([home_screen.dart:48](lib/screens/home/home_screen.dart#L48)). **Seen.**
- **Citizens** doesn't show a citizen you just added. It compares the old and new population, but both come from the same object ([colony_citizens_section.dart:58](lib/screens/colony_management/widgets/citizens/colony_citizens_section.dart#L58)). **Seen.**
- **Loans** keeps the old pledge and auto-pay if you return with the browser's Back button. It only reloads after the in-app one ([loan_screen.dart:273](lib/screens/loan/loan_screen.dart#L273)). **Seen.**
- **The colony header** keeps the reputation it had when the dashboard loaded, even after refreshing Economy ([home_screen.dart:178](lib/screens/home/home_screen.dart#L178)). A bailout also doesn't update an Economy tab that is already open. **Code.**

**Fix:** reload the dashboard when it becomes visible again (a `RouteObserver` and `didPopNext`), and Loans whenever the loan page closes. Give the colony tabs a change counter like `_historyRevision` in Policy.


#### 1.21 Renaming a colony can report success when it failed

If the save fails, the app still shows the new name and says "Colony renamed" ([colony_settings_section.dart:84](lib/screens/colony_management/widgets/settings/colony_settings_section.dart#L84)).

**Fix:** have `updateCompanyName` return whether a row changed. **Code.**

#### 1.22 Price chart times are shifted

The code takes the UTC hour and treats it as local time ([supabase_inventory.dart:75](lib/services/modules/supabase_inventory.dart#L75)). In New York, a noon sale shows at 5 PM.

**Fix:** call `.toLocal()` before grouping by hour. **Code.**

#### 1.23 Long lists stop at 1,000 rows

Supabase returns at most 1,000 rows per request by default. The market loads every listing ever made, including sold-out ones, so older listings will eventually vanish ([supabase_product.dart:106](lib/services/modules/supabase_product.dart#L106)). The item picker has the same limit, and a modpack can easily have more items than that ([supabase_inventory.dart:89](lib/services/modules/supabase_inventory.dart#L89)).

**Fix:** only request listings with stock left, and load in pages. **Code.** **Check** "Max rows" in the Supabase API settings.

#### 1.24 Duplicate inventory rows block deliveries

The market adds up rows for the same item, but Orders only looks at the first one ([order_inventory_lookup.dart:10](lib/classes/order_inventory_lookup.dart#L10)). A player with rows of 40 and 30 can't deliver 64. Duplicates appear when setup runs twice (1.7), or when a lookup fails during a hut purchase ([colony_buildings_section.dart:271](lib/screens/colony_management/widgets/buildings/colony_buildings_section.dart#L271)).

**Fix:** the unique constraint from 1.2. **Code.**

### Low

- "Total Interest Paid" is the interest charged so far, even if nothing has been paid ([view_loan_screen.dart:336](lib/screens/loan/view/view_loan_screen.dart#L336)). **Code**
- If your tariffs fail to load, Add tariff offers colonies you already tariff, and choosing one replaces its rate ([colony_policy_section.dart:131](lib/screens/colony_management/widgets/policy/colony_policy_section.dart#L131)). **Code**
- On narrow windows the side menu is still open when you return to the dashboard ([home_navigation_bar.dart:205](lib/screens/home/widgets/home_navigation_bar.dart#L205)). **Seen**
- Sorting citizens by latest next payment puts those without a loan first ([citizens_table.dart:250](lib/screens/colony_management/widgets/citizens/citizens_table.dart#L250)). **Code**
- A citizen's panel counts sold-out listings, but the table doesn't ([citizen_detail_panel.dart:74](lib/screens/colony_management/widgets/citizens/citizen_detail_panel.dart#L74)). **Code**
- Items you have run out of stay in the inventory as "x0". **Seen**
- New players see no net worth until their first saved history point ([supabase_home.dart:18](lib/services/modules/supabase_home.dart#L18)). **Code**
- Cancelling a colony picture upload shows an error, though nothing is lost ([colony_identity_card.dart:68](lib/screens/colony_management/widgets/settings/colony_identity_card.dart#L68)). **Seen**
- Uploads keep the original file name, and Supabase may refuse characters such as `#` or accents ([supabase_storage.dart:25](lib/services/modules/supabase_storage.dart#L25)). **Code**, not tested
- The version number is written in two files ([main.dart:28](lib/main.dart#L28), [out_of_date_screen.dart:5](lib/screens/out_of_date_screen.dart#L5)). If they differ, the out-of-date page can't send players back to the app. **Code.** Fixed in #159.

---

## 2. Uncaught exceptions

No screen crashed, even with every request failing or with empty values in the database. The first three below come from leaving a screen while something is still running. The player sees no error message. It only appears in the browser console.

#### 2.1 Leaving the colony screen while a change is saving

Rename the colony on a slow connection and press Back: "setState() called after dispose()". The rename is saved. Changing the tax rate, the picture or the population takes the same route ([colony_dashboard.dart:175](lib/screens/colony_management/widgets/colony_dashboard.dart#L175)).

**Fix:**

```dart
void _updateColony(void Function(Company colony) applyEdit) {
  applyEdit(widget.colony);
  if (mounted) setState(() {});
}
```

**Seen.**

#### 2.2 "Manage loans" after leaving the colony screen

After you take over a loan, the message stays for 8 seconds. If you leave the colony first, pressing its button throws "This widget has been unmounted" and nothing opens ([colony_citizens_section.dart:253](lib/screens/colony_management/widgets/citizens/colony_citizens_section.dart#L253)).

**Fix:** store `GoRouter.of(context)` before showing the message, and use that in the button. **Seen.**

#### 2.3 The same pattern in two more places

Launching a campaign and leaving ([colony_marketing_section.dart:141](lib/screens/colony_management/widgets/marketing/colony_marketing_section.dart#L141)), and leaving Loans before an opened loan reports back ([loan_screen.dart:273](lib/screens/loan/loan_screen.dart#L273)). Both need a `mounted` check. **Code.**

#### 2.4 A failed start leaves a white page

If `Supabase.initialize` throws, `runApp` is never reached ([main.dart:31](lib/main.dart#L31)). There is also no global error handler, so you never hear about crashes players run into.

**Fix:** catch it and show a "Could not start, reload" page. Set `FlutterError.onError` and `PlatformDispatcher.instance.onError`. **Code.**

#### 2.5 Refreshing a loan opened from the dashboard

This one is a dead end, not a crash. The page says "No loan data available." because the loan is only passed in memory ([home_screen.dart:184](lib/screens/home/home_screen.dart#L184), [view_loan_screen.dart:714](lib/screens/loan/view/view_loan_screen.dart#L714)).

**Fix:** put the loan's id in the address and load it. **Seen.**

---

## 3. Clunky UI

I saw all of these in the test copy unless marked otherwise.

#### 3.3 Price charts are covered in numbers

Every point has a marker and an unrounded label such as "4.787612", and they overlap. Pass `showDataLabels: false` ([linegraph_1_widget.dart:30](lib/common_widgets/linegraph_1_widget.dart#L30)) and round the tooltip to cents.

#### 3.4 Errors appear dimmed behind the open window

A failed purchase shows its message at the bottom of the page, under the dark layer, for 2 seconds. Show it inside the window, as the hut purchase does ([blockhut_purchase_dialog.dart:94](lib/screens/colony_management/widgets/buildings/blockhut_purchase_dialog.dart#L94)).

#### 3.5 The loan confirmation leaves out what the loan costs

It shows the weekly payment but not the interest rate or the total to repay. It also stretches across the whole window, with labels on the far left and amounts on the far right ([confirm_loan_creation_dialog_widget.dart:59](lib/screens/loan/create/widgets/confirm_loan_creation_dialog_widget.dart#L59)). Limit it to about 420 px and add both figures. The fixed-rate switch should also say that it raises the rate.

#### 3.6 The market has four names for the same two modes

"Buy Items / Sell Items", "Items For Sale / Items Wanted", "For Sale and Buying", and "Selling Listings (Emerald Green) / Buying Listings (Diamond Blue)" next to a dot of the other colour ([market_screen.dart:842](lib/screens/market/market_screen.dart#L842)). Pick one pair and drop the colour names. Fixed in #168.

#### 3.7 The loan page shows misleading amounts

- "Next Installment Remaining $0.00" only means the pledge covers it. Nothing has been paid yet ([view_loan_screen.dart:357](lib/screens/loan/view/view_loan_screen.dart#L357)).
- "Grace Period" is a date with no explanation. **This was a feature that I never ended up using
- Paid-off loans still show auto-pay, a pledge and a next due date, and stay under "Your Current Loans".

#### 3.8 "Citizens" and "players" mean different things

The Citizens tab says 4 (owner, players and AI). Settings and the header say 3 for the same colony, because they count AI only. The player overview counts AI citizens as players ([colony_roster_list.dart:170](lib/screens/player_overview/widgets/colony_roster_list.dart#L170)). Write "AI citizens" wherever that is what's counted.

#### 3.9 The starting loan cards don't show the cost

They say "1000 principal" with no $, no weekly payment and no interest rate, and don't mention that auto-pay is on ([loan_option_card.dart:81](lib/screens/login/widgets/account_setup/loan_option_card.dart#L81)). "Citizen Hut" and "Deliveryman Hut" are called Residence and Courier's Hut elsewhere.

#### 3.10 Money and dates are written in different ways

Loan pages use "$5000.00" and "2026-12-31". Other screens use "$12,450.75" and "Dec 31, 2026" ([view_loan_screen.dart:811](lib/screens/loan/view/view_loan_screen.dart#L811)).

#### 3.11 Default purple shows through

The theme only sets the font ([main.dart:206](lib/main.dart#L206)), so window backgrounds, Cancel buttons, the date picker and the 404 page use Flutter's purple. Add `colorScheme: ColorScheme.fromSeed(seedColor: AppColors.diamondBlueDark)`.

#### 3.12 Order cards and inventory tiles look smudged

The shadow is painted over the white, because the box has no colour of its own ([order_card.dart:77](lib/screens/order/widgets/order_card.dart#L77), [inventory_item_grid_tile.dart:33](lib/screens/inventory/widgets/inventory_item_grid_tile.dart#L33)). Give the box a colour and use `Ink`, or drop the shadow.

#### 3.13 Some text is too light

The bright teal on "Refresh" in Loans and Inventory has a contrast of 1.5:1 on white, where 4.5:1 is the usual minimum. White text on that teal, as on "Save Pledge", is just as faint. `AppColors.diamondBlueDark` reaches 3.7:1, which is much better but still a little low for small text.

#### 3.14 Smaller things

- Your own listings and sold-out listings look like any other.
- Finished orders still show "Deadline" instead of when they were completed ([order_card.dart:185](lib/screens/order/widgets/order_card.dart#L185)).
- The dashboard calls GDP "Evaluation" ([colony_summary_card.dart:80](lib/screens/home/widgets/colony_summary_card.dart#L80)).
- The tax help says tax goes "to your colony", but it goes to the owner's own balance ([policy_help_content.dart:32](lib/screens/colony_management/widgets/policy/policy_help_content.dart#L32)).
- Inflation always has an upward arrow, even when it falls ([economy_metrics_card.dart:42](lib/screens/home/widgets/economy_metrics_card.dart#L42)). **Code**
- A tooltip reads "Change over the all time" ([economy_summary_row.dart:126](lib/screens/colony_management/widgets/economy/economy_summary_row.dart#L126)). **Code**
- A negative net worth fills the area above the line, which looks upside down.
- Players without a colony show "—" for debt and net worth ([player_overview_screen.dart:138](lib/screens/player_overview/player_overview_screen.dart#L138)).
- "Refresh" in Marketing has a → arrow, like a link to another page.
- The inventory has two refresh buttons.
- The app calls itself MineExchange on screen but EconomyCraft in the browser tab, and its description is still "A new Flutter project." ([index.html:21](web/index.html#L21), [manifest.json](web/manifest.json)). **Code**
- Server Info says "other then" instead of "other than" ([server_rules_info.dart:19](lib/classes/server_rules_info.dart#L19)).

---

## 4. Clunky UX

#### 4.1 Players can't manage their own listings

Once posted, a listing can't be found in one place, edited or removed. A typing mistake in the price stays up until someone buys it.

Add a "My listings" page. `deleteProduct` already exists, but `updateProduct` writes two columns that are gone. Before adding removal, make Orders use the `market_item_id` stored on the order. Otherwise orders on a removed listing can't be delivered ([order_inventory_lookup.dart:7](lib/classes/order_inventory_lookup.dart#L7)).

#### 4.3 The menu only exists on the dashboard

Going from Market to Orders means going back to the dashboard first. Put the menu around all screens with a `ShellRoute`.

#### 4.6 Posting a listing doesn't help you fill it in

Selling doesn't show how many you hold. Buying doesn't show the total cost or your balance. The item list isn't sorted and starts with colony huts. Each item you pick downloads the whole market again ([new_product_listing_dialog.dart:94](lib/screens/market/widgets/new_product_listing_dialog.dart#L94)). Fixed in #161.

#### 4.7 Prices are hard to compare

The market can't be sorted, the price with tax only shows after opening a listing, and the list jumps back to the top after every purchase ([market_screen.dart:665](lib/screens/market/market_screen.dart#L665)). Add sorting, show the final price in the list, and keep the old list on screen while it reloads, as `FutureContent` does. Fixed in #168.

#### 4.9 In-game commands are never explained

The inventory says "Deposit items in-game" but not how ([view_inventory_screen.dart:225](lib/screens/inventory/view_inventory_screen.dart#L225)). Show `/inventory deposit`, `/inventory claim` and `/withdraw <amount>`, with copy buttons.

#### 4.10 Account setup has some traps

- The username list includes names other players have already claimed. Picking one only gives "Could not save your Minecraft username. Please try again."
- Typing your full name isn't enough. Continue stays off until you pick it from the list.
- There is no way back and no log out, so a wrong name or account can't be corrected.
- The colony page warns that the in-game name must match exactly, "or the two will not be linked" ([setup_colony_page.dart:108](lib/screens/login/widgets/account_setup/setup_colony_page.dart#L108)). Settings lets you rename the colony without that warning, and I found nothing in the game scripts that uses the colony's name. Either the warning is wrong, or Rename needs it too.

#### 4.11 Dead ends

- The 404 and out-of-date pages have no button ([error_screen.dart:10](lib/screens/error_screen.dart#L10)).
- A player without a colony is told so, but can't create one ([colony_management_screen.dart:60](lib/screens/colony_management/colony_management_screen.dart#L60)).
- Four messages say to contact support or an admin, without a name or link.

#### 4.12 Booking a campaign takes guesswork

The planner never shows your balance, and "You don't have enough money" only appears after you confirm. One-day campaigns can't be picked, because the end date isn't counted ([campaign_planner_card.dart:299](lib/screens/colony_management/widgets/marketing/campaign_planner_card.dart#L299)). The date picker fills the whole screen.

#### 4.13 Smaller things

- Cancelling an order doesn't say that the buyer is refunded in full ([order_selection_screen.dart:264](lib/screens/order/order_selection_screen.dart#L264)).
- The loan amount starts at an odd number such as $3172.30, and changes what you type without telling you.
- Order rows on the dashboard can't be clicked.
- Every page change waits for a version check ([main.dart:126](lib/main.dart#L126)).

---

## 5. Suggestions

### For players

1. **Counters in the menu** for orders to deliver and loans due. This is a cheap first step before real notifications.
2. **A money history** listing sales, purchases, taxes and loan payments. Balances currently change with no explanation. The unused `transactions` table could be a starting point.
3. **Sell from the inventory**, with the item and amount already filled in. The buttons are already there (1.13).
4. **Show how a listing compares with the usual price**, such as "12% below average". You already store the sale history. Done in #168.

### For the code

1. **Move delivery, huts and campaigns into database functions** (1.2, 1.6). This removes the bugs that lose items or money.
2. **Handle failed requests in one way everywhere** (1.8), using `FutureContent`.
3. **Use one colour scheme and one money and date format** (3.10, 3.11).
4. **Set package versions.** Almost every package in [pubspec.yaml](pubspec.yaml) is `any`, so the next `flutter pub upgrade` can bring in breaking versions. Use the ones from `pubspec.lock`, such as `go_router: ^13.2.5`.
5. **Keep the player's id in memory.** Opening the dashboard makes 15 requests, and 5 of them look up that same id.
6. **Replace the template test.** 13 tests pass. `widget_test.dart` fails because it is still Flutter's counter example.
7. **Remove old TODO comments.** Three ask you to run SQL files that `TODO.md` marks as done ([supabase_loan.dart:251](lib/services/modules/supabase_loan.dart#L251), [supabase_loan.dart:281](lib/services/modules/supabase_loan.dart#L281), [supabase_player.dart:301](lib/services/modules/supabase_player.dart#L301)).
8. **Remove unused code.** Nothing outside `legacy/` uses these module functions:
   - company: `getCompanies`, `getCompanyById`, `getCompanyOwnerId`, `isCompanyOwner`, `getCompaniesByUser`, `getColonyReputationEvents`
   - home: `getOrdersForUsersCompanies`
   - loan: `resetLoanMissedPayments`, `decreaseLoanPrincipal`
   - player: `getUserDeliveryAddress`, `getUserBalanceForUserRowId`, `getUserName`, `getUserAvatar`, `getUsersOwedAmount`, `getPlayerNameByUserRowID`, `calculateUsersAvgWeeklyIncome`
   - product: `addProductToCompany`, `updateProduct`, `deleteProduct` (keep it for 4.1), `getProductsByCompanyId`, `getProductPrice`, `subtractProductQuantity`, `isProductOwner`, `getNonMarketItems`
   - storage: `addProductAvatar`

---

## What I couldn't check

- **The weekly loan job.** Nothing in the repository collects payments, charges interest or counts missed payments. The query in 1.3 shows whether it exists in Supabase.
- **The live database**, including its access rules, which aren't in `schema/`. My fake backend imitated your SQL functions, so results marked Seen are about the app, not the database.
- **Real file uploads**, and any browser other than Chrome.
