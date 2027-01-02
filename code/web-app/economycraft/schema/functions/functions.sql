-- Every function in the Supabase database, exported 2026-12-27.
-- For reference only: a readable copy of functions.json, grouped by status.
-- Checked against the tables in ../supabase.sql.
--
-- CURRENT
-- Use these.
--   process_order                       Places an order: charges the buyer, pays the seller
--                                       and both colony owners. Source: order_payments.sql
--   refund_order                        Cancels an undelivered order and reverses its
--                                       payments. Source: order_payments.sql
--   create_loan                         Adds a loan and pays it into the player's balance.
--                                       Written 2026-12-29, after this export. Source:
--                                       create_loan.sql
--   bail_out_loan                       Pays a citizen's loan from the colony owner's
--                                       balance. Source: bail_out_loan.sql
--   get_max_weekly_payment              What the player can still pay weekly on a new loan.
--                                       Uses loan_payment_room and loan_weekly_payment.
--                                       Source: create_loan.sql
--   add_inventory_items                 Adds items to the signed-in player's inventory, found
--                                       by minecraft_tag. Written 2027-01-01, after this
--                                       export. Source: inventory_rows.sql
--   deliver_order                       Moves an order's items to the buyer and marks it
--                                       delivered. Written 2027-01-01, after this export.
--                                       Source: atomic_actions.sql
--   buy_hut                             Charges the player and adds building huts to their
--                                       inventory. Source: atomic_actions.sql
--   launch_ad_campaign                  Charges the colony's owner, books the campaign and logs
--                                       it. Source: atomic_actions.sql
--   create_inventory_for_player,        Triggers that give every player a row for every market
--   create_inventory_for_market_item    item. Source: inventory_rows.sql
--   clean_market_item                   Trigger that trims new market items. Source:
--                                       inventory_rows.sql
--   record_company_history              Daily colony snapshot, scheduled 00:05 UTC. Source:
--                                       company_history_cron.sql
--   get_colony_trade                    Trade totals for the Economy tab, owner only. Written
--                                       2026-12-28, after this export. Source: colony_trade.sql
--   get_usual_prices                    Average sale price per item over recent days, for the
--                                       market. Written 2027-01-02, after this export.
--                                       Source: market_prices.sql
--   update_order_completion_date        Trigger on orders: sets completed_at when received
--                                       becomes true
--   seven_days_from_now_est             Default for orders.order_timeout
--
-- REPLACED
-- These ignore taxes. No longer called by the app, so they can be dropped.
--   create_order_player                 Replaced by process_order
--   create_product_sell_order           Replaced by process_order
--   cancel_order                        Replaced by refund_order
--
-- BROKEN, STILL CALLED
-- These fail because they use columns that no longer exist.
--   create_order_ai                     products.company_id, orders.company_id. Called by
--                                       AI.py. Replaced by process_order
--   complete_ai_orders                  orders.company_id. Called by supabase_assistant.py.
--                                       Never moved money
--   user_owns_product_company           products.company_id. Called by supabase_product.dart,
--                                       which then returns false
--
-- SHARES (DEPRECATED)
-- The stock market is no longer part of the simulation. Ignore these.
--   update_shares_on_evaluation_change  Trigger function; its trigger was removed 2026-12-27
--   purchase_share                      Called by supabase_share.dart. Overwrites
--                                       companies.evaluation, which now holds GDP
--   purchase_list_of_shares             Called by buy_order_manager.py. Runs purchase_share
--                                       for each share
--   bulk_update_shares                  Called by AI.py
--   split_share_public                  Called by supabase_share.dart
--   make_payments                       Called by dividend_manager.py. Runs
--                                       transfer_money_force for each payment
--   transfer_money_force                Used by make_payments. Can leave the payer below zero
--
-- NOT CALLED BY ANY PROJECT CODE
-- They may still be scheduled in Supabase (select * from cron.job).
--   log_daily_company_history           Replaced by record_company_history. Must not run
--                                       alongside it: owner_debt and citizen_debt would stay
--                                       null
--   log_all_share_values                Copies every share value into share_history
--   update_networth_history             Records net worth. Rewritten 2026-12-29, after this
--                                       export: cash minus loan debt. Source:
--                                       networth_history.sql
--   update_all_user_networths           Same as update_networth_history, rewritten with it
--   weekly_account_interest             Adds 1% to every balance, rounded to whole dollars
--   modify_company_reputation           Adds or subtracts, kept between 0 and 1000
--   increase_company_reputation         Capped at 1000
--   decrease_company_reputation         Stops at 0
--   transfer_money                      Fails if the payer cannot afford it
--
-- BROKEN AND NOT CALLED
-- These use columns that no longer exist.
--   set_order_company_id_from_product   products.company_id. Trigger function, no longer
--                                       attached
--   log_daily_share_history             shares.value, shares.original_stock, shares.is_public
--   update_private_company_evaluations  companies.is_public, orders.company_id
--   update_daily_income                 users.daily_income
--   update_users_money                  users.daily_income


