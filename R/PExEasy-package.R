#' PExEasy: point-and-click decision models for health technology assessment
#'
#' PExEasy builds, checks and analyzes Markov models, partitioned survival
#' models, decision trees and patient-level simulations, in a browser app
#' ([run_pexeasy()]) or with R functions (start with [pex_example()],
#' [pex_run()] and the article *PExEasy*). The article *About PExEasy* on
#' the package's website gives its status, how data is handled, where to
#' report problems and its license.
#'
#' @section Credits:
#' PExEasy's patient-level simulations run on an adapted version of the
#' WARDEN package (Workflows for Health Technology Assessments in R using
#' Discrete EveNts), version 2.0.6, by Javier Sanchez Alvarez, with
#' contributions from Gabriel Lemyre and Valerie Aponte Ribero, under the GNU
#' General Public License (version 3 or later): PExEasy includes its discrete
#' event simulation engine ([run_sim()]), helpers and datasets. WARDEN's code
#' is unchanged except that its compiled code is registered under PExEasy's
#' name, that each simulated patient draws random numbers from a stream of
#' its own (see [run_sim()]), so simulations give other numbers than
#' WARDEN's, that a simulation stops with an error when a patient has
#' more than 100,000 events in a strategy, and that some of its distribution
#' helpers are corrected where they gave NaN, ignored a standard error of 0
#' or a seed (such as [rcond_gompertz()], [rbeta_mse()] and [rpoisgamma()]),
#' that [qtimecov()] gives exact times for every curve and [luck_adj()]
#' checks the lengths of its numbers, and that its summaries of probabilistic
#' results give the ICER as the ratio of the mean increments and
#' [ceac_des()] counts each simulation's best arm whatever the sign of its
#' net benefit.
#' The Markov models, partitioned
#' survival models, decision trees and their analyses are PExEasy's own code,
#' built with shiny, bslib, jsonlite and Rcpp; it reimplements published
#' methods (of flexsurv, mgcv, voi, heemod, and Guyot and colleagues) and is
#' checked against eleven R packages in the validation article.
#' `system.file("COPYRIGHTS", package = "PExEasy")` lists the files that come
#' from WARDEN and the methods PExEasy reimplements from other work, and
#' `citation("PExEasy")` cites PExEasy and WARDEN.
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
