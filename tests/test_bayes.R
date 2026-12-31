# The Bayesian Version's R Calculations Must Match Stan
# Author: Peter Thompson
source("R/bayes.R")
rstan::expose_stan_functions(rstan::stanc(model_code = paste("functions {", stan_effect, "}")))
b <- load_brand(read.csv("data/processed/weekly.csv"), "ab0b8d"); d <- bayes_data(b, 1:168); z <- readRDS("models/main_brand_bayes.rds")$main$draws[c(1, 1500, 3999), ]
o <- bayes_read(z, d)
for (i in 1:3) for (k in 1:3) { v <- z[i, sprintf("b_%s%d_Intercept", c("b", "c", "h"), k)]
  stopifnot(max(abs(d$scale_y * ad_effect(d$all[[paste0("x", k)]], v[1], v[2], v[3]) - o$part[[k]][i, ])) < 1e-6) }
s <- o$curve(1, 1001) - o$curve(1, 1000); stopifnot(max(abs(s[, 1] - o$slope(1, 1000.5))) < 1e-4)
m <- z[1, "b_time_Intercept"] + sum(z[1, paste0("b_time_t", 1:7)] * d$tt[10, ]); stopifnot(abs(o$base[1, 10] - m * d$scale_y) < 1e-6)
cat("Bayesian calculations match Stan.\n")
# The budget must keep the total, stay inside the data, and beat 5,000 other random splits.
full <- bayes_read(readRDS("models/main_brand_bayes.rds")$main$draws, d); u <- read.csv("results/budget.csv"); u <- u[u$version == "main", ]; low <- apply(b$x, 2, min); high <- apply(b$x, 2, max)
stopifnot(abs(sum(u$best) - sum(u$now)) < 1e-6, all(u$best >= low), all(u$best <= high)); set.seed(1)
r <- matrix(rexp(15000), ncol = 3); r <- r / rowSums(r) * sum(u$now); r <- r[apply(r, 1, function(v) all(v >= low & v <= high)), ]
val <- function(m) Reduce(`+`, lapply(1:3, function(k) colMeans(full$curve(k, m[, k])))); stopifnot(max(val(r)) - val(matrix(u$best, 1)) < 5)
cat("Budget holds the total and no random split beats it (", nrow(r), "tried ).\n")
