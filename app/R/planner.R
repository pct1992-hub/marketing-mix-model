# Calculations Behind the Marketing Budget Planner
# Author: Peter Thompson
channels <- c("Search", "Shopping and Performance Max", "Meta")
channel_names <- c(search = "Search", shopping_pmax = "Shopping and Performance Max", display_video = "Display and Video", meta = "Meta", tiktok = "TikTok")

money <- function(x, digits = 0) paste0(ifelse(round(x, digits) < 0, "-$", "$"), formatC(abs(x), format = "f", digits = digits, big.mark = ","))
signed <- function(x) ifelse(round(x) > 0, paste0("+", money(x)), money(x))
span <- function(v, f = money) { q <- quantile(v, c(.05, .95), names = FALSE); paste(f(q[1]), "to", f(q[2])) }

# Weekly sales credited to channel k at steady spending, one row per draw and one column per spending level
credited <- function(dat, setting, k, dollars) { d <- dat$draws[[setting]]; s <- rep(dollars / dat$scale_x[k], each = nrow(d$b)); matrix(dat$scale_y * d$b[, k] * s / (s + d$h[, k]), nrow(d$b)) }
next_dollar <- function(dat, setting, k, dollars) { d <- dat$draws[[setting]]; s <- dollars / dat$scale_x[k]; dat$scale_y / dat$scale_x[k] * d$b[, k] * d$h[, k] / (s + d$h[, k])^2 }
expected_sales <- function(dat, setting, plan) dat$draws[[setting]]$base + rowSums(sapply(1:3, function(k) credited(dat, setting, k, plan[k])[, 1]))

# Move one channel. With a fixed total, the other channels share the difference in proportion, inside the range seen in the data.
move_spending <- function(plan, k, value, fixed, low, high) {
  if (!fixed) { plan[k] <- min(max(value, low[k]), high[k]); return(plan) }
  total <- sum(plan); others <- setdiff(seq_along(plan), k)
  plan[k] <- min(max(value, low[k], total - sum(high[others])), high[k], total - sum(low[others])); left <- total - plan[k]; open <- others
  while (length(open)) {
    share <- left * plan[open] / sum(plan[open]); fit <- pmin(pmax(share, low[open]), high[open]); off <- sum(share - fit)
    if (abs(off) < 1e-9) { plan[open] <- fit; break }
    stuck <- if (off < 0) share < low[open] else share > high[open]            # settle the channels at a limit, then share out the rest
    plan[open[stuck]] <- fit[stuck]; left <- left - sum(fit[stuck]); open <- open[!stuck]
  }
  plan
}

# Test size, from base R's power.t.test: 80% chance of finding the drop, 5% chance of a false alarm.
test_size <- function(drop_pct, variation_pct) { force(drop_pct); force(variation_pct); r <- tryCatch(power.t.test(delta = drop_pct, sd = variation_pct, power = .8, sig.level = .05)$n, error = function(e) 2); max(2, ceiling(r)) }
smallest_drop <- function(n, variation_pct) sapply(n, function(i) power.t.test(n = i, sd = variation_pct, power = .8, sig.level = .05)$delta)

# One plain sentence for each check
check_text <- function(r) {
  pct <- function(v) paste0(round(100 * v / r$avg_weekly_sales), "%")
  data.frame(check = c("Beats the No-Advertising Version", "Credit Adds Up", "Channels Can Be Told Apart", "Results Hold Across Settings"), pass = unlist(r[c("check_beats", "check_credit", "check_overlap", "check_settings")]),
    text = c(sprintf("The average weekly miss is %s of sales with advertising, %s without it, and %s using the same week last year. The model must beat both, and beat the no-advertising version by 5%% or more.", pct(r$error_ads), pct(r$error_no_ads), pct(r$error_last_year)),
      sprintf("The model credits advertising with %.0f%% of sales, and its lowest channel gets %.0f%%. The total must be under 100%%, no channel can be below zero, and sales without advertising must stay above zero.", r$credit_total, r$credit_lowest),
      sprintf("The overlap score is %.1f. It must be under 5, or the model can't separate the channels.", r$overlap),
      sprintf("%s has the highest return on the next dollar in %.0f%% of the 120 settings. It must be the same channel in at least 80%%.", channel_names[[r$top_channel]], r$top_channel_pct)), row.names = NULL)
}
