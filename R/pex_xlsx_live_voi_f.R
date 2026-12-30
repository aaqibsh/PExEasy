# The live workbook's value of information (D384, stage 8): the EVPPI by the
# two of PExEasy's methods that Excel computes with formulas, binning (Strong
# and Oakley 2013) for single parameters and a linear regression of the
# incremental net benefits on the parameters (pex_evppi()'s methods "binning"
# and "linear"), over Live PSA's results at the threshold. PExEasy's default
# method, a smooth regression, gives other numbers.

# The most cells the sheet Live EVPPI may have; a larger PSA leaves it out,
# with the reason on About.
.pex_xl_evppi_cells <- 3e6
.pex_xl_evppi_comparisons <- 3e8

# The sheet Live EVPPI of a live workbook with a PSA: the EVPPI per person at
# the threshold of every parameter that varies in the PSA, by binning and by
# a linear regression, and of each parameter group (Parameter groups) by the
# linear regression. `part` is .pex_xl_psa()'s: the samples' ranges on Live
# PSA samples, Live PSA's sheet, its samples' rows and its net benefits'
# columns. Each cell holds PExEasy's own value: pex_evppi()'s for the
# results.
.pex_xl_evppi <- function(model, prep, wb, psa, part) {
  K <- length(prep$strategies)
  if (K < 2L || length(part$cols) == 0L) return(invisible(NULL))
  p <- model$parameters
  params <- psa$params
  n <- nrow(params)
  wtp <- model$settings$wtp
  ic <- match(.pex_comparator(model), prep$strategies)
  others <- setdiff(seq_len(K), ic)
  nmb <- wtp * psa$qaly - psa$cost
  inb <- nmb[, others, drop = FALSE] - nmb[, ic]
  # The targets, as pex_evppi() takes them by default: every parameter with a
  # distribution that varies in the PSA, then each group with a parameter
  # that varies and more samples than the regression's coefficients.
  singles <- .pex_evppi_varying(params, intersect(p$name[p$dist != "fixed"], colnames(params)))
  singles <- intersect(singles, names(part$cols))
  groups <- .pex_parameter_groups(model)$groups
  groups <- lapply(groups, \(g) .pex_evppi_varying(params, intersect(g, names(part$cols))))
  groups <- groups[lengths(groups) > 0L & n > lengths(groups) + 1L]
  if (length(singles) + length(groups) == 0L) return(invisible(NULL))
  # The regression's columns: those lm.fit() keeps (a group whose parameters
  # add up to a constant loses one), in its order.
  kept <- function(x) {
    X <- cbind(1, x)
    fit <- stats::lm.fit(X, inb)
    keep <- sort(fit$qr$pivot[seq_len(fit$rank)])
    list(cols = colnames(x)[setdiff(keep, 1L) - 1L], fit = fit, keep = keep)
  }
  reg <- c(lapply(singles, \(nm) kept(params[, nm, drop = FALSE])),
           lapply(groups, \(g) kept(params[, g, drop = FALSE])))
  bins <- min(round(sqrt(n)), n)
  L1 <- K - 1L
  # Binning orders the samples by counting (RANK and COUNTIF), some n^2
  # comparisons a parameter, which a very large PSA leaves out.
  binning <- 1.5 * as.double(n)^2 * length(singles) <= .pex_xl_evppi_comparisons
  n_bin <- if (binning) length(singles) else 0L
  width <- 1L + L1 + n_bin * (2L + 3L + L1) +
    sum(vapply(seq_along(reg), function(k) {
      d <- length(reg[[k]]$cols)
      (if (k > length(singles)) d else 0L) + 2L * L1 + 1L
    }, 1L))
  if (as.double(width) * n > .pex_xl_evppi_cells) {
    wb$about[["Live EVPPI"]] <- paste0("Left out: the EVPPI of ", n, " samples would need ",
                                       format(width * n, big.mark = ","), " cells.")
    return(invisible(NULL))
  }
  labels <- c(singles, names(groups))
  members <- c(as.list(singles), unname(groups))
  targets <- stats::setNames(members, labels)
  # pex_evppi() orders its results by the EVPPI; the sheet keeps the targets'
  # order.
  by_name <- function(out, nms) out$evppi[match(nms, out$parameter)]
  lin <- by_name(pex_evppi(psa, wtp = wtp, parameters = targets, method = "linear"), labels)
  binned <- if (n_bin > 0L) {
    by_name(pex_evppi(psa, wtp = wtp, parameters = as.list(singles), method = "binning"),
            singles)
  }
  if (length(singles) && !binning) {
    wb$about[["Live EVPPI"]] <- paste0("Binning left out: ordering ", n, " samples of ",
                                       length(singles), " parameters by formulas would take ",
                                       "too long; the linear regression's EVPPI is there.")
  }

  sh <- .pex_xl_new(wb, "Live EVPPI", paste(
    "Live: the EVPPI at the threshold by binning and by a linear regression, two of PExEasy's",
    "methods, over Live PSA's results."))
  r0 <- .pex_xl_heading(sh, "Live EVPPI", c(
    paste("The expected value of partial perfect information per person at the threshold, by two",
          "of pex_evppi()'s methods that formulas compute: binning (Strong and Oakley 2013),",
          "for single parameters, and a linear regression of the incremental net benefits on",
          "the parameters."),
    paste("PExEasy's default method, a smooth regression, follows curves and interactions that",
          "these do not, so its EVPPI differs; the app's EVPPI card gives it."),
    paste("Every number follows the threshold in Settings and Live PSA's results (in Excel,",
          "press F9 after a change to recalculate its data table).")))
  bold <- .pex_xl_style[["bold"]]
  hdr <- .pex_xl_style[["header"]]
  money <- .pex_xl_style[["money"]]
  L <- function(col) .pex_xlsx_columns(col)
  ref <- function(sheet, col, row) paste0(.pex_xl_sheet_name(sheet), "!$", L(col), "$", row)

  # The summary, one row per target.
  T <- length(labels)
  h0 <- r0 + 1L
  .pex_xl_put(sh, h0, 1:5, style = hdr,
              txt = c("Parameter or group", "Parameters in the regression",
                      "EVPPI by binning, per person", "EVPPI by linear regression, per person",
                      "Bins"))
  trow <- h0 + seq_len(T)
  .pex_xl_put(sh, trow, 1L, txt = labels)
  .pex_xl_put(sh, trow, 2L, num = vapply(reg, \(r) length(r$cols), 1L))
  .pex_xl_put(sh, trow[seq_len(n_bin)], 5L, num = bins)
  # Each strategy's mean incremental net benefit (the comparator's 0) and the
  # best on average, which the gaps are measured from.
  m0 <- max(trow) + 2L
  .pex_xl_put(sh, m0, 1L + seq_len(K), style = hdr,
              txt = c(paste0(prep$strategies[ic], " (comparator)"), prep$strategies[others]))
  .pex_xl_put(sh, m0 + 1L, 1L, txt = "Mean incremental net benefit", style = bold)
  .pex_xl_put(sh, m0 + 2L, 1L, txt = "Best on average (number)", style = bold)

  # The samples: each strategy's incremental net benefit, from Live PSA.
  W <- m0 + 4L
  rows <- W + seq_len(n)
  first <- min(rows)
  last <- max(rows)
  rng <- function(col) paste0("$", L(col), "$", first, ":$", L(col), "$", last)
  .pex_xl_put(sh, W, 1L, txt = "Sample", style = hdr)
  .pex_xl_put(sh, rows, 1L, num = seq_len(n))
  inb_cols <- 1L + seq_len(L1)
  .pex_xl_put(sh, W, inb_cols, style = hdr,
              txt = paste0(prep$strategies[others], ": incremental net benefit"))
  ps <- part$sheet
  for (j in seq_len(L1)) {
    .pex_xl_put(sh, rows, inb_cols[j], num = inb[, j], style = money,
                formula = paste0(ref(ps, part$nb_cols[others[j]], part$rows), "-",
                                 ref(ps, part$nb_cols[ic], part$rows)))
  }
  means <- colMeans(inb)
  .pex_xl_put(sh, m0 + 1L, 2L, num = 0, style = money)
  .pex_xl_put(sh, m0 + 1L, 2L + seq_len(L1), num = means, style = money,
              formula = paste0("AVERAGE(", vapply(inb_cols, rng, ""), ")"))
  mean_row <- paste0("$B$", m0 + 1L, ":$", L(1L + K), "$", m0 + 1L)
  jstar <- which.max(c(0, means))
  .pex_xl_put(sh, m0 + 2L, 2L, num = jstar,
              formula = paste0("MATCH(MAX(", mean_row, "),", mean_row, ",0)"))
  star <- paste0("$B$", m0 + 2L)
  # The gap of a sample or bin: the largest of its values (the comparator's
  # 0) less that of the strategy best on average.
  gap_of <- function(vals) {
    paste0("MAX(0,", paste(vals, collapse = ","), ")-CHOOSE(", star, ",0,",
           paste(vals, collapse = ","), ")")
  }
  gap_val <- function(m) apply(cbind(0, m), 1L, max) - cbind(0, m)[, jstar]
  col <- max(inb_cols)
  sample_ref <- function(nm, i) {
    sub("\\$(\\d+):.*$", paste0("$", part$srows[i]), part$cols[[nm]])
  }

  # Binning (single parameters): each sample's place in the order of the
  # parameter (equal values in the order of the samples, as R orders them),
  # its bin, and each bin's size, mean incremental net benefits and gap.
  for (k in seq_len(n_bin)) {
    nm <- singles[k]
    x <- params[, nm]
    pos <- integer(n)
    pos[order(x)] <- seq_len(n)
    bin <- ceiling(pos * bins / n)
    xr <- part$cols[[nm]]
    xs <- vapply(seq_len(n), \(i) sample_ref(nm, i), "")
    xfirst <- sample_ref(nm, 1L)
    c_pos <- col + 1L
    c_bin <- col + 2L
    .pex_xl_put(sh, W, c(c_pos, c_bin), style = hdr,
                txt = paste0(nm, c(": place in order", ": bin")))
    .pex_xl_put(sh, rows, c_pos, num = pos,
                formula = paste0("RANK(", xs, ",", xr, ",1)+COUNTIF(", xfirst, ":",
                                 sub("^.*!", "", xs), ",", xs, ")-1"))
    .pex_xl_put(sh, rows, c_bin, num = bin,
                formula = paste0("ROUNDUP(", L(c_pos), rows, "*", bins, "/", n, ",0)"))
    c_b <- col + 3L
    c_size <- col + 4L
    c_m <- col + 4L + seq_len(L1)
    c_gap <- col + 5L + L1
    brows <- W + seq_len(bins)
    size <- tabulate(bin, bins)
    m <- rowsum(inb, bin, reorder = TRUE) / size
    .pex_xl_put(sh, W, c(c_b, c_size, c_m, c_gap), style = hdr,
                txt = c(paste0(nm, ": bin"), "Samples in the bin",
                        paste0(prep$strategies[others], ": mean incremental net benefit"),
                        "Gap"))
    .pex_xl_put(sh, brows, c_b, num = seq_len(bins))
    .pex_xl_put(sh, brows, c_size, num = size,
                formula = paste0("COUNTIF(", rng(c_bin), ",", L(c_b), brows, ")"))
    for (j in seq_len(L1)) {
      .pex_xl_put(sh, brows, c_m[j], num = m[, j], style = money,
                  formula = paste0("SUMIF(", rng(c_bin), ",", L(c_b), brows, ",",
                                   rng(inb_cols[j]), ")/", L(c_size), brows))
    }
    mcells <- vapply(c_m, \(cc) paste0(L(cc), brows), character(bins))
    mcells <- matrix(mcells, bins, L1)
    .pex_xl_put(sh, brows, c_gap, num = gap_val(m), style = money,
                formula = apply(mcells, 1L, gap_of))
    .pex_xl_put(sh, trow[k], 3L, num = binned[k], style = .pex_xl_style[["result_money"]],
                formula = paste0("SUMPRODUCT($", L(c_size), "$", min(brows), ":$", L(c_size), "$",
                                 max(brows), ",$", L(c_gap), "$", min(brows), ":$", L(c_gap),
                                 "$", max(brows), ")/", n))
    col <- c_gap
  }

  # The linear regression: the parameters' samples side by side (a group's),
  # each strategy's coefficients by LINEST (the intercept first, then one per
  # parameter), each sample's fitted incremental net benefits and its gap.
  for (k in seq_along(reg)) {
    r <- reg[[k]]
    d <- length(r$cols)
    is_group <- k > length(singles)
    if (is_group) {
      c_x <- col + seq_len(d)
      .pex_xl_put(sh, W, c_x, style = hdr, txt = paste0(labels[k], ": ", r$cols))
      for (q in seq_len(d)) {
        .pex_xl_put(sh, rows, c_x[q], num = params[, r$cols[q]],
                    formula = vapply(seq_len(n), \(i) sample_ref(r$cols[q], i), ""))
      }
      xr <- paste0("$", L(min(c_x)), "$", first, ":$", L(max(c_x)), "$", last)
      xcell <- function(q) paste0(L(c_x[q]), rows)
      col <- max(c_x)
    } else {
      xr <- part$cols[[r$cols]]
      xs <- vapply(seq_len(n), \(i) sample_ref(r$cols, i), "")
      xcell <- function(q) xs
    }
    c_coef <- col + seq_len(L1)
    c_fit <- col + L1 + seq_len(L1)
    c_gap <- col + 2L * L1 + 1L
    .pex_xl_put(sh, W, c(c_coef, c_fit, c_gap), style = hdr,
                txt = c(paste0(labels[k], ", ", prep$strategies[others],
                               ": intercept, then a coefficient per parameter"),
                        paste0(prep$strategies[others], ": fitted incremental net benefit"),
                        "Gap"))
    coef <- as.matrix(r$fit$coefficients)[r$keep, , drop = FALSE]
    crows <- W + seq_len(d + 1L)
    fitted <- inb - as.matrix(r$fit$residuals)
    for (j in seq_len(L1)) {
      lin_j <- paste0("LINEST(", rng(inb_cols[j]), ",", xr, ",TRUE,FALSE)")
      # LINEST gives the coefficients last parameter first, then the intercept.
      .pex_xl_put(sh, crows, c_coef[j], num = coef[, j],
                  formula = paste0("INDEX(", lin_j, ",1,", c(d + 1L, d:1), ")"))
      terms <- vapply(seq_len(d), function(q) {
        paste0("+", xcell(q), "*$", L(c_coef[j]), "$", crows[q + 1L])
      }, character(n))
      terms <- matrix(terms, n, d)
      .pex_xl_put(sh, rows, c_fit[j], num = fitted[, j], style = money,
                  formula = paste0("$", L(c_coef[j]), "$", crows[1L],
                                   apply(terms, 1L, paste, collapse = "")))
    }
    fcells <- matrix(vapply(c_fit, \(cc) paste0(L(cc), rows), character(n)), n, L1)
    .pex_xl_put(sh, rows, c_gap, num = gap_val(fitted), style = money,
                formula = apply(fcells, 1L, gap_of))
    .pex_xl_put(sh, trow[k], 4L, num = lin[k], style = .pex_xl_style[["result_money"]],
                formula = paste0("AVERAGE(", rng(c_gap), ")"))
    col <- c_gap
  }
  sh$widths <- c(28, 14, 16, 16, 8, rep(15, max(0L, col - 5L)))
  invisible(sh)
}