-- ── Current ─────────────────────────────────────────────────────────────────────

-- process_order: see order_payments.sql (changed 2027-01-02: rerun that file to update the live version)

-- refund_order: see order_payments.sql (identical to the live version)

-- record_company_history: see company_history_cron.sql (identical to the live version)

CREATE OR REPLACE FUNCTION public.update_order_completion_date()
RETURNS trigger
LANGUAGE plpgsql
AS $function$
BEGIN
  -- Check if 'complete' status actually changed to true
  IF NEW.received IS DISTINCT FROM OLD.received AND NEW.received = TRUE THEN
    NEW.completed_at := CURRENT_DATE;
  END IF;

  RETURN NEW;
END;
$function$;

CREATE OR REPLACE FUNCTION public.seven_days_from_now_est()
RETURNS timestamp with time zone
LANGUAGE plpgsql
STABLE
AS $function$
begin
  return ((now() at time zone 'UTC') + interval '7 days') at time zone 'America/New_York';
end;
$function$;


-- ── Replaced ────────────────────────────────────────────────────────────────────

CREATE OR REPLACE FUNCTION public.create_order_player(input_user_uuid uuid, input_product_id bigint, input_quantity bigint, input_delivery_address text)
RETURNS void
LANGUAGE plpgsql
AS $function$
DECLARE
  user_row users%ROWTYPE;
  product_row products%ROWTYPE;
  total_payment double precision;
BEGIN
  -- Start transaction logic
  BEGIN
    -- Lock and retrieve user
    SELECT * INTO user_row
    FROM users
    WHERE user_id = input_user_uuid
    FOR UPDATE;

    IF NOT FOUND THEN
      RAISE EXCEPTION 'User with UUID % does not exist', input_user_uuid;
    END IF;

    -- Lock and retrieve product
    SELECT * INTO product_row
    FROM products
    WHERE id = input_product_id
    FOR UPDATE;

    IF NOT FOUND THEN
      RAISE EXCEPTION 'Product with ID % does not exist', input_product_id;
    END IF;

    IF input_quantity > product_row.quantity THEN
      RAISE EXCEPTION 'Ordered quantity (%) exceeds available stock (%) for product ID %',
        input_quantity, product_row.quantity, input_product_id;
    END IF;

    total_payment := product_row.price * input_quantity;

    IF user_row.money IS NULL OR user_row.money < total_payment THEN
      RAISE EXCEPTION 'User does not have enough funds (has: %, needs: %)',
        user_row.money, total_payment;
    END IF;

    -- Insert the order
    INSERT INTO orders (
      product_id,
      seller_id,
      quantity,
      payment,
      user_id
    ) VALUES (
      input_product_id,
      product_row.user_id,
      input_quantity,
      total_payment,
      user_row.id
    );

    -- Deduct funds from buyer
    UPDATE users
    SET money = money - total_payment
    WHERE id = user_row.id;

    -- Credit funds to company owner (if any)
    IF product_row.user_id IS NOT NULL THEN
      UPDATE users
      SET money = money + total_payment
      WHERE id = product_row.user_id;
    END IF;

    -- Deduct product quantity
    UPDATE products
    SET quantity = quantity - input_quantity
    WHERE id = input_product_id;

  EXCEPTION WHEN OTHERS THEN
    RAISE NOTICE 'Transaction failed: %', SQLERRM;
    RAISE;
  END;
