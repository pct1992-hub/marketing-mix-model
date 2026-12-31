# Range Check: Do the 90% Ranges Contain the True Effect When It Is Known?
# Author: Peter Thompson
# Data for scale: Anderson, A. (2024), figshare, https://doi.org/10.6084/m9.figshare.25314841.v3 (CC BY 4.0)
# Run from the project folder: Rscript R/06_range_check.R
source("R/fast.R"); library(parallel); options(width = 200)
source("R/make_sales.R"); cl <- makeCluster(max(1, min(12, detectCores() - 4))); invisible(clusterEvalQ(cl, { source("R/fast.R"); source("R/make_sales.R") }))
check <- function(case, seed, link, share) {
  d <- make_sales(case, seed, link, share); f <- search_settings(p, d$x, d$y); set.seed(seed + 1e5)
  r <- resample_search(p, d$x, d$y, f, 200); est <- rbind(r$credit, total = colSums(r$credit)); lim <- apply(est, 1, quantile, c(.05, .95)); tr <- c(d$true, sum(d$true))
  data.frame(case = cases[case], link, share, channel = rownames(est), true = tr, estimate = c(f$credit, sum(f$credit)), inside = tr >= lim[1, ] & tr <= lim[2, ], below = tr < lim[1, ], width = lim[2, ] - lim[1, ], r2 = f$r2)
}
clusterExport(cl, "check")
jobs <- rbind(expand.grid(seed = 1:200, case = c(1, 2, 3, 4), link = 0.7, share = 0.5), expand.grid(seed = 1:200, case = 3, link = c(0.3, 0.5), share = 0.5), expand.grid(seed = 1:200, case = 3, link = 0.5, share = 0.25))
z <- do.call(rbind, clusterMap(cl, check, jobs$case, jobs$seed, jobs$link, jobs$share, .scheduling = "dynamic")); stopCluster(cl)
s <- do.call(rbind, lapply(split(z, list(z$channel, z$share, z$link, factor(z$case, cases)), drop = TRUE), function(d) data.frame(case = d$case[1], follows_demand = d$link[1], hidden_share = d$share[1], channel = d$channel[1], runs = nrow(d),
  true_effect = median(d$true), estimated_effect = median(d$estimate), contains_truth_pct = 100 * mean(d$inside), range_too_high_pct = 100 * mean(d$below), typical_width = median(d$width), r2 = median(d$r2))))
write.csv(s, "results/range_check.csv", row.names = FALSE); print(cbind(s[1:5], round(s[-(1:5)], 2)), row.names = FALSE)
