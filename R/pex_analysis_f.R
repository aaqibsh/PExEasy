# PEx Easy analyses -------------------------------------------------------------

`%||%` <- function(a, b) if (is.null(a)) b else a

.pex_comparator <- function(model, comparator = NULL) {
  comp <- comparator %||% model$settings$comparator
  if (is.null(comp) || is.na(comp)) comp <- model$strategies$name[1L]
  comp
}

.pex_assert_strategy <- function(x, strategies, fn, what) {
  if (length(x) != 1L || is.na(x) || !x %in% strategies) {
    stop(fn, "(): the ", what, " ", .pex_q(as.character(x)[1L]),
         " is not one of the strategies.", call. = FALSE)
  }
}

# Incremental analysis --------------------------------------------------------------

#' Full incremental cost-effectiveness analysis
#'
#' Sorts strategies by cost, removes strongly dominated and then extendedly
#' dominated strategies, and computes incremental cost-effectiveness ratios
#' (ICERs) along the efficiency frontier.
#'
#' A strategy is *dominated* if another costs the same or less and is at least
#' as effective (and better on one of the two). It is *extendedly dominated*
#' if its ICER is higher than that of the next more effective strategy on the
#' frontier, so a mix of its neighbours would do better. Strategies with
#' exactly the same costs and effects as a cheaper-listed one are marked
#' `"identical"`.
#'
#' @param cost,effect Numeric vectors of costs and effects (e.g. QALYs).
#' @param strategy Character vector of strategy names.
#'
#' @return A data frame ordered by cost with `strategy`, `cost`, `effect`,
#'   `status` (`"reference"`, `"frontier"`, `"dominated"`,
#'   `"extendedly dominated"` or `"identical"`), `compared_to`, `inc_cost`,
#'   `inc_effect`, `icer` and an explanatory `note`.
#' @seealso [pex_compare()] for comparisons against one comparator.
#' @export
#'
#' @examples
#' pex_icer(cost = c(0, 10000, 30000, 25000, 35000),
#'          effect = c(0, 1, 1.5, 1.2, 1.4),
#'          strategy = c("A", "B", "C", "D", "E"))
pex_icer <- function(cost, effect, strategy) {
  n <- length(strategy)
  if (length(cost) != n || length(effect) != n || n == 0L) {
    stop("pex_icer(): 'cost', 'effect' and 'strategy' must have the same ",
         "non-zero length.", call. = FALSE)
  }
  if (any(!is.finite(cost)) || any(!is.finite(effect))) {
    stop("pex_icer(): costs and effects must be finite numbers.", call. = FALSE)
  }
  o <- order(cost, -effect)
  cst <- cost[o]
  eff <- effect[o]
  nm <- as.character(strategy[o])
  status <- rep("", n)
  note <- rep("", n)
  for (a in seq_len(n)) {
    for (b in seq_len(a - 1L)) {
      if (status[b] != "identical" && cst[a] == cst[b] && eff[a] == eff[b]) {
        status[a] <- "identical"
        note[a] <- paste0("Same costs and effects as ", nm[b], ".")
        break
      }
    }
  }
  cand <- which(status == "")
  for (a in cand) {
    dom <- cand[cand != a & cst[cand] <= cst[a] & eff[cand] >= eff[a] &
                  (cst[cand] < cst[a] | eff[cand] > eff[a])]
    if (length(dom) > 0L) {
      status[a] <- "dominated"
      note[a] <- paste0("Dominated by ", nm[dom[1L]],
                        ": it costs at least as much and is no more effective.")
    }
  }
  fr <- which(status == "")
  repeat {
    m <- length(fr)
    if (m < 3L) break
    ic <- (cst[fr[-1L]] - cst[fr[-m]]) / (eff[fr[-1L]] - eff[fr[-m]])
    viol <- which(ic[-length(ic)] > ic[-1L])
    if (length(viol) == 0L) break
    k <- viol[1L]
    a <- fr[k + 1L]
    status[a] <- "extendedly dominated"
    note[a] <- paste0("Extendedly dominated by a mix of ", nm[fr[k]], " and ",
                      nm[fr[k + 2L]], ".")
    fr <- fr[-(k + 1L)]
  }
  compared_to <- rep(NA_character_, n)
  inc_cost <- inc_effect <- icer <- rep(NA_real_, n)
  status[fr[1L]] <- "reference"
  note[fr[1L]] <- "Lowest-cost strategy on the efficiency frontier."
  for (k in seq_along(fr)[-1L]) {
    a <- fr[k]
    b <- fr[k - 1L]
    status[a] <- "frontier"
    compared_to[a] <- nm[b]
    inc_cost[a] <- cst[a] - cst[b]
    inc_effect[a] <- eff[a] - eff[b]
    icer[a] <- inc_cost[a] / inc_effect[a]
    note[a] <- paste0("On the efficiency frontier, compared with ", nm[b], ".")
  }
  data.frame(strategy = nm, cost = cst, effect = eff, status = status,
             compared_to = compared_to, inc_cost = inc_cost,
             inc_effect = inc_effect, icer = icer, note = note,
             stringsAsFactors = FALSE)
}

