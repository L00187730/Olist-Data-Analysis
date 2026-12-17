orders <-read.csv(file.path(raw_dir,"olist_orders_dataset.csv"))
items <- read.csv(file.path(raw_dir, "olist_order_items_dataset.csv"))
products <- read.csv(file.path(raw_dir, "olist_products_dataset.csv"))
trans <- read.csv(file.path(raw_dir, "product_category_name_translation.csv"),
                  fileEncoding = "UTF-8-BOM")