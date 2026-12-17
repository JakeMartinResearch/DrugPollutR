\name{dose_select_from_data}
\alias{dose_select_from_data}
\title{Select candidate ecotoxicology doses from your own concentration data}
\usage{
dose_select_from_data(data, variable, central_tendency = "median",
  spacing_factor = 3.2, n_doses = 5, center_dose = 1, custom_value = NULL)
}
\arguments{
\item{data}{A data frame, tibble or data.table containing individual concentration
observations. The package's database structure is not required.}
\item{variable}{Name of the numeric concentration column, supplied as a quoted
string. The column can have any name. Other columns are not used.}
\item{central_tendency}{One of \code{"median"}, \code{"mean"}, \code{"mode"}, or \code{"custom"}.
The mode is estimated from a kernel density over the observed range.}
\item{custom_value}{A single finite positive concentration in the same units as
the selected concentration column, required when \code{central_tendency = "custom"}.
Ignored for other central tendencies.}
\item{spacing_factor}{Finite multiplicative spacing factor greater than one.}
\item{n_doses}{Number of candidate doses to return: a finite integer of at least three.}
\item{center_dose}{Dose position occupied by the selected central tendency or custom value: an
integer from one to \code{n_doses}. The default is \code{1}, placing the
selected statistic or custom value at the lowest dose. Positions run from the lowest to the highest dose.}
}
\description{
Generates a fixed geometric dose series from positive concentration values,
with the selected central tendency at the requested dose position.
}
\details{
All retained rows in the selected column contribute to one dose series. Filter
the table first when it contains multiple compounds, matrices or other groups
that should be analysed separately. This function does not use the database-search
arguments \code{name}, \code{CAS}, \code{CID}, \code{matrix} or \code{group_related}.
The dose-design arguments and defaults are the same as in \code{\link{dose_select}}.

Only positive, finite concentration values are used. At least three observations
and two distinct values are required. With 3--10 retained observations, a warning
is issued that dose selection may be unstable; the candidate series is still
returned. These checks do not establish that the data represent environmental
exposure.

For positions \code{i = 1, ..., n_doses}, concentrations are
\code{center * spacing_factor^(i - center_dose)}, where \code{center} is the
selected statistic or \code{custom_value}. A missing or invalid custom value
produces a warning and returns \code{NULL} without generating doses.
By default, the selected value occupies D1 and all subsequent
doses are higher.

There is no automatic lower concentration cutoff. All requested doses are
returned, including candidates outside the observed range. Their range status
is reported in the dose table and plots. Doses are not clipped, and the number,
spacing and central position are preserved. Endpoint comparisons allow a small
relative floating-point tolerance.
}
\value{
\code{NULL} if the custom value is missing or invalid; otherwise a list containing \code{doses}, \code{summary}, and \code{plot}.
The \code{plot} component is a named list with \code{raw} and \code{log} ggplot
objects, generated automatically for a linear and log10 concentration axis,
respectively. Access them using \code{result$plot$raw} or \code{result$plot$log}
to print, customise or save each plot independently.
The dose table contains \code{dose}, \code{value}, and \code{relative_observed}:
\code{"below"}, \code{"within"}, or \code{"above"} the observed range.
The anchor dose is labelled \code{"center"}, taking precedence over the observed-range labels, even for a custom value outside the observed range.
The summary contains \code{percent_distribution_covered} on a 0--100 scale;
\code{observations_within_range}, \code{observations_above_range}, and
\code{observations_below_range}, counting retained observations relative to the
candidate dose range; and \code{lowest_difference} and \code{highest_difference},
calculated as the lowest or highest dose minus the corresponding observed
minimum or maximum. Counts include endpoints within numerical tolerance and
sum to the number of retained observations. Summary calculations retain full
precision. Both plots compare the requested series with the observed distribution
and include the central statistic or custom value and observed range in their captions.
Concentrations and boundary differences retain the input units.
}
\seealso{\code{\link{dose_select}} for dose selection from the bundled database.}
\examples{
my_data <- data.frame(
  concentration_ug_l = c(
    0.002, 0.004, 0.006, 0.008, 0.01, 0.02,
    0.04, 0.06, 0.08, 0.1, 0.2, 0.4
  )
)
result <- dose_select_from_data(
  data = my_data,
  variable = "concentration_ug_l",
  center_dose = 3
)
result$doses
result$summary
raw_plot <- result$plot$raw
log_plot <- result$plot$log
}
