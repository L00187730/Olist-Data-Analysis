# Olist category stock priorities: ABC–XYZ analysis

## Purpose

Which product categories on the Olist marketplace combined a high share of net
revenue with stable month-to-month units sold between January 2017 and August 2018,
and how does this priority list change when cancelled orders and unusually large
orders are accounted for?

The intended user is Olist's commercial team, deciding which categories to
prioritise when preparing sellers' stock for the Black Friday peak.

## Data source and licence

Olist (2018) *Brazilian E-Commerce Public Dataset by Olist*, Kaggle:
<https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce>.
Licence: CC BY-NC-SA 4.0. The data are anonymised and contain no personal data.

The raw files are stored unchanged in `data/raw/`. The pipeline uses four of them:
`olist_orders_dataset.csv`, `olist_order_items_dataset.csv`, `olist_products_dataset.csv` and `product_category_name_translation.csv`. The other files are kept as downloaded but are not used.
To obtain the data yourself, download the dataset from the Kaggle link above and unzip all CSV files into `data/raw/`.

## Setup

1. Open `Ecommerce Business Transaction.Rproj` in RStudio (R 4.6.1).
2. Install the exact package versions recorded in `renv.lock`:
   ```r
   install.packages("renv")
   renv::restore()
   ```
   Main packages: tidyverse 2.0.0, DBI 1.3.0, duckdb 2.0.1, quarto 1.5.1, plotly 4.12.1.
3. Install Quarto (<https://quarto.org>) if it is not already included with RStudio.
   It is needed to render the dashboard.

## Running the pipeline

Restart R (Session > Restart R) so no saved workspace is used, then run:

```r
source("run_all.R")
```

This runs the scripts in order and renders the dashboard:

| Script | What it does |
|---|---|
| `R/load.R` | Reads the raw tables |
| `R/clean.R` | Joins items, orders and products; translates category names to English; cleans; writes the cleaning log; runs assertions (`stopifnot()`) |
| `R/explore.R` | Exploration: orders by month, price distribution, top categories, KPI, monthly revenue, leading categories, revenue vs units, order status |
| `R/sql.R` | Runs `sql/monthly_category.sql` in duckdb and checks it against the R results |
| `R/abc_xyz.R` | ABC–XYZ classification and sensitivity checks |
| `report/dashboard.qmd` | Quarto dashboard built from the files in `outputs/` |

## Configurable parameters

Set at the top of `run_all.R`; change them there without editing the other scripts.

| Parameter | Default | Meaning |
|---|---|---|
| `start_date`, `end_date` | 2017-01-01, 2018-09-01 | Analysis period (end date exclusive) |
| `n_months` | 20 | Number of months in the period (checked by an assertion) |
| `peak_month` | 2017-11-01 | Black Friday month used for the peak ratio |
| `top_n` | 20 | Size of the top-N lists |
| `cv_x`, `cv_y` | 0.5, 1 | XYZ cut-offs for the coefficient of variation |
| `min_units` | 100 | Minimum units for a category to be classified |
| `large_order_q` | 0.99 | Orders above this quantile of order value count as "large" |

No step involves randomness, so no random seed is needed.

## Expected outputs

- `data/processed/olist_items_clean.csv`: cleaned data, one row per item sold in a delivered order
- `outputs/cleaning_log.csv`: each cleaning step, rows before and after it, rows removed and the reason.
- `outputs/*.png`: figures used in the report and dashboard
- `outputs/*.csv`: KPI, ABC–XYZ classes, monthly series, SQL result and sensitivity checks
- `report/dashboard.html`: the dashboard

## Logs

- Cleaning and decision log: `cleaning_and_decision_log.md` in the project root
- Row counts for each cleaning step: `outputs/cleaning_log.csv`, written by `R/clean.R` on every run