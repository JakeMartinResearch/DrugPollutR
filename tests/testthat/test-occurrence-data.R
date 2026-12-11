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

  key_filtered <- compound_key(name = query_name)
  dat_filtered <- occurrence_data(name = query_name, group_related = FALSE)

  expect_error(stopifnot(nrow(key_filtered) >= 1), NA)
  expect_gt(nrow(dat_filtered), 0)
  expect_error(stopifnot(all(dat_filtered$compound_name %in% query_name)), NA)
})

test_that("occurrence_doses returns small concentrations without a cutoff", {
  res <- occurrence_doses(
    name = "fluoxetine",
    matrix = "surfacewater",
    group_related = TRUE,
    center_dose = 3
  )

  expect_equal(
    res$doses$value,
    c(0.00166015625, 0.0053125, 0.017, 0.0544, 0.17408)
  )
  expect_equal(res$doses$relative_observed, c("within", "within", "center", "within", "within"))
  expect_equal(res$summary$observations_within_range, 166)
  expect_equal(res$summary$percent_distribution_covered, 83)
})

test_that("occurrence_doses forwards the selected position and flags outside values", {
  res <- occurrence_doses(
    name = "fluoxetine",
    matrix = "surfacewater"
  )

  expect_equal(
    res$doses$value,
    c(0.017, 0.0544, 0.17408, 0.557056, 1.7825792)
  )
  expect_equal(res$doses$relative_observed[1], "center")
  expect_equal(res$doses$relative_observed[5], "above")
  expect_equal(res$summary$observations_within_range, 100)
  expect_equal(res$summary$percent_distribution_covered, 50)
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

test_that("occurrence_doses warns for sparse bundled records and returns a series", {
  dat <- occurrence_data(group_related = FALSE)
  counts <- table(dat$compound_name)
  query_name <- names(counts)[counts >= 3 & counts <= 10][1]

  expect_false(is.na(query_name))
  expect_warning(
    res <- occurrence_doses(name = query_name, group_related = FALSE),
    paste0("Only ", counts[[query_name]], " positive concentration values")
  )
  expect_equal(nrow(res$doses), 5)
})

test_that("identifier searches agree and summaries have unique names at four decimals", {
  dat <- occurrence_data(name = "fluoxetine")
  expect_equal(nrow(dat), 409)
  expect_identical(dat, occurrence_data(CAS = "54910-89-3"))
  expect_identical(dat, occurrence_data(CID = "3386"))
  for (grouped in c(TRUE, FALSE)) {
    summary_tbl <- occurrence_summary(name = "fluoxetine", group_related = grouped)
    expect_equal(anyDuplicated(names(summary_tbl)), 0L)
    expect_equal(sum(names(summary_tbl) == "compound_name"), 1)
    expect_equal(sum(names(summary_tbl) == "parent_compound"), 1)
  }
  summary_tbl <- occurrence_summary(name = "fluoxetine")
  expect_equal(summary_tbl$Q05, 0.0008)
  expect_equal(summary_tbl$Min, 0.0001)
})