END;
$function$;

CREATE OR REPLACE FUNCTION public.create_product_sell_order(input_user_id smallint, input_product_id bigint, input_quantity bigint)
RETURNS void
LANGUAGE plpgsql
AS $function$
DECLARE
  user_row users%ROWTYPE;
  product_row products%ROWTYPE;
  total_payment double precision;
BEGIN
  -- Start transaction logic
  BEGIN
    -- Lock and retrieve product
    SELECT * INTO product_row
    FROM products
    WHERE id = input_product_id
    FOR UPDATE;

    IF NOT FOUND THEN
      RAISE EXCEPTION 'Product with ID % does not exist', input_product_id;
    END IF;

    -- Lock and retrieve user
    SELECT * INTO user_row
    FROM users
    WHERE id = product_row.user_id
    FOR UPDATE;

    IF NOT FOUND THEN
      RAISE EXCEPTION 'User with UUID % does not exist', product_row.user_id;
    END IF;

    IF input_quantity > product_row.quantity THEN
      RAISE EXCEPTION 'Ordered quantity (%) exceeds available stock (%) for product ID %',
        input_quantity, product_row.quantity, input_product_id;
    END IF;

    total_payment := product_row.price * input_quantity;

    IF user_row.money IS NULL OR user_row.money < total_payment THEN
      RAISE EXCEPTION 'User does not have enough funds (has: %, needs: %)',
        user_row.money, total_payment;
    END IF;

    -- Insert the order
    INSERT INTO orders (
      product_id,
      seller_id,
      quantity,
      payment,
      user_id
    ) VALUES (
      input_product_id,
      input_user_id,
      input_quantity,
      total_payment,
      user_row.id
    );

    -- Deduct funds from buyer
    UPDATE users
    SET money = money - total_payment
    WHERE id = user_row.id;

    -- Credit funds to input seller
    IF input_user_id IS NOT NULL THEN
      UPDATE users
      SET money = money + total_payment
      WHERE id = input_user_id;
    END IF;

    -- Deduct product quantity
    UPDATE products
    SET quantity = quantity - input_quantity
    WHERE id = input_product_id;

  EXCEPTION WHEN OTHERS THEN
    RAISE NOTICE 'Transaction failed: %', SQLERRM;
    RAISE;
  END;
END;
$function$;

CREATE OR REPLACE FUNCTION public.cancel_order(order_row_id bigint)
RETURNS void
LANGUAGE plpgsql
AS $function$
DECLARE
  order_payment DOUBLE PRECISION;
  buyer_user_id SMALLINT;
  seller_user_id SMALLINT;
  product_row_id BIGINT;
  order_quantity BIGINT;
BEGIN
  -- Get order details
  SELECT payment, user_id, seller_id, product_id, quantity
  INTO order_payment, buyer_user_id, seller_user_id, product_row_id, order_quantity
  FROM public.orders
  WHERE id = order_row_id;

  -- Ensure the order exists
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Order with ID % does not exist', order_row_id;
  END IF;

  -- Refund buyer (add money)
  UPDATE public.users
  SET money = money + order_payment
  WHERE id = buyer_user_id;

  -- Charge company owner (subtract money, allow negative)
  UPDATE public.users
  SET money = money - order_payment
  WHERE id = seller_user_id;

  -- Restore product quantity
  UPDATE public.products
  SET quantity = order_quantity + quantity
  WHERE id = product_row_id;

  -- Delete the order
  DELETE FROM public.orders
  WHERE id = order_row_id;
END;
$function$;


-- ── Broken, still called ───────────────────────────────────────────────────────

