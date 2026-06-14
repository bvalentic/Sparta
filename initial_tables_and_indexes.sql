-- run this script to generate the initial tables and indexes

CREATE TABLE account_snapshots (
  id              SERIAL PRIMARY KEY,
  snapshot_at     TIMESTAMPTZ NOT NULL DEFAULT now(),
  buying_power    NUMERIC(18, 4) NOT NULL,
  cash            NUMERIC(18, 4) NOT NULL,
  portfolio_value NUMERIC(18, 4) NOT NULL,
  equity          NUMERIC(18, 4) NOT NULL,
  day_pnl         NUMERIC(18, 4),
  total_pnl       NUMERIC(18, 4),
  raw_data        JSONB   -- store Alpaca's raw response for audit
);

CREATE TABLE positions (
  id              SERIAL PRIMARY KEY,
  symbol          VARCHAR(16) NOT NULL,
  qty             NUMERIC(18, 8) NOT NULL,
  side            VARCHAR(8) CHECK (side IN ('long', 'short')),
  avg_entry_price NUMERIC(18, 4) NOT NULL,
  current_price   NUMERIC(18, 4),
  market_value    NUMERIC(18, 4),
  cost_basis      NUMERIC(18, 4),
  unrealized_pnl  NUMERIC(18, 4),
  unrealized_pct  NUMERIC(10, 6),
  updated_at      TIMESTAMPTZ DEFAULT now(),
  UNIQUE (symbol)
);

CREATE TABLE orders (
  id              SERIAL PRIMARY KEY,
  broker_order_id VARCHAR(64) UNIQUE NOT NULL,  -- Alpaca's UUID
  symbol          VARCHAR(16) NOT NULL,
  qty             NUMERIC(18, 8),
  notional        NUMERIC(18, 4),               -- for dollar-based orders
  side            VARCHAR(8) CHECK (side IN ('buy', 'sell')),
  type            VARCHAR(16),                  -- market, limit, stop, etc.
  time_in_force   VARCHAR(8),                   -- day, gtc, ioc, fok
  limit_price     NUMERIC(18, 4),
  stop_price      NUMERIC(18, 4),
  status          VARCHAR(24),                  -- new, filled, canceled, etc.
  filled_qty      NUMERIC(18, 8),
  filled_avg_price NUMERIC(18, 4),
  submitted_at    TIMESTAMPTZ,
  filled_at       TIMESTAMPTZ,
  canceled_at     TIMESTAMPTZ,
  signal_source   VARCHAR(64),                  -- which model/strategy triggered this
  raw_data        JSONB
);

CREATE TABLE trades (
  id              SERIAL PRIMARY KEY,
  order_id        INT REFERENCES orders(id),
  symbol          VARCHAR(16) NOT NULL,
  side            VARCHAR(8),
  qty             NUMERIC(18, 8),
  price           NUMERIC(18, 4),
  commission      NUMERIC(10, 4) DEFAULT 0,
  realized_pnl    NUMERIC(18, 4),
  trade_at        TIMESTAMPTZ NOT NULL,
  broker_trade_id VARCHAR(64) UNIQUE
);

CREATE TABLE watchlist (
  id          SERIAL PRIMARY KEY,
  symbol      VARCHAR(16) NOT NULL UNIQUE,
  note        TEXT,
  added_at    TIMESTAMPTZ DEFAULT now(),
  priority    SMALLINT DEFAULT 5,   -- 1–10 for sorting
  tags        TEXT[]                -- e.g. {'etf', 'tech', 'momentum'}
);

CREATE INDEX idx_orders_symbol ON orders(symbol);
CREATE INDEX idx_orders_status ON orders(status);
CREATE INDEX idx_orders_submitted_at ON orders(submitted_at DESC);
CREATE INDEX idx_trades_symbol ON trades(symbol);
CREATE INDEX idx_trades_trade_at ON trades(trade_at DESC);
CREATE INDEX idx_account_snapshot_at ON account_snapshots(snapshot_at DESC);
