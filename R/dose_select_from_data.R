validate_dose_custom_value <- function(central_tendency, custom_value) {
  if (!identical(tolower(central_tendency), "custom")) {
    return(TRUE)
  }

  if (!is.numeric(custom_value) || is.complex(custom_value) ||
      length(custom_value) != 1 || !is.finite(custom_value) || custom_value <= 0) {
    warning(
      'When central_tendency = "custom", supply custom_value as a single finite positive number. No doses were generated.',
      call. = FALSE
    )
    return(FALSE)
  }

  TRUE
}

dose_select_from_data <- function(data,
                                  variable,
                                  central_tendency = "median",
                                  spacing_factor = 3.2,
                                  n_doses = 5,
                                  center_dose = 1,
                                  custom_value = NULL) {
  if (!validate_dose_custom_value(central_tendency, custom_value)) {
    return(NULL)
  }

  values <- data[[variable]]
  values <- values[is.finite(values) & values > 0]

  if (length(values) < 3) {
    stop("Not enough data points.", call. = FALSE)
  }

  if (length(unique(values)) < 2) {
    stop("Dose selection needs at least 2 unique positive values.", call. = FALSE)
  }

  if (length(spacing_factor) != 1 || !is.finite(spacing_factor) || spacing_factor <= 1) {
    stop("Dose spacing factor must be greater than 1.", call. = FALSE)
  }

  if (length(n_doses) != 1 || !is.finite(n_doses) ||
      n_doses < 3 || n_doses != floor(n_doses)) {
    stop("Number of doses must be an integer of at least 3.", call. = FALSE)
  }

  if (length(center_dose) != 1 || !is.finite(center_dose) ||
      center_dose != floor(center_dose) || center_dose < 1 || center_dose > n_doses) {
    stop("Center dose must be an integer between 1 and the number of doses.", call. = FALSE)
  }

  if (length(central_tendency) != 1 || is.na(central_tendency)) {
    stop("Invalid central_tendency.", call. = FALSE)
  }

  center <- switch(
    tolower(central_tendency),
    "mean" = mean(values),
    "median" = stats::median(values),
    "custom" = custom_value,
    "mode" = {
      dens <- stats::density(values, from = min(values), to = max(values))
      dens$x[which.max(dens$y)]
    },
    stop("Invalid central_tendency.", call. = FALSE)
  )

  upper <- stats::quantile(values, 0.95)
  lower <- stats::quantile(values, 0.05)
  max_val <- max(values)
  min_val <- min(values)

  dose_list <- center * spacing_factor^(seq_len(n_doses) - center_dose)

  if (any(!is.finite(dose_list) | dose_list <= 0)) {
    stop("These settings exceed numerical limits. Reduce the number of doses or spacing.", call. = FALSE)
  }

  if (length(values) <= 10) {
    warning(
      "Only ", length(values),
      " positive concentration values are available, so dose selection may be unstable.",
      call. = FALSE
    )
  }

  # Allow floating-point roundoff at observed endpoints.
  tolerance <- sqrt(.Machine$double.eps)
  relative_observed <- ifelse(
    dose_list < min_val * (1 - tolerance),
    "below",
    ifelse(dose_list > max_val * (1 + tolerance), "above", "within")
  )
  relative_observed[center_dose] <- "center"

  dose_df <- data.frame(
    dose = paste0("D", seq_along(dose_list)),
    value = dose_list,
    relative_observed = relative_observed
  )

  below_range <- values < min(dose_list) * (1 - tolerance)
  above_range <- values > max(dose_list) * (1 + tolerance)
  within_range <- !below_range & !above_range
  summary_tbl <- data.frame(
    percent_distribution_covered = 100 * mean(within_range),
    observations_within_range = sum(within_range),
    observations_above_range = sum(above_range),
    observations_below_range = sum(below_range),
    lowest_difference = min(dose_list) - min_val,
    highest_difference = max(dose_list) - max_val,
    row.names = NULL
  )

  dens <- stats::density(values, from = min(values), to = max(values), n = 512)
  dens_df <- data.frame(x = dens$x, y = dens$y)
  dens_df$in_interval <- dens_df$x >= lower & dens_df$x <= upper
  range_colors <- c(
    "below" = "#D55E00",
    "within" = "#253746",
    "center" = "blue",
    "above" = "#D55E00"
  )
  plot_caption <- paste0(
    "Dashed line: ", tolower(central_tendency),
    if (tolower(central_tendency) == "custom") " value of " else " of ",
    format(center, digits = 6, scientific = FALSE, trim = TRUE), " at D", center_dose,
    "\nShading: 5th-95th percentiles",
    "\nObserved range: ",
    format(min_val, digits = 6, scientific = FALSE, trim = TRUE), " to ",
    format(max_val, digits = 6, scientific = FALSE, trim = TRUE),
    "\n", drugpollutr_generated_with()
  )
  plot_doses <- dose_df
  plot_doses$label_height <- 0.04
  # Keep raw-scale labels level and readable when low doses cluster together.
  raw_range <- range(c(dens_df$x, dose_list))
  label_gap <- diff(raw_range) * 0.08
  label_offset <- (seq_len(n_doses) - 1) * label_gap
  plot_doses$label_x <- cummax(dose_list - label_offset) + label_offset
  plot_doses$label_x <- plot_doses$label_x - max(0, max(plot_doses$label_x) - raw_range[2])
  moved_labels <- plot_doses[abs(plot_doses$label_x - plot_doses$value) > diff(raw_range) * tolerance, ]

  base_plot <- ggplot2::ggplot(dens_df, ggplot2::aes(x = x, y = y)) +
    ggplot2::geom_line(linewidth = 1.2) +
    ggplot2::geom_ribbon(
      ggplot2::aes(ymin = 0, ymax = ifelse(in_interval, y, 0)),
      fill = "grey80",
      alpha = 0.5
    ) +
    ggplot2::geom_vline(
      xintercept = center,
      color = "blue",
      linetype = "dashed",
      linewidth = 1
    ) +
    ggplot2::geom_segment(
      data = moved_labels,
      ggplot2::aes(x = value, xend = label_x, y = 0, yend = max(dens_df$y) * label_height),
      inherit.aes = FALSE,
      color = "grey60",
      linewidth = 0.3
    ) +
    ggplot2::geom_point(
      data = plot_doses,
      ggplot2::aes(x = value, y = 0, color = relative_observed),
      size = 3
    ) +
    ggplot2::geom_text(
      data = plot_doses,
      ggplot2::aes(x = label_x, y = max(dens_df$y) * label_height, label = dose),
      vjust = -0.5
    ) +
    ggplot2::scale_color_manual(values = range_colors, name = NULL) +
    ggplot2::labs(title = "Dose Selection (Raw Scale)", x = "Concentration", y = "Density", caption = plot_caption) +
    ggplot2::theme_minimal() +
    ggplot2::theme(
      legend.position = "top",
      plot.caption = ggplot2::element_text(hjust = 0, size = 9, lineheight = 1.2)
    )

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
    ggplot2::geom_point(
      data = plot_doses,
      ggplot2::aes(x = value, y = 0, color = relative_observed),
      size = 3
    ) +
    ggplot2::geom_text(
      data = plot_doses,
      ggplot2::aes(x = value, y = max(dens_df_log$y) * label_height, label = dose),
      vjust = -0.5
    ) +
    ggplot2::scale_x_log10(
      breaks = scales::log_breaks(n = 6),
      labels = scales::label_number()
    ) +
    ggplot2::scale_color_manual(values = range_colors, name = NULL) +
    ggplot2::labs(title = "Dose Selection (Log Scale)", x = "Concentration", y = "Density", caption = plot_caption) +
    ggplot2::theme_minimal() +
    ggplot2::theme(
      legend.position = "top",
      plot.caption = ggplot2::element_text(hjust = 0, size = 9, lineheight = 1.2)
    )

  list(
    doses = dose_df,
    summary = summary_tbl,
    plot = list(raw = base_plot, log = log_plot)
  )
}
