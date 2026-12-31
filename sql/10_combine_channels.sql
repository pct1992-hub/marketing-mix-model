-- Step 10: Combine Channels (Needed Before Traps 4 and 8)
-- Author: Peter Thompson
-- Data: Anderson, A. (2024), figshare, https://doi.org/10.6084/m9.figshare.25314841.v3 (CC BY 4.0)
-- Three groupings are carried side by side, so the effect of the choice is visible:
--   A = the nine channels as given
--   B = Shopping with Performance Max, and Display with Video
--   C = B, plus Facebook, Instagram, and other Meta as one channel
-- In every grouping, a channel under 5% of a brand's spending is folded into its platform's
-- largest channel. If its platform has no channel at 5% or more, it is left out.
DROP TABLE IF EXISTS clean.channel_map CASCADE;
CREATE TABLE clean.channel_map (scheme text, channel text, grp text, platform text);
INSERT INTO clean.channel_map
SELECT s, c, CASE
    WHEN s <> 'A' AND c IN ('Google Shopping', 'Google Performance Max') THEN 'Google Shopping and PMax'
    WHEN s <> 'A' AND c IN ('Google Display', 'Google Video') THEN 'Google Display and Video'
    WHEN s = 'C' AND c LIKE 'Meta%' THEN 'Meta' ELSE c END, split_part(c, ' ', 1)
FROM unnest(ARRAY['A','B','C']) s, unnest(ARRAY['Google Paid Search','Google Shopping','Google Performance Max','Google Display',
  'Google Video','Meta Facebook','Meta Instagram','Meta Other','TikTok']) c;

DROP TABLE IF EXISTS clean.weekly_group CASCADE;
CREATE TABLE clean.weekly_group AS
SELECT m.scheme, w.brand, w.week_start, m.platform, m.grp, sum(v.spend) AS spend
FROM clean.weekly w CROSS JOIN LATERAL (VALUES
  ('Google Paid Search', google_paid_search), ('Google Shopping', google_shopping), ('Google Performance Max', google_pmax),
  ('Google Display', google_display), ('Google Video', google_video), ('Meta Facebook', meta_facebook),
  ('Meta Instagram', meta_instagram), ('Meta Other', meta_other), ('TikTok', tiktok)) v(channel, spend)
JOIN clean.channel_map m USING (channel)
GROUP BY 1, 2, 3, 4, 5;

DROP TABLE IF EXISTS clean.group_share CASCADE;
CREATE TABLE clean.group_share AS
WITH s AS (SELECT scheme, brand, platform, grp, sum(spend) AS spend FROM clean.weekly_group GROUP BY 1, 2, 3, 4),
p AS (SELECT *, spend / nullif(sum(spend) OVER (PARTITION BY scheme, brand), 0) AS share FROM s),
big AS (SELECT DISTINCT ON (scheme, brand, platform) scheme, brand, platform, grp AS largest
        FROM p WHERE share >= 0.05 ORDER BY scheme, brand, platform, spend DESC, grp)
SELECT p.*, CASE WHEN p.share >= 0.05 THEN p.grp ELSE big.largest END AS model_channel
FROM p LEFT JOIN big USING (scheme, brand, platform);

DROP TABLE IF EXISTS clean.weekly_model CASCADE;
CREATE TABLE clean.weekly_model AS
SELECT g.scheme, g.brand, g.week_start, s.model_channel, sum(g.spend) AS spend
FROM clean.weekly_group g JOIN clean.group_share s USING (scheme, brand, platform, grp)
WHERE s.model_channel IS NOT NULL
GROUP BY 1, 2, 3, 4;
CREATE INDEX ON clean.weekly_model (scheme, brand, week_start);
ANALYZE clean.weekly_model;

-- How active is each channel, and what is its longest quiet run? A week counts as active only when
-- the channel gets at least 1% of the brand's spending that week. Otherwise a few dollars of leftover
-- spending would make a paused channel look active.
DROP TABLE IF EXISTS clean.channel_use CASCADE;
CREATE TABLE clean.channel_use AS
WITH t AS (SELECT scheme, brand, week_start, sum(spend) AS total FROM clean.weekly_group GROUP BY 1, 2, 3),
a AS (SELECT m.*, m.spend > 0 AND m.spend >= 0.01 * t.total AS active FROM clean.weekly_model m JOIN t USING (scheme, brand, week_start)),
r AS (
  SELECT *, row_number() OVER (PARTITION BY scheme, brand, model_channel ORDER BY week_start)
          - row_number() OVER (PARTITION BY scheme, brand, model_channel, active ORDER BY week_start) AS run_id
  FROM a
), z AS (
  SELECT scheme, brand, model_channel, max(n) AS longest_quiet_run FROM (
    SELECT scheme, brand, model_channel, run_id, count(*) AS n FROM r WHERE NOT active GROUP BY 1, 2, 3, 4) q
  GROUP BY 1, 2, 3
)
SELECT a.scheme, a.brand, a.model_channel, count(*) AS weeks, count(*) FILTER (WHERE active) AS active_weeks,
       count(*) FILTER (WHERE active) > 0.5 * count(*) AS in_use, coalesce(max(z.longest_quiet_run), 0) AS longest_quiet_run
FROM a LEFT JOIN z USING (scheme, brand, model_channel)
GROUP BY 1, 2, 3;

SELECT scheme AS "Grouping", count(*) FILTER (WHERE k = 1) AS "One Channel", count(*) FILTER (WHERE k = 2) AS "Two",
       count(*) FILTER (WHERE k = 3) AS "Three", count(*) FILTER (WHERE k >= 4) AS "Four or More", count(*) AS "Brands"
FROM (SELECT scheme, brand, count(*) FILTER (WHERE in_use) AS k FROM clean.channel_use GROUP BY 1, 2) t GROUP BY 1 ORDER BY 1;

SELECT count(DISTINCT brand) AS "Brands With a Channel Left Out", round(100 * max(share), 1) AS "Largest Share Left Out (%)"
FROM clean.group_share WHERE scheme = 'C' AND model_channel IS NULL AND spend > 0;
