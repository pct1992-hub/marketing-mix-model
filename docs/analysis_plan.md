# Analysis Plan: Where Should the Next Ad Dollar Go?

**Author:** Peter Thompson
**Status:** Approved December 30, 2026, before any model was fitted.
**Data:** Anderson, A. (2024). Multi-Region Marketing Mix Modelling (MMM) Dataset for Several eCommerce Brands, version 3. figshare. https://doi.org/10.6084/m9.figshare.25314841.v3. Licensed under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). Changes made: country rows, partial weeks, and repeated brands removed; daily rows added up to weeks; channels combined.

This plan sets the rules before any model is fitted, so the rules can't be bent to suit the results.

## Questions

1. How much of the brand's sales does the model credit to each channel?
2. Where should the next dollar go, and which channels are close to full?
3. Does the model predict sales better than a version that ignores advertising?
4. How often do the results hold up across brands?
5. Which channels need a real test before anyone moves money?

## What Was Seen Before This Plan

Spending patterns, overlap between channels, and tracking breaks were checked for every brand. So were three simple comparisons of spending and sales: their weekly correlation, Black Friday week, and one brand's four-week pause in Google spending. No model of sales was fitted.

## The Data After Cleaning

| Step | Daily Rows Left | Brands Left |
| --- | --- | --- |
| Original file | 132,759 | 93 |
| Keep the "All Territories" total only | 84,032 | 93 |
| Drop first and last days and partial weeks | 83,244 | 93 |
| Drop brands that repeat another brand's sales | 78,183 | 89 |
| Pass every fitness test, two or more channels | 15,106 | 14 |
| Pass every fitness test, three or more channels | 4,326 | 4 |

## The Six Decisions

### 1. Main Measure

**Weekly sales after discounts, from all customers.** The result is checked against weekly orders from new customers. Sales are before returns, because the data has none.

### 2. Main Brand

**The brand with the most weeks among those that pass all of these tests:**

- at least 104 complete weeks
- at least three channels in use, each with 1% or more of that week's spending in most weeks
- overlap (variance inflation factor) below 5, both between channels and once trend and season are added
- no run of eight or more quiet weeks in any channel with 5% or more of spending
- no fivefold jump in branded search clicks, if the brand uses Google Paid Search
- no impossible order counts, and not a repeat of another brand

**Result: brand ab0b8d** (Food & Drink, US dollars, 168 weeks, August 31, 2020 to November 19, 2023). Overlap is 2.0 between channels and 2.6 with trend and season. The backup is ff5c2c (Apparel, US dollars, 150 weeks).

The branded search test was added after looking at the data. Without it, the choice would be 3fb90b (175 weeks). That brand records no Google spending for four weeks from September 26, 2022. Once spending returns, branded search clicks jump: they average 2,078 a week that quarter, against 157 the quarter before. The data dictionary says branded search spending isn't recorded, so some Google spending may have moved out of sight.

### 3. Channels to Combine

- **Google Shopping with Performance Max, for every brand.** Shopping fell from 64% of Google spending in late 2021 to 15% in late 2022, while Performance Max rose from 0% to 58%. Google moved Smart Shopping campaigns into Performance Max that year, so the two columns can't be read separately across 2022.
- **Facebook, Instagram, and other Meta as one channel.** No brand shows Instagram spending before February 5, 2021, although 22 brands already had Facebook spending. The split may be a change in reporting.
- **Google Display with Google Video.**
- **Any channel still under 5% of spending** goes into its platform's largest channel. If the platform has none, it is left out and its share is reported. The largest share left out is 4.8%.

The cost: the model can't compare Shopping with Performance Max, or Facebook with Instagram.

### 4. Margin

**Users set it in the app. The starting value is 50%, labeled as an example.** The data has no costs.

### 5. Discounts

**Left out of the main model.** A second version adds a sales calendar known in advance: Black Friday week, the week after it, and the weeks of Christmas and New Year. Both versions are reported. Discount rates are only known for completed orders, so using them would leak part of the answer.

### 6. What Would Justify Moving Money

**All four checks must pass. If any fails, the recommendation is a test, not a move.**

| Check | Pass Mark |
| --- | --- |
| Beats the no-advertising version | Average error over the last 26 weeks at least 5% lower than the same model without advertising, and lower than the same week last year |
| Credit adds up | Every channel's credit is zero or more, total advertising credit is under 100% of sales, and the baseline is above zero in every week |
| Channels can be told apart | Overlap below 5, with trend and season included |
| Results hold across settings | The same channel has the highest return on the next dollar in at least 80% of the settings below |

## Method

1. **Hold back the last 26 weeks.** For ab0b8d, train on 142 weeks (August 31, 2020 to May 21, 2023) and test on May 22 to November 19, 2023. Every setting is chosen with the earlier weeks only.
2. **Baselines:** the same week last year, and a model with trend, season, and holidays but no advertising.
3. **Simple regression first,** to show what goes wrong.
4. **Add carryover and diminishing returns.** The settings to be tried, fixed now, make 120 combinations:

| Setting | Values |
| --- | --- |
| Share of an ad's effect carried into the next week | 0%, 20%, 40%, 60%, 80% |
| How quickly a channel fills up | Slow, medium, fast (half of the full effect reached at 1.5, 1.0, and 0.5 times average weekly spending) |
| Yearly season | Two or three waves |
| Trend | Straight line, or one that can bend once a year |
| Sales calendar | Without, with |

   All 120 count toward the 80% check. None is dropped for fitting badly.

5. **Bayesian version** with `brms`, with the same starting assumptions for every channel. If it won't install, use resampling for the ranges.
6. **Every brand that qualifies:** run the faster version on all 14. Report how often advertising improves the forecast, how often the credit is impossible, and how often channels can't be told apart. Five of the 14 already reach an overlap of 5 or more once trend and season are added (f7e5ba, 4a762f, 72a86a, a085f3, 246b6e). They stay in, and count as failing that check.
7. **Simulation:** create sales where the true effect is known, including a case where spending follows demand. Report how far off the model is.
8. **Next dollar and budget:** same total budget, with a range, and never above the highest weekly spending in the data.
9. **Test design** for the channel with the most money at stake and the least certainty.

Unpaid clicks stay out of the main model. Ads may cause them, so including them could hide part of an ad's effect.

## Limitations

1. There were no random groups, so nothing here proves an ad caused a sale.
2. Spending follows demand. In Black Friday week, the typical brand sold 2.0 times its recent average and spent 1.6 times its recent average. Season and calendar terms reduce this problem but don't remove it.
3. Only Google, Meta, and TikTok spending is recorded. Affiliates, branded search, email costs, influencers, and TV are missing.
4. Only online sales are recorded, before returns.
5. The main brand's test period ends before Black Friday, so it doesn't test the busiest week.
6. The main brand is one US food and drink business. Its results are not normal returns for a channel.
7. The brands are anonymous, so odd weeks can't be checked against real events.

## Changes After Approval

Any change after approval is listed here with its date and reason.

| Date | Change | Reason |
| --- | --- | --- |
| December 31, 2026 | The test covers Google Shopping and Performance Max. | The plan asks for the channel with the most money at stake and the least certainty. Those turned out to be two different channels: Shopping and Performance Max has the most money at stake, and Meta has the least certain estimate. A Meta test would take years to show whether it pays for itself. Chosen after the results were seen. |