CREATE OR REPLACE FUNCTION public.create_order_ai(input_row_id integer, input_product_id integer, input_quantity integer, input_delivery_address text)
RETURNS void
LANGUAGE plpgsql
AS $function$
DECLARE
  user_row users%ROWTYPE;
  product_row products%ROWTYPE;
  company_row companies%ROWTYPE;
  total_payment double precision;
BEGIN
  -- Start transaction logic
  BEGIN
    -- Lock and retrieve user
    SELECT * INTO user_row
    FROM users
    WHERE id = input_row_id
    FOR UPDATE;

    IF NOT FOUND THEN
      RAISE EXCEPTION 'User with UUID % does not exist', input_row_id;
    END IF;

    -- Lock and retrieve product
    SELECT * INTO product_row
    FROM products
    WHERE id = input_product_id
    FOR UPDATE;

    IF NOT FOUND THEN
      RAISE EXCEPTION 'Product with ID % does not exist', input_product_id;
    END IF;

    IF input_quantity > product_row.quantity THEN
      RAISE EXCEPTION 'Ordered quantity (%) exceeds available stock (%) for product ID %',
        input_quantity, product_row.quantity, input_product_id;
    END IF;

    total_payment := product_row.price * input_quantity;

    IF user_row.money IS NULL OR user_row.money < total_payment THEN
      RAISE EXCEPTION 'User does not have enough funds (has: %, needs: %)',
        user_row.money, total_payment;
    END IF;

    -- Lock and retrieve company
    SELECT * INTO company_row
    FROM companies
    WHERE id = product_row.company_id
    FOR UPDATE;

    IF NOT FOUND THEN
      RAISE EXCEPTION 'Company offering product ID % not found', input_product_id;
    END IF;

    -- Insert the order
    INSERT INTO orders (
      product_id,
      company_id,
      delivery_address,
      quantity,
      payment,
      user_id
    ) VALUES (
      input_product_id,
      product_row.company_id,
      input_delivery_address,
      input_quantity,
      total_payment,
      user_row.id
    );

    -- Deduct funds from buyer
    UPDATE users
    SET money = money - total_payment
    WHERE id = user_row.id;

    -- Credit funds to company owner (if any)
    IF company_row.user_id IS NOT NULL THEN
      UPDATE users
      SET money = money + total_payment
      WHERE id = company_row.user_id;


    END IF;

    -- Deduct product quantity
    UPDATE products
    SET quantity = quantity - input_quantity
    WHERE id = input_product_id;

  EXCEPTION WHEN OTHERS THEN
    RAISE NOTICE 'Transaction failed: %', SQLERRM;
    RAISE;
  END;
END;
$function$;

CREATE OR REPLACE FUNCTION public.complete_ai_orders()
RETURNS void
LANGUAGE plpgsql
AS $function$
DECLARE
  ord RECORD;
BEGIN
  FOR ord IN
    SELECT o.id
    FROM orders o
    JOIN users u_order ON o.user_id = u_order.id
    JOIN companies c ON o.company_id = c.id
    JOIN users u_company ON c.user_id = u_company.id
    WHERE u_order.ai IS TRUE AND u_company.ai IS TRUE
  LOOP
    UPDATE orders
    SET complete = true,
        received = true
    WHERE id = ord.id;
  END LOOP;
END;
$function$;

CREATE OR REPLACE FUNCTION public.user_owns_product_company(product_id bigint, user_uuid uuid)
RETURNS boolean
LANGUAGE plpgsql
AS $function$
declare
  result boolean := false;
begin
  select true into result
  from products p
  join companies c on p.company_id = c.id
  join users u on c.user_id = u.id
  where p.id = product_id and u.user_id = user_uuid;

  return result;
end;
$function$;


-- ── Shares (deprecated) ─────────────────────────────────────────────────────────

CREATE OR REPLACE FUNCTION public.update_shares_on_evaluation_change()
RETURNS trigger
LANGUAGE plpgsql
AS $function$
BEGIN
  -- Only proceed if the evaluation changed and company is not public
  IF NEW.evaluation <> OLD.evaluation AND NEW.is_public = FALSE THEN
    UPDATE company_share
    SET value = NEW.evaluation
    WHERE company_id = NEW.id;
  END IF;

  RETURN NEW;
