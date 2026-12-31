-- Step 13: Trap 8, Tracking Changes Part Way Through
-- Author: Peter Thompson
-- Data: Anderson, A. (2024), figshare, https://doi.org/10.6084/m9.figshare.25314841.v3 (CC BY 4.0)
-- Smart Shopping moved into Performance Max in 2022. Average share of each brand's Google spending, by quarter.
WITH m AS (
  SELECT brand, date_trunc('month', date_day)::date AS month, sum(coalesce(google_shopping_spend, 0)) AS sh, sum(coalesce(google_pmax_spend, 0)) AS pm,
         sum(coalesce(google_paid_search_spend,0) + coalesce(google_shopping_spend,0) + coalesce(google_pmax_spend,0)
           + coalesce(google_display_spend,0) + coalesce(google_video_spend,0)) AS g
  FROM clean.brand_daily GROUP BY 1, 2
)
SELECT to_char(month, 'YYYY "Q"Q') AS "Quarter", count(DISTINCT brand) AS "Brands", round(100 * avg(sh / g)) AS "Shopping (%)",
       round(100 * avg(pm / g)) AS "Performance Max (%)", round(100 * avg((sh + pm) / g)) AS "Both Together (%)"
FROM m WHERE g > 0 AND month >= '2021-07-01' AND month < '2024-01-01' GROUP BY 1 ORDER BY 1;

-- Instagram spending: when does it first appear?
SELECT min(date_day) FILTER (WHERE meta_facebook_spend > 0) AS "First Facebook Spending, Any Brand",
       min(date_day) FILTER (WHERE meta_instagram_spend > 0) AS "First Instagram Spending, Any Brand",
       count(DISTINCT brand) FILTER (WHERE meta_facebook_spend > 0 AND date_day < '2021-01-01') AS "Brands With Facebook Spending Before 2021",
       count(DISTINCT brand) FILTER (WHERE meta_instagram_spend > 0) AS "Brands With Any Instagram Spending"
FROM clean.brand_daily;

-- Unpaid traffic sources that go blank together while "all other" stays on.
DROP TABLE IF EXISTS clean.source_outage;
CREATE TABLE clean.source_outage AS
SELECT b.brand, b.date_day, b.all_other_clicks, m.usual_other
FROM clean.brand_daily b
JOIN (SELECT brand, percentile_cont(0.5) WITHIN GROUP (ORDER BY all_other_clicks) AS usual_other,
             avg((organic_search_clicks IS NOT NULL)::int) AS known FROM clean.brand_daily GROUP BY 1) m USING (brand)
WHERE m.known > 0.5 AND direct_clicks IS NULL AND organic_search_clicks IS NULL AND email_clicks IS NULL
  AND referral_clicks IS NULL AND all_other_clicks IS NOT NULL;
SELECT count(*) AS "Brand-Days With Sources Blank", count(DISTINCT brand) AS "Brands Affected",
       count(*) FILTER (WHERE all_other_clicks > 5 * usual_other) AS "Days With 'All Other' Over Five Times Usual" FROM clean.source_outage;
SELECT date_day AS "Day", count(*) AS "Brands Blank That Day" FROM clean.source_outage GROUP BY 1 ORDER BY 2 DESC, 1 LIMIT 10;
SELECT date_day AS "Day", direct_clicks AS "Direct", organic_search_clicks AS "Organic", email_clicks AS "Email", referral_clicks AS "Referral", all_other_clicks AS "All Other"
FROM clean.brand_daily WHERE mmm_timeseries_id = '596eef7c71f933d820d0e485935d0e8f' AND date_day BETWEEN '2022-08-20' AND '2022-08-28' ORDER BY 1;

-- Apple's tracking limits (iOS 14.5, April 26, 2021): Facebook cost per click, 12 weeks before and after.
SELECT count(*) AS "Brands", round((percentile_cont(0.5) WITHIN GROUP (ORDER BY after / before))::numeric, 2) AS "Median Cost per Click, After vs. Before"
FROM (SELECT brand, sum(meta_facebook_spend) FILTER (WHERE date_day BETWEEN '2021-02-01' AND '2021-04-25') / nullif(sum(meta_facebook_clicks) FILTER (WHERE date_day BETWEEN '2021-02-01' AND '2021-04-25'), 0) AS before,
             sum(meta_facebook_spend) FILTER (WHERE date_day BETWEEN '2021-04-26' AND '2021-07-18') / nullif(sum(meta_facebook_clicks) FILTER (WHERE date_day BETWEEN '2021-04-26' AND '2021-07-18'), 0) AS after
      FROM clean.brand_daily GROUP BY 1) c WHERE before > 0 AND after > 0;

