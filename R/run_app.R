run_app <- function(..., launch.browser = interactive()) {
  app_package_status <- c(
    bslib = requireNamespace("bslib", quietly = TRUE),
    data.table = requireNamespace("data.table", quietly = TRUE),
    dplyr = requireNamespace("dplyr", quietly = TRUE),
    DT = requireNamespace("DT", quietly = TRUE),
    ggplot2 = requireNamespace("ggplot2", quietly = TRUE),
    patchwork = requireNamespace("patchwork", quietly = TRUE),
    scales = requireNamespace("scales", quietly = TRUE),
    shiny = requireNamespace("shiny", quietly = TRUE),
    shinyWidgets = requireNamespace("shinyWidgets", quietly = TRUE)
  )

  missing_packages <- names(app_package_status)[!app_package_status]

  if (length(missing_packages) > 0) {
    stop(
      paste(
        "Install these packages before running DrugPollutR:",
        paste(missing_packages, collapse = ", ")
      ),
      call. = FALSE
    )
  }

  app_dir <- system.file("app", package = "DrugPollutR", mustWork = TRUE)

  shiny::runApp(
    appDir = app_dir,
    launch.browser = launch.browser,
    ...
  )
}