END;
$function$;

CREATE OR REPLACE FUNCTION public.purchase_share(buyer_id smallint, input_share_id bigint)
RETURNS void
LANGUAGE plpgsql
AS $function$
DECLARE
  share_record RECORD;
  seller_id smallint;
BEGIN
  -- Lock the share row FOR UPDATE to prevent race conditions
  SELECT * INTO share_record
  FROM shares
  WHERE id = input_share_id
  FOR UPDATE;

  -- Check if the share is purchasable
  IF NOT share_record.purchasable THEN
    RAISE EXCEPTION 'This share is not for sale.';
  END IF;

  -- Ensure there is a current owner
  IF share_record.user_id IS NULL THEN
    RAISE EXCEPTION 'This share does not currently have an owner.';
  END IF;

  seller_id := share_record.user_id;

  -- Prevent user from buying their own share
  IF seller_id = buyer_id THEN
    RAISE EXCEPTION 'Cannot purchase your own share.';
  END IF;

  -- Check if buyer has enough money
  PERFORM 1
  FROM users
  WHERE id = buyer_id AND money >= share_record.sale_price;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Buyer does not have enough funds.';
  END IF;

  -- Deduct from buyer, add to seller
  UPDATE users
  SET money = money - share_record.sale_price
  WHERE id = buyer_id;

  UPDATE users
  SET money = money + share_record.sale_price
  WHERE id = seller_id;

  -- Transfer ownership of share
  UPDATE shares
  SET user_id = buyer_id,
      purchasable = false,
      purchased_price = share_record.sale_price
  WHERE id = input_share_id;

  -- Log the transaction
  INSERT INTO transactions (payer_id, payee_id, amount)
  VALUES (buyer_id, seller_id, share_record.sale_price);

  -- If share is public, update all shares of same company
  IF TRUE THEN
    UPDATE company_share
    SET value = share_record.sale_price
    WHERE company_id = share_record.company_id;
  END IF;

  -- If share is public, update evaluation of same company
  IF TRUE THEN
    UPDATE companies
    SET evaluation = share_record.sale_price/share_record.stake
    WHERE id = share_record.company_id;
  END IF;

EXCEPTION WHEN OTHERS THEN
  RAISE NOTICE 'Transaction failed: %', SQLERRM;
  RAISE;
END;
$function$;

CREATE OR REPLACE FUNCTION public.purchase_list_of_shares(buyer_id integer, input_shares integer[])
RETURNS void
LANGUAGE plpgsql
SET statement_timeout TO '90s'
AS $function$
DECLARE
    current_share_id BIGINT;
    buyer_id_small SMALLINT;
BEGIN
    -- Cast buyer_id to SMALLINT
    buyer_id_small := buyer_id::SMALLINT;

    -- Loop through array and cast each share ID to BIGINT
    FOREACH current_share_id IN ARRAY input_shares LOOP
        PERFORM purchase_share(buyer_id_small, current_share_id);
    END LOOP;
END;
$function$;

CREATE OR REPLACE FUNCTION public.bulk_update_shares(updates jsonb)
RETURNS void
LANGUAGE plpgsql
AS $function$
begin
  update shares s
  set
    sale_price = (u->>'sale_price')::numeric,
    purchasable = (u->>'purchasable')::boolean
  from jsonb_array_elements(updates) u
  where s.id = (u->>'id')::bigint;
end;
$function$;

CREATE OR REPLACE FUNCTION public.split_share_public(target_company_id bigint, split_factor integer)
RETURNS void
LANGUAGE plpgsql
AS $function$
declare
  original_share record;
  new_stake double precision;
  new_value double precision;
  i integer;
