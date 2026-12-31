# How Long a Test Would Take, and How Small an Effect It Could Find
# Author: Peter Thompson
# Data: Anderson, A. (2024), figshare, https://doi.org/10.6084/m9.figshare.25314841.v3 (CC BY 4.0)
# Run from the project folder, after 07_bayesian.R: Rscript R/10_test_design.R
source("R/bayes.R"); options(width = 200); set.seed(2026)
w <- read.csv("data/processed/weekly.csv"); b <- load_brand(w, "ab0b8d"); w <- w[w$series == "ab0b8d", ]; w <- w[order(w$week), ]
n <- length(b$sales); K <- ncol(b$x); ch <- colnames(b$x); test <- (n - 25):n; margin <- 0.5; now <- colMeans(b$x[test, ]); sales_now <- mean(b$sales[test])
d <- bayes_data(b, 1:n); o <- bayes_read(readRDS("models/main_brand_bayes.rds")$main$draws, d); q <- function(v) unname(quantile(v, c(.05, .5, .95)))

# What pausing each channel would do, according to the model, and the effect at which the channel just pays for itself
eff <- do.call(rbind, lapply(1:K, function(k) { full <- o$curve(k, now[k])[, 1]; half <- full - o$curve(k, now[k] / 2)[, 1]; l <- q(100 * full / sales_now)
  data.frame(channel = ch[k], spending = unname(now[k]), break_even_pct = unname(100 * now[k] / margin / sales_now), pause_pct = l[2], pause_lower = l[1], pause_upper = l[3], halve_pct = median(100 * half / sales_now),
    weekly_profit_lost = median(margin * full - now[k]), lost_lower = q(margin * full - now[k])[1], lost_upper = q(margin * full - now[k])[3]) }))
write.csv(eff, "results/test_effects.csv", row.names = FALSE); cat("EFFECT OF PAUSING, percent of weekly sales\n"); print(cbind(eff[1], round(eff[-1], 1)), row.names = FALSE)

# Whole-country test: turn spending off and on in random four-week blocks, dropping the first week of each block.
# Uses the main brand's real misses, so slow swings and odd weeks are included. No effect is added, so any gap is noise.
miss <- b$sales - colMeans(o$base + Reduce(`+`, o$part)); miss <- 100 * miss * sqrt(n / (n - ncol(d$tt) - 1 - K)) / sales_now; quiet <- !format(b$week, "%m") %in% c("11", "12")
cat("\nNoise, percent of sales: all weeks", round(sd(miss), 1), ", outside November and December", round(sd(miss[quiet]), 1), "\n")
gap <- function(weeks) replicate(4000, { s <- sample.int(n - weeks + 1, 1); blocks <- weeks / 4; on <- rep(sample(rep(0:1, blocks / 2)), each = 4); keep <- rep(c(FALSE, TRUE, TRUE, TRUE), blocks); m <- miss[s:(s + weeks - 1)]; mean(m[keep & on == 1]) - mean(m[keep & on == 0]) })
nat <- do.call(rbind, lapply(c(16, 24, 32, 48, 72, 96), function(k) { m <- 3 * k / 8; se <- sd(gap(k)); f <- 2 * m - 2; data.frame(weeks = k, smallest_effect_pct = (qt(.975, f) + qt(.8, f)) * se, textbook_pct = power.t.test(n = m, sd = sd(miss), power = .8)$delta) }))
write.csv(nat, "results/test_national.csv", row.names = FALSE); cat("\nWHOLE-COUNTRY TEST: smallest effect found 80% of the time\n"); print(round(nat, 1), row.names = FALSE)

# Regional test: pause in half the country and compare the two halves, during the test and for the same number of weeks before it.
orders <- mean(w[[grep("^orders$|all_orders|^total_orders", names(w), value = TRUE)[1]]][test]); cat("\nOrders a week, last 26 weeks:", round(orders), " chance alone moves the gap between halves by about", round(100 * 2 / sqrt(orders), 1), "% a week or more\n")
reg <- expand.grid(gap_noise_pct = c(5, 10, 15, 20), weeks = c(8, 12, 16, 26)); reg$smallest_effect_pct <- mapply(function(s, k) power.t.test(n = k, sd = s, power = .8)$delta, reg$gap_noise_pct, reg$weeks)
write.csv(reg, "results/test_regional.csv", row.names = FALSE); cat("\nREGIONAL TEST: smallest effect found 80% of the time\n"); print(round(xtabs(smallest_effect_pct ~ gap_noise_pct + weeks, reg), 1))
need <- do.call(rbind, lapply(c(5, 10, 15, 20), function(s) data.frame(gap_noise_pct = s, t(setNames(sapply(1:K, function(k) ceiling(tryCatch(power.t.test(delta = eff$break_even_pct[k], sd = s, power = .8)$n, error = function(e) 2))), ch)))))
cat("\nREGIONAL TEST: weeks needed to find an effect as large as break-even\n"); print(need, row.names = FALSE)

# Second look at which channel to test: the value of knowing a channel's curve when choosing any spending level up to the highest of the last 26 weeks
cat("\nVALUE OF KNOWING THE CURVE, dollars a week, by margin\n"); hi <- apply(b$x[test, ], 2, max); lo <- apply(b$x, 2, min)
print(round(t(sapply(c(.3, .5, .7), function(m) c(margin = 100 * m, sapply(setNames(1:K, ch), function(k) { s <- seq(lo[k], hi[k], length.out = 60); v <- m * o$curve(k, s) - rep(s, each = 4000); mean(apply(v, 1, max)) - max(colMeans(v)) }))))), row.names = FALSE)
