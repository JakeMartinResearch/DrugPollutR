library(shiny)
library(bslib)
library(shinyWidgets)
library(dplyr)
library(ggplot2)
library(data.table)
library(DT)
library(scales)
library(patchwork)

if (!requireNamespace("DrugPollutR", quietly = TRUE)) {
  stop(
    "Install or load the DrugPollutR package before running the bundled app.",
    call. = FALSE
  )
}

# Load pre-processed data
app_data_dir <- file.path(getwd(), "data")

if (!file.exists(file.path(app_data_dir, "env_data.rds"))) {
  app_data_dir <- system.file("app", "data", package = "DrugPollutR", mustWork = TRUE)
}

env_data <- readRDS(file.path(app_data_dir, "env_data.rds"))
compound_key <- readRDS(file.path(app_data_dir, "compound_key.rds"))

setDT(env_data)
setDT(compound_key)

# Ensure key columns are character
char_cols <- c("compound_name", "compound_cas", "compound_cid", "parent_compound")

for (col in intersect(char_cols, names(env_data))) {
  set(env_data, j = col, value = as.character(env_data[[col]]))
}

for (col in intersect(char_cols, names(compound_key))) {
  set(compound_key, j = col, value = as.character(compound_key[[col]]))
}

# Ensure concentration is numeric and keep only positive detections
env_data[, value := suppressWarnings(as.numeric(value))]
env_data <- env_data[!is.na(value) & value > 0]

# -----------------------------------------------------------------------
# Helper functions
# -----------------------------------------------------------------------
safe_name <- function(x) {
  x <- paste(x, collapse = "_")
  x <- trimws(x)
  x <- gsub("[^A-Za-z0-9_\\-]+", "_", x)
  x <- gsub("_+", "_", x)
  x <- gsub("^_|_$", "", x)
  if (!nzchar(x)) x <- "chemical"
  x
}

make_choice_vector <- function(search_type, key_dt) {
  vals <- unique(key_dt[[search_type]])
  vals <- vals[!is.na(vals) & nzchar(vals)]
  sort(vals)
}

dose_input_status <- function(dat, n_doses, spacing, center_dose = NULL,
                              central_tendency = "median", custom_value = NULL) {
  messages <- character()
  level <- "success"
  
  n_values <- nrow(dat)
  n_unique <- uniqueN(dat$value)
  
  if (n_values < 3) {
    level <- "danger"
    messages <- c(
      messages,
      paste0(
        "Dose selection needs at least 3 positive concentration values; this result has ",
        n_values,
        "."
      )
    )
  } else if (n_values <= 10) {
    level <- "warning"
    messages <- c(
      messages,
      paste0(
        "Only ",
        n_values,
        " positive concentration values are available, so dose selection may be unstable."
      )
    )
  }
  
  if (n_unique < 2) {
    level <- "danger"
    messages <- c(messages, "Dose selection needs at least 2 unique positive values to build the density plot.")
  }
  
  if (length(spacing) != 1 || !is.finite(spacing) || spacing <= 1) {
    level <- "danger"
    messages <- c(messages, "Dose spacing factor must be greater than 1.")
  }
  
  if (length(n_doses) != 1 || !is.finite(n_doses) ||
      n_doses < 3 || n_doses != floor(n_doses)) {
    level <- "danger"
    messages <- c(messages, "Number of doses must be an integer of at least 3.")
  }

  if (!is.null(center_dose) &&
      (length(center_dose) != 1 || !is.finite(center_dose) ||
       center_dose != floor(center_dose) || center_dose < 1 || center_dose > n_doses)) {
    level <- "danger"
    messages <- c(messages, "Choose a center dose between D1 and the number of doses.")
  }
  
  invalid_custom <- identical(central_tendency, "custom") &&
    (length(custom_value) != 1 || !is.finite(custom_value) || custom_value <= 0)

  if (invalid_custom) {
    if (level != "danger") level <- "warning"
    messages <- c(messages, "Enter a custom concentration greater than zero before generating doses.")
  }

  list(level = level, messages = messages, valid = level != "danger" && !invalid_custom)
}

