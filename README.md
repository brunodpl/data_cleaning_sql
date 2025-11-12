## Data Cleaning Criteria (FoodYum Products)

| Column Name         | Type       | Description                                                                                               | Missing Values Handling                |
|---------------------|------------|-----------------------------------------------------------------------------------------------------------|----------------------------------------|
| product_id          | Nominal    | The unique identifier of the product.                                                                     | Not possible due to DB structure       |
| product_type        | Nominal    | Product category: Produce, Meat, Dairy, Bakery, Snacks.                                                   | Replace with "Unknown"                 |
| brand               | Nominal    | Brand of the product. One of 7 possible values.                                                           | Replace with "Unknown"                 |
| weight              | Continuous | Weight in grams, any positive value, rounded to 2 decimals.                                               | Replace with overall median weight     |
| price               | Continuous | Price in US dollars, any positive value, rounded to 2 decimals.                                           | Replace with overall median price      |
| average_units_sold  | Discrete   | Average number of units sold each month, positive integer value.                                          | Replace with 0                         |
| year_added          | Nominal    | Year product was first added to FoodYum stock.                                                            | Replace with last year (2022)          |
| stock_location      | Nominal    | Warehouse origin: A, B, C, or D.                                                                          | Replace with "Unknown"                 |

# FoodYum Data Cleaning — English Documentation

This document explains the data formatting and cleaning decisions implemented by the SQL scripts in the `sql/` folder. The canonical implementation is `sql/02_data_cleaning.sql`; treat the rules below as the formal specification.

## High-level summary
- Raw data is loaded into the `products` table (staging/raw).
- Cleaned, typed data is written to `foodyum_products`.
- The cleaning strategy is conservative: missing continuous values are imputed with the dataset median; categorical missing values are mapped to 'Unknown'; counts and ranges are checked via the QA scripts.

## Column-level rules (authoritative)
1. product_id
- Type: integer
- Rule: Unique identifier for each product. The SQL assumes `product_id` is present; if not available, you must decide a dedup strategy before loading.

2. product_type
- Type: text
- Allowed values: 'produce', 'meat', 'dairy', 'bakery', 'snacks'
- Missing/invalid handling: If NULL, empty string, or any value outside the allowed set, replace with 'Unknown'.

3. brand
- Type: text
- Missing handling: NULL, empty, or '-' → 'Unknown'.

4. weight
- Type: numeric
- Cleaning: Strip non-numeric characters (e.g. 'g', 'kg', spaces) using a regular expression, then cast to numeric (decimal).
- Missing/invalid handling: If missing/empty/'-', replace with the overall dataset median (computed with PERCENTILE_CONT(0.5) over the `products` table).

5. price
- Type: numeric
- Cleaning: Strip currency symbols and other non-numeric characters; cast to numeric.
- Missing/invalid handling: If missing/empty/'-', replace with the overall dataset median (PERCENTILE_CONT(0.5)).

6. average_units_sold
- Type: integer
- Missing/invalid handling: NULL, empty, or '-' → 0. Values are rounded to integer.

7. year_added
- Type: integer
- Missing/invalid handling: NULL, empty, or '-' → default to 2022. Valid values are cast to integer.

8. stock_location
- Type: text
- Allowed values: 'A', 'B', 'C', 'D' (case-insensitive)
- Missing/invalid handling: Normalize to upper-case; if not one of A..D or if NULL/empty, set to 'Unknown'.

## Step-by-Step Data Cleaning Procedure

The following procedure is implemented in `sql/02_data_cleaning.sql` and details the specific cleaning operations performed on each column:

### Step 1: Product Type Cleaning
```sql
CASE
WHEN product_type IS NULL OR product_type::TEXT = '' OR product_type::TEXT = ' ' OR product_type::TEXT = '-'
	OR LOWER(product_type) NOT IN ('produce', 'meat', 'dairy', 'bakery', 'snacks')
THEN 'Unknown'
ELSE product_type::TEXT
END AS product_type
```
- **Checks for**: NULL values, empty strings, single spaces, dashes, and invalid categories
- **Valid values**: 'produce', 'meat', 'dairy', 'bakery', 'snacks'
- **Invalid handling**: Replace with 'Unknown'

### Step 2: Brand Cleaning
```sql
CASE
WHEN brand IS NULL OR brand::TEXT = '' OR brand::TEXT = ' ' OR brand::TEXT = '-'
THEN 'Unknown'
ELSE brand::TEXT
END AS brand
```
- **Checks for**: NULL values, empty strings, single spaces, dashes
- **Invalid handling**: Replace with 'Unknown'

