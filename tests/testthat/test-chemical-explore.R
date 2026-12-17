test_that("chemical_explore returns the bundled positive occurrence table", {
  dat <- chemical_explore()

  expect_error(stopifnot(inherits(dat, "data.table")), NA)
  expect_error(stopifnot(nrow(dat) > 1000), NA)
  expect_error(stopifnot(all(dat$value > 0)), NA)
  expect_error(
    stopifnot(all(c("compound_name", "compound_cas", "parent_compound", "value") %in% names(dat))),
    NA
  )
})

test_that("compound_key and chemical_explore filter by compound name", {
  key <- compound_key()
  query_name <- key$compound_name[1]

  key_filtered <- compound_key(name = query_name)
  dat_filtered <- chemical_explore(name = query_name, group_related = FALSE)

  expect_error(stopifnot(nrow(key_filtered) >= 1), NA)
  expect_gt(nrow(dat_filtered), 0)
  expect_error(stopifnot(all(dat_filtered$compound_name %in% query_name)), NA)
})

test_that("dose_select returns small concentrations without a cutoff", {
  res <- dose_select(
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

test_that("dose_select forwards the selected position and flags outside values", {
  res <- dose_select(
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

test_that("multiple compounds return separate named doses, summaries and plots", {
  compounds <- c("fluoxetine", "sertraline")
  res <- dose_select(
    name = compounds,
    group_related = TRUE,
    matrix = "combined",
    central_tendency = "median",
    n_doses = 5,
    spacing_factor = 3.2,
    center_dose = 3
  )

  expect_named(res, c("doses", "summary", "plot", "access_names"))
  for (component in c("doses", "summary", "plot")) {
    expect_setequal(names(res[[component]]), paste0("compound_", compounds))
  }

  for (compound in compounds) {
    access_name <- paste0("compound_", compound)
    dat <- chemical_explore(name = compound)
    single <- dose_select(name = compound, center_dose = 3)
    expect_equal(res$doses[[access_name]]$value, stats::median(dat$value) * 3.2^(-2:2))
    expect_equal(res$doses[[access_name]], single$doses)
    expect_equal(res$summary[[access_name]], single$summary)
    expect_equal(sum(res$summary[[access_name]][2:4]), nrow(dat))
    expect_named(res$plot[[access_name]], c("raw", "log"))
    for (axis in c("raw", "log")) {
      expect_s3_class(res$plot[[access_name]][[axis]], "ggplot")
      expect_equal(res$plot[[access_name]][[axis]]$data, single$plot[[axis]]$data)
    }
  }
})

test_that("multi-compound CAS and CID searches use compound names for outputs", {
  compounds <- c("fluoxetine", "sertraline")
  key <- compound_key(name = compounds)
  by_name <- dose_select(name = compounds, matrix = "effluent", center_dose = 2)
  by_cas <- dose_select(CAS = unique(key$compound_cas), matrix = "effluent", center_dose = 2)
  by_cid <- dose_select(CID = unique(key$compound_cid), matrix = "effluent", center_dose = 2)

  for (res in list(by_cas, by_cid)) {
    expect_setequal(names(res$doses), paste0("compound_", compounds))
    expect_equal(res$doses, by_name$doses)
    expect_equal(res$summary, by_name$summary)
  }
})

test_that("related forms share a series only when grouping is requested", {
  forms <- c("fluoxetine", "fluoxetine hydrochloride")
  grouped <- dose_select(name = forms)
  single <- dose_select(name = "fluoxetine")
  expect_named(grouped, c("doses", "summary", "plot", "access_names"))
  expect_s3_class(grouped$doses, "data.frame")
  expect_equal(grouped$doses, single$doses)
  expect_equal(grouped$summary, single$summary)

  expect_warning(
    separate <- dose_select(
      name = forms,
      group_related = FALSE,
      matrix = "surfacewater",
      central_tendency = "mean",
      n_doses = 3,
      spacing_factor = 2,
      center_dose = 2
    ),
    "Only 3 positive concentration values"
  )
  expected_access <- c("fluoxetine" = "compound_fluoxetine", "fluoxetine hydrochloride" = "compound_fluoxetine_hydrochloride")
  expect_setequal(names(separate$doses), unname(expected_access))
  for (compound in forms) {
    dat <- chemical_explore(name = compound, group_related = FALSE, matrix = "surfacewater")
    access_name <- expected_access[[compound]]
    expect_equal(separate$doses[[access_name]]$value, mean(dat$value) * c(0.5, 1, 2))
    expect_equal(sum(separate$summary[[access_name]][2:4]), nrow(dat))
  }
})

test_that("chemical_explore filters by matrix", {
  dat <- chemical_explore(matrix = "surfacewater")

  expect_error(stopifnot(nrow(dat) > 1000), NA)
  expect_error(stopifnot(all(dat$matrix_group == "surfacewater")), NA)
})

test_that("chemical_explore_summary returns app-style summary columns", {
  summary_tbl <- chemical_explore_summary(matrix = "effluent")

  expect_error(stopifnot(inherits(summary_tbl, "data.table")), NA)
  expect_error(stopifnot(nrow(summary_tbl) > 0), NA)
  expect_error(
    stopifnot(all(c("N", "Mean", "Median", "Min", "Max", "Q05", "Q95") %in% names(summary_tbl))),
    NA
  )
})

test_that("dose_select warns for sparse bundled records and returns a series", {
  dat <- chemical_explore(group_related = FALSE)
  counts <- table(dat$compound_name)
  query_name <- names(counts)[counts >= 3 & counts <= 10][1]

  expect_false(is.na(query_name))
  expect_warning(
    res <- dose_select(name = query_name, group_related = FALSE),
    paste0("Only ", counts[[query_name]], " positive concentration values")
  )
  expect_equal(nrow(res$doses), 5)
})

test_that("multi-compound searches enforce data requirements within each group", {
  dat <- chemical_explore(group_related = FALSE)
  counts <- table(dat$compound_name)
  sparse <- names(counts)[counts >= 3 & counts <= 10][1]
  insufficient <- names(counts)[counts < 3][1]

  expect_warning(
    res <- dose_select(name = c("fluoxetine", sparse), group_related = FALSE),
    paste0("Only ", counts[[sparse]], " positive concentration values")
  )
  access_name <- res$access_names$access_name[res$access_names$compound_name == sparse]
  expect_equal(nrow(res$doses[[access_name]]), 5)
  expect_error(
    dose_select(name = c("fluoxetine", insufficient), group_related = FALSE),
    "Not enough data points"
  )
})

test_that("identifier searches agree and summaries have unique names at four decimals", {
  dat <- chemical_explore(name = "fluoxetine")
  expect_equal(nrow(dat), 409)
  expect_identical(dat, chemical_explore(CAS = "54910-89-3"))
  expect_identical(dat, chemical_explore(CID = "3386"))
  for (grouped in c(TRUE, FALSE)) {
    summary_tbl <- chemical_explore_summary(name = "fluoxetine", group_related = grouped)
    expect_equal(anyDuplicated(names(summary_tbl)), 0L)
    expect_equal(sum(names(summary_tbl) == "compound_name"), 1)
    expect_equal(sum(names(summary_tbl) == "parent_compound"), 1)
  }
  summary_tbl <- chemical_explore_summary(name = "fluoxetine")
  expect_equal(summary_tbl$Q05, 0.0008)
  expect_equal(summary_tbl$Min, 0.0001)
})

test_that("dose_select forwards a custom value to each matched compound group", {
  res <- dose_select(
    name = "fluoxetine", matrix = "combined", group_related = TRUE,
    central_tendency = "custom", n_doses = 5, spacing_factor = 3.2,
    center_dose = 1, custom_value = 0.005,
    show_access_names = FALSE, show_citation = FALSE
  )
  expect_equal(res$doses$value, c(0.005, 0.016, 0.0512, 0.16384, 0.524288))
  dat <- chemical_explore(
    name = "fluoxetine", show_access_names = FALSE, show_citation = FALSE
  )
  direct <- dose_select_from_data(
    dat, "value", central_tendency = "custom", custom_value = 0.005
  )
  expect_equal(res$doses, direct$doses)
  expect_equal(res$summary, direct$summary)

  grouped <- dose_select(
    name = c("fluoxetine", "sertraline"),
    central_tendency = "custom", custom_value = 0.005,
    center_dose = 3, show_access_names = FALSE, show_citation = FALSE
  )
  for (doses in grouped$doses) {
    expect_equal(doses$value, 0.005 * 3.2^(-2:2))
  }
})

test_that("dose_select warns once and returns NULL for missing custom values", {
  warnings <- character()
  res <- withCallingHandlers(
    dose_select(
      name = c("fluoxetine", "sertraline"),
      central_tendency = "custom"
    ),
    warning = function(w) {
      warnings <<- c(warnings, conditionMessage(w))
      invokeRestart("muffleWarning")
    }
  )
  expect_null(res)
  expect_length(warnings, 1)
  expect_match(warnings, "supply custom_value")
  expect_warning(
    invalid <- dose_select(
      name = "fluoxetine", central_tendency = "custom", custom_value = 0
    ),
    "single finite positive number"
  )
  expect_null(invalid)
})
