# PExEasy value of information: nested EVPPI, regression checks and the value
# of individualised care (item 127) ------------------------------------------

#' EVPPI by nested Monte Carlo simulation
#'
#' The expected value of partial perfect information of a parameter or group
#' of parameters by two nested loops (item 127), the reference against which
#' the regression estimates of [pex_evppi()] are judged: each of `n_outer`
#' draws of the parameters fixes them, and `n_inner` draws of the other
#' parameters give the net benefit each strategy would then have on average;
#' the EVPPI is the mean over the outer draws of the best of these, less the
#' best overall mean. It runs the model `n_outer * n_inner` times, so it suits
#' cohort models of moderate size; a few inner draws bias it upwards.
#'
#' The other parameters are drawn as the PSA draws them, independently of the
#' chosen ones: the chosen parameters cannot be correlated with others, share
#' a Dirichlet group or a set of samples with them, or be in a constraint
#' with them.
#'
#' @param model A cohort `pex_model`.
#' @param parameters The names of the parameters (one group).
#' @param n_outer,n_inner The numbers of outer and inner draws.
#' @param wtp The willingness-to-pay threshold; the model's by default.
#' @param seed The random seed; the session's random numbers are restored
#'   afterwards.
#' @param scenario Optional name of a scenario of the model to run.
#' @param progress Optional function of the outer draws done and their
#'   number.
#'
#' @return A data frame with `parameter` (the names joined by `" + "`),
#'   `evppi`, `se` (the Monte Carlo standard error over the outer draws, of
#'   each draw's gain over the strategy best on average), `n_outer` and
#'   `n_inner`, with the attribute `wtp`.
#' @seealso [pex_evppi()]
#' @export
#'
#' @examples
#' pex_evppi_nested(pex_example("hiv"), "rr_comb", n_outer = 20, n_inner = 100)
pex_evppi_nested <- function(model, parameters, n_outer = 100L, n_inner = 1000L, wtp = NULL,
                             seed = 12345L, scenario = NULL, progress = NULL) {
  fn <- "pex_evppi_nested"
  refuse <- function(...) stop(fn, "(): ", ..., call. = FALSE)
  model <- .pex_read_model(model, fn, analysis = TRUE)
  if (!model$type %in% c("markov", "psm", "decision_tree")) {
    refuse("the nested EVPPI runs the model many times; it is for cohort models and trees.")
  }
  n_outer <- .pex_check_n(n_outer, "n_outer", max = 1e5)
  n_inner <- .pex_check_n(n_inner, "n_inner", max = 1e6)
  .pex_check_seed(seed, fn)
  wtp <- wtp %||% model$settings$wtp
  if (!is.numeric(wtp) || length(wtp) != 1L || !is.finite(wtp) || wtp < 0) {
    refuse("'wtp' must be a number of at least 0.")
  }
  p <- model$parameters
  if (!is.character(parameters) || length(parameters) == 0L || anyNA(parameters)) {
    refuse("'parameters' must name parameters.")
  }
  unknown <- setdiff(parameters, p$name)
  if (length(unknown) > 0L) refuse(.pex_q(unknown[1L]), " is not a parameter of the model.")
  fixed <- parameters[p$dist[match(parameters, p$name)] == "fixed"]
  if (length(fixed) > 0L) refuse(.pex_q(fixed[1L]), " has no distribution.")
  linked <- function(a, b, what) {
    hit <- (a %in% parameters & !b %in% parameters) | (b %in% parameters & !a %in% parameters)
    if (any(hit)) {
      refuse("the chosen parameters are ", what, " other parameters, so the others cannot ",
             "be drawn independently of them.")
    }
  }
  linked(model$correlations$parameter_1, model$correlations$parameter_2, "correlated with")
  cs <- model$constraints
  if (!is.null(cs)) linked(cs$lower, cs$upper, "in constraints with")
  dg <- model$dirichlet
  for (g in unique(dg$group)) {
    members <- dg$parameter[dg$group == g]
    if (any(members %in% parameters) && !all(members %in% parameters)) {
      refuse("choose all the parameters of the Dirichlet group ", .pex_q(g), " or none.")
    }
  }
  sm <- model$samples
  for (set in unique(sm$set)) {
    members <- unique(sm$parameter[sm$set == set])
    if (any(members %in% parameters) && !all(members %in% parameters)) {
      refuse("choose all the parameters of the set of samples ", .pex_q(set), " or none.")
    }
  }
  run_model <- .pex_psa_begin(model, scenario, fn)$model
  restore <- .pex_keep_random()
  on.exit(restore(), add = TRUE)
  set.seed(seed)
  outer <- pex_sample_parameters(run_model, n_outer)[, parameters, drop = FALSE]
  prep <- .pex_prepare(run_model)
  K <- length(run_model$strategies$name)
  means <- matrix(0, n_outer, K)
  per_chunk <- max(1L, floor(5000 / n_inner))
  done <- 0L
  for (block in split(seq_len(n_outer), ceiling(seq_len(n_outer) / per_chunk))) {
    pm <- pex_sample_parameters(run_model, n_inner * length(block), seed = NULL)
    pm[, parameters] <- outer[rep(block, each = n_inner), , drop = FALSE]
    out <- .pex_engine(prep, pm, run_labels = \(r) paste("Nested EVPPI run", r))
    nb <- wtp * out$qaly - out$cost
    group <- rep(seq_along(block), each = n_inner)
    means[block, ] <- rowsum(nb, group) / n_inner
    done <- done + length(block)
    if (is.function(progress)) progress(done, n_outer)
  }
  # Each outer draw's gain over the strategy best on average: their mean is
  # the EVPPI, their spread its standard error.
  gain <- apply(means, 1L, max) - means[, which.max(colMeans(means))]
  out <- data.frame(parameter = paste(parameters, collapse = " + "), evppi = max(mean(gain), 0),
                    se = stats::sd(gain) / sqrt(n_outer), n_outer = n_outer, n_inner = n_inner,
                    stringsAsFactors = FALSE)
  structure(out, wtp = wtp)
}

