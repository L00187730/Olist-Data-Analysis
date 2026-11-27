r_dollar <- scales::label_comma(prefix = "R$")

save_plot <- function(file, width = 9, height = 4.5){
  ggsave(file.path(out_dir, file), width = width, height = height, dpi = 300)
}


# Full date range: why the period starts in Jan 2017 and ends in Aug 2018
orders |>
  count(month = floor_date(ymd_hms(order_purchase_timestamp), "month")) |>
  ggplot(aes(month, n)) +
  geom_col() +
  geom_vline(xintercept = as.POSIXct(c(start_date, end_date)), linetype = "dashed") +
  labs(x = NULL, y = "Orders", title = "Orders per month, full dataset (dashed = analysis period)")
save_plot("orders_full_range.png")

# Distribution: item price
summary(df$price)

ggplot(df, aes(price)) +
  geom_histogram(bins = 50) +
  scale_x_log10(labels = r_dollar) +
  labs(x = "Item price (log scale)", y = "Items", title = "Distribution of item prices")
save_plot("price_distribution.png")

# Groups: Top Categories by net revenue
category_summary <- df |>
  group_by(product_category_name) |>
  summarise(
    units = n(),
    revenue = sum(price),
    .groups = "drop"
  ) |>
  mutate(rank_revenue = rank(-revenue, ties.method = "first"),
         rank_units = rank(-units, ties.method = "first"),
         avg_price = revenue / units)
category_summary |>
  filter(rank_revenue <= top_n) |>
  ggplot(aes(revenue, fct_reorder(product_category_name, revenue))) +
  geom_col() +
  scale_x_continuous(label = r_dollar) +
  labs(x = "Net revenue (R$)", y= NULL,
       title = paste("Top", top_n, "product categories by net revenue"))
save_plot("top_categories_revenue.png", height = 6)

# Monthly revenue and the Black Friday peak
monthly_revenue <- df |>
  group_by(month) |>
  summarise(revenue = sum(price), units = n(), .groups = "drop") |>
  mutate(year = year(month), month_num = month(month))

ggplot(monthly_revenue, aes(month_num, revenue, colour = factor(year),group = year)) +
  geom_line(linewidth = 1) +
  geom_point() +
  scale_x_continuous(breaks = 1:12) +
  scale_y_continuous(labels = r_dollar) +
  labs(x = "Month", y = "Net revenue (R$)", colour = "Year",
       title = "Monthly net revenue, 2017 vs 2018")
save_plot("monthly_revenue_by_year.png")

peak_revenue <- monthly_revenue$revenue[as.Date(monthly_revenue$month) == peak_month]
other_mean <- mean(monthly_revenue$revenue[as.Date(monthly_revenue$month) != peak_month])
peak_ratio <- peak_revenue / other_mean
cat("Peak month revenue is", round(peak_ratio, 2), "times the average of other months\n")

# Leading category per month, Jan-Aug 2017 vs 2018 (season comparison)
categories_per_month <- function(revenue_year){
  df |>
    filter(year(ts) == revenue_year, month(ts) %in% 1:8) |>
    group_by(month, product_category_name) |>
    summarise(revenue = sum(price), .groups = "drop") |>
    group_by(month) |>
    slice_max(revenue, n = 1, with_ties = FALSE) |>
    ungroup() |>
    mutate(year = revenue_year, month_num = month(month))
}

top_2017 <- categories_per_month(revenue_year = 2017)
print(top_2017)
top_2018 <- categories_per_month(revenue_year = 2018)
print(top_2018)
leading_categories_month <- bind_rows(top_2017, top_2018)
print(leading_categories_month)

ggplot(leading_categories_month, aes(x = factor(month_num), y = revenue, fill = product_category_name)) +
  geom_col() +
  facet_wrap(~ year, ncol = 1) +
  scale_y_continuous(labels = r_dollar) +
  labs(x = "Month", y = "Net revenue (R$)", fill = "Product Category",
       title = "Leading Product Category per Month January-August")
save_plot("leading_category_per_month.png", height = 6)

# Units vs revenue: top-N by each measure
top_revenue <- category_summary |> filter(rank_revenue <= top_n) |> pull(product_category_name)
top_units <- category_summary |> filter(rank_units <= top_n) |> pull(product_category_name)
revenue_only <- setdiff(top_revenue, top_units)
units_only <- setdiff(top_units, top_revenue)

cat("In top", top_n, "by revenue only:", length(revenue_only), "\n")
cat("In top", top_n, "by units only:  ", length(units_only), "\n")

category_summary |>
  filter(product_category_name %in% c(revenue_only, units_only)) |>
  arrange(rank_revenue)
ggplot(category_summary, aes(rank_units, rank_revenue))+
  geom_point() +
  geom_abline(linetype = "dashed") +
  geom_vline(xintercept = top_n + 0.5, colour = "grey60") +
  geom_hline(yintercept = top_n + 0.5, colour = "grey60") +
  scale_x_reverse() + scale_y_reverse() +
  labs(x = "Rank by units sold", y = "Rank by net revenue",
       title = "Category rank by revenue vs by units sold")
save_plot("rank_revenue_vs_units.png", width = 7, height = 6)

# Cancellations: share of orders by status
order_status_share <- orders |>
  mutate(ts = ymd_hms(order_purchase_timestamp)) |>
  filter(order_purchase_timestamp >= start_date, order_purchase_timestamp < end_date) |>
  count(order_status) |>
  mutate(share = n / sum(n)) |>
  arrange(desc(n))
print(order_status_share)

# Save tables used in the report
write_csv(category_summary,   file.path(out_dir, "category_summary.csv"))
write_csv(monthly_revenue,    file.path(out_dir, "monthly_revenue.csv"))
write_csv(order_status_share, file.path(out_dir, "order_status_share.csv"))
