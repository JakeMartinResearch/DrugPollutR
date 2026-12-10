select_doses <- function(data,
                         variable,
                         central_tendency = "median",
                         min_spacing = 3.2,
                         max_doses = 5,
                         LOQ = 0.1,
                         limit_to_observed = FALSE) {
  values <- data[[variable]]
  values <- values[!is.na(values) & values > 0]

  if (length(values) < 3) {
    stop("Not enough data points.", call. = FALSE)
  }

  if (length(unique(values)) < 2) {
    stop("Dose selection needs at least 2 unique positive values.", call. = FALSE)
  }

  if (is.na(min_spacing) || min_spacing <= 1) {
    stop("Dose spacing factor must be greater than 1.", call. = FALSE)
  }

  if (is.na(max_doses) || max_doses < 3) {
    stop("Number of doses must be at least 3.", call. = FALSE)
  }

  center <- switch(
    tolower(central_tendency),
    "mean" = mean(values),
    "median" = stats::median(values),
    "mode" = {
      dens <- stats::density(values)
      dens$x[which.max(dens$y)]
    },
    stop("Invalid central_tendency.", call. = FALSE)
  )

  upper <- stats::quantile(values, 0.95)
  lower <- stats::quantile(values, 0.05)
  max_val <- max(values)
  min_val <- min(values)

  above <- numeric()
  below <- numeric()

  val <- center
  while (length(above) < max_doses) {
    val <- val * min_spacing
    if (isTRUE(limit_to_observed) && val > max_val) {
      break
    }
    above <- c(above, val)
  }

  val <- center
  while (length(below) < max_doses) {
    val <- val / min_spacing
    if (val <= LOQ) {
      break
    }
    if (isTRUE(limit_to_observed) && val < min_val) {
      break
    }
    below <- c(below, val)
  }

  dose_list <- c(center)
  i <- 1

  while (length(dose_list) < max_doses) {
    if (i <= length(above)) {
      dose_list <- c(dose_list, above[i])
    }

    if (length(dose_list) == max_doses) {
      break
    }

    if (i <= length(below)) {
      dose_list <- c(dose_list, below[i])
    }

    if (length(dose_list) == max_doses) {
      break
    }

    i <- i + 1

    if (i > 20) {
      break
    }
  }

  if (length(dose_list) < max_doses) {
    warning("Unable to select enough doses within constraints.", call. = FALSE)
    return(NA)
  }

  dose_list <- sort(dose_list)

  dose_df <- data.frame(
    dose = paste0("D", seq_along(dose_list)),
    value = dose_list
  )

  summary_tbl <- data.frame(
    central = center,
    upper_95 = upper,
    lower_05 = lower,
    max = max_val,
    min = min_val,
    LOQ = LOQ,
    row.names = NULL
  )

  summary_tbl$distribution_covered <- mean(
    values >= min(dose_list) & values <= max(dose_list)
  )

  dens <- stats::density(values, from = min(values), to = max(values), n = 512)
  dens_df <- data.frame(x = dens$x, y = dens$y)
  dens_df$in_cri <- dens_df$x >= lower & dens_df$x <= upper

  base_plot <- ggplot2::ggplot(dens_df, ggplot2::aes(x = x, y = y)) +
    ggplot2::geom_line(linewidth = 1.2) +
    ggplot2::geom_ribbon(
      ggplot2::aes(ymin = 0, ymax = ifelse(in_cri, y, 0)),
      fill = "grey80",
      alpha = 0.5
    ) +
    ggplot2::geom_vline(
      xintercept = center,
      color = "blue",
      linetype = "dashed",
      linewidth = 1
    ) +
    ggplot2::geom_vline(xintercept = LOQ, color = "red", linetype = "dotdash") +
    ggplot2::geom_point(
      data = dose_df,
      ggplot2::aes(x = value, y = 0),
      size = 3,
      color = "black"
    ) +
    ggplot2::geom_text(
      data = dose_df,
      ggplot2::aes(x = value, y = max(dens_df$y) * 0.02, label = dose),
      vjust = -0.5
    ) +
    ggplot2::ggtitle("Dose Selection (Raw Scale)") +
    ggplot2::theme_minimal()

  log_values <- log10(values)
  dens_log <- stats::density(log_values, n = 512)
  dens_df_log <- data.frame(x = 10^dens_log$x, y = dens_log$y)

  log_plot <- ggplot2::ggplot(dens_df_log, ggplot2::aes(x = x, y = y)) +
    ggplot2::geom_line(linewidth = 1.2) +
    ggplot2::annotate(
      "rect",
      xmin = lower,
      xmax = upper,
      ymin = 0,
      ymax = max(dens_df_log$y),
      fill = "grey80",
      alpha = 0.4
    ) +
    ggplot2::geom_vline(
      xintercept = center,
      color = "blue",
      linetype = "dashed",
      linewidth = 1
    ) +
    ggplot2::geom_vline(xintercept = LOQ, color = "red", linetype = "dotdash") +
    ggplot2::geom_point(
      data = dose_df,
      ggplot2::aes(x = value, y = 0),
      size = 3,
      color = "black"
    ) +
    ggplot2::geom_text(
      data = dose_df,
      ggplot2::aes(x = value, y = max(dens_df_log$y) * 0.02, label = dose),
      vjust = -0.5
    ) +
    ggplot2::scale_x_log10(
      breaks = scales::log_breaks(n = 6),
      labels = scales::label_number(accuracy = 0.01)
    ) +
    ggplot2::ggtitle("Dose Selection (Log Scale)") +
    ggplot2::theme_minimal()

  list(
    doses = dose_df,
    summary = summary_tbl,
    plot = patchwork::wrap_plots(base_plot, log_plot)
  )
}
