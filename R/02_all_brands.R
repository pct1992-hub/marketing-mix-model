# Every Brand That Qualifies: The Same 120 Settings and Four Checks
# Author: Peter Thompson
# Data: Anderson, A. (2024), figshare, https://doi.org/10.6084/m9.figshare.25314841.v3 (CC BY 4.0)
# Run from the project folder: Rscript R/02_all_brands.R
source("R/functions.R")
weekly <- read.csv("data/processed/weekly.csv"); fitness <- read.csv("data/processed/fitness.csv")
fitness <- fitness[fitness$grouping == "C" & fitness$qualifies_two == "t", ]
holdout <- 26

run_brand <- function(id) {
  b <- load_brand(weekly, id); n <- length(b$sales); train <- seq_len(n - holdout); test <- (n - holdout + 1):n
  recent <- colMeans(b$x[test, , drop = FALSE]); total <- sum(b$sales); g <- settings_grid
  folds <- lapply(3:1, function(k) list(fit = seq_len(length(train) - 13 * k), check = length(train) - 13 * k + 1:13))
  res <- do.call(rbind, lapply(seq_len(nrow(g)), function(i) {
    s <- g[i, ]
    inner <- mean(sapply(folds, function(f) mae(b$sales[f$check], fit_mmm(b, f$fit, s)$pred[f$check])))
    tr <- fit_mmm(b, train, s); tr0 <- fit_mmm(b, train, s, ads = FALSE); al <- fit_mmm(b, seq_len(n), s); cr <- 100 * colSums(al$credit) / total
    data.frame(series = id, s, inner_error = inner, test_error = mae(b$sales[test], tr$pred[test]), test_error_no_ads = mae(b$sales[test], tr0$pred[test]),
               credit_total = sum(cr), credit_lowest = min(cr), lowest_base = min(al$base), best_next = names(recent)[which.max(next_dollar(al, recent))])
  }))
  res$credit_ok <- res$credit_total < 100 & res$credit_lowest >= 0 & res$lowest_base > 0
  p <- res[which.min(res$inner_error), ]; top <- sort(table(res$best_next), decreasing = TRUE)[1]
  last_year <- mae(b$sales[test], b$sales[test - 52]); f <- fitness[fitness$series == id, ]
  list(all = res, sum = data.frame(series = id, category = f$category, weeks = n, channels = ncol(b$x), avg_weekly_sales = mean(b$sales[test]),
    error_ads = p$test_error, error_no_ads = p$test_error_no_ads, error_last_year = last_year, better_than_no_ads_pct = 100 * (1 - p$test_error / p$test_error_no_ads),
    credit_total = p$credit_total, credit_lowest = p$credit_lowest, settings_credit_ok = sum(res$credit_ok), settings_over_100 = sum(res$credit_total >= 100), overlap = f$overlap_with_calendar,
    top_channel = names(top), top_channel_pct = 100 * as.numeric(top) / nrow(res),
    check_beats = p$test_error <= 0.95 * p$test_error_no_ads & p$test_error < last_year, check_credit = p$credit_ok, check_overlap = f$overlap_with_calendar < 5, check_settings = as.numeric(top) / nrow(res) >= 0.8))
}
out <- lapply(fitness$series, run_brand)
s <- do.call(rbind, lapply(out, `[[`, "sum")); s$checks_passed <- rowSums(s[grep("^check_", names(s))]); s <- s[order(-s$checks_passed, -s$weeks), ]
write.csv(do.call(rbind, lapply(out, `[[`, "all")), "results/all_brands_settings.csv", row.names = FALSE)
write.csv(s, "results/all_brands_checks.csv", row.names = FALSE)
options(width = 220)
print(cbind(s[c("series", "weeks", "channels")], error_pct = round(100 * s$error_ads / s$avg_weekly_sales, 1), no_ads_pct = round(100 * s$error_no_ads / s$avg_weekly_sales, 1),
            last_year_pct = round(100 * s$error_last_year / s$avg_weekly_sales, 1), better = round(s$better_than_no_ads_pct, 1), credit = round(s$credit_total), low = round(s$credit_lowest, 1),
            ok120 = s$settings_credit_ok, over100 = s$settings_over_100, vif = s$overlap, top = s$top_channel, top_pct = round(s$top_channel_pct), s[grep("^check", names(s))]), row.names = FALSE)
cat("\nBrands passing each check, of", nrow(s), "\n"); print(colSums(s[grep("^check_", names(s))]))
cat("Beats no-ads by 5% (ignoring last year):", sum(s$better_than_no_ads_pct >= 5), "| beats last year:", sum(s$error_ads < s$error_last_year), "| all four:", sum(s$checks_passed == 4),
    "| chosen setting credits over 100%:", sum(s$credit_total >= 100), "| any setting over 100%:", sum(s$settings_over_100 > 0), "| settings over 100% in all:", sum(s$settings_over_100), "of", 120 * nrow(s), "\n")
