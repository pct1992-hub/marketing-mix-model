# Data Notes: Load, Traps, and Brand Fitness

**Author:** Peter Thompson
**Data:** Anderson, A. (2024), figshare, https://doi.org/10.6084/m9.figshare.25314841.v3, licensed under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).

Each query is a numbered file in `sql/`, and its result is in `sql/output/` under the same name. To run them all, open the PSQL Tool in pgAdmin on the `marketing_mix` database, move to the project folder with `\cd`, and run `\i sql/run_all.sql`.

## Files

Both files are in `data/raw/`. Their checksums match Figshare's.

| File | Size (Bytes) |
| --- | --- |
| conjura_mmm_data.csv | 36,690,121 |
| conjura_mmm_data_dictionary.xlsx | 19,099 |

## Main Columns

| Columns | What They Mean |
| --- | --- |
| `mmm_timeseries_id`, `organisation_id` | One series is one brand in one territory. The second column is the brand. |
| `territory_name` | A country, or "All Territories" for the brand's total |
| `date_day`, `currency_code` | The day, and the currency of every money column in that row |
| `all_purchases`, `first_purchases` | Orders from all customers, and orders from new customers only |
| `..._original_price`, `..._gross_discount` | Value before discount, and the discount. Sales after discount is the first minus the second. |
| `..._spend`, `..._clicks`, `..._impressions` | For nine ad channels: money spent, clicks, and times shown |
| `google_paid_search_spend` | Non-branded search ads only. Ads on the brand's own name aren't recorded. |
| `direct_clicks`, `email_clicks`, and four others | Visits that didn't come from a tracked ad |

## Load Check

| Item | Brief | Loaded | Match |
| --- | --- | --- | --- |
| File size (bytes) | 36,690,121 | 36,690,121 | Yes |
| Columns | 50 | 50 | Yes |
| Rows | 132,259 (tutorial) | 132,759 | **No, 500 more** |
| Brands | Close to 100; 93 | 93 | Yes |
| Territories | 19 | 19, which is 18 countries plus the total | Yes |
| Shortest series | At least 449 days | 451 days | Yes |
| First day | 2019 | July 21, 2019 | Yes |
| Last day | 2023, or January 2024 | June 2, 2024 | **No, later** |

The file matches Figshare's checksum, so the loaded figures are the ones to use.

## The Eleven Traps

| Trap | What the Data Shows | What Was Done |
| --- | --- | --- |
| 1. Totals | All 93 brands have one "All Territories" series, and 13 also have countries. Adding everything would count 16.5 million orders instead of 12.6 million. | Kept the total only. Removed 48,727 rows and 50 series. |
| 2. Currencies | 14 currencies in the file and 9 among the totals. No brand changes currency. | Removed nothing. Money is never added across brands. |
| 3. Spending follows demand | In Black Friday week, median sales are 2.03 times the prior eight weeks and median spending is 1.59 times. Weekly spending and sales have a median correlation of 0.73. | Can't be removed. Handled in the plan and stated as a limitation. |
| 4. Channel overlap | 3 of the 77 brands with two or more channels score 5 or more. With trend and season added, 17 brands do. | Fitness test, and a check on every model |
| 5. Credit above 100% | Can't be tested without a model. Three brands spent more on ads than they sold. None of them qualifies. | Pass or fail check in the plan |
| 6. Missing marketing | All 93 brands have email clicks and 77 have branded search clicks, with no spending recorded for either. A median 43% of clicks aren't tied to tracked spending. | Stated as a limitation |
| 7. Unpaid clicks | Direct and branded clicks rise and fall with ad spending (median correlation 0.60). | Left out of the main model |
| 8. Tracking changes | Shopping fell from 64% to 15% of Google spending in a year as Performance Max took over. See the note below on August 2022. | Channels combined, and two fitness tests added |
| 9. Discounts | The median discount is 5.4% in normal weeks and 8.3% in Black Friday week. Discounts and ads move together (above 0.3) in 18 brands. | Left out of the main model |
| 10. Blank spending | When spending is blank, clicks and impressions are always blank too. | Counted as zero. Eight or more quiet weeks in a row count as a break. |
| 11. Partial weeks and extreme days | 44 days have more than 10 times the usual orders. Two are impossible. | Removed 788 days of partial weeks. The brand with the impossible days fails. |

