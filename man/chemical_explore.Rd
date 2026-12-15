\name{chemical_explore}
\alias{chemical_explore}
\title{Return bundled DrugPollutR occurrence records}
\usage{
chemical_explore(name = NULL, CAS = NULL, CID = NULL,
  matrix = c("combined", "surfacewater", "effluent"),
  group_related = TRUE, positive_only = TRUE)
}
\arguments{
\item{name}{Optional compound name or vector of compound names.}
\item{CAS}{Optional CAS number or vector of CAS numbers.}
\item{CID}{Optional PubChem CID or vector of CIDs.}
\item{matrix}{Matrix filter: \code{"combined"}, \code{"surfacewater"}, or \code{"effluent"}.}
\item{group_related}{Whether to return all records sharing the matched parent compound.}
\item{positive_only}{Whether to keep only positive concentration values.}
}
\description{
Returns the full bundled occurrence table, or a filtered table for specific
compounds selected by name, CAS number, or PubChem CID.
}
\value{
A data.table of occurrence records.
}
