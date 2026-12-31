-- Step 6: Trap 10, What a Blank Spending Cell Means
-- Author: Peter Thompson
-- Data: Anderson, A. (2024), figshare, https://doi.org/10.6084/m9.figshare.25314841.v3 (CC BY 4.0)
-- One row per brand, day, and channel.
DROP VIEW IF EXISTS clean.channel_daily CASCADE;
CREATE VIEW clean.channel_daily AS
SELECT b.brand, b.date_day, b.week_start, v.*
FROM clean.brand_daily b CROSS JOIN LATERAL (VALUES
  ('Google Paid Search', google_paid_search_spend, google_paid_search_clicks, google_paid_search_impressions),
  ('Google Shopping', google_shopping_spend, google_shopping_clicks, google_shopping_impressions),
  ('Google Performance Max', google_pmax_spend, google_pmax_clicks, google_pmax_impressions),
  ('Google Display', google_display_spend, google_display_clicks, google_display_impressions),
  ('Google Video', google_video_spend, google_video_clicks, google_video_impressions),
  ('Meta Facebook', meta_facebook_spend, meta_facebook_clicks, meta_facebook_impressions),
  ('Meta Instagram', meta_instagram_spend, meta_instagram_clicks, meta_instagram_impressions),
  ('Meta Other', meta_other_spend, meta_other_clicks, meta_other_impressions),
  ('TikTok', tiktok_spend, tiktok_clicks, tiktok_impressions)
) AS v(channel, spend, clicks, impressions);

WITH e AS (
  SELECT brand, channel, min(date_day) FILTER (WHERE spend IS NOT NULL) AS first_seen,
         max(date_day) FILTER (WHERE spend IS NOT NULL) AS last_seen
  FROM clean.channel_daily GROUP BY 1, 2
)
SELECT c.channel AS "Channel", count(*) AS "Brand-Days", count(*) FILTER (WHERE spend IS NULL) AS "Blank Spending",
       count(*) FILTER (WHERE spend IS NULL AND (clicks IS NOT NULL OR impressions IS NOT NULL)) AS "Blank Spending, but Clicks or Views Recorded",
       count(*) FILTER (WHERE spend = 0 AND (clicks > 0 OR impressions > 0)) AS "Zero Spending, but Clicks or Views Recorded",
       count(DISTINCT c.brand) FILTER (WHERE spend > 0) AS "Brands Using It",
       count(*) FILTER (WHERE spend IS NULL AND date_day BETWEEN first_seen AND last_seen) AS "Blanks Between First and Last Use"
FROM clean.channel_daily c JOIN e USING (brand, channel)
GROUP BY 1 ORDER BY 3;
