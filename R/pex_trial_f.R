# Cost-effectiveness alongside a trial: QALYs from repeated utility
# measurements (D313) and patient-level costs and QALYs bootstrapped, with
# QALYs adjusted for baseline utility (D314).

#' QALYs from repeated utility measurements
#'
#' Computes each patient's QALYs as the area under their utility curve, from
#' repeated measurements such as EQ-5D scores at the visits of a trial
#' (D313): straight lines join the measurements (the trapezoidal rule), from
#' the first to the last. A patient who dies should have a row with a utility
#' of 0 at the time of death. With `group`, it also gives each group's mean
#' QALYs and the difference from the first group, unadjusted and adjusted for
#' baseline utility by regression (Manca, Hawkins and Sculpher, 2005), as
#' baseline utility is part of the area and rarely balanced between arms.
#'
#' @param data A data frame in long format: one row per measurement.
#' @param id,time,utility The names of the columns of the patient, the time
#'   of the measurement in years and the utility.
#' @param group The name of the column of the arm or group, or `NULL`.
#' @param discount A yearly discount rate applied to the utilities before
#'   the area is taken, 0 by default (within a year it seldom matters).
#' @return A data frame with a row per patient (`id`, `group` where given,
#'   `baseline`, the utility at the first measurement, and `qaly`), with the
#'   attribute `summary` when `group` is given: each group's number of
#'   patients and mean QALYs, and the difference from the first group with
#'   its standard error, unadjusted and adjusted for baseline.
#' @references Manca A, Hawkins N, Sculpher MJ. Estimating mean QALYs in
#'   trial-based cost-effectiveness analysis: the importance of controlling
#'   for baseline utility. Health Econ. 2005;14(5):487-496.
#'   \doi{10.1002/hec.944}
#' @seealso [pex_trial_cea()]
#' @export
#' @examples
#' d <- data.frame(id = rep(1:4, each = 3), time = rep(c(0, 0.5, 1), 4),
#'                 utility = c(0.6, 0.7, 0.8, 0.5, 0.5, 0.6,
#'                             0.7, 0.8, 0.9, 0.4, 0.6, 0.7),
#'                 arm = rep(c("A", "B"), each = 6))
#' q <- pex_qaly_auc(d, group = "arm")
#' attr(q, "summary")
pex_qaly_auc <- function(data, id = "id", time = "time", utility = "utility", group = NULL,
                         discount = 0) {
  fn <- "pex_qaly_auc"
  if (!is.data.frame(data)) stop(fn, "(): 'data' must be a data frame.", call. = FALSE)
  cols <- c(id, time, utility, group)
  missing <- setdiff(cols, names(data))
  if (length(missing) > 0L) {
    stop(fn, "(): 'data' has no column ", .pex_q(missing[1L]), ".", call. = FALSE)
  }
  t <- data[[time]]
  u <- data[[utility]]
  if (!is.numeric(t) || !is.numeric(u) || anyNA(t) || anyNA(u) || any(!is.finite(c(t, u)))) {
    stop(fn, "(): the times and utilities must be numbers, none missing.", call. = FALSE)
  }
  if (!is.numeric(discount) || length(discount) != 1L || !is.finite(discount) ||
      discount < 0) {
    stop(fn, "(): 'discount' must be a rate of 0 or more.", call. = FALSE)
  }
  ids <- data[[id]]
  o <- order(as.character(ids), t)
  ids <- ids[o]
  t <- t[o]
  u <- u[o] / (1 + discount)^t
  if (any(duplicated(data.frame(ids, t)))) {
    stop(fn, "(): a patient has two measurements at the same time.", call. = FALSE)
  }
  key <- as.character(ids)
  same <- c(key[-1L] == key[-length(key)], FALSE)
  area <- ifelse(same, (u + c(u[-1L], 0)) / 2 * (c(t[-1L], 0) - t), 0)
  patients <- unique(key)
  out <- data.frame(id = ids[match(patients, key)], stringsAsFactors = FALSE)
  if (!is.null(group)) {
    g <- data[[group]][o]
    one <- tapply(g, key, function(v) length(unique(v)) == 1L)
    if (!all(one)) stop(fn, "(): a patient is in more than one group.", call. = FALSE)
    out$group <- g[match(patients, key)]
  }
  out$baseline <- data[[utility]][o][match(patients, key)]
  out$qaly <- as.vector(tapply(area, factor(key, levels = patients), sum))
  if (!is.null(group)) attr(out, "summary") <- .pex_adjusted_means(out$qaly, out$group,
                                                                    out$baseline)
  out
}

