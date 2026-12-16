app_dependency_references <- function() {
  list(
    bslib = bslib::bs_theme,
    data.table = data.table::setDT,
    dplyr = dplyr::filter,
    DT = DT::datatable,
    patchwork = patchwork::wrap_plots,
    shinyWidgets = shinyWidgets::pickerInput
  )
}
