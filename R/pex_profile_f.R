# PExEasy where a model spends its run time (item 242) ---------------------------------

#' Where a model spends its run time
#'
#' Times a model's base case, and optionally a probabilistic analysis, for
#' slow models (item 242): each formula's evaluations (calculations,
#' transitions, values, curves and a tree's probabilities and values, as the
#' model's checks name them), their number and share of the run's time, and
#' the rest (checks, matrices and summaries). The formulas of a simulation's
#' events run inside the simulation engine and are counted together as the
#' engine's time; its parameters and calculations are timed as in a cohort
#' model. Times vary from run to run by a few per cent.
#'
#' @param model A PExEasy model.
#' @param psa The number of samples of a probabilistic analysis to time as
#'   well, with its time projected to 1,000 samples; 0 for none.
#'
#' @return A `pex_profile`: `formulas`, a data frame of each formula's `where`,
#'   `calls`, `seconds` and `share` of the run, slowest first; `total` and
#'   `other` (the run's seconds, and those outside the formulas); with a
#'   PSA, `psa_seconds` and `per_1000` (its seconds and their projection to
#'   1,000 samples); and `memory` (survey L52), a row for the base case and
#'   one for the PSA: `peak_mb`, the most of R's memory the run used above
#'   what was in use before it, and `result_mb`, the size of its results.
#'   The first run in an R session also counts R's loading and compiling of
#'   PExEasy's own code: profile twice to see the model's own memory.
#' @seealso [pex_run()], [pex_run_psa()]
#' @export
#'
#' @examples
#' p <- pex_profile(pex_example("hiv"))
#' p
pex_profile <- function(model, psa = 0) {
  fn <- "pex_profile"
  model <- .pex_read_model(model, fn)
  if (!is.numeric(psa) || length(psa) != 1L || !is.finite(psa) || psa < 0 ||
      psa != round(psa)) {
    stop(fn, "(): 'psa' must be a whole number of samples, 0 for none.", call. = FALSE)
  }
  reset <- function() {
    .pex_timer$seconds <- list()
    .pex_timer$calls <- list()
  }
  on.exit({
    .pex_timer$on <- FALSE
    reset()
  }, add = TRUE)
  reset()
  .pex_timer$on <- TRUE
  before <- .pex_memory_mb(reset = TRUE)
  started <- proc.time()[["elapsed"]]
  res <- pex_run(model)
  total <- proc.time()[["elapsed"]] - started
  memory <- data.frame(part = "Base case",
                       peak_mb = max(0, .pex_memory_mb()[["peak"]] - before[["used"]]),
                       result_mb = as.numeric(utils::object.size(res)) / 1024^2)
  rm(res)
  .pex_timer$on <- FALSE
  secs <- unlist(.pex_timer$seconds) %||% numeric(0)
  calls <- unlist(.pex_timer$calls) %||% integer(0)
  formulas <- data.frame(where = names(secs) %||% character(0), calls = as.integer(calls),
                         seconds = unname(secs), stringsAsFactors = FALSE)
  formulas <- formulas[order(-formulas$seconds), , drop = FALSE]
  formulas$share <- if (total > 0) formulas$seconds / total else 0
  rownames(formulas) <- NULL
  out <- list(formulas = formulas, total = total,
              other = max(0, total - sum(formulas$seconds)), type = model$type)
  if (psa > 0) {
    before <- .pex_memory_mb(reset = TRUE)
    started <- proc.time()[["elapsed"]]
    ps <- pex_run_psa(model, n_sim = psa, seed = 1)
    out$psa_seconds <- proc.time()[["elapsed"]] - started
    out$per_1000 <- out$psa_seconds * 1000 / psa
    memory <- rbind(memory, data.frame(
      part = "PSA", peak_mb = max(0, .pex_memory_mb()[["peak"]] - before[["used"]]),
      result_mb = as.numeric(utils::object.size(ps)) / 1024^2))
  }
  out$memory <- memory
  structure(out, class = "pex_profile")
}

# R's memory in use and the most in use since the last reset, in MB, from
# gc(), which `reset` resets.
.pex_memory_mb <- function(reset = FALSE) {
  g <- gc(reset = reset)
  cn <- colnames(g)
  c(used = sum(g[, which(cn == "used")[1L] + 1L]),
    peak = sum(g[, which(cn == "max used")[1L] + 1L]))
}

#' @export
print.pex_profile <- function(x, n = 10, ...) {
  cat("The base case ran in ", format(round(x$total, 3)), " seconds: ",
      format(round(x$total - x$other, 3)), " in formulas and ", format(round(x$other, 3)),
      if (identical(x$type, "des")) {
        " in the simulation engine (its events' formulas), checks and summaries.\n"
      } else " in checks, matrices and summaries.\n", sep = "")
  f <- utils::head(x$formulas, n)
  if (nrow(f) > 0L) {
    cat("\nSlowest formulas:\n")
    f$seconds <- round(f$seconds, 4)
    f$share <- paste0(round(100 * f$share, 1), "%")
    print(f, row.names = FALSE)
  }
  if (!is.null(x$psa_seconds)) {
    cat("\nPSA: ", format(round(x$psa_seconds, 2)), " seconds, about ",
        format(round(x$per_1000, 1)), " seconds per 1,000 samples.\n", sep = "")
  }
  if (!is.null(x$memory)) {
    cat("\nMemory (R's, in MB): the most used above what was in use before, and the size of",
        "the results.\n")
    print(data.frame(Run = x$memory$part, Peak = round(x$memory$peak_mb, 1),
                     Results = round(x$memory$result_mb, 2)), row.names = FALSE)
  }
  invisible(x)
}
