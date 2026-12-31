# Data, number formats, and charts for the report and the one-page summary
# Author: Peter Thompson
# Data: Anderson, A. (2024), figshare, https://doi.org/10.6084/m9.figshare.25314841.v3 (CC BY 4.0)
# Everything is read from saved results. Only the simple regression is fitted here, which takes a moment.
suppressPackageStartupMessages({library(dplyr); library(tidyr); library(ggplot2)})
root <- if (dir.exists("data/processed")) "." else ".."
res <- \(name) read.csv(file.path(root, "results", paste0(name, ".csv")))
source(file.path(root, "R/functions.R"), local = (fitting <- new.env()))

# ---- Number formats ----
num <- \(x, d = 0) formatC(x, format = "f", digits = d, big.mark = ",")
pct <- \(x, d = 0) sub("^-(0(\\.0+)?%)$", "\\1", paste0(num(x, d), "%"))
usd <- \(x, d = 0) paste0(ifelse(x < 0, "-", ""), "$", num(abs(x), d))
near <- \(x, to) usd(round(x / to) * to)
span <- \(lo, hi, f = pct) paste(f(lo), "to", f(hi))
word <- \(n) c("none", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten")[n + 1]

# ---- Saved results ----
channels <- c(search = "Search", shopping_pmax = "Shopping and Performance Max", meta = "Meta"); main <- "ab0b8d"
brands <- res("all_brands_checks") |> mutate(category = ifelse(category == "", "Not Given", category))
bayes <- res("bayesian_credit"); nextd <- res("bayesian_next_dollar"); budget <- res("budget"); bayes_error <- res("bayesian_backtest")
ranges <- res("main_brand_ranges") |> filter(block_weeks == 8); settings <- res("main_brand_settings"); every <- res("all_brands_settings")
sim <- res("simulation"); sim_checks <- res("simulation_checks"); cover <- res("range_check"); known <- res("bayesian_known_truth"); weeks26 <- res("main_brand_backtest"); curves <- res("curves")
effects <- res("test_effects"); regional <- res("test_regional"); national <- res("test_national")
weekly <- read.csv(file.path(root, "data/processed/weekly.csv")); fitness <- read.csv(file.path(root, "data/processed/fitness.csv"))

B <- \(col, ch = "total", v = "main") bayes[[col]][bayes$channel == ch & bayes$version == v]
N <- \(col, ch, v = "main") nextd[[col]][nextd$channel == ch & nextd$version == v]
G <- \(col, ch) budget[[col]][budget$channel == ch & budget$version == "main"]
E <- \(col, ch = "shopping_pmax") effects[[col]][effects$channel == ch]
M <- \(col) brands[[col]][brands$series == main]
S <- \(case, col, ch = "total") sim[[col]][sim$case == case & sim$channel == ch]
K <- \(case, col) sim_checks[[col]][sim_checks$case == case]
hidden <- "Spending Follows Hidden Demand"; nothing <- "Hidden Demand, Ads Do Nothing"; random <- "Spending Set at Random"; season <- "Spending Follows the Season"
passes <- colSums(brands[c("check_beats", "check_credit", "check_overlap", "check_settings")]); over <- sum(brands$credit_total >= 100)
move <- budget |> filter(version == "main") |> slice(1); total_now <- sum(budget$now[budget$version == "main"])
stopifnot(nrow(brands) == 14, max(brands$checks_passed) == 3)

# ---- Simple regression on the main brand: raw spending, straight trend, two yearly waves ----
simple <- with(fitting, {
  b <- load_brand(weekly, main); n <- length(b$sales); early <- seq_len(n - 26); s <- data.frame(carry = 0, half = 1, waves = 2, bends = FALSE, calendar = FALSE)
  a <- fit_mmm(b, early, s, shape = FALSE); z <- fit_mmm(b, seq_len(n), s, shape = FALSE); y <- b$sales[early]; o <- (n - 25):n
  list(early = a$coef[a$channels], all = z$coef[z$channels], credit = 100 * sum(z$credit) / sum(b$sales), r2 = 1 - var(y - a$pred[early]) / var(y), error = mae(b$sales[o], a$pred[o]))
}) |> suppressWarnings()

# ---- Look: orange marks a warning or the model being wrong, blue is a normal estimate, gray is everything else ----
ink <- "#1f1f1f"; soft <- "#5f5f5f"; orange <- "#c4500c"; blue <- "#1f6fd0"; gray <- "#8c8c8c"; pale <- "#c9c9c9"; ff <- "Segoe UI"; grid <- "#e8e8e8"
look <- theme_minimal(base_size = 10, base_family = ff) + theme(
  panel.grid.minor = element_blank(), panel.grid.major.x = element_blank(), panel.grid.major.y = element_line(colour = grid, linewidth = 0.3),
  axis.title = element_text(size = 9, colour = soft), axis.text = element_text(size = 8.5, colour = soft), strip.text = element_text(size = 9.5, colour = ink, hjust = 0),
  plot.title = element_text(size = 11.5, face = "bold", colour = ink), plot.title.position = "plot", plot.subtitle = element_text(size = 9.5, colour = soft), plot.margin = margin(4, 6, 4, 4))
sideways <- theme(panel.grid.major.y = element_blank(), panel.grid.major.x = element_line(colour = grid, linewidth = 0.3), axis.text.y = element_text(colour = ink, size = 9))
note <- \(x, y, label, h = 0, colour = ink, ...) annotate("text", x = x, y = y, label = label, hjust = h, size = 3, colour = colour, family = ff, lineheight = 0.95, ...)
says <- \(...) geom_text(..., size = 3, colour = ink, family = ff)
as_pct <- \(v) paste0(v, "%"); as_usd <- \(v) usd(v); as_k <- \(v) ifelse(v == 0, "$0", paste0(ifelse(v < 0, "-$", "$"), abs(v) / 1000, "K"))

chart_credit <- function() {
  d <- brands |> arrange(credit_total) |> mutate(who = factor(paste0(series, " (", category, ")"), paste0(series, " (", category, ")")), over = credit_total >= 100)
  ggplot(d, aes(credit_total, who, fill = over)) + geom_col(width = 0.66) + geom_vline(xintercept = 100, colour = ink, linewidth = 0.5) +
    says(aes(label = ifelse(abs(credit_total - 100) < 1, pct(credit_total, 1), pct(credit_total))), hjust = -0.18) + note(102, 1.2, "All of the brand's sales") +
    scale_fill_manual(values = c(blue, orange), guide = "none") + scale_x_continuous(limits = c(0, 240), breaks = seq(0, 200, 50), labels = as_pct, expand = c(0, 0)) + look + sideways +
    labs(title = "Share of Sales the Model Credits to Advertising, by Brand", x = "Share of Sales Credited", y = NULL)
}
chart_checks <- function() {
  need <- c("Beats the Two\nBaselines", "Credit\nAdds Up", "Channels Can Be\nTold Apart", "Holds Across\nSettings")
  d <- brands |> arrange(checks_passed, weeks) |> mutate(who = factor(paste0(series, " (", category, ")"), paste0(series, " (", category, ")")))
  long <- bind_rows(transmute(d, who, check = need[1], pass = check_beats, text = paste0(ifelse(better_than_no_ads_pct > 0, "+", ""), pct(better_than_no_ads_pct))), transmute(d, who, check = need[2], pass = check_credit, text = ifelse(abs(credit_total - 100) < 1, pct(credit_total, 1), pct(credit_total))),
    transmute(d, who, check = need[3], pass = check_overlap, text = num(overlap, 1)), transmute(d, who, check = need[4], pass = check_settings, text = pct(top_channel_pct))) |> mutate(check = factor(check, need), text = paste0(ifelse(pass, "\u2713  ", "\u2717  "), text))
  ggplot(long, aes(check, who, fill = pass)) + geom_tile(colour = "white", linewidth = 1.2) + geom_text(aes(label = text, colour = pass), size = 3, family = ff) +
    scale_fill_manual(values = c("#fbe6da", "#dfebfa"), guide = "none") + scale_colour_manual(values = c("#8f3806", "#174f96"), guide = "none") + scale_x_discrete(position = "top") + look +
    theme(panel.grid.major.y = element_blank(), axis.text = element_text(colour = ink, size = 9)) + labs(title = "Four Checks for 14 Brands: Blue Passes, Orange Fails", x = NULL, y = NULL)
}
chart_forecast <- function() {
  d <- weeks26 |> mutate(week = as.Date(week))
  ggplot(d, aes(week)) + geom_line(aes(y = same_week_last_year), colour = gray, linetype = "22", linewidth = 0.7) + geom_line(aes(y = with_ads), colour = orange, linewidth = 0.9) + geom_line(aes(y = actual), colour = ink, linewidth = 1) +
    scale_x_date(date_breaks = "1 month", date_labels = "%B", expand = expansion(mult = 0.01)) + scale_y_continuous(limits = c(0, NA), labels = as_usd, expand = expansion(mult = c(0, 0.05))) + look +
    labs(title = "Weekly Sales in the 26 Weeks the Model Hadn't Seen, 2023", subtitle = "Black: actual. Orange: the model. Dashed: the same week last year.", x = NULL, y = NULL)
}
chart_versions <- function() {
  fast <- ranges |> filter(measure == "credit_pct", channel == "total")
  d <- data.frame(who = c("Simple Regression", "With Carryover and\nDiminishing Returns", "Bayesian Version"), est = c(simple$credit, fast$estimate, B("estimate")), lo = c(NA, fast$lower, B("lower")), hi = c(NA, fast$upper, B("upper"))) |> mutate(who = factor(who, rev(who)))
  ggplot(d, aes(est, who)) + geom_vline(xintercept = 100, colour = ink, linewidth = 0.5) + geom_linerange(aes(xmin = lo, xmax = hi), colour = blue, alpha = 0.3, linewidth = 5, na.rm = TRUE) + geom_point(colour = blue, size = 2.8) +
    says(aes(label = pct(est)), vjust = -1.25) + note(101.5, 3.35, "All of the brand's sales") + scale_x_continuous(limits = c(0, 135), breaks = seq(0, 125, 25), labels = as_pct, expand = c(0, 0)) + look + sideways +
    labs(title = "Share of the Main Brand's Sales Credited to Advertising", x = "Share of Sales Credited", y = NULL)
}
chart_simulation <- function(compact = FALSE) {
  lab <- c("Spending Set\nat Random", "Spending Follows\nthe Season", "Spending Follows\nHidden Demand", "Hidden Demand,\nAds Do Nothing"); if (compact) lab <- gsub("\n", " ", lab); names(lab) <- c(random, season, hidden, nothing)
  d <- sim |> filter(channel == "total") |> mutate(who = factor(lab[case], rev(lab)), wrong = case %in% c(hidden, nothing), truth = round(true_effect))
  ggplot(d, aes(y = who)) + geom_vline(xintercept = 100, colour = ink, linewidth = 0.5) + geom_linerange(aes(xmin = pmax(lower, -40), xmax = upper, colour = wrong), alpha = 0.3, linewidth = 5) + geom_point(aes(estimated_effect, colour = wrong), size = 2.8) + geom_point(aes(truth), shape = 23, fill = "white", colour = ink, size = 2.6, stroke = 0.9) +
    geom_text(aes(estimated_effect, label = pct(estimated_effect), hjust = if (compact) -0.45 else ifelse(abs(estimated_effect - 100) < 3, -0.25, 0.5)), vjust = if (compact) 0.4 else -1.25, size = 3, colour = ink, family = ff) + scale_colour_manual(values = c(blue, orange), guide = "none") + note(101.5, 4.5, "All sales") + scale_y_discrete(expand = expansion(add = c(0.5, if (compact) 0.65 else 0.75))) +
    scale_x_continuous(limits = c(-40, 158), breaks = seq(0, 150, 50), labels = as_pct, expand = c(0, 0)) + look + sideways +
    labs(title = "What the Model Credits When the Right Answer Is Known", subtitle = "Diamond: true effect. Dot: the model's typical answer. Bar: middle 90% of runs.", x = if (!compact) "Share of Sales Credited to Advertising", y = NULL)
}
chart_next <- function() {
  d <- nextd |> filter(version == "main") |> mutate(who = factor(channels[channel], rev(channels)))
  ggplot(d, aes(estimate, who)) + geom_vline(xintercept = 2, colour = ink, linewidth = 0.5) + geom_linerange(aes(xmin = lower, xmax = upper), colour = blue, alpha = 0.3, linewidth = 5) + geom_point(colour = blue, size = 2.8) + says(aes(label = usd(estimate, 2), hjust = ifelse(abs(estimate - 2) < 0.3, 0.8, 0.5)), vjust = -1.25) + scale_x_continuous(limits = c(-2, 8), breaks = seq(-2, 8, 2), labels = as_usd, expand = c(0.01, 0)) + look + sideways +
    labs(title = "Sales the Model Expects from One More Dollar a Week", subtitle = "Line: $2.00, where a channel pays for itself at a 50% margin. Bar: 90% range.", x = "Sales per Extra Dollar", y = NULL)
}
chart_curves <- function() {
  d <- curves |> mutate(who = factor(channels[channel], channels)); at <- d |> group_by(who) |> slice_min(abs(spending - spending_now), n = 1, with_ties = FALSE) |> ungroup()
  ggplot(d, aes(spending, expected_sales)) + geom_hline(yintercept = 0, colour = gray, linewidth = 0.4) + geom_ribbon(aes(ymin = lower, ymax = upper), fill = blue, alpha = 0.16) + geom_line(colour = blue, linewidth = 1) + geom_point(data = at, aes(spending_now), colour = ink, size = 2.4) +
    facet_wrap(~who, scales = "free_x") + scale_x_continuous(labels = as_k, breaks = \(l) if (l[2] > 10000) c(0, 20000, 40000) else c(0, 2000, 4000)) + scale_y_continuous(labels = as_k) + look + theme(panel.spacing = unit(0.6, "cm")) +
    labs(title = "Weekly Sales Credited to Each Channel as Spending Rises", x = "Weekly Spending", y = "Sales Credited")
}
