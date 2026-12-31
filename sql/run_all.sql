-- Run Steps 1 to 17 in Order
-- Author: Peter Thompson
-- Data: Anderson, A. (2024), figshare, https://doi.org/10.6084/m9.figshare.25314841.v3 (CC BY 4.0)
-- In pgAdmin's PSQL Tool, connected to marketing_mix, from the project folder:  \i sql/run_all.sql
\set ON_ERROR_STOP on
SELECT current_database() = 'marketing_mix' AS right_database \gset
\if :right_database
\else
\echo Stopped. Connect to the marketing_mix database first.
\quit
\endif
\pset pager off
\pset footer off
SET client_min_messages = warning;
\echo Running 01_create_raw_table
\o sql/output/01_create_raw_table.txt
\i sql/01_create_raw_table.sql
\o
\echo Running 02_load_raw
\o sql/output/02_load_raw.txt
\i sql/02_load_raw.sql
\o
\echo Running 03_check_load
\o sql/output/03_check_load.txt
\i sql/03_check_load.sql
\o
\echo Running 04_trap_01_all_territories
\o sql/output/04_trap_01_all_territories.txt
\i sql/04_trap_01_all_territories.sql
\o
\echo Running 05_trap_02_currencies
\o sql/output/05_trap_02_currencies.txt
\i sql/05_trap_02_currencies.sql
\o
\echo Running 06_trap_10_blank_spending
\o sql/output/06_trap_10_blank_spending.txt
\i sql/06_trap_10_blank_spending.sql
\o
\echo Running 07_trap_11_partial_weeks_and_extreme_days
\o sql/output/07_trap_11_partial_weeks_and_extreme_days.txt
\i sql/07_trap_11_partial_weeks_and_extreme_days.sql
\o
\echo Running 08_build_weekly_totals
\o sql/output/08_build_weekly_totals.txt
\i sql/08_build_weekly_totals.sql
\o
\echo Running 09_trap_03_spending_follows_demand
\o sql/output/09_trap_03_spending_follows_demand.txt
\i sql/09_trap_03_spending_follows_demand.sql
\o
\echo Running 10_combine_channels
\o sql/output/10_combine_channels.txt
\i sql/10_combine_channels.sql
\o
\echo Running 11_trap_04_channel_overlap
\o sql/output/11_trap_04_channel_overlap.txt
\i sql/11_trap_04_channel_overlap.sql
\o
\echo Running 12_traps_05_06_07_09_credit_missing_marketing_clicks_discounts
\o sql/output/12_traps_05_06_07_09_credit_missing_marketing_clicks_discounts.txt
\i sql/12_traps_05_06_07_09_credit_missing_marketing_clicks_discounts.sql
\o
\echo Running 13_trap_08_tracking_breaks
\o sql/output/13_trap_08_tracking_breaks.txt
\i sql/13_trap_08_tracking_breaks.sql
\o
\echo Running 14_new_finding_overlapping_brands
\o sql/output/14_new_finding_overlapping_brands.txt
\i sql/14_new_finding_overlapping_brands.sql
\o
\echo Running 15_score_fitness
\o sql/output/15_score_fitness.txt
\i sql/15_score_fitness.sql
\o
\echo Running 16_removal_log
\o sql/output/16_removal_log.txt
\i sql/16_removal_log.sql
\o
\echo Running 17_export_processed
\o sql/output/17_export_processed.txt
\i sql/17_export_processed.sql
\o
\echo All steps finished.
