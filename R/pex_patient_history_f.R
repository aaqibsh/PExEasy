# One simulated patient, step by step (item 111, D343) ---------------------------

#' Follow one simulated patient step by step
#'
#' The events of one patient of a patient-level simulation's base case, in
#' time order: each event's time, the time of the patient's next event, each
#' outcome's discounted value from the event to the next (an outcome counted
#' at events included), and the patient's discounted costs, QALYs and life
#' years so far. A model whose outcomes accumulate backward counts each
#' row's values from the previous event to the event, and gives the
#' previous event's time (`from`) in place of the next one's. It shows how
#' the simulation treats a patient, to check the model or to explain it. The
#' base case keeps the first 50 patients of each strategy.
#'
#' @param results The results of [pex_run()] for a patient-level simulation.
#' @param strategy A strategy's name; by default the first.
#' @param patient The patient's number, from 1 to 50.
#'
#' @return A data frame with `event`, `time`, `until` (the time of the next
#'   event; `from`, the previous event's, when outcomes accumulate backward),
#'   `life_years` (discounted, over the row's time), one column per outcome,
#'   and `cost_so_far`, `qaly_so_far` and `ly_so_far` (costs as the model's
#'   perspective counts them); the attribute `backward` says which way.
#' @export
#' @examples
#' \donttest{
#' r <- pex_run(pex_example("ssd_sim"))
#' pex_patient_history(r, patient = 3)
#' }
pex_patient_history <- function(results, strategy = NULL, patient = 1L) {
  fn <- "pex_patient_history(): "
  if (!inherits(results, "pex_results") || !identical(results$model$type, "des") ||
      !is.data.frame(results$histories)) {
    stop(fn, "'results' must be the results of pex_run() for a patient-level simulation.",
         call. = FALSE)
  }
  strategies <- results$model$strategies$name
  if (is.null(strategy)) strategy <- strategies[1L]
  if (!is.character(strategy) || length(strategy) != 1L || !strategy %in% strategies) {
    stop(fn, "'strategy' must be one of ", paste(.pex_q(strategies), collapse = ", "), ".",
         call. = FALSE)
  }
  if (!is.numeric(patient) || length(patient) != 1L || is.na(patient) ||
      patient != round(patient)) {
    stop(fn, "'patient' must be a patient's number.", call. = FALSE)
  }
  h <- results$histories
  d <- h[h$strategy == strategy & h$patient == patient, , drop = FALSE]
  if (nrow(d) == 0L) {
    stop(fn, "the base case keeps the first ", max(h$patient), " patients of each ",
         "strategy; patient ", patient, " is not among them.", call. = FALSE)
  }
  backward <- isTRUE(attr(h, "backward"))
  d <- d[order(d$time, seq_len(nrow(d))),
         setdiff(names(d), c("strategy", "patient", if (backward) "until" else "from")),
         drop = FALSE]
  oc <- results$outcomes[results$outcomes$strategy == strategy, , drop = FALSE]
  costs <- intersect(oc$variable[oc$kind == "cost"], names(d))
  weights <- .pex_cat_weights(results$model)[match(costs, oc$variable[oc$kind == "cost"])]
  sum_of <- function(vars, w = rep(1, length(vars))) {
    if (length(vars) == 0L) return(rep(0, nrow(d)))
    as.vector(as.matrix(d[vars]) %*% w)
  }
  d$cost_so_far <- cumsum(sum_of(costs, weights))
  d$qaly_so_far <- cumsum(sum_of(intersect(oc$variable[oc$kind == "qaly"], names(d))))
  d$ly_so_far <- cumsum(d$life_years)
  rownames(d) <- NULL
  attr(d, "backward") <- backward
  d
}
