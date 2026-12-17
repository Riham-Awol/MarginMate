-- Constraints and indexes that Prisma's schema language cannot express.
-- See docs/DATABASE.md §5 "Integrity safeguards".

-- ───────────── Partial unique indexes (ignore soft-deleted / inactive rows) ─────────────

-- Exactly one OWNER membership per business.
CREATE UNIQUE INDEX "business_members_one_owner"
  ON "business_members" ("business_id") WHERE "role" = 'OWNER' AND "status" <> 'REMOVED';

-- One pending invitation per email per business.
CREATE UNIQUE INDEX "business_members_pending_invite"
  ON "business_members" ("business_id", "invited_email") WHERE "status" = 'INVITED';

-- At most one non-terminal subscription per business.
CREATE UNIQUE INDEX "subscriptions_one_current"
  ON "subscriptions" ("business_id")
  WHERE "status" IN ('TRIALING', 'ACTIVE', 'GRACE', 'PAST_DUE');

CREATE UNIQUE INDEX "product_categories_name_unique"
  ON "product_categories" ("business_id", lower("name")) WHERE "deleted_at" IS NULL;

CREATE UNIQUE INDEX "product_variants_sku_unique"
  ON "product_variants" ("business_id", "sku") WHERE "sku" IS NOT NULL AND "deleted_at" IS NULL;

CREATE UNIQUE INDEX "product_variants_barcode_unique"
  ON "product_variants" ("business_id", "barcode") WHERE "barcode" IS NOT NULL AND "deleted_at" IS NULL;

-- One default variant per product, one default location per business.
CREATE UNIQUE INDEX "product_variants_one_default"
  ON "product_variants" ("product_id") WHERE "is_default" AND "deleted_at" IS NULL;

CREATE UNIQUE INDEX "inventory_locations_one_default"
  ON "inventory_locations" ("business_id") WHERE "is_default";

CREATE UNIQUE INDEX "expense_categories_name_unique"
  ON "expense_categories" (COALESCE("business_id", '00000000-0000-0000-0000-000000000000'::uuid), lower("name"))
  WHERE "deleted_at" IS NULL;

-- Database-level guarantee that an order item is deducted from stock at most once.
CREATE UNIQUE INDEX "stock_movements_sale_once"
  ON "stock_movements" ("reference_id") WHERE "type" = 'SALE' AND "reference_type" = 'ORDER_ITEM';

-- ───────────── Trigram indexes for search ─────────────
CREATE INDEX "products_name_trgm" ON "products" USING gin ("name" gin_trgm_ops);
CREATE INDEX "customers_name_trgm" ON "customers" USING gin ("name" gin_trgm_ops);

-- ───────────── CHECK constraints ─────────────
ALTER TABLE "payments" ADD CONSTRAINT "payments_amount_positive" CHECK ("amount" > 0);
ALTER TABLE "payment_allocations" ADD CONSTRAINT "payment_allocations_amount_positive" CHECK ("amount" > 0);
ALTER TABLE "expenses" ADD CONSTRAINT "expenses_amount_positive" CHECK ("amount" > 0);
ALTER TABLE "recurring_expense_rules" ADD CONSTRAINT "recurring_amount_positive" CHECK ("amount" > 0);
ALTER TABLE "plan_prices" ADD CONSTRAINT "plan_prices_amount_nonnegative" CHECK ("amount" >= 0);

ALTER TABLE "product_variants"
  ADD CONSTRAINT "variants_price_nonnegative" CHECK ("selling_price" >= 0),
  ADD CONSTRAINT "variants_cost_nonnegative" CHECK ("default_purchase_cost" >= 0 AND "avg_unit_cost" >= 0),
  ADD CONSTRAINT "variants_threshold_nonnegative" CHECK ("low_stock_threshold" >= 0);

ALTER TABLE "stock_levels"
  ADD CONSTRAINT "stock_levels_reserved_nonnegative" CHECK ("reserved" >= 0),
  ADD CONSTRAINT "stock_levels_quarantine_nonnegative" CHECK ("quarantine" >= 0);

ALTER TABLE "stock_movements"
  ADD CONSTRAINT "stock_movements_quantity_nonzero" CHECK ("quantity" <> 0),
  ADD CONSTRAINT "stock_movements_arithmetic" CHECK ("quantity_after" = "quantity_before" + "quantity");

