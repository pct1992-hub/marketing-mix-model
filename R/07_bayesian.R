# The Bayesian Version for the Main Brand
# Author: Peter Thompson
# Data: Anderson, A. (2024), figshare, https://doi.org/10.6084/m9.figshare.25314841.v3 (CC BY 4.0)
# Run from the project folder: Rscript R/07_bayesian.R   (needs brms and Rtools)
source("R/bayes.R"); library(parallel); options(width = 200)
b <- load_brand(read.csv("data/processed/weekly.csv"), "ab0b8d"); n <- length(b$sales); K <- ncol(b$x); train <- 1:(n - 26)
# weeks used, sales calendar, effect size thought plausible, near-normal errors, and FALSE for no advertising
runs <- list(main = list(1:n, FALSE, .4, FALSE), small_effects = list(1:n, FALSE, .2, FALSE), large_effects = list(1:n, FALSE, .8, FALSE), near_normal = list(1:n, FALSE, .4, TRUE), calendar = list(1:n, TRUE, .4, TRUE),
  train = list(train, FALSE, .4, FALSE), train_no_ads = list(train, FALSE, .4, FALSE, FALSE), train_calendar = list(train, TRUE, .4, TRUE), train_calendar_no_ads = list(train, TRUE, .4, TRUE, FALSE))
program <- bayes_program(bayes_data(b, 1:n), K)
cl <- makeCluster(7); invisible(clusterEvalQ(cl, source("R/bayes.R"))); clusterExport(cl, c("b", "K", "runs", "program"))
z <- setNames(clusterApplyLB(cl, names(runs), function(r) { v <- runs[[r]]; bayes_fit(program, bayes_data(b, v[[1]], v[[2]], ads = length(v) < 5), v[[1]], v[[3]], v[[4]]) }), names(runs)); stopCluster(cl)
saveRDS(z, "models/main_brand_bayes.rds")
print(data.frame(run = names(z), rhat = round(sapply(z, `[[`, "rhat"), 3), ess = round(sapply(z, `[[`, "ess")), divergent = sapply(z, `[[`, "divergent"), seconds = round(sapply(z, `[[`, "seconds"))), row.names = FALSE)
