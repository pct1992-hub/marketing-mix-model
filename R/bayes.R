# The Bayesian Version, Shared by 07 to 09
# Author: Peter Thompson
# Data: Anderson, A. (2024), figshare, https://doi.org/10.6084/m9.figshare.25314841.v3 (CC BY 4.0)
suppressPackageStartupMessages({ library(brms) }); source("R/functions.R")

# Carryover and diminishing returns are estimated here, not picked from the 120 settings.
stan_effect <- "
  vector ad_effect(vector x, vector size, vector carry, vector half) {
    int n = num_elements(x); vector[n] a; a[1] = mean(x[1:min(4, n)]);
    for (i in 2:n) a[i] = (1 - carry[1]) * x[i] + carry[1] * a[i - 1];
    return size[1] * (a ./ (a + half[1]));
  }"

# Sales and spending are divided by their averages over the weeks used, so every channel starts on the same scale.
bayes_data <- function(b, train, calendar = FALSE, waves = 3, ads = TRUE) {
  tt <- time_terms(b$week, waves, FALSE, calendar, length(train)); tt <- tt[, apply(tt[train, ], 2, function(v) length(unique(v)) > 1)]
  colnames(tt) <- paste0("t", seq_len(ncol(tt))); x <- sweep(b$x, 2, colMeans(b$x[train, ]), "/"); colnames(x) <- paste0("x", seq_len(ncol(x))); if (!ads) x[] <- 0
  list(all = data.frame(y = b$sales / mean(b$sales[train]), wk = seq_along(b$week), x, tt), train = train, tt = tt, scale_y = mean(b$sales[train]), scale_x = colMeans(b$x[train, ]))
}

bayes_formula <- function(K, n_time) {
  ad <- paste(sprintf("ad_effect(x%d, b%d, c%d, h%d)", 1:K, 1:K, 1:K, 1:K), collapse = " + ")
  one <- lapply(c(paste0("b", 1:K), paste0("c", 1:K), paste0("h", 1:K)), function(v) as.formula(paste(v, "~ 1")))
  do.call(bf, c(list(as.formula(paste("y ~ time +", ad))), as.formula(paste("time ~", paste0("t", 1:n_time, collapse = " + "))), one, nl = TRUE, loop = FALSE)) + acformula(~ ar(time = wk, p = 1))
}

# The same starting assumptions for every channel. effect_sd sets how large an effect is plausible before seeing the data.
bayes_priors <- function(K) {
  p <- prior(normal(0, 0.5), nlpar = "time") + prior(normal(1, 1), nlpar = "time", coef = "Intercept") + prior(normal(0, 0.3), class = "sigma", lb = 0) + prior(normal(0, 0.5), class = "ar", lb = -1, ub = 1) + set_prior("gamma(nu_shape, nu_rate)", class = "nu", lb = 1)
  for (k in 1:K) p <- p + set_prior("normal(0, effect_sd)", nlpar = paste0("b", k)) + set_prior("beta(2, 3)", nlpar = paste0("c", k), lb = 0, ub = 1) + set_prior("lognormal(0, 0.5)", nlpar = paste0("h", k), lb = 0)
  p
}
# near_normal = TRUE holds the error shape close to a bell curve. FALSE lets it allow for occasional extreme weeks.
bayes_vars <- function(effect_sd, near_normal = FALSE) stanvar(scode = stan_effect, block = "functions") + stanvar(effect_sd, "effect_sd", scode = "real effect_sd;") +
  stanvar(if (near_normal) 3000 else 2, "nu_shape", scode = "real nu_shape;") + stanvar(if (near_normal) 100 else 0.1, "nu_rate", scode = "real nu_rate;")

# Turning the model into a program takes about a minute, so it is saved and reused until the model changes.
bayes_program <- function(d, K) {
  f <- bayes_formula(K, ncol(d$tt)); code <- make_stancode(f, d$all, student(), bayes_priors(K), stanvars = bayes_vars(.4)); file <- "models/program.rds"
  if (file.exists(file)) { old <- readRDS(file); if (identical(old$code, as.character(code))) return(old$fit) }
  fit <- brm(f, d$all, student(), bayes_priors(K), stanvars = bayes_vars(.4), chains = 0, backend = "rstan", silent = 2)
  dir.create("models", FALSE); saveRDS(list(code = as.character(code), fit = fit), file); fit
}
bayes_fit <- function(program, d, rows, effect_sd = .4, near_normal = FALSE, chains = 4, cores = 2, seed = 2026) {
  t0 <- Sys.time()
  f <- update(program, formula. = bayes_formula(length(d$scale_x), ncol(d$tt)), newdata = d$all[rows, ], stanvars = bayes_vars(effect_sd, near_normal), recompile = FALSE, chains = chains, cores = cores,
    iter = 2000, warmup = 1000, seed = seed, control = list(adapt_delta = .95), refresh = 0, silent = 2)
  s <- posterior::summarise_draws(f, "rhat", "ess_bulk", "ess_tail"); np <- nuts_params(f)
  list(draws = as.matrix(f), rhat = max(s$rhat, na.rm = TRUE), ess = min(s$ess_bulk, s$ess_tail, na.rm = TRUE), divergent = sum(np$Value[np$Parameter == "divergent__"]), seconds = as.numeric(Sys.time() - t0, units = "secs"))
}

# Expected sales, credit, and curves for every draw, worked out in R from the estimated values.
bayes_read <- function(draws, d) {
  K <- length(d$scale_x); g <- function(v, k) draws[, sprintf("b_%s%d_Intercept", v, k)]
  time <- draws[, c("b_time_Intercept", paste0("b_time_", colnames(d$tt)))] %*% t(cbind(1, d$tt))          # draws by weeks
  part <- lapply(1:K, function(k) { x <- d$all[[paste0("x", k)]]; cc <- g("c", k); a <- matrix(0, nrow(draws), length(x)); a[, 1] <- mean(x[1:4])
    for (i in 2:length(x)) a[, i] <- (1 - cc) * x[i] + cc * a[, i - 1]; g("b", k) * a / (a + g("h", k)) }); names(part) <- names(d$scale_x)
  curve <- function(k, dollars) { s <- outer(rep(1, nrow(draws)), dollars / d$scale_x[k]); d$scale_y * g("b", k) * s / (s + g("h", k)) }     # weekly sales at steady spending
  slope <- function(k, dollars) { s <- dollars / d$scale_x[k]; d$scale_y / d$scale_x[k] * g("b", k) * g("h", k) / (s + g("h", k))^2 }
  list(base = d$scale_y * time, part = lapply(part, function(m) d$scale_y * m), curve = curve, slope = slope)
}
