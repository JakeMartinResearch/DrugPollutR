\name{compound_key}
\alias{compound_key}
\title{Return the DrugPollutR compound search key}
\usage{
compound_key(Name = NULL, CAS = NULL, CID = NULL)
}
\arguments{
\item{Name}{Optional compound name or vector of compound names.}
\item{CAS}{Optional CAS number or vector of CAS numbers.}
\item{CID}{Optional PubChem CID or vector of CIDs.}
}
\description{
Returns the bundled compound key used by the Shiny app, optionally filtered by
compound name, CAS number, or PubChem CID.
}
\value{
A data.table with compound identifiers and parent-compound mappings.
}