**August 2022.** In the first series, unpaid clicks by source go blank for five days only, August 22 to 26, and then return. Four brands go blank on those days, and four on March 15 to 17, 2022.

## New Findings

1. **Some brands repeat the same sales.** Brands 0d1fc3, 429c8d, 882ce7, and ba773e report the same country's orders and sales on most shared days, up to 99%. Brands 54e100 and d0f788 also move almost in step (0.97), and 54e100 is never the smaller of the two. That pair is a judgment call, not a proven match. The brand with the most weeks was kept from each group, which leaves 89.
2. **The last day is often cut short.** In 21 of 93 brands, the final day has less than half the usual orders. Five of those fall on a Sunday, so dropping partial weeks alone would miss them. The first and last day of every brand are dropped.
3. **Impossible orders.** Brand 560f5c shows 426,403 and 330,833 orders on December 16 and 17, 2020, against a usual 122.
4. **Leftover spending hides pauses.** A few dollars can make a paused channel look active, so a week counts as active only at 1% or more of the brand's spending.
5. **Branded search clicks can jump.** 26 brands with Google Paid Search show a fivefold change, which suggests spending moved in or out of the recorded column. This removes five brands that pass every other test, including the one with the most weeks and three channels (3fb90b).

## Brand Fitness

**14 of 93 brands qualify. Four of them have three or more channels.**

| Test | Removed at This Test | Brands Left | All Brands Failing It |
| --- | --- | --- | --- |
| Repeats another brand's sales | 4 | 89 | 4 |
| Under 104 complete weeks | 35 | 54 | 35 |
| Impossible order counts | 1 | 53 | 1 |
| Only one channel in use | 7 | 46 | 16 |
| Channel overlap of 5 or more | 1 | 45 | 3 |
| Break of eight weeks or more in a channel | 26 | 19 | 41 |
| Branded search clicks jump fivefold | 5 | 14 | 26 |

| Brand | Category | Currency | Weeks | Channels | Overlap | Overlap With Trend and Season |
| --- | --- | --- | --- | --- | --- | --- |
| ab0b8d | Food & Drink | USD | 168 | 3 | 2.02 | 2.56 |
| f7e5ba | Home & Garden | GBP | 154 | 3 | 1.80 | 9.01 |
| ff5c2c | Apparel | USD | 150 | 3 | 1.33 | 1.61 |
| 4a762f | Apparel | USD | 146 | 3 | 4.99 | 7.44 |
| 72a86a | Autos & Vehicles | USD | 249 | 2 | 1.79 | 7.79 |
| 2b15ee | Apparel | USD | 224 | 2 | 1.00 | 1.81 |
| 09113a | Apparel | USD | 206 | 2 | 1.01 | 1.77 |
| d0f788 | Home & Garden | GBP | 166 | 2 | 1.23 | 2.20 |
| 5488b0 | Apparel | CLP | 130 | 2 | 1.69 | 2.06 |
| a085f3 | Health | GBP | 119 | 2 | 2.66 | 5.49 |
| 32cdd7 | Not given | GBP | 118 | 2 | 3.03 | 4.77 |
| fd215d | Not given | GBP | 113 | 2 | 1.02 | 1.63 |
| 246b6e | Arts & Entertainment | GBP | 109 | 2 | 1.24 | 5.34 |
| b01972 | Other | EUR | 106 | 2 | 1.28 | 1.91 |

The scores depend on combining channels. With the nine channels as given, only three brands qualify, and none has three channels. Weeks, channels, quiet runs, and overlap were recalculated in R from the weekly file and match for all 93 brands.
