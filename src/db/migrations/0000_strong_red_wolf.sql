CREATE TABLE "account_snapshots" (
	"id" serial PRIMARY KEY NOT NULL,
	"snapshot_at" timestamp with time zone DEFAULT now() NOT NULL,
	"buying_power" numeric(18, 4) NOT NULL,
	"cash" numeric(18, 4) NOT NULL,
	"portfolio_value" numeric(18, 4) NOT NULL,
	"equity" numeric(18, 4) NOT NULL,
	"day_pnl" numeric(18, 4),
	"total_pnl" numeric(18, 4),
	"raw_data" jsonb
);
--> statement-breakpoint
CREATE TABLE "orders" (
	"id" serial PRIMARY KEY NOT NULL,
	"broker_order_id" varchar(64) NOT NULL,
	"symbol" varchar(16) NOT NULL,
	"qty" numeric(18, 8),
	"notional" numeric(18, 4),
	"side" varchar(8),
	"type" varchar(16),
	"time_in_force" varchar(8),
	"limit_price" numeric(18, 4),
	"stop_price" numeric(18, 4),
	"status" varchar(24),
	"filled_qty" numeric(18, 8),
	"filled_avg_price" numeric(18, 4),
	"submitted_at" timestamp with time zone,
	"filled_at" timestamp with time zone,
	"canceled_at" timestamp with time zone,
	"signal_source" varchar(64),
	"raw_data" jsonb,
	CONSTRAINT "orders_broker_order_id_unique" UNIQUE("broker_order_id")
);
--> statement-breakpoint
CREATE TABLE "positions" (
	"id" serial PRIMARY KEY NOT NULL,
	"symbol" varchar(16) NOT NULL,
	"qty" numeric(18, 8) NOT NULL,
	"side" varchar(8),
	"avg_entry_price" numeric(18, 4) NOT NULL,
	"current_price" numeric(18, 4),
	"market_value" numeric(18, 4),
	"cost_basis" numeric(18, 4),
	"unrealized_pnl" numeric(18, 4),
	"unrealized_pct" numeric(10, 6),
	"updated_at" timestamp with time zone DEFAULT now(),
	CONSTRAINT "positions_symbol_unique" UNIQUE("symbol")
);
--> statement-breakpoint
CREATE TABLE "trades" (
	"id" serial PRIMARY KEY NOT NULL,
	"order_id" integer,
	"symbol" varchar(16) NOT NULL,
	"side" varchar(8),
	"qty" numeric(18, 8),
	"price" numeric(18, 4),
	"commission" numeric(10, 4) DEFAULT '0',
	"realized_pnl" numeric(18, 4),
	"trade_at" timestamp with time zone NOT NULL,
	"broker_trade_id" varchar(64),
	CONSTRAINT "trades_broker_trade_id_unique" UNIQUE("broker_trade_id")
);
--> statement-breakpoint
CREATE TABLE "watchlist" (
	"id" serial PRIMARY KEY NOT NULL,
	"symbol" varchar(16) NOT NULL,
	"note" text,
	"added_at" timestamp with time zone DEFAULT now(),
	"priority" smallint DEFAULT 5,
	"tags" text[],
	CONSTRAINT "watchlist_symbol_unique" UNIQUE("symbol")
);
--> statement-breakpoint
ALTER TABLE "trades" ADD CONSTRAINT "trades_order_id_orders_id_fk" FOREIGN KEY ("order_id") REFERENCES "public"."orders"("id") ON DELETE no action ON UPDATE no action;--> statement-breakpoint
CREATE INDEX "idx_account_snapshot_at" ON "account_snapshots" USING btree ("snapshot_at");--> statement-breakpoint
CREATE INDEX "idx_orders_symbol" ON "orders" USING btree ("symbol");--> statement-breakpoint
CREATE INDEX "idx_orders_status" ON "orders" USING btree ("status");--> statement-breakpoint
CREATE INDEX "idx_orders_submitted_at" ON "orders" USING btree ("submitted_at");--> statement-breakpoint
CREATE INDEX "idx_trades_symbol" ON "trades" USING btree ("symbol");--> statement-breakpoint
CREATE INDEX "idx_trades_trade_at" ON "trades" USING btree ("trade_at");