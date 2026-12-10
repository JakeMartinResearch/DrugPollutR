library(testthat)
library(DrugPollutR)

invisible(requireNamespace("data.table", quietly = TRUE))
invisible(requireNamespace("ggplot2", quietly = TRUE))
invisible(requireNamespace("patchwork", quietly = TRUE))
invisible(requireNamespace("scales", quietly = TRUE))

test_check("DrugPollutR")
