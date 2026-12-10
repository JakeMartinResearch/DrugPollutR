\name{select_doses}
\alias{select_doses}
\title{Select candidate ecotoxicology doses from occurrence data}
\usage{
select_doses(data, variable, central_tendency = "median",
  min_spacing = 3.2, max_doses = 5, LOQ = 0.1,
  limit_to_observed = FALSE)
}
\arguments{
\item{data}{A data frame containing concentration values.}
\item{variable}{Name of the numeric concentration column.}
\item{central_tendency}{One of \code{"median"}, \code{"mean"}, or \code{"mode"}.}
\item{min_spacing}{Multiplicative spacing factor between candidate doses.}
\item{max_doses}{Number of candidate doses to return.}
\item{LOQ}{Lower quantification threshold used to stop descending dose generation.}
\item{limit_to_observed}{Whether to constrain generated doses to the observed data range.}
}
\description{
Generates a candidate dose series anchored to a selected central tendency of
positive concentration values and spaced multiplicatively above and below that
center.
}
\value{
A list with dose table, summary table, and ggplot object.
}
