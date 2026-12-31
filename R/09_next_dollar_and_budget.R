# Credit, the Next Dollar, a Same-Total Budget, and Which Channel to Test
# Author: Peter Thompson
# Data: Anderson, A. (2024), figshare, https://doi.org/10.6084/m9.figshare.25314841.v3 (CC BY 4.0)
# Run from the project folder, after 07_bayesian.R: Rscript R/09_next_dollar_and_budget.R
source("R/bayes.R"); options(width = 200)
b <- load_brand(read.csv("data/processed/weekly.csv"), "ab0b8d"); n <- length(b$sales); K <- ncol(b$x); ch <- colnames(b$x)
z <- readRDS("models/main_brand_bayes.rds"); test <- (n - 25):n; train <- 1:(n - 26); q <- function(v) unname(quantile(v, c(.05, .5, .95))); margin <- 0.5
full <- c("main", "small_effects", "large_effects", "near_normal", "calendar"); read_run <- function(r, rows, ...) bayes_read(z[[r]]$draws, bayes_data(b, rows, ...))
o <- lapply(setNames(full, full), function(r) read_run(r, 1:n, r == "calendar"))

# Credit for each version
credit <- do.call(rbind, lapply(full, function(r) { cr <- sapply(o[[r]]$part, function(m) 100 * rowSums(m) / sum(b$sales)); cr <- cbind(cr, total = rowSums(cr)); l <- apply(cr, 2, q)
  data.frame(version = r, channel = colnames(cr), estimate = l[2, ], lower = l[1, ], upper = l[3, ], share_of_spending = 100 * c(colSums(b$x) / sum(b$x), 1), below_zero_pct = 100 * colMeans(cr < 0), over_100_pct = 100 * colMeans(cr >= 100), baseline_ok_pct = 100 * mean(apply(o[[r]]$base > 0, 1, all))) }))
write.csv(credit, "results/bayesian_credit.csv", row.names = FALSE); cat("CREDIT\n"); print(cbind(credit[1:2], round(credit[-(1:2)], 1)), row.names = FALSE)

# Held-back weeks: with and without advertising
err <- function(r, cal, ads) { f <- read_run(r, train, cal, ads = ads); mean(abs(b$sales[test] - colMeans(f$base + Reduce(`+`, f$part))[test])) }
back <- data.frame(version = c("main", "calendar"), with_ads = c(err("train", FALSE, TRUE), err("train_calendar", TRUE, TRUE)), without_ads = c(err("train_no_ads", FALSE, FALSE), err("train_calendar_no_ads", TRUE, FALSE)), last_year = mean(abs(b$sales[test] - b$sales[test - 52])))
back$better_pct <- 100 * (1 - back$with_ads / back$without_ads); write.csv(back, "results/bayesian_backtest.csv", row.names = FALSE); cat("\nHELD-BACK WEEKS\n"); print(back, digits = 5, row.names = FALSE)

# Next dollar at the average spending of the last 26 weeks
now <- colMeans(b$x[test, ]); high <- apply(b$x, 2, max); low <- apply(b$x, 2, min); nd <- list()
for (r in full) nd[[r]] <- sapply(1:K, function(k) o[[r]]$slope(k, now[k]))
next_d <- do.call(rbind, lapply(full, function(r) { l <- apply(nd[[r]], 2, q); data.frame(version = r, channel = ch, spending_now = now, estimate = l[2, ], lower = l[1, ], upper = l[3, ], top_pct = 100 * tabulate(max.col(nd[[r]]), K) / nrow(nd[[r]]), pays_at_50_margin_pct = 100 * colMeans(margin * nd[[r]] > 1)) }))
write.csv(next_d, "results/bayesian_next_dollar.csv", row.names = FALSE); cat("\nNEXT DOLLAR\n"); print(cbind(next_d[1:2], round(next_d[-(1:2)], 2)), row.names = FALSE)

# Same total budget: try every split in steps of 1%, inside the lowest and highest weekly spending seen in the data
total <- sum(now); g <- expand.grid(s1 = 0:100, s2 = 0:100); g <- as.matrix(cbind(g, 100 - g$s1 - g$s2)) / 100 * total; colnames(g) <- ch
g <- g[g[, 3] >= 0 & apply(g, 1, function(v) all(v >= low & v <= high)), ]
budget <- function(r) {
  at <- lapply(1:K, function(k) { u <- sort(unique(g[, k])); m <- o[[r]]$curve(k, u); list(m = m, i = match(g[, k], u)) }); base <- Reduce(`+`, lapply(1:K, function(k) o[[r]]$curve(k, now[k])[, 1]))
  avg <- Reduce(`+`, lapply(at, function(a) colMeans(a$m)[a$i])); best <- which.max(avg); gain <- Reduce(`+`, lapply(at, function(a) a$m[, a$i[best]])) - base
  each <- Reduce(`+`, lapply(at, function(a) a$m[seq(1, 4000, 4), a$i])); own <- g[max.col(each, "first"), ] / total * 100
  l <- q(gain); s <- apply(own, 2, q)
  data.frame(version = r, channel = ch, now = now, now_share = 100 * now / total, best = g[best, ], best_share = 100 * g[best, ] / total, share_lower = s[1, ], share_upper = s[3, ], highest_seen = high, change_in_sales = mean(gain), change_lower = l[1], change_upper = l[3], chance_better_pct = 100 * mean(gain > 0))
}
bud <- do.call(rbind, lapply(full, budget)); write.csv(bud, "results/budget.csv", row.names = FALSE); cat("\nSAME-TOTAL BUDGET, weekly dollars, total", round(total), "\n"); print(cbind(bud[1:2], round(bud[-(1:2)], 1)), row.names = FALSE)

# Which channel to test: the expected weekly cost of keeping or cutting it wrongly, using what the model knows now
pick <- do.call(rbind, lapply(c(.3, .5, .7), function(m) do.call(rbind, lapply(1:K, function(k) { net <- m * o$main$curve(k, now[k])[, 1] - now[k]
  data.frame(margin = m, channel = ch[k], spending = now[k], expected_sales = mean(o$main$curve(k, now[k])), sales_lower = q(o$main$curve(k, now[k]))[1], sales_upper = q(o$main$curve(k, now[k]))[3], loses_money_pct = 100 * mean(net < 0), cost_of_wrong_call = if (mean(net) > 0) mean(pmax(0, -net)) else mean(pmax(0, net))) }))))
write.csv(pick, "results/test_choice.csv", row.names = FALSE); cat("\nWHICH CHANNEL TO TEST\n"); print(cbind(pick[1:2], round(pick[-(1:2)])), row.names = FALSE)

# Curves for the app and the dashboard
curves <- do.call(rbind, lapply(1:K, function(k) { s <- seq(0, high[k], length.out = 101); l <- apply(o$main$curve(k, s), 2, q); data.frame(series = b$brand, channel = ch[k], spending = s, expected_sales = l[2, ], lower = l[1, ], upper = l[3, ], spending_now = unname(now[k])) }))
write.csv(curves, "results/curves.csv", row.names = FALSE)