begin
  -- Validate split factor
  if split_factor is null or split_factor <= 1 then
    raise exception 'Split factor must be an integer greater than 1. Given: %', split_factor;
  end if;

  -- Loop through all public shares of the company
  for original_share in
    select * from shares
    where company_id = target_company_id
  loop
    -- Compute new stake and value per share
    new_stake := original_share.stake / split_factor;

    -- Update the original share
    update shares
    set stake = new_stake
    where id = original_share.id;

    -- Create (split_factor - 1) new identical shares
    for i in 1..(split_factor - 1) loop
      insert into shares (
        created_at,
        company_id,
        stake,
        purchased_price,
        purchasable,
        user_id,
        share_id
      )
      values (
        original_share.created_at,
        original_share.company_id,
        new_stake,
        original_share.purchased_price,
        original_share.purchasable,
        original_share.user_id,
        original_share.share_id
      );
    end loop;
  end loop;

  update share_history
  set value = share_history.value / split_factor
  where share_history.share_id = original_share.share_id;

  update company_share
  set value = company_share.value / split_factor,
    number_of_shares = company_share.number_of_shares * split_factor
  where company_share.id = original_share.share_id;

end;
$function$;

CREATE OR REPLACE FUNCTION public.make_payments(payment_data jsonb)
RETURNS void
LANGUAGE plpgsql
AS $function$
DECLARE
    payment_record jsonb;
    p_id smallint;
    t_id smallint;
    amt double precision;
BEGIN
    -- 1. Check if the input is an array
    IF jsonb_typeof(payment_data) != 'array' THEN
        RAISE EXCEPTION 'Input must be a JSON array of payment objects';
    END IF;

    -- 2. Iterate through each element in the array
    FOR payment_record IN SELECT * FROM jsonb_array_elements(payment_data)
    LOOP
        -- Extract values from JSON keys
        -- Using ->> extracts as text, then we cast to the correct types
        p_id := (payment_record->>'payer_id')::smallint;
        t_id := (payment_record->>'payee_id')::smallint;
        amt  := (payment_record->>'amount')::double precision;

        -- 3. Call the forced transfer function
        PERFORM public.transfer_money_force(p_id, t_id, amt);
    END LOOP;
END;
$function$;

CREATE OR REPLACE FUNCTION public.transfer_money_force(payer_id smallint, payee_id smallint, amount double precision)
RETURNS void
LANGUAGE plpgsql
AS $function$
BEGIN
  -- 1. Identity Check
  IF payer_id = payee_id THEN
    RAISE EXCEPTION 'Payer and payee cannot be the same user (id: %)', payer_id;
  END IF;

  -- 2. Lock and Validate Payer
  -- Using FOR UPDATE ensures no other transaction changes this user's money until we finish
  IF NOT EXISTS (SELECT 1 FROM public.users WHERE id = payer_id FOR UPDATE) THEN
    RAISE EXCEPTION 'Payer with id % does not exist', payer_id;
  END IF;

  -- 3. Validate Payee
  IF NOT EXISTS (SELECT 1 FROM public.users WHERE id = payee_id FOR UPDATE) THEN
    RAISE EXCEPTION 'Payee with id % does not exist', payee_id;
  END IF;

  -- 4. Perform the transfer
  -- Note: We removed the 'IF payer_balance < amount' check.
  -- PostgreSQL allows DOUBLE PRECISION to go into the negatives automatically.

  UPDATE public.users
  SET money = money - amount
  WHERE id = payer_id;

  UPDATE public.users
  SET money = money + amount
  WHERE id = payee_id;

END;
$function$;


-- ── Not called by any project code ──────────────────────────────────────────────

CREATE OR REPLACE FUNCTION public.log_daily_company_history()
RETURNS void
LANGUAGE plpgsql
AS $function$
declare
  company_rec record;
begin
  for company_rec in
    select id, evaluation, reputation from companies
  loop
    insert into company_history (company_id, evaluation, reputation)
    values (company_rec.id, company_rec.evaluation, company_rec.reputation);
  end loop;
end;
$function$;

CREATE OR REPLACE FUNCTION public.log_all_share_values()
RETURNS void
LANGUAGE plpgsql
AS $function$
declare
  share_rec record;
begin
  -- Loop through each company_share
  for share_rec in
    select id, value from public.company_share
  loop
    -- Insert a new record into share_history for each share type
    insert into public.share_history (share_id, value)
    values (share_rec.id, share_rec.value);
  end loop;
