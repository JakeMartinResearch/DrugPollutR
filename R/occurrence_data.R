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
                                Name = NULL,
                                CAS = NULL,
                                CID = NULL) {
  if (!is.null(Name)) {
    key_dt <- key_dt[key_dt[["compound_name"]] %in% as.character(Name), , drop = FALSE]
  }

  if (!is.null(CAS)) {
    key_dt <- key_dt[key_dt[["compound_cas"]] %in% as.character(CAS), , drop = FALSE]
  }

  if (!is.null(CID)) {
    key_dt <- key_dt[key_dt[["compound_cid"]] %in% as.character(CID), , drop = FALSE]
  }

  key_dt
}

compound_key <- function(Name = NULL,
                         CAS = NULL,
                         CID = NULL) {
  key_dt <- read_compound_key()

  filter_compound_key(
    key_dt = key_dt,
    Name = Name,
    CAS = CAS,
    CID = CID
  )
}

occurrence_data <- function(Name = NULL,
                            CAS = NULL,
                            CID = NULL,
                            matrix = c("Combined", "surfacewater", "effluent"),
                            group_parents = TRUE,
                            positive_only = TRUE) {
  matrix <- match.arg(matrix)

  dat <- read_occurrence_data(positive_only = positive_only)

  has_query <- !is.null(Name) || !is.null(CAS) || !is.null(CID)

  if (isTRUE(has_query)) {
    key_dt <- compound_key(
      Name = Name,
      CAS = CAS,
      CID = CID
    )

    if (nrow(key_dt) == 0) {
      return(dat[0])
    }

    if (isTRUE(group_parents)) {
      keep_vals <- unique(key_dt$parent_compound)
      keep_vals <- keep_vals[!is.na(keep_vals) & nzchar(keep_vals)]
      dat <- dat[dat[["parent_compound"]] %in% keep_vals, , drop = FALSE]
    } else {
      keep_vals <- unique(key_dt$compound_name)
      keep_vals <- keep_vals[!is.na(keep_vals) & nzchar(keep_vals)]
      dat <- dat[dat[["compound_name"]] %in% keep_vals, , drop = FALSE]
    }
  }

  if (matrix != "Combined") {
    dat <- dat[dat[["matrix_group"]] == matrix, , drop = FALSE]
  }

  dat
}

occurrence_summary <- function(Name = NULL,
                               CAS = NULL,
                               CID = NULL,
                               matrix = c("Combined", "surfacewater", "effluent"),
                               group_parents = TRUE,
                               positive_only = TRUE) {
  dat <- occurrence_data(
    Name = Name,
    CAS = CAS,
    CID = CID,
    matrix = matrix,
    group_parents = group_parents,
    positive_only = positive_only
  )

  if (nrow(dat) == 0) {
    return(data.table::data.table())
  }

  group_var <- if (isTRUE(group_parents)) {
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
      group_value = group_val,
      compound_name = paste(sort(unique(group_dat[["compound_name"]])), collapse = "; "),
      compound_cas = paste(sort(unique(group_dat[["compound_cas"]])), collapse = "; "),
      parent_compound = paste(sort(unique(group_dat[["parent_compound"]])), collapse = "; "),
      N = length(values),
      Mean = round(mean(values, na.rm = TRUE), 3),
      Median = round(stats::median(values, na.rm = TRUE), 3),
      Min = round(min(values, na.rm = TRUE), 3),
      Max = round(max(values, na.rm = TRUE), 3),
      SD = round(stats::sd(values, na.rm = TRUE), 3),
      Q05 = round(stats::quantile(values, 0.05, na.rm = TRUE), 3),
      Q95 = round(stats::quantile(values, 0.95, na.rm = TRUE), 3)
    )
  })

  summary_dt <- data.table::rbindlist(summary_list)
  data.table::setnames(summary_dt, "group_value", group_var)
  summary_dt[]
}

occurrence_doses <- function(Name = NULL,
                             CAS = NULL,
                             CID = NULL,
                             matrix = c("Combined", "surfacewater", "effluent"),
                             group_parents = TRUE,
                             central_tendency = "median",
                             min_spacing = 3.2,
                             max_doses = 5,
                             LOQ = NULL,
                             limit_to_observed = FALSE) {
  dat <- occurrence_data(
    Name = Name,
    CAS = CAS,
    CID = CID,
    matrix = matrix,
    group_parents = group_parents,
    positive_only = TRUE
  )

  if (nrow(dat) == 0) {
    stop("No matching positive occurrence records found.", call. = FALSE)
  }

  if (is.null(LOQ)) {
    LOQ <- max(0.1, min(dat$value, na.rm = TRUE) * 0.01)
  }

  select_doses(
    data = dat,
    variable = "value",
    central_tendency = central_tendency,
    min_spacing = min_spacing,
    max_doses = max_doses,
    LOQ = LOQ,
    limit_to_observed = limit_to_observed
  )
}