#' Check the regressions of the EVPPI and EVSI
#'
#' The regression that [pex_evppi()] (or, with a `design`, [pex_evsi()] for one
#' size of study) fits to estimate the value of information, with its fitted
#' values, residuals and share of the net benefit's variance it explains
#' (item 127). Residuals that follow a pattern against the fitted values, or
#' a normal plot far from a straight line in the middle, point to a
#' regression that does not follow the net benefit; a small explained share
#' is expected, as the other parameters vary too.
#'
#' @inheritParams pex_evsi
#' @param parameters The parameter or group of parameters (EVPPI), or those
#'   the study informs (EVSI).
#' @param design Optional: a study's design as in [pex_evsi()], to check its
#'   regression on the study's statistic.
#' @param n For a design, the number of people of the study, one number.
#'
#' @return A list of class `pex_voi_check`: `fitted` and `residuals`
#'   (matrices with a column per strategy against the comparator), `r2` (each
#'   column's explained share of variance) and `label`. `plot()` draws the
#'   residuals against the fitted values and their normal quantiles, for each
#'   strategy (up to three).
#' @seealso [pex_evppi()], [pex_evsi()]
#' @export
#'
#' @examples
#' psa <- pex_run_psa(pex_example("hiv"), n_sim = 500, seed = 1)
#' chk <- pex_voi_check(psa, "rr_comb")
#' chk$r2
#' plot(chk)
pex_voi_check <- function(psa, parameters, design = NULL, n = 100, sd = NULL, wtp = NULL,
                          seed = psa$seed, followup = NULL, rate = NULL) {
  fn <- "pex_voi_check"
  .pex_assert_psa(psa)
  model <- psa$model
  wtp <- wtp %||% model$settings$wtp
  if (!is.numeric(wtp) || length(wtp) != 1L || !is.finite(wtp) || wtp < 0) {
    stop(fn, "(): 'wtp' must be a number of at least 0.", call. = FALSE)
  }
  unknown <- setdiff(parameters, colnames(psa$params))
  if (!is.character(parameters) || length(parameters) == 0L || length(unknown) > 0L) {
    stop(fn, "(): 'parameters' must name parameters of the PSA.", call. = FALSE)
  }
  nmb <- wtp * psa$qaly - psa$cost
  ic <- match(.pex_comparator(model), psa$strategies)
  inb <- nmb[, -ic, drop = FALSE] - nmb[, ic]
  x <- psa$params[, parameters, drop = FALSE]
  if (is.null(design)) {
    xs <- x[, .pex_evppi_varying(psa$params, parameters), drop = FALSE]
    fit <- if (ncol(xs) == 0L) {
      matrix(colMeans(inb), nrow(inb), ncol(inb), byrow = TRUE)
    } else if (ncol(xs) == 1L) {
      .pex_smooth_fit(xs[, 1L], inb)
    } else if (ncol(xs) <= 4L) {
      .pex_tensor_fit(xs, inb)
    } else {
      .pex_gp_fit(xs, inb)
    }
    label <- paste("EVPPI of", paste(parameters, collapse = " + "))
  } else {
    design <- .pex_match_arg(design, "design", fn)
    if (!is.numeric(n) || length(n) != 1L || !is.finite(n) || n < 1 || n != round(n)) {
      stop(fn, "(): 'n' must be one whole number of at least 1.", call. = FALSE)
    }
    if (length(parameters) != .pex_evsi_groups[[design]]) {
      stop(fn, "(): the design ", .pex_q(design), " informs ", .pex_evsi_groups[[design]],
           " parameter(s).", call. = FALSE)
    }
    followup <- if (design %in% .pex_evsi_followup_designs) followup %||% 1
    restore <- .pex_keep_random()
    on.exit(restore(), add = TRUE)
    if (!is.null(seed)) .pex_seed_past(seed, .pex_psa_draws(psa, model))
    u <- matrix(stats::runif(length(x)), nrow(x), ncol(x))
    stat <- .pex_evsi_statistic(design, n, x, u, sd, followup, rate)
    fit <- .pex_evsi_fit(design, stat, inb, FALSE, n, nrow(x))
    label <- paste0("EVSI of a study of ", n, " (", .pex_evsi_labels[[design]], ")")
  }
  rows <- seq_len(nrow(fit))
  res <- inb[rows, , drop = FALSE] - fit
  r2 <- 1 - colSums(res^2) / colSums(sweep(inb[rows, , drop = FALSE], 2L,
                                           colMeans(inb[rows, , drop = FALSE]))^2)
  colnames(fit) <- colnames(res) <- names(r2) <- psa$strategies[-ic]
  structure(list(fitted = fit, residuals = res, r2 = r2, label = label),
            class = "pex_voi_check")
}