#' Compare strategies with one comparator
#'
#' Computes incremental costs, effects, the ICER and the incremental net
#' monetary benefit (INMB) of every strategy against a comparator, and says
#' which quadrant of the cost-effectiveness plane each lies in. The ICER is
#' only reported when costs and effects move in the same direction; in the
#' south-west quadrant (less costly, less effective) it is the saving per QALY
#' lost, and the strategy is cost-effective when it exceeds the threshold.
#'
#' @inheritParams pex_icer
#' @param comparator Name of the comparator strategy.
#' @param wtp Willingness-to-pay threshold per unit of effect.
#'
#' @return A data frame with `strategy`, `comparator`, `inc_cost`,
#'   `inc_effect`, `icer`, `inmb`, `quadrant` and `cost_effective`
#'   (`inmb > 0`).
#' @export
#'
#' @examples
#' pex_compare(cost = c(100, 200), effect = c(1, 2),
#'             strategy = c("old", "new"), comparator = "old", wtp = 150)
pex_compare <- function(cost, effect, strategy, comparator, wtp) {
  if (length(comparator) != 1L || !comparator %in% strategy) {
    stop("pex_compare(): comparator '", comparator, "' is not one of the ",
         "strategies.", call. = FALSE)
  }
  ref <- match(comparator, strategy)
  others <- setdiff(seq_along(strategy), ref)
  dc <- cost[others] - cost[ref]
  de <- effect[others] - effect[ref]
  quadrant <- ifelse(
    de > 0 & dc <= 0, "dominant (less or equally costly, more effective)",
    ifelse(de < 0 & dc >= 0, "dominated (more or equally costly, less effective)",
    ifelse(de > 0, "more costly, more effective",
    ifelse(de < 0, "less costly, less effective",
    ifelse(dc < 0, "same effect, less costly",
    ifelse(dc > 0, "same effect, more costly", "same costs and effects"))))))
  same_sign <- (dc > 0 & de > 0) | (dc < 0 & de < 0)
  icer <- rep(NA_real_, length(others))
  icer[same_sign] <- dc[same_sign] / de[same_sign]
  inmb <- wtp * de - dc
  data.frame(strategy = as.character(strategy[others]), comparator = comparator,
             inc_cost = dc, inc_effect = de, icer = icer, inmb = inmb,
             quadrant = quadrant, cost_effective = inmb > 0,
             stringsAsFactors = FALSE)
}

.pex_money <- function(x, currency, digits = 0) {
  sep <- if (nchar(currency) <= 1L) "" else " "
  paste0(currency, sep, formatC(x, format = "f", digits = digits, big.mark = ","))
}

.pex_interpret <- function(pairwise, incremental, currency, wtp,
                           effect = "QALY") {
  money <- function(x) .pex_money(abs(x), currency)
  eff <- function(x) formatC(abs(x), format = "f", digits = 3)
  lines <- character(0)
  for (k in seq_len(nrow(pairwise))) {
    p <- pairwise[k, ]
    head <- paste0(p$strategy, " compared with ", p$comparator, ": ")
    more_less_cost <- if (p$inc_cost >= 0) "more" else "less"
    more_less_eff <- if (p$inc_effect >= 0) "more" else "fewer"
    base <- paste0("costs ", money(p$inc_cost), " ", more_less_cost, " and gives ",
                   eff(p$inc_effect), " ", more_less_eff, " ", effect, "s")
    detail <- if (grepl("^dominant", p$quadrant)) {
      paste0(base, ", so it is dominant (better and not more costly).")
    } else if (grepl("^dominated", p$quadrant)) {
      paste0(base, ", so it is dominated (worse and not cheaper).")
    } else if (!is.na(p$icer) && p$inc_effect > 0) {
      paste0(base, ": an ICER of ", money(p$icer), " per ", effect, " gained.")
    } else if (!is.na(p$icer)) {
      paste0(base, ": it saves ", money(p$icer), " per ", effect, " lost.")
    } else {
      paste0(base, ".")
    }
    verdict <- paste0(" At ", money(wtp), " per ", effect, " it is ",
                      if (p$inmb > 0) "cost-effective" else if (p$inmb < 0)
                        "not cost-effective" else "borderline",
                      " (net monetary benefit ", if (p$inmb < 0) "-",
                      money(p$inmb), ").")
    lines <- c(lines, paste0(head, detail, verdict))
  }
  fr <- incremental$strategy[incremental$status %in% c("reference", "frontier")]
  lines <- c(lines, paste0("Efficiency frontier: ", paste(fr, collapse = " -> "), "."))
  for (st in c("dominated", "extendedly dominated")) {
    nm <- incremental$strategy[incremental$status == st]
    if (length(nm)) {
      lines <- c(lines, paste0(paste(nm, collapse = ", "),
                               if (length(nm) > 1L) " are " else " is ", st, "."))
    }
  }
  lines
}

#' @rdname pex_run
#' @param object A `pex_results` object.
#' @param comparator Comparator strategy; defaults to the model setting (or
#'   the first strategy).
#' @param wtp Willingness-to-pay threshold; defaults to the model setting.
#' @param ... Not used.
#' @export
summary.pex_results <- function(object, comparator = NULL, wtp = NULL, ...) {
  model <- object$model
  comparator <- .pex_comparator(model, comparator)
  wtp <- wtp %||% model$settings$wtp
  s <- object$summary
  pairwise <- pex_compare(s$cost, s$qaly, s$strategy, comparator, wtp)
  incremental <- pex_icer(s$cost, s$qaly, s$strategy)
  structure(list(results = s, pairwise = pairwise, incremental = incremental,
                 comparator = comparator, wtp = wtp,
                 currency = model$settings$currency,
                 interpretation = .pex_interpret(pairwise, incremental,
                                                 model$settings$currency, wtp)),
            class = "pex_summary")
}

#' @export
print.pex_summary <- function(x, ...) {
  cur <- x$currency
  s <- x$results
  cat("Results (discounted)\n")
  print(data.frame(Strategy = s$strategy, Cost = .pex_fmt(s$cost, 0),
                   QALYs = .pex_fmt(s$qaly, 3), `Life years` = .pex_fmt(s$ly, 3),
                   check.names = FALSE), row.names = FALSE, right = FALSE)
  if (nrow(x$pairwise) > 0L) {
    cat("\nCompared with ", x$comparator, " (threshold ", .pex_money(x$wtp, cur),
        " per QALY)\n", sep = "")
    p <- x$pairwise
    print(data.frame(Strategy = p$strategy, `Inc. cost` = .pex_fmt(p$inc_cost, 0),
                     `Inc. QALYs` = .pex_fmt(p$inc_effect, 3),
                     ICER = .pex_fmt(p$icer, 0), INMB = .pex_fmt(p$inmb, 0),
                     Quadrant = p$quadrant, check.names = FALSE),
          row.names = FALSE, right = FALSE)
  }
  cat("\nFull incremental analysis\n")
  i <- x$incremental
  print(data.frame(Strategy = i$strategy, Status = i$status,
                   `Compared with` = ifelse(is.na(i$compared_to), "-", i$compared_to),
                   ICER = .pex_fmt(i$icer, 0), check.names = FALSE),
        row.names = FALSE, right = FALSE)
  cat("\n", paste(strwrap(x$interpretation, width = 78), collapse = "\n"), "\n",
      sep = "")
  invisible(x)
}

# PSA -------------------------------------------------------------------------------

.pex_qtriangle <- function(u, a, mode, b) {
  fc <- (mode - a) / (b - a)
  ifelse(u < fc, a + sqrt(u * (b - a) * (mode - a)),
         b - sqrt((1 - u) * (b - a) * (b - mode)))
}

.pex_quantile <- function(par, u) {
  v <- par$value
  switch(par$dist,
         normal = stats::qnorm(u, v, par$se),
         beta = qbeta_mse(u, v, par$se),
         gamma = qgamma_mse(u, v, par$se),
         lognormal = stats::qlnorm(u, log(v), par$se),
         uniform = stats::qunif(u, par$min, par$max),
         triangular = .pex_qtriangle(u, par$min, v, par$max),
         rep(v, length(u)))
}

.pex_check_n <- function(x, arg, max = Inf) {
  if (!is.numeric(x) || length(x) != 1L || !is.finite(x) || x < 1 ||
      x != round(x) || x > max) {
    range <- if (is.finite(max)) {
      paste("between 1 and", format(max, big.mark = ",", scientific = FALSE))
    } else {
      "of at least 1"
    }
    stop("'", arg, "' must be a whole number ", range, ".", call. = FALSE)
  }
  as.integer(x)
}

#' Sample parameter values for probabilistic sensitivity analysis
#'
#' Draws `n_sim` values of every parameter from its distribution by inverse
#' transform sampling: one uniform draw per sample and uncertain parameter,
#' in the order of the parameters table, mapped through the distribution's
#' quantile function ([qbeta_mse()], [qgamma_mse()], [stats::qnorm()],
#' [stats::qlnorm()], [stats::qunif()] or a triangular quantile). Fixed
#' parameters keep their value.
#'
#' @param model A `pex_model`.
#' @param n_sim Number of samples.
#' @param seed Random seed. If not `NULL`, [set.seed()] is called with it, so
#'   the same seed always gives the same samples.
#'
#' @return A numeric matrix with one row per sample and one column per
#'   parameter.
#' @export
#'
#' @examples
#' head(pex_sample_parameters(pex_example("hiv"), n_sim = 5, seed = 1))
pex_sample_parameters <- function(model, n_sim, seed = NULL) {
  .pex_assert_model(model)
  n_sim <- .pex_check_n(n_sim, "n_sim", max = 1e6)
  log <- .pex_new_log()
  .pex_check_parameters(log, model)
  .pex_stop_on_errors(.pex_log_df(log))
  p <- model$parameters
  out <- matrix(rep(p$value, each = n_sim), n_sim, nrow(p),
                dimnames = list(NULL, p$name))
  unc <- which(p$dist != "fixed")
  if (!is.null(seed)) set.seed(seed)
  u <- matrix(stats::runif(n_sim * length(unc)), n_sim, length(unc))
  for (q in seq_along(unc)) {
    k <- unc[q]
    out[, k] <- .pex_quantile(p[k, ], u[, q])
  }
  out
}

#' Run a probabilistic sensitivity analysis
#'
#' Samples all uncertain parameters with [pex_sample_parameters()] and runs
#' the model once per sample. All samples are evaluated together as vectors,
#' in chunks of `chunk_size` samples to bound memory.
#'
#' @param model A `pex_model`.
#' @param n_sim Number of samples.
#' @param seed Random seed (see [pex_sample_parameters()]).
#' @param chunk_size Maximum number of samples evaluated at once.
#' @param progress Optional function called as `progress(done, total)` after
#'   each chunk.
#'
#' @return An object of class `pex_psa`: a list with the `model`, `n_sim`,
#'   `seed`, the sampled parameters `params` (samples x parameters) and
#'   matrices (samples x strategies) `cost`, `qaly`, `ly` and their
#'   undiscounted versions. Use [summary()], [pex_ceac()], [pex_evpi()] and
#'   [pex_plot_ce_plane()].
#' @export
#'
#' @examples
#' psa <- pex_run_psa(pex_example("hiv"), n_sim = 200, seed = 1)
#' summary(psa)
pex_run_psa <- function(model, n_sim = 1000L, seed = 12345L, chunk_size = 5000L,
                        progress = NULL) {
  .pex_assert_model(model)
  chunk_size <- .pex_check_n(chunk_size, "chunk_size")
  .pex_stop_on_errors(.pex_check_and_run(model)$checks)
  pm <- pex_sample_parameters(model, n_sim, seed)
  n_sim <- nrow(pm)
  prep <- .pex_prepare(model)
  chunks <- split(seq_len(n_sim), ceiling(seq_len(n_sim) / chunk_size))
  parts <- vector("list", length(chunks))
  done <- 0L
  for (k in seq_along(chunks)) {
    idx <- chunks[[k]]
    parts[[k]] <- .pex_engine(prep, pm[idx, , drop = FALSE],
                              run_labels = function(i) paste("PSA sample", idx[i]))
    done <- done + length(idx)
    if (is.function(progress)) progress(done, n_sim)
  }
  stack <- function(field) do.call(rbind, lapply(parts, `[[`, field))
  structure(list(model = model, n_sim = n_sim, seed = seed,
                 strategies = model$strategies$name, params = pm,
                 cost = stack("cost"), qaly = stack("qaly"), ly = stack("ly"),
                 cost_undisc = stack("cost_undisc"),
                 qaly_undisc = stack("qaly_undisc"),
                 ly_undisc = stack("ly_undisc")),
            class = "pex_psa")
}

.pex_nmb_best <- function(nmb) max.col(nmb, ties.method = "first")

#' @rdname pex_run_psa
#' @param object A `pex_psa` object.
#' @param comparator Comparator strategy; defaults to the model setting.
#' @param wtp Willingness-to-pay threshold; defaults to the model setting.
#' @param ... Not used.
#' @export
summary.pex_psa <- function(object, comparator = NULL, wtp = NULL, ...) {
  model <- object$model
  comparator <- .pex_comparator(model, comparator)
  .pex_assert_strategy(comparator, object$strategies, "summary", "comparator")
  wtp <- wtp %||% model$settings$wtp
  ci <- function(m) {
    q <- apply(m, 2L, stats::quantile, probs = c(0.025, 0.975), names = FALSE)
    list(mean = unname(colMeans(m)), lower = unname(q[1L, ]), upper = unname(q[2L, ]))
  }
  cs <- ci(object$cost)
  qs <- ci(object$qaly)
  ls <- ci(object$ly)
  results <- data.frame(strategy = object$strategies,
                        cost_mean = cs$mean, cost_lower = cs$lower, cost_upper = cs$upper,
                        qaly_mean = qs$mean, qaly_lower = qs$lower, qaly_upper = qs$upper,
                        ly_mean = ls$mean, ly_lower = ls$lower, ly_upper = ls$upper,
                        stringsAsFactors = FALSE)
  ref <- match(comparator, object$strategies)
  others <- setdiff(seq_along(object$strategies), ref)
  pair <- lapply(others, function(k) {
    dc <- object$cost[, k] - object$cost[, ref]
    dq <- object$qaly[, k] - object$qaly[, ref]
    qc <- stats::quantile(dc, c(0.025, 0.975), names = FALSE)
    qq <- stats::quantile(dq, c(0.025, 0.975), names = FALSE)
    data.frame(strategy = object$strategies[k], comparator = comparator,
               inc_cost_mean = mean(dc), inc_cost_lower = qc[1L], inc_cost_upper = qc[2L],
               inc_qaly_mean = mean(dq), inc_qaly_lower = qq[1L], inc_qaly_upper = qq[2L],
               icer = if (mean(dq) != 0) mean(dc) / mean(dq) else NA_real_,
               inmb_mean = mean(wtp * dq - dc), prob_cost_effective = mean(wtp * dq - dc > 0),
               stringsAsFactors = FALSE)
  })
  pairwise <- do.call(rbind, pair)
  best <- .pex_nmb_best(wtp * object$qaly - object$cost)
  prob <- data.frame(strategy = object$strategies,
                     prob = tabulate(best, length(object$strategies)) / object$n_sim,
                     stringsAsFactors = FALSE)
  structure(list(results = results, pairwise = pairwise, prob_cost_effective = prob,
                 comparator = comparator, wtp = wtp, n_sim = object$n_sim,
                 currency = model$settings$currency),
            class = "pex_psa_summary")
}

#' @export
print.pex_psa_summary <- function(x, ...) {
  r <- x$results
  rng <- function(m, lo, hi, d) paste0(.pex_fmt(m, d), " (", .pex_fmt(lo, d), " to ",
                                       .pex_fmt(hi, d), ")")
  cat("PSA results, mean (95% interval) over", x$n_sim, "samples\n")
  print(data.frame(Strategy = r$strategy,
                   Cost = rng(r$cost_mean, r$cost_lower, r$cost_upper, 0),
                   QALYs = rng(r$qaly_mean, r$qaly_lower, r$qaly_upper, 3),
                   check.names = FALSE), row.names = FALSE, right = FALSE)
  if (!is.null(x$pairwise) && nrow(x$pairwise) > 0L) {
    p <- x$pairwise
    cat("\nCompared with ", x$comparator, "\n", sep = "")
    print(data.frame(Strategy = p$strategy,
                     `Inc. cost` = rng(p$inc_cost_mean, p$inc_cost_lower, p$inc_cost_upper, 0),
                     `Inc. QALYs` = rng(p$inc_qaly_mean, p$inc_qaly_lower, p$inc_qaly_upper, 3),
                     ICER = .pex_fmt(p$icer, 0),
                     `P(cost-effective)` = .pex_fmt(p$prob_cost_effective, 3),
                     check.names = FALSE), row.names = FALSE, right = FALSE)
  }
  cat("\nProbability each strategy is optimal at ", .pex_money(x$wtp, x$currency),
      " per QALY:\n", sep = "")
  pr <- x$prob_cost_effective
  cat(paste0("  ", pr$strategy, ": ", .pex_fmt(pr$prob, 3), collapse = "\n"), "\n")
  invisible(x)
}

#' Cost-effectiveness acceptability curve
#'
#' For each willingness-to-pay threshold, the probability that each strategy
#' has the highest net monetary benefit across PSA samples, and whether it is
#' the strategy with the highest *expected* net monetary benefit (the
#' cost-effectiveness acceptability frontier). Ties go to the first strategy.
#'
#' @param psa A `pex_psa` object from [pex_run_psa()].
#' @param wtp Numeric vector of thresholds.
#'
#' @return A data frame with `wtp`, `strategy`, `prob` and `optimal`.
#' @export
#'
#' @examples
#' psa <- pex_run_psa(pex_example("hiv"), n_sim = 200, seed = 1)
#' pex_ceac(psa, wtp = c(0, 5000, 10000))
pex_ceac <- function(psa, wtp) {
  .pex_assert_psa(psa)
  K <- length(psa$strategies)
  res <- lapply(wtp, function(w) {
    nmb <- w * psa$qaly - psa$cost
    data.frame(wtp = w, strategy = psa$strategies,
               prob = tabulate(.pex_nmb_best(nmb), K) / nrow(nmb),
               optimal = seq_len(K) == which.max(colSums(nmb)),
               stringsAsFactors = FALSE)
  })
  out <- do.call(rbind, res)
  rownames(out) <- NULL
  out
}

#' Expected value of perfect information
#'
#' Per-person EVPI from a PSA: the expected net monetary benefit with perfect
#' information (the mean over samples of the best strategy's NMB) minus the
#' expected NMB of the strategy that is best on average.
#'
#' @inheritParams pex_ceac
#'
#' @return A data frame with `wtp` and `evpi`.
#' @export
#'
#' @examples
#' psa <- pex_run_psa(pex_example("hiv"), n_sim = 200, seed = 1)
#' pex_evpi(psa, wtp = c(0, 5000, 10000))
pex_evpi <- function(psa, wtp) {
  .pex_assert_psa(psa)
  n <- nrow(psa$cost)
  evpi <- vapply(wtp, function(w) {
    nmb <- w * psa$qaly - psa$cost
    best <- nmb[cbind(seq_len(n), .pex_nmb_best(nmb))]
    max_mean <- max(colSums(nmb)) / n
    e <- sum(best) / n - max_mean
    if (e < 0 && e > -1e-9 * max(1, abs(max_mean))) e <- 0
    e
  }, numeric(1))
  data.frame(wtp = wtp, evpi = evpi)
}

