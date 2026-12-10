test_that("select_doses returns the requested number of doses", {
  dat <- data.frame(value = c(0.1, 0.2, 0.4, 0.8, 1.6, 3.2, 6.4))

  res <- select_doses(dat, "value", max_doses = 5, LOQ = 0.01)

  expect_error(stopifnot(inherits(res$doses, "data.frame")), NA)
  expect_error(stopifnot(nrow(res$doses) == 5), NA)
  expect_error(stopifnot(all(res$doses$value > 0)), NA)
  expect_error(stopifnot(all(diff(res$doses$value) > 0)), NA)
})

test_that("select_doses rejects invalid inputs", {
  dat <- data.frame(value = c(1, 2))

  expect_error(select_doses(dat, "value"), "Not enough data points")
  expect_error(select_doses(data.frame(value = c(1, 1, 1)), "value"), "at least 2 unique")
  expect_error(select_doses(data.frame(value = c(1, 2, 3)), "value", min_spacing = 1), "greater than 1")
  expect_error(select_doses(data.frame(value = c(1, 2, 3)), "value", central_tendency = "bad"), "Invalid")
})
