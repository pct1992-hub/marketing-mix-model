-- Step 4: Trap 1, "All Territories" Is a Total
-- Author: Peter Thompson
-- Data: Anderson, A. (2024), figshare, https://doi.org/10.6084/m9.figshare.25314841.v3 (CC BY 4.0)
-- How much would adding every row overstate orders?
SELECT count(*) AS "Brands", sum(series) AS "Series",
       count(*) FILTER (WHERE countries > 0) AS "Brands With Countries Too",
       count(*) FILTER (WHERE totals = 1) AS "Brands With Exactly One Total"
FROM (SELECT organisation_id, count(DISTINCT mmm_timeseries_id) AS series,
             count(DISTINCT mmm_timeseries_id) FILTER (WHERE territory_name <> 'All Territories') AS countries,
             count(DISTINCT mmm_timeseries_id) FILTER (WHERE territory_name = 'All Territories') AS totals
      FROM raw.daily GROUP BY 1) b;

-- For brands with both, do the countries fit inside the total?
WITH t AS (
  SELECT organisation_id, date_day,
         sum(all_purchases) FILTER (WHERE territory_name = 'All Territories') AS total_orders,
         sum(all_purchases) FILTER (WHERE territory_name <> 'All Territories') AS country_orders
  FROM raw.daily GROUP BY 1, 2
)
SELECT left(organisation_id, 6) AS "Brand", count(*) AS "Days With Both",
       sum(total_orders) AS "Orders in Total", sum(country_orders) AS "Orders in Countries",
       round(100.0 * sum(country_orders) / sum(total_orders), 1) AS "Countries as % of Total",
       count(*) FILTER (WHERE country_orders > total_orders) AS "Days Countries Exceed Total"
FROM t WHERE country_orders IS NOT NULL AND total_orders IS NOT NULL
GROUP BY 1 ORDER BY 1;

-- Keep the total only. It covers every brand once and includes countries too small to be listed.
DROP TABLE IF EXISTS clean.brand_daily CASCADE;
CREATE TABLE clean.brand_daily AS
SELECT left(organisation_id, 6) AS brand, d.*,
       all_purchases_original_price - all_purchases_gross_discount AS sales,
       date_trunc('week', date_day)::date AS week_start
FROM raw.daily d
WHERE territory_name = 'All Territories';
ALTER TABLE clean.brand_daily ADD PRIMARY KEY (brand, date_day);
ANALYZE clean.brand_daily;

SELECT (SELECT count(*) FROM raw.daily) AS "Rows Before", count(*) AS "Rows After",
       (SELECT count(*) FROM raw.daily) - count(*) AS "Rows Removed",
       count(DISTINCT brand) AS "Brands After", count(DISTINCT mmm_timeseries_id) AS "Series After",
       (SELECT sum(all_purchases) FROM raw.daily) AS "Orders if Everything Is Added",
       sum(all_purchases) AS "Orders Counted Once"
FROM clean.brand_daily;
