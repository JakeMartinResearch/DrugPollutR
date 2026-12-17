test_that("bundled-data calls report the full provenance once and can be quiet", {
  generated <- DrugPollutR:::drugpollutr_generated_with()
  expect_identical(
    generated,
    paste0("Generated with DrugPollutR v", packageVersion("DrugPollutR"), ".")
  )

  for (fun in list(chemical_explore, chemical_explore_summary, dose_select)) {
    messages <- character()
    result <- withCallingHandlers(
      fun(name = c("fluoxetine", "sertraline"), show_access_names = FALSE),
      message = function(m) {
        messages <<- c(messages, conditionMessage(m))
        invokeRestart("muffleMessage")
      }
    )
    expect_length(messages, 1L)
    for (text in c(generated, "This database was compiled", "NORMAN EMPODAT",
                   "PHARMS-UBA", "Wilkinson et al. (2022)", "18/03/2025",
                   "19/12/2024", "\u00b5g/L", "10.1021/acs.estlett.5c00665")) {
      expect_true(grepl(text, messages, fixed = TRUE), info = text)
    }
    expect_message(
      quiet <- fun(name = c("fluoxetine", "sertraline"),
                   show_access_names = FALSE, show_citation = FALSE),
      NA
    )
    expect_equal(quiet, result)
  }
})

test_that("plots carry their generating version without claiming bundled-data provenance", {
  messages <- capture.output(
    result <- dose_select_from_data(data.frame(value = 1:20), "value"),
    type = "message"
  )
  expect_length(messages, 0)
  for (plot in result$plot) {
    expect_true(grepl(DrugPollutR:::drugpollutr_generated_with(),
                     plot$labels$caption, fixed = TRUE))
    expect_false(grepl("This database was compiled", plot$labels$caption, fixed = TRUE))
  }
})
