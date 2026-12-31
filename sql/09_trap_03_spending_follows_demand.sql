-- Step 9: Trap 3, Spending Follows Demand
-- Author: Peter Thompson
-- Data: Anderson, A. (2024), figshare, https://doi.org/10.6084/m9.figshare.25314841.v3 (CC BY 4.0)
DROP VIEW IF EXISTS clean.weekly_total CASCADE;
CREATE VIEW clean.weekly_total AS
SELECT *, google_paid_search + google_shopping + google_pmax + google_display + google_video
        + meta_facebook + meta_instagram + meta_other + tiktok AS spend FROM clean.weekly;

-- Black Friday week against the average of the eight weeks before it.
WITH r AS (
  SELECT t.brand, f.year, t.sales / nullif(p.sales, 0) AS sales_x, t.spend / nullif(p.spend, 0) AS spend_x
  FROM clean.weekly_total t JOIN clean.black_friday f USING (week_start)
  CROSS JOIN LATERAL (SELECT avg(sales) AS sales, avg(spend) AS spend, count(*) AS n FROM clean.weekly_total x
    WHERE x.brand = t.brand AND x.week_start BETWEEN t.week_start - 56 AND t.week_start - 7) p
  WHERE p.n = 8
)
SELECT count(*) AS "Black Friday Weeks", count(DISTINCT brand) AS "Brands",
       round((percentile_cont(0.5) WITHIN GROUP (ORDER BY sales_x))::numeric, 2) AS "Median Sales vs. Prior Eight Weeks",
       round((percentile_cont(0.5) WITHIN GROUP (ORDER BY spend_x))::numeric, 2) AS "Median Spending vs. Prior Eight Weeks",
       round(100.0 * count(*) FILTER (WHERE spend_x > 1.1) / count(*), 0) AS "% Raising Spending by Over 10%",
       round(100.0 * count(*) FILTER (WHERE spend_x > 1.1 AND sales_x > 1.1) / count(*), 0) AS "% Raising Both by Over 10%"
FROM r WHERE spend_x IS NOT NULL;

-- Do weekly spending and weekly sales move together?
SELECT count(*) AS "Brands", round((percentile_cont(0.5) WITHIN GROUP (ORDER BY r))::numeric, 2) AS "Median Correlation",
       count(*) FILTER (WHERE r > 0.5) AS "Brands Above 0.5", count(*) FILTER (WHERE r < 0) AS "Brands Below 0"
FROM (SELECT brand, corr(spend::float8, sales::float8) AS r FROM clean.weekly_total WHERE NOT has_impossible_day GROUP BY 1) c;
