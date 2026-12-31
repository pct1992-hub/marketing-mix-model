# Ranges for the Main Brand
# Author: Peter Thompson
# Data: Anderson, A. (2024), figshare, https://doi.org/10.6084/m9.figshare.25314841.v3 (CC BY 4.0)
# Run from the project folder: Rscript R/05_ranges.R
source("R/fast.R"); options(width = 200)
b <- load_brand(read.csv("data/processed/weekly.csv"), "ab0b8d"); p <- prepare_time(b$week)
f <- search_settings(p, b$x, b$sales); q <- function(v) quantile(v, c(.05, .5, .95))
out <- NULL
for (block in c(8, 4, 13)) {
  set.seed(2026); r <- resample_search(p, b$x, b$sales, f, 2000, block)
  rows <- rbind(r$credit, total = colSums(r$credit)); top <- rownames(r$next_dollar)[apply(r$next_dollar, 2, which.max)]
  out <- rbind(out, data.frame(block_weeks = block, measure = "credit_pct", channel = rownames(rows), estimate = c(f$credit, sum(f$credit)), t(apply(rows, 1, q)), top_share = NA),
    data.frame(block_weeks = block, measure = "next_dollar", channel = names(f$next_dollar), estimate = f$next_dollar, t(apply(r$next_dollar, 1, q)), top_share = as.numeric(100 * table(factor(top, names(f$next_dollar))) / 2000)))
  cat(sprintf("Blocks of %d weeks: total credit 100%% or more in %.0f%% of resamples, any channel below zero in %.0f%%, settings used %d\n", block,
    100 * mean(colSums(r$credit) >= 100), 100 * mean(apply(r$credit < 0, 2, any)), length(unique(r$setting))))
}
names(out)[5:7] <- c("lower", "middle", "upper"); write.csv(out, "results/main_brand_ranges.csv", row.names = FALSE)
print(cbind(out[1:3], round(out[4:8], 2)), row.names = FALSE); cat("R squared", round(f$r2, 2), "\n")

