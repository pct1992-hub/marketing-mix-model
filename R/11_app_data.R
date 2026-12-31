# Save What the App Needs, So It Never Refits a Model
# Author: Peter Thompson
# Data: Anderson, A. (2024), figshare, https://doi.org/10.6084/m9.figshare.25314841.v3 (CC BY 4.0)
# Run from the project folder, after 02, 05, 07, and 09: Rscript R/11_app_data.R
source("R/bayes.R")
b <- load_brand(read.csv("data/processed/weekly.csv"), "ab0b8d"); n <- length(b$sales); test <- (n - 25):n; z <- readRDS("models/main_brand_bayes.rds"); d <- bayes_data(b, 1:n)
runs <- c(cautious = "small_effects", middle = "main", optimistic = "large_effects")
draws <- lapply(runs, function(r) { m <- z[[r]]$draws; g <- function(v) unname(m[, sprintf("b_%s%d_Intercept", v, 1:3)])
  list(base = rowMeans(bayes_read(m, d)$base[, test]), b = g("b"), h = g("h")) })
checks <- read.csv("results/all_brands_checks.csv"); back <- read.csv("results/bayesian_backtest.csv")
keep <- c("series", "category", "weeks", "channels", "avg_weekly_sales", "error_ads", "error_no_ads", "error_last_year", "credit_total", "credit_lowest", "overlap", "top_channel", "top_channel_pct", "check_beats", "check_credit", "check_overlap", "check_settings", "checks_passed")
saveRDS(list(draws = draws, scale_y = d$scale_y, scale_x = unname(d$scale_x), now = unname(colMeans(b$x[test, ])), low = unname(apply(b$x, 2, min)), high = unname(apply(b$x, 2, max)),
  sales_now = mean(b$sales[test]), checks = checks[keep], planner_error = unlist(back[back$version == "main", c("with_ads", "without_ads", "last_year")])), "app/data/app_data.rds")
cat("Saved", round(file.size("app/data/app_data.rds") / 1e6, 2), "MB. Expected sales now:", round(mean(draws$middle$base)), "baseline\n")