app_version <- paste0("v", utils::packageVersion("DrugPollutR"))
generated_with <- getFromNamespace("drugpollutr_generated_with", "DrugPollutR")()
export_citation_note <- paste(
  getFromNamespace("data_source_note", "DrugPollutR")(),
  generated_with
)

write_export_with_citation <- function(dat, file) {
  dat <- as.data.table(dat)
  n_cols <- ncol(dat)
  note_row <- as.list(c(export_citation_note, rep("", max(0, n_cols - 1L))))
  blank_row <- as.list(rep("", n_cols))
  names(note_row) <- names(dat)
  names(blank_row) <- names(dat)
  
  # The UTF-8 marker supports Excel; scipen keeps small numeric cells as decimals.
  fwrite(as.data.table(note_row), file, col.names = FALSE, bom = TRUE)
  fwrite(as.data.table(blank_row), file, col.names = FALSE, append = TRUE)
  fwrite(dat, file, append = TRUE, col.names = TRUE, scipen = 999)
}

# -----------------------------------------------------------------------
# UI
# -----------------------------------------------------------------------
ui <- navbarPage(
  title = tags$span(
    "DrugPollutR",
    tags$small(
      app_version,
      style = "display:block; font-size:0.6em; line-height:1.1; opacity:0.85;"
    )
  ),
  windowTitle = "DrugPollutR",
  theme = bs_theme(version = 5, bootswatch = "flatly"),
  
  tabPanel(
    "ChemicalExploreR",
    sidebarLayout(
      sidebarPanel(
        h4("Find compounds"),
        
        radioButtons(
          "search_type",
          "Search by",
          choices = c(
            "Name" = "compound_name",
            "CAS"  = "compound_cas",
            "CID"  = "compound_cid"
          ),
          selected = "compound_name"
        ),
        
        uiOutput("compound_search_ui"),
        
        checkboxInput(
          "group_related",
          label = tags$span(
            "Group related compounds",
            tags$small(
              class = "text-muted d-block",
              "Uses the supplied parent mapping; includes salts, synonyms and other derivatives"
            )
          ),
          value = TRUE
        ),
        
        hr(),
        
        selectInput(
          "matrix",
          "Matrix type",
          choices = c("combined", "effluent", "surfacewater"),
          selected = "combined"
        ),
        
        actionButton(
          "search",
          "Search",
          class = "btn-primary w-100 mt-2"
        ),
        
        hr(),
        
        uiOutput("result_picker_ui")
      ),
      
      mainPanel(
        h5("Note: statistics are calculated from positive environmental detections only."),
        br(),
        
        h3("Matched compounds"),
        DTOutput("matched_compounds"),
        br(),
        
        h3("Summary statistics (µg/L)"),
        DTOutput("summary_table"),
        br(),
        div(
          class = "d-flex gap-2 flex-wrap",
          downloadButton("download_summary", "Download summary statistics"),
          downloadButton("download_all_summary", "Download all search summaries")
        ),
        br(), br(),
        
        h3("Concentration distribution"),
        uiOutput("density_warning_ui"),
        plotOutput("density_plot", height = "500px"),
        br(),
        
        h3("Filtered data"),
        DTOutput("data_table"),
        br(),
        div(
          class = "d-flex gap-2 flex-wrap",
          downloadButton("download_filtered", "Download filtered data"),
          downloadButton("download_all_filtered", "Download all filtered search data")
        )
      )
    )
  ),
  
  tabPanel(
    "DoseSelectR",
    sidebarLayout(
      sidebarPanel(
        selectInput(
          "central",
          "Central tendency",
          choices = c("Median" = "median", "Mean" = "mean", "Mode (estimated)" = "mode", "Custom" = "custom")
        ),
        conditionalPanel(
          condition = "input.central === 'custom'",
          numericInput(
            "custom_value",
            "Custom concentration (\u00b5g/L)",
            value = NA_real_,
            min = 0,
            step = "any"
          )
        ),
        numericInput(
          "n_doses",
          "Number of doses",
          5,
          min = 3,
          max = 10,
          step = 1
        ),
        numericInput(
          "spacing",
          "Dose spacing factor",
          3.2,
          min = 1,
          step = 0.1
        ),
        selectInput(
          "center_dose",
          "Dose set to the central tendency",
          choices = stats::setNames(1:5, paste0("D", 1:5)),
          selected = 1
        ),
        helpText("The selected dose will equal the observed mean, median, estimated mode, or your custom concentration."),
        helpText("Doses outside the observed range are retained and flagged in the results and download."),
        hr(),
        
        uiOutput("dose_result_picker_ui"),
        uiOutput("dose_warning_ui"),
        
        hr(),
        
        actionButton("run_doses", "Generate doses")
      ),
      mainPanel(
        h3("Candidate doses (µg/L)"),
        uiOutput("dose_result_note"),
        DTOutput("dose_table"),
        helpText("The table displays six significant figures. The download retains full numerical precision."),
        br(),
        downloadButton("download_doses", "Download dose table"),
        br(), br(),
        h3("Dose-series summary"),
        DTOutput("dose_summary_table"),
        helpText("Observation counts compare the observed concentrations with the selected dose range. Boundary differences are dose minus observed concentration, in micrograms per litre."),
        downloadButton("download_dose_summary", "Download dose summary"),
        br(), br(),
        plotOutput("dose_plot", height = "600px"),
        div(
          class = "d-flex gap-2 flex-wrap",
          downloadButton("download_dose_plot_raw_pdf", "Raw-axis plot (PDF)"),
          downloadButton("download_dose_plot_raw_png", "Raw-axis plot (PNG)"),
          downloadButton("download_dose_plot_log_pdf", "Log-axis plot (PDF)"),
          downloadButton("download_dose_plot_log_png", "Log-axis plot (PNG)")
        )
      )
    )
  )
)

