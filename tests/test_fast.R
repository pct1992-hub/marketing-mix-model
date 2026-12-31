# The Fast Search Must Match the Plain Version
# Author: Peter Thompson
source("R/fast.R")
weekly <- read.csv("data/processed/weekly.csv"); r <- read.csv("results/all_brands_checks.csv")
for (id in c("ab0b8d", "b01972", "72a86a", "ff5c2c")) {
  b <- load_brand(weekly, id); f <- search_settings(prepare_time(b$week), b$x, b$sales); z <- r[r$series == id, ]
  stopifnot(abs(sum(f$credit) - z$credit_total) < 1e-4, abs(f$error - z$error_ads) < 1e-2, abs(100 * f$better - z$better_than_no_ads_pct) < 1e-4)
}
cat("Fast version matches for four brands.\n")
b <- load_brand(weekly, "ab0b8d"); p <- prepare_time(b$week); set.seed(1)
Y <- sapply(1:20, function(i) b$sales * runif(length(b$sales), .7, 1.3)); m <- search_many(p, b$x, Y)
for (i in 1:20) { f <- search_settings(p, b$x, Y[, i])
  stopifnot(m$setting[i] == f$setting, max(abs(m$credit[, i] - f$credit)) < 1e-6, max(abs(m$next_dollar[, i] - f$next_dollar)) < 1e-9) }
cat("Many-at-once version matches for 20 series.\n")
