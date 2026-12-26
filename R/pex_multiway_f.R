# Multi-way sensitivity analysis (item 96) -------------------------------------------

#' Multi-way sensitivity analysis
#'
#' Runs the model at every combination of a few values of several
#' parameters, every other input at its base-case value, and finds the
#' strategy with the highest net monetary benefit at each combination: how
#' the decision depends on three or more parameters together. [pex_twoway()]
#' maps two parameters on a fine grid; this function covers more parameters
#' on a coarser one.
#'
#' The model is run at the combinations of `n` evenly spaced values of each
#' parameter (at most 100,000 combinations), together as vectors in chunks of
#' 5,000 runs, and at the base case. Ties go to the strategy listed first, as
#' in the PSA. In a patient-level simulation, each combination is a run with
#' the same patients and random numbers as the base case, so give a slow
#' simulation few values.
#'
#' @param model A `pex_model`.
#' @param parameters Names of two or more parameters.
#' @param ranges Optional list of the lowest and highest values of some of
#'   the parameters, named by them; the others take their DSA low and high
#'   values.
#' @param n Number of values of each parameter, from 2 to 21: one number for
#'   all, or one for each parameter.
#' @param wtp Willingness-to-pay threshold; defaults to the model setting.
#' @param progress Optional function called after each chunk of runs with the
#'   number of runs done and the total.
#'
#' @return An object of class `pex_multiway`: a list with the `model`, the
#'   `parameters`, their `values` (a list named by them), `wtp`, `grid` (a
#'   data frame with a column for each parameter, the first varying fastest,
#'   and `optimal`, the strategy with the highest net benefit), `cost` and
#'   `qaly` (matrices of combinations x strategies) and `base` (a list with
#'   the parameters' base-case `values` and the `optimal` strategy there).
#'   `print()` gives the share of the combinations in which each strategy is
#'   optimal; [pex_plot_multiway()] draws them.
#' @seealso [pex_twoway()], [pex_plot_multiway()]
#' @export
#'
#' @examples
#' mw <- pex_multiway(pex_example("hiv"), c("rr_comb", "c_lami", "c_med_A"),
#'                    ranges = list(c_lami = c(0, 10000)), n = 5)
#' mw
#' pex_plot_multiway(mw)
pex_multiway <- function(model, parameters, ranges = NULL, n = 5L, wtp = NULL,
                         progress = NULL) {
  model <- .pex_read_model(model, "pex_multiway", analysis = TRUE)
  fail <- function(...) stop("pex_multiway(): ", ..., call. = FALSE)
  if (nrow(model$strategies) < 2L) fail("the model needs at least two strategies to compare.")
  p <- model$parameters
  if (!is.character(parameters) || length(parameters) < 2L || anyNA(parameters) ||
      anyDuplicated(parameters)) {
    fail("'parameters' must be the names of two or more different parameters.")
  }
  unknown <- setdiff(parameters, p$name)
  if (length(unknown) > 0L) fail(.pex_q(unknown[1L]), " is not a parameter of the model.")
  k <- length(parameters)
  if (!is.numeric(n) || !(length(n) %in% c(1L, k)) || !all(is.finite(n)) ||
      any(n != round(n)) || any(n < 2) || any(n > 21)) {
    fail("'n' must be whole numbers from 2 to 21: one, or one for each parameter.")
  }
  n <- rep_len(as.integer(n), k)
  if (prod(n) > 1e5) {
    fail("the grid has ", format(prod(n), big.mark = ","), " combinations, more than ",
         "100,000: give fewer values or fewer parameters.")
  }
  if (!is.null(ranges) && (!is.list(ranges) || is.null(names(ranges)) ||
                           !all(names(ranges) %in% parameters))) {
    fail("'ranges' must be a list named by some of the parameters.")
  }
  wtp <- wtp %||% model$settings$wtp
  if (!is.numeric(wtp) || length(wtp) != 1L || !is.finite(wtp) || wtp < 0) {
    fail("'wtp' must be a number of at least 0.")
  }
  values <- lapply(seq_len(k), function(i) {
    j <- match(parameters[i], p$name)
    r <- ranges[[parameters[i]]] %||% c(p$dsa_low[j], p$dsa_high[j])
    if (!is.numeric(r) || length(r) != 2L || !all(is.finite(r)) || r[1L] >= r[2L]) {
      fail("the range of ", .pex_q(parameters[i]), " must be two finite numbers, the ",
           "lower first: give it in 'ranges', or fill the parameter's DSA low and high ",
           "values.")
    }
    seq(r[1L], r[2L], length.out = n[i])
  })
  names(values) <- parameters
  .pex_stop_on_errors(.pex_check_and_run(model)$checks)
  grid <- expand.grid(values, KEEP.OUT.ATTRS = FALSE)
  G <- nrow(grid)
  base <- .pex_base_values(model)
  cols <- match(parameters, names(base))
  # The combinations, then the base case.
  pm <- matrix(base, G + 1L, length(base), byrow = TRUE, dimnames = list(NULL, names(base)))
  for (i in seq_len(k)) pm[seq_len(G), cols[i]] <- grid[[i]]
  label <- function(g) {
    paste0("multi-way run with ", paste0(parameters, " = ", signif(pm[g, cols], 6),
                                         collapse = ", "))
  }
  prep <- .pex_prepare(model)
  total <- G + 1L
  chunks <- split(seq_len(total), ceiling(seq_len(total) / 5000))
  parts <- lapply(chunks, function(idx) {
    out <- .pex_engine(prep, pm[idx, , drop = FALSE], run_labels = \(i) label(idx[i]))
    if (is.function(progress)) progress(idx[length(idx)], total)
    out
  })
  strategies <- model$strategies$name
  stack <- function(field) {
    out <- do.call(rbind, lapply(parts, `[[`, field))
    dimnames(out) <- list(NULL, strategies)
    out
  }
  cost <- stack("cost")
  qaly <- stack("qaly")
  optimal <- strategies[.pex_nmb_best(wtp * qaly - cost)]
  grid$optimal <- optimal[seq_len(G)]
  structure(list(model = model, parameters = parameters, values = values, wtp = wtp,
                 grid = grid, cost = cost[seq_len(G), , drop = FALSE],
                 qaly = qaly[seq_len(G), , drop = FALSE],
                 base = list(values = stats::setNames(unname(base[cols]), parameters),
                             optimal = optimal[total])),
            class = "pex_multiway")
}

