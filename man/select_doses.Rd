\name{select_doses}
\alias{select_doses}
\title{Select candidate ecotoxicology doses from occurrence data}
\usage{
select_doses(data, variable, central_tendency = "median",
  spacing_factor = 3.2, n_doses = 5, center_dose = 1)
}
\arguments{
\item{data}{A data frame containing concentration values.}
\item{variable}{Name of the numeric concentration column.}
\item{central_tendency}{One of \code{"median"}, \code{"mean"}, or \code{"mode"}.
The mode is estimated from a kernel density over the observed range.}
\item{spacing_factor}{Finite multiplicative spacing factor greater than one.}
\item{n_doses}{Number of candidate doses to return: a finite integer of at least three.}
\item{center_dose}{Dose position occupied by the selected central tendency: an
integer from one to \code{n_doses}. The default is \code{1}, placing the
selected statistic at the lowest dose. Positions run from the lowest to the highest dose.}
}
\description{
Generates a fixed geometric dose series from positive concentration values,
with the selected central tendency at the requested dose position.
}
\details{
Only positive, finite concentration values are used. At least three observations
and two distinct values are required. With 3--10 retained observations, a warning
is issued that dose selection may be unstable; the candidate series is still
returned. These checks do not establish that the data represent environmental
exposure.

For positions \code{i = 1, ..., n_doses}, concentrations are
\code{center * spacing_factor^(i - center_dose)}, where \code{center} is the
selected statistic. By default, the statistic occupies D1 and all subsequent
doses are higher.

There is no automatic lower concentration cutoff. All requested doses are
returned, including candidates outside the observed range. Their range status
is reported in the dose table and plots. Doses are not clipped, and the number,
spacing and central position are preserved. Endpoint comparisons allow a small
relative floating-point tolerance.
}
\value{
A list containing \code{doses}, \code{summary}, and \code{plot}.
The dose table contains \code{dose}, \code{value}, and \code{relative_observed}:
\code{"below"}, \code{"within"}, or \code{"above"} the observed range.
The anchor dose is labelled \code{"center"}, taking precedence over \code{"within"}.
The summary contains \code{percent_distribution_covered} on a 0--100 scale;
\code{observations_within_range}, \code{observations_above_range}, and
\code{observations_below_range}, counting retained observations relative to the
candidate dose range; and \code{lowest_difference} and \code{highest_difference},
calculated as the lowest or highest dose minus the corresponding observed
minimum or maximum. Counts include endpoints within numerical tolerance and
sum to the number of retained observations. Summary calculations retain full
precision. The plot compares the requested series with the observed distribution.
Concentrations and boundary differences retain the input units.
}
