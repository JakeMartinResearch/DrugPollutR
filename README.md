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
- **DoseSelectR:** choose a central tendency, number of concentrations and spacing factor; generate and download a candidate series.

## Use the functions

The same data and dose-selection tools can be used directly in R:

```r
library(DrugPollutR)

fluoxetine <- occurrence_data(
  Name = "fluoxetine",
  matrix = "surfacewater"
)

occurrence_summary(Name = "fluoxetine", matrix = "surfacewater")

result <- occurrence_doses(
  Name = "fluoxetine",
  matrix = "surfacewater",
  central_tendency = "median",
  max_doses = 5,
  min_spacing = 3.2
)

result$doses
result$plot
```

| Function | Purpose |
| --- | --- |
| `run_app()` | Launch the Shiny app. |
| `compound_key()` | Look up compound names and identifiers. |
| `occurrence_data()` | Return all bundled records or filter by compound and matrix. |
| `occurrence_summary()` | Summarise occurrence concentrations. |
| `occurrence_doses()` | Generate a candidate series from bundled occurrence data. |
| `select_doses(data, variable)` | Generate a candidate series from your own concentration data. |

Searches match exact compound names or identifiers. Related forms are grouped by parent compound by default; set `group_parents = FALSE` to keep them separate. Bundled concentrations are expressed in µg/L.

Summaries and dose selection use positive detections. Dose selection requires at least three positive values and two distinct values. Candidate concentrations can extend beyond the observed range; set `limit_to_observed = TRUE` to constrain them. Researchers should choose concentrations appropriate to their experimental aims, including higher exposures or positive controls where justified.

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
