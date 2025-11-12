-- 01_create_tables.sql
-- Create staging (raw) and cleaned product tables for FoodYum dataset

-- Raw staging table (keeps original raw values as imported)
-- The user's SQL works with a `products` table as the raw/staging source.
CREATE TABLE IF NOT EXISTS products (
  index_id BIGINT,
  product_id INTEGER,
  product_type TEXT,
  brand TEXT,
  weight TEXT,
  price TEXT,
  average_units_sold NUMERIC,
  year_added TEXT,
  stock_location TEXT
);

CREATE TABLE IF NOT EXISTS foodyum_products (
  product_id INTEGER PRIMARY KEY,
  product_type TEXT,
  brand TEXT,
  weight NUMERIC,
  price NUMERIC,
  average_units_sold INTEGER,
  year_added INTEGER,
  stock_location TEXT
);
