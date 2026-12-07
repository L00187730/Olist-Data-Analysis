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

#kpi
kpi <- df |>
  group_by(product_category_name) |>
  summarise(net_revenue = sum(price), units = n(), .groups = "drop") |>
  mutate(revenue_share = net_revenue / sum(net_revenue) * 100) |>
  arrange(desc(revenue_share))

sum(kpi$net_revenue)                         
head(kpi, 5)                                 
sum(cumsum(kpi$revenue_share) <= 80)      
write_csv(kpi, file.path(out_dir, "kpi_revenue_share.csv"))

kpi_plot <- kpi |>
  mutate(cum_share = cumsum(revenue_share),
         class = if_else(cum_share <= 80, "A-class (first 80% of revenue)", "Other")) |>
  slice_head(n = 20)

ggplot(kpi_plot, aes(revenue_share, fct_reorder(product_category_name, revenue_share), fill = class)) +
  geom_col() +
  geom_text(aes(label = paste0(round(revenue_share, 1), "%")), hjust = -0.15, size = 3.2) +
  scale_fill_manual(values = c("A-class (first 80% of revenue)" = "#2c7fb8", "Other" = "grey75")) +
  scale_x_continuous(expand = expansion(mult = c(0, 0.12))) +
  labs(x = "Share of net revenue (%)", y = NULL, fill = NULL,
       title = "Share of net revenue by product category (top 20)",
       subtitle = "Delivered orders, January 2017 - August 2018") +
  theme_minimal() +
  theme(legend.position = "top", panel.grid.major.y = element_blank())
save_plot("kpi_revenue_share.png", width = 8, height = 6)

# Monthly revenue and the Black Friday peak
monthly_revenue <- df |>
  group_by(month) |>
  summarise(revenue = round(sum(price),2), units = n(), .groups = "drop") |>
  mutate(year = year(month), month_num = month(month))

ggplot(monthly_revenue, aes(month_num, revenue, colour = factor(year),group = year)) +
  geom_line(linewidth = 1) +
  geom_point() +
  scale_x_continuous(breaks = 1:12) +
  scale_y_continuous(labels = r_dollar) +
  labs(x = "Month", y = "Net revenue (R$)", colour = "Year",
       title = "Monthly net revenue, 2017 vs 2018")
save_plot("monthly_revenue_by_year.png")

ggplot(monthly_revenue, aes(month_num, units, colour = factor(year),group = year)) +
  geom_line(linewidth = 1) +
  geom_point() +
  scale_x_continuous(breaks = 1:12) +
  labs(x = "Month", y = "Units", colour = "Year",
       title = "Monthly units, 2017 vs 2018")
save_plot("monthly_units_by_year.png")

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

print(revenue_only)
print(units_only)

revenue_unit_only <- tibble(
  Revenue_Only = revenue_only,
  Unit_Only = units_only
)

write_csv(revenue_unit_only, file.path(out_dir,"revenue_unit_only.csv"))

category_summary |>
  filter(product_category_name %in% c(revenue_only, units_only)) |>
  arrange(rank_revenue)

category_summary |>
  mutate(group = case_when(
    rank_revenue <= top_n & rank_units <= top_n ~ "Top 20 on both",
    rank_units <= top_n ~ "Top 20 by units only",
    rank_revenue <= top_n ~ "Top 20 by revenue only",
    TRUE ~ "Neither"
  )) |>
  ggplot(aes(rank_units, rank_revenue, colour = group)) +
  geom_abline(colour = "grey60", linetype = "dashed") +
  geom_point(size = 2.5) +
  scale_x_reverse() +
  scale_y_reverse() +
  scale_colour_manual(values = c("Top 20 on both" = "#08519c",
                                 "Top 20 by units only" = "#31a354",
                                 "Top 20 by revenue only" = "#d95f0e")) +
  labs(x = "Rank by units sold", y = "Rank by net revenue", colour = NULL) +
  theme(legend.position = "bottom")
save_plot("rank_revenue_vs_units.png", width = 7, height = 6)

# Cancellations: share of orders by status
order_status_share <- orders |>
  mutate(ts = ymd_hms(order_purchase_timestamp)) |>
  filter(ts >= start_date, ts < end_date) |>
  count(order_status) |>
  mutate(share = n / sum(n)) |>
  arrange(desc(n))
print(order_status_share)

# Save tables used in the report
write_csv(category_summary,   file.path(out_dir, "category_summary.csv"))
write_csv(monthly_revenue,    file.path(out_dir, "monthly_revenue.csv"))
write_csv(order_status_share, file.path(out_dir, "order_status_share.csv"))
