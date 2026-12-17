# DrugPollutR 1.0.1

Adds `central_tendency = "custom"` and `custom_value` to `dose_select()`,
`dose_select_from_data()`, and the Shiny application. Missing or invalid custom
values produce a warning and no dose series.

# DrugPollutR 1.0.0

First stable release of the ChemicalExploreR and DoseSelectR workflows.

## Public interface

- Search occurrence records with `chemical_explore()` and summarize them with
  `chemical_explore_summary()`.
- Generate candidate dose series with `dose_select()`, or use supplied data with
  `dose_select_from_data()`.
- Dose settings use `n_doses`, `spacing_factor`, and `center_dose`. These replace
  earlier development names; scripts using the old names need updating.
- Multiple-compound outputs provide an `access_names` mapping and predictable
  names such as `compound_fluoxetine`.

## Dose selection and application

- Default settings are the median, five doses, a spacing factor of 3.2, and the
  central tendency assigned to D1.
- Set `central_tendency = "custom"` and supply `custom_value` to anchor the
  series at your own concentration in both dose-selection functions and the
  Shiny app. Missing or invalid custom values produce a warning and no doses.
- Requested candidates outside the observed range are retained and flagged.
- Raw- and log-scale plots show the occurrence distribution and dose candidates,
  with improved label placement and explanatory captions.
- The Shiny application provides separate raw- and log-scale PDF and PNG
  downloads, as well as CSV data, summary, and dose-table downloads.
- The app header displays its installed version, and CSV source notes and dose
  plot captions identify the DrugPollutR version used.
- CSV exports retain the source note above the table, use an Excel-compatible
  UTF-8 marker, and write numeric cells as unquoted decimals. Import the table
  into R with `read.csv(file, skip = 2, fileEncoding = "UTF-8-BOM")`.
- Occurrence and dose functions print the database provenance and source-citation
  reminder once per call; use `show_citation = FALSE` to suppress this message.
- Submitting an empty or unmatched compound search clears previous results and
  prevents their dose tables and plots from being downloaded.
- The bundled occurrence data are retained from the existing processed snapshot.