end;
$function$;

CREATE OR REPLACE FUNCTION public.update_networth_history()
RETURNS void
LANGUAGE plpgsql
AS $function$
DECLARE
    rec RECORD;
BEGIN
INSERT INTO networth_history (user_id, networth)
SELECT
    u.id AS user_id,
    COALESCE(u.money, 0) + COALESCE(SUM(c.value), 0) AS networth
FROM users u
LEFT JOIN shares s ON s.user_id = u.id
LEFT JOIN company_share c ON c.id = s.share_id
GROUP BY u.id, u.money;
END;
$function$;

CREATE OR REPLACE FUNCTION public.update_all_user_networths()
RETURNS void
LANGUAGE plpgsql
AS $function$
declare
  user_rec record;
  user_networth double precision;
begin
  -- Loop through each user
  for user_rec in
    select id, money from public.users
  loop
    -- Calculate net worth: user's money + sum of share values
    select
      coalesce(sum(cs.value * s.stake), 0)
    into user_networth
    from public.shares s
    join public.company_share cs on s.share_id = cs.id
    where s.user_id = user_rec.id;

    -- Add money from the user
    user_networth := user_networth + coalesce(user_rec.money, 0);

    -- Insert the net worth into the history table
    insert into public.networth_history (user_id, networth)
    values (user_rec.id, user_networth);
  end loop;
end;
$function$;

CREATE OR REPLACE FUNCTION public.weekly_account_interest()
RETURNS void
LANGUAGE plpgsql
AS $function$
BEGIN
  UPDATE public.users
  SET money = ROUND(money * 1.01)::integer
  WHERE money IS NOT NULL;
END;
$function$;

CREATE OR REPLACE FUNCTION public.modify_company_reputation(input_company_id bigint, change_amount double precision)
RETURNS void
LANGUAGE plpgsql
AS $function$
DECLARE
  current_reputation smallint;
  rounded_change integer;
  new_reputation integer;
BEGIN
  -- Round the change amount to nearest integer
  rounded_change := ROUND(change_amount);

  -- Lock and get current reputation
  SELECT reputation INTO current_reputation
  FROM companies
  WHERE id = input_company_id
  FOR UPDATE;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Company with ID % does not exist.', input_company_id;
  END IF;

  -- Calculate new reputation within bounds 0 to 1000
  new_reputation := current_reputation + rounded_change;

  IF new_reputation < 0 THEN
    new_reputation := 0;
  ELSIF new_reputation > 1000 THEN
    new_reputation := 1000;
  END IF;

  -- Update reputation
  UPDATE companies
  SET reputation = new_reputation
  WHERE id = input_company_id;
END;
$function$;

CREATE OR REPLACE FUNCTION public.increase_company_reputation(input_company_id bigint, increase_amount double precision)
RETURNS void
LANGUAGE plpgsql
AS $function$
DECLARE
  current_reputation smallint;
  rounded_increase integer;
  new_reputation integer;
BEGIN
  -- Round increase amount to nearest integer
  rounded_increase := ROUND(increase_amount);

  IF rounded_increase < 0 THEN
    RAISE EXCEPTION 'Increase amount must be non-negative.';
  END IF;

  -- Lock and fetch current reputation
  SELECT reputation INTO current_reputation
  FROM companies
  WHERE id = input_company_id
  FOR UPDATE;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Company with ID % does not exist.', input_company_id;
  END IF;

  -- Calculate new reputation capped at 1000
  new_reputation := LEAST(current_reputation + rounded_increase, 1000);

  -- Update reputation
  UPDATE companies
  SET reputation = new_reputation
  WHERE id = input_company_id;
END;
$function$;

CREATE OR REPLACE FUNCTION public.decrease_company_reputation(input_company_id bigint, decrease_amount double precision)
RETURNS void
LANGUAGE plpgsql
AS $function$
DECLARE
  current_reputation smallint;
  amount_to_decrease smallint;
