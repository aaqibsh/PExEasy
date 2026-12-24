#' PExEasy: health economic models without code
#'
#' PExEasy builds, checks and analyzes the decision models that health
#' technology assessment needs (Markov models, partitioned survival models,
#' decision trees and patient-level simulations) without code, in a browser
#' app ([run_pexeasy()]) or with R functions (start with [pex_example()],
#' [pex_run()] and the article *PExEasy*), with every result reproducible in
#' R. The article *About PExEasy* on the package's website gives its status,
#' how data is handled, where to report problems, its license and what it is
#' built with.
#'
#' @section Credits:
#' The app is built with shiny, bslib and jsonlite, its compiled parts with
#' Rcpp, and the web version runs on webR and Shinylive. PExEasy reimplements
#' published methods (of flexsurv, mgcv, voi, heemod, and Guyot and
#' colleagues) and is checked against eleven R packages in the validation
#' article.
#'
#' Patient-level simulation is one of the things PExEasy does. For it,
#' PExEasy built its own model format, checks, app pages, builder and
#' analyses, and to run the events it adapted the engine of WARDEN 2.0.6
#' (Workflows for Health Technology Assessments in R using Discrete EveNts),
#' by Javier Sanchez Alvarez, with contributions from Gabriel Lemyre and
#' Valerie Aponte Ribero, under the GNU General Public License (version 3 or
#' later), rather than writing one: PExEasy includes its discrete event
#' simulation engine ([run_sim()]), helpers and datasets. PExEasy corrected
#' errors in the engine's draws of times to events (such as
#' [rcond_gompertz()], [rbeta_mse()] and [rpoisgamma()]), in [qtimecov()] and
#' [luck_adj()] and in its summaries of probabilistic results (such as
#' [ceac_des()]); gave each simulated patient a random number stream of its
#' own (see [run_sim()]), so simulations give other numbers than WARDEN's;
#' checks values before they reach the engine; and stops a simulation when a
#' patient has more than 100,000 events in a strategy. WARDEN's authors are
#' listed as copyright holder and contributors of the code PExEasy includes;
#' they have not reviewed PExEasy. PExEasy builds on tested tools wherever it
#' can, and credits each one.
#'
#' `system.file("COPYRIGHTS", package = "PExEasy")` lists the files that come
#' from WARDEN, what changed in them, and the methods PExEasy reimplements,
#' and `citation("PExEasy")` cites PExEasy and WARDEN.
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
