paid_order <- merge(
  orders,
  paid_item,
  by = "order_id"
)

customer_order <- merge(
  paid_order,
  customer_data,
  by = "customer_id"
)

customer_order_item <- merge(
  customer_order,
  ordered_item,
  by = "order_id"
)

ordered_list <- merge(
  customer_order_item,
  products,
  by = "product_id"
)

write.csv(ordered_list, file.path(out_dir, "ordered_list.csv"))

items_all <- ordered_list |> select(-c("order_delivered_carrier_date", 
                                "order_delivered_customer_date", 
                                "order_estimated_delivery_date",
                                "order_approved_at",
                                "payment_sequential",
                                "payment_installments",
                                "customer_unique_id",
                                "customer_zip_code_prefix",
                                "seller_id",
                                "shipping_limit_date",
                                "product_name_lenght",
                                "product_description_lenght",
                                "product_photos_qty",
                                "product_weight_g",
                                "product_length_cm",
                                "product_height_cm",
                                "product_width_cm"))

range(ordered_list$order_purchase_timestamp)
print(paste0("Number of col without dropping some col: ", ncol(ordered_list)))
print(paste0("Number of col with dropping some col:", ncol(items_all)))
print(paste0("Number of duplicated row without dropping some col:", sum(duplicated(ordered_list))))
print(paste0("Number of duplicated row with dropping some col: ", sum(duplicated(items_all))))
print(paste0("Number of null value in row without dropping some col: ", sum(is.na(ordered_list))))
print(paste0("Number of null value in row with dropping some col: ", sum(is.na(items_all))))
print("Total null value of each column:")
colSums(is.na(ordered_list))
print("Total null value of each column:")
colSums(is.na(items_all))

items_all <- items_all |>
  distinct(order_id, order_item_id, .keep_all = TRUE) |>
  mutate(product_category_name = coalesce(na_if(product_category_name, ""), "other"),
         ts    = ymd_hms(order_purchase_timestamp),
         month = floor_date(ts, "month")) |>
  filter(ts >= start_date, ts < end_date)          # all statuses, analysis period

df <- items_all |>
  filter(order_status == "delivered")

stopifnot(!any(duplicated(df[c("order_id", "order_item_id")])),
          all(df$price > 0),
          !any(is.na(df$product_category_name)),
          min(df$ts) >= start_date, max(df$ts) < end_date,
          n_distinct(df$month) == n_months,
          all(df$order_status == "delivered")
          )

write_csv(df, file.path(processed_dir, "olist_items_clean.csv"))