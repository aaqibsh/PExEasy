#' PExEasy: point-and-click decision models for health technology assessment
#'
#' PEx Easy builds, checks and analyzes Markov models, partitioned survival
#' models, decision trees and patient-level simulations, in a browser app
#' ([run_pexeasy()]) or with R functions (start with [pex_example()],
#' [pex_run()] and the article *PEx Easy*). The article *About PEx Easy* on
#' the package's website gives its status, how data is handled, where to
#' report problems and its license.
#'
#' @section WARDEN:
#' PExEasy includes the code of the WARDEN package (Workflows for Health
#' Technology Assessments in R using Discrete EveNts), version 2.0.6, by
#' Javier Sanchez Alvarez, with contributions from Gabriel Lemyre and Valerie
#' Aponte Ribero, under the GNU General Public License (version 3 or later):
#' its discrete event simulation engine ([run_sim()]), helpers and datasets.
#' WARDEN's code is unchanged except that its compiled code is registered
#' under PExEasy's name and that each simulated patient draws random numbers
#' from a stream of its own (see [run_sim()]), so simulations give other
#' numbers than WARDEN's, and that a simulation stops with an error when a
#' patient has more than 100,000 events in a strategy.
#' `system.file("COPYRIGHTS", package = "PExEasy")`
#' lists the files that come from WARDEN and the methods PEx Easy
#' reimplements from other work, and `citation("PExEasy")` cites both
#' packages.
"_PACKAGE"

## usethis namespace: start
#' @useDynLib PExEasy, .registration = TRUE
#' @importFrom Rcpp evalCpp
#' @importFrom parallelly availableCores
## usethis namespace: end
NULL

.onUnload <- function(libpath) {
  library.dynam.unload("PExEasy", libpath)
}
