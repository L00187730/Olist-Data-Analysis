library(DBI)
library(duckdb)
conn <- dbConnect(duckdb())
dbWriteTable(conn, "orders",   orders,   overwrite = TRUE)
dbWriteTable(conn, "items",    items,    overwrite = TRUE)
dbWriteTable(conn, "products", products, overwrite = TRUE)
query <- read_file("sql/monthly_category.sql")
monthly_sql <- dbGetQuery(conn, query, params = list(as.POSIXct(start_date), as.POSIXct(end_date)))
dbDisconnect(conn, shutdown = TRUE)

# verify the result
monthly_dplyr <- df |> 
  group_by(product_category_name, month) |>
  summarise(units = n(), revenue = sum(price), .groups = "drop")
print(c(sql = sum(monthly_sql$units), r = nrow(df)))
stopifnot(sum(monthly_sql$units) == nrow(df),
          nrow(monthly_sql) == nrow(monthly_dplyr),
          isTRUE(all.equal(sum(monthly_sql$revenue), sum(df$price))))
cat("SQL check passed: ", sum(monthly_sql$units), "units in both\n")
write_csv(monthly_sql, file.path(out_dir, "monthly_category_sql.csv"))
