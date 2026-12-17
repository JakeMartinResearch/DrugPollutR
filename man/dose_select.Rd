\name{dose_select}
\alias{dose_select}
\title{Generate doses from bundled occurrence records}
\usage{
dose_select(name = NULL, CAS = NULL, CID = NULL,
  matrix = c("combined", "surfacewater", "effluent"),
  group_related = TRUE, central_tendency = "median",
  spacing_factor = 3.2, n_doses = 5, center_dose = 1,
  show_access_names = TRUE, show_citation = TRUE, custom_value = NULL)
}
\arguments{
\item{name}{Optional compound name or vector of compound names.}
\item{CAS}{Optional CAS number or vector of CAS numbers.}
\item{CID}{Optional PubChem CID or vector of CIDs.}
\item{matrix}{Matrix filter: \code{"combined"}, \code{"surfacewater"}, or \code{"effluent"}.}
\item{group_related}{Whether to pool records using the supplied parent-compound mapping. This includes salts, synonyms, esters and some conjugates and transformation products; it is not restricted to salts.}
\item{central_tendency}{One of \code{"median"}, \code{"mean"}, \code{"mode"}, or \code{"custom"}.}
\item{spacing_factor}{Finite multiplicative spacing factor greater than one.}
\item{n_doses}{Number of candidate doses to return: a finite integer of at least three.}
\item{center_dose}{Dose position occupied by the selected central tendency or custom value: an
integer from one to \code{n_doses}. The default is \code{1}, placing the
selected statistic or custom value at the lowest dose. Positions run from the lowest to the highest dose.}
\item{custom_value}{A single finite positive concentration in micrograms per litre,
required when \code{central_tendency = "custom"}. Ignored for other central tendencies.
The same value is used for each matched compound group.}
\item{show_access_names}{Whether to print the original-name to access-name mapping
and example result access paths. At most ten groups are shown; the full mapping
is returned in \code{result$access_names}.}
\item{show_citation}{Whether to print the package version, database provenance
and source-citation reminder after the call.}
}
\description{
Filters the bundled occurrence records and passes each compound group separately
to \code{dose_select_from_data()}.
}
\details{
Each compound group requires at least three positive, finite observations and
two distinct values.
With 3--10 retained observations, a warning is issued that dose selection may be
unstable, but the candidate series is still returned.

Returns a fixed geometric series with no automatic lower concentration cutoff.
For each dose position \code{i}, the concentration is
\code{center * spacing_factor^(i - center_dose)}. See \code{\link{dose_select_from_data}}
for the range labels and returned fields. Bundled concentrations are in micrograms
per litre.
With \code{central_tendency = "custom"}, \code{custom_value} is used as the center.
A missing or invalid custom value produces a warning and returns \code{NULL}
without generating doses.

With \code{group_related = TRUE}, records are grouped by mapped parent compound,
including related forms in the same dose series. With \code{group_related = FALSE},
each recorded compound form has its own dose series. Different compound groups
are never pooled into one dose series.
}
\value{
\code{NULL} if the custom value is missing or invalid; otherwise a list with components \code{doses}, \code{summary}, \code{plot}, and
\code{access_names}. The \code{access_names} data frame maps original compound
group names in \code{compound_name} to safe keys in \code{access_name}.
For one matched compound group, the first three components contain a dose table with \code{dose}, \code{value}, and
\code{relative_observed}; a summary with \code{percent_distribution_covered},
\code{observations_within_range}, \code{observations_above_range},
\code{observations_below_range}, \code{lowest_difference}, and
\code{highest_difference}; and a named list of \code{raw} and \code{log} ggplot
objects. Both plots are generated automatically. Use \code{result$plot$raw}
or \code{result$plot$log} to print, customise or save either plot independently.
See \code{\link{dose_select_from_data}} for exact
definitions. Candidates outside the observed range are retained and flagged.

For multiple matched compound groups, \code{doses}, \code{summary}, and
\code{plot} are named lists. For example,
\code{result$doses$compound_fluoxetine}, \code{result$summary$compound_fluoxetine}, and
\code{result$plot$compound_fluoxetine$raw} or \code{result$plot$compound_fluoxetine$log} access the
corresponding fluoxetine outputs.
List keys always start with \code{compound_} and use lowercase ASCII letters,
digits and underscores. Collisions receive unique
suffixes based on the complete bundled name mapping, so keys remain the same
across search subsets. Keys are derived from mapped parent-compound names when
\code{group_related = TRUE} and recorded compound names otherwise, including
CAS/CID searches. Original names remain in \code{result$access_names}.
For example, \code{"tributyl phosphate"} is accessed using
\code{result$doses$compound_tributyl_phosphate} or
\code{result$plot$compound_tributyl_phosphate$raw} when multiple groups are returned.
Multiple search terms that resolve to a single group retain the single-group format.
For one group, omit the compound key and use \code{result$doses},
\code{result$summary}, \code{result$plot$raw}, or \code{result$plot$log}.
Set \code{show_access_names = FALSE} to suppress the mapping message.
Set \code{show_citation = FALSE} to suppress the separate data-source message.
}
\seealso{\code{\link{dose_select_from_data}} for dose selection from your own data.}
\examples{
result <- dose_select(
  name = c("fluoxetine", "sertraline"),
  center_dose = 3
)
result$doses$compound_fluoxetine
result$doses$compound_sertraline
result$summary$compound_fluoxetine
result$access_names
raw_plot <- result$plot$compound_fluoxetine$raw
log_plot <- result$plot$compound_fluoxetine$log

custom_result <- dose_select(
  name = "fluoxetine",
  central_tendency = "custom",
  custom_value = 0.005
)
custom_result$doses
}
