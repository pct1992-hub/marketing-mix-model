# Does the Bayesian Version Find a Known Effect?
# Author: Peter Thompson
# Data for scale: Anderson, A. (2024), figshare, https://doi.org/10.6084/m9.figshare.25314841.v3 (CC BY 4.0)
# Run from the project folder, after 07_bayesian.R: Rscript R/08_bayes_check.R
source("R/bayes.R"); library(parallel); options(width = 200)
program <- readRDS("models/program.rds")$fit; cl <- makeCluster(max(1, min(13, detectCores() - 3)))
invisible(clusterEvalQ(cl, { source("R/fast.R"); source("R/bayes.R"); source("R/make_sales.R") })); clusterExport(cl, "program")
jobs <- expand.grid(seed = 1:26, case = c(1, 3))
r <- do.call(rbind, clusterMap(cl, function(case, seed) {
  m <- make_sales(case, seed); s <- list(week = b$week, sales = m$y, x = m$x); d <- bayes_data(s, 1:n, waves = 3); f <- bayes_fit(program, d, 1:n, chains = 1, cores = 1, seed = seed)
  cr <- sapply(bayes_read(f$draws, d)$part, function(v) 100 * rowSums(v) / sum(m$y)); cr <- cbind(cr, total = rowSums(cr)); lim <- apply(cr, 2, quantile, c(.05, .5, .95)); tr <- c(m$true, sum(m$true))
  data.frame(case = cases[case], seed, channel = colnames(cr), true = tr, estimate = lim[2, ], lower = lim[1, ], upper = lim[3, ], rhat = f$rhat, divergent = f$divergent)
}, jobs$case, jobs$seed, .scheduling = "dynamic")); stopCluster(cl)
write.csv(r, "results/bayesian_known_truth.csv", row.names = FALSE); r$inside <- r$true >= r$lower & r$true <= r$upper
a <- aggregate(cbind(true, estimate, width = upper - lower, inside = 100 * inside) ~ channel + case, r, function(v) mean(v)); a[3:6] <- round(a[3:6], 1); print(a, row.names = FALSE)
cat("Runs per case:", max(jobs$seed), " worst rhat:", round(max(r$rhat), 3), " runs with divergent steps:", sum(r$divergent[r$channel == "total"] > 0), "\n")
