-- Step 11: Trap 4, Channels Move Together
-- Author: Peter Thompson
-- Data: Anderson, A. (2024), figshare, https://doi.org/10.6084/m9.figshare.25314841.v3 (CC BY 4.0)
-- Variance inflation factor (VIF) for each channel in use. It is the diagonal of the inverse of the
-- correlation matrix of weekly spending. 1 means no overlap, 5 or more is shaky, 10 or more cannot be separated.
-- With p_calendar = true, a straight-line trend and two yearly waves are added as extra columns. The model
-- will hold these too, so this version shows whether a channel can be told apart from trend and season.
DROP TABLE IF EXISTS clean.weekly_input CASCADE;
CREATE TABLE clean.weekly_input AS
SELECT m.scheme, m.brand, m.week_start, m.model_channel AS name, false AS calendar, m.spend::float8 AS value
FROM clean.weekly_model m JOIN clean.channel_use u USING (scheme, brand, model_channel) WHERE u.in_use
UNION ALL
SELECT s.scheme, w.brand, w.week_start, c.name, true, c.value
FROM clean.weekly w CROSS JOIN (SELECT DISTINCT scheme FROM clean.channel_map) s
CROSS JOIN LATERAL (SELECT (w.week_start - date '2019-01-01')::float8 AS d) t
CROSS JOIN LATERAL (VALUES ('~trend', d), ('~sin1', sin(2 * pi() * d / 365.25)), ('~cos1', cos(2 * pi() * d / 365.25)),
  ('~sin2', sin(4 * pi() * d / 365.25)), ('~cos2', cos(4 * pi() * d / 365.25))) c(name, value);
CREATE INDEX ON clean.weekly_input (scheme, brand, name, week_start);
ANALYZE clean.weekly_input;

DROP FUNCTION IF EXISTS clean.vif(text, text);
CREATE OR REPLACE FUNCTION clean.vif(p_scheme text, p_brand text, p_calendar boolean)
RETURNS TABLE (channel_name text, vif_value float8) LANGUAGE plpgsql STABLE AS $$
DECLARE ch text[]; k int; a float8[]; i int; j int; c int; p float8; f float8;
BEGIN
  SELECT array_agg(DISTINCT w.name) INTO ch FROM clean.weekly_input w
  WHERE w.scheme = p_scheme AND w.brand = p_brand AND (p_calendar OR NOT w.calendar);
  k := coalesce(array_length(ch, 1), 0);
  IF k = 0 THEN RETURN; END IF;
  a := array_fill(0::float8, ARRAY[k, 2 * k]);
  FOR i IN 1..k LOOP
    FOR j IN 1..k LOOP
      SELECT corr(x.value, y.value) INTO f
      FROM clean.weekly_input x JOIN clean.weekly_input y USING (scheme, brand, week_start)
      WHERE x.scheme = p_scheme AND x.brand = p_brand AND x.name = ch[i] AND y.name = ch[j];
      a[i][j] := f;
    END LOOP;
    a[i][k + i] := 1;
  END LOOP;
  FOR c IN 1..k LOOP                       -- turn the left half into the identity matrix
    p := a[c][c];
    FOR j IN 1..2 * k LOOP a[c][j] := a[c][j] / p; END LOOP;
    FOR i IN 1..k LOOP
      IF i <> c THEN
        f := a[i][c];
        FOR j IN 1..2 * k LOOP a[i][j] := a[i][j] - f * a[c][j]; END LOOP;
      END IF;
    END LOOP;
  END LOOP;
  FOR i IN 1..k LOOP channel_name := ch[i]; vif_value := a[i][k + i]; RETURN NEXT; END LOOP;
END $$;

DROP TABLE IF EXISTS clean.overlap CASCADE;
CREATE TABLE clean.overlap AS
SELECT s.scheme, s.brand, v.channel_name AS model_channel, v.vif_value AS vif, k.vif_value AS vif_with_calendar
FROM (SELECT DISTINCT scheme, brand FROM clean.channel_use WHERE in_use) s CROSS JOIN LATERAL clean.vif(s.scheme, s.brand, false) v
JOIN LATERAL clean.vif(s.scheme, s.brand, s.scheme = 'C') k ON k.channel_name = v.channel_name;

SELECT scheme AS "Grouping", count(*) AS "Brands With Two or More Channels", count(*) FILTER (WHERE m < 5) AS "Overlap Below 5",
       count(*) FILTER (WHERE m >= 5 AND m < 10) AS "5 to 10 (Shaky)", count(*) FILTER (WHERE m >= 10) AS "10 or More (Cannot Separate)",
       round((percentile_cont(0.5) WITHIN GROUP (ORDER BY m))::numeric, 2) AS "Median Highest Overlap",
       CASE WHEN scheme = 'C' THEN count(*) FILTER (WHERE mc >= 5) END AS "5 or More Once Trend and Season Are Added"
FROM (SELECT scheme, brand, max(vif) AS m, max(vif_with_calendar) AS mc, count(*) AS k FROM clean.overlap GROUP BY 1, 2) t WHERE k >= 2 GROUP BY 1 ORDER BY 1;
SELECT scheme AS "Grouping", brand AS "Brand", model_channel AS "Channel", round(vif::numeric, 1) AS "Overlap (VIF)"
FROM clean.overlap WHERE vif >= 5 ORDER BY 1, 2, 4 DESC;
