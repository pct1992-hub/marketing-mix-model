# First Model Results

**Author:** Peter Thompson
**Status:** First version, December 30, 2026. Ranges and the simulation are in [Simulation and Ranges](simulation_and_ranges.md). The budget and the test design are in [Bayesian Version, Budget, and Test Design](bayesian_budget_and_test.md).
**Data:** Anderson, A. (2024), figshare, https://doi.org/10.6084/m9.figshare.25314841.v3, licensed under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).

## Main Finding

**No brand passes all four checks, including the main one. Under the rule set in the analysis plan, the recommendation is to test before moving any money.**

## Main Brand (ab0b8d)

| Check | Result | Pass |
| --- | --- | --- |
| Beats the no-advertising version by 5% or more, and beats last year | Average weekly error of $18,922, against $17,344 without advertising and $9,950 using the same week last year | No |
| Credit adds up | The model credits advertising with 59% of sales, and the baseline stays above zero | Yes |
| Channels can be told apart | Overlap of 2.6 | Yes |
| Results hold across settings | Meta has the highest return on the next dollar in 78% of settings, and 80% was needed | No |

- **The credit check is a narrow pass.** It holds for the chosen setting but for only 13 of the 120. In 52 settings, the model credits advertising with 100% of sales or more.
- **No setting beats using last year's sales.** All 120 have a larger error over the last 26 weeks.
- **The model expects too much from advertising.** From July 31 to October 1, 2023, average spending was 41% lower than in the ten weeks before. The model expected sales to be 37% lower. They were 20% lower. This fits the concern that spending follows demand, but it doesn't prove it.

The simple regression did better on the held-back weeks ($14,634), but it was not the setting chosen with earlier weeks, so it can't be picked now.

## All 14 Brands

| Check | Brands Passing, of 14 |
| --- | --- |
| Beats the no-advertising version by 5% or more, and beats last year | 6 |
| Credit adds up | 2 |
| Channels can be told apart | 9 |
| Results hold across settings | 8 |
| All four | 0 |

- Advertising improves the forecast by 5% or more in 8 brands. Two of those still lose to the same week last year.
- The chosen setting credits advertising with 100% of sales or more in 9 of the 14 brands.
- Across all brands and settings, 1,001 of 1,680 models credit advertising with 100% of sales or more.

## Choices the Plan Left Open

These were set in the code before the results were seen.

1. Settings are ranked with three 13-week tests inside the training weeks.
2. Credit is measured over all of a brand's weeks, using the setting chosen from the earlier weeks.
3. Return on the next dollar is measured at each channel's average spending over the last 26 weeks.
4. Channel effects are allowed to go below zero. Forcing them above zero would make the credit check easier to pass.
5. Holidays enter through the sales calendar setting, so half of the 120 settings have none.

## Limits

- Each figure here is a single estimate. The ranges are in [Simulation and Ranges](simulation_and_ranges.md).
- Brands with under 130 weeks have fewer than two years left for training, so their results are less reliable.
- The main brand's test weeks end before Black Friday.
