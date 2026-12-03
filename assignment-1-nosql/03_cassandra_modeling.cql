-- ICS 2315: Apache Cassandra Query-Driven Data Model (NSE 2007-2012)
-- Keyspace: nse_market (NetworkTopologyStrategy managed by Astra DB)

-- Table 1: Time-Series Stock History by Ticker & Year
-- Partition Key: (code, year) -> prevents unbounded partition growth & routes queries to a single node
-- Clustering Column: trade_date DESC -> stores daily prices pre-sorted on disk for fast range scans
CREATE TABLE IF NOT EXISTS nse_market.stock_prices_by_ticker_year (
    code text,
    year int,
    trade_date date,
    name text,
    low_12m double,
    high_12m double,
    day_low double,
    day_high double,
    day_price double,
    previous_price double,
    price_change double,
    change_pct double,
    volume bigint,
    adjusted_price double,
    is_index boolean,
    PRIMARY KEY ((code, year), trade_date)
) WITH CLUSTERING ORDER BY (trade_date DESC);

-- Table 2: Daily Top Volume & Market Movers
-- Partition Key: (year, month) -> groups monthly trading activity
-- Clustering Columns: (volume DESC, trade_date DESC, code ASC) -> pre-sorts highest volume trades first
CREATE TABLE IF NOT EXISTS nse_market.market_activity_by_month (
    year int,
    month int,
    volume bigint,
    trade_date date,
    code text,
    name text,
    day_price double,
    change_pct double,
    is_index boolean,
    PRIMARY KEY ((year, month), volume, trade_date, code)
) WITH CLUSTERING ORDER BY (volume DESC, trade_date DESC, code ASC);
