-- Step 5: Trap 2, Mixed Currencies
-- Author: Peter Thompson
-- Data: Anderson, A. (2024), figshare, https://doi.org/10.6084/m9.figshare.25314841.v3 (CC BY 4.0)
-- Nothing is removed. Money is never added across brands. Brands are compared with ratios only.
SELECT currency_code AS "Currency", count(DISTINCT brand) AS "Brands",
       round((percentile_cont(0.5) WITHIN GROUP (ORDER BY sales / all_purchases))::numeric, 2) AS "Median Order Value (Local)"
FROM clean.brand_daily GROUP BY 1 ORDER BY 2 DESC, 1;

SELECT count(*) AS "Brands", count(*) FILTER (WHERE n > 1) AS "Brands Changing Currency Over Time"
FROM (SELECT brand, count(DISTINCT currency_code) AS n FROM clean.brand_daily GROUP BY 1) c;

SELECT count(DISTINCT organisation_id) AS "Brands Whose Country Rows Use Another Currency"
FROM raw.daily r JOIN (SELECT DISTINCT organisation_id AS o, currency_code AS c FROM clean.brand_daily) b
  ON r.organisation_id = b.o AND r.currency_code <> b.c;

-- Sales per dollar (or pound, euro, and so on) of advertising has no currency, so it can be compared.
DROP VIEW IF EXISTS clean.brand_ratio;
CREATE VIEW clean.brand_ratio AS
SELECT brand, min(currency_code) AS currency_code, sum(sales) AS sales,
       sum(coalesce(google_paid_search_spend,0) + coalesce(google_shopping_spend,0) + coalesce(google_pmax_spend,0)
         + coalesce(google_display_spend,0) + coalesce(google_video_spend,0) + coalesce(meta_facebook_spend,0)
         + coalesce(meta_instagram_spend,0) + coalesce(meta_other_spend,0) + coalesce(tiktok_spend,0)) AS spend
FROM clean.brand_daily GROUP BY 1;

SELECT count(*) AS "Brands",
       round((percentile_cont(0.25) WITHIN GROUP (ORDER BY sales / spend))::numeric, 1) AS "Sales per Ad Dollar, 25th Percentile",
       round((percentile_cont(0.5) WITHIN GROUP (ORDER BY sales / spend))::numeric, 1) AS "Median",
       round((percentile_cont(0.75) WITHIN GROUP (ORDER BY sales / spend))::numeric, 1) AS "75th Percentile",
       count(*) FILTER (WHERE spend > sales) AS "Brands Spending More Than They Sell",
       count(*) FILTER (WHERE spend > 0.5 * sales) AS "Brands Spending Over Half of Sales"
FROM clean.brand_ratio;
SELECT brand AS "Brand", round(spend / sales, 2) AS "Ad Spending as Share of Sales"
FROM clean.brand_ratio WHERE spend > 0.5 * sales ORDER BY 2 DESC;
