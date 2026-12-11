# DrugPollutR

DrugPollutR is an R package and Shiny app for exploring pharmaceutical occurrence data in surface water and wastewater effluent, and selecting candidate concentration series for ecotoxicology experiments.

[Open the hosted app](https://jakemartinresearch.shinyapps.io/DrugPollutR/)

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
- **DoseSelectR:** choose a central tendency, number of concentrations, spacing factor and the dose position occupied by the selected statistic. Generate and download the candidates, with any concentrations outside the observed range clearly flagged.

## Use the functions

The same data and dose-selection tools can be used directly in R. Search by compound name with `name`, CAS registry number with `CAS`, or PubChem compound identifier with `CID`:

```r
library(DrugPollutR)

# Search by compound name
fluoxetine <- occurrence_data(
  name = "fluoxetine",
  matrix = "surfacewater"
)

# Search by CAS registry number
fluoxetine_by_cas <- occurrence_data(
  CAS = "54910-89-3",
  matrix = "surfacewater"
)

# Search by PubChem compound identifier (CID)
fluoxetine_by_cid <- occurrence_data(
  CID = "3386",
  matrix = "surfacewater"
)

```

The `name`, `CAS` and `CID` arguments also work with `compound_key()`, `occurrence_summary()` and `occurrence_doses()`. Use one identifier argument per search; supplying several requires all filters to match.

```r
occurrence_summary(name = "fluoxetine", matrix = "surfacewater")

result <- occurrence_doses(
  name = "fluoxetine",
  matrix = "surfacewater",
  central_tendency = "median",
  n_doses = 5,
  spacing_factor = 3.2,
  center_dose = 1
)

result$doses
result$summary
result$plot

# Save the existing dose-selection plot in the current working directory
ggplot2::ggsave(
  filename = file.path(getwd(), "dose-selection-plot.pdf"),
  plot = result$plot,
  width = 210,
  height = 297 / 3,
  units = "mm"
)
```

| Function | Purpose |
| --- | --- |
| `run_app()` | Launch the Shiny app. |
| `compound_key()` | Look up compound names and identifiers. |
| `occurrence_data()` | Return all bundled records or filter by compound and matrix. |
| `occurrence_summary()` | Summarise occurrence concentrations. |
| `occurrence_doses()` | Generate a candidate series from bundled occurrence data. |
| `select_doses(data, variable)` | Generate a candidate series from your own concentration data. |

The matrix options are `matrix = "surfacewater"`, `matrix = "effluent"`, and `matrix = "combined"` (the default), which includes both matrices.

Searches match exact compound names or identifiers. `group_related = TRUE` (the default) pools records using the supplied parent-compound mapping; this includes salts, synonyms, esters and some conjugates and transformation products. Set `group_related = FALSE` to keep the recorded compound forms separate. Users should assess whether pooling is appropriate for their purpose. Bundled concentrations are expressed in µg/L. `occurrence_summary()` returns uniquely named columns and rounds concentration statistics to four decimal places (0.0001 µg/L).

Summaries and dose selection use positive detections. Dose selection requires at least three positive, finite values and two distinct values. With 3–10 retained observations, both the app and R functions warn that dose selection may be unstable; the candidate series is still returned. These checks do not establish that a sparse dataset represents environmental exposure. The requested number of concentrations and spacing factor define a fixed geometric series. `center_dose` selects the position of the mean, median or estimated mode: D1 is the lowest concentration and the final dose is the highest. The default is `center_dose = 1`, placing the selected statistic at D1. There is no automatic lower concentration cutoff; the former `LOQ` argument has been removed.

The dose table contains `dose`, `value`, and `relative_observed`. Status is `"below"`, `"within"` or `"above"` the observed range; `"center"` identifies the anchor and takes precedence over `"within"`. All requested concentrations are retained, including those outside the observed range. The existing dose-selection plots are returned in `result$plot`; there is no separate occurrence-plot function.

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

## Data provenance

The package includes a static, processed snapshot derived from the occurrence-data synthesis in [Martin et al. (2025)](https://doi.org/10.1021/acs.estlett.5c00665). It does not query external databases or update automatically.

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
