test_that("D1 is the default anchor and outputs have the requested schema", {
  dat <- data.frame(value = rep(c(1, 2, 4, 8, 16), 3))
  res <- dose_select_from_data(dat, "value", spacing_factor = 2)
  expect_named(res, c("doses", "summary", "plot"))
  expect_named(res$doses, c("dose", "value", "relative_observed"))
  expect_equal(res$doses$value, c(4, 8, 16, 32, 64))
  expect_equal(res$doses$relative_observed, c("center", "within", "within", "above", "above"))
  expect_named(res$summary, c(
    "percent_distribution_covered", "observations_within_range",
    "observations_above_range", "observations_below_range",
    "lowest_difference", "highest_difference"
  ))
  expect_equal(unname(unlist(res$summary)), c(60, 9, 0, 6, 3, 48))
  even <- dose_select_from_data(dat, "value", spacing_factor = 2, n_doses = 4)
  expect_equal(even$doses$value, c(4, 8, 16, 32))
  expect_equal(even$doses$relative_observed[1], "center")
})

test_that("raw and log plots are independently available with the correct axes", {
  dat <- data.frame(value = rep(c(1, 2, 4, 8, 16), 3))
  res <- dose_select_from_data(dat, "value", spacing_factor = 2, center_dose = 3)

  expect_named(res$plot, c("raw", "log"))
  expect_s3_class(res$plot$raw, "ggplot")
  expect_s3_class(res$plot$log, "ggplot")
  raw_build <- ggplot2::ggplot_build(res$plot$raw)
  log_build <- ggplot2::ggplot_build(res$plot$log)
  expect_equal(raw_build$data[[1]]$x, res$plot$raw$data$x)
  expect_equal(log_build$data[[1]]$x, log10(res$plot$log$data$x))
  expect_match(res$plot$raw$labels$caption, "at D3", fixed = TRUE)
  expect_equal(res$plot$raw$labels$caption, res$plot$log$labels$caption)
})

test_that("the selected statistic can occupy the middle or last dose", {
  dat <- data.frame(value = rep(c(1, 2, 4, 8, 16), 3))
  middle <- dose_select_from_data(dat, "value", spacing_factor = 2, center_dose = 3)
  last <- dose_select_from_data(dat, "value", spacing_factor = 2, center_dose = 5)
  expect_equal(middle$doses$value, c(1, 2, 4, 8, 16))
  expect_equal(middle$doses$relative_observed, c("within", "within", "center", "within", "within"))
  expect_equal(unname(unlist(middle$summary)), c(100, 15, 0, 0, 0, 0))
  expect_equal(last$doses$value, c(0.25, 0.5, 1, 2, 4))
  expect_equal(last$doses$relative_observed, c("below", "below", "within", "within", "center"))
  expect_equal(last$summary$lowest_difference, -0.75)
  expect_equal(last$summary$highest_difference, -12)
})

test_that("small concentrations are retained without a lower cutoff", {
  dat <- data.frame(value = rep(c(0.0001, 0.0002, 0.0004, 0.0008, 0.0016), 3))
  res <- dose_select_from_data(dat, "value", spacing_factor = 2, center_dose = 3)
  expect_equal(res$doses$value, unique(dat$value))
  expect_equal(nrow(res$doses), 5)
  expect_true(all(res$doses$value < 0.1))
})

test_that("candidate flags and observation coverage use their respective ranges", {
  dat <- data.frame(value = rep(c(0.1, 0.2, 0.3), 4))
  res <- dose_select_from_data(dat, "value", spacing_factor = 2, center_dose = 3)
  expect_equal(res$doses$value, c(0.05, 0.1, 0.2, 0.4, 0.8))
  expect_equal(res$doses$relative_observed, c("below", "within", "center", "above", "above"))
  expect_equal(unname(unlist(res$summary)), c(100, 12, 0, 0, -0.05, 0.5))
  narrow <- dose_select_from_data(data.frame(value = 1:11), "value", spacing_factor = 1.1, n_doses = 3, center_dose = 2)
  expect_equal(narrow$summary$observations_within_range, 1)
  expect_equal(narrow$summary$observations_above_range, 5)
  expect_equal(narrow$summary$observations_below_range, 5)
  expect_equal(narrow$summary$percent_distribution_covered, 100 / 11)
  expect_equal(sum(narrow$summary[2:4]), 11)
})

test_that("observed endpoints tolerate floating-point differences", {
  dat <- data.frame(value = rep(c(0.1 * (1 + 1e-12), 0.2, 0.4 * (1 - 1e-12)), 4))
  res <- dose_select_from_data(dat, "value", spacing_factor = 2, n_doses = 3, center_dose = 2)
  expect_equal(res$doses$value, c(0.1, 0.2, 0.4))
  expect_equal(res$doses$relative_observed, c("within", "center", "within"))
  expect_equal(res$summary$observations_within_range, 12)
  expect_equal(res$summary$percent_distribution_covered, 100)
})

test_that("mean and estimated mode provide alternative anchors", {
  dat <- data.frame(value = rep(c(1, 1, 1, 100), 3))
  mean_res <- dose_select_from_data(dat, "value", central_tendency = "mean")
  mode_res <- dose_select_from_data(dat, "value", central_tendency = "mode")
  expect_equal(mean_res$doses$value[1], 25.75)
  expect_gte(mode_res$doses$value[1], 1)
  expect_lte(mode_res$doses$value[1], 100)
  expect_equal(mode_res$doses$relative_observed[1], "center")
})

