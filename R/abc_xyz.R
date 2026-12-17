classify <- function(data, basis = c("share", "units"),
                     cv_x = 0.5, cv_y = 1, min_units = 100){
  basis <- match.arg(basis)
  
  monthly <- data |>
    count(product_category_name, month, name = "units") |>
    complete(product_category_name, month, fill = list(units = 0)) |>
    group_by(month) |>
    mutate(share = units / sum(units)) |>
    ungroup()
  monthly$demand <- monthly[[basis]]
  
  xyz<- monthly |>
    group_by(product_category_name) |>
    summarise(total_units = sum(units),
              cv = sd(demand) / mean(demand), .groups = "drop") |>
    filter(total_units >= min_units) |>
    mutate(xyz = case_when(cv < cv_x ~ "X", cv <= cv_y ~ "Y", TRUE ~ "Z"))
  
  abc <- data |>
    group_by(product_category_name) |>
    summarise(revenue = sum(price), .groups="drop") |>
    arrange(desc(revenue)) |>
    mutate(revenue_share = revenue/sum(revenue),
           cum_share = cumsum(revenue)/sum(revenue),
           abc = case_when(
             cum_share <= 0.80 ~ "A",
             cum_share <= 0.95 ~ "B",
             TRUE ~"C"
           ))
  
  inner_join(abc, xyz, by="product_category_name") |>
    mutate(class = paste0(abc, xyz))
}




# ABC_XYZ Classification
abc_xyz <- classify(df, "share", cv_x, cv_y, min_units)
n_categories <- n_distinct(df$product_category_name)
cat(nrow(abc_xyz), "of", n_categories, "categories calssified\n", n_categories - nrow(abc_xyz), "excluded for having fewer than", min_units, "units\n")

abc_xyz_matrix <- count(abc_xyz, abc, xyz) |>
  complete(abc = c("A", "B", "C"), xyz = c("X", "Y", "Z"), fill = list(n = 0))
print(abc_xyz_matrix)

ggplot(abc_xyz_matrix, aes(xyz, fct_rev(abc), fill = n)) +
  geom_tile() + geom_text(aes(label = n), colour = "white", size = 6) +
  labs(x = "Demand variability (XYZ)", y = "Revenue class (ABC)",
       title = "ABC–XYZ matrix of product categories, Jan 2017 – Aug 2018")
save_plot("abc_xyz_matrix.png", width = 6, height = 5)

a_categories <- abc_xyz |>
  filter(abc == "A") |>
  arrange(xyz, desc(revenue)) |>
  select(product_category_name, class, revenue, revenue_share, total_units, cv)
print(a_categories, n = Inf)

# Erractic high-revenue categories
az <- abc_xyz |> filter(abc == "A", xyz == "Z") |> pull(product_category_name)
az

if(length(az) > 0){
  df |>
    filter(product_category_name %in% az) |>
    count(product_category_name, month, name = "units") |>
    complete(product_category_name, month = unique(df$month), fill = list(units = 0)) |>
    ggplot(aes(month, units)) +
    geom_line() + geom_point() +
    facet_wrap(~ product_category_name, scales = "free_y") +
    scale_x_datetime(date_breaks = "3 months", date_labels = "%b %Y") +
    labs(x =NULL, y = "Unit sold", title = "Monthly units of AZ categories")
  save_plot("az_categories_monthly.png")
}

#sensitive check
#(a) raw units instead of share(does growth look like variablility)
s_raw <- classify(df, "units", cv_x, cv_y, min_units)

# (b) without unusually large orders
order_value <- df |> group_by(order_id) |> summarise(value =sum(price), .groups = "drop")
large_cut <- quantile(order_value$value, large_order_q)
big_orders <- order_value |> filter(value > large_cut) |> pull(order_id)
cat(length(big_orders), "orders above R$", round(large_cut,2), "excluded in check (b)\n")
s_large <- classify(filter(df, !order_id %in% big_orders), "share", cv_x, cv_y, min_units)

# (C) stricter CV cut-offs
s_cv <- classify(df, "share", cv_x / 2, cv_y / 2, min_units)

# (d) gross: include canclled, unavailable and unfinished orders
s_gross <- classify(items_all, "share", cv_x, cv_y, min_units)

compare_classes <- function(alt, check_name) {
  full_join(select(abc_xyz, product_category_name, main = class),
            select(alt, product_category_name, alt = class),
            by = "product_category_name") |>
    filter(is.na(main) | is.na(alt) | main != alt) |>
    mutate(check = check_name, .before = 1)
}

sensitivity_changes <- bind_rows(
  compare_classes(s_raw, "Raw units instead of share"),
  compare_classes(s_large, "Large orders excluded"),
  compare_classes(s_cv, "Stricter CV cut-offs"),
  compare_classes(s_gross, "Including cancelled orders")
)

sensitivity_summary <- sensitivity_changes |>
  group_by(check) |>
  summarise(categories_changed = n(),
            a_class_changed = sum(substr(main, 1, 1) == "A"  |  substr(alt, 1, 1) == "A", na.rm = TRUE),
            .groups = "drop") |>
  complete(check = c("Raw units instead of share", "Large orders excluded", "Stricter CV cut-offs", "Including cancelled orders"),
           fill = list(categories_changed = 0, a_class_changed = 0))
print(sensitivity_summary)

# Save outputs
write_csv(abc_xyz,             file.path(out_dir, "abc_xyz.csv"))
write_csv(sensitivity_changes, file.path(out_dir, "sensitivity_changes.csv"))
write_csv(sensitivity_summary, file.path(out_dir, "sensitivity_summary.csv"))
write_csv(monthly_dplyr,       file.path(out_dir, "monthly_category.csv"))

# Which categories changed, and from what to what
read_csv(file.path(out_dir, "sensitivity_changes.csv"), show_col_types = FALSE) |>
  filter(check %in% c("Large orders excluded", "Including cancelled orders"))

# Size of the check
large_cut             
length(big_orders)

# Revenue share of the changed categories, before and after
changed <- read_csv(file.path(out_dir, "sensitivity_changes.csv"), show_col_types = FALSE) |>
  filter(check == "Large orders excluded") |>
  pull(product_category_name)

full_join(
  abc_xyz |> select(product_category_name, share_main = revenue_share, class_main = class),
  s_large |> select(product_category_name, share_no_large = revenue_share, class_no_large = class),
  by = "product_category_name") |>
  filter(product_category_name %in% changed)