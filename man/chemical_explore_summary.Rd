\name{chemical_explore_summary}
\alias{chemical_explore_summary}
\title{Summarize bundled DrugPollutR occurrence records}
\usage{
chemical_explore_summary(name = NULL, CAS = NULL, CID = NULL,
  matrix = c("combined", "surfacewater", "effluent"),
  group_related = TRUE, positive_only = TRUE, show_access_names = TRUE,
  show_citation = TRUE)
}
\arguments{
\item{name}{Optional compound name or vector of compound names.}
\item{CAS}{Optional CAS number or vector of CAS numbers.}
\item{CID}{Optional PubChem CID or vector of CIDs.}
\item{matrix}{Matrix filter: \code{"combined"}, \code{"surfacewater"}, or \code{"effluent"}.}
\item{group_related}{Whether to summarize records using the supplied parent-compound mapping, including salts, synonyms, esters and some conjugates and transformation products.}
\item{positive_only}{Whether to keep only positive concentration values.}
\item{show_access_names}{Whether to print the compound access-name mapping and
example access expressions. At most ten groups are shown in the message.}
\item{show_citation}{Whether to print the package version, database provenance
and source-citation reminder after the call.}
}
\description{
Returns the same descriptive statistics used by the Shiny app for selected
occurrence records.
}
\value{
A data.table with uniquely named \code{compound_name}, \code{compound_cas}, and
\code{parent_compound} columns, observation count \code{N}, and \code{Mean},
\code{Median}, \code{Min}, \code{Max}, \code{SD}, \code{Q05}, and \code{Q95}.
Concentration statistics are rounded to four decimal places (0.0001 micrograms
per litre). \code{Q05} and \code{Q95} are empirical percentiles, not confidence
limits. The grouping column is placed first without duplicating it. An additional
\code{access_name} column contains the same safe compound keys as
\code{\link{chemical_explore}} and \code{\link{dose_select}}. Original compound
names are retained. Set \code{show_access_names = FALSE} to suppress the mapping
message.
Set \code{show_citation = FALSE} to suppress the separate data-source message.
}
