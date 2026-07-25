import {
  pgTable, serial, varchar, numeric, text, smallint,
  timestamp, jsonb, integer, uniqueIndex, index
} from 'drizzle-orm/pg-core';

// --- Account Snapshots ---
export const accountSnapshots = pgTable('account_snapshots', {
  id:             serial('id').primaryKey(),
  snapshotAt:     timestamp('snapshot_at', { withTimezone: true }).defaultNow().notNull(),
  buyingPower:    numeric('buying_power', { precision: 18, scale: 4 }).notNull(),
  cash:           numeric('cash', { precision: 18, scale: 4 }).notNull(),
  portfolioValue: numeric('portfolio_value', { precision: 18, scale: 4 }).notNull(),
  equity:         numeric('equity', { precision: 18, scale: 4 }).notNull(),
  dayPnl:         numeric('day_pnl', { precision: 18, scale: 4 }),
  totalPnl:       numeric('total_pnl', { precision: 18, scale: 4 }),
  rawData:        jsonb('raw_data'),  // Alpaca's full response for audit
}, (t) => ({
  snapshotAtIdx: index('idx_account_snapshot_at').on(t.snapshotAt),
}));

// --- Current Positions ---
export const positions = pgTable('positions', {
  id:             serial('id').primaryKey(),
  symbol:         varchar('symbol', { length: 16 }).notNull().unique(),
  qty:            numeric('qty', { precision: 18, scale: 8 }).notNull(),
  side:           varchar('side', { length: 8 }),  // 'long' | 'short'
  avgEntryPrice:  numeric('avg_entry_price', { precision: 18, scale: 4 }).notNull(),
  currentPrice:   numeric('current_price', { precision: 18, scale: 4 }),
  marketValue:    numeric('market_value', { precision: 18, scale: 4 }),
  costBasis:      numeric('cost_basis', { precision: 18, scale: 4 }),
  unrealizedPnl:  numeric('unrealized_pnl', { precision: 18, scale: 4 }),
  unrealizedPct:  numeric('unrealized_pct', { precision: 10, scale: 6 }),
  updatedAt:      timestamp('updated_at', { withTimezone: true }).defaultNow(),
});

// --- Orders ---
export const orders = pgTable('orders', {
  id:             serial('id').primaryKey(),
  brokerOrderId:  varchar('broker_order_id', { length: 64 }).notNull().unique(),
  symbol:         varchar('symbol', { length: 16 }).notNull(),
  qty:            numeric('qty', { precision: 18, scale: 8 }),
  notional:       numeric('notional', { precision: 18, scale: 4 }),
  side:           varchar('side', { length: 8 }),        // 'buy' | 'sell'
  type:           varchar('type', { length: 16 }),       // market, limit, stop, etc.
  timeInForce:    varchar('time_in_force', { length: 8 }),
  limitPrice:     numeric('limit_price', { precision: 18, scale: 4 }),
  stopPrice:      numeric('stop_price', { precision: 18, scale: 4 }),
  status:         varchar('status', { length: 24 }),     // new, filled, canceled, etc.
  filledQty:      numeric('filled_qty', { precision: 18, scale: 8 }),
  filledAvgPrice: numeric('filled_avg_price', { precision: 18, scale: 4 }),
  submittedAt:    timestamp('submitted_at', { withTimezone: true }),
  filledAt:       timestamp('filled_at', { withTimezone: true }),
  canceledAt:     timestamp('canceled_at', { withTimezone: true }),
  signalSource:   varchar('signal_source', { length: 64 }), // which model triggered this
  rawData:        jsonb('raw_data'),
}, (t) => ({
  symbolIdx:      index('idx_orders_symbol').on(t.symbol),
  statusIdx:      index('idx_orders_status').on(t.status),
  submittedAtIdx: index('idx_orders_submitted_at').on(t.submittedAt),
}));

// --- Filled Trades ---
export const trades = pgTable('trades', {
  id:            serial('id').primaryKey(),
  orderId:       integer('order_id').references(() => orders.id),
  symbol:        varchar('symbol', { length: 16 }).notNull(),
  side:          varchar('side', { length: 8 }),
  qty:           numeric('qty', { precision: 18, scale: 8 }),
  price:         numeric('price', { precision: 18, scale: 4 }),
  commission:    numeric('commission', { precision: 10, scale: 4 }).default('0'),
  realizedPnl:   numeric('realized_pnl', { precision: 18, scale: 4 }),
  tradeAt:       timestamp('trade_at', { withTimezone: true }).notNull(),
  brokerTradeId: varchar('broker_trade_id', { length: 64 }).unique(),
}, (t) => ({
  symbolIdx:  index('idx_trades_symbol').on(t.symbol),
  tradeAtIdx: index('idx_trades_trade_at').on(t.tradeAt),
}));

// --- Watchlist ---
export const watchlist = pgTable('watchlist', {
  id:      serial('id').primaryKey(),
  symbol:  varchar('symbol', { length: 16 }).notNull().unique(),
  note:    text('note'),
  addedAt: timestamp('added_at', { withTimezone: true }).defaultNow(),
  priority: smallint('priority').default(5),  // 1–10
  tags:    text('tags').array(),              // e.g. ['etf', 'tech']
});
