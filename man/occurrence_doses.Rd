\name{occurrence_doses}
\alias{occurrence_doses}
\title{Generate doses from bundled occurrence records}
\usage{
occurrence_doses(name = NULL, CAS = NULL, CID = NULL,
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
Filters the bundled occurrence records and passes them to \code{select_doses()}.
}
\details{
Requires at least three positive, finite observations and two distinct values.
With 3--10 retained observations, a warning is issued that dose selection may be
unstable, but the candidate series is still returned.

Returns a fixed geometric series with no automatic lower concentration cutoff.
For each dose position \code{i}, the concentration is
\code{center * spacing_factor^(i - center_dose)}. See \code{\link{select_doses}}
for the range labels and returned fields. Bundled concentrations are in micrograms
per litre.
}
\value{
A list containing a dose table with \code{dose}, \code{value}, and
\code{relative_observed}; a summary with \code{percent_distribution_covered},
\code{observations_within_range}, \code{observations_above_range},
\code{observations_below_range}, \code{lowest_difference}, and
\code{highest_difference}; and a plot. See \code{\link{select_doses}} for exact
definitions. Candidates outside the observed range are retained and flagged.
}
