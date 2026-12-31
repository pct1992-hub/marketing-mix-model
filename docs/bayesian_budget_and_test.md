# Bayesian Version, Budget, and Test Design

**Author:** Peter Thompson
**Status:** First version, December 31, 2026. The test channel was chosen the same day, after these results were seen.
**Data:** Anderson, A. (2024), figshare, https://doi.org/10.6084/m9.figshare.25314841.v3, licensed under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).
**Brand:** ab0b8d (Food & Drink, US dollars). "Now" means the average of the last 26 weeks, May 22 to November 19, 2023.

## Main Finding

**Leave the budget as it is and run a test first.** The best same-total budget is expected to add about $970 a week, or 1% of sales, but the range runs from a loss of $2,430 to a gain of $4,490. The chosen test is a regional pause of Google Shopping and Performance Max. It takes 72% of spending, and it is the only channel where a test of about 12 weeks can show whether it pays for itself.

## What the Model Credits

| Channel | Share of Spending | Credit, Percent of Sales | 90% Range |
| --- | --- | --- | --- |
| Search | 12% | 10% | 1% to 21% |
| Shopping and Performance Max | 71% | 22% | 13% to 32% |
| Meta | 17% | 9% | -5% to 25% |
| All advertising | 100% | 42% | 24% to 62% |

- **The answer depends on the starting assumptions.** Across five versions, total credit runs from 31% to 47%, and the ranges together span 14% to 72%.
- **It is lower than the first estimate** of 59%, with a range of 47% to 128%. The Bayesian version starts from the view that very large effects are unlikely, for every channel equally.

## The Forecast Check

| Version | Error With Advertising | Error Without | Same Week Last Year |
| --- | --- | --- | --- |
| Main | $11,166 | $15,700 | $9,950 |
| With sales calendar | $10,451 | $16,228 | $9,950 |

Average weekly error over the last 26 weeks, with every value estimated from the earlier weeks only. This version forecasts 29% better than one without advertising, but it still loses to last year's sales. **The first check in the plan needs both, so it still fails.**

## Does It Find a Known Effect?

The same simulated sales as before, 26 runs for each case.

| Case | True Credit | Average Estimate | Ranges That Contain the Truth |
| --- | --- | --- | --- |
| Spending set at random | 25% | 24% | 23 of 26 |
| Spending follows hidden demand | 25% | 84% | 0 of 26 |

**The Bayesian version doesn't fix hidden demand.** Its ranges are only right if spending doesn't follow something the data can't show.

## The Next Dollar

At a 50% margin (an example, not a known figure), a channel needs $2.00 in sales from the next dollar to pay for itself.

| Channel | Weekly Spending Now | Sales From the Next Dollar | 90% Range | Chance It Ranks First |
| --- | --- | --- | --- | --- |
| Search | $1,470 | $3.54 | $0.28 to $7.13 | 50% |
| Shopping and Performance Max | $7,829 | $1.85 | $1.04 to $2.63 | 8% |
| Meta | $1,505 | $3.00 | -$1.44 to $7.53 | 42% |

Search ranks first in three of the five versions and Meta in two. Shopping and Performance Max never does, which suggests it is the closest to full.

## Same-Total Budget

Every split of $10,804 a week was tried in steps of 1%, inside the lowest and highest weekly spending in the data.

| Channel | Now | Best Split | 90% Range for the Best Share |
| --- | --- | --- | --- |
| Search | $1,470 (14%) | $2,269 (21%) | 1% to 38% |
| Shopping and Performance Max | $7,829 (72%) | $6,482 (60%) | 38% to 82% |
| Meta | $1,505 (14%) | $2,053 (19%) | 4% to 39% |

The model gives this split a 68% chance of beating the current one. All five versions move money away from Shopping and Performance Max, but none has a range above zero. The checks fail, so this split is shown for comparison and is not recommended.

## Test Design

### Which Channel

**Chosen: Shopping and Performance Max.** The rule in the code points to Meta instead, so this is a judgment made after seeing the results.

| | Shopping and Performance Max | Meta |
| --- | --- | --- |
| Weekly spending | $7,829 | $1,505 |
| Drop in sales the model expects from a pause | 29% (18% to 42%) | 10% (-5% to 28%) |
| Drop at which the channel just pays for itself, at a 50% margin | 18% | 3.5% |
| Weeks to find that drop, if the gap between regions varies by 15% a week | 12 | 297 |

- **Why the rule picks Meta:** at margins of 50% and 70%, a wrong decision to keep or cut Meta is expected to cost the most. At 30%, it is Shopping and Performance Max.
- **Why the choice differs:** that rule trusts the model's ranges, and the simulation shows they miss hidden demand. Shopping and Performance Max has the most money at stake if the model is wrong. A Meta test would only find a drop of about 18% in 12 weeks, well above the 10% the model expects.

### The Test

1. Split US regions into two halves with similar past sales, at random within matched pairs.
2. Compare the halves for 12 weeks with nothing changed.
3. Pause Shopping and Performance Max in one half for 14 weeks. Leave out the first two weeks while earlier ads wear off.
4. Avoid November and December. Weekly sales are much harder to predict then.
5. **Read the result:** a drop clearly under 18% means the channel doesn't pay for itself at a 50% margin. A drop clearly over 18% means it does. At this length, the result is accurate to about 13 percentage points either way, so a drop near 18% would need a longer test.

**Expected cost:** about $34,000 in lost profit over 14 weeks, with a range from almost nothing to $74,000. This assumes the model is right and the margin is 50%.

### Why Not Pause the Whole Country?

Turning ads off and on nationally couldn't find an 18% drop even in 96 weeks, because the brand's weekly sales vary too much. Comparing regions in the same weeks removes the swings they share.

| Gap Between Regions Varies by | 8 Weeks | 12 Weeks | 16 Weeks | 26 Weeks |
| --- | --- | --- | --- | --- |
| 10% a week | 15% | 12% | 10% | 8% |
| 15% a week | 23% | 18% | 15% | 12% |
| 20% a week | 30% | 24% | 20% | 16% |

Each figure is the smallest drop a test would find 80% of the time, from base R's `power.t.test`. **The weekly variation is an assumption,** because the data has no regional sales. With about 430 orders a week, chance alone moves the gap by about 10%, so it can't be much lower. Check it with past regional sales before starting.

## Choices the Plan Left Open

1. **Starting assumptions, the same for every channel:** no expected effect in either direction, a typical size of up to 20% of sales, about 40% carried into the next week, and half of the full effect at average spending.
2. **Time terms:** three yearly waves and a straight trend, as chosen from the earlier weeks.
3. **Errors:** allowed to have occasional extreme weeks, with each week's miss related to the last.
4. **Calendar version:** it uses near-normal errors. With extreme weeks allowed, it couldn't settle on one answer for Christmas week.
5. **Lowest spending:** the budget never goes below a channel's lowest week in the data. The plan set only an upper limit.

## Found Along the Way

**The brand's busiest week isn't Black Friday.** The week of December 12, 2022 reached 3.3 times average sales, against 1.8 times in Black Friday week. The plan's sales calendar has no term for early or mid-December.

## Files

`R/bayes.R` holds the model. `R/07_bayesian.R` to `R/10_test_design.R` create the results, and `tests/test_bayes.R` checks the calculations. The fits need `brms` and Rtools 4.5, and all of the steps run in about four minutes.
