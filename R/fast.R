# Faster Version of the 120-Setting Search, for the Simulation and the Ranges
# Author: Peter Thompson
# Gives the same answers as fit_mmm() in functions.R. tests/test_fast.R checks that.
source("R/functions.R")

# Trend, season, and calendar columns depend only on the weeks, so they are built once.
prepare_time <- function(week, holdout = 26) {
  n <- length(week); tr <- n - holdout
  sizes <- c(tr - 39, tr - 26, tr - 13, tr, n)
  combos <- unique(settings_grid[c("waves", "bends", "calendar")])
  key <- function(d) paste(d$waves, d$bends, d$calendar)
  terms <- lapply(sizes, function(m) lapply(seq_len(nrow(combos)), function(i) {
    x <- time_terms(week, combos$waves[i], combos$bends[i], combos$calendar[i], m)
    unname(cbind(1, x[, apply(x[seq_len(m), , drop = FALSE], 2, function(v) length(unique(v)) > 1), drop = FALSE]))
  }))
  list(n = n, train = tr, sizes = sizes, terms = terms, combo = match(key(settings_grid), key(combos)),
       carry = match(settings_grid$carry, unique(settings_grid$carry)), carries = unique(settings_grid$carry))
}

solve_fit <- function(m, y, k) {
  f <- .lm.fit(m[seq_len(k), , drop = FALSE], y[seq_len(k)])
  if (f$rank == ncol(m)) return(f$coefficients)
  co <- lm.fit(m[seq_len(k), , drop = FALSE], y[seq_len(k)])$coefficients
  ifelse(is.na(co), 0, co)
}

# Choose the setting with the earlier weeks only, then return the credit, next dollar, and test errors.
search_settings <- function(p, x, y) {
  ad <- lapply(p$carries, function(s) apply(x, 2, function(v) {
    o <- mean(v[1:4]); c(o, as.numeric(stats::filter((1 - s) * v[-1], s, "recursive", init = o)))
  }))
  shaped <- function(i, j) {
    h <- settings_grid$half[i] * colMeans(x[seq_len(p$sizes[j]), , drop = FALSE]); a <- ad[[p$carry[i]]]
    hm <- rep(h, each = nrow(a)); list(a = a / (a + hm), h = h)
  }
  inner <- vapply(seq_len(nrow(settings_grid)), function(i) mean(vapply(1:3, function(j) {
    k <- p$sizes[j]; m <- cbind(p$terms[[j]][[p$combo[i]]], shaped(i, j)$a); chk <- k + 1:13
    mean(abs(y[chk] - m[chk, , drop = FALSE] %*% solve_fit(m, y, k)))
  }, 0)), 0)
  i <- which.min(inner); K <- ncol(x); test <- (p$train + 1):p$n
  t4 <- p$terms[[4]][[p$combo[i]]]; m4 <- cbind(t4, shaped(i, 4)$a)
  e1 <- mean(abs(y[test] - m4[test, ] %*% solve_fit(m4, y, p$train))); e0 <- mean(abs(y[test] - t4[test, ] %*% solve_fit(t4, y, p$train)))
  s5 <- shaped(i, 5); t5 <- p$terms[[5]][[p$combo[i]]]; co <- solve_fit(cbind(t5, s5$a), y, p$n); b <- tail(co, K)
  credit <- 100 * b * colSums(s5$a) / sum(y); base <- drop(t5 %*% co[seq_len(ncol(t5))]); at <- colMeans(x[test, , drop = FALSE])
  list(setting = i, credit = setNames(credit, colnames(x)), next_dollar = setNames(b * s5$h / (at + s5$h)^2, colnames(x)),
       better = 1 - e1 / e0, error = e1, base = base, coef = b, shaped = s5$a, half = s5$h, r2 = 1 - sum((y - base - s5$a %*% b)^2) / sum((y - mean(y))^2))
}

# The same search for many versions of sales at once (one per column of Y), with the same spending.
search_many <- function(p, x, Y) {
  many <- function(m, k) { co <- as.matrix(lm.fit(m[seq_len(k), , drop = FALSE], Y[seq_len(k), , drop = FALSE])$coefficients); co[is.na(co)] <- 0; co }
  ad <- lapply(p$carries, function(s) apply(x, 2, carryover, share = s)); K <- ncol(x); R <- ncol(Y)
  shaped <- function(i, j) { h <- settings_grid$half[i] * colMeans(x[seq_len(p$sizes[j]), , drop = FALSE])
    a <- ad[[p$carry[i]]]; list(a = a / (a + rep(h, each = nrow(a))), h = h) }
  inner <- matrix(0, nrow(settings_grid), R)
  for (i in seq_len(nrow(settings_grid))) for (j in 1:3) {
    k <- p$sizes[j]; m <- cbind(p$terms[[j]][[p$combo[i]]], shaped(i, j)$a); chk <- k + 1:13
    inner[i, ] <- inner[i, ] + colMeans(abs(Y[chk, , drop = FALSE] - m[chk, , drop = FALSE] %*% many(m, k))) / 3
  }
  pick <- apply(inner, 2, which.min); credit <- nd <- matrix(NA, K, R, dimnames = list(colnames(x), NULL))
  at <- colMeans(x[(p$train + 1):p$n, , drop = FALSE])
  for (i in unique(pick)) {
    r <- which(pick == i); s <- shaped(i, 5); B <- many(cbind(p$terms[[5]][[p$combo[i]]], s$a), p$n)
    B <- B[nrow(B) - (K:1) + 1, r, drop = FALSE]
    credit[, r] <- 100 * B * colSums(s$a) / rep(colSums(Y[, r, drop = FALSE]), each = K); nd[, r] <- B * s$h / (at + s$h)^2
  }
  list(setting = pick, credit = credit, next_dollar = nd)
}

# Resampling: keep the fitted sales, shuffle the misses in blocks of weeks, and search again each time.
resample_search <- function(p, x, y, f, reps = 1000, block = 8) {
  fit <- drop(f$base + f$shaped %*% f$coef); n <- p$n
  df <- ncol(p$terms[[5]][[p$combo[f$setting]]]) + ncol(x)
  miss <- (y - fit); miss <- (miss - mean(miss)) * sqrt(n / (n - df))
  Y <- replicate(reps, { st <- sample.int(n - block + 1, ceiling(n / block), TRUE); fit + miss[as.vector(outer(0:(block - 1), st, "+"))[1:n]] })
  search_many(p, x, Y)
}
