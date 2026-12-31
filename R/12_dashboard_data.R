# Data Files for the Power BI Dashboard
# Author: Peter Thompson
# Data: Anderson, A. (2024), figshare, https://doi.org/10.6084/m9.figshare.25314841.v3 (CC BY 4.0)
# Run from the project folder, after 02, 04, and 09: Rscript R/12_dashboard_data.R
# weekly.csv and fitness.csv come from the SQL steps. This adds the other five files.
source("R/fast.R"); library(parallel); weekly <- read.csv("data/processed/weekly.csv"); checks <- read.csv("results/all_brands_checks.csv")
label <- c(search = "Search", shopping_pmax = "Shopping and Performance Max", display_video = "Display and Video", meta = "Meta", tiktok = "TikTok", total = "All Advertising")

one_brand <- function(id) {
  b <- load_brand(weekly, id); p <- prepare_time(b$week); f <- search_settings(p, b$x, b$sales); n <- p$n; train <- seq_len(p$train); test <- (p$train + 1):n; s <- settings_grid[f$setting, ]
  set.seed(2026); r <- resample_search(p, b$x, b$sales, f, 1000); est <- rbind(r$credit, total = colSums(r$credit)); q <- apply(est, 1, quantile, c(.05, .95))
  credit <- data.frame(series = id, channel = rownames(est), method = "Resampling", share_of_spending = 100 * c(colSums(b$x) / sum(b$x), 1), share_of_sales = c(f$credit, sum(f$credit)), lower = q[1, ], upper = q[2, ])
  w <- fit_mmm(b, train, s)$pred[test]; wo <- fit_mmm(b, train, s, ads = FALSE)$pred[test]
  back <- data.frame(series = id, method = rep(c("With Advertising", "Without Advertising", "Same Week Last Year"), each = 26), week = b$week[test], forecast = c(w, wo, b$sales[test - 52]), actual = b$sales[test])
  list(credit = credit, back = back)
}
cl <- makeCluster(8); invisible(clusterEvalQ(cl, source("R/fast.R"))); clusterExport(cl, c("weekly", "one_brand")); out <- parLapplyLB(cl, checks$series, one_brand); stopCluster(cl)
credit <- do.call(rbind, lapply(out, `[[`, "credit")); back <- do.call(rbind, lapply(out, `[[`, "back"))

# The main brand uses the Bayesian version, the same one as the app
m <- read.csv("results/bayesian_credit.csv"); m <- m[m$version == "main", ]
credit <- rbind(credit[credit$series != "ab0b8d", ], data.frame(series = "ab0b8d", channel = m$channel, method = "Bayesian", share_of_spending = m$share_of_spending, share_of_sales = m$estimate, lower = m$lower, upper = m$upper))
credit$channel <- unname(label[credit$channel]); write.csv(credit, "data/processed/credit.csv", row.names = FALSE); write.csv(back, "data/processed/backtest.csv", row.names = FALSE)

k <- read.csv("results/curves.csv"); k$channel <- unname(label[k$channel]); write.csv(k, "data/processed/curves.csv", row.names = FALSE)
v <- function(name, value, pass, need) data.frame(series = checks$series, check = name, value = value, needed = need, pass = pass)
long <- rbind(v("Beats the No-Advertising Version", checks$better_than_no_ads_pct, checks$check_beats, "5% or more, and better than last year"), v("Credit Adds Up", checks$credit_total, checks$check_credit, "Under 100%, no channel below zero, and sales without ads above zero every week"),
  v("Channels Can Be Told Apart", checks$overlap, checks$check_overlap, "Under 5"), v("Results Hold Across Settings", checks$top_channel_pct, checks$check_settings, "80% or more")); write.csv(long, "data/processed/checks.csv", row.names = FALSE)
s <- read.csv("results/simulation.csv"); s$channel <- unname(label[s$channel]); write.csv(s, "data/processed/simulation.csv", row.names = FALSE)

# The files must agree with the published results
e <- aggregate(abs(forecast - actual) ~ series + method, back, mean); names(e)[3] <- "error"; g <- function(meth) e$error[e$method == meth][match(checks$series, e$series[e$method == meth])]
stopifnot(max(abs(g("With Advertising") - checks$error_ads)) < .01, max(abs(g("Without Advertising") - checks$error_no_ads)) < .01, max(abs(g("Same Week Last Year") - checks$error_last_year)) < .01)
t <- credit[credit$channel == "All Advertising" & credit$series != "ab0b8d", ]; stopifnot(max(abs(t$share_of_sales - checks$credit_total[match(t$series, checks$series)])) < 1e-4, nrow(long) == 56, sum(long$pass) == sum(checks$checks_passed), all(credit$lower <= credit$upper))
cat("Files match the results.", nrow(credit), "credit rows,", nrow(back), "backtest rows,", nrow(long), "check rows\n"); print(cbind(t[c("series")], round(t[c("share_of_sales", "lower", "upper")])), row.names = FALSE)
