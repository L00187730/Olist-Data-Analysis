# Cleaning log: records rows after each step
cleaning_log <- tibble(step = character(), reason = character(), row_before = integer(), row_after = integer())

log_step <- function(data, step, reason, row_before = NULL){
  force(data)
  if (is.null(row_before)) row_before <- tail(cleaning_log$row_after, 1)
  cleaning_log <<- add_row(cleaning_log, step = step, reason = reason, row_before = as.integer(row_before), row_after = nrow(data))
  data
}

# Join and clean
print(paste0("Number of rows of items: ", nrow(items)))
ordered_list <- items |>
  inner_join(orders, by = "order_id") |>
  left_join(products, by = "product_id") |>
  log_step("Join items, orders and products",
           "One row per item sold, with its order status, date and category",
           row_before = nrow(items))

print(paste0("Number of rows of ordered list: ", nrow(ordered_list)))

write.csv(ordered_list, file.path(out_dir, "ordered_list.csv"))

items_dedup <- ordered_list |>
  distinct(order_id, order_item_id, .keep_all = TRUE) |>
  log_step("Remove duplicate items",
           "order_id + order_item_id identifies one item sold")

n_missing_cat <- sum(is.na(na_if(items_dedup$product_category_name, "")))

items_all <- items_dedup |>
  mutate(product_category_name = coalesce(na_if(product_category_name, ""), "other")) |>
  log_step("Fill missing categories with 'other'",
           paste0(n_missing_cat, " items had no category; labelled 'other' so their revenue stays in the total")) |>
  left_join(trans, by = "product_category_name") |>
  mutate(product_category_name = coalesce(product_category_name_english,
                                          product_category_name)) |>
  select(-product_category_name_english) |>
  log_step("Translate category names to English",
           "Joined Olist's translation table; untranslated categories keep their Portuguese name") |>
  mutate(ts    = ymd_hms(order_purchase_timestamp),
         month = floor_date(ts, "month")) |>
  filter(ts >= start_date, ts < end_date) |>
  log_step("Keep January 2017 - August 2018",
           "Very few orders before 2017 and after August 2018")

range(ordered_list$order_purchase_timestamp)
print(paste0("Number of col of ordered_list: ", ncol(ordered_list)))
print(paste0("Number of col of items_all:", ncol(items_all)))
print(paste0("Number of duplicated row of ordered_list:", sum(duplicated(ordered_list))))
print(paste0("Number of duplicated row of items_all: ", sum(duplicated(items_all))))
print(paste0("Number of null value in row of ordered_list: ", sum(is.na(ordered_list))))
print(paste0("Number of null value in row of items_all: ", sum(is.na(items_all))))

df <- items_all |>
  filter(order_status == "delivered") |>
  log_step("Keep delivered orders",
           "Net revenue excludes cancelled, unavailable and unfinished orders")

cleaning_log <- cleaning_log |> mutate(rows_removed = row_before - row_after)
print(paste0("Number of delivered order: ", nrow(df)))
print(paste0("Number of other category: ",sum(df$product_category_name == "other")))
      
print(cleaning_log)

# Assertions: stop the pipeline if cleaning went wrong
stopifnot(!any(duplicated(df[c("order_id", "order_item_id")])),
          all(df$price > 0),
          !any(is.na(df$product_category_name)),
          min(df$ts) >= start_date, max(df$ts) < end_date,
          n_distinct(df$month) == n_months,
          all(df$order_status == "delivered")
          )

# Save
write_csv(cleaning_log, file.path(out_dir, "cleaning_log.csv"))
write_csv(df, file.path(processed_dir, "olist_items_clean.csv"))