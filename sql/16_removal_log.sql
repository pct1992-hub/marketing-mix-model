-- Step 16: What Each Step Removes
-- Author: Peter Thompson
-- Data: Anderson, A. (2024), figshare, https://doi.org/10.6084/m9.figshare.25314841.v3 (CC BY 4.0)
DROP TABLE IF EXISTS clean.removal_log;
CREATE TABLE clean.removal_log AS
SELECT 1 AS step, 'Original File' AS action, count(*) AS daily_rows, count(DISTINCT organisation_id) AS brands, count(DISTINCT mmm_timeseries_id) AS series FROM raw.daily
UNION ALL SELECT 2, 'Keep the "All Territories" Total Only', count(*), count(DISTINCT brand), count(DISTINCT mmm_timeseries_id) FROM clean.brand_daily
UNION ALL SELECT 3, 'Drop First and Last Days and Partial Weeks', 7 * count(*), count(DISTINCT brand), count(DISTINCT brand) FROM clean.weekly
UNION ALL SELECT 4, 'Drop Brands That Repeat Another Brand', 7 * sum(weeks), count(*), count(*) FROM clean.brand_group WHERE keep
UNION ALL SELECT 5, 'Pass Every Fitness Test, Two or More Channels', 7 * sum(weeks), count(*), count(*) FROM clean.fitness WHERE scheme = 'C' AND qualifies_two
UNION ALL SELECT 6, 'Pass Every Fitness Test, Three or More Channels', 7 * sum(weeks), count(*), count(*) FROM clean.fitness WHERE scheme = 'C' AND qualifies_three;
SELECT step AS "Step", action AS "Action", daily_rows AS "Daily Rows Left", lag(daily_rows) OVER (ORDER BY step) - daily_rows AS "Rows Removed", brands AS "Brands Left", series AS "Series Left"
FROM clean.removal_log ORDER BY 1;
