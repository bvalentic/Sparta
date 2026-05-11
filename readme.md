# Sparta DB

The database for Jason - Broker API

## Startup

Local dev:

```bash
docker run --name sparta \
  -e POSTGRES_USER=iliad \
  -e POSTGRES_PASSWORD=yourpassword \
  -e POSTGRES_DB=sparta \
  -p 5432:5432 \
  -d postgres:16
```

Test environment:

- ???
- Self-hosted storage...same as local?
- Prod could be self-hosted or cloud
- Beta should match prod

## Schema Design

### Overview

Tables:

- Account
- Positions (current)
- Orders (trades in progress)
- Trades (filled order history)
- Watchlist

Indexes:

- Orders:Symbol
- Orders:Status
- Orders:Submitted At
- Trades:Symbol
- Trades:Trade At
- Account:Snapshot At

### Account

- ID
- Snapshot At
- Buying Power
- Cash
- Portfolio Value
- Equity
- Day PnL
- Total PnL
- Raw Data (JSON from API request)

```sql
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
```

### Positions

- ID
- Symbol (Ticker)
- Quantity
- Side (Long/Short)
- Avg Entry Price
- Current Price
- Market Value
- Cost Basis
- Unrealized PnL
- Unrealized Percentage
- Updated At

```sql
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
```

### Orders

- ID
- Broker Order ID
- Symbol
- Quantity
- Notional Value (for dollar-based orders)
- Side
- Type (market, limit, stop, etc.)
- Time in Force (day, gtc, ioc, fok)
- Limit Price
- Stop Price
- Status (new, filled, canceled, etc. )
- Filled Quantity
- Filled Avg Price
- Submitted At
- Filled At
- Canceled At
- Signal Source
- Raw Data

```sql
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

```

### Trades

- ID
- Order ID
- Symbol
- Side
- Quantity
- Price
- Commission
- Realized PnL
- Trade At
- Broker Trade ID

```sql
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
```

### Watchlist

- ID
- Symbol
- Note
- Added At
- Priority
- Tags

```sql
CREATE TABLE watchlist (
  id          SERIAL PRIMARY KEY,
  symbol      VARCHAR(16) NOT NULL UNIQUE,
  note        TEXT,
  added_at    TIMESTAMPTZ DEFAULT now(),
  priority    SMALLINT DEFAULT 5,   -- 1–10 for sorting
  tags        TEXT[]                -- e.g. {'etf', 'tech', 'momentum'}
);

```

### Indexes

- Orders:Symbol
- Orders:Status
- Orders:Submitted At
- Trades:Symbol
- Trades:Trade At
- Account:Snapshot At

```sql
-- Most queries will filter by symbol and time
CREATE INDEX idx_orders_symbol ON orders(symbol);
CREATE INDEX idx_orders_status ON orders(status);
CREATE INDEX idx_orders_submitted_at ON orders(submitted_at DESC);
CREATE INDEX idx_trades_symbol ON trades(symbol);
CREATE INDEX idx_trades_trade_at ON trades(trade_at DESC);
CREATE INDEX idx_account_snapshot_at ON account_snapshots(snapshot_at DESC);
```

## Checklist

### Setup

- [ ] Choose hosting: local Docker vs. managed (Supabase / Railway / RDS / Neon)
- [ ] Create `sparta` database and `iliad` role with least-privilege access
- [ ] Store connection string in Cerberus (secret manager), not in code

### Schema

- [ ] Create `account_snapshots` table
- [ ] Create `positions` table (current open positions)
- [ ] Create `orders` table (full order lifecycle)
- [ ] Create `trades` table (filled trade history, linked to orders)
- [ ] Create `watchlist` table with tags and priority
- [ ] Add `raw_data JSONB` column to orders and snapshots for broker audit trail

### Indexes & Performance

- [ ] Index orders by `symbol`, `status`, `submitted_at`
- [ ] Index trades by `symbol`, `trade_at`
- [ ] Index account_snapshots by `snapshot_at`
- [ ] Evaluate partial indexes (e.g. active orders only) once volume is known

### Migrations

- [ ] Pick a migration tool (Flyway, golang-migrate, or Drizzle Kit)
- [ ] Write V001 migration with full initial schema
- [ ] Add migration step to CI/CD pipeline (Prometheus)

### Connections

- [ ] Connect Jason (Broker API) → Hestia → Sparta write path
- [ ] Confirm Lachesis can query positions and account balance from Sparta
- [ ] Confirm OMS (Loom of Fate) can read/write order status to Sparta

### Caching (Patroclus / Redis)

- [ ] Stand up Redis instance
- [ ] Cache current positions with short TTL (~60s)
- [ ] Cache account snapshot with short TTL (~30s)
- [ ] Add cache invalidation on write from Hestia

### Compliance

- [ ] Confirm `trades` table satisfies audit requirements (Themis / Tartarus)
- [ ] Set up row-level immutability or append-only policy for trades
- [ ] Define data retention policy (how long to keep raw snapshots vs. summaries)

### Backup

- [ ] Connect Sparta → Persephone (Backup & Recovery)
- [ ] Test restore from backup before going live

### Testing

- [ ] Seed test data for all tables
- [ ] Write integration test: Jason fetches account → Hestia cleans → Sparta stores → Lachesis reads
- [ ] Include Sparta in Dionysus E2E test suite