test_that("sparse warnings count retained values and include both boundaries", {
  for (n_values in c(3, 10)) {
    dat <- data.frame(value = c(seq_len(n_values), 0, -1, NA, NaN, Inf, -Inf))
    expect_warning(
      res <- dose_select_from_data(dat, "value"),
      paste0("Only ", n_values, " positive concentration values")
    )
    expect_equal(nrow(res$doses), 5)
    expect_equal(res$doses$value[1], stats::median(seq_len(n_values)))
    expect_equal(sum(res$summary[2:4]), n_values)
  }
  expect_warning(dose_select_from_data(data.frame(value = 1:11), "value"), NA)
})

test_that("ordinary tables and arbitrary concentration column names retain input units", {
  dat <- data.frame(
    site = rep(c("A", "B", "C"), each = 5),
    concentration_ng_l = rep(c(1, 2, 4, 8, 16), 3)
  )

  for (input_data in list(dat, dplyr::as_tibble(dat), data.table::as.data.table(dat))) {
    res <- dose_select_from_data(
      data = input_data,
      variable = "concentration_ng_l",
      spacing_factor = 2,
      center_dose = 3
    )
    expect_equal(res$doses$value, c(1, 2, 4, 8, 16))
    expect_equal(res$summary$observations_within_range, 15)
  }
})

test_that("dose_select_from_data rejects insufficient data and invalid design settings", {
  dat <- data.frame(value = 1:11)
  expect_error(dose_select_from_data(data.frame(value = c(1, 2)), "value"))
  expect_error(dose_select_from_data(data.frame(value = c(1, 1, 1)), "value"))
  expect_error(dose_select_from_data(dat, "value", central_tendency = "bad"))
  for (spacing in c(1, Inf, NA_real_)) {
    expect_error(dose_select_from_data(dat, "value", spacing_factor = spacing))
  }
  for (n_doses in c(2, 3.5, Inf, NA_real_)) {
    expect_error(dose_select_from_data(dat, "value", n_doses = n_doses))
  }
  for (position in c(0, 6, 2.5, Inf, NA_real_)) {
    expect_error(dose_select_from_data(dat, "value", center_dose = position))
  }
})

test_that("custom concentrations anchor any dose position and retain input units", {
  dat <- data.frame(concentration_ng_l = rep(c(1, 2, 4, 8, 16), 3))
  for (position in c(1, 3, 5)) {
    res <- dose_select_from_data(
      dat, "concentration_ng_l",
      central_tendency = "custom", custom_value = 0.005,
      spacing_factor = 2, n_doses = 5, center_dose = position
    )
    expect_equal(res$doses$value, 0.005 * 2^(seq_len(5) - position))
    expect_equal(res$doses$value[position], 0.005)
    expect_equal(res$doses$relative_observed[position], "center")
    expect_equal(sum(res$summary[2:4]), nrow(dat))
    expect_match(res$plot$raw$labels$caption, "custom value of 0.005", fixed = TRUE)
    expect_match(res$plot$log$labels$caption, paste0("at D", position), fixed = TRUE)
    raw_build <- ggplot2::ggplot_build(res$plot$raw)
    log_build <- ggplot2::ggplot_build(res$plot$log)
    expect_equal(raw_build$data[[3]]$xintercept, 0.005)
    expect_equal(log_build$data[[3]]$xintercept, log10(0.005))
  }
})

test_that("custom values outside the observed range retain coverage calculations", {
  dat <- data.frame(value = rep(c(1, 2, 4, 8, 16), 3))
  below <- dose_select_from_data(
    dat, "value", central_tendency = "custom", custom_value = 0.25,
    spacing_factor = 2, n_doses = 3, center_dose = 2
  )
  above <- dose_select_from_data(
    dat, "value", central_tendency = "custom", custom_value = 64,
    spacing_factor = 2, n_doses = 3, center_dose = 2
  )
  expect_equal(below$doses$relative_observed, c("below", "center", "below"))
  expect_equal(above$doses$relative_observed, c("above", "center", "above"))
  expect_equal(below$summary$observations_above_range, 15)
  expect_equal(above$summary$observations_below_range, 15)
  expect_equal(below$summary$percent_distribution_covered, 0)
  expect_equal(above$summary$percent_distribution_covered, 0)
})

test_that("missing or invalid custom values warn and return no dose series", {
  dat <- data.frame(value = 1:11)
  expect_warning(
    missing <- dose_select_from_data(dat, "value", central_tendency = "custom"),
    "supply custom_value"
  )
  expect_null(missing)
  invalid_values <- list(NULL, numeric(), NA_real_, NaN, Inf, -Inf, 0, -1,
                         "0.005", c(0.005, 0.01), TRUE, 1 + 1i, list(0.005))
  for (value in invalid_values) {
    expect_warning(
      res <- dose_select_from_data(
        dat, "value", central_tendency = "custom", custom_value = value
      ),
      "single finite positive number"
    )
    expect_null(res)
  }
  expect_equal(
    dose_select_from_data(dat, "value", custom_value = NA_real_)$doses,
    dose_select_from_data(dat, "value")$doses
  )
})
