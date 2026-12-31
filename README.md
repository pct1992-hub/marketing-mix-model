# Marketing Mix Model: Where Should the Next Ad Dollar Go?

**[Open the Marketing Budget Planner](https://pct1992-marketing-budget-planner.share.connect.posit.cloud/)** to move a budget between channels, see the likely effect on sales and profit, and plan a test. No sign-in is needed. If nobody has used it for a while, it may need a moment to start.

**[Read the Report](https://pct1992-hub.github.io/marketing-mix-model/report/marketing_mix_report.html)** for the checks, the simulation, and the test design. Short on time? Read the **[One-Page Summary (PDF)](report/one_page_summary.pdf)**.

By Peter Thompson. This project uses real daily sales and ad spending from 93 anonymous online brands to ask how much each channel adds to sales, where the next dollar should go, and how far to trust the answer.

## The Main Finding: Test Before Moving Any Money

**The model isn't reliable enough to move a budget on its own.** Only 14 of the 93 brands had enough data to test, and none passed all four checks.

| Check | Brands Passing, of 14 |
| --- | --- |
| Forecasts at least 5% better than a version without advertising, and better than last year's sales | 6 |
| Credit adds up: under 100% of sales, with no channel or baseline below zero | 2 |
| Channels can be told apart | 9 |
| Results hold across settings | 8 |
| All four | 0 |

- **The credit is often impossible.** For 9 of the 14 brands, the model credits advertising with more than 100% of sales.
- **A good forecast isn't proof.** In simulated sales where ads truly add 25%, the model credits them with about 100% if spending follows demand the data can't show. When ads do nothing, it still credits them with about 71%.
- **Moving money isn't worth the risk yet.** For the main brand, the best split of the same budget is expected to add about $970 a week, or 1% of sales. The 90% range runs from a loss of $2,430 to a gain of $4,490.
- **The next step is a test.** Pause Google Shopping and Performance Max in half of the brand's US regions for 14 weeks. If sales there fall by clearly less than 18%, the channel doesn't pay for itself at a 50% margin. That margin is an example, because the data has no product costs.

[![Four checks for 14 brands, and why the other 79 were left out](dashboard/pictures/4_which_brands_pass.png)](dashboard/README.md)

## What's Here

- **The report:** a [web page](https://pct1992-hub.github.io/marketing-mix-model/report/marketing_mix_report.html) or an [eight-page PDF](report/marketing_mix_report.pdf). The [one-page summary](report/one_page_summary.pdf) is written for a head of marketing and a CFO: what to move, what to test, and how sure the answer is.
- **The app:** the [Marketing Budget Planner](https://pct1992-marketing-budget-planner.share.connect.posit.cloud/) covers the 14 tested brands. Its code is in `app/`. To run it on your own computer, use `shiny::runApp("app")`.
- **The dashboard:** [Marketing Performance Watch](dashboard/README.md) shows spending, results, and which brands the model can handle. [Download it](https://github.com/pct1992-hub/marketing-mix-model/raw/main/dashboard/marketing_performance_watch.pbix) for the free Power BI Desktop on Windows, or see [pictures of all five pages](dashboard/README.md#the-pages).
- **The plan:** the [analysis plan](docs/analysis_plan.md) set the four checks before any model was fitted.
- **The results:**
  - [Data Notes](docs/data_notes.md): eleven traps in the data, and how each brand was scored.
  - [First Model Results](docs/first_model_results.md): the main brand and all 14 brands.
  - [Simulation and Ranges](docs/simulation_and_ranges.md): how far off the model is when the right answer is known.
  - [Bayesian Version, Budget, and Test Design](docs/bayesian_budget_and_test.md): the next dollar, the budget, and the test.

## How to Rebuild It

The original data isn't stored here. The weekly files made from it are in `data/processed/`, so you can skip to step 4 to rerun only the models.

1. Download `conjura_mmm_data.csv` (about 37 MB) from [figshare](https://doi.org/10.6084/m9.figshare.25314841.v3) and put it in `data/raw/`.
2. In pgAdmin, open the PSQL Tool on the `postgres` database. Move to the project folder with `\cd`, then run `\i sql/00_create_database.sql`.
3. Open the PSQL Tool on the new `marketing_mix` database, move to the project folder again, and run `\i sql/run_all.sql`. This loads the file, checks it, and exports the weekly files.
4. In R, install the packages: `install.packages(c("shiny", "bslib", "ggplot2", "scales", "openxlsx", "brms"))`. The Bayesian steps also need [Rtools](https://cran.r-project.org/bin/windows/Rtools/) on Windows.
5. From the project folder, run the numbered scripts in `R/` in order, `01` to `12`. For example: `Rscript R/01_main_brand.R`. The other files in `R/` hold shared functions.
6. Run the four files in `tests/` to check the results.
7. For the report, install [Quarto](https://quarto.org/) and the packages `dplyr`, `tidyr`, `knitr`, `rmarkdown`, and `ragg`. Then run `quarto render report/marketing_mix_report.qmd` and `quarto render report/one_page_summary.qmd`. Both use the Segoe UI font. The charts are in `report/charts.R`.

## Limitations

1. **No random groups.** Brands chose when to spend, so nothing here proves that an ad caused a sale.
2. **Some spending is missing.** Only Google, Meta, and TikTok are included. Affiliates and ads on the brand's own name aren't recorded.
3. **Online sales only.** Any effect on store sales is invisible.
4. **No product costs.** Profit depends on a margin you assume.
5. **Short histories.** Some seasons are seen only once or twice.
6. **Anonymous brands.** Results can't be checked against real events, and they aren't normal returns for a channel.

## Data

Anderson, A. (2024). Multi-Region Marketing Mix Modelling (MMM) Dataset for Several eCommerce Brands, version 3. figshare. https://doi.org/10.6084/m9.figshare.25314841.v3. Licensed under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).

Changes made: country rows and partial weeks were removed, and daily rows were added up to weeks. Brands that repeat another brand's sales were left out of the comparisons, and some channels were combined for the models.
