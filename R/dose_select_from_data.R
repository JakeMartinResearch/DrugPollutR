dose_select_from_data <- function(data,
                                  variable,
                                  central_tendency = "median",
                                  spacing_factor = 3.2,
                                  n_doses = 5,
                                  center_dose = 1) {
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
    "Dashed line: ", central_tendency, " at D", center_dose,
    ". Shading: 5th-95th percentiles. Observed range: ",
    format(min_val, digits = 4), "-", format(max_val, digits = 4), "."
  )
  plot_doses <- dose_df
  plot_doses$label_height <- 0.04 + 0.06 * ((seq_len(n_doses) - 1) %% 3)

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
    ggplot2::geom_point(
      data = plot_doses,
      ggplot2::aes(x = value, y = 0, color = relative_observed),
      size = 3
    ) +
    ggplot2::geom_text(
      data = plot_doses,
      ggplot2::aes(x = value, y = max(dens_df$y) * label_height, label = dose),
      vjust = -0.5
    ) +
    ggplot2::scale_color_manual(values = range_colors, name = NULL) +
    ggplot2::labs(title = "Dose Selection (Raw Scale)", x = "Concentration", y = "Density", caption = plot_caption) +
    ggplot2::theme_minimal() +
    ggplot2::theme(legend.position = "top")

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
    ggplot2::theme(legend.position = "top")

  list(
    doses = dose_df,
    summary = summary_tbl,
    plot = patchwork::wrap_plots(base_plot, log_plot)
  )
}
