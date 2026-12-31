-- Step 3: Check the Load Against the Brief
-- Author: Peter Thompson
-- Data: Anderson, A. (2024), figshare, https://doi.org/10.6084/m9.figshare.25314841.v3 (CC BY 4.0)
WITH s AS (
  SELECT mmm_timeseries_id, count(*) AS days, max(date_day) - min(date_day) + 1 AS span
  FROM raw.daily GROUP BY 1
), f AS (
  SELECT count(*) AS n_rows, count(DISTINCT organisation_id) AS brands,
         count(DISTINCT mmm_timeseries_id) AS series, count(DISTINCT territory_name) AS territories,
         count(DISTINCT territory_name) FILTER (WHERE territory_name <> 'All Territories') AS countries,
         count(DISTINCT currency_code) AS currencies,
         min(date_day) AS first_day, max(date_day) AS last_day
  FROM raw.daily
), c AS (
  SELECT count(*) AS cols FROM information_schema.columns
  WHERE table_schema = 'raw' AND table_name = 'daily'
)
SELECT * FROM (
  SELECT 1 AS "No.", 'Columns' AS "Check", '50' AS "Brief", cols::text AS "Loaded", cols = 50 AS "Match" FROM c
  UNION ALL SELECT 2, 'Rows (tutorial, not checked)', '132259', n_rows::text, n_rows = 132259 FROM f
  UNION ALL SELECT 3, 'Brands', 'Close to 100; 93', brands::text, brands = 93 FROM f
  UNION ALL SELECT 4, 'Territories, Including the Total', '19', territories::text, territories = 19 FROM f
  UNION ALL SELECT 5, 'Shortest Series (Days)', 'At least 449', min(days)::text, min(days) >= 449 FROM s
  UNION ALL SELECT 6, 'Series With Missing Days', '0', count(*) FILTER (WHERE days <> span)::text, count(*) FILTER (WHERE days <> span) = 0 FROM s
  UNION ALL SELECT 7, 'First Day', '2019', first_day::text, extract(year FROM first_day) = 2019 FROM f
  UNION ALL SELECT 8, 'Last Day', '2023, or January 2024', last_day::text, last_day < date '2024-02-01' FROM f
  UNION ALL SELECT 9, 'Series', 'Not given', series::text, NULL FROM f
  UNION ALL SELECT 10, 'Countries', 'Not given', countries::text, NULL FROM f
  UNION ALL SELECT 11, 'Currencies', 'Not given', currencies::text, NULL FROM f
) t ORDER BY 1;

SELECT count(*) FILTER (WHERE organisation_vertical IS NULL) AS "Rows Without a Category",
       count(DISTINCT organisation_id) FILTER (WHERE organisation_vertical IS NULL) AS "Brands Without a Category",
       count(*) FILTER (WHERE all_purchases <= 0) AS "Days Without Orders",
       count(*) FILTER (WHERE first_purchases > all_purchases) AS "New Orders Above All Orders",
       count(*) FILTER (WHERE all_purchases_gross_discount > all_purchases_original_price) AS "Discount Above Price"
FROM raw.daily;
