-- Step 8: Build the Weekly Totals
-- Author: Peter Thompson
-- Data: Anderson, A. (2024), figshare, https://doi.org/10.6084/m9.figshare.25314841.v3 (CC BY 4.0)
-- Monday to Sunday. Blank spending counts as zero here, and long blank runs are flagged in step 13.
DROP TABLE IF EXISTS clean.weekly CASCADE;
CREATE TABLE clean.weekly AS
SELECT b.brand, b.week_start, min(currency_code) AS currency, sum(sales) AS sales,
       sum(all_purchases) AS orders, sum(first_purchases) AS new_customer_orders,
       sum(first_purchases_original_price - first_purchases_gross_discount) AS new_customer_sales,
       sum(all_purchases_original_price) AS value_before_discount, sum(all_purchases_gross_discount) AS discount,
       coalesce(sum(google_paid_search_spend),0) AS google_paid_search, coalesce(sum(google_shopping_spend),0) AS google_shopping,
       coalesce(sum(google_pmax_spend),0) AS google_pmax, coalesce(sum(google_display_spend),0) AS google_display,
       coalesce(sum(google_video_spend),0) AS google_video, coalesce(sum(meta_facebook_spend),0) AS meta_facebook,
       coalesce(sum(meta_instagram_spend),0) AS meta_instagram, coalesce(sum(meta_other_spend),0) AS meta_other,
       coalesce(sum(tiktok_spend),0) AS tiktok,
       coalesce(sum(direct_clicks),0) AS direct_clicks, coalesce(sum(branded_search_clicks),0) AS branded_search_clicks,
       coalesce(sum(organic_search_clicks),0) AS organic_search_clicks, coalesce(sum(email_clicks),0) AS email_clicks,
       coalesce(sum(referral_clicks),0) AS referral_clicks, coalesce(sum(all_other_clicks),0) AS all_other_clicks,
       bool_or(e.kind = 'Impossible') IS TRUE AS has_impossible_day, bool_or(e.kind = 'Extreme') IS TRUE AS has_extreme_day
FROM clean.brand_daily b JOIN clean.week_days w USING (brand, week_start)
LEFT JOIN clean.extreme_days e USING (brand, date_day)
GROUP BY 1, 2;
ALTER TABLE clean.weekly ADD PRIMARY KEY (brand, week_start);

-- Holiday week: the Monday to Sunday week that holds Black Friday (the day after the fourth Thursday in November).
DROP VIEW IF EXISTS clean.black_friday;
CREATE VIEW clean.black_friday AS
SELECT y AS year, bf AS black_friday, date_trunc('week', bf)::date AS week_start
FROM (SELECT y, (make_date(y, 11, 1) + ((4 - extract(isodow FROM make_date(y, 11, 1))::int + 7) % 7) + 22) AS bf
      FROM generate_series(2019, 2024) y) t;
SELECT year AS "Year", black_friday AS "Black Friday" FROM clean.black_friday ORDER BY 1;

SELECT count(*) AS "Brand-Weeks", count(DISTINCT brand) AS "Brands", min(week_start) AS "First Week", max(week_start) AS "Last Week"
FROM clean.weekly;
SELECT min(n) AS "Fewest Weeks", percentile_cont(0.5) WITHIN GROUP (ORDER BY n) AS "Median Weeks", max(n) AS "Most Weeks",
       count(*) FILTER (WHERE n >= 104) AS "Brands With 104 Weeks or More", count(*) FILTER (WHERE n <> span) AS "Brands With Gaps"
FROM (SELECT brand, count(*) AS n, (max(week_start) - min(week_start)) / 7 + 1 AS span FROM clean.weekly GROUP BY 1) w;