#' @export
plot.pex_voi_check <- function(x, ...) {
  k <- min(3L, ncol(x$fitted))
  op <- graphics::par(mfrow = c(k, 2L))
  on.exit(graphics::par(op))
  graphics::par(cex = 1)
  for (j in seq_len(k)) {
    f <- x$fitted[, j]
    r <- x$residuals[, j]
    name <- colnames(x$fitted)[j]
    .pex_par(c(4.3, 4.5, 2.5, 1))
    .pex_frame(range(f), range(r), paste0(name, ": residuals (R2 ",
                                          format(round(x$r2[j], 3), nsmall = 3), ")"),
               "Fitted incremental net benefit", "Residual")
    graphics::abline(h = 0, col = .pex_ink[["axis"]])
    graphics::points(f, r, pch = 16, cex = 0.5,
                     col = grDevices::adjustcolor(.pex_palette()[1L], alpha.f = 0.35))
    qq <- stats::qqnorm(r, plot.it = FALSE)
    .pex_frame(range(qq$x), range(qq$y), paste0(name, ": normal plot of the residuals"),
               "Normal quantile", "Residual")
    graphics::points(qq$x, qq$y, pch = 16, cex = 0.5,
                     col = grDevices::adjustcolor(.pex_palette()[2L], alpha.f = 0.35))
    graphics::abline(stats::median(r), stats::IQR(r) / 1.349, col = .pex_ink[["secondary"]],
                     lty = 2)
  }
  invisible(x)
}

