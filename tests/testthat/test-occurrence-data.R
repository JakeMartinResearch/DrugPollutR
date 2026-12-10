test_that("occurrence_data returns the bundled positive occurrence table", {
  dat <- occurrence_data()

  expect_error(stopifnot(inherits(dat, "data.table")), NA)
  expect_error(stopifnot(nrow(dat) > 1000), NA)
  expect_error(stopifnot(all(dat$value > 0)), NA)
  expect_error(
    stopifnot(all(c("compound_name", "compound_cas", "parent_compound", "value") %in% names(dat))),
    NA
  )
})

test_that("compound_key and occurrence_data filter by compound name", {
  key <- compound_key()
  query_name <- key$compound_name[1]

  key_filtered <- compound_key(Name = query_name)
  dat_filtered <- occurrence_data(Name = query_name, group_parents = FALSE)

  expect_error(stopifnot(nrow(key_filtered) >= 1), NA)
  expect_error(stopifnot(nrow(dat_filtered) >= 0), NA)
  expect_error(stopifnot(all(dat_filtered$compound_name %in% query_name)), NA)
})

test_that("occurrence_data filters by matrix", {
  dat <- occurrence_data(matrix = "surfacewater")

  expect_error(stopifnot(nrow(dat) > 1000), NA)
  expect_error(stopifnot(all(dat$matrix_group == "surfacewater")), NA)
})

test_that("occurrence_summary returns app-style summary columns", {
  summary_tbl <- occurrence_summary(matrix = "effluent")

  expect_error(stopifnot(inherits(summary_tbl, "data.table")), NA)
  expect_error(stopifnot(nrow(summary_tbl) > 0), NA)
  expect_error(
    stopifnot(all(c("N", "Mean", "Median", "Min", "Max", "Q05", "Q95") %in% names(summary_tbl))),
    NA
  )
})
