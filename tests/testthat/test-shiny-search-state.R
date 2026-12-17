load_search_state_app <- function() {
  app_file <- system.file("app", "app.R", package = "DrugPollutR", mustWork = TRUE)
  original_wd <- getwd()
  on.exit(setwd(original_wd))
  setwd(dirname(app_file))
  app <- new.env(parent = globalenv())
  suppressPackageStartupMessages(sys.source(app_file, envir = app))
  app
}

without_selectize_advisory <- function(expr) {
  withCallingHandlers(
    expr,
    warning = function(w) {
      if (grepl(
        'The select input "search_values" contains a large number of options',
        conditionMessage(w),
        fixed = TRUE
      )) {
        invokeRestart("muffleWarning")
      }
    }
  )
}

set_fluoxetine_search <- function(session) {
  session$setInputs(
    search_type = "compound_name",
    search_values = "fluoxetine",
    search = 1L,
    group_related = TRUE,
    matrix = "combined",
    active_result = "fluoxetine",
    dose_active_result = "fluoxetine",
    central = "median",
    n_doses = 5,
    spacing = 3.2,
    center_dose = "1",
    run_doses = 1L
  )
}

test_that("a valid Shiny search generates and downloads the selected dose series", {
  app <- load_search_state_app()
  without_selectize_advisory(shiny::testServer(app$server, {
    set_fluoxetine_search(session)

    expect_equal(nrow(filtered_data()), 409)
    expect_true(current_dose_results()$ok)
    expected <- dose_select(name = "fluoxetine", show_access_names = FALSE)
    expect_equal(current_dose_results()$result$doses, expected$doses)
    expect_equal(current_dose_results()$result$summary, expected$summary)
    expect_true(file.exists(output$download_doses))
  }))
})

test_that("clearing and submitting a Shiny search blocks previous results and downloads", {
  app <- load_search_state_app()
  without_selectize_advisory(shiny::testServer(app$server, {
    set_fluoxetine_search(session)
    expect_true(current_dose_results()$ok)

    # The browser may retain a removed input's last value. Leave both pickers
    # populated to reproduce the stale-result bug after clearing the search.
    session$setInputs(search_values = character(), search = 2L)

    expect_equal(nrow(matched_key()), 0)
    expect_error(filtered_data(), class = "shiny.silent.error")
    expect_error(dose_filtered_data(), class = "shiny.silent.error")
    expect_error(current_dose_results(), class = "shiny.silent.error")
    expect_error(output$dose_table, class = "shiny.silent.error")
    expect_error(output$dose_summary_table, class = "shiny.silent.error")
    expect_error(output$download_filtered, class = "shiny.silent.error")
    expect_error(output$download_doses, class = "shiny.silent.error")
    expect_error(output$download_dose_summary, class = "shiny.silent.error")
    expect_error(output$download_dose_plot_raw_pdf, class = "shiny.silent.error")
    expect_error(output$download_dose_plot_raw_png, class = "shiny.silent.error")
    expect_error(output$download_dose_plot_log_pdf, class = "shiny.silent.error")
    expect_error(output$download_dose_plot_log_png, class = "shiny.silent.error")
    expect_match(paste(unlist(output$dose_result_note), collapse = " "), "Search")
  }))
})

test_that("a new Shiny query cannot reuse a previous compound's picker values", {
  app <- load_search_state_app()
  without_selectize_advisory(shiny::testServer(app$server, {
    set_fluoxetine_search(session)
    expect_true(current_dose_results()$ok)

    session$setInputs(search_values = "sertraline", search = 2L)

    expect_true(all(matched_key()$compound_name == "sertraline"))
    expect_error(filtered_data(), class = "shiny.silent.error")
    expect_error(dose_filtered_data(), class = "shiny.silent.error")
    expect_error(current_dose_results(), class = "shiny.silent.error")
    expect_error(output$download_doses, class = "shiny.silent.error")

    session$setInputs(active_result = "sertraline", dose_active_result = "sertraline")
    expect_true(all(filtered_data()$parent_compound == "sertraline"))
    expect_error(current_dose_results(), "Settings changed")

    session$setInputs(run_doses = 2L)
    expected <- dose_select(name = "sertraline", show_access_names = FALSE)
    expect_equal(current_dose_results()$result$doses, expected$doses)
    expect_equal(current_dose_results()$result$summary, expected$summary)
  }))
})

test_that("CSV exports retain notes, numeric precision and UTF-8 units", {
  app <- load_search_state_app()
  dat <- data.frame(
    value = c(4e-4, 1e-6, 0.01572864, NA_real_),
    unit = "\u00b5g/L",
    compound_cas = "54910-89-3",
    compound_name = c("fluoxetine", "\u03b2-estradiol, salt", 'a "quoted" name', "missing")
  )
  original <- data.table::copy(dat)
  file <- tempfile(fileext = ".csv")
  on.exit(unlink(file))
  app$write_export_with_citation(dat, file)

  bytes <- readBin(file, what = "raw", n = file.info(file)$size)
  expect_identical(bytes[1:3], as.raw(c(0xef, 0xbb, 0xbf)))
  text <- readLines(file, encoding = "UTF-8", warn = FALSE)
  expect_true(grepl("This database was compiled", text[1], fixed = TRUE))
  expect_true(grepl(app$generated_with, text[1], fixed = TRUE))
  expect_true(grepl("10.1021/acs.estlett.5c00665", text[1], fixed = TRUE))
  expect_match(text[4], "^0[.]0004,")
  expect_match(text[5], "^0[.]000001,")
  expect_false(any(grepl("\u00c2\u00b5", text, fixed = TRUE)))

  imported <- read.csv(file, skip = 2, fileEncoding = "UTF-8-BOM")
  expect_type(imported$value, "double")
  expect_equal(imported$value, dat$value, tolerance = 1e-14)
  expect_identical(imported$unit, dat$unit)
  expect_identical(imported$compound_cas, dat$compound_cas)
  expect_identical(imported$compound_name, dat$compound_name)
  expect_equal(dat, original)
})
