## FoodYum Data Dictionary

This data dictionary is derived from the README data cleaning criteria.

| Column Name         | Type       | Description                                                                                               | Missing Values Handling                |
|---------------------|------------|-----------------------------------------------------------------------------------------------------------|----------------------------------------|
| product_id          | INTEGER    | The unique identifier of the product.                                                                     | Not possible due to DB structure       |
| product_type        | TEXT       | Product category: Produce, Meat, Dairy, Bakery, Snacks.                                                   | Replace with "Unknown"                 |
| brand               | TEXT       | Brand of the product. One of 7 possible values.                                                           | Replace with "Unknown"                 |
| weight_grams        | NUMERIC    | Weight in grams, positive value, rounded to 2 decimals (converted from raw weight).                       | Replace with overall median weight or NULL |
| price_usd           | NUMERIC    | Price in US dollars, positive value, rounded to 2 decimals.                                               | Replace with overall median price      |
| average_units_sold  | INTEGER    | Average number of units sold each month, positive integer value.                                          | Replace with 0                         |
| year_added          | INTEGER    | Year product was first added to FoodYum stock.                                                            | Replace with last year (2022)          |
| stock_location      | TEXT       | Warehouse origin: A, B, C, or D.                                                                          | Replace with "Unknown"                 |

Notes:
- Weight in the raw CSV contains strings like '602.61 grams' — the cleaning SQL strips non-numeric characters and stores a numeric grams value in `weight_grams`.
- Price is cleaned by removing currency symbols and converted to `price_usd` numeric.
- Some raw values use '-' or empty strings to indicate missing; these are standardized to 'Unknown' or other defaults per column.