#' Expected value of individualised care
#'
#' The value of choosing each subgroup's best strategy instead of the one best
#' for everyone (item 127; Basu and Meltzer 2007): the weighted mean over the
#' subgroups of their best net benefit, less the best weighted mean net
#' benefit of one strategy for all. With a PSA of every subgroup
#' ([pex_run_psa_subgroups()]), the net benefits are the samples' means, and
#' the value of individualised care with perfect information on the
#' parameters is given too: the mean over the samples of the subgroups' best
#' net benefits, less the same best mean.
#'
#' @param x The result of [pex_run_subgroups()] or [pex_run_psa_subgroups()].
#' @param wtp The willingness-to-pay threshold; the model's by default.
#'
#' @return A list of class `pex_evic`: `evic` (per person), `evic_perfect`
#'   (with a PSA, the value with perfect information too, else `NA`),
#'   `subgroups` (each subgroup's `weight`, `best` strategy and the net
#'   benefit of its best strategy and of the strategy best for all) and
#'   `best_for_all`.
#' @seealso [pex_run_subgroups()]
#' @export
#'
#' @examples
#' pex_evic(pex_run_subgroups(pex_example("lines_psm")))
pex_evic <- function(x, wtp = NULL) {
  fn <- "pex_evic"
  if (!inherits(x, c("pex_subgroups", "pex_psa_subgroups"))) {
    stop(fn, "(): 'x' must come from pex_run_subgroups() or pex_run_psa_subgroups().",
         call. = FALSE)
  }
  model <- x$model
  wtp <- wtp %||% model$settings$wtp
  if (!is.numeric(wtp) || length(wtp) != 1L || !is.finite(wtp) || wtp < 0) {
    stop(fn, "(): 'wtp' must be a number of at least 0.", call. = FALSE)
  }
  perfect <- NA_real_
  if (inherits(x, "pex_subgroups")) {
    groups <- model$subgroups$name
    r <- x$runs[x$runs$subgroup %in% groups, , drop = FALSE]
    strategies <- unique(r$strategy)
    nb <- matrix(NA_real_, length(groups), length(strategies),
                 dimnames = list(groups, strategies))
    nb[cbind(match(r$subgroup, groups), match(r$strategy, strategies))] <- wtp * r$qaly - r$cost
    w <- r$weight[match(groups, r$subgroup)]
    w[is.na(w)] <- 1
  } else {
    groups <- names(x$weights)
    w <- unname(x$weights)
    runs <- x$runs[groups]
    strategies <- runs[[1L]]$strategies
    nb_samples <- lapply(runs, \(p) wtp * p$qaly - p$cost)
    nb <- t(vapply(nb_samples, colMeans, numeric(length(strategies))))
    dimnames(nb) <- list(groups, strategies)
    w_norm <- w / sum(w)
    best_each <- Reduce(`+`, Map(\(m, wg) wg * apply(m, 1L, max), nb_samples, w_norm))
    perfect <- mean(best_each) - max(colSums(nb * w_norm))
  }
  if (length(groups) < 2L) stop(fn, "(): individualised care needs two or more subgroups.",
                                call. = FALSE)
  w <- w / sum(w)
  all_best <- strategies[which.max(colSums(nb * w))]
  each_best <- strategies[max.col(nb, ties.method = "first")]
  evic <- sum(w * apply(nb, 1L, max)) - max(colSums(nb * w))
  structure(list(
    evic = max(evic, 0), evic_perfect = perfect, best_for_all = all_best, wtp = wtp,
    subgroups = data.frame(subgroup = groups, weight = w, best = each_best,
                           nb_best = apply(nb, 1L, max), nb_for_all = nb[, all_best],
                           stringsAsFactors = FALSE)), class = "pex_evic")
}

#' @export
print.pex_evic <- function(x, ...) {
  cat("Expected value of individualised care at a threshold of",
      format(x$wtp, big.mark = ","), "per QALY\n")
  cat("Per person:", format(signif(x$evic, 4), big.mark = ","), "\n")
  if (is.finite(x$evic_perfect)) {
    cat("With perfect information on the parameters too:",
        format(signif(x$evic_perfect, 4), big.mark = ","), "\n")
  }
  cat("Best for everyone:", x$best_for_all, "\n")
  s <- x$subgroups
  print(data.frame(Subgroup = s$subgroup, Weight = round(s$weight, 3), Best = s$best,
                   `Its net benefit` = format(round(s$nb_best), big.mark = ","),
                   `With the best for all` = format(round(s$nb_for_all), big.mark = ","),
                   check.names = FALSE), row.names = FALSE, right = FALSE)
  invisible(x)
}

