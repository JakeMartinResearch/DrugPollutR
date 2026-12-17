test_that("access names handle punctuation, Unicode, leading digits and reserved words", {
  compounds <- c("a b", "a-b", "a_b", "1,2-test", "if", "\u03b2-estradiol", "---", 'quote"name', "back\\slash")
  access <- DrugPollutR:::make_compound_access_names(compounds)

  expect_true(all(grepl("^[a-z][a-z0-9_]*$", access)))
  expect_true(all(startsWith(access, "compound_")))
  expect_identical(make.names(access), access)
  expect_equal(anyDuplicated(access), 0L)
  expect_equal(access[compounds == "1,2-test"], "compound_1_2_test")
  expect_equal(access[compounds == "if"], "compound_if")
})

test_that("colliding access names are distinct and stable across search subsets and order", {
  known <- c("a-b", "a b", "a_b", "1,2-test", "if")
  full <- DrugPollutR:::compound_access_map(known, known_names = known)
  subset <- DrugPollutR:::compound_access_map(c("a_b", "a b"), known_names = known)
  reversed <- DrugPollutR:::compound_access_map(rev(known), known_names = known)

  expect_equal(anyDuplicated(full$access_name), 0L)
  expect_equal(full$access_name[match(c("a b", "a-b", "a_b"), full$compound_name)], c("compound_a_b", "compound_a_b_1", "compound_a_b_2"))
  expect_equal(subset$access_name, full$access_name[match(subset$compound_name, full$compound_name)])
  expect_equal(reversed$access_name, full$access_name[match(reversed$compound_name, full$compound_name)])
})

test_that("searches retain original names and report safe access keys", {
  compounds <- c("tributyl phosphate", "1,7-dimethylxanthine")
  expect_output(
    dat <- chemical_explore(name = compounds, group_related = FALSE),
    '"tributyl phosphate" -> compound_tributyl_phosphate'
  )

  expect_setequal(unique(dat$compound_name), compounds)
  expect_setequal(unique(dat$access_name), c("compound_tributyl_phosphate", "compound_1_7_dimethylxanthine"))
  expect_true(all(dat[dat$access_name == "compound_tributyl_phosphate", ]$compound_name == "tributyl phosphate"))
  one <- chemical_explore(name = "tributyl phosphate", group_related = FALSE, show_access_names = FALSE)
  expect_equal(unique(one$access_name), "compound_tributyl_phosphate")
  expect_message(chemical_explore(name = "fluoxetine", show_access_names = FALSE, show_citation = FALSE), NA)
})

test_that("dose access maps match safe compound keys and independently address both plots", {
  compounds <- c("tributyl phosphate", "1,7-dimethylxanthine")
  expect_output(
    res <- dose_select(name = compounds, group_related = FALSE),
    "Full mapping: result\\$access_names"
  )
  expect_named(res$access_names, c("compound_name", "access_name"))
  expect_setequal(res$access_names$compound_name, compounds)
  for (component in c("doses", "summary", "plot")) {
    expect_setequal(names(res[[component]]), res$access_names$access_name)
  }
  expect_s3_class(res$plot$compound_tributyl_phosphate$raw, "ggplot")
  expect_s3_class(res$plot$compound_1_7_dimethylxanthine$log, "ggplot")
  single <- dose_select(name = "tributyl phosphate", group_related = FALSE, show_access_names = FALSE)
  expect_equal(single$access_names$access_name, "compound_tributyl_phosphate")
  expect_equal(single$doses, res$doses$compound_tributyl_phosphate)
  expect_named(single$plot, c("raw", "log"))
  expect_s3_class(single$doses, "data.frame")
  expect_output(
    dose_select(name = "tributyl phosphate", group_related = FALSE),
    "One compound group: result\\$doses, result\\$summary, result\\$plot\\$raw, result\\$plot\\$log"
  )
  expect_message(dose_select(name = "fluoxetine", show_access_names = FALSE, show_citation = FALSE), NA)
})

test_that("summary aliases agree with searches and empty searches have no misleading keys", {
  expect_output(
    summary <- chemical_explore_summary(name = "tributyl phosphate", group_related = FALSE),
    '"tributyl phosphate" -> compound_tributyl_phosphate'
  )
  expect_equal(summary$access_name, "compound_tributyl_phosphate")
  expect_equal(summary$compound_name, "tributyl phosphate")
  expect_output(
    empty <- chemical_explore(name = "not_a_real_compound"),
    "No compound access names"
  )
  expect_equal(nrow(empty), 0)
  expect_true("access_name" %in% names(empty))
})

test_that("access notes use plain console output and can be hidden without changing results", {
  for (fun in list(chemical_explore, chemical_explore_summary, dose_select)) {
    output <- capture.output(
      expect_message(
        expect_warning(
          result <- fun(name = "fluoxetine", show_citation = FALSE),
          NA
        ),
        NA
      )
    )
    expect_identical(output[1], "NOTES:")
    expect_true('  "fluoxetine" -> compound_fluoxetine' %in% output)
    expect_identical(tail(output, 2), c(
      "Replace 'result' with the name of your saved object.",
      "Set show_access_names = FALSE to hide this message."
    ))
    expect_false(any(grepl("\033", output, fixed = TRUE)))
    expect_output(
      quiet <- fun(name = "fluoxetine", show_access_names = FALSE, show_citation = FALSE),
      NA
    )
    expect_equal(quiet, result)
  }
})
