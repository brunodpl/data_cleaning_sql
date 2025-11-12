-- 03_quality_checks.sql
-- Basic data quality checks for the cleaned foodyum_products table

-- 1) Row counts
SELECT 'raw_count' as check, COUNT(*) FROM products;
SELECT 'clean_count' as check, COUNT(*) FROM foodyum_products;

-- 2) Check for nulls in critical columns
SELECT
  SUM(CASE WHEN product_id IS NULL THEN 1 ELSE 0 END) AS missing_product_id,
  SUM(CASE WHEN price IS NULL THEN 1 ELSE 0 END) AS missing_price,
  SUM(CASE WHEN weight IS NULL THEN 1 ELSE 0 END) AS missing_weight
FROM foodyum_products;

-- 3) Duplicate product_id check
SELECT product_id, COUNT(*) FROM foodyum_products GROUP BY product_id HAVING COUNT(*) > 1;

-- 4) Value range sanity checks
SELECT MIN(price) AS min_price, MAX(price) AS max_price FROM foodyum_products;
SELECT MIN(weight) AS min_weight, MAX(weight) AS max_weight FROM foodyum_products;

-- 5) Distribution by product_type and brand (quick sanity)
SELECT product_type, COUNT(*) FROM foodyum_products GROUP BY product_type ORDER BY 2 DESC LIMIT 20;
SELECT brand, COUNT(*) FROM foodyum_products GROUP BY brand ORDER BY 2 DESC LIMIT 20;