#' Part of a PSA, and the values of its outputs
#'
#' `pex_psa_subset()` keeps some samples of a PSA (item 178): those where an
#' input or an output meets a condition, such as the samples in which a
#' relative risk is above 0.6, to analyse the results of that part, or the
#' first samples, to try a slow analysis (an EVPPI of a large group, an EVSI)
#' on fewer of them. Every PSA analysis takes the result. `pex_psa_values()`
#' gives the samples of an output of a strategy, or of its difference from
#' another, for a plot or [pex_fit_distribution()], which fits distributions
#' to them.
#'
#' @param psa A PSA from [pex_run_psa()] or [pex_psa()].
#' @param rows The samples to keep: whole numbers, or `TRUE` and `FALSE` for
#'   each sample.
#' @param outcome `"cost"`, `"qaly"`, `"ly"` (life years) or `"nmb"` (net
#'   monetary benefit at `wtp`).
#' @param strategy A strategy of the PSA; by default the first that is not the
#'   comparator.
#' @param comparator With a comparator, the difference of the strategy's
#'   output from the comparator's; `NULL` for the strategy's own values.
#' @param wtp The threshold of the net monetary benefit; by default the
#'   model's.
#'
#' @return `pex_psa_subset()`: a PSA of the samples kept. `pex_psa_values()`:
#'   a numeric vector, a value per sample.
#' @seealso [pex_run_psa()], [pex_fit_distribution()]
#' @export
#'
#' @examples
#' psa <- pex_run_psa(pex_example("hiv"), n_sim = 500, seed = 1)
#' high <- pex_psa_subset(psa, psa$params[, "rr_comb"] > 0.55)
#' pex_evpi(high, wtp = 6300)
#' costs <- pex_psa_values(psa, "cost", "Combination")
#' pex_fit_distribution(costs)
pex_psa_subset <- function(psa, rows) {
  fn <- "pex_psa_subset"
  if (!inherits(psa, "pex_psa")) stop(fn, "(): 'psa' must be a PSA.", call. = FALSE)
  n <- nrow(psa$cost)
  if (is.logical(rows)) {
    if (length(rows) != n || anyNA(rows)) {
      stop(fn, "(): 'rows' must give TRUE or FALSE for each of the ", n, " samples.",
           call. = FALSE)
    }
    rows <- which(rows)
  }
  if (!is.numeric(rows) || anyNA(rows) || any(rows != round(rows)) || any(rows < 1 | rows > n) ||
      anyDuplicated(rows)) {
    stop(fn, "(): 'rows' must be samples of the PSA, 1 to ", n, ", each once.", call. = FALSE)
  }
  if (length(rows) < 2L) stop(fn, "(): keep two samples or more.", call. = FALSE)
  rows <- as.integer(rows)
  cut <- function(x) {
    if (is.matrix(x) || is.data.frame(x)) {
      if (nrow(x) == n) return(x[rows, , drop = FALSE])
    } else if (is.array(x) && dim(x)[1L] == n) {
      idx <- c(list(rows), rep(list(TRUE), length(dim(x)) - 1L))
      return(do.call(`[`, c(list(x), idx, list(drop = FALSE))))
    } else if (is.list(x) && !is.data.frame(x)) {
      return(lapply(x, cut))
    }
    x
  }
  # The samples the PSA drew, past which a study's random numbers start
  # (.pex_psa_draws()), also once it is cut (D417).
  drawn <- psa$drawn %||% n
  keep <- setdiff(names(psa), c("model", "checks", "drawn"))
  for (nm in keep) psa[[nm]] <- cut(psa[[nm]])
  psa$n_sim <- length(rows)
  psa$drawn <- drawn
  psa
}

#' @rdname pex_psa_subset
#' @export
pex_psa_values <- function(psa, outcome = c("cost", "qaly", "ly", "nmb"), strategy = NULL,
                           comparator = NULL, wtp = NULL) {
  fn <- "pex_psa_values"
  if (!inherits(psa, "pex_psa")) stop(fn, "(): 'psa' must be a PSA.", call. = FALSE)
  outcome <- match.arg(outcome)
  strategies <- psa$strategies
  strategy <- strategy %||% setdiff(strategies, .pex_comparator(psa$model))[1L]
  .pex_assert_strategy(strategy, strategies, fn, "strategy")
  wtp <- wtp %||% psa$model$settings$wtp
  value <- function(s) {
    i <- match(s, strategies)
    switch(outcome, nmb = wtp * psa$qaly[, i] - psa$cost[, i],
           ly = if (is.null(psa$ly)) stop(fn, "(): this PSA has no life years.", call. = FALSE)
           else psa$ly[, i], psa[[outcome]][, i])
  }
  v <- value(strategy)
  if (!is.null(comparator)) {
    .pex_assert_strategy(comparator, strategies, fn, "comparator")
    v <- v - value(comparator)
  }
  unname(v)
}

