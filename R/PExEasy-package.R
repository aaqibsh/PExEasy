#' PExEasy: point-and-click cohort models for health technology assessment
#'
#' PEx Easy builds, checks and analyzes Markov cohort models and partitioned
#' survival models, in a browser app ([run_pexeasy()]) or with R functions
#' (start with [pex_example()], [pex_run()] and the article *PEx Easy*).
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
#' numbers than WARDEN's. `system.file("COPYRIGHTS", package = "PExEasy")`
#' lists the files that come from WARDEN and the methods PEx Easy
#' reimplements from other work, and `citation("PExEasy")` cites both
#' packages.
"_PACKAGE"

## usethis namespace: start
#' @useDynLib PExEasy, .registration = TRUE
#' @importFrom Rcpp evalCpp
## usethis namespace: end
NULL

.onUnload <- function(libpath) {
  library.dynam.unload("PExEasy", libpath)
}