# Each group's number and mean of `y`, and the difference of each group from
# the first, unadjusted and adjusted for `baseline` by least squares (the
# baseline centered, so the intercept is the first group's mean at the mean
# baseline), each with its standard error.
.pex_adjusted_means <- function(y, group, baseline) {
  lv <- unique(group)
  f <- factor(group, levels = lv)
  fit <- function(X) {
    q <- qr(X)
    b <- qr.coef(q, y)
    res <- y - X %*% b
    s2 <- sum(res^2) / max(1, length(y) - ncol(X))
    se <- sqrt(diag(chol2inv(qr.R(q))) * s2)
    list(b = b, se = se)
  }
  D <- stats::model.matrix(~ f)
  plain <- fit(D)
  adj <- fit(cbind(D, baseline = baseline - mean(baseline)))
  k <- seq_along(lv)[-1L]
  data.frame(group = lv, n = as.vector(table(f)), mean = as.vector(tapply(y, f, mean)),
             difference = c(0, plain$b[k]), se = c(NA, plain$se[k]),
             adjusted_difference = c(0, adj$b[k]), adjusted_se = c(NA, adj$se[k]),
             row.names = NULL, stringsAsFactors = FALSE)
}

#' Cost-effectiveness alongside a trial
#'
#' The cost-effectiveness of a trial's arms from each patient's costs and
#' QALYs (D314): the mean costs and QALYs of each arm, with the QALYs adjusted
#' for baseline utility by regression where `baseline` is given (Manca et al.,
#' 2005), and a non-parametric bootstrap within arms (Briggs, Wonderling and
#' Mooney, 1997) for their uncertainty. The bootstrap's means are returned as
#' a PSA made elsewhere ([pex_psa()]), so the acceptability curve, the
#' cost-effectiveness plane and the value of information work on them as on
#' any PSA.
#'
#' @param data A data frame with a row per patient.
#' @param group,cost,qaly The names of the columns of the arm, the total cost
#'   and the QALYs (for example from [pex_qaly_auc()]).
#' @param baseline The name of the column of baseline utility, to adjust the
#'   QALYs for, or `NULL`.
#' @param comparator The arm the others are compared with; the first arm in
#'   the data by default.
#' @param n_boot The number of bootstrap samples.
#' @param seed The random seed of the bootstrap.
#' @param wtp,currency The willingness to pay per QALY and the currency of the
#'   PSA made from the bootstrap.
#' @return A `pex_trial_cea` object: `estimate`, a data frame with each arm's
#'   number of patients, mean cost and (adjusted) mean QALYs, the increments
#'   against the comparator with 95% percentile intervals from the bootstrap,
#'   and the ICER; and `psa`, the bootstrap as a `pex_psa` object.
#' @references Briggs AH, Wonderling DE, Mooney CZ. Pulling cost-effectiveness
#'   analysis up by its bootstraps: a non-parametric approach to confidence
#'   interval estimation. Health Econ. 1997;6(4):327-340.
#'
#'   Ramsey SD, Willke RJ, Glick H, et al. Cost-effectiveness analysis
#'   alongside clinical trials II - an ISPOR Good Research Practices Task
#'   Force report. Value Health. 2015;18(2):161-172.
#'   \doi{10.1016/j.jval.2015.02.001}
#' @seealso [pex_qaly_auc()], [pex_ceac()]
#' @export
#' @examples
#' set.seed(1)
#' d <- data.frame(arm = rep(c("Usual care", "New"), each = 60),
#'                 cost = c(rgamma(60, 4, 0.004), rgamma(60, 4, 0.0033)),
#'                 baseline = runif(120, 0.5, 0.8))
#' d$qaly <- 0.3 + 0.8 * d$baseline + ifelse(d$arm == "New", 0.04, 0) +
#'   rnorm(120, 0, 0.05)
#' x <- pex_trial_cea(d, "arm", "cost", "qaly", baseline = "baseline",
#'                    n_boot = 200)
#' x
#' pex_ceac(x$psa, wtp = c(0, 20000, 50000))
pex_trial_cea <- function(data, group, cost, qaly, baseline = NULL, comparator = NULL,
                          n_boot = 1000, seed = 1, wtp = 20000, currency = "GBP") {
  fn <- "pex_trial_cea"
  if (!is.data.frame(data)) stop(fn, "(): 'data' must be a data frame.", call. = FALSE)
  missing <- setdiff(c(group, cost, qaly, baseline), names(data))
  if (length(missing) > 0L) {
    stop(fn, "(): 'data' has no column ", .pex_q(missing[1L]), ".", call. = FALSE)
  }
  num <- c(cost, qaly, baseline)
  for (v in num) {
    x <- data[[v]]
    if (!is.numeric(x) || anyNA(x) || any(!is.finite(x))) {
      stop(fn, "(): the column ", .pex_q(v), " must hold numbers, none missing.",
           call. = FALSE)
    }
  }
  arms <- unique(as.character(data[[group]]))
  if (length(arms) < 2L) stop(fn, "(): 'data' must have two or more arms.", call. = FALSE)
  if (!is.null(comparator)) {
    if (!comparator %in% arms) {
      stop(fn, "(): 'comparator' must be one of the arms: ",
           paste(.pex_q(arms), collapse = ", "), ".", call. = FALSE)
    }
    arms <- c(comparator, setdiff(arms, comparator))
  }
  g <- factor(as.character(data[[group]]), levels = arms)
  if (any(table(g) < 2L)) stop(fn, "(): every arm needs two or more patients.", call. = FALSE)
  if (!is.numeric(n_boot) || length(n_boot) != 1L || n_boot < 50 || n_boot > 1e5) {
    stop(fn, "(): 'n_boot' must be a number from 50 to 100,000.", call. = FALSE)
  }
  co <- data[[cost]]
  qa <- data[[qaly]]
  ba <- if (is.null(baseline)) NULL else data[[baseline]]
  # Each arm's mean cost, and mean QALYs at the mean baseline of the sample.
  means <- function(i) {
    gi <- g[i]
    mc <- as.vector(tapply(co[i], gi, mean))
    if (is.null(ba)) return(c(mc, as.vector(tapply(qa[i], gi, mean))))
    X <- cbind(stats::model.matrix(~ gi), ba[i] - mean(ba[i]))
    b <- qr.coef(qr(X), qa[i])
    c(mc, b[1L] + c(0, b[seq_along(arms)[-1L]]))
  }
  k <- length(arms)
  est <- means(seq_len(nrow(data)))
  if (!is.null(seed)) set.seed(seed)
  rows <- split(seq_len(nrow(data)), g)
  boot <- t(vapply(seq_len(n_boot), function(b) {
    means(unlist(lapply(rows, function(r) r[sample.int(length(r), replace = TRUE)]),
                 use.names = FALSE))
  }, numeric(2L * k)))
  bc <- boot[, seq_len(k), drop = FALSE]
  bq <- boot[, k + seq_len(k), drop = FALSE]
  ci <- function(m, j) stats::quantile(m[, j] - m[, 1L], c(0.025, 0.975), names = FALSE)
  inc_c <- est[seq_len(k)] - est[1L]
  inc_q <- est[k + seq_len(k)] - est[k + 1L]
  estimate <- data.frame(
    arm = arms, n = as.vector(table(g)), cost = est[seq_len(k)], qaly = est[k + seq_len(k)],
    inc_cost = inc_c, inc_cost_low = c(NA, vapply(seq_len(k)[-1L], \(j) ci(bc, j)[1L], 1)),
    inc_cost_high = c(NA, vapply(seq_len(k)[-1L], \(j) ci(bc, j)[2L], 1)),
    inc_qaly = inc_q, inc_qaly_low = c(NA, vapply(seq_len(k)[-1L], \(j) ci(bq, j)[1L], 1)),
    inc_qaly_high = c(NA, vapply(seq_len(k)[-1L], \(j) ci(bq, j)[2L], 1)),
    icer = c(NA, inc_c[-1L] / inc_q[-1L]), row.names = NULL, stringsAsFactors = FALSE)
  psa <- pex_psa(bc, bq, strategies = arms, wtp = wtp, comparator = arms[1L],
                 currency = currency)
  structure(list(estimate = estimate, psa = psa, adjusted = !is.null(baseline),
                 n_boot = n_boot), class = "pex_trial_cea")
}

#' @export
print.pex_trial_cea <- function(x, ...) {
  e <- x$estimate
  cat("Cost-effectiveness alongside a trial: ", x$n_boot, " bootstrap samples",
      if (x$adjusted) ", QALYs adjusted for baseline utility", "\n", sep = "")
  out <- data.frame(Arm = e$arm, N = e$n, Cost = format(round(e$cost), big.mark = ","),
                    QALYs = format(round(e$qaly, 4)),
                    `Incremental cost (95% CI)` = c("", sprintf(
                      "%s (%s to %s)", format(round(e$inc_cost[-1L]), big.mark = ","),
                      format(round(e$inc_cost_low[-1L]), big.mark = ","),
                      format(round(e$inc_cost_high[-1L]), big.mark = ","))),
                    `Incremental QALYs (95% CI)` = c("", sprintf(
                      "%.4f (%.4f to %.4f)", e$inc_qaly[-1L], e$inc_qaly_low[-1L],
                      e$inc_qaly_high[-1L])),
                    ICER = c("", format(round(e$icer[-1L]), big.mark = ",")),
                    check.names = FALSE)
  print(out, row.names = FALSE)
  invisible(x)
}