# The EVSI ------------------------------------------------------------------------

# The designs Live EVSI computes: those of pex_evsi() that inform one
# parameter.
.pex_xl_evsi_designs <- c("binary", "normal_known", "poisson", "gamma_known", "survival",
                          "trial_survival")

# The EVSI per person of each study size by the Gaussian approximation
# (Jalal and Alarid-Escudero 2018) with a linear regression of the
# incremental net benefits `inb` on the study's parameter `x` (its logarithm
# for the survival designs), as Live EVSI computes it: the study's posterior
# mean of the parameter is its mean plus sqrt(k) times each sample's distance
# from it, k the share of the posterior's precision that the study gives (as
# pex_evsi(method = "gaussian") has it), and the regression read there gives
# the posterior mean net benefits. PExEasy's own method reads a smooth
# regression instead. The gaps are measured from the strategy best on
# average, as on Live EVPPI.
.pex_xl_evsi_linear <- function(design, sizes, x, inb, sd, followup, rate) {
  theta <- if (design %in% c("survival", "trial_survival")) log(x) else x
  mu <- mean(theta)
  v <- stats::var(theta)
  m <- mean(x)
  coef <- as.matrix(stats::lm.fit(cbind(1, theta), inb)$coefficients)
  jstar <- which.max(c(0, colMeans(inb)))
  per_size <- lapply(sizes, function(size) {
    data_var <- switch(design,
      binary = m * (1 - m) / size,
      normal_known = ,
      gamma_known = sd^2 / size,
      poisson = m / (size * followup),
      survival = 1 / (size * (1 - exp(-m * followup))),
      trial_survival = 1 / (size * (1 - exp(-rate * followup))) +
        1 / (size * (1 - exp(-rate * m * followup))))
    k <- v / (v + data_var)
    fitted <- cbind(1, mu + sqrt(k) * (theta - mu)) %*% coef
    g <- cbind(0, fitted)
    gap <- apply(g, 1L, max) - g[, jstar]
    list(data_var = data_var, k = k, fitted = fitted, gap = gap, evsi = mean(gap))
  })
  list(theta = theta, mu = mu, v = v, m = m, coef = coef, jstar = jstar, sizes = per_size)
}

