# Checks on the Shared Model Functions
# Author: Peter Thompson
# Run from the project folder: Rscript tests/test_functions.R
source("R/functions.R")
near <- function(a, b, tol = 1e-6) stopifnot(max(abs(a - b)) < tol)

# Steady spending is unchanged by carryover, and a one-week burst fades by the stated share.
near(carryover(rep(5, 10), 0.6), rep(5, 10))
near(carryover(c(0, 0, 0, 0, 100, 0, 0), 0.5)[5:7], c(50, 25, 12.5))
near(carryover(c(3, 9, 1), 0), c(mean(c(3, 9, 1)), 9, 1))
# Half of the full effect is reached at the half point.
near(diminish(200, 200), 0.5)
# Black Friday dates, checked against the calendar.
stopifnot(identical(format(do.call(c, lapply(2019:2024, black_friday))), c("2019-11-29", "2020-11-27", "2021-11-26", "2022-11-25", "2023-11-24", "2024-11-29")))

weekly <- read.csv("data/processed/weekly.csv"); b <- load_brand(weekly, "ab0b8d")
z <- weekly[weekly$series == "ab0b8d", ]; n <- length(b$sales)
near(sum(b$x), sum(z[raw_channels]), 1e-4)                    # combining channels loses no spending
stopifnot(n == 168, all(diff(b$week) == 7))

# The fit matches R's own lm() on the same columns.
s <- settings_grid[1, ]; f <- fit_mmm(b, 1:142, s); m <- f$design[1:142, -1]
near(coef(lm(b$sales[1:142] ~ m)), f$coef, 1e-3)
near(f$base + rowSums(f$credit), f$pred, 1e-6)                # baseline and credit add back to the prediction
# The next-dollar formula matches a small numerical step.
at <- colMeans(b$x); k <- "meta"
step <- f$coef[k] * (diminish(at[k] + 0.01, f$halves[k]) - diminish(at[k], f$halves[k])) / 0.01
near(step, next_dollar(f, at)[k], 1e-3)

# Known truth: when sales are built from the model, the fit recovers the credit.
true <- b; s2 <- settings_grid[8, ]; ff <- fit_mmm(b, 1:n, s2); co <- ff$coef; co[ff$channels] <- c(20000, 40000, 15000)
set.seed(1); true$sales <- drop(ff$design %*% co) + rnorm(n, 0, 500); g <- fit_mmm(true, 1:n, s2)
near(g$coef[ff$channels] / co[ff$channels], rep(1, 3), 0.15)
cat("All checks passed.\n")
