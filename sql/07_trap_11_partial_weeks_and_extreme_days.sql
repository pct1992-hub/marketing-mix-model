-- Step 7: Trap 11, Partial Weeks and Extreme Days
-- Author: Peter Thompson
-- Data: Anderson, A. (2024), figshare, https://doi.org/10.6084/m9.figshare.25314841.v3 (CC BY 4.0)
-- New finding: the last day of a series is often cut off part way through.
WITH o AS (
  SELECT brand, date_day, all_purchases AS n, max(date_day) OVER (PARTITION BY brand) AS last_day,
         min(date_day) OVER (PARTITION BY brand) AS first_day,
         avg(all_purchases) OVER (PARTITION BY brand, extract(isodow FROM date_day) ORDER BY date_day ROWS BETWEEN 4 PRECEDING AND 1 PRECEDING) AS usual_before,
         avg(all_purchases) OVER (PARTITION BY brand, extract(isodow FROM date_day) ORDER BY date_day ROWS BETWEEN 1 FOLLOWING AND 4 FOLLOWING) AS usual_after
  FROM clean.brand_daily
)
SELECT 'Last Day' AS "Day", count(*) AS "Brands", count(*) FILTER (WHERE n < 0.5 * usual_before) AS "Below Half the Usual Orders",
       count(*) FILTER (WHERE n < 0.5 * usual_before AND extract(isodow FROM date_day) = 7) AS "Of Those, Falling on a Sunday",
       round((percentile_cont(0.5) WITHIN GROUP (ORDER BY n / usual_before))::numeric, 2) AS "Median Ratio to Usual"
FROM o WHERE date_day = last_day
UNION ALL
SELECT 'Second to Last Day', count(*), count(*) FILTER (WHERE n < 0.5 * usual_before), NULL,
       round((percentile_cont(0.5) WITHIN GROUP (ORDER BY n / usual_before))::numeric, 2)
FROM o WHERE date_day = last_day - 1
UNION ALL
SELECT 'First Day', count(*), count(*) FILTER (WHERE n < 0.5 * usual_after), NULL,
       round((percentile_cont(0.5) WITHIN GROUP (ORDER BY n / usual_after))::numeric, 2)
FROM o WHERE date_day = first_day;

-- Compare each day with the middle value of the 14 days on either side.
DROP TABLE IF EXISTS clean.extreme_days;
CREATE TABLE clean.extreme_days AS
SELECT b.brand, b.date_day, b.week_start, b.all_purchases AS orders, m.usual, round((b.all_purchases / m.usual)::numeric, 1) AS times_usual,
       CASE WHEN b.all_purchases > 100 * m.usual THEN 'Impossible' ELSE 'Extreme' END AS kind
FROM clean.brand_daily b
CROSS JOIN LATERAL (
  SELECT percentile_cont(0.5) WITHIN GROUP (ORDER BY x.all_purchases) AS usual
  FROM clean.brand_daily x WHERE x.brand = b.brand AND x.date_day BETWEEN b.date_day - 14 AND b.date_day + 14
) m
WHERE b.all_purchases > 10 * m.usual;

SELECT kind AS "Kind", count(*) AS "Days", count(DISTINCT brand) AS "Brands", max(times_usual) AS "Largest Multiple of Usual"
FROM clean.extreme_days GROUP BY 1 ORDER BY 1;
SELECT brand AS "Brand", date_day AS "Day", orders AS "Orders", usual AS "Usual Orders", times_usual AS "Times Usual", kind AS "Kind"
FROM clean.extreme_days ORDER BY times_usual DESC LIMIT 12;

-- Keep complete Monday to Sunday weeks, after dropping each brand's first and last day.
DROP VIEW IF EXISTS clean.week_days CASCADE;
CREATE VIEW clean.week_days AS
SELECT brand, week_start FROM (
  SELECT brand, week_start, date_day, min(date_day) OVER (PARTITION BY brand) AS f, max(date_day) OVER (PARTITION BY brand) AS l
  FROM clean.brand_daily) d
WHERE date_day > f AND date_day < l
GROUP BY 1, 2 HAVING count(*) = 7;

SELECT (SELECT count(*) FROM clean.brand_daily) AS "Days Before", 7 * count(*) AS "Days Kept",
       (SELECT count(*) FROM clean.brand_daily) - 7 * count(*) AS "Days Removed",
       count(*) AS "Complete Weeks", count(DISTINCT brand) AS "Brands"
FROM clean.week_days;