# The sheet Live EVSI of a live workbook given the result `evsi` of
# pex_evsi() on its PSA: the EVSI per person at the threshold of the same
# study (its design, parameter, sizes and the standard deviation, follow-up
# and rate it took, which can be changed) by the Gaussian approximation with
# a linear regression (.pex_xl_evsi_linear()), over Live PSA's results, with
# PExEasy's own EVSI beside it as numbers. A study that informs several
# parameters, or a parameter that does not vary in the PSA, leaves the sheet
# out with the reason on About.
.pex_xl_evsi <- function(model, prep, wb, psa, part, evsi) {
  if (is.null(evsi)) return(invisible(NULL))
  K <- length(prep$strategies)
  design <- attr(evsi, "design")
  par <- attr(evsi, "parameters")
  why <- if (K < 2L) {
    "the model has one strategy"
  } else if (!isTRUE(design %in% .pex_xl_evsi_designs)) {
    paste0("its study (", design, ") informs more than one parameter or is a design of its own, ",
           "which the Gaussian approximation of the workbook does not take")
  } else if (length(par) != 1L || !par %in% names(part$cols)) {
    "its parameter does not vary in the PSA"
  }
  if (!is.null(why)) {
    wb$about[["Live EVSI"]] <- paste0("Left out: the EVSI given, as ", why, ".")
    return(invisible(NULL))
  }
  n <- nrow(psa$params)
  sizes <- evsi$n
  S <- length(sizes)
  L1 <- K - 1L
  if (as.double(n) * (2L + L1 + S * (L1 + 1L)) > .pex_xl_evppi_cells) {
    wb$about[["Live EVSI"]] <- paste0("Left out: the EVSI of ", n, " samples and ", S,
                                      " study sizes would need too many cells.")
    return(invisible(NULL))
  }
  wtp <- model$settings$wtp
  ic <- match(.pex_comparator(model), prep$strategies)
  others <- setdiff(seq_len(K), ic)
  nmb <- wtp * psa$qaly - psa$cost
  inb <- nmb[, others, drop = FALSE] - nmb[, ic]
  x <- psa$params[, par]
  sd <- attr(evsi, "sd")
  followup <- attr(evsi, "followup")
  rate <- attr(evsi, "rate")
  vals <- .pex_xl_evsi_linear(design, sizes, x, inb, sd, followup, rate)
  log_scale <- design %in% c("survival", "trial_survival")
  population <- attr(evsi, "population") %||% 1

  sh <- .pex_xl_new(wb, "Live EVSI", paste(
    "Live: the EVSI of the study at the threshold by the Gaussian approximation with a linear",
    "regression, over Live PSA's results, with PExEasy's EVSI beside it."))
  r0 <- .pex_xl_heading(sh, "Live EVSI", c(
    paste0("The expected value of sample information per person at the threshold of a study (",
           design, ") of ", par, ", by the Gaussian approximation (Jalal and Alarid-Escudero ",
           "2018) with a linear regression of the incremental net benefits on ",
           if (log_scale) paste0("the logarithm of ", par) else par, "."),
    paste0("PExEasy's own EVSI (pex_evsi(method = \"", attr(evsi, "method") %||% "regression",
           "\")) follows curves that a straight line does not, so its numbers, beside, differ."),
    paste("Change a study size or the study's inputs below, the threshold in Settings or the",
          "PSA's results (Live PSA) and the EVSI follows.")))
  bold <- .pex_xl_style[["bold"]]
  hdr <- .pex_xl_style[["header"]]
  money <- .pex_xl_style[["money"]]
  inp <- .pex_xl_style[["input"]]
  L <- function(col) .pex_xlsx_columns(col)
  ref <- function(sheet, col, row) paste0(.pex_xl_sheet_name(sheet), "!$", L(col), "$", row)
  abs_cell <- function(row, col) paste0("$", L(col), "$", row)

  # The study's inputs, and the parameter's mean and its scale's mean and
  # variance.
  i0 <- r0 + 1L
  .pex_xl_put(sh, i0, 1:2, txt = c("Design", design))
  .pex_xl_put(sh, i0 + 1L, 1:2, txt = c("Parameter", par))
  inputs <- list()
  row <- i0 + 2L
  add_input <- function(label, value, what) {
    .pex_xl_put(sh, row, 1L, txt = label)
    .pex_xl_put(sh, row, 2L, num = value, style = inp)
    inputs[[what]] <<- abs_cell(row, 2L)
    row <<- row + 1L
  }
  if (design %in% c("normal_known", "gamma_known")) {
    add_input("Standard deviation of an observation", sd, "sd")
  }
  if (design %in% c("poisson", "survival", "trial_survival")) {
    add_input("Follow-up, years", followup, "followup")
  }
  if (design == "trial_survival") add_input("Comparator's rate, per year", rate, "rate")

  # Where the parts go: the statistics, the coefficients, the sizes, then the
  # samples.
  stats_row <- row
  cr <- stats_row + 3L
  t0 <- cr + 6L
  trows <- t0 + seq_len(S)
  W <- max(trows) + 2L
  # The samples: the parameter on its scale and each strategy's incremental
  # net benefit, from Live PSA.
  rows <- W + seq_len(n)
  first <- min(rows)
  last <- max(rows)
  rng <- function(col) paste0("$", L(col), "$", first, ":$", L(col), "$", last)
  xs <- vapply(seq_len(n), function(i) {
    sub("\\$(\\d+):.*$", paste0("$", part$srows[i]), part$cols[[par]])
  }, "")
  .pex_xl_put(sh, W, 1:2, style = hdr,
              txt = c("Sample", if (log_scale) paste0("Logarithm of ", par) else par))
  .pex_xl_put(sh, rows, 1L, num = seq_len(n))
  .pex_xl_put(sh, rows, 2L, num = vals$theta,
              formula = if (log_scale) paste0("LN(", xs, ")") else xs)
  inb_cols <- 2L + seq_len(L1)
  .pex_xl_put(sh, W, inb_cols, style = hdr,
              txt = paste0(prep$strategies[others], ": incremental net benefit"))
  ps <- part$sheet
  for (j in seq_len(L1)) {
    .pex_xl_put(sh, rows, inb_cols[j], num = inb[, j], style = money,
                formula = paste0(ref(ps, part$nb_cols[others[j]], part$rows), "-",
                                 ref(ps, part$nb_cols[ic], part$rows)))
  }
  .pex_xl_put(sh, stats_row, 1L, txt = paste0("Mean of ", par))
  .pex_xl_put(sh, stats_row, 2L, num = vals$m, formula = paste0("AVERAGE(", part$cols[[par]], ")"))
  .pex_xl_put(sh, stats_row + 1L, 1L,
              txt = paste0("Mean of ", if (log_scale) "its logarithm" else par))
  .pex_xl_put(sh, stats_row + 1L, 2L, num = vals$mu, formula = paste0("AVERAGE(", rng(2L), ")"))
  .pex_xl_put(sh, stats_row + 2L, 1L,
              txt = paste0("Variance of ", if (log_scale) "its logarithm" else par))
  .pex_xl_put(sh, stats_row + 2L, 2L, num = vals$v, formula = paste0("VAR(", rng(2L), ")"))
  m_cell <- abs_cell(stats_row, 2L)
  mu_cell <- abs_cell(stats_row + 1L, 2L)
  v_cell <- abs_cell(stats_row + 2L, 2L)
  # Each strategy's intercept and slope, its mean incremental net benefit
  # (the comparator's 0) and the strategy best on average.
  .pex_xl_put(sh, cr, 1L, txt = "By strategy", style = bold)
  .pex_xl_put(sh, cr + 1:3, 1L, txt = c("Intercept", "Slope", "Mean incremental net benefit"))
  .pex_xl_put(sh, cr, 2L, txt = paste0(prep$strategies[ic], " (comparator)"))
  .pex_xl_put(sh, cr, 2L + seq_len(L1), txt = prep$strategies[others])
  for (j in seq_len(L1)) {
    lin_j <- paste0("LINEST(", rng(inb_cols[j]), ",", rng(2L), ",TRUE,FALSE)")
    .pex_xl_put(sh, cr + 1:2, 2L + j, num = vals$coef[, j],
                formula = paste0("INDEX(", lin_j, ",1,", 2:1, ")"))
  }
  .pex_xl_put(sh, cr + 3L, 2L, num = 0, style = money)
  .pex_xl_put(sh, cr + 3L, 2L + seq_len(L1), num = colMeans(inb), style = money,
              formula = paste0("AVERAGE(", vapply(inb_cols, rng, ""), ")"))
  mean_row <- paste0("$B$", cr + 3L, ":$", L(1L + K), "$", cr + 3L)
  .pex_xl_put(sh, cr + 4L, 1L, txt = "Best on average (number)", style = bold)
  .pex_xl_put(sh, cr + 4L, 2L, num = vals$jstar,
              formula = paste0("MATCH(MAX(", mean_row, "),", mean_row, ",0)"))
  star <- paste0("$B$", cr + 4L)

  # The study sizes, each one's data variance, share k and EVSI.
  at <- attr(evsi, "wtp")
  .pex_xl_put(sh, t0, 1:5, style = hdr,
              txt = c("Study size", "Variance of the study's data", "Share of the precision (k)",
                      "EVSI per person",
                      paste0("PExEasy's EVSI per person (", attr(evsi, "method") %||% "regression",
                             if (!is.null(at) && !isTRUE(all.equal(at, wtp))) {
                               paste0(", at a threshold of ", format(at, big.mark = ","))
                             }, ")")))
  .pex_xl_put(sh, trows, 1L, num = sizes, style = inp)
  size <- paste0("$A", trows)
  var_f <- switch(design,
    binary = paste0(m_cell, "*(1-", m_cell, ")/", size),
    normal_known = ,
    gamma_known = paste0(inputs$sd, "^2/", size),
    poisson = paste0(m_cell, "/(", size, "*", inputs$followup, ")"),
    survival = paste0("1/(", size, "*(1-EXP(-", m_cell, "*", inputs$followup, ")))"),
    trial_survival = paste0("1/(", size, "*(1-EXP(-", inputs$rate, "*", inputs$followup,
                            ")))+1/(", size, "*(1-EXP(-", inputs$rate, "*", m_cell, "*",
                            inputs$followup, ")))"))
  .pex_xl_put(sh, trows, 2L, num = vapply(vals$sizes, \(s) s$data_var, 0), formula = var_f)
  .pex_xl_put(sh, trows, 3L, num = vapply(vals$sizes, \(s) s$k, 0), style = .pex_xl_style[["prob"]],
              formula = paste0(v_cell, "/(", v_cell, "+$B", trows, ")"))
  .pex_xl_put(sh, trows, 5L, num = evsi$evsi / population, style = money)
  # Each size's columns: the fitted incremental net benefits at the study's
  # posterior means, and the gap.
  col <- max(inb_cols)
  for (s in seq_len(S)) {
    c_fit <- col + seq_len(L1)
    c_gap <- col + L1 + 1L
    .pex_xl_put(sh, W, c(c_fit, c_gap), style = hdr,
                txt = c(paste0("Size ", sizes[s], ", ", prep$strategies[others],
                               ": posterior mean incremental net benefit"), "Gap"))
    shrunk <- paste0("(", mu_cell, "+SQRT($C$", trows[s], ")*($B", rows, "-", mu_cell, "))")
    for (j in seq_len(L1)) {
      .pex_xl_put(sh, rows, c_fit[j], num = vals$sizes[[s]]$fitted[, j], style = money,
                  formula = paste0(abs_cell(cr + 1L, 2L + j), "+", abs_cell(cr + 2L, 2L + j),
                                   "*", shrunk))
    }
    fcells <- matrix(vapply(c_fit, \(cc) paste0(L(cc), rows), character(n)), n, L1)
    gap_f <- apply(fcells, 1L, function(v) {
      paste0("MAX(0,", paste(v, collapse = ","), ")-CHOOSE(", star, ",0,",
             paste(v, collapse = ","), ")")
    })
    .pex_xl_put(sh, rows, c_gap, num = vals$sizes[[s]]$gap, style = money, formula = gap_f)
    .pex_xl_put(sh, trows[s], 4L, num = vals$sizes[[s]]$evsi,
                style = .pex_xl_style[["result_money"]],
                formula = paste0("AVERAGE(", rng(c_gap), ")"))
    col <- c_gap
  }
  sh$widths <- c(30, 18, 16, 16, 18, rep(15, max(0L, col - 5L)))
  invisible(sh)
}
