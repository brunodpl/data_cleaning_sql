-- 02_data_cleaning.sql
-- Data cleaning steps based on README criteria

-- 1) Load CSV into staging raw_foodyum (method depends on DB; example for psql/copy)
-- COPY raw_foodyum FROM '/path/to/data/raw/foodyum_db.csv' CSV HEADER;

-- 2) Cleaning & transformation pipeline: create cleaned table from staging
-- This is PostgreSQL-style SQL. Adjust functions if using another RDBMS.

INSERT INTO foodyum_products (
  product_id, product_type, brand, weight, price, average_units_sold, year_added, stock_location
)
SELECT product_id,

CASE
WHEN product_type IS NULL OR product_type::TEXT = '' OR product_type::TEXT = ' ' OR product_type::TEXT = '-'
	OR LOWER(product_type) NOT IN ('produce', 'meat', 'dairy', 'bakery', 'snacks')
THEN 'Unknown'
ELSE product_type::TEXT
END AS product_type,

CASE
WHEN brand IS NULL OR brand::TEXT = '' OR brand::TEXT = ' ' OR brand::TEXT = '-'
THEN 'Unknown'
ELSE brand::TEXT
END AS brand,

CASE
  WHEN weight IS NULL OR TRIM(weight) = '' OR TRIM(weight) = '-'
    THEN (
      SELECT PERCENTILE_CONT(0.5) WITHIN GROUP 
		(ORDER BY CAST(regexp_replace(weight, '[^0-9.]', '', 'g') AS DECIMAL(10,2)))
      FROM products
      WHERE weight IS NOT NULL 
        AND TRIM(weight) <> '' 
        AND TRIM(weight) <> '-'
    )
  ELSE CAST(regexp_replace(weight, '[^0-9.]', '', 'g') AS DECIMAL(10,2))
END AS weight,

CASE
  WHEN price IS NULL OR TRIM(price::TEXT) = '' OR TRIM(price::TEXT) = '-'
    THEN (
      SELECT PERCENTILE_CONT(0.5) WITHIN GROUP 
		(ORDER BY CAST(regexp_replace(price::TEXT, '[^0-9.]', '', 'g') AS DECIMAL(10,2)))
      FROM products
      WHERE price IS NOT NULL 
        AND TRIM(price::TEXT) <> '' 
        AND TRIM(price::TEXT) <> '-'
    )
  ELSE CAST(regexp_replace(price::TEXT, '[^0-9.]', '', 'g') AS DECIMAL(10,2))
END AS price,

CASE
WHEN average_units_sold IS NULL OR average_units_sold::TEXT = '' OR average_units_sold::TEXT = '-'
THEN 0
ELSE ROUND(average_units_sold, 0)::INTEGER
END AS average_units_sold,

CASE
  WHEN year_added IS NULL 
    OR TRIM(year_added::TEXT) = '' 
    OR TRIM(year_added::TEXT) = '-' 
  THEN 2022
  ELSE CAST(year_added AS INTEGER)
END AS year_added,

CASE
WHEN LOWER(stock_location) NOT IN ('a','b','c','d') OR stock_location IS NULL 
	OR product_type::TEXT = '' OR product_type::TEXT = '-'
THEN 'Unknown'
ELSE UPPER(stock_location)::TEXT
END AS stock_location

FROM products