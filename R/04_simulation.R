# Simulation: How Far Off Is the Model When the Right Answer Is Known?
# Author: Peter Thompson
# Data for scale: Anderson, A. (2024), figshare, https://doi.org/10.6084/m9.figshare.25314841.v3 (CC BY 4.0)
# Run from the project folder: Rscript R/04_simulation.R
source("R/fast.R"); source("R/make_sales.R"); library(parallel)
one <- function(case, seed) {
  d <- make_sales(case, seed); f <- search_settings(p, d$x, d$y)
  data.frame(case = cases[case], seed, channel = c(names(d$true), "total"), true = c(d$true, sum(d$true)), estimated = c(f$credit, sum(f$credit)), better = f$better, r2 = f$r2,
             credit_ok = sum(f$credit) < 100 && all(f$credit >= 0) && all(f$base > 0), right_channel = if (case == 4) NA else d$best == which.max(f$next_dollar))
}
cl <- makeCluster(6); invisible(clusterEvalQ(cl, { source("R/fast.R"); source("R/make_sales.R") })); clusterExport(cl, "one")
jobs <- expand.grid(seed = 1:200, case = 1:4)
r <- do.call(rbind, clusterMap(cl, one, jobs$case, jobs$seed)); stopCluster(cl)
write.csv(r, "results/simulation_runs.csv", row.names = FALSE)
r$case <- factor(r$case, cases)
s <- do.call(rbind, lapply(split(r, list(r$channel, r$case), drop = TRUE), function(d) data.frame(case = d$case[1], channel = d$channel[1], true_effect = median(d$true),
  estimated_effect = median(d$estimated), lower = quantile(d$estimated, .05), upper = quantile(d$estimated, .95), typical_miss = median(abs(d$estimated - d$true)))))
write.csv(s, "results/simulation.csv", row.names = FALSE); options(width = 200)
print(cbind(s[1:2], round(s[-(1:2)], 1)), row.names = FALSE)
t <- r[r$channel == "total", ]
k <- do.call(rbind, lapply(split(t, t$case), function(d) { ok <- d$better >= .05 & d$credit_ok; data.frame(case = d$case[1], runs = nrow(d), median_r2 = median(d$r2), beats_no_ads_5pct = 100 * mean(d$better >= .05),
  credit_ok_pct = 100 * mean(d$credit_ok), over_100_pct = 100 * mean(d$estimated >= 100), pass_both_runs = sum(ok), estimate_when_pass = median(d$estimated[ok]), right_channel_pct = 100 * mean(d$right_channel)) }))
write.csv(k, "results/simulation_checks.csv", row.names = FALSE); print(cbind(k[1:2], round(k[-(1:2)], 2)), row.names = FALSE)
cat(sprintf("Noise: %.0f dollars a week, %.0f%% of average sales\n", leftover, 100 * leftover / avg))
