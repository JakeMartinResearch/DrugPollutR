\name{occurrence_doses}
\alias{occurrence_doses}
\title{Generate doses from bundled occurrence records}
\usage{
occurrence_doses(Name = NULL, CAS = NULL, CID = NULL,
  matrix = c("Combined", "surfacewater", "effluent"),
  group_parents = TRUE, central_tendency = "median",
  min_spacing = 3.2, max_doses = 5, LOQ = NULL,
  limit_to_observed = FALSE)
}
\arguments{
\item{Name}{Optional compound name or vector of compound names.}
\item{CAS}{Optional CAS number or vector of CAS numbers.}
\item{CID}{Optional PubChem CID or vector of CIDs.}
\item{matrix}{Matrix filter: \code{"Combined"}, \code{"surfacewater"}, or \code{"effluent"}.}
\item{group_parents}{Whether to use all records sharing the matched parent compound.}
\item{central_tendency}{One of \code{"median"}, \code{"mean"}, or \code{"mode"}.}
\item{min_spacing}{Multiplicative spacing factor between candidate doses.}
\item{max_doses}{Number of candidate doses to return.}
\item{LOQ}{Optional lower quantification threshold. If \code{NULL}, uses the Shiny app default rule.}
\item{limit_to_observed}{Whether to constrain generated doses to the observed data range.}
}
\description{
Filters the bundled occurrence records and passes them to \code{select_doses()}.
}
\value{
A list with dose table, summary table, and ggplot object.
}
