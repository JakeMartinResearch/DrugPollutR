\name{dose_select}
\alias{dose_select}
\title{Generate doses from bundled occurrence records}
\usage{
dose_select(name = NULL, CAS = NULL, CID = NULL,
  matrix = c("combined", "surfacewater", "effluent"),
  group_related = TRUE, central_tendency = "median",
  spacing_factor = 3.2, n_doses = 5, center_dose = 1)
}
\arguments{
\item{name}{Optional compound name or vector of compound names.}
\item{CAS}{Optional CAS number or vector of CAS numbers.}
\item{CID}{Optional PubChem CID or vector of CIDs.}
\item{matrix}{Matrix filter: \code{"combined"}, \code{"surfacewater"}, or \code{"effluent"}.}
\item{group_related}{Whether to pool records using the supplied parent-compound mapping. This includes salts, synonyms, esters and some conjugates and transformation products; it is not restricted to salts.}
\item{central_tendency}{One of \code{"median"}, \code{"mean"}, or \code{"mode"}.}
\item{spacing_factor}{Finite multiplicative spacing factor greater than one.}
\item{n_doses}{Number of candidate doses to return: a finite integer of at least three.}
\item{center_dose}{Dose position occupied by the selected central tendency: an
integer from one to \code{n_doses}. The default is \code{1}, placing the
selected statistic at the lowest dose. Positions run from the lowest to the highest dose.}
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

With \code{group_related = TRUE}, records are grouped by mapped parent compound,
including related forms in the same dose series. With \code{group_related = FALSE},
each recorded compound form has its own dose series. Different compound groups
are never pooled into one dose series.
}
\value{
A list with components \code{doses}, \code{summary}, and \code{plot}.
For one matched compound group, these contain a dose table with \code{dose}, \code{value}, and
\code{relative_observed}; a summary with \code{percent_distribution_covered},
\code{observations_within_range}, \code{observations_above_range},
\code{observations_below_range}, \code{lowest_difference}, and
\code{highest_difference}; and a plot. See \code{\link{dose_select_from_data}} for exact
definitions. Candidates outside the observed range are retained and flagged.

For multiple matched compound groups, each component is a named list. For example,
\code{result$doses$fluoxetine}, \code{result$summary$fluoxetine}, and
\code{result$plot$fluoxetine} access the corresponding fluoxetine outputs.
List names are mapped parent-compound names when \code{group_related = TRUE},
and recorded compound names otherwise, including searches by CAS or CID.
For names containing spaces or punctuation, use \code{result$doses[["compound name"]]}.
Multiple search terms that resolve to a single group retain the single-group format.
}
\seealso{\code{\link{dose_select_from_data}} for dose selection from your own data.}
\examples{
result <- dose_select(
  name = c("fluoxetine", "sertraline"),
  center_dose = 3
)
result$doses$fluoxetine
result$doses$sertraline
result$summary$fluoxetine
}
