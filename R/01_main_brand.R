# Main Brand: Baselines, Simple Regression, and the 120 Settings
# Author: Peter Thompson
# Data: Anderson, A. (2024), figshare, https://doi.org/10.6084/m9.figshare.25314841.v3 (CC BY 4.0)
# Run from the project folder: Rscript R/01_main_brand.R
source("R/functions.R")
brand <- "ab0b8d"; holdout <- 26
weekly <- read.csv("data/processed/weekly.csv")
b <- load_brand(weekly, brand)
n <- length(b$sales); train <- seq_len(n - holdout); test <- setdiff(seq_len(n), train); all_weeks <- seq_len(n)
recent <- colMeans(b$x[(n - 25):n, , drop = FALSE])
cat(sprintf("Brand %s: %d weeks, train to %s, test %s to %s\n", brand, n, b$week[max(train)] + 6, b$week[min(test)], b$week[n] + 6))

# 1. Baselines
last_year <- c(rep(NA, 52), b$sales[seq_len(n - 52)])
cat(sprintf("\nSame week last year: average error %.0f (%.1f%% of sales)\n", mae(b$sales[test], last_year[test]), 100 * mae(b$sales[test], last_year[test]) / mean(b$sales[test])))

# 2. Simple regression: raw spending, straight trend, two waves, no carryover or diminishing returns
s0 <- data.frame(carry = 0, half = 1, waves = 2, bends = FALSE, calendar = FALSE)
simple <- fit_mmm(b, train, s0, shape = FALSE); simple0 <- fit_mmm(b, train, s0, ads = FALSE); simple_all <- fit_mmm(b, all_weeks, s0, shape = FALSE)
cat("\nSimple regression, fitted on training weeks\n")
print(round(data.frame(sales_per_dollar = simple$coef[simple$channels], sales_per_dollar_all_weeks = simple_all$coef[simple_all$channels],
                       credit_pct_all_weeks = 100 * colSums(simple_all$credit) / sum(b$sales)), 2))
cat(sprintf("Fit in training: R squared %.2f with ads, %.2f without. Test error: %.0f with ads, %.0f without\n",
            1 - var(b$sales[train] - simple$pred[train]) / var(b$sales[train]), 1 - var(b$sales[train] - simple0$pred[train]) / var(b$sales[train]),
            mae(b$sales[test], simple$pred[test]), mae(b$sales[test], simple0$pred[test])))

# 3. All 120 settings. Settings are ranked with three 13-week tests inside the training weeks only.
g <- settings_grid
folds <- lapply(3:1, function(k) list(fit = seq_len(length(train) - 13 * k), check = length(train) - 13 * k + 1:13))
one <- function(i) {
  s <- g[i, ]
  cv <- mean(sapply(folds, function(f) mae(b$sales[f$check], fit_mmm(b, f$fit, s)$pred[f$check])))
  cv0 <- mean(sapply(folds, function(f) mae(b$sales[f$check], fit_mmm(b, f$fit, s, ads = FALSE)$pred[f$check])))
  tr <- fit_mmm(b, train, s); tr0 <- fit_mmm(b, train, s, ads = FALSE); al <- fit_mmm(b, all_weeks, s)
  cr <- 100 * colSums(al$credit) / sum(b$sales); nd <- next_dollar(al, recent)
  data.frame(s, inner_error = cv, inner_error_no_ads = cv0, test_error = mae(b$sales[test], tr$pred[test]), test_error_no_ads = mae(b$sales[test], tr0$pred[test]),
             t(setNames(cr, paste0("credit_", names(cr)))), credit_total = sum(cr), lowest_base = min(al$base),
             t(setNames(nd, paste0("next_", names(nd)))), best_next = names(nd)[which.max(nd)])
}
r <- do.call(rbind, lapply(seq_len(nrow(g)), one))
r$beats <- 1 - r$test_error / r$test_error_no_ads
r$credit_ok <- r$credit_total < 100 & r$lowest_base > 0 & apply(r[grep("^credit_(?!total|ok)", names(r), perl = TRUE)] >= 0, 1, all)
write.csv(r, "results/main_brand_settings.csv", row.names = FALSE)
pick <- which.min(r$inner_error)
cat("\nSetting chosen with training weeks only\n"); print(t(r[pick, ]))
cat("\nAcross all 120 settings\n")
print(round(sapply(r[grep("^(credit_|next_|beats|test_error|lowest)", names(r))][sapply(r[grep("^(credit_|next_|beats|test_error|lowest)", names(r))], is.numeric)], quantile, c(0, .1, .5, .9, 1)), 2))
cat("\nChannel with the highest next-dollar return\n"); print(round(100 * prop.table(table(r$best_next)), 0))
cat(sprintf("Credit adds up in %d of 120. Beats no-ads by 5%% or more in %d of 120. Best no-ads version by inner test: test error %.0f\n",
            sum(r$credit_ok), sum(r$beats >= .05), r$test_error_no_ads[which.min(r$inner_error_no_ads)]))
