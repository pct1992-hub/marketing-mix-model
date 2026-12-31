# The Planner Must Match the Saved Results and Behave at Its Limits
# Author: Peter Thompson
# Run from the project folder: Rscript tests/test_app.R
suppressPackageStartupMessages(library(shiny)); near <- function(a, b, tol) stopifnot(max(abs(a - b)) <= tol)
bud <- read.csv("results/budget.csv"); nd <- read.csv("results/bayesian_next_dollar.csv"); old <- setwd("app"); source("R/planner.R"); app <- suppressPackageStartupMessages(source("app.R")$value)

# Same answers as the results files, for all three settings
runs <- c(cautious = "small_effects", middle = "main", optimistic = "large_effects")
for (s in names(runs)) { u <- bud[bud$version == runs[s], ]; g <- expected_sales(dat, s, u$best) - expected_sales(dat, s, dat$now); near(c(mean(g), quantile(g, c(.05, .95))), c(u$change_in_sales[1], u$change_lower[1], u$change_upper[1]), .01)
  e <- nd[nd$version == runs[s], ]; near(sapply(1:3, function(k) median(next_dollar(dat, s, k, dat$now[k]))), e$estimate, 1e-6) }
near(mean(expected_sales(dat, "middle", dat$now)) / dat$sales_now, 1, .05)

# Moving money: the total holds, limits hold, and nothing breaks, over 3,000 random moves
set.seed(1); p <- dat$now; for (i in 1:3000) { k <- sample(3, 1); p <- move_spending(p, k, runif(1, -500, 60000), TRUE, dat$low, dat$high); stopifnot(abs(sum(p) - sum(dat$now)) < 1e-6, all(p >= dat$low - 1e-9), all(p <= dat$high + 1e-9)) }
stopifnot(identical(move_spending(dat$now, 1, 3000, FALSE, dat$low, dat$high)[2:3], dat$now[2:3]))

# Test size: matches power.t.test and a separate simulation
stopifnot(test_size(18, 15) == 12, test_size(3.5, 15) == ceiling(power.t.test(delta = 3.5, sd = 15, power = .8)$n))
set.seed(2); found <- mean(replicate(4000, t.test(rnorm(12, 18, 15), rnorm(12, 0, 15), var.equal = TRUE)$p.value < .05)); near(found, .8, .03)

# The app itself: move, unlock, reset, change margin, download, and switch brands
testServer(app, {
  session$setInputs(search = 1470, shopping = 7830, meta = 1510, fixed = TRUE, margin = 50, setting = "middle", brand = "ab0b8d", unit = "weeks", t_sales = 87039, t_vary = 15, t_spend = 7829, t_drop = 18, t_expect = 29, t_margin = 50)
  stopifnot(output$change == "$0", !moved()); session$setInputs(search = 2270); stopifnot(abs(sum(plan()) - sum(dat$now)) < 1e-6, abs(plan()[1] - 2270) < 1e-6, output$change != "$0")
  session$setInputs(fixed = FALSE); session$setInputs(meta = 3000); stopifnot(sum(plan()) > sum(dat$now) + 1000)
  a <- profit(); session$setInputs(margin = 80); near(mean(profit() - a), .3 * mean(sales()), 1e-6)
  f <- output$download; x <- openxlsx::read.xlsx(f, "Results"); near(x[1, 2], mean(sales()), 1e-4); stopifnot(openxlsx::getSheetNames(f) == c("Results", "Channels", "Notes"), nrow(openxlsx::read.xlsx(f, "Channels")) == 3)
  d <- tempfile(); utils::unzip(f, exdir = d); meta <- paste(readLines(file.path(d, "docProps/core.xml"), warn = FALSE), collapse = ""); stopifnot(grepl("Peter Thompson", meta)); cat("File properties:", gsub("<[^>]+>", " ", meta), "\n")
  session$setInputs(reset = 1); near(plan(), dat$now, 0)
  for (id in dat$checks$series) { session$setInputs(brand = id); h <- as.character(output$checks$html); r <- dat$checks[dat$checks$series == id, ]; stopifnot(lengths(regmatches(h, gregexpr("Pass</div>", h))) == r$checks_passed, !grepl("NA", h)) }
  stopifnot(output$t_size == "12 Weeks", output$t_even == "18.0%", output$t_cost == money((.5 * 87039 * .29 - 7829) / 2)); session$setInputs(unit = "regions"); stopifnot(output$t_size == "24 Regions"); session$setInputs(t_drop = 5); stopifnot(output$t_size == paste(2 * test_size(5, 15), "Regions"))
  session$setInputs(t_drop = NA); stopifnot(inherits(try(output$t_size, silent = TRUE), "try-error"))
})
setwd(old); cat("All app checks passed. The 12-week test found the drop in", round(100 * found), "% of simulated runs.\n")