#' The value of learning inputs for estimating an output
#'
#' The expected fall in the variance of an output, such as a strategy's
#' incremental net benefit or its incremental cost, if some inputs were
#' known (item 172): the variance of the output's expected value given the
#' inputs, estimated by the same regressions as [pex_evppi()] (Jackson et
#' al. 2019). Where the EVPPI values information for a decision, this values
#' it for an estimate, such as the budget impact or the incremental cost, with
#' no decision involved.
#'
#' @inheritParams pex_evppi
#' @param outcome `"inmb"` (incremental net monetary benefit against the
#'   comparator, at `wtp`), `"inc_cost"`, `"inc_qaly"`, `"cost"` or `"qaly"`
#'   (the strategy's own).
#' @param strategy A strategy; by default the first that is not the
#'   comparator.
#'
#' @return A data frame with `parameter`, `n_parameters`, `variance_reduction`
#'   (in the output's squared units) and `share` (of the output's variance),
#'   the largest first, with attributes `outcome`, `strategy` and `variance`.
#' @references Jackson CH, Baio G, Heath A, Strong M, Welton NJ, Wilson ECF.
#'   Value of information analysis in models to inform health policy. Annu
#'   Rev Stat Appl. 2022;9:95-118.
#' @seealso [pex_evppi()]
#' @export
#'
#' @examples
#' psa <- pex_run_psa(pex_example("hiv"), n_sim = 1000, seed = 1)
#' pex_evppi_variance(psa, outcome = "inc_cost",
#'                    parameters = c("rr_comb", "c_med_A", "c_med_C"))
pex_evppi_variance <- function(psa, outcome = c("inmb", "inc_cost", "inc_qaly", "cost", "qaly"),
                               parameters = NULL, strategy = NULL, wtp = NULL) {
  fn <- "pex_evppi_variance"
  .pex_assert_psa(psa)
  outcome <- match.arg(outcome)
  model <- psa$model
  comparator <- .pex_comparator(model)
  strategy <- strategy %||% setdiff(psa$strategies, comparator)[1L]
  y <- switch(outcome,
              inmb = pex_psa_values(psa, "nmb", strategy, comparator, wtp),
              inc_cost = pex_psa_values(psa, "cost", strategy, comparator),
              inc_qaly = pex_psa_values(psa, "qaly", strategy, comparator),
              cost = pex_psa_values(psa, "cost", strategy),
              qaly = pex_psa_values(psa, "qaly", strategy))
  if (stats::var(y) == 0) stop(fn, "(): the output does not vary in this PSA.", call. = FALSE)
  n <- length(y)
  if (is.null(parameters)) parameters <- .pex_evppi_targets(model, n)$targets
  if (is.character(parameters)) parameters <- as.list(unname(parameters))
  groups <- lapply(parameters, unique)
  calcs <- intersect(setdiff(unlist(groups), model$parameters$name), model$calculations$name)
  unknown <- setdiff(unlist(groups), c(model$parameters$name, calcs))
  if (length(unknown) > 0L) {
    stop(fn, "(): ", .pex_q(unknown[1L]), " is not a parameter of the model.", call. = FALSE)
  }
  inputs <- psa$params
  if (length(calcs) > 0L) inputs <- cbind(inputs, .pex_psa_calculations(psa, calcs, fn))
  labels <- names(parameters) %||% character(length(groups))
  unnamed <- is.na(labels) | !nzchar(labels)
  labels[unnamed] <- vapply(groups[unnamed], paste, "", collapse = " + ")
  reduction <- vapply(groups, function(g) {
    xs <- inputs[, .pex_evppi_varying(inputs, g), drop = FALSE]
    d <- ncol(xs)
    if (d == 0L) return(0)
    fit <- if (d == 1L) .pex_smooth_fit(xs[, 1L], matrix(y)) else if (d <= 4L)
      .pex_tensor_fit(xs, matrix(y)) else .pex_gp_fit(xs, matrix(y))
    stats::var(as.vector(fit))
  }, numeric(1))
  total <- stats::var(y)
  out <- data.frame(parameter = labels, n_parameters = lengths(groups),
                    variance_reduction = pmin(reduction, total),
                    share = pmin(reduction / total, 1))
  out <- out[order(-out$variance_reduction), , drop = FALSE]
  rownames(out) <- NULL
  structure(out, outcome = outcome, strategy = strategy, variance = total)
}

