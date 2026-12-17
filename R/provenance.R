drugpollutr_generated_with <- function() {
  paste0("Generated with DrugPollutR v", utils::packageVersion("DrugPollutR"), ".")
}

data_source_note <- function() {
  paste(
    "This database was compiled for Martin et al. (2025), Environ. Sci. Technol. Lett.",
    "2025, 12(10), 1308-1313 (https://doi.org/10.1021/acs.estlett.5c00665).",
    "It is based on a filtered synthesis of three publicly available datasets:",
    "(1) the NORMAN EMPODAT database for chemical occurrence (accessed 18/03/2025),",
    "(2) the Umweltbundesamt Pharmaceuticals in the Environment database",
    "(PHARMS-UBA; accessed 19/12/2024), and (3) Wilkinson et al. (2022),",
    "Pharmaceutical Pollution of the World's Rivers database.",
    "Data were restricted to entries reported in mass per volume of water",
    "(e.g., \u00b5g/L) and relevant to surface water and wastewater matrices",
    "(for details of the filtering process, please refer to Martin et al. (2025)).",
    "Users of these data should cite the original sources: NORMAN EMPODAT,",
    "PHARMS-UBA, and Wilkinson et al. (2022), in conjunction with Martin et al. (2025)",
    "https://doi.org/10.1021/acs.estlett.5c00665"
  )
}

report_data_sources <- function() {
  message(
    drugpollutr_generated_with(), "\n\n",
    paste(strwrap(data_source_note(), width = 80), collapse = "\n")
  )
}