.pex_assert_psa <- function(psa) {
  if (!inherits(psa, "pex_psa")) {
    stop("'psa' must be a pex_psa object from pex_run_psa().", call. = FALSE)
  }
}

# DSA -------------------------------------------------------------------------------

#' Run a deterministic (one-way) sensitivity analysis
#'
#' Sets each parameter that has both `dsa_low` and `dsa_high` to each bound in
#' turn, keeping the others at their base value, and runs the model. All runs
#' are evaluated together.
#'
#' @param model A `pex_model`.
#'
#' @return An object of class `pex_dsa`: a list with the `model`, the `base`
#'   results (`strategy`, `cost`, `qaly`, `ly`) and `runs`, a data frame with
#'   `parameter`, `description`, `bound` (`"low"` or `"high"`), `value`,
#'   `strategy`, `cost`, `qaly` and `ly`. Use [pex_tornado()].
#' @seealso [pex_dsa_fill_ranges()]
#' @export
#'
#' @examples
#' dsa <- pex_run_dsa(pex_example("sick_sicker"))
#' head(pex_tornado(dsa, intervention = "B"))
pex_run_dsa <- function(model) {
  .pex_assert_model(model)
  chk <- .pex_check_and_run(model)
  .pex_stop_on_errors(chk$checks)
  p <- model$parameters
  var <- which(is.finite(p$dsa_low) & is.finite(p$dsa_high))
  if (length(var) == 0L) {
    stop("No parameter has both a DSA low and high value. Add them to the ",
         "parameters table or use pex_dsa_fill_ranges().", call. = FALSE)
  }
  base <- .pex_base_values(model)
  nr <- 2L * length(var)
  pm <- matrix(base, nr, length(base), byrow = TRUE, dimnames = list(NULL, names(base)))
  bound <- rep(c("low", "high"), length(var))
  par_idx <- rep(var, each = 2L)
  value <- ifelse(bound == "low", p$dsa_low[par_idx], p$dsa_high[par_idx])
  pm[cbind(seq_len(nr), par_idx)] <- value
  labels <- paste0("DSA run with ", p$name[par_idx], " = ", format(value, digits = 6),
                   " (", bound, ")")
  out <- .pex_engine(.pex_prepare(model), pm, run_labels = labels)
  K <- length(model$strategies$name)
  runs <- data.frame(parameter = rep(p$name[par_idx], each = K),
                     description = rep(p$description[par_idx], each = K),
                     bound = rep(bound, each = K), value = rep(value, each = K),
                     strategy = rep(model$strategies$name, nr),
                     cost = as.vector(t(out$cost)), qaly = as.vector(t(out$qaly)),
                     ly = as.vector(t(out$ly)), stringsAsFactors = FALSE)
  b <- chk$out
  base_df <- data.frame(strategy = model$strategies$name, cost = unname(b$cost[1L, ]),
                        qaly = unname(b$qaly[1L, ]), ly = unname(b$ly[1L, ]),
                        stringsAsFactors = FALSE)
  structure(list(model = model, base = base_df, runs = runs), class = "pex_dsa")
}

