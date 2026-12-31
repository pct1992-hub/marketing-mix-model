-- Step 2: Load the Raw File
-- Author: Peter Thompson
-- Data: Anderson, A. (2024), figshare, https://doi.org/10.6084/m9.figshare.25314841.v3 (CC BY 4.0)
-- Loads only when raw.daily is empty, so running it twice cannot duplicate or overwrite the data.
SELECT (count(*) = 0) AS raw_is_empty FROM raw.daily \gset
\if :raw_is_empty
\copy raw.daily FROM 'data/raw/conjura_mmm_data.csv' WITH (FORMAT csv, HEADER true)
\else
\echo raw.daily already holds data, so nothing was loaded.
\endif
ANALYZE raw.daily;
