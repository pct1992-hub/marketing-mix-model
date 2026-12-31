# Made-Up Sales With a Known Advertising Effect, Used by 04 and 05
# Author: Peter Thompson
b <- load_brand(read.csv("data/processed/weekly.csv"), "ab0b8d"); p <- prepare_time(b$week)
n <- p$n; avg <- mean(b$sales)
true_credit <- c(search = 5, shopping_pmax = 12, meta = 8)                       # percent of sales, 25 in total
truth <- data.frame(carry = 0.4, half = 1, waves = 2, bends = FALSE, calendar = FALSE)   # one of the 120 settings
base <- fit_mmm(b, 1:n, truth, ads = FALSE)$pred; season <- resid(lm(base ~ seq_len(n)))
leftover <- sd(b$sales - fit_mmm(b, 1:n, truth)$pred)                             # week-to-week noise like the main brand's
spread <- apply(log(pmax(b$x, 0.05 * rep(colMeans(b$x), each = n))), 2, function(v) sd(resid(lm(v ~ seq_len(n)))))
wave <- function() as.numeric(scale(stats::filter(rnorm(n + 50), 0.7, "recursive")[-(1:50)]))    # slow-moving random pattern
cases <- c("Spending Set at Random", "Spending Follows the Season", "Spending Follows Hidden Demand", "Hidden Demand, Ads Do Nothing")

# link: how closely spending follows demand (0 to 1). share: part of the noise that is hidden demand.
make_sales <- function(case, seed, link = 0.7, share = 0.5) {
  set.seed(seed); hidden <- wave(); if (case == 1) link <- 0
  follow <- switch(case, 0, as.numeric(scale(season)), hidden, hidden)
  x <- sapply(colnames(b$x), function(k) { v <- exp(spread[k] * (link * follow + sqrt(1 - link^2) * wave())); mean(b$x[, k]) * v / mean(v) })
  a <- sapply(colnames(x), function(k) diminish(carryover(x[, k], truth$carry), truth$half * mean(x[, k])))
  want <- if (case == 4) 0 * true_credit else true_credit
  ads <- sweep(a, 2, want / 100 * avg * n / colSums(a), "*")
  y <- base * (1 - sum(want) / 100) + rowSums(ads) + leftover * (sqrt(share) * hidden + sqrt(1 - share) * rnorm(n))
  nd <- colSums(ads) / colSums(a) * colMeans(x) / (colMeans(x[(n - 25):n, ]) + colMeans(x))^2
  list(x = x, y = y, true = 100 * colSums(ads) / sum(y), best = if (case == 4) NA else which.max(nd))
}
