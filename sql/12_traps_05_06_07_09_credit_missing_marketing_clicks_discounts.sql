-- Step 12: Traps 5, 6, 7, and 9
-- Author: Peter Thompson
-- Data: Anderson, A. (2024), figshare, https://doi.org/10.6084/m9.figshare.25314841.v3 (CC BY 4.0)
-- Trap 5, credit above 100%: nothing to remove yet. It becomes a pass or fail check on every model.
-- This shows where the check is most at risk: brands whose recorded spending is large next to sales.
SELECT count(*) FILTER (WHERE spend > sales) AS "Brands Spending More Than They Sell", count(*) AS "Brands" FROM clean.brand_ratio;

-- Trap 6, missing marketing: how much recorded traffic comes from sources with no spending column?
WITH c AS (
  SELECT brand, sum(coalesce(google_paid_search_clicks,0)::bigint + coalesce(google_shopping_clicks,0) + coalesce(google_pmax_clicks,0)
    + coalesce(google_display_clicks,0) + coalesce(google_video_clicks,0) + coalesce(meta_facebook_clicks,0)
    + coalesce(meta_instagram_clicks,0) + coalesce(meta_other_clicks,0) + coalesce(tiktok_clicks,0)) AS paid,
    sum(coalesce(email_clicks,0)) AS email, sum(coalesce(branded_search_clicks,0)) AS branded, sum(coalesce(all_other_clicks,0)) AS other,
    sum(coalesce(direct_clicks,0)::bigint + coalesce(branded_search_clicks,0) + coalesce(organic_search_clicks,0)
      + coalesce(email_clicks,0) + coalesce(referral_clicks,0) + coalesce(all_other_clicks,0)) AS unpaid
  FROM clean.brand_daily GROUP BY 1
)
SELECT count(*) AS "Brands", count(*) FILTER (WHERE email > 0) AS "With Email Clicks", count(*) FILTER (WHERE branded > 0) AS "With Branded Search Clicks",
       round((percentile_cont(0.5) WITHIN GROUP (ORDER BY 100.0 * unpaid / (paid + unpaid)))::numeric, 0) AS "Median % of Clicks Not Tied to Tracked Spending",
       round((percentile_cont(0.5) WITHIN GROUP (ORDER BY 100.0 * (email + branded + other) / (paid + unpaid)))::numeric, 0) AS "Median % From Email, Branded Search, and Other"
FROM c;

-- Trap 7, unpaid clicks may be caused by ads: do they rise and fall with ad spending?
SELECT count(r) AS "Brands", round((percentile_cont(0.5) WITHIN GROUP (ORDER BY r))::numeric, 2) AS "Median Correlation, Ad Spending and Direct Plus Branded Clicks",
       count(*) FILTER (WHERE r > 0.3) AS "Brands Above 0.3", count(*) FILTER (WHERE r < 0) AS "Brands Below 0"
FROM (SELECT brand, corr(spend::float8, (direct_clicks + branded_search_clicks)::float8) AS r FROM clean.weekly_total GROUP BY 1) t;

-- Trap 9, discounts: how deep are they, and do they move with ad spending?
WITH d AS (SELECT t.*, discount / value_before_discount AS rate, f.week_start IS NOT NULL AS bf
           FROM clean.weekly_total t LEFT JOIN clean.black_friday f USING (week_start)),
b AS (SELECT brand, corr(spend::float8, rate::float8) AS r, corr(sales::float8, rate::float8) AS rs,
             avg(rate) FILTER (WHERE NOT bf) AS normal, avg(rate) FILTER (WHERE bf) AS holiday FROM d GROUP BY 1)
SELECT count(*) AS "Brands", round(100 * (percentile_cont(0.5) WITHIN GROUP (ORDER BY normal))::numeric, 1) AS "Median Discount, Normal Weeks (%)",
       round(100 * (percentile_cont(0.5) WITHIN GROUP (ORDER BY holiday))::numeric, 1) AS "Median Discount, Black Friday Week (%)",
       round((percentile_cont(0.5) WITHIN GROUP (ORDER BY r))::numeric, 2) AS "Median Correlation With Ad Spending",
       round((percentile_cont(0.5) WITHIN GROUP (ORDER BY rs))::numeric, 2) AS "Median Correlation With Sales",
       count(*) FILTER (WHERE r > 0.3) AS "Brands Where Discounts and Ads Move Together (Above 0.3)"
FROM b;