#' Net benefit as a function of one or two inputs, from the PSA
#'
#' Fits the PSA's net monetary benefit of each strategy against one or two
#' inputs with the regressions of [pex_evppi()] (item 174): the expected net
#' benefit given the inputs, the others averaged over their uncertainty, as a
#' one-way or two-way sensitivity analysis drawn from the PSA without running
#' the model again (a metamodel). With one input, `plot()` draws each
#' strategy's curve; with two, each sample at its two values, colored by the
#' strategy the metamodel finds best there.
#'
#' @inheritParams pex_evppi
#' @param parameters One or two parameters (or calculations that do not change
#'   over the cycles).
#' @param x A result of `pex_metamodel()`.
#' @param ... Not used.
#'
#' @return A data frame of class `pex_metamodel` with a row per sample: the
#'   inputs, then each strategy's expected net benefit given them, and `best`,
#'   the strategy with the highest; attributes `parameters`, `strategies` and
#'   `wtp`.
#' @seealso [pex_evppi()], [pex_run_dsa()]
#' @export
#'
#' @examples
#' psa <- pex_run_psa(pex_example("hiv"), n_sim = 1000, seed = 1)
#' mm <- pex_metamodel(psa, "rr_comb", wtp = 6300)
#' plot(mm)
pex_metamodel <- function(psa, parameters, wtp = NULL) {
  fn <- "pex_metamodel"
  .pex_assert_psa(psa)
  model <- psa$model
  if (!is.character(parameters) || !length(parameters) %in% 1:2 || anyDuplicated(parameters)) {
    stop(fn, "(): 'parameters' must be one or two names.", call. = FALSE)
  }
  calcs <- intersect(setdiff(parameters, model$parameters$name), model$calculations$name)
  unknown <- setdiff(parameters, c(model$parameters$name, calcs))
  if (length(unknown) > 0L) {
    stop(fn, "(): ", .pex_q(unknown[1L]), " is not a parameter of the model.", call. = FALSE)
  }
  inputs <- psa$params
  if (length(calcs) > 0L) inputs <- cbind(inputs, .pex_psa_calculations(psa, calcs, fn))
  xs <- inputs[, parameters, drop = FALSE]
  if (any(apply(xs, 2L, stats::sd) == 0)) {
    stop(fn, "(): the inputs must vary in the PSA.", call. = FALSE)
  }
  wtp <- wtp %||% model$settings$wtp
  nmb <- wtp * psa$qaly - psa$cost
  fit <- if (ncol(xs) == 1L) .pex_smooth_fit(xs[, 1L], nmb) else .pex_tensor_fit(xs, nmb)
  fit <- matrix(fit, nrow(nmb), dimnames = list(NULL, psa$strategies))
  out <- data.frame(xs, fit, check.names = FALSE)
  out$best <- psa$strategies[max.col(fit, ties.method = "first")]
  structure(out, parameters = parameters, strategies = psa$strategies, wtp = wtp,
            class = c("pex_metamodel", "data.frame"))
}

#' @rdname pex_metamodel
#' @export
plot.pex_metamodel <- function(x, ...) {
  pars <- attr(x, "parameters")
  st <- attr(x, "strategies")
  op <- .pex_par(c(4.3 + 1.2, 5, 2.5, 1))
  on.exit(graphics::par(op))
  if (length(pars) == 1L) {
    o <- order(x[[pars]])
    y <- as.matrix(x[o, st, drop = FALSE])
    .pex_frame(range(x[[pars]]), range(y), "Expected net benefit given the input",
               pars, paste0("Net monetary benefit (WTP ", format(attr(x, "wtp"), big.mark = ","),
                            ")"))
    for (k in seq_along(st)) {
      graphics::lines(x[[pars]][o], y[, k], col = .pex_series_col(k), lwd = 2)
    }
    .pex_legend(legend = st, col = .pex_series_col(seq_along(st)), lwd = 2,
                ncol = min(length(st), 4L))
  } else {
    col <- .pex_series_col(match(x$best, st))
    .pex_frame(range(x[[pars[1L]]]), range(x[[pars[2L]]]), "The best strategy given two inputs",
               pars[1L], pars[2L])
    graphics::points(x[[pars[1L]]], x[[pars[2L]]], pch = 16, cex = 0.6,
                     col = grDevices::adjustcolor(col, alpha.f = 0.6))
    shown <- unique(match(x$best, st))
    .pex_legend(legend = st[shown], col = .pex_series_col(shown), pch = 16,
                ncol = min(length(shown), 4L))
  }
  invisible(x)
}