BEGIN
  -- Ensure the decrease amount is not negative
  IF decrease_amount < 0 THEN
    RAISE EXCEPTION 'Decrease amount must be non-negative.';
  END IF;

  -- Convert to integer (rounded down)
  amount_to_decrease := FLOOR(decrease_amount);

  -- Get current reputation with lock
  SELECT reputation INTO current_reputation
  FROM companies
  WHERE id = input_company_id
  FOR UPDATE;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Company with ID % does not exist.', input_company_id;
  END IF;

  -- Check if reputation is already at or below 0
  IF current_reputation <= 0 THEN
    RAISE EXCEPTION 'Company reputation is already 0 or lower. Cannot decrease further.';
  END IF;

  -- Update, ensuring it doesn't go below 0
  UPDATE companies
  SET reputation = GREATEST(reputation - amount_to_decrease, 0)
  WHERE id = input_company_id;
END;
$function$;

CREATE OR REPLACE FUNCTION public.transfer_money(payer_id smallint, payee_id smallint, amount double precision)
RETURNS void
LANGUAGE plpgsql
AS $function$
DECLARE
  payer_balance DOUBLE PRECISION;
BEGIN
  -- Check if payer and payee are the same
  IF payer_id = payee_id THEN
    RAISE EXCEPTION 'Payer and payee cannot be the same user (id: %)', payer_id;
  END IF;

  -- Get the current balance of the payer
  SELECT money INTO payer_balance FROM public.users WHERE id = payer_id;

  -- Ensure the payer exists
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Payer with id % does not exist', payer_id;
  END IF;

  -- Check if payer has enough money
  IF payer_balance < amount THEN
    RAISE EXCEPTION 'Insufficient funds: payer has %, needs %', payer_balance, amount;
  END IF;

  -- Ensure the payee exists
  IF NOT EXISTS (SELECT 1 FROM public.users WHERE id = payee_id) THEN
    RAISE EXCEPTION 'Payee with id % does not exist', payee_id;
  END IF;

  -- Perform the transfer
  UPDATE public.users
  SET money = money - amount
  WHERE id = payer_id;

  UPDATE public.users
  SET money = money + amount
  WHERE id = payee_id;
END;
$function$;


-- ── Broken and not called ───────────────────────────────────────────────────────

CREATE OR REPLACE FUNCTION public.set_order_company_id_from_product()
RETURNS trigger
LANGUAGE plpgsql
AS $function$
begin
  -- Look up the company_id from the products table
  select company_id into NEW.company_id
  from products
  where id = NEW.product_id;

  return NEW;
end;
$function$;

CREATE OR REPLACE FUNCTION public.log_daily_share_history()
RETURNS void
LANGUAGE plpgsql
AS $function$
declare
  share_rec record;
begin
  for share_rec in
    select id, value, original_stock, is_public from shares
    where original_stock = TRUE and is_public = TRUE
  loop
    insert into share_history (share_id, value)
    values (share_rec.id, share_rec.value);
  end loop;
end;
$function$;

CREATE OR REPLACE FUNCTION public.update_private_company_evaluations()
RETURNS void
LANGUAGE plpgsql
AS $function$
declare
  comp record;
  total_sales double precision;
begin
  for comp in
    select id from companies where is_public = false
  loop
    -- Sum payment from orders in the last 30 days for this company
    select coalesce(sum(payment), 0)
    into total_sales
    from orders
    where company_id = comp.id
      and created_at >= now() - interval '30 days';

    -- Update the company's evaluation
    update companies
    set evaluation = total_sales * 3
    where id = comp.id;
  end loop;
end;
$function$;

CREATE OR REPLACE FUNCTION public.update_daily_income()
RETURNS void
LANGUAGE plpgsql
AS $function$
BEGIN
  UPDATE public.users
  SET daily_income = ROUND(daily_income * 1.01)::integer
  WHERE daily_income IS NOT NULL;
END;
$function$;

CREATE OR REPLACE FUNCTION public.update_users_money()
RETURNS void
LANGUAGE sql
AS $function$
update public.users
  set money = money + daily_income
  where daily_income is not null;
$function$;
