app_data_file <- function(filename) {
  file_path <- system.file(
    "app",
    "data",
    filename,
    package = "DrugPollutR",
    mustWork = TRUE
  )

  file_path
}

standardise_key_columns <- function(dat) {
  dat <- data.table::as.data.table(dat)

  char_cols <- c(
    "compound_name",
    "compound_cas",
    "compound_cid",
    "parent_compound",
    "parent_cid"
  )

  for (col in intersect(char_cols, names(dat))) {
    data.table::set(dat, j = col, value = as.character(dat[[col]]))
  }

  dat
}

standardise_occurrence_columns <- function(dat, positive_only = TRUE) {
  dat <- data.table::as.data.table(dat)

  char_cols <- c(
    "compound_name",
    "compound_cas",
    "pubchem_cid",
    "parent_compound",
    "parent_cid",
    "matrix_group",
    "reference"
  )

  for (col in intersect(char_cols, names(dat))) {
    data.table::set(dat, j = col, value = as.character(dat[[col]]))
  }

  data.table::set(
    dat,
    j = "value",
    value = suppressWarnings(as.numeric(dat[["value"]]))
  )

  if (isTRUE(positive_only)) {
    dat <- dat[!is.na(dat[["value"]]) & dat[["value"]] > 0, , drop = FALSE]
  }

  dat
}

read_compound_key <- function() {
  standardise_key_columns(readRDS(app_data_file("compound_key.rds")))
}

read_occurrence_data <- function(positive_only = TRUE) {
  standardise_occurrence_columns(
    readRDS(app_data_file("env_data.rds")),
    positive_only = positive_only
  )
}

filter_compound_key <- function(key_dt,
                                name = NULL,
                                CAS = NULL,
                                CID = NULL) {
  if (!is.null(name)) {
    key_dt <- key_dt[key_dt[["compound_name"]] %in% as.character(name), , drop = FALSE]
  }

  if (!is.null(CAS)) {
    key_dt <- key_dt[key_dt[["compound_cas"]] %in% as.character(CAS), , drop = FALSE]
  }

  if (!is.null(CID)) {
    key_dt <- key_dt[key_dt[["compound_cid"]] %in% as.character(CID), , drop = FALSE]
  }

  key_dt
}

compound_key <- function(name = NULL,
                         CAS = NULL,
                         CID = NULL) {
  key_dt <- read_compound_key()

  filter_compound_key(
    key_dt = key_dt,
    name = name,
    CAS = CAS,
    CID = CID
  )
}

chemical_explore <- function(name = NULL,
                             CAS = NULL,
                             CID = NULL,
                             matrix = c("combined", "surfacewater", "effluent"),
                             group_related = TRUE,
                             positive_only = TRUE) {
  matrix <- match.arg(matrix)

  dat <- read_occurrence_data(positive_only = positive_only)

  has_query <- !is.null(name) || !is.null(CAS) || !is.null(CID)

  if (isTRUE(has_query)) {
    key_dt <- compound_key(
      name = name,
      CAS = CAS,
      CID = CID
    )

    if (nrow(key_dt) == 0) {
      return(dat[0])
    }

    if (isTRUE(group_related)) {
      keep_vals <- unique(key_dt$parent_compound)
      keep_vals <- keep_vals[!is.na(keep_vals) & nzchar(keep_vals)]
      dat <- dat[dat[["parent_compound"]] %in% keep_vals, , drop = FALSE]
    } else {
      keep_vals <- unique(key_dt$compound_name)
      keep_vals <- keep_vals[!is.na(keep_vals) & nzchar(keep_vals)]
      dat <- dat[dat[["compound_name"]] %in% keep_vals, , drop = FALSE]
    }
  }

  if (matrix != "combined") {
    dat <- dat[dat[["matrix_group"]] == matrix, , drop = FALSE]
  }

  dat
}

chemical_explore_summary <- function(name = NULL,
                                     CAS = NULL,
                                     CID = NULL,
                                     matrix = c("combined", "surfacewater", "effluent"),
                                     group_related = TRUE,
                                     positive_only = TRUE) {
  dat <- chemical_explore(
    name = name,
    CAS = CAS,
    CID = CID,
    matrix = matrix,
    group_related = group_related,
    positive_only = positive_only
  )

  if (nrow(dat) == 0) {
    return(data.table::data.table())
  }

  group_var <- if (isTRUE(group_related)) {
    "parent_compound"
  } else {
    "compound_name"
  }

  group_vals <- unique(dat[[group_var]])
  group_vals <- group_vals[!is.na(group_vals)]

  summary_list <- lapply(group_vals, function(group_val) {
    group_dat <- dat[dat[[group_var]] == group_val, , drop = FALSE]
    values <- group_dat[["value"]]

    data.table::data.table(
      compound_name = paste(sort(unique(group_dat[["compound_name"]])), collapse = "; "),
      compound_cas = paste(sort(unique(group_dat[["compound_cas"]])), collapse = "; "),
      parent_compound = paste(sort(unique(group_dat[["parent_compound"]])), collapse = "; "),
      N = length(values),
      Mean = round(mean(values, na.rm = TRUE), 4),
      Median = round(stats::median(values, na.rm = TRUE), 4),
      Min = round(min(values, na.rm = TRUE), 4),
      Max = round(max(values, na.rm = TRUE), 4),
      SD = round(stats::sd(values, na.rm = TRUE), 4),
      Q05 = round(stats::quantile(values, 0.05, na.rm = TRUE), 4),
      Q95 = round(stats::quantile(values, 0.95, na.rm = TRUE), 4)
    )
  })

  summary_dt <- data.table::rbindlist(summary_list)
  data.table::setcolorder(summary_dt, c(group_var, setdiff(names(summary_dt), group_var)))
  summary_dt[]
}

dose_select <- function(name = NULL,
                        CAS = NULL,
                        CID = NULL,
                        matrix = c("combined", "surfacewater", "effluent"),
                        group_related = TRUE,
                        central_tendency = "median",
                        spacing_factor = 3.2,
                        n_doses = 5,
                        center_dose = 1) {
  dat <- chemical_explore(
    name = name,
    CAS = CAS,
    CID = CID,
    matrix = matrix,
    group_related = group_related,
    positive_only = TRUE
  )

  if (nrow(dat) == 0) {
    stop("No matching positive occurrence records found.", call. = FALSE)
  }

  group_var <- if (isTRUE(group_related)) {
    "parent_compound"
  } else {
    "compound_name"
  }

  group_vals <- unique(dat[[group_var]])
  results <- lapply(group_vals, function(group_val) {
    group_dat <- dat[dat[[group_var]] == group_val, , drop = FALSE]

    dose_select_from_data(
      data = group_dat,
      variable = "value",
      central_tendency = central_tendency,
      spacing_factor = spacing_factor,
      n_doses = n_doses,
      center_dose = center_dose
    )
  })
  names(results) <- group_vals

  if (length(results) == 1) {
    return(results[[1]])
  }

  list(
    doses = lapply(results, `[[`, "doses"),
    summary = lapply(results, `[[`, "summary"),
    plot = lapply(results, `[[`, "plot")
  )
}
