library(tidyverse)

raw_dir <- "data/raw"
processed_dir <- "data/processed"
out_dir <- "outputs"
report_dir <- "report"

start_date <- ymd("2017-01-01")
end_date <- ymd("2018-09-01")
n_months <- 20
peak_month <- ymd("2017-11-01")

top_n <- 20
cv_x <- 0.5
cv_y<-1
min_units <- 100
large_order_q <-0.99


dir.create(processed_dir, recursive = TRUE, showWarnings = FALSE)
dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)
dir.create(report_dir, recursive = TRUE, showWarnings = FALSE)

source("R/load.R")
source("R/clean.R")
source("R/explore.R")
source("R/sql.R")
source("R/abc_xyz.R")

message("Pipeline finished. Result are in '", out_dir, "/'.")

quarto::quarto_render(file.path(report_dir,"dashboard.qmd"))
message("Dashboard created: report/dashboard.html")