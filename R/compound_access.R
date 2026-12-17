make_compound_access_names <- function(compound_names) {
  access_names <- chartr("ABCDEFGHIJKLMNOPQRSTUVWXYZ", "abcdefghijklmnopqrstuvwxyz", enc2utf8(as.character(compound_names)))
  access_names <- gsub("[^a-z0-9]+", "_", access_names)
  access_names <- gsub("^_+|_+$", "", access_names)
  access_names[!nzchar(access_names)] <- "compound"

  make.unique(paste0("compound_", access_names), sep = "_")
}

compound_access_map <- function(compound_names, known_names = NULL) {
  compound_names <- unique(as.character(compound_names))
  compound_names <- compound_names[!is.na(compound_names) & nzchar(compound_names)]

  if (length(compound_names) == 0) {
    return(data.frame(compound_name = character(), access_name = character()))
  }

  if (is.null(known_names)) {
    key <- read_compound_key()
    known_names <- c(key$compound_name, key$parent_compound)
  }
  known_names <- unique(c(known_names, compound_names))
  known_names <- known_names[!is.na(known_names) & nzchar(known_names)]
  known_names <- sort(enc2utf8(known_names), method = "radix")
  access_names <- make_compound_access_names(known_names)

  data.frame(
    compound_name = compound_names,
    access_name = access_names[match(compound_names, known_names)],
    stringsAsFactors = FALSE
  )
}

report_compound_access <- function(access_names, result_type, group_var = NULL) {
  if (nrow(access_names) == 0) {
    cat("NOTES:\nNo compound access names: no matching occurrence records were returned.\n")
    return(invisible(NULL))
  }

  shown <- utils::head(access_names, 10)
  lines <- c(
    "NOTES:",
    "Compound access names (original name -> access_name):",
    paste0("  ", encodeString(shown$compound_name, quote = '"'), " -> ", shown$access_name)
  )
  if (nrow(access_names) > nrow(shown)) {
    lines <- c(lines, paste0("  ... ", nrow(access_names) - nrow(shown), " more compounds; use the full-mapping command below."))
  }

  if (result_type == "dose") {
    lines <- c(lines, "Full mapping: result$access_names")
    if (nrow(access_names) == 1) {
      lines <- c(lines, "One compound group: result$doses, result$summary, result$plot$raw, result$plot$log")
    } else {
      first <- access_names$access_name[1]
      lines <- c(
        lines,
        paste0("Example doses: result$doses$", first),
        paste0("Example summary: result$summary$", first),
        paste0("Example plots: result$plot$", first, "$raw, result$plot$", first, "$log")
      )
    }
  } else {
    lines <- c(
      lines,
      paste0('Full mapping: unique(result[, c("', group_var, '", "access_name"), with = FALSE])'),
      paste0('Example subset: result[result$access_name == "', access_names$access_name[1], '", ]')
    )
  }

  lines <- c(
    lines,
    "Replace 'result' with the name of your saved object.",
    "Set show_access_names = FALSE to hide this message."
  )
  cat(paste(lines, collapse = "\n"), "\n", sep = "")
  invisible(NULL)
}
