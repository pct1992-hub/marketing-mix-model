# Simulation and Ranges

**Author:** Peter Thompson
**Status:** First version, December 30, 2026. The budget and the test design are in [Bayesian Version, Budget, and Test Design](bayesian_budget_and_test.md).
**Data:** Anderson, A. (2024), figshare, https://doi.org/10.6084/m9.figshare.25314841.v3, licensed under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).

## Main Finding

**If a brand spends more when demand is already high, this model gives advertising far too much credit, and its ranges don't warn you.** In simulated sales where advertising was responsible for 25% of sales, the model credited it with 100%. Weekly sales data alone can't show whether a real brand is in that position, so a test is still needed before moving money.

## Simulation

Each case has 200 sets of made-up sales with a known advertising effect. Sales level, season, noise, and size of spending swings match the main brand (ab0b8d). The model runs the same 120-setting search as before.

| Case | True Credit | Model's Typical Credit | Middle 90% of Runs |
| --- | --- | --- | --- |
| Spending set at random | 25% | 27% | -17% to 95% |
| Spending follows the season | 25% | 28% | -32% to 112% |
| Spending follows hidden demand | 25% | 100% | 65% to 144% |
| Spending follows hidden demand, and ads do nothing | 0% | 71% | 46% to 107% |

- **Even with random spending, one brand's answer can be far off.** The typical estimate is close to the truth, but single runs vary widely.
- **Following the season is less of a problem than following hidden demand,** because the model already includes the season.
- **Weaker links still cause large errors.** With a link of 0.3 between spending and hidden demand instead of 0.7, the model credits 75% when the truth is 25%.

### What the Checks Catch

| Case | Beats No Advertising by 5% or More | Credit Adds Up | Names the Right Channel for the Next Dollar |
| --- | --- | --- | --- |
| Spending set at random | 22% | 32% | 48% |
| Spending follows the season | 19% | 23% | 48% |
| Spending follows hidden demand | 93% | 2% | 70% |
| Spending follows hidden demand, and ads do nothing | 82% | 9% | Doesn't apply |

- **Forecasting better doesn't show that advertising works.** The model beat the no-advertising version in 82% of runs where advertising did nothing.
- **The credit check catches most of the bad cases, but not all.** With ads that do nothing, 13 of 200 runs passed both checks, with a typical credit of 49%.
- **The checks also reject many honest cases.** With random spending, only 17 of 200 runs passed both.
- With three channels, guessing would name the right one 33% of the time.

The simulation covers only the no-advertising half of the first check, not the comparison with last year.

## Ranges for the Main Brand

These are 90% ranges from 2,000 resamples. Each one keeps the fitted sales, shuffles the misses in eight-week blocks, and repeats the whole search, so the ranges include the choice of setting.

| Channel | Credit, Percent of Sales | 90% Range | Sales From the Next Dollar | 90% Range |
| --- | --- | --- | --- | --- |
| Search | 9% | -2% to 25% | $3.67 | -$0.65 to $7.76 |
| Shopping and Performance Max | 35% | 26% to 64% | $2.80 | $1.71 to $4.01 |
| Meta | 15% | 2% to 56% | $5.75 | $0.53 to $14.29 |
| All advertising | 59% | 47% to 128% | | |

- **The next dollar has no clear winner.** Meta comes first in 71% of resamples, Search in 22%, and Shopping and Performance Max in 7%. The three ranges overlap.
- **The top of the range is impossible.** In 14% of resamples, advertising is credited with 100% of sales or more.
- Blocks of 4 or 13 weeks give nearly the same ranges.

## Can the Ranges Be Trusted?

A 90% range should contain the truth about 90% of the time. For all advertising combined:

| Case | Ranges That Contain the Truth |
| --- | --- |
| Spending set at random | 84% |
| Spending follows the season | 84% |
| Spending follows hidden demand, link of 0.3 | 22% |
| Spending follows hidden demand, link of 0.7 | Under 1% |

The ranges are slightly too narrow in the best case, and they miss when spending follows hidden demand. They measure noise and the choice of setting. They don't measure hidden demand.

## Choices the Plan Left Open

1. **True effects in the simulation:** Search 5%, Shopping and Performance Max 12%, Meta 8%. These are made up, not estimates for this brand.
2. **Hidden demand:** a slow-moving pattern that makes up half of the week-to-week noise. When it makes up a quarter and the link is 0.5, the model credits 70%.
3. **Timing:** these sizes were chosen after the first model results were seen, so the simulation shows what can happen, not how likely it is for this brand.
4. **Resampling came first.** The Bayesian version was added after Rtools was installed, and is in [Bayesian Version, Budget, and Test Design](bayesian_budget_and_test.md).

## Files

`R/04_simulation.R`, `R/05_ranges.R`, and `R/06_range_check.R` create the results. `R/make_sales.R` makes the simulated sales, and `R/fast.R` holds the faster search. `tests/test_fast.R` checks that the faster search matches the original.