# -----------------------------------------------------------------------
# Server
# -----------------------------------------------------------------------
server <- function(input, output, session) {

  observeEvent(input$n_doses, {
    n <- input$n_doses
    req(length(n) == 1, is.finite(n), n >= 3, n == floor(n))
    selected <- suppressWarnings(as.numeric(input$center_dose))
    if (length(selected) != 1 || !is.finite(selected)) {
      selected <- 1
    }
    updateSelectInput(
      session,
      "center_dose",
      choices = stats::setNames(seq_len(n), paste0("D", seq_len(n))),
      selected = min(max(selected, 1), n)
    )
  })
  
  # Dynamic autocomplete dropdown based on selected search type
  output$compound_search_ui <- renderUI({
    choices <- make_choice_vector(input$search_type, compound_key)
    
    selectizeInput(
      "search_values",
      "Search terms",
      choices = choices,
      selected = NULL,
      multiple = TRUE,
      options = list(
        placeholder = "Start typing to search...",
        maxOptions = 2000,
        plugins = list("remove_button")
      )
    )
  })
  
  # Matched compounds from compound_key
  matched_key <- eventReactive(input$search, {
    req(input$search_type)
    
    search_col <- input$search_type
    vals <- as.character(input$search_values)
    if (length(vals) == 0) {
      return(compound_key[0])
    }
    
    compound_key[get(search_col) %in% vals]
  })
  
  output$matched_compounds <- renderDT({
    dat <- matched_key()
    req(nrow(dat) > 0)
    
    show_cols <- c("compound_name", "compound_cas", "compound_cid", "parent_compound")
    show_cols <- show_cols[show_cols %in% names(dat)]
    
    datatable(
      dat[, ..show_cols],
      options = list(pageLength = 10),
      rownames = FALSE
    )
  })
  
  # Toggle through selected compounds one at a time
  output$result_picker_ui <- renderUI({
    dat <- matched_key()
    req(nrow(dat) > 0)
    
    if (isTRUE(input$group_related)) {
      vals <- unique(dat$parent_compound)
      vals <- vals[!is.na(vals) & nzchar(vals)]
      vals <- sort(vals)
      selectInput("active_result", "View result", choices = vals, selected = vals[1])
    } else {
      vals <- unique(dat$compound_name)
      vals <- vals[!is.na(vals) & nzchar(vals)]
      vals <- sort(vals)
      selectInput("active_result", "View result", choices = vals, selected = vals[1])
    }
  })
  
  output$dose_result_picker_ui <- renderUI({
    dat <- matched_key()
    req(nrow(dat) > 0)
    
    if (isTRUE(input$group_related)) {
      vals <- unique(dat$parent_compound)
    } else {
      vals <- unique(dat$compound_name)
    }
    
    vals <- vals[!is.na(vals) & nzchar(vals)]
    vals <- sort(vals)
    req(length(vals) > 0)
    
    selected <- if (isTruthy(input$active_result) && input$active_result %in% vals) {
      input$active_result
    } else {
      vals[1]
    }
    
    selectInput("dose_active_result", "View result", choices = vals, selected = selected)
  })
  
  # Filter env_data for selected result
  filtered_data <- reactive({
    matched <- matched_key()
    req(nrow(matched) > 0)
    req(input$active_result)
    matched_values <- if (isTRUE(input$group_related)) {
      matched$parent_compound
    } else {
      matched$compound_name
    }
    req(input$active_result %in% matched_values)
    
    dat <- copy(env_data)
    
    if (isTRUE(input$group_related)) {
      dat <- dat[parent_compound == input$active_result]
    } else {
      dat <- dat[compound_name == input$active_result]
    }
    
    if (input$matrix != "combined") {
      dat <- dat[matrix_group == input$matrix]
    }
    
    dat <- dat[!is.na(value) & value > 0]
    dat
  })
  
  dose_filtered_data <- reactive({
    matched <- matched_key()
    req(nrow(matched) > 0)
    req(input$dose_active_result)
    matched_values <- if (isTRUE(input$group_related)) {
      matched$parent_compound
    } else {
      matched$compound_name
    }
    req(input$dose_active_result %in% matched_values)
    
    dat <- copy(env_data)
    
    if (isTRUE(input$group_related)) {
      dat <- dat[parent_compound == input$dose_active_result]
    } else {
      dat <- dat[compound_name == input$dose_active_result]
    }
    
    if (input$matrix != "combined") {
      dat <- dat[matrix_group == input$matrix]
    }
    
    dat <- dat[!is.na(value) & value > 0]
    dat
  })
  
  # Filter env_data for all matched results
  all_filtered_data <- reactive({
    dat <- copy(env_data)
    key_matches <- matched_key()
    req(nrow(key_matches) > 0)
    
    if (isTRUE(input$group_related)) {
      keep_vals <- unique(key_matches$parent_compound)
      keep_vals <- keep_vals[!is.na(keep_vals) & nzchar(keep_vals)]
      dat <- dat[parent_compound %in% keep_vals]
    } else {
      keep_vals <- unique(key_matches$compound_name)
      keep_vals <- keep_vals[!is.na(keep_vals) & nzchar(keep_vals)]
      dat <- dat[compound_name %in% keep_vals]
    }
    
    if (input$matrix != "combined") {
      dat <- dat[matrix_group == input$matrix]
    }
    
    dat <- dat[!is.na(value) & value > 0]
    dat
  })
  
  # Summary statistics for selected result
  summary_stats <- reactive({
    dat <- filtered_data()
    req(nrow(dat) > 0)
    
    data.table(
      N      = nrow(dat),
      Mean   = round(mean(dat$value, na.rm = TRUE), 4),
      Median = round(median(dat$value, na.rm = TRUE), 4),
      Min    = round(min(dat$value, na.rm = TRUE), 4),
      Max    = round(max(dat$value, na.rm = TRUE), 4),
      SD     = round(sd(dat$value, na.rm = TRUE), 4),
      Q05    = round(quantile(dat$value, 0.05, na.rm = TRUE), 4),
      Q95    = round(quantile(dat$value, 0.95, na.rm = TRUE), 4)
    )
  })
  
  # Summary statistics for all matched results
  all_summary_stats <- reactive({
    key_matches <- matched_key()
    req(nrow(key_matches) > 0)
    DrugPollutR::chemical_explore_summary(
      name = key_matches$compound_name,
      matrix = input$matrix,
      group_related = isTRUE(input$group_related),
      show_access_names = FALSE,
      show_citation = FALSE
    )
  })
  
  output$summary_table <- renderDT({
    stats <- summary_stats()
    datatable(stats, options = list(dom = "t"), rownames = FALSE)
  })
  
  output$density_warning_ui <- renderUI({
    dat <- tryCatch(
      filtered_data(),
      shiny.silent.error = function(e) NULL
    )
    
    if (is.null(dat)) {
      return(NULL)
    }
    
    if (nrow(dat) <= 10) {
      return(
        div(
          class = "alert alert-warning",
          paste0(
            "Concentration distribution needs more than 10 positive detections; this result has ",
            nrow(dat),
            "."
          )
        )
      )
    }
    
    NULL
  })
  
  # Density plot
  output$density_plot <- renderPlot({
    dat <- filtered_data()
    validate(
      need(
        nrow(dat) > 10,
        paste0(
          "Concentration distribution needs more than 10 positive detections; this result has ",
          nrow(dat),
          "."
        )
      )
    )
    
    ggplot(dat, aes(x = value)) +
      geom_density(
        fill   = "#2C7FB8",
        alpha  = 0.5,
        adjust = 1,
        n      = 512
      ) +
      scale_x_log10(
        breaks = scales::log_breaks(n = 6),
        labels = scales::label_number(accuracy = 0.01)
      ) +
      theme_minimal(base_size = 15) +
      labs(
        x = "Environmental concentration (µg/L, log10 scale)",
        y = "Density",
        caption = generated_with
      )
  })
  
  # Data table
  output$data_table <- renderDT({
    dat <- filtered_data()
    req(nrow(dat) > 0)
    
    display_cols <- c(
      "compound_name",
      "compound_cas",
      "compound_cid",
      "parent_compound",
      "reference",
      "matrix_group",
      "value"
    )
    display_cols <- display_cols[display_cols %in% names(dat)]
    
    datatable(
      dat[, ..display_cols],
      options = list(pageLength = 10),
      rownames = FALSE
    )
  })
  
  output$dose_warning_ui <- renderUI({
    dat <- tryCatch(
      dose_filtered_data(),
      shiny.silent.error = function(e) NULL
    )
    
    if (is.null(dat)) {
      return(
        div(
          class = "alert alert-info mt-3",
          "Search for compounds in Chemical Explorer, then choose a result here."
        )
      )
    }
    
    status <- dose_input_status(
      dat, input$n_doses, input$spacing, as.numeric(input$center_dose),
      input$central, input$custom_value
    )
    
    if (length(status$messages) == 0) {
      return(
        div(
          class = "alert alert-success mt-3",
          paste0(nrow(dat), " positive concentration values available for dose selection.")
        )
      )
    }
    
    div(
      class = paste("alert mt-3", paste0("alert-", status$level)),
      tags$ul(lapply(status$messages, tags$li))
    )
  })
  
  dose_settings <- reactive({
    list(
      compound = input$dose_active_result,
      matrix = input$matrix,
      group_related = isTRUE(input$group_related),
      central_tendency = input$central,
      custom_value = if (identical(input$central, "custom")) input$custom_value else NULL,
      n_doses = input$n_doses,
      spacing_factor = input$spacing,
      center_dose = as.numeric(input$center_dose)
    )
  })

  # Save the settings with each generated series so exports cannot use stale results.
  dose_results <- eventReactive(input$run_doses, {
    dat <- dose_filtered_data()
    settings <- dose_settings()
    status <- dose_input_status(
      dat, input$n_doses, input$spacing, settings$center_dose,
      settings$central_tendency, settings$custom_value
    )
    
    if (!isTRUE(status$valid)) {
      return(list(
        ok = FALSE,
        message = paste(status$messages, collapse = " "),
        result = NULL,
        warnings = character(),
        settings = settings
      ))
    }
    
    warnings <- character()
    
    res <- tryCatch(
      withCallingHandlers(
        DrugPollutR::dose_select_from_data(
          data             = dat,
          variable         = "value",
          central_tendency = input$central,
          spacing_factor   = input$spacing,
          n_doses          = input$n_doses,
          center_dose      = settings$center_dose,
          custom_value     = settings$custom_value
        ),
        warning = function(w) {
          if (!conditionMessage(w) %in% status$messages) {
            warnings <<- c(warnings, conditionMessage(w))
          }
          invokeRestart("muffleWarning")
        }
      ),
      error = function(e) e
    )
    
    if (inherits(res, "error")) {
      return(list(
        ok = FALSE,
        message = conditionMessage(res),
        result = NULL,
        warnings = warnings,
        settings = settings
      ))
    }
    
    list(
      ok = TRUE,
      message = NULL,
      result = res,
      warnings = warnings,
      settings = settings,
      n_observations = nrow(dat),
      observed_min = min(dat$value),
      observed_max = max(dat$value)
    )
  })

  current_dose_results <- reactive({
    req(nrow(dose_filtered_data()) > 0)
    res <- dose_results()
    req(res)
    validate(need(
      identical(res$settings, dose_settings()),
      "Settings changed. Select Generate doses to update the results."
    ))
    validate(need(isTRUE(res$ok), res$message))
    res
  })

  output$dose_result_note <- renderUI({
    dat <- tryCatch(
      dose_filtered_data(),
      shiny.silent.error = function(e) NULL
    )
    if (is.null(dat)) {
      return(div(class = "alert alert-info", "Search for compounds in ChemicalExploreR, then choose a result here."))
    }
    res <- dose_results()
    req(res)
    if (!identical(res$settings, dose_settings())) {
      return(div(class = "alert alert-info", "Settings changed. Select Generate doses to update the results."))
    }
    if (!isTRUE(res$ok)) {
      return(div(class = "alert alert-danger", res$message))
    }
    stats <- res$result$summary
    outside <- sum(res$result$doses$relative_observed %in% c("below", "above"))
    center_value <- res$result$doses$value[res$settings$center_dose]
    tolerance <- sqrt(.Machine$double.eps)
    center_outside <- center_value < res$observed_min * (1 - tolerance) ||
      center_value > res$observed_max * (1 + tolerance)
    outside <- outside + as.integer(center_outside)
    div(
      class = paste("alert", if (outside > 0) "alert-warning" else "alert-success"),
      tags$p(paste0(
        res$settings$compound, " | ", res$settings$matrix, " | ",
        res$n_observations, " positive observations. Observed range: ",
        format(res$observed_min, digits = 6), " to ", format(res$observed_max, digits = 6), " µg/L."
      )),
      tags$p(paste0(
        "D", res$settings$center_dose, " was set as ", res$settings$central_tendency,
        " (", format(center_value, digits = 6), " µg/L). The series spans ",
        round(stats$percent_distribution_covered, 1), "% of the environmental occurrence observations."
      )),
      if (outside > 0) {
        tags$strong(paste0(
          outside,
          if (outside == 1) " dose falls" else " doses fall",
          " outside the observed range.",
          if (center_outside) {
            " The custom center dose remains labelled 'center' in the table and download."
          } else {
            " Outside doses are flagged below and in the download."
          }
        ))
      } else {
        "All candidate doses are within the observed range."
      }
    )
  })

  output$dose_table <- renderDT({
    res <- current_dose_results()
    display <- res$result$doses
    names(display) <- c("Dose", "Concentration (µg/L)", "Relative to observed")
    table <- datatable(display, options = list(dom = "t"), rownames = FALSE)
    table <- formatSignif(table, columns = 2, digits = 6)
    formatStyle(
      table,
      "Relative to observed",
      target = "row",
      backgroundColor = styleEqual(
        c("below", "within", "center", "above"),
        c("#fff3cd", "white", "#dbeafe", "#fff3cd")
      )
    )
  })

  output$dose_summary_table <- renderDT({
    stats <- current_dose_results()$result$summary
    display <- data.frame(
      Measure = c(
        "Distribution covered (%)",
        "Observations within dose range",
        "Observations above dose range",
        "Observations below dose range",
        "Lowest dose minus observed minimum (µg/L)",
        "Highest dose minus observed maximum (µg/L)"
      ),
      Value = vapply(stats, function(x) format(x, digits = 6, trim = TRUE), character(1))
    )
    datatable(display, options = list(dom = "t", ordering = FALSE), rownames = FALSE)
  })

  output$dose_plot <- renderPlot({
    res <- current_dose_results()
    print(patchwork::wrap_plots(res$result$plot$raw, res$result$plot$log))
  })
  
  # Downloads - current selected result
  output$download_filtered <- downloadHandler(
    filename = function() {
      paste0(
        "filtered_data_",
        safe_name(input$active_result),
        "_",
        Sys.Date(),
        ".csv"
      )
    },
    content = function(file) {
      dat <- filtered_data()
      req(nrow(dat) > 0)
      write_export_with_citation(dat, file)
    }
  )
  
  output$download_summary <- downloadHandler(
    filename = function() {
      paste0(
        "summary_statistics_",
        safe_name(input$active_result),
        "_",
        Sys.Date(),
        ".csv"
      )
    },
    content = function(file) {
      stats <- summary_stats()
      req(nrow(stats) > 0)
      write_export_with_citation(stats, file)
    }
  )
  
  output$download_doses <- downloadHandler(
    filename = function() {
      paste0(
        "dose_table_",
        safe_name(current_dose_results()$settings$compound),
        "_",
        Sys.Date(),
        ".csv"
      )
    },
    content = function(file) {
      res <- current_dose_results()
      stats <- res$result$summary
      dat <- as.data.table(res$result$doses)
      dat[, `:=`(
        selected_result = res$settings$compound,
        matrix = res$settings$matrix,
        group_related = res$settings$group_related,
        central_tendency = res$settings$central_tendency,
        custom_value = if (is.null(res$settings$custom_value)) NA_real_ else res$settings$custom_value,
        center_dose = res$settings$center_dose,
        center_value = value[relative_observed == "center"],
        number_of_doses = res$settings$n_doses,
        spacing_factor = res$settings$spacing_factor,
        observed_min = res$observed_min,
        observed_max = res$observed_max,
        n_observations = res$n_observations,
        percent_distribution_covered = stats$percent_distribution_covered,
        observations_within_range = stats$observations_within_range,
        observations_above_range = stats$observations_above_range,
        observations_below_range = stats$observations_below_range,
        lowest_difference = stats$lowest_difference,
        highest_difference = stats$highest_difference,
        unit = "µg/L"
      )]
      write_export_with_citation(dat, file)
    }
  )
  
  output$download_dose_summary <- downloadHandler(
    filename = function() {
      paste0("dose_summary_", safe_name(current_dose_results()$settings$compound), "_", Sys.Date(), ".csv")
    },
    content = function(file) {
      write_export_with_citation(current_dose_results()$result$summary, file)
    }
  )

  dose_plot_download <- function(axis, file_type) {
    downloadHandler(
      filename = function() {
        settings <- current_dose_results()$settings
        paste0(
          "dose_plot_", safe_name(settings$compound), "_",
          safe_name(settings$matrix), "_", axis, "_", Sys.Date(), ".", file_type
        )
      },
      content = function(file) {
        res <- current_dose_results()
        ggplot2::ggsave(
          filename = file,
          plot = res$result$plot[[axis]],
          device = file_type,
          width = 210,
          height = 148,
          units = "mm",
          dpi = 300,
          bg = "white"
        )
      },
      contentType = if (file_type == "pdf") "application/pdf" else "image/png"
    )
  }

  output$download_dose_plot_raw_pdf <- dose_plot_download("raw", "pdf")
  output$download_dose_plot_raw_png <- dose_plot_download("raw", "png")
  output$download_dose_plot_log_pdf <- dose_plot_download("log", "pdf")
  output$download_dose_plot_log_png <- dose_plot_download("log", "png")

  # Downloads - all matched results
  output$download_all_summary <- downloadHandler(
    filename = function() {
      paste0(
        "all_search_summaries_",
        safe_name(input$search_type),
        "_",
        Sys.Date(),
        ".csv"
      )
    },
    content = function(file) {
      dat <- all_summary_stats()
      req(nrow(dat) > 0)
      write_export_with_citation(dat, file)
    }
  )
  
  output$download_all_filtered <- downloadHandler(
    filename = function() {
      paste0(
        "all_filtered_search_data_",
        safe_name(input$search_type),
        "_",
        Sys.Date(),
        ".csv"
      )
    },
    content = function(file) {
      dat <- all_filtered_data()
      req(nrow(dat) > 0)
      
      export_cols <- c(
        "compound_name",
        "compound_cas",
        "compound_cid",
        "parent_compound",
        "reference",
        "matrix_group",
        "value"
      )
      export_cols <- export_cols[export_cols %in% names(dat)]
      
      write_export_with_citation(dat[, ..export_cols], file)
    }
  )
}

shinyApp(ui, server)
