# PExEasy value of information: nested EVPPI, regression checks and the value
# of individualized care (item 127) ------------------------------------------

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

#' Expected value of individualized care
#'
#' The value of choosing each subgroup's best strategy instead of the one best
#' for everyone (item 127; Basu and Meltzer 2007): the weighted mean over the
#' subgroups of their best net benefit, less the best weighted mean net
#' benefit of one strategy for all. With a PSA of every subgroup
#' ([pex_run_psa_subgroups()]), the net benefits are the samples' means, and
#' the value of individualized care with perfect information on the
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
  if (length(groups) < 2L) stop(fn, "(): individualized care needs two or more subgroups.",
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
  cat("Expected value of individualized care at a threshold of",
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
