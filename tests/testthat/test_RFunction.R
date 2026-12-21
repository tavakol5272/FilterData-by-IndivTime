test_data <- test_data("input3_move2loc_LatLon.rds")

# call the App with defaults for all settings, overridden by the arguments given
run_app <- function(data = test_data, mode = "between", duration = NULL, duration_unit = "days",
                    start_time = NULL, end_time = NULL, filter = "filter", ...) {
  rFunction(data = data, mode = mode, duration = duration, duration_unit = duration_unit,
            start_time = start_time, end_time = end_time,
            track_col = "track_id", start_col = "start_timestamp", end_col = "end_timestamp",
            create_table = FALSE, filter = filter, ...)
}

# run the App in mode 'custom' with a table written to a temporary csv file
run_custom <- function(table, ...) {
  f <- tempfile(fileext = ".csv")
  write.csv(table, f, row.names = FALSE)
  assign("getAuxiliaryFilePath", function(...) f, envir = globalenv())
  on.exit(rm("getAuxiliaryFilePath", envir = globalenv()))
  run_app(mode = "custom", ...)
}

t1 <- "2006-02-01T12:00:00Z"
t2 <- "2006-05-01T12:00:00Z"
ids <- as.character(mt_track_id(test_data))

## Filter (default)

test_that("filter: 'between' keeps only locations in the time range", {
  actual <- run_app(start_time = t1, end_time = t2)
  tt <- mt_time(actual)
  expect_true(all(tt >= as.POSIXct("2006-02-01 12:00:00", tz = "UTC") & tt <= as.POSIXct("2006-05-01 12:00:00", tz = "UTC")))
  expect_equal(nrow(actual), 238)
  expect_false("in_time" %in% names(actual))
})

test_that("filter: no location in the time range returns NULL", {
  expect_null(run_app(start_time = "2023-02-01T12:00:00Z", end_time = "2023-05-01T12:00:00Z"))
})

test_that("filter: 'first' keeps the first days of each track", {
  actual <- run_app(mode = "first", duration = 10, duration_unit = "days")
  a_ids <- as.character(mt_track_id(actual))
  first <- tapply(as.numeric(mt_time(test_data)), ids, min)
  expect_true(all(as.numeric(mt_time(actual)) <= first[a_ids] + 10 * 86400))
  expect_setequal(unique(a_ids), unique(ids))
})

## Annotate

test_that("annotate: all locations are returned with in_time 'in'/'out'", {
  filtered <- run_app(start_time = t1, end_time = t2)
  actual <- run_app(start_time = t1, end_time = t2, filter = "annotate")
  expect_equal(nrow(actual), nrow(test_data))
  expect_setequal(unique(actual$in_time), c("in", "out"))
  expect_equal(sum(actual$in_time == "in"), nrow(filtered))
  expect_equal(mt_time(actual)[actual$in_time == "in"], mt_time(filtered))
})

test_that("annotate gives the same selection as filter in every duration mode", {
  for (m in c("first", "last")) {
    filtered <- run_app(mode = m, duration = 2, duration_unit = "months")
    actual <- run_app(mode = m, duration = 2, duration_unit = "months", filter = "annotate")
    expect_equal(nrow(actual), nrow(test_data))
    expect_equal(sum(actual$in_time == "in"), nrow(filtered))
  }
})

test_that("annotate: no location in the time range returns all data with in_time 'out'", {
  actual <- run_app(start_time = "2023-02-01T12:00:00Z", end_time = "2023-05-01T12:00:00Z", filter = "annotate")
  expect_equal(nrow(actual), nrow(test_data))
  expect_true(all(actual$in_time == "out"))
})

test_that("annotate: locations without timestamp get in_time NA, filter removes them", {
  d <- test_data
  d[[mt_time_column(d)]][1:3] <- NA
  actual <- run_app(data = d, mode = "first", duration = 1, duration_unit = "years", filter = "annotate")
  expect_equal(nrow(actual), nrow(d))
  expect_true(all(is.na(actual$in_time[1:3])))
  expect_false(any(is.na(actual$in_time[-(1:3)])))
  filtered <- run_app(data = d, mode = "first", duration = 1, duration_unit = "years")
  expect_equal(nrow(filtered), sum(actual$in_time == "in", na.rm = TRUE))
})

test_that("annotate: an existing attribute in_time is overwritten", {
  d <- test_data
  d$in_time <- "old"
  actual <- run_app(data = d, start_time = t1, end_time = t2, filter = "annotate")
  expect_false("old" %in% actual$in_time)
  expect_equal(sum(actual$in_time == "in"), 238)
})

## Custom table

test_that("custom table: filter and annotate, tracks missing from the table", {
  tab <- data.frame(track_id = unique(ids)[1:2],
                    start_timestamp = c("1994-09-01T00:00:00Z", ""),
                    end_timestamp = c("1994-12-31", "1997-09-30T00:00:00Z"))
  filtered <- run_custom(tab)
  expect_setequal(unique(as.character(mt_track_id(filtered))), unique(ids)[1:2])
  actual <- run_custom(tab, filter = "annotate")
  expect_equal(nrow(actual), nrow(test_data))
  expect_equal(sum(actual$in_time == "in"), nrow(filtered))
  expect_true(all(actual$in_time[!ids %in% unique(ids)[1:2]] == "out"))
})

## Reading timestamps of the custom table

test_that("table timestamps are read in the supported formats", {
  utc <- function(x) as.POSIXct(x, tz = "UTC")
  expect_equal(parse_one_time("2014-08-03T02:01:23Z")$time, utc("2014-08-03 02:01:23"))
  expect_equal(parse_one_time("8/3/2014 2:01 PM")$time, utc("2014-08-03 14:01:00"))
  expect_equal(parse_one_time("03.08.2014 02:01")$time, utc("2014-08-03 02:01:00"))
  expect_equal(parse_one_time("2014-08-03")$unit, "day")
  expect_equal(parse_one_time("25/3/2014")$type, "dmy_slash")
  expect_equal(parse_one_time("2014-02-31")$type, "bad")
})
