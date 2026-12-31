# Marketing Performance Watch

By Peter Thompson. This Power BI dashboard shows sales and ad spending for 93 anonymous online brands, what the model credits to each channel, and which brands the model can handle.

**The main finding:** only 14 of the 93 brands had enough data to test, and none of them passed all four checks. Treat the credit figures as something to test, not a plan to follow.

## How to Open It

1. Install the free [Power BI Desktop](https://www.microsoft.com/power-platform/products/power-bi/desktop). It runs on Windows only.
2. [Download the dashboard](https://github.com/pct1992-hub/marketing-mix-model/raw/main/dashboard/marketing_performance_watch.pbix) and open it. The data is saved inside, so no script is needed.
3. In Power BI Desktop, hold Ctrl when you click a page button.

If you press Refresh and Power BI asks how to connect, choose Anonymous, then Connect. Refresh reads the small tables in [`data/processed`](../data/processed) from this repository.

To move a budget between channels and see the likely effect, use the [Marketing Budget Planner](https://pct1992-marketing-budget-planner.share.connect.posit.cloud/). If nobody has used it for a while, it may need a moment to start.

## The Pages

### Overview

Sales, ad spending, and sales per dollar of advertising by week, one brand at a time. Sales per dollar uses all sales, so it isn't a return on advertising.

![Weekly sales, ad spending, and sales per dollar of advertising for the main brand](pictures/1_overview.png)

### Channel Mix

Each brand counts once, so no money is added across currencies.

![Share of spending by channel and quarter, and by brand category](pictures/2_channel_mix.png)

### What the Model Credits

Each channel's share of sales, with its range, next to its share of spending. For 9 of the 14 brands, the model credits advertising with more than 100% of sales, which is impossible.

![Share of spending and share of sales credited by channel, and total credit for all 14 brands](pictures/3_what_the_model_credits.png)

### Which Brands Pass

The four checks for each tested brand, and why the other 79 were left out. Click a brand to see its 26 held-back weeks.

![Four checks for 14 brands, the reasons 79 brands were left out, and a chart of held-back weeks](pictures/4_which_brands_pass.png)

### Method and Limitations

![How the numbers were made, six limitations, and a simulation where the right answer is known](pictures/5_method_and_limitations.png)

## Notes

The model shows how sales and spending moved together. It doesn't prove that an ad caused a sale. The forecasts for the held-back weeks use the spending that really happened, so they check the model and aren't true forecasts.

Data: Anderson, A. (2024), figshare, https://doi.org/10.6084/m9.figshare.25314841.v3 (CC BY 4.0). Daily figures were added up to weeks, and some channels were combined.
