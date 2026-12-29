# Simulation outputs: resource use over time and chosen statistics (items 188, 190) ---

#' The use of resources in each period of a simulation
#'
#' The units in use and the queue of each resource of units of a
#' simulation's base case, period by period (item 188), for capacity
#' planning: the time-weighted mean and the most in use, the mean and the
#' longest queue, and the units the resource had.
#'
#' @param results The results of [pex_run()] for a simulation with resources
#'   of units.
#' @param period The length of each period, in years; 1 by default.
#'
#' @return A data frame with a row per strategy, resource and period:
#'   `strategy`, `resource`, `from`, `to`, `mean_in_use`, `max_in_use`,
#'   `mean_queue`, `max_queue`, `units` (time-weighted mean) and
#'   `utilization` (`mean_in_use` / `units`). Periods run from the start to
#'   the last change of the resource.
#' @seealso [pex_run()]
#' @export
#'
#' @examples
#' \donttest{
#' r <- pex_run(pex_example("beds_sim"))
#' head(pex_resource_use(r, period = 0.5))
#' }
pex_resource_use <- function(results, period = 1) {
  fn <- "pex_resource_use"
  if (!inherits(results, "pex_results") || !identical(results$model$type, "des")) {
    stop(fn, "(): 'results' must be the results of pex_run() for a simulation.", call. = FALSE)
  }
  log <- results$resource_log
  if (!is.data.frame(log) || nrow(log) == 0L) {
    stop(fn, "(): the simulation has no resources of units that its patients used.",
         call. = FALSE)
  }
  if (!(is.numeric(period) && length(period) == 1L && is.finite(period) && period > 0)) {
    stop(fn, "(): 'period' must be a number of years above 0.", call. = FALSE)
  }
  keys <- unique(log[c("strategy", "resource")])
  out <- lapply(seq_len(nrow(keys)), function(k) {
    d <- log[log$strategy == keys$strategy[k] & log$resource == keys$resource[k], ,
             drop = FALSE]
    times <- d$time
    end <- max(times)
    if (end <= 0) return(NULL)
    edges <- unique(c(seq(0, end, by = period), end))
    if (length(edges) < 2L) edges <- c(0, end)
    rows <- lapply(seq_len(length(edges) - 1L), function(j) {
      a <- edges[j]
      b <- edges[j + 1L]
      # The time each step of the log lasts within the period, and the step in
      # effect at the period's start.
      start <- times
      stop <- c(times[-1L], end)
      span <- pmax(0, pmin(stop, b) - pmax(start, a))
      at <- max(which(times <= a))
      inside <- unique(c(at, which(times > a & times < b)))
      w <- function(v) sum(v * span) / (b - a)
      data.frame(strategy = keys$strategy[k], resource = keys$resource[k], from = a, to = b,
                 mean_in_use = w(d$in_use), max_in_use = max(d$in_use[inside]),
                 mean_queue = w(d$queue), max_queue = max(d$queue[inside]),
                 units = w(d$units), stringsAsFactors = FALSE)
    })
    do.call(rbind, rows)
  })
  out <- do.call(rbind, out)
  if (is.null(out)) {
    stop(fn, "(): the resources did not change after the start.", call. = FALSE)
  }
  out$utilization <- ifelse(out$units > 0, out$mean_in_use / out$units, NA_real_)
  rownames(out) <- NULL
  out
}

#' Statistics of one's choice of a simulation's patients
#'
#' Summarises each patient's outcome in a simulation's base case by the
#' statistics one chooses (item 190): besides the mean, the median and other
#' percentiles, the spread, the extremes, and the share of patients above or
#' below a value, such as the share who live longer than five years.
#'
#' @param results The results of [pex_run()] for a simulation.
#' @param outcome An outcome kept for each patient: `"cost"`, `"qaly"`,
#'   `"ly"`, their undiscounted versions (such as `"ly_undisc"`), or an item
#'   kept for each patient.
#' @param statistics The statistics: any of `"mean"`, `"sd"`, `"se"`,
#'   `"median"`, `"min"`, `"max"` and percentiles written `"p"` and the
#'   per cent, such as `"p2.5"` or `"p90"`.
#' @param above,below Values: the share of patients whose outcome is above
#'   (or below) each.
#'
#' @return A data frame with a row per strategy, `n` (the patients with a
#'   value: missing values are left out) and a column per statistic; shares
#'   are named `above_<value>` and `below_<value>`.
#' @seealso [pex_run()]
#' @export
#'
#' @examples
#' \donttest{
#' r <- pex_run(pex_example("sick_sicker_microsim"))
#' pex_patient_statistics(r, "ly_undisc", c("mean", "median", "p10", "p90"),
#'                        above = 20)
#' }
pex_patient_statistics <- function(results, outcome = "qaly",
                                   statistics = c("mean", "sd", "median", "p2.5", "p97.5"),
                                   above = NULL, below = NULL) {
  fn <- "pex_patient_statistics"
  if (!inherits(results, "pex_results") || !is.data.frame(results$patients)) {
    stop(fn, "(): 'results' must be the results of pex_run() for a simulation.", call. = FALSE)
  }
  pts <- results$patients
  kept <- setdiff(names(pts), c("strategy", "patient"))
  if (!(is.character(outcome) && length(outcome) == 1L && outcome %in% kept)) {
    stop(fn, "(): 'outcome' must be one of ", paste(.pex_q(kept), collapse = ", "), ".",
         call. = FALSE)
  }
  fixed <- c("mean", "sd", "se", "median", "min", "max")
  pct <- grepl("^p[0-9]+([.][0-9]+)?$", statistics)
  probs <- suppressWarnings(as.numeric(sub("^p", "", statistics[pct]))) / 100
  if (!is.character(statistics) || length(statistics) == 0L ||
      !all(statistics %in% fixed | pct) || any(probs < 0 | probs > 1)) {
    stop(fn, "(): 'statistics' must be among ", paste(.pex_q(fixed), collapse = ", "),
         " and percentiles such as \"p2.5\" or \"p90\".", call. = FALSE)
  }
  for (v in list(above = above, below = below)) {
    if (!is.null(v) && !(is.numeric(v) && length(v) > 0L && all(is.finite(v)))) {
      stop(fn, "(): 'above' and 'below' must be numbers.", call. = FALSE)
    }
  }
  strategies <- unique(pts$strategy)
  rows <- lapply(strategies, function(s) {
    x <- pts[[outcome]][pts$strategy == s]
    # Missing values, such as a time that did not happen, are left out.
    x <- x[!is.na(x)]
    if (length(x) == 0L) {
      stop(fn, "(): ", .pex_q(outcome), " has no values in strategy ", .pex_q(s), ".",
           call. = FALSE)
    }
    vals <- vapply(statistics, function(st) {
      switch(st, mean = mean(x), sd = stats::sd(x), se = stats::sd(x) / sqrt(length(x)),
             median = stats::median(x), min = min(x), max = max(x),
             unname(stats::quantile(x, as.numeric(sub("^p", "", st)) / 100, type = 7)))
    }, numeric(1))
    row <- data.frame(strategy = s, n = length(x), t(vals), check.names = FALSE,
                      stringsAsFactors = FALSE)
    for (a in above) row[[paste0("above_", a)]] <- mean(x > a)
    for (b in below) row[[paste0("below_", b)]] <- mean(x < b)
    row
  })
  out <- do.call(rbind, rows)
  rownames(out) <- NULL
  out
}