# The share of a multi-way grid's combinations in which each strategy is
# optimal, in the order of the strategies, with the ones never optimal left
# out, as text.
.pex_multiway_sentence <- function(x) {
  strategies <- x$model$strategies$name
  share <- table(factor(x$grid$optimal, levels = strategies)) / nrow(x$grid)
  share <- share[share > 0]
  paste0("Optimal strategy at ", .pex_money(x$wtp, x$model$settings$currency),
         " per QALY: ", paste0(names(share), " in ", .pex_pct(as.numeric(share), certain = TRUE),
                                    collapse = ", "),
         " of the ", format(nrow(x$grid), big.mark = ","), " combinations; ",
         x$base$optimal, " at the base case.")
}

#' @export
print.pex_multiway <- function(x, ...) {
  cat("Multi-way analysis of ", length(x$parameters), " parameters\n", sep = "")
  for (nm in x$parameters) {
    v <- x$values[[nm]]
    cat("  ", nm, ": ", length(v), " values from ", .pex_num_label(v[1L], 6), " to ",
        .pex_num_label(v[length(v)], 6), "\n", sep = "")
  }
  cat(.pex_multiway_sentence(x), "\n", sep = "")
  invisible(x)
}

#' Plot a multi-way sensitivity analysis
#'
#' Small multiples of the optimal strategy: in each panel, the first
#' parameter across and the second up, one panel for each combination of the
#' values of the other parameters (at most 36 panels).
#'
#' @param multiway A `pex_multiway` object from [pex_multiway()].
#'
#' @return `multiway`, invisibly.
#' @seealso [pex_multiway()]
#' @export
#'
#' @examples
#' mw <- pex_multiway(pex_example("hiv"), c("rr_comb", "c_lami", "c_med_A"),
#'                    ranges = list(c_lami = c(0, 10000)), n = 5)
#' pex_plot_multiway(mw)
pex_plot_multiway <- function(multiway) {
  if (!inherits(multiway, "pex_multiway")) {
    stop("'multiway' must be the result of pex_multiway().", call. = FALSE)
  }
  mw <- multiway
  pars <- mw$parameters
  strategies <- mw$model$strategies$name
  K <- length(strategies)
  rest <- pars[-(1:2)]
  panels <- if (length(rest) > 0L) {
    expand.grid(mw$values[rest], KEEP.OUT.ATTRS = FALSE)
  } else {
    data.frame(row.names = 1L)
  }
  P <- nrow(panels)
  if (P > 36L) {
    stop("pex_plot_multiway(): the third and later parameters give ", P, " panels, more ",
         "than 36: run pex_multiway() with fewer of their values.", call. = FALSE)
  }
  rgb01 <- grDevices::col2rgb(.pex_series_col(seq_len(K))) / 255
  tint <- grDevices::rgb(t(1 - (1 - rgb01) * 0.45))
  shown <- which(strategies %in% mw$grid$optimal)
  nc <- ceiling(sqrt(P))
  nr <- ceiling(P / nc)
  lg <- .pex_legend_grid(strategies[shown])
  op <- graphics::par(mfrow = c(nr, nc), mar = c(2.6, 3.2, 2.2, 0.6),
                      oma = c(1.6 + 1.2 * lg$nrow, 1.6, 1.8, 0), mgp = c(1.6, 0.5, 0),
                      xaxs = "i", yaxs = "i", las = 1,
                      cex = if (P > 4L) 0.75 else 0.9)
  on.exit(graphics::par(op))
  idx <- match(mw$grid$optimal, strategies)
  n1 <- length(mw$values[[1L]])
  n2 <- length(mw$values[[2L]])
  for (q in seq_len(P)) {
    rows <- if (length(rest) > 0L) {
      Reduce(`&`, lapply(rest, \(nm) mw$grid[[nm]] == panels[q, nm]))
    } else {
      rep(TRUE, nrow(mw$grid))
    }
    z <- matrix(idx[rows], n1, n2)
    graphics::image(mw$values[[1L]], mw$values[[2L]], z, col = tint,
                    breaks = seq(0.5, K + 0.5), xlab = "", ylab = "", useRaster = FALSE)
    graphics::box(col = .pex_ink[["secondary"]])
    if (length(rest) > 0L) {
      graphics::title(paste0(rest, " = ", vapply(rest, \(nm) .pex_num_label(panels[q, nm], 4),
                                                 ""), collapse = ", "),
                      font.main = 1, cex.main = 0.95, col.main = .pex_ink[["primary"]])
    }
  }
  graphics::mtext(pars[1L], side = 1, outer = TRUE, line = 0.2)
  graphics::mtext(pars[2L], side = 2, outer = TRUE, line = 0.2, las = 0)
  graphics::mtext(paste("Optimal strategy at", .pex_money(mw$wtp, mw$model$settings$currency),
                        "per QALY"), side = 3, outer = TRUE, line = 0.4, font = 2)
  graphics::par(fig = c(0, 1, 0, 1), oma = c(0, 0, 0, 0), mar = c(0, 0, 0, 0), new = TRUE)
  graphics::plot.new()
  graphics::legend("bottom", legend = strategies[shown], fill = tint[shown],
                   border = NA, bty = "n", ncol = lg$ncol, xpd = NA,
                   text.col = .pex_ink[["primary"]])
  invisible(multiway)
}
