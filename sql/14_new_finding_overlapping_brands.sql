-- Step 14: New Finding, Some "Brands" Repeat the Same Sales
-- Author: Peter Thompson
-- Data: Anderson, A. (2024), figshare, https://doi.org/10.6084/m9.figshare.25314841.v3 (CC BY 4.0)
-- Country rows that match another brand's rows on the same day: same orders and same value before discount.
SELECT left(a.organisation_id, 6) AS "Brand", left(b.organisation_id, 6) AS "Other Brand", a.territory_name AS "Country",
       count(*) AS "Days Both Report", count(*) FILTER (WHERE a.all_purchases = b.all_purchases AND round(a.all_purchases_original_price, 2) = round(b.all_purchases_original_price, 2)) AS "Identical Days",
       round(100.0 * count(*) FILTER (WHERE a.all_purchases = b.all_purchases AND round(a.all_purchases_original_price, 2) = round(b.all_purchases_original_price, 2)) / count(*), 0) AS "Identical (%)"
FROM raw.daily a JOIN raw.daily b ON a.territory_name = b.territory_name AND a.date_day = b.date_day AND a.organisation_id < b.organisation_id
WHERE a.territory_name <> 'All Territories'
GROUP BY 1, 2, 3 HAVING count(*) FILTER (WHERE a.all_purchases = b.all_purchases AND round(a.all_purchases_original_price, 2) = round(b.all_purchases_original_price, 2)) > 20
ORDER BY 6 DESC, 1, 2;

-- The same test for every pair of brands: do day to day changes in orders match?
DROP TABLE IF EXISTS clean.brand_pair CASCADE;
CREATE TABLE clean.brand_pair AS
WITH c AS (SELECT brand, date_day, all_purchases, ln(all_purchases) - ln(lag(all_purchases) OVER (PARTITION BY brand ORDER BY date_day)) AS chg FROM clean.brand_daily)
SELECT a.brand AS brand_1, b.brand AS brand_2, count(*) AS shared_days, corr(a.chg, b.chg) AS r,
       avg((a.all_purchases >= b.all_purchases)::int) AS share_first_is_larger
FROM c a JOIN c b ON a.date_day = b.date_day AND a.brand < b.brand
GROUP BY 1, 2 HAVING count(*) >= 200;
SELECT brand_1 AS "Brand", brand_2 AS "Other Brand", shared_days AS "Shared Days", round(r::numeric, 3) AS "Correlation of Daily Changes",
       round(100 * share_first_is_larger, 0) AS "Days First Is at Least as Large (%)"
FROM clean.brand_pair ORDER BY r DESC LIMIT 12;

-- Pairs above 0.8 are treated as the same business. Keep the brand with the most weeks from each group.
DROP TABLE IF EXISTS clean.brand_group CASCADE;
CREATE TABLE clean.brand_group AS
WITH RECURSIVE e AS (SELECT brand_1 AS a, brand_2 AS b FROM clean.brand_pair WHERE r > 0.8 UNION SELECT brand_2, brand_1 FROM clean.brand_pair WHERE r > 0.8),
walk AS (SELECT DISTINCT brand AS start, brand AS node FROM clean.weekly UNION SELECT w.start, e.b FROM walk w JOIN e ON e.a = w.node),
g AS (SELECT start AS brand, min(node) AS grp, count(*) AS members FROM walk GROUP BY 1),
w AS (SELECT brand, count(*) AS weeks FROM clean.weekly GROUP BY 1)
SELECT g.brand, g.grp, g.members, w.weeks, row_number() OVER (PARTITION BY g.grp ORDER BY w.weeks DESC, g.brand) = 1 AS keep
FROM g JOIN w USING (brand);
SELECT grp AS "Group", brand AS "Brand", weeks AS "Complete Weeks", keep AS "Kept" FROM clean.brand_group WHERE members > 1 ORDER BY 1, 3 DESC;
SELECT count(*) AS "Brands Before", count(*) FILTER (WHERE keep) AS "Brands After" FROM clean.brand_group;