### Step 3: Weight Cleaning
```sql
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
END AS weight
```
- **Checks for**: NULL values, empty strings, dashes
- **Data extraction**: Uses regex `[^0-9.]` to remove all non-numeric characters except decimal point
- **Missing handling**: Replace with overall dataset median weight
- **Format**: Cast to DECIMAL(10,2) with 2 decimal places

### Step 4: Price Cleaning
```sql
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
END AS price
```
- **Checks for**: NULL values, empty strings, dashes
- **Data extraction**: Uses regex `[^0-9.]` to remove currency symbols and non-numeric characters
- **Missing handling**: Replace with overall dataset median price
- **Format**: Cast to DECIMAL(10,2) with 2 decimal places

### Step 5: Average Units Sold Cleaning
```sql
CASE
WHEN average_units_sold IS NULL OR average_units_sold::TEXT = '' OR average_units_sold::TEXT = '-'
THEN 0
ELSE ROUND(average_units_sold, 0)::INTEGER
END AS average_units_sold
```
- **Checks for**: NULL values, empty strings, dashes
- **Missing handling**: Replace with 0
- **Format**: Round to nearest integer and cast to INTEGER

### Step 6: Year Added Cleaning
```sql
CASE
  WHEN year_added IS NULL 
    OR TRIM(year_added::TEXT) = '' 
    OR TRIM(year_added::TEXT) = '-' 
  THEN 2022
  ELSE CAST(year_added AS INTEGER)
END AS year_added
```
- **Checks for**: NULL values, empty strings, dashes
- **Missing handling**: Replace with default year 2022
- **Format**: Cast to INTEGER

### Step 7: Stock Location Cleaning
```sql
CASE
WHEN LOWER(stock_location) NOT IN ('a','b','c','d') OR stock_location IS NULL 
	OR product_type::TEXT = '' OR product_type::TEXT = '-'
THEN 'Unknown'
ELSE UPPER(stock_location)::TEXT
END AS stock_location
```
- **Checks for**: NULL values, invalid locations, empty strings, dashes
- **Valid values**: 'A', 'B', 'C', 'D' (case-insensitive)
- **Invalid handling**: Replace with 'Unknown'
- **Format**: Convert to uppercase

## Implementation notes and reasoning (priority order)
1. Use medians for numeric imputation
- Rationale: Medians are robust to outliers and maintain central tendency without inflating variance. The SQL uses `PERCENTILE_CONT(0.5)` computed over the `products` table to produce deterministic median values for imputation.

2. Conservative categorical fallback to 'Unknown'
- Rationale: Mapping invalid or missing categories to a single 'Unknown' value prevents accidental introduction of many low-frequency categories, which simplifies grouping and analysis.

3. Regex-based numeric extraction
- Rationale: Raw fields like '500 g' or '$4.99' are common. Stripping any non-digit (except the decimal point) before casting ensures consistent numeric representation across records.

4. Explicit defaults for small-impact fields
- `average_units_sold` → 0 and `year_added` → 2022 are pragmatic defaults intended to keep downstream aggregations stable.

5. Keep logic in SQL for reproducibility
- The SQL script encapsulates transformations and imputation in a single place. When the raw data snapshot changes, re-running the script will re-calculate medians and apply consistent rules.

## Operational guidance
- To run in PostgreSQL:
  1. COPY the raw CSV into `products` (example: `COPY products FROM '/path/to/data/raw/foodyum_db.csv' CSV HEADER;`).
  2. Run `sql/02_data_cleaning.sql` to populate `foodyum_products`.
  3. Run `sql/03_quality_checks.sql` to validate results.
  4. Export `foodyum_products` to CSV if needed.

- To run without a DB (recommended for small/local workflows):
  - Implement a pandas ETL that mirrors the SQL rules (regex cleaning, compute medians, impute, normalize categories) and write the cleaned CSV to `data/cleaned/foodyum_db_cleaned.csv`.

## QA and reproducibility
- The repository contains `sql/03_quality_checks.sql` with basic checks: row counts, null counts for critical columns, duplicate `product_id` detection, and numeric min/max sanity checks.
- If you require stricter validation, add value-domain checks, foreign-key validations, or distribution comparisons against a baseline snapshot.

## Notes
- The SQL in `sql/02_data_cleaning.sql` is the authoritative source. If you change the README or the rules described here, update the SQL accordingly.

---

If you want, I can now:
- Replace the original `README.md` with this English content (overwrite), or
- Keep `README.md` as-is and add `README_english.md` (already created), or
- Generate a pandas ETL script that produces `data/cleaned/foodyum_db_cleaned.csv` using these exact rules.

Tell me which option you prefer and I will proceed.
