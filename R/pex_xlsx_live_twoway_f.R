# The live workbook's two-way analysis (D384, stage 9b): a result of
# pex_twoway() run again over its grid, by two-way data tables in a cohort
# model and by the macro PEX_RunTwoway in a simulation.

# The sheet Live two-way: the cells tw_x and tw_y, which give the two
# parameters their values on Live parameters (each its input, a formula,
# which a data table or the macro replaces at each point); the analysis's
# threshold (tw_wtp); each strategy's net benefit at it on Live results, the
# best strategy's number (the first of the largest, as PExEasy takes it) and
# each other strategy's net benefit against the comparator; and a block of
# each of these over the grid, the values of x along the top and of y down
# the side, each a two-way data table (filled by the macro in a simulation),
# PExEasy's results until it is recalculated. A two-way PSA's samples cannot
# be re-run by a data table: the blocks then run the grid with the other
# parameters at their base values, and PExEasy's PSA results follow as
# numbers. Gives what Live parameters and the macro need.
.pex_xl_twoway <- function(model, prep, wb, base, tw, outputs, fixed = FALSE) {
  strategies <- prep$strategies
  K <- length(strategies)
  comp <- match(.pex_comparator(model), strategies)
  others <- setdiff(seq_len(K), comp)
  n <- length(tw$x_values)
  sampled <- isTRUE(tw$n_sim > 0L)
  st <- .pex_xl_style
  sh <- .pex_xl_new(wb, "Live two-way", paste(
    "Live: the two-way sensitivity analysis, the best strategy and the net benefits over a",
    "grid of two parameters' values,", if (fixed) "run by the macro PEX_RunTwoway." else
      "by two-way data tables."))
  .pex_xl_heading(sh, "Live two-way", c(
    paste0("Each point of the grid sets ", tw$x, " (along the top) and ", tw$y,
           " (down the side), the other parameters at their values, as pex_twoway() does."),
    if (fixed) {
      paste("The macro PEX_RunTwoway runs the simulation at each point, with the base case's",
            "random numbers as PExEasy's analysis does; until then the grid holds PExEasy's",
            "results.")
    } else {
      paste("Each block is a two-way data table: in Excel, press F9 to recalculate it after a",
            "change; until then it shows PExEasy's results.")
    },
    if (sampled) paste0(
      "PExEasy's analysis also drew ", tw$n_sim, " samples of the other parameters at each ",
      "point (a two-way PSA), which a data table cannot re-run: the blocks run the grid with ",
      "the other parameters at their values, and PExEasy's PSA results follow as numbers.")))
  bold <- st[["bold"]]
  .pex_xl_put(sh, 5:7, 1L, style = bold,
              txt = c(paste(tw$x, "in a run (its input outside the grid)"),
                      paste(tw$y, "in a run (its input outside the grid)"),
                      "Threshold of the analysis"))
  p <- model$parameters
  jx <- match(tw$x, p$name)
  jy <- match(tw$y, p$name)
  par_ref <- function(j) paste0(.pex_xl_sheet_name(base$par_sheet$name), "!$C$", base$rows[j])
  .pex_xl_put(sh, 5:6, 2L, num = p$value[c(jx, jy)], formula = c(par_ref(jx), par_ref(jy)))
  .pex_xl_put(sh, 7L, 2L, num = tw$wtp, style = st[["input"]])
  .pex_xl_add_name(wb, "tw_x", sh$name, 5L, 2L)
  .pex_xl_add_name(wb, "tw_y", sh$name, 6L, 2L)
  .pex_xl_add_name(wb, "tw_wtp", sh$name, 7L, 2L)
  # Each strategy's net benefit at the threshold, the best one's number and
  # the net benefits against the comparator, from Live results.
  base_cost <- base$res_totals[, "cost"]
  base_qaly <- base$res_totals[, "qaly"]
  nb <- tw$wtp * base_qaly - base_cost
  head <- 9L
  nb_rows <- head + seq_len(K)
  best_row <- max(nb_rows) + 1L
  inmb_rows <- best_row + seq_along(others)
  .pex_xl_put(sh, head, 1:2, txt = c("Strategy", "Net benefit at the threshold"),
              style = st[["header"]])
  .pex_xl_put(sh, nb_rows, 1L, txt = strategies)
  .pex_xl_put(sh, nb_rows, 2L, num = nb, style = st[["money"]],
              formula = paste0("tw_wtp*", outputs$qaly, "-", outputs$cost))
  nb_range <- paste0("$B$", min(nb_rows), ":$B$", max(nb_rows))
  .pex_xl_put(sh, best_row, 1L, txt = "Best strategy (its number in the list above)")
  .pex_xl_put(sh, best_row, 2L, num = which.max(nb),
              formula = paste0("MATCH(MAX(", nb_range, "),", nb_range, ",0)"))
  .pex_xl_put(sh, inmb_rows, 1L,
              txt = paste0(strategies[others], ": net benefit against ", strategies[comp]))
  .pex_xl_put(sh, inmb_rows, 2L, num = nb[others] - nb[comp], style = st[["money"]],
              formula = paste0("B", nb_rows[others], "-B", nb_rows[comp]))
  # The blocks over the grid: the best strategy, then each other strategy's
  # net benefit against the comparator (PExEasy's grid has x fastest).
  grid_nb <- tw$wtp * tw$qaly[, strategies, drop = FALSE] - tw$cost[, strategies, drop = FALSE]
  best <- max.col(grid_nb, ties.method = "first")
  values <- c(list(best), lapply(others, \(s) grid_nb[, s] - grid_nb[, comp]))
  titles <- c("Best strategy (its number)",
              paste0(strategies[others], ": net benefit against ", strategies[comp]))
  out_rows <- c(best_row, inmb_rows)
  L <- function(col) .pex_xlsx_columns(col)
  first <- max(inmb_rows, best_row) + 3L
  corners <- first + (seq_along(values) - 1L) * (n + 3L)
  sh$tables <- list()
  for (b in seq_along(values)) {
    r0 <- corners[b]
    .pex_xl_put(sh, r0 - 1L, 2L, txt = titles[b], style = bold)
    .pex_xl_put(sh, r0, 2L, num = if (b == 1L) which.max(nb) else nb[others[b - 1L]] - nb[comp],
                formula = paste0("B", out_rows[b]), style = st[["note"]])
    .pex_xl_put(sh, r0, 2L + seq_len(n), num = tw$x_values, style = st[["input"]])
    .pex_xl_put(sh, r0 + seq_len(n), 2L, num = tw$y_values, style = st[["input"]])
    m <- matrix(values[[b]], n, n)
    for (iy in seq_len(n)) {
      .pex_xl_put(sh, r0 + iy, 2L + seq_len(n), num = m[, iy],
                  style = if (b == 1L) 0L else st[["money"]])
    }
    if (!fixed) {
      sh$tables[[b]] <- list(row = r0 + 1L, col = 3L, r1 = "B5", r2 = "B6",
                             ref = paste0("C", r0 + 1L, ":", L(2L + n), r0 + n))
    }
  }
  last <- max(corners) + n
  # A two-way PSA's results as PExEasy gave them: each strategy's probability
  # of being the most cost-effective at each point.
  if (sampled) {
    r <- last + 3L
    .pex_xl_put(sh, r, 1L, style = bold, txt = paste0(
      "PExEasy's two-way PSA (", tw$n_sim, " samples at each point, as numbers): each ",
      "strategy's probability of being the most cost-effective"))
    for (s in seq_len(K)) {
      r0 <- r + 2L + (s - 1L) * (n + 3L)
      .pex_xl_put(sh, r0 - 1L, 2L, txt = strategies[s], style = bold)
      .pex_xl_put(sh, r0, 2L + seq_len(n), num = tw$x_values)
      .pex_xl_put(sh, r0 + seq_len(n), 2L, num = tw$y_values)
      m <- matrix(tw$prob[, strategies[s]], n, n)
      for (iy in seq_len(n)) .pex_xl_put(sh, r0 + iy, 2L + seq_len(n), num = m[, iy])
    }
  }
  sh$widths <- c(44, 16, rep(12, n))
  list(sheet = sh$name, jx = jx, jy = jy, n = n, corner = corners[1L], step = n + 3L,
       comp = comp, others = others, xf = paste0("=", par_ref(jx)), yf = paste0("=", par_ref(jy)),
       xref = paste0(.pex_xl_sheet_name(sh$name), "!$B$5"),
       yref = paste0(.pex_xl_sheet_name(sh$name), "!$B$6"))
}

# The macro's PexTwowayInfo (stage 9b): where PEX_RunTwoway finds the grid
# (`tw`, from .pex_xl_twoway(), NULL for none) and puts its results.
.pex_vb_twoway_info <- function(tw) {
  c("Private Sub PexTwowayInfo()", if (is.null(tw)) "    gTwN = 0" else paste0(
    "    ", c("gTwN", "gTwSheet", "gTwCorner", "gTwStep", "gTwComp", "gTwXCell", "gTwYCell",
             "gTwWtpCell", "gTwXFormula", "gTwYFormula"), " = ",
    c(tw$n, .pex_vb_str(tw$sheet), tw$corner, tw$step, tw$comp, .pex_vb_str("B5"),
      .pex_vb_str("B6"), .pex_vb_str("B7"), .pex_vb_str(tw$xf), .pex_vb_str(tw$yf))), "End Sub",
    "")
}