#' Tornado diagram data from a DSA
#'
#' Summarizes a [pex_run_dsa()] result for one intervention against a
#' comparator, sorted by how much each parameter moves the outcome.
#'
#' @param dsa A `pex_dsa` object.
#' @param intervention Strategy of interest.
#' @param comparator Comparator strategy; defaults to the model setting.
#' @param outcome `"inmb"` (incremental net monetary benefit, the default),
#'   `"icer"`, `"inc_cost"` or `"inc_qaly"`. ICERs are `NA` when the
#'   incremental QALYs are 0, and an ICER tornado can mislead when the
#'   incremental QALYs change sign.
#' @param wtp Threshold for the INMB; defaults to the model setting.
#'
#' @return A data frame with `parameter`, `description`, `low_value`,
#'   `high_value`, `low_result`, `high_result`, `base_result` and `range`,
#'   sorted by decreasing `range`.
#' @export
#'
#' @examples
#' dsa <- pex_run_dsa(pex_example("sick_sicker"))
#' pex_tornado(dsa, intervention = "B", outcome = "inmb", wtp = 100000)
pex_tornado <- function(dsa, intervention, comparator = NULL,
                        outcome = c("inmb", "icer", "inc_cost", "inc_qaly"),
                        wtp = NULL) {
  if (!inherits(dsa, "pex_dsa")) {
    stop("'dsa' must be a pex_dsa object from pex_run_dsa().", call. = FALSE)
  }
  outcome <- match.arg(outcome)
  model <- dsa$model
  comparator <- .pex_comparator(model, comparator)
  wtp <- wtp %||% model$settings$wtp
  strategies <- model$strategies$name
  .pex_assert_strategy(intervention, strategies, "pex_tornado", "intervention")
  .pex_assert_strategy(comparator, strategies, "pex_tornado", "comparator")
  if (identical(intervention, comparator)) {
    stop("pex_tornado(): the intervention must differ from the comparator ('",
         comparator, "').", call. = FALSE)
  }
  metric <- function(ci, qi, cc, qc) {
    dc <- ci - cc
    dq <- qi - qc
    switch(outcome,
           inmb = wtp * dq - dc,
           icer = ifelse(dq == 0, NA_real_, dc / dq),
           inc_cost = dc,
           inc_qaly = dq)
  }
  b <- dsa$base
  base_result <- metric(b$cost[b$strategy == intervention], b$qaly[b$strategy == intervention],
                        b$cost[b$strategy == comparator], b$qaly[b$strategy == comparator])
  r <- dsa$runs
  ri <- r[r$strategy == intervention, ]
  rc <- r[r$strategy == comparator, ]
  res <- metric(ri$cost, ri$qaly, rc$cost, rc$qaly)
  params <- unique(ri$parameter)
  low <- ri$bound == "low"
  out <- data.frame(parameter = params,
                    description = ri$description[low][match(params, ri$parameter[low])],
                    low_value = ri$value[low][match(params, ri$parameter[low])],
                    high_value = ri$value[!low][match(params, ri$parameter[!low])],
                    low_result = res[low][match(params, ri$parameter[low])],
                    high_result = res[!low][match(params, ri$parameter[!low])],
                    base_result = base_result, stringsAsFactors = FALSE)
  out$range <- abs(out$high_result - out$low_result)
  out <- out[order(-out$range, na.last = TRUE), , drop = FALSE]
  rownames(out) <- NULL
  attr(out, "outcome") <- outcome
  attr(out, "intervention") <- intervention
  attr(out, "comparator") <- comparator
  out
}

#' Fill missing DSA ranges from the PSA distributions
#'
#' Sets `dsa_low` and `dsa_high` to the lower and upper quantiles of each
#' parameter's distribution (by default the 2.5% and 97.5% quantiles).
#' Parameters with a `"fixed"` distribution are left unchanged.
#'
#' @param model A `pex_model`.
#' @param level Width of the interval, between 0 and 1.
#' @param overwrite If `TRUE`, replaces existing values; by default only
#'   missing values are filled.
#'
#' @return The model with updated `dsa_low` and `dsa_high`.
#' @export
#'
#' @examples
#' m <- pex_dsa_fill_ranges(pex_example("hiv"))
#' m$parameters[, c("name", "value", "dsa_low", "dsa_high")]
pex_dsa_fill_ranges <- function(model, level = 0.95, overwrite = FALSE) {
  .pex_assert_model(model)
  if (!is.numeric(level) || length(level) != 1L || level <= 0 || level >= 1) {
    stop("'level' must be a number between 0 and 1.", call. = FALSE)
  }
  p <- model$parameters
  a <- (1 - level) / 2
  for (k in which(p$dist != "fixed")) {
    q <- suppressWarnings(.pex_quantile(p[k, ], c(a, 1 - a)))
    if (any(!is.finite(q))) next
    if (overwrite || !is.finite(p$dsa_low[k])) p$dsa_low[k] <- q[1L]
    if (overwrite || !is.finite(p$dsa_high[k])) p$dsa_high[k] <- q[2L]
  }
  model$parameters <- p
  model
}
