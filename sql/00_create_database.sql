-- Step 0: Create the Database
-- Author: Peter Thompson
-- Data: Anderson, A. (2024), figshare, https://doi.org/10.6084/m9.figshare.25314841.v3 (CC BY 4.0)
-- Run once while connected to the postgres database. Does nothing if marketing_mix exists.
SELECT 'CREATE DATABASE marketing_mix'
WHERE NOT EXISTS (SELECT 1 FROM pg_database WHERE datname = 'marketing_mix')
\gexec
