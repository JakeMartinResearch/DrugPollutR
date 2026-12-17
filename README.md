# DrugPollutR

<p align="center">
  <img src="images/hex.png" alt="DrugPollutR hex logo">
</p>

DrugPollutR is an R package and Shiny app for exploring pharmaceutical occurrence data in surface water and wastewater effluent, and selecting candidate concentration series for ecotoxicology experiments.

[Open the hosted app on Posit Connect Cloud](https://jakemartinresearch-drugpollutr.share.connect.posit.cloud/)

For maintainers, [deployment notes](inst/DEPLOYMENT.md) describe how to update the hosted app after code changes.

## Installation

Requires R 4.2 or later. Install the package and its required dependencies from GitHub:

```r
install.packages("remotes") # Only needed once
remotes::install_github("JakeMartinResearch/DrugPollutR", upgrade = "never")
```

## Launch the app

```r
DrugPollutR::run_app()
```

- **ChemicalExploreR:** search by compound name, CAS number or PubChem CID; filter by matrix; inspect plots and download occurrence records and summaries.
- **DoseSelectR:** choose a central tendency, number of concentrations, spacing factor and the dose position occupied by the selected statistic. Generate and download the candidates, with any concentrations outside the observed range clearly flagged. Download the raw-axis and log-axis plots separately as PDF or PNG.

The app shows its installed version below DrugPollutR. Exported CSV source notes
and dose-plot captions include `Generated with DrugPollutR v1.0.0` (using the
installed version). CSV files retain the full source note in the first row and
a blank second row. They use UTF-8 with a byte-order mark for Excel, and numeric
values are written as unquoted decimals, including small concentrations.
When importing a downloaded table into R, skip the first two rows:

```r
downloaded_data <- read.csv(
  "filtered_data.csv",
  skip = 2,
  fileEncoding = "UTF-8-BOM"
)
```

## Use the functions

The same data and dose-selection tools can be used directly in R. Search by compound name with `name`, CAS registry number with `CAS`, or PubChem compound identifier with `CID`:

```r
library(DrugPollutR)

# Search by compound name
fluoxetine <- chemical_explore(
  name = "fluoxetine",
  matrix = "surfacewater"
)

# Search by CAS registry number
fluoxetine_by_cas <- chemical_explore(
  CAS = "54910-89-3",
  matrix = "surfacewater"
)

# Search by PubChem compound identifier (CID)
fluoxetine_by_cid <- chemical_explore(
  CID = "3386",
  matrix = "surfacewater"
)

```

The `name`, `CAS` and `CID` arguments also work with `compound_key()`, `chemical_explore_summary()` and `dose_select()`. Use one identifier argument per search; supplying several requires all filters to match.

```r
chemical_explore_summary(name = "fluoxetine", matrix = "surfacewater")

result <- dose_select(
  name = "fluoxetine",
  matrix = "surfacewater",
  central_tendency = "median",
  n_doses = 5,
  spacing_factor = 3.2,
  center_dose = 1
)

result$doses
result$summary
result$plot$raw
result$plot$log

# Save each dose-selection plot in the current working directory
ggplot2::ggsave(
  filename = file.path(getwd(), "dose-selection-raw.pdf"),
  plot = result$plot$raw,
  width = 210,
  height = 148,
  units = "mm"
)

ggplot2::ggsave(
  filename = file.path(getwd(), "dose-selection-log.pdf"),
  plot = result$plot$log,
  width = 210,
  height = 148,
  units = "mm"
)
```

Both plots are generated automatically. `result$plot` is a named list: use
`result$plot$raw` for the linear concentration axis or `result$plot$log` for the
log10 concentration axis. Each is an independent ggplot object that can be
printed, customised or saved. To save a PNG, use a `.png` filename and add
`dpi = 300` to `ggsave()`. The app's four figure-download buttons save separate
PDF or 300-dpi PNG files at 210 × 148 mm; filenames identify the compound,
matrix, axis and date.

| Function | Purpose |
| --- | --- |
| `run_app()` | Launch the Shiny app. |
| `compound_key()` | Look up compound names and identifiers. |
| `chemical_explore()` | Return all bundled records or filter by compound and matrix. |
| `chemical_explore_summary()` | Summarise occurrence concentrations. |
| `dose_select()` | Generate a candidate series from bundled occurrence data. |
| `dose_select_from_data(data, variable)` | Generate a candidate series from your own concentration data. |

For multiple compounds, `dose_select()` calculates a separate dose series
for each compound group. Access the saved tables and plots by compound name:

```r
dose_selection <- dose_select(
  name = c("fluoxetine", "sertraline"),
  group_related = TRUE,
  matrix = "combined",
  central_tendency = "median",
  n_doses = 5,
  spacing_factor = 3.2,
  center_dose = 3
)

dose_selection$doses$compound_fluoxetine
dose_selection$doses$compound_sertraline
dose_selection$summary$compound_fluoxetine
dose_selection$plot$compound_fluoxetine$raw
dose_selection$plot$compound_fluoxetine$log
dose_selection$access_names
```

Each of `$doses`, `$summary`, and `$plot` is a named list when multiple compound
groups are returned. Keys are safe access names derived from mapped parents with
`group_related = TRUE`, or recorded compound names with `group_related = FALSE`,
including CAS/CID searches. The original-name to access-name mapping is returned
in `dose_selection$access_names`. Searches that resolve to one compound group
keep the single-compound format shown above. Each group must meet the minimum
data requirements below. Each compound's `$plot` entry contains its own `$raw`
and `$log` plots, for example `dose_selection$plot$compound_sertraline$log`.

### Compound access names

`chemical_explore()`, `chemical_explore_summary()` and `dose_select()` report the
original chemical names, their access names, and example access expressions
after each successful call. Replace `result` in the console examples with the
name of your saved object. For searches returning many compounds, the message
shows the first ten and explains how to retrieve the full mapping. Add
`show_access_names = FALSE` to hide the message.

| Argument | Default | Meaning |
| --- | --- | --- |
| `show_access_names` | `TRUE` | Print the compound access-name mapping and example access expressions. Set to `FALSE` to hide these notes. |
| `show_citation` | `TRUE` | Print the package version, database provenance and citation reminder. Set to `FALSE` to hide this separate message. |

Both arguments are available in `chemical_explore()`,
`chemical_explore_summary()` and `dose_select()`. For example:

```r
fluoxetine <- chemical_explore(
  name = "fluoxetine",
  show_access_names = FALSE
)

result <- dose_select(
  name = "fluoxetine",
  show_access_names = FALSE
)
```

With the default `show_access_names = TRUE`, a `chemical_explore()` call for
fluoxetine prints:

```text
NOTES:
Compound access names (original name -> access_name):
  "fluoxetine" -> compound_fluoxetine
Full mapping: unique(result[, c("parent_compound", "access_name"), with = FALSE])
Example subset: result[result$access_name == "compound_fluoxetine", ]
Replace 'result' with the name of your saved object.
Set show_access_names = FALSE to hide this message.
```

These notes use normal console text rather than the message or warning channel;
their colour follows your console theme. Use `show_citation = FALSE` as well if
you also want to hide the separate provenance and citation message.

All compound access names start with `compound_` and contain lowercase ASCII
letters, digits and underscores. Spaces, punctuation and other characters are
replaced with underscores. Names
that would produce the same key receive unique suffixes. Keys are generated
using the complete bundled name list, so they remain consistent across search
subsets and search order within that data snapshot. Original compound names and
identifiers are retained, and searches still use the original names or CAS/CID
identifiers.

When only one compound group is returned, omit the compound key from the access
path: use `result$doses`, `result$summary`, `result$plot$raw` and `result$plot$log`.
The mapping table still identifies the selected compound. Multiple search terms
that resolve to one parent group also use these direct paths.

```r
special_result <- dose_select(
  name = c("tributyl phosphate", "1,7-dimethylxanthine"),
  group_related = FALSE
)

special_result$access_names
special_result$doses$compound_tributyl_phosphate
special_result$plot$compound_tributyl_phosphate$raw
special_result$plot$compound_1_7_dimethylxanthine$log
```

For `chemical_explore()` and `chemical_explore_summary()`, the result remains a
table, with an additional `access_name` column. Use it to select a group without
having to type punctuation in a chemical name:

```r
special_data <- chemical_explore(
  name = c("tributyl phosphate", "1,7-dimethylxanthine"),
  group_related = FALSE
)

special_data[special_data$access_name == "compound_tributyl_phosphate", ]
```

The matrix options are `matrix = "surfacewater"`, `matrix = "effluent"`, and `matrix = "combined"` (the default), which includes both matrices.

Searches match exact compound names or identifiers. `group_related = TRUE` (the default) pools records using the supplied parent-compound mapping; this includes salts, synonyms, esters and some conjugates and transformation products. Set `group_related = FALSE` to keep the recorded compound forms separate. Users should assess whether pooling is appropriate for their purpose. Bundled concentrations are expressed in µg/L. `chemical_explore_summary()` returns uniquely named columns and rounds concentration statistics to four decimal places (0.0001 µg/L).

Summaries and dose selection use positive detections. Dose selection requires at least three positive, finite values and two distinct values. With 3–10 retained observations, both the app and R functions warn that dose selection may be unstable; the candidate series is still returned. These checks do not establish that a sparse dataset represents environmental exposure. The requested number of concentrations and spacing factor define a fixed geometric series. `center_dose` selects the position of the mean, median, estimated mode or custom value: D1 is the lowest concentration and the final dose is the highest. The default is `center_dose = 1`, placing the selected value at D1. There is no automatic lower concentration cutoff; the former `LOQ` argument has been removed.

The dose table contains `dose`, `value`, and `relative_observed`. Status is `"below"`, `"within"` or `"above"` the observed range; `"center"` identifies the anchor and takes precedence over `"within"`. All requested concentrations are retained, including those outside the observed range. The dose-selection plots are returned in `result$plot$raw` and `result$plot$log`; there is no separate occurrence-plot function.

The dose summary contains:

| Field | Meaning |
| --- | --- |
| `percent_distribution_covered` | Percentage of retained observations inside the candidate dose range, including endpoints, on a 0–100 scale. |
| `observations_within_range` | Number of observations inside the candidate dose range, including endpoints. |
| `observations_above_range` | Number above the highest candidate dose. |
| `observations_below_range` | Number below the lowest candidate dose. |
| `lowest_difference` | Lowest candidate dose minus lowest observed concentration, in µg/L. |
| `highest_difference` | Highest candidate dose minus highest observed concentration, in µg/L. |

The three counts sum to the number of retained observations. Dose and coverage calculations retain full precision, with tolerance for small floating-point differences at endpoints. The app displays and exports these results and preserves the query and design settings with the downloaded dose table.

The public arguments are now `name` and `group_related`, replacing `Name` and `group_parents`. The dose-table fields and dose-summary fields above replace the previous output columns.

The app's downloadable CSV retains the underlying numerical precision. Researchers should choose concentrations appropriate to their experimental aims, including higher exposures or positive controls where justified.

### Select doses from your own concentration data

`dose_select()` searches the bundled occurrence database. Use
`dose_select_from_data()` to apply the same dose-selection method to a table you
supply, such as measurements imported from a CSV file.

Your table does **not** need the package's database structure. It can be a data
frame, tibble or data.table with a numeric concentration column of any name.
Supply the table as `data` and the column name as a quoted string in `variable`.
Compound names, CAS numbers and other metadata columns are optional and are not
used by this function. Supply individual concentration observations rather than
precalculated summary statistics.

For example, this table contains concentrations in µg/L:

```r
my_data <- data.frame(
  concentration_ug_l = c(
    0.002, 0.004, 0.006, 0.008, 0.01, 0.02,
    0.04, 0.06, 0.08, 0.1, 0.2, 0.4
  )
)

my_dose_selection <- dose_select_from_data(
  data = my_data,
  variable = "concentration_ug_l",
  central_tendency = "median",
  n_doses = 5,
  spacing_factor = 3.2,
  center_dose = 3
)

my_dose_selection$doses
my_dose_selection$summary
```

Both dose-selection functions use these design arguments and defaults:

| Argument | Default | Meaning |
| --- | --- | --- |
| `central_tendency` | `"median"` | Anchor for the series: `"median"`, `"mean"`, a kernel-density estimate of the `"mode"`, or `"custom"`. |
| `custom_value` | `NULL` | A single finite positive concentration when `central_tendency = "custom"`; in micrograms per litre for `dose_select()`, or the input concentration units for `dose_select_from_data()`. Ignored for other central tendencies. |
| `n_doses` | `5` | Number of doses; an integer of at least three. |
| `spacing_factor` | `3.2` | Multiplicative factor between adjacent doses; must be finite and greater than one. |
| `center_dose` | `1` | Position of the selected statistic or custom value, from the lowest dose (`1`) to the highest (`n_doses`). The example uses `3`. |

`dose_select_from_data()` reads the selected column, removes missing,
non-finite, zero and negative values, and uses the selected statistic from
the retained observations or the supplied custom value. At least three observations and two distinct values
are required; 3–10 observations produce a sparse-data warning. For dose position
`i`, the concentration is `center * spacing_factor^(i - center_dose)`, where
`center` is the selected statistic or custom value. All requested doses are
retained, including those outside the observed range.

To choose your own concentration, use `central_tendency = "custom"` and
supply `custom_value`:

```r
result <- dose_select(
  name = "fluoxetine",
  matrix = "combined",
  group_related = TRUE,
  central_tendency = "custom",
  n_doses = 5,
  spacing_factor = 3.2,
  center_dose = 1,
  custom_value = 0.005
)
result$doses
```

The custom value occupies `center_dose` and is applied to each matched
compound group. It must use the same units as the occurrence concentrations.
If it is missing, non-numeric, non-finite, zero or negative, the R functions
warn and return `NULL` without generating doses. In the Shiny app, select
**Custom** under **Central tendency** and enter **Custom concentration**.
The app warns and blocks generation until a valid value is entered. Changing
the custom concentration requires generating the results again before export.

The result contains the same `$doses`, `$summary` and `$plot` components as a
single-compound `dose_select()` call, including separate ggplot objects in
`my_dose_selection$plot$raw` and `my_dose_selection$plot$log`.
`dose_select()` additionally returns `$access_names` for its matched compounds;
the external-data function uses only the supplied numeric column and has no
compound-access mapping.
Concentrations and boundary differences
retain the input units: values supplied in ng/L produce doses in ng/L, with no
automatic unit conversion. Keep all input concentrations in the same units.

This function uses all retained rows together to generate one series. It does
not accept the database-search arguments `name`, `CAS`, `CID`, `matrix` or
`group_related`, and does not automatically separate compounds or matrices.
Filter your table to the intended compound and exposure context before calling
it, or call it separately for each group.

## Data provenance

The package includes a static, processed snapshot derived from the occurrence-data synthesis in [Martin et al. (2025)](https://doi.org/10.1021/acs.estlett.5c00665). It does not query external databases or update automatically.

`chemical_explore()`, `chemical_explore_summary()` and `dose_select()` print the
package version, database provenance and source-citation reminder once per call.
Use `show_citation = FALSE` to suppress this message in scripts. This is separate
from `show_access_names = FALSE`, which suppresses the access-name guidance.
`dose_select_from_data()` uses your supplied data and does not print the bundled
database's source note.

The source datasets are:

- **NORMAN EMPODAT**, accessed 18 March 2025.
- **Pharmaceuticals in the Environment (PHARMS-UBA)**, German Environment Agency, accessed 19 December 2024.
- **Wilkinson et al. (2022)**, [Pharmaceutical Pollution of the World's Rivers](https://doi.org/10.1073/pnas.2113947119).

Records were restricted to concentrations reported as mass per volume of water and relevant surface-water or wastewater matrices. See Martin et al. (2025) for the assembly and filtering methods.

The processed occurrence table and compound lookup are bundled as `inst/app/data/env_data.rds` and `inst/app/data/compound_key.rds`.

## Citation

For the software citation, run:

```r
citation("DrugPollutR")
```

When using the compiled occurrence data, also cite the original datasets listed above and:

Martin, J. M., Brand, J. A. and McCallum, E. S. (2025). *Aligning Behavioral Ecotoxicology with Real-World Water Concentrations: Current Minimum Tested Levels for Pharmaceuticals Far Exceed Environmental Reality*. Environmental Science & Technology Letters. [doi:10.1021/acs.estlett.5c00665](https://doi.org/10.1021/acs.estlett.5c00665).
