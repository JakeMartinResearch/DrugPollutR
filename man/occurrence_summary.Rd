\name{occurrence_summary}
\alias{occurrence_summary}
\title{Summarize bundled DrugPollutR occurrence records}
\usage{
occurrence_summary(Name = NULL, CAS = NULL, CID = NULL,
  matrix = c("Combined", "surfacewater", "effluent"),
  group_parents = TRUE, positive_only = TRUE)
}
\arguments{
\item{Name}{Optional compound name or vector of compound names.}
\item{CAS}{Optional CAS number or vector of CAS numbers.}
\item{CID}{Optional PubChem CID or vector of CIDs.}
\item{matrix}{Matrix filter: \code{"Combined"}, \code{"surfacewater"}, or \code{"effluent"}.}
\item{group_parents}{Whether to summarize by matched parent compound.}
\item{positive_only}{Whether to keep only positive concentration values.}
}
\description{
Returns the same descriptive statistics used by the Shiny app for selected
occurrence records.
}
\value{
A data.table of summary statistics.
}
