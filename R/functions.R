# Shared Functions for the Marketing Mix Models
# Author: Peter Thompson
# Data: Anderson, A. (2024), figshare, https://doi.org/10.6084/m9.figshare.25314841.v3 (CC BY 4.0)

raw_channels <- c("google_paid_search", "google_shopping", "google_pmax", "google_display",
                  "google_video", "meta_facebook", "meta_instagram", "meta_other", "tiktok")

# One brand's weekly data, with channels combined as set in the analysis plan (grouping C).
load_brand <- function(weekly, brand) {
  z <- weekly[weekly$series == brand, ]
  z <- z[order(z$week), ]
  g <- cbind(search = z$google_paid_search, shopping_pmax = z$google_shopping + z$google_pmax,
             display_video = z$google_display + z$google_video,
             meta = z$meta_facebook + z$meta_instagram + z$meta_other, tiktok = z$tiktok)
  platform <- c(search = "google", shopping_pmax = "google", display_video = "google", meta = "meta", tiktok = "tiktok")
  total <- colSums(g)
  big <- names(total)[total / sum(total) >= 0.05]
  x <- g[, big, drop = FALSE]
  for (s in setdiff(colnames(g), big)) {           # fold small channels into the platform's largest
    home <- big[platform[big] == platform[s]]
    if (length(home)) {
      home <- home[which.max(total[home])]
      x[, home] <- x[, home] + g[, s]
    }
  }
  list(brand = brand, week = as.Date(z$week), sales = z$sales, new_orders = z$new_customer_orders, x = x)
}

# Carryover: a share of each week's effect is carried into the next week. Weights add to 1,
# so steady spending gives the same value as the spending itself.
carryover <- function(x, share) {
  out <- numeric(length(x))
  out[1] <- mean(x[seq_len(min(4, length(x)))])
  for (i in seq_along(x)[-1]) out[i] <- (1 - share) * x[i] + share * out[i - 1]
  out
}

# Diminishing returns: half of the full effect is reached at `half` dollars a week.
diminish <- function(x, half) x / (x + half)

black_friday <- function(year) {
  nov1 <- as.Date(sprintf("%d-11-01", year))
  nov1 + (4 - as.integer(format(nov1, "%u"))) %% 7 + 22
}
monday <- function(d) d - (as.integer(format(d, "%u")) - 1)

# Trend, yearly season, and (optional) sales calendar known in advance.
time_terms <- function(week, waves, bends, calendar, n_train) {
  t <- seq_along(week) / 52
  s <- 2 * pi * as.numeric(week - as.Date("2019-01-01")) / 365.25
  m <- cbind(trend = t)
  if (bends) for (k in seq_len(floor((n_train - 26) / 52))) m <- cbind(m, pmax(0, t - k))
  for (w in seq_len(waves)) m <- cbind(m, sin(w * s), cos(w * s))
  if (calendar) {
    y <- 2019:2024
    bf <- monday(do.call(c, lapply(y, black_friday)))
    m <- cbind(m, as.numeric(week %in% bf), as.numeric(week %in% (bf + 7)),
               as.numeric(week %in% monday(as.Date(sprintf("%d-12-25", y)))),
               as.numeric(week %in% monday(as.Date(sprintf("%d-01-01", y + 1)))))
  }
  colnames(m) <- paste0("t", seq_len(ncol(m)))
  m
}

# The 120 settings fixed in the analysis plan.
settings_grid <- expand.grid(carry = c(0, 0.2, 0.4, 0.6, 0.8), half = c(1.5, 1, 0.5), waves = c(2, 3),
                             bends = c(FALSE, TRUE), calendar = c(FALSE, TRUE))

# Fit on the weeks in `train` and predict every week. Half points use training weeks only.
fit_mmm <- function(b, train, s, ads = TRUE, shape = TRUE) {
  tt <- time_terms(b$week, s$waves, s$bends, s$calendar, length(train))
  halves <- s$half * colMeans(b$x[train, , drop = FALSE])
  a <- b$x
  if (shape) for (k in colnames(a)) a[, k] <- diminish(carryover(b$x[, k], s$carry), halves[k])
  m <- if (ads) cbind(tt, a) else tt
  keep <- apply(m[train, , drop = FALSE], 2, function(v) length(unique(v)) > 1)   # calendar weeks not seen in training
  m <- cbind(`(Intercept)` = 1, m[, keep, drop = FALSE])
  f <- lm.fit(m[train, , drop = FALSE], b$sales[train])
  co <- ifelse(is.na(f$coefficients), 0, f$coefficients)
  pred <- drop(m %*% co)
  ch <- if (ads) colnames(b$x) else character(0)
  credit <- if (ads) sweep(a[, ch, drop = FALSE], 2, co[ch], "*") else NULL
  list(coef = co, pred = pred, credit = credit, base = pred - if (ads) rowSums(credit) else 0,
       halves = halves, design = m, channels = ch)
}

mae <- function(actual, pred) mean(abs(actual - pred))

# Sales expected from one more dollar a week, if spending holds steady at `at` dollars a week.
next_dollar <- function(fit, at, shape = TRUE) {
  ch <- fit$channels
  if (!shape) return(fit$coef[ch])
  fit$coef[ch] * fit$halves[ch] / (at[ch] + fit$halves[ch])^2
}