ALTER TABLE "stock_reservations" ADD CONSTRAINT "stock_reservations_quantity_positive" CHECK ("quantity" > 0);

ALTER TABLE "order_items"
  ADD CONSTRAINT "order_items_quantity_positive" CHECK ("quantity" > 0),
  ADD CONSTRAINT "order_items_returned_range" CHECK ("returned_quantity" >= 0 AND "returned_quantity" <= "quantity"),
  ADD CONSTRAINT "order_items_money_nonnegative" CHECK (
    "unit_price" >= 0 AND "line_discount" >= 0 AND "allocated_order_discount" >= 0 AND "line_net_total" >= 0);

ALTER TABLE "orders" ADD CONSTRAINT "orders_money_nonnegative" CHECK (
  "subtotal" >= 0 AND "line_discount_total" >= 0 AND "order_discount" >= 0 AND "delivery_fee_charged" >= 0
  AND "total_due" >= 0 AND "returned_total" >= 0 AND "delivery_cost" >= 0 AND "packaging_cost" >= 0
  AND "other_direct_cost" >= 0);

ALTER TABLE "return_items" ADD CONSTRAINT "return_items_quantity_positive" CHECK ("quantity" > 0);
ALTER TABLE "purchase_order_items" ADD CONSTRAINT "purchase_order_items_quantity_positive" CHECK ("quantity" > 0);

-- ───────────── Append-only ledgers ─────────────
-- UPDATE is always refused. DELETE is refused unless the session explicitly enables the
-- account-deletion purge path:  SET LOCAL marginmate.allow_ledger_purge = 'on';
-- (TRUNCATE, used only by the test suite, is not affected by row triggers.)
CREATE OR REPLACE FUNCTION marginmate_ledger_guard() RETURNS trigger AS $$
BEGIN
  IF TG_OP = 'DELETE' AND current_setting('marginmate.allow_ledger_purge', true) = 'on' THEN
    RETURN OLD;
  END IF;
  RAISE EXCEPTION 'Table % is append-only (% refused)', TG_TABLE_NAME, TG_OP
    USING ERRCODE = 'P0001';
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER stock_movements_append_only BEFORE UPDATE OR DELETE ON "stock_movements"
  FOR EACH ROW EXECUTE FUNCTION marginmate_ledger_guard();
CREATE TRIGGER audit_logs_append_only BEFORE UPDATE OR DELETE ON "audit_logs"
  FOR EACH ROW EXECUTE FUNCTION marginmate_ledger_guard();
CREATE TRIGGER order_status_history_append_only BEFORE UPDATE OR DELETE ON "order_status_history"
  FOR EACH ROW EXECUTE FUNCTION marginmate_ledger_guard();
CREATE TRIGGER subscription_events_append_only BEFORE UPDATE OR DELETE ON "subscription_events"
  FOR EACH ROW EXECUTE FUNCTION marginmate_ledger_guard();

-- Payments: only the void fields (and updated_at) may change after insert.
CREATE OR REPLACE FUNCTION marginmate_payment_guard() RETURNS trigger AS $$
BEGIN
  IF TG_OP = 'DELETE' THEN
    IF current_setting('marginmate.allow_ledger_purge', true) = 'on' THEN
      RETURN OLD;
    END IF;
    RAISE EXCEPTION 'Payments cannot be deleted; void them instead' USING ERRCODE = 'P0001';
  END IF;
  IF OLD."voided_at" IS NOT NULL THEN
    RAISE EXCEPTION 'A voided payment cannot be changed' USING ERRCODE = 'P0001';
  END IF;
  IF (NEW."amount", NEW."direction", NEW."purpose", NEW."currency", NEW."received_at",
      NEW."customer_id", NEW."supplier_id", NEW."business_id")
     IS DISTINCT FROM
     (OLD."amount", OLD."direction", OLD."purpose", OLD."currency", OLD."received_at",
      OLD."customer_id", OLD."supplier_id", OLD."business_id") THEN
    RAISE EXCEPTION 'Payment financial fields are immutable; void and re-enter instead' USING ERRCODE = 'P0001';
  END IF;
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER payments_guard BEFORE UPDATE OR DELETE ON "payments"
  FOR EACH ROW EXECUTE FUNCTION marginmate_payment_guard();
