# Cleaning and decision log

## Cleaning steps

Row counts come from `outputs/cleaning_log.csv`, which `R/clean.R` writes on every run.

| Step | Rows before | Rows after | Rows removed | Decision and reason | Alternative considered |
|---|---|---|---|---|---|
| Read order items (with orders, products and the category translation table) | — | 112,650 | — | Use order items as the unit (one row = one item sold), because units and revenue come from items | Use orders as the unit |
| Join items to orders and products | 112,650 | 112,650 | 0 | Adds each item's order status, purchase date and category. | Merge all tables, including payments and customers |
| Remove duplicate items | 112,650 | 112,650 | 0 | `order_id` + `order_item_id` identifies one item sold; no duplicates found | — |
| Label missing categories "other" | 112,650 | 112,650 | 0 | Items with no category are kept and labelled (1,535 of them in the final delivered data), so their revenue stays in the total | Drop items with no category |
| Translate category names to English | 112,650 | 112,650 | 0 | Joined Olist's translation table so charts and tables show readable English names; categories without a translation keep their Portuguese name | Keep the Portuguese names |
| Keep January 2017 – August 2018 | 112,650 | 112,279 | 371 | Orders before 2017 and after August 2018 are very few (see `outputs/orders_full_range.png`), so those months would distort monthly variability | Use the full date range (Sep 2016 – Oct 2018) |
| Keep delivered orders | 112,279 | 109,880 | 2,399 | Net revenue counts completed sales only; cancelled, unavailable and unfinished orders are excluded | Include all order statuses (tested as a sensitivity check) |
| Validate with `stopifnot()` | 109,880 | 109,880 | 0 | Pipeline stops if there are duplicate items, missing categories, non-positive prices, dates outside the period, missing months or non-delivered orders | — |

## Analysis decisions

| Decision | Reason | Alternative considered |
|---|---|---|
| Replace Online Retail II with the Olist dataset | Online Retail II was used in Lab 02 and is excluded by the brief | Kaggle UK e-commerce dataset (may contain the same retailer's data) |
| Analyse product categories, not individual products | Most products sell too rarely in 20 months to measure demand variability | Product-level ABC–XYZ |
| Net revenue = sum of item `price`; freight excluded | Freight is a delivery charge, not product revenue | Include freight |
| KPI = category share of net revenue (%) | Shows how much revenue is at risk if a category runs out of stock, and defines the ABC classes | Absolute revenue; units sold |
| Main method: ABC–XYZ analysis | Adds demand stability to a revenue ranking | Revenue-only ranking; demand forecasting (only one Black Friday in the data) |
| Measure XYZ on each category's share of monthly units | Olist grew through 2017, so raw units made steadily growing categories look variable (8 A-class categories changed) | CV of raw monthly units |
| ABC cut-offs 80/95%; XYZ cut-offs CV 0.5/1 | Common conventions; tested with stricter cut-offs | Other thresholds |
| Count months with no sales as 0 | A month without sales is part of the demand pattern | Ignore empty months |
| Classify only categories with at least 100 units | The CV is unreliable for very small categories; 54 categories are classified | No minimum |
| Sensitivity checks: large orders (top 1% by value), cancelled orders, raw units, stricter CV cut-offs | Test whether the main finding depends on these choices | — |
| SQL aggregation in duckdb (`sql/monthly_category.sql`), checked against dplyr | Meets the SQL task and verifies the R results | dplyr only |
| Dashboard built in Quarto instead of Shiny | Produces one HTML file that renders from the pipeline without a server | Shiny packages |
