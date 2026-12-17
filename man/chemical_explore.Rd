\name{chemical_explore}
\alias{chemical_explore}
\title{Return bundled DrugPollutR occurrence records}
\usage{
chemical_explore(name = NULL, CAS = NULL, CID = NULL,
  matrix = c("combined", "surfacewater", "effluent"),
  group_related = TRUE, positive_only = TRUE, show_access_names = TRUE,
  show_citation = TRUE)
}
\arguments{
\item{name}{Optional compound name or vector of compound names.}
\item{CAS}{Optional CAS number or vector of CAS numbers.}
\item{CID}{Optional PubChem CID or vector of CIDs.}
\item{matrix}{Matrix filter: \code{"combined"}, \code{"surfacewater"}, or \code{"effluent"}.}
\item{group_related}{Whether to return all records sharing the matched parent compound.}
\item{positive_only}{Whether to keep only positive concentration values.}
\item{show_access_names}{Whether to print the original-name to access-name mapping
and example access expressions. At most ten groups are shown in the message;
the full mapping is available from the returned table.}
\item{show_citation}{Whether to print the package version, database provenance
and source-citation reminder after the call.}
}
\description{
Returns the full bundled occurrence table, or a filtered table for specific
compounds selected by name, CAS number, or PubChem CID.
}
\value{
A data.table of occurrence records with an additional \code{access_name} column.
Original compound names and identifiers are retained. Access names use lowercase
ASCII letters, digits and underscores, and always start with \code{compound_}.
Collisions receive unique suffixes, assigned using the complete
bundled compound-name mapping so that searching a subset does not change the keys.
They identify mapped parents with \code{group_related = TRUE} and recorded
compound forms otherwise.

For a saved object \code{result}, use
\code{result[result$access_name == "compound_tributyl_phosphate", ]} to select a group.
Searches continue to use original names or CAS/CID identifiers, rather than the
access names. Set \code{show_access_names = FALSE} to suppress the mapping message.
Set \code{show_citation = FALSE} to suppress the separate data-source message.
}
