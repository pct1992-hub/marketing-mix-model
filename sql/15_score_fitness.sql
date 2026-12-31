-- Step 15: Score Every Brand for Fitness
-- Author: Peter Thompson
-- Data: Anderson, A. (2024), figshare, https://doi.org/10.6084/m9.figshare.25314841.v3 (CC BY 4.0)
-- The break test covers every channel with 5% or more of spending, not only those in use most weeks.
DROP TABLE IF EXISTS clean.fitness CASCADE;
CREATE TABLE clean.fitness AS
WITH u AS (SELECT scheme, brand, count(*) FILTER (WHERE in_use) AS channels, string_agg(model_channel, ', ' ORDER BY model_channel) FILTER (WHERE in_use) AS channel_list,
                  max(longest_quiet_run) AS longest_quiet_run FROM clean.channel_use GROUP BY 1, 2),
v AS (SELECT scheme, brand, max(vif) AS highest_overlap, max(vif_with_calendar) FILTER (WHERE scheme = 'C') AS overlap_with_calendar FROM clean.overlap GROUP BY 1, 2),
w AS (SELECT brand, count(*) AS weeks, percentile_cont(0.5) WITHIN GROUP (ORDER BY orders) AS median_weekly_orders,
             bool_or(has_impossible_day) AS impossible_day, min(week_start) AS first_week, max(week_start) AS last_week, min(currency) AS currency FROM clean.weekly GROUP BY 1),
b AS (SELECT brand, min(organisation_vertical) AS category FROM clean.brand_daily GROUP BY 1)
SELECT u.scheme, brand, b.category, w.currency, w.first_week, w.last_week, w.weeks, w.median_weekly_orders, u.channels, u.channel_list,
       round(v.highest_overlap::numeric, 2) AS highest_overlap, round(v.overlap_with_calendar::numeric, 2) AS overlap_with_calendar, coalesce(j.size >= 5 AND j.uses_paid_search, false) AS branded_search_break, u.longest_quiet_run, w.impossible_day, g.keep AS independent,
       g.keep AND NOT w.impossible_day AND w.weeks >= 104 AND u.channels >= 2 AND v.highest_overlap < 5 AND u.longest_quiet_run < 8 AND NOT coalesce(j.size >= 5 AND j.uses_paid_search, false) AS qualifies_two,
       g.keep AND NOT w.impossible_day AND w.weeks >= 104 AND u.channels >= 3 AND v.highest_overlap < 5 AND u.longest_quiet_run < 8 AND NOT coalesce(j.size >= 5 AND j.uses_paid_search, false) AS qualifies_three
FROM u JOIN w USING (brand) JOIN b USING (brand) JOIN clean.brand_group g USING (brand) LEFT JOIN v USING (scheme, brand) LEFT JOIN clean.branded_jump j USING (brand);

SELECT scheme AS "Grouping", count(*) AS "Brands", count(*) FILTER (WHERE qualifies_three) AS "Qualify, Three or More Channels", count(*) FILTER (WHERE qualifies_two) AS "Qualify, Two or More Channels"
FROM clean.fitness GROUP BY 1 ORDER BY 1;

-- Why brands do not qualify (grouping C). A brand is counted at the first test it fails, and also under every test it fails.
WITH t AS (
  SELECT f.brand, r.* FROM clean.fitness f CROSS JOIN LATERAL (VALUES
    (1, 'Repeats Another Brand''s Sales', NOT independent), (2, 'Under 104 Complete Weeks', weeks < 104), (3, 'Impossible Order Counts', impossible_day),
    (4, 'Only One Channel in Use', channels < 2), (5, 'Channel Overlap of 5 or More', channels >= 2 AND highest_overlap >= 5),
    (6, 'Break of Eight Weeks or More in a Channel', longest_quiet_run >= 8),
    (7, 'Branded Search Clicks Jump Fivefold', branded_search_break)) r(n, reason, fails) WHERE scheme = 'C'
), x AS (SELECT *, min(n) FILTER (WHERE fails) OVER (PARTITION BY brand) AS first_fail FROM t)
SELECT n AS "No.", reason AS "Reason", count(*) FILTER (WHERE n = first_fail) AS "Removed at This Test",
       (SELECT count(*) FROM clean.brand_group) - sum(count(*) FILTER (WHERE n = first_fail)) OVER (ORDER BY n) AS "Brands Left", count(*) FILTER (WHERE fails) AS "All Brands Failing This Test"
FROM x GROUP BY 1, 2 ORDER BY 1;

SELECT f.brand AS "Brand", category AS "Category", currency AS "Currency", weeks AS "Weeks", first_week AS "First Week", last_week AS "Last Week", median_weekly_orders AS "Median Weekly Orders",
       channels AS "Channels", channel_list AS "Channels in Use", highest_overlap AS "Highest Overlap", overlap_with_calendar AS "Overlap With Trend and Season", longest_quiet_run AS "Longest Quiet Run (Weeks)", qualifies_three AS "Three or More",
       (SELECT round(size, 1) FROM clean.level_jump j WHERE j.brand = f.brand AND series = 'Orders') AS "Largest Jump in Orders",
       (SELECT round(max(size), 1) FROM clean.level_jump j WHERE j.brand = f.brand AND series <> 'Orders') AS "Largest Jump in a Channel"
FROM clean.fitness f WHERE scheme = 'C' AND qualifies_two ORDER BY qualifies_three DESC, weeks DESC;

-- Brands that pass every test in the brief and fail only the added branded search test.
SELECT f.brand AS "Brand", weeks AS "Weeks", channels AS "Channels", highest_overlap AS "Highest Overlap", j.week_start AS "Week of Jump", j.before AS "Branded Clicks a Week Before", j.after AS "After", j.size AS "Times"
FROM clean.fitness f JOIN clean.branded_jump j USING (brand)
WHERE scheme = 'C' AND independent AND NOT impossible_day AND weeks >= 104 AND channels >= 2 AND highest_overlap < 5 AND longest_quiet_run < 8 AND branded_search_break ORDER BY channels DESC, weeks DESC;

-- How much do the cutoffs matter? Brands that qualify with three or more channels, and with two or more.
SELECT w AS "Weeks Needed", o AS "Overlap Limit", k AS "Longest Break Allowed (Weeks)",
       count(*) FILTER (WHERE channels >= 3) AS "Three or More Channels", count(*) AS "Two or More Channels"
FROM clean.fitness CROSS JOIN unnest(ARRAY[104, 130, 156]) w CROSS JOIN unnest(ARRAY[5, 10]) o CROSS JOIN unnest(ARRAY[4, 8, 13]) k
WHERE scheme = 'C' AND independent AND NOT impossible_day AND NOT branded_search_break AND channels >= 2 AND weeks >= w AND highest_overlap < o AND longest_quiet_run < k
GROUP BY 1, 2, 3 ORDER BY 1, 2, 3;

-- Where are the biggest level changes in the brands that qualify with three or more channels?
SELECT j.brand AS "Brand", series AS "Series", week_start AS "Week of Change", after_vs_before AS "Next Eight Weeks vs. Previous Eight"
FROM clean.level_jump j JOIN clean.fitness f USING (brand)
WHERE f.scheme = 'C' AND qualifies_three AND size >= 3 ORDER BY f.weeks DESC, j.brand, size DESC;
