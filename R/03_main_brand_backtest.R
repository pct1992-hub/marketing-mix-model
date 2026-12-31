# Main Brand: Held-Back Weeks, Week by Week
# Author: Peter Thompson
# Data: Anderson, A. (2024), figshare, https://doi.org/10.6084/m9.figshare.25314841.v3 (CC BY 4.0)
# Run from the project folder, after R/01_main_brand.R: Rscript R/03_main_brand_backtest.R
source("R/functions.R")
b <- load_brand(read.csv("data/processed/weekly.csv"), "ab0b8d"); train <- 1:142; test <- 143:168
r <- read.csv("results/main_brand_settings.csv"); s <- settings_grid[which.min(r$inner_error), ]
out <- data.frame(series = "ab0b8d", week = b$week[test], actual = b$sales[test], with_ads = fit_mmm(b, train, s)$pred[test],
                  without_ads = fit_mmm(b, train, s, ads = FALSE)$pred[test], same_week_last_year = b$sales[test - 52], ad_spending = rowSums(b$x)[test])
write.csv(out, "results/main_brand_backtest.csv", row.names = FALSE)
low <- out$week >= as.Date("2023-07-31") & out$week <= as.Date("2023-09-25"); before <- out$week < as.Date("2023-07-31")
cat("July 31 to October 1, averages\n"); print(round(colMeans(out[low, -(1:2)]))); cat("May 22 to July 30, averages\n"); print(round(colMeans(out[before, -(1:2)])))