-- Paid channels: runs of eight or more quiet weeks (under 1% of spending) count as a break.
SELECT scheme AS "Grouping", count(DISTINCT brand) AS "Brands",
       count(DISTINCT brand) FILTER (WHERE in_use AND longest_quiet_run >= 8) AS "Brands With a Break in a Channel They Use",
       count(DISTINCT brand) FILTER (WHERE longest_quiet_run >= 8) AS "Brands With a Break in Any Modeled Channel"
FROM clean.channel_use GROUP BY 1 ORDER BY 1;

-- Sudden level changes: average of the next eight weeks against the previous eight.
DROP TABLE IF EXISTS clean.level_jump CASCADE;
CREATE TABLE clean.level_jump AS
WITH s AS (
  SELECT brand, week_start, 'Orders' AS series, orders::numeric AS v FROM clean.weekly
  UNION ALL SELECT brand, week_start, model_channel, spend FROM clean.weekly_model WHERE scheme = 'C'
), a AS (
  SELECT *, avg(v) OVER w1 AS before, count(*) OVER w1 AS nb, avg(v) OVER w2 AS after, count(*) OVER w2 AS na FROM s
  WINDOW w1 AS (PARTITION BY brand, series ORDER BY week_start ROWS BETWEEN 8 PRECEDING AND 1 PRECEDING),
         w2 AS (PARTITION BY brand, series ORDER BY week_start ROWS BETWEEN CURRENT ROW AND 7 FOLLOWING)
)
SELECT DISTINCT ON (brand, series) brand, series, week_start, round(after / before, 2) AS after_vs_before,
       greatest(after / before, before / nullif(after, 0)) AS size
FROM a WHERE nb = 8 AND na = 8 AND before > 0 AND after > 0 ORDER BY brand, series, 5 DESC;
SELECT CASE WHEN series = 'Orders' THEN 'Orders' ELSE 'Channel Spending' END AS "Series", count(*) AS "Brand-Series",
       count(*) FILTER (WHERE size >= 3) AS "Changed Threefold or More", count(*) FILTER (WHERE size >= 5) AS "Fivefold or More"
FROM clean.level_jump GROUP BY 1 ORDER BY 1 DESC;

-- New finding: branded search clicks can jump while Google Paid Search carries on. The dictionary says branded
-- search spending is not recorded, so a jump suggests campaigns moved in or out of the paid search column.
-- Test: a fivefold change between one eight-week stretch and the next, ignoring averages under 50 clicks a week.
DROP TABLE IF EXISTS clean.branded_jump CASCADE;
CREATE TABLE clean.branded_jump AS
WITH a AS (
  SELECT brand, week_start, avg(branded_search_clicks) OVER w1 AS before, count(*) OVER w1 AS nb, avg(branded_search_clicks) OVER w2 AS after, count(*) OVER w2 AS na
  FROM clean.weekly
  WINDOW w1 AS (PARTITION BY brand ORDER BY week_start ROWS BETWEEN 8 PRECEDING AND 1 PRECEDING),
         w2 AS (PARTITION BY brand ORDER BY week_start ROWS BETWEEN CURRENT ROW AND 7 FOLLOWING)
)
SELECT DISTINCT ON (a.brand) a.brand, week_start, round(before) AS before, round(after) AS after,
       round(greatest((after + 1) / (before + 1), (before + 1) / (after + 1)), 1) AS size, u.brand IS NOT NULL AS uses_paid_search
FROM a LEFT JOIN clean.channel_use u ON u.brand = a.brand AND u.scheme = 'C' AND u.model_channel = 'Google Paid Search'
WHERE nb = 8 AND na = 8 AND greatest(before, after) >= 50 ORDER BY a.brand, greatest((after + 1) / (before + 1), (before + 1) / (after + 1)) DESC;
SELECT count(*) FILTER (WHERE size >= 5) AS "Brands With a Fivefold Jump", count(*) FILTER (WHERE size >= 5 AND uses_paid_search) AS "Of Those, Using Google Paid Search"
FROM clean.branded_jump;

-- The clearest case: one brand records no Google spending at all for four weeks, then branded search clicks jump.
SELECT week_start AS "Week", orders AS "Orders", round(google_paid_search) AS "Paid Search", round(google_shopping + google_pmax) AS "Shopping and PMax",
       round(meta_facebook + meta_instagram + meta_other) AS "Meta", round(100 * discount / value_before_discount, 1) AS "Discount (%)",
       branded_search_clicks AS "Branded Clicks", organic_search_clicks AS "Organic Clicks"
FROM clean.weekly WHERE brand = '3fb90b' AND week_start BETWEEN '2022-08-22' AND '2022-11-14' ORDER BY 1;
