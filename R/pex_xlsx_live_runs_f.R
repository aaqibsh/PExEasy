# The live workbook's runs (D384, stage 3): the DSA and PSA re-run by Excel's
# data tables. A cell on Live DSA (dsa_run) and one on Live PSA (psa_run)
# pick each parameter's value on Live parameters: its input, its value in
# that run of PExEasy's one-way analysis (a Dirichlet group's other members
# rescaled as the engine does), or its value in that sample of PExEasy's PSA.
# A data table on each sheet runs the model for every run or sample; Excel
# recalculates the tables on F9 (the workbook calculates automatically except
# tables), and their cells hold PExEasy's own results until then. Each table
# starts with run 0, the base case: LibreOffice keeps some of the model's
# cells at their values when a table's first run changes the run's cell.

# The runs' sheets of a live workbook, when `dsa` (a one-way analysis) or
# `psa` (a PSA) is given, and each parameter's value in a run on Live
# parameters. `fixed` (a simulation, whose samples each have their own random
# numbers, which the workbook does not replay): Live PSA holds PExEasy's
# results of each sample, with the summary, acceptability curve and EVPI as
# formulas; nothing is re-run.
.pex_xl_runs <- function(model, prep, wb, base, dsa = NULL, psa = NULL, fixed = FALSE,
                         evsi = NULL, twoway = NULL, threshold = NULL, scenarios = NULL,
                         subgroups = NULL) {
  if (is.null(dsa) && is.null(psa) && is.null(twoway) && is.null(threshold) &&
      is.null(prep$scen)) {
    return(invisible(NULL))
  }
  p <- model$parameters
  P <- nrow(p)
  # The outputs of the data tables: each strategy's discounted costs and
  # QALYs on Live results, and their values.
  res <- paste0(.pex_xl_sheet_name(base$res_sheet), "!$")
  outputs <- list(cost = paste0(res, "B$", base$res_rows), qaly = paste0(res, "C$", base$res_rows),
                  ly = paste0(res, "D$", base$res_rows))
  groups <- .pex_dirichlet_groups(model)
  group_of <- integer(P)
  for (g in seq_along(groups)) group_of[groups[[g]]$col] <- g
  psa_part <- if (!is.null(psa)) .pex_xl_psa(model, prep, wb, base, psa, outputs, fixed = fixed)
  if (!is.null(psa_part)) {
    .pex_xl_evppi(model, prep, wb, psa, psa_part)
    .pex_xl_evsi(model, prep, wb, psa, psa_part, evsi)
  }
  dsa_part <- if (!is.null(dsa)) {
    .pex_xl_dsa(model, prep, wb, base, dsa, outputs, group_of, fixed = fixed)
  }
  tw_part <- if (!is.null(twoway)) {
    .pex_xl_twoway(model, prep, wb, base, twoway, outputs, fixed = fixed)
  }
  thr_part <- if (!is.null(threshold)) {
    .pex_xl_threshold(model, prep, wb, base, threshold, outputs, fixed = fixed)
  }
  # Each parameter's value in a run: the PSA's sample, else the DSA's value
  # (or, for another member of the run's Dirichlet group, its share of what
  # the run's parameter leaves), else the input.
  sh <- base$par_sheet
  rows <- base$rows
  input <- paste0("C", rows)
  # The run's cells, and the DSA run's parameter, value and Dirichlet group,
  # looked up in each formula (LibreOffice leaves cells outside a data table's
  # chain at the table's last run, so no cell holds them).
  if (!is.null(psa_part)) psa_run <- paste0(.pex_xl_sheet_name(psa_part$sheet), "!$B$5")
  if (!is.null(dsa_part)) {
    dsa <- function(col) {
      paste0(.pex_xl_sheet_name(dsa_part$sheet), "!$", col, "$", dsa_part$first, ":$", col, "$",
             dsa_part$last)
    }
    dsa_run <- paste0(.pex_xl_sheet_name(dsa_part$sheet), "!$B$5")
    at_run <- function(col) paste0("INDEX(", dsa(col), ",MAX(", dsa_run, ",1))")
    run_row <- at_run("D")
    run_value <- at_run("C")
    run_group <- at_run("E")
    run_input <- paste0("INDEX(", .pex_xl_sheet_name(sh$name), "!$C$", min(rows), ":$C$", max(rows),
                        ",", run_row, ")")
  }
  # A parameter of the two-way or threshold analysis falls back on its cell
  # there (stages 9b and 9c): its input, which their tables replace (a direct
  # reference, which LibreOffice's tables follow). A parameter that the runs
  # of scenarios or subgroups change takes its value in them (stage 9d).
  fallback <- input
  if (!is.null(tw_part)) fallback[c(tw_part$jx, tw_part$jy)] <- c(tw_part$xref, tw_part$yref)
  if (!is.null(thr_part)) {
    j <- thr_part$j
    # The same parameter in both: the threshold's cell takes the two-way's.
    if (!is.null(tw_part) && j %in% c(tw_part$jx, tw_part$jy)) {
      .pex_xl_put(wb$sheets[[thr_part$sheet]], 5L, 2L, num = p$value[j], formula = fallback[j])
    }
    fallback[j] <- thr_part$xref
  }
  if (length(prep$scen$par)) {
    input_of <- function(nm) input[match(nm, p$name)]
    for (nm in names(prep$scen$par)) {
      k <- match(nm, p$name)
      fallback[k] <- .pex_xl_scen_par(prep$scen$par[[nm]], fallback[k], input_of)
    }
  }
  for (k in seq_len(P)) {
    f <- fallback[k]
    if (!is.null(dsa_part)) {
      in_dsa <- k %in% dsa_part$rows
      g <- group_of[k]
      if (g > 0L && any(group_of[dsa_part$rows] == g)) {
        members <- groups[[g]]$col
        total <- paste0("(", paste(input[members], collapse = "+"), ")")
        shared <- paste0(input[k], "*(MAX(", total, "-", run_value, ",0)/(", total, "-",
                         run_input, "))")
        f <- paste0("IF(", dsa_run, ">0,IF(", run_row, "=", k, ",", run_value, ",IF(", run_group,
                    "=", g, ",", shared, ",", fallback[k], ")),", fallback[k], ")")
      } else if (in_dsa) {
        f <- paste0("IF(", dsa_run, ">0,IF(", run_row, "=", k, ",", run_value, ",", fallback[k],
                    "),", fallback[k], ")")
      }
    }
    if (!is.null(psa_part) && p$name[k] %in% names(psa_part$cols)) {
      f <- paste0("IF(", psa_run, ">0,INDEX(", psa_part$cols[[p$name[k]]], ",", psa_run, "),", f,
                  ")")
    }
    if (!identical(f, input[k])) {
      .pex_xl_put(sh, rows[k], 4L, num = p$value[k], formula = f)
    }
  }
  sc_part <- .pex_xl_scenarios(model, prep, wb, base, outputs, scenarios, subgroups, fixed)
  # Where a simulation's macro (stages 8c, 9a and 9d) finds its PSA's
  # samples, its DSA's runs and its scenarios and subgroups, and puts their
  # results.
  invisible(list(psa = if (!is.null(psa_part)) c(psa_part$runs, list(run_sheet = psa_part$sheet)),
                 dsa = dsa_part, twoway = tw_part, threshold = thr_part, scenarios = sc_part))
}

# The one-way analysis's runs and their data table (Live DSA): each run's
# parameter, bound and value (inputs: PExEasy's limits, which can be changed),
# the row of the parameter on Live parameters and its Dirichlet group; the
# cell dsa_run and the names that the parameters' values use; each strategy's
# costs and QALYs at each run (the data table, PExEasy's results until it is
# recalculated) and the net benefit of each strategy against the comparator.
.pex_xl_dsa <- function(model, prep, wb, base, dsa, outputs, group_of, fixed = FALSE) {
  runs <- dsa$runs
  key <- paste(runs$parameter, runs$bound, sep = "\r")
  first <- !duplicated(key)
  ids <- key[first]
  R <- length(ids)
  K <- length(prep$strategies)
  param <- runs$parameter[first]
  k_row <- match(param, model$parameters$name)
  cell <- function(what) {
    vapply(prep$strategies, function(s) {
      vapply(ids, function(id) runs[[what]][key == id & runs$strategy == s][1L], 0)
    }, numeric(R))
  }
  cost <- matrix(cell("cost"), R, K)
  qaly <- matrix(cell("qaly"), R, K)
  sh <- .pex_xl_new(wb, "Live DSA", paste(
    "Live: the one-way sensitivity analysis, each parameter at its low and high value, re-run",
    if (fixed) "by the macro PEX_RunDSA." else "by a data table."))
  .pex_xl_heading(sh, "Live DSA", c(
    paste("Each run sets one parameter to its low or high value from PExEasy's one-way",
          "analysis; set dsa_run (below) to a run's number to see the model at that run."),
    if (fixed) {
      paste("The macro PEX_RunDSA runs the simulation for every run, each with the base case's",
            "random numbers as PExEasy's analysis does; until then the runs hold PExEasy's results.")
    } else {
      paste("The data table runs the model for every run: in Excel, press F9 to recalculate it",
            "after a change; until then it shows PExEasy's results.")
    }))
  bold <- .pex_xl_style[["bold"]]
  .pex_xl_put(sh, 5L, 1L, txt = "Run (0 for the base case)", style = bold)
  .pex_xl_put(sh, 5L, 2L, num = 0, style = .pex_xl_style[["input"]])
  .pex_xl_add_name(wb, "dsa_run", sh$name, 5L, 2L)
  head <- 7L
  frow <- head + 1L
  zrow <- frow + 1L
  rows <- zrow + seq_len(R)
  comp <- match(.pex_comparator(model), prep$strategies)
  others <- setdiff(seq_len(K), comp)
  # A block per strategy: the runs' numbers, then its costs and QALYs, a data
  # table of two columns each (LibreOffice computes the first two columns of
  # a table only).
  in_cols <- 6L + 3L * (seq_len(K) - 1L)
  out_cols <- as.vector(rbind(in_cols + 1L, in_cols + 2L))
  nb_labels <- paste0(prep$strategies[others], ": net benefit against ", prep$strategies[comp])
  .pex_xl_put(sh, head, 1:5, style = .pex_xl_style[["header"]],
              txt = c("Parameter", "Bound", "Value", "Row on Live parameters", "Dirichlet group"))
  .pex_xl_put(sh, head, as.vector(rbind(in_cols, in_cols + 1L, in_cols + 2L)),
              style = .pex_xl_style[["header"]],
              txt = as.vector(rbind("Run", paste0(prep$strategies, ": costs"),
                                    paste0(prep$strategies, ": QALYs"))))
  nb_cols <- max(out_cols) + seq_along(others)
  .pex_xl_put(sh, head, nb_cols, txt = nb_labels, style = .pex_xl_style[["header"]])
  sh$widths <- c(22, 8, 14, 12, 10, rep(c(8, 16, 16), K), rep(16, length(others)))
  # The row of formulas above the tables: the base case's outputs.
  .pex_xl_put(sh, frow, in_cols, txt = "Base case", style = .pex_xl_style[["note"]])
  base_cost <- vapply(seq_len(K), \(s) base$res_totals[s, "cost"], 0)
  base_qaly <- vapply(seq_len(K), \(s) base$res_totals[s, "qaly"], 0)
  .pex_xl_put(sh, frow, out_cols, num = as.vector(rbind(base_cost, base_qaly)),
              formula = as.vector(rbind(outputs$cost, outputs$qaly)),
              style = rep(.pex_xl_style[c("money", "value")], K))
  .pex_xl_put(sh, zrow, 1L, txt = "None (the base case)")
  .pex_xl_put(sh, rows, 1L, txt = param)
  .pex_xl_put(sh, rows, 2L, txt = runs$bound[first])
  .pex_xl_put(sh, rows, 3L, num = runs$value[first], style = .pex_xl_style[["input"]])
  .pex_xl_put(sh, rows, 4L, num = k_row)
  .pex_xl_put(sh, rows, 5L, num = group_of[k_row])
  for (s in seq_len(K)) {
    .pex_xl_put(sh, c(zrow, rows), in_cols[s], num = 0:R)
    .pex_xl_put(sh, c(zrow, rows), out_cols[2L * s - 1L], num = c(base_cost[s], cost[, s]),
                style = .pex_xl_style[["money"]])
    .pex_xl_put(sh, c(zrow, rows), out_cols[2L * s], num = c(base_qaly[s], qaly[, s]),
                style = .pex_xl_style[["value"]])
  }
  L <- function(col) .pex_xlsx_columns(col)
  for (q in seq_along(others)) {
    s <- others[q]
    cs <- L(out_cols[2L * s - 1L])
    qs <- L(out_cols[2L * s])
    cc <- L(out_cols[2L * comp - 1L])
    qc <- L(out_cols[2L * comp])
    rr <- c(frow, zrow, rows)
    base_nb <- (base_qaly[s] - base_qaly[comp]) * model$settings$wtp -
      (base_cost[s] - base_cost[comp])
    num <- c(base_nb, base_nb,
             (qaly[, s] - qaly[, comp]) * model$settings$wtp - (cost[, s] - cost[, comp]))
    .pex_xl_put(sh, rr, nb_cols[q], num = num, style = .pex_xl_style[["money"]],
                formula = paste0("(", qs, rr, "-", qc, rr, ")*pex_threshold-(", cs, rr, "-", cc, rr,
                                 ")"))
  }
  if (!fixed) {
    sh$tables <- lapply(seq_len(K), function(s) {
      list(row = zrow, col = in_cols[s] + 1L, r1 = "B5",
           ref = paste0(L(in_cols[s] + 1L), zrow, ":", L(in_cols[s] + 2L), max(rows)))
    })
  }
  list(rows = unique(k_row), sheet = sh$name, first = min(rows), last = max(rows), zrow = zrow,
       col = in_cols[1L] + 1L, n = R)
}

# PExEasy's PSA samples (Live PSA samples) and their data table (Live PSA):
# the cell psa_run; each strategy's costs and QALYs for each sample (the data
# table, PExEasy's results until it is recalculated), its net benefit at the
# threshold, the best strategy and the largest net benefit; the means, each
# strategy's probability of being the most cost-effective and the EVPI at the
# threshold; the cost-effectiveness acceptability curve and the EVPI over
# thresholds from 0 to twice the threshold. A parameter is sampled when its
# samples are not all its input.
.pex_xl_psa <- function(model, prep, wb, base, psa, outputs, fixed = FALSE) {
  p <- model$parameters
  samples <- psa$params
  n <- nrow(samples)
  K <- length(prep$strategies)
  cols <- list()
  # The samples of the parameters that vary, which Live PSA re-runs and Live
  # EVPPI reads (a simulation's PSA is not re-run: the EVPPI alone reads
  # them).
  used <- intersect(p$name, colnames(samples))
  used <- used[vapply(used, function(nm) any(samples[, nm] != p$value[p$name == nm]), TRUE)]
  shead <- 4L
  srows <- shead + seq_len(n)
  if (!fixed || length(used)) {
    ssh <- .pex_xl_new(wb, "Live PSA samples", paste(
      "Live: PExEasy's PSA samples of the parameters that vary, which",
      if (fixed) "Live EVPPI reads." else "Live PSA re-runs."))
    .pex_xl_heading(ssh, "Live PSA samples", c(
      "The samples of PExEasy's PSA, one row each, for the parameters that vary in it.",
      if (fixed) "Live EVPPI reads them with each sample's results on Live PSA." else
        "Live PSA runs the model with each row; a parameter not listed keeps its input."))
    .pex_xl_put(ssh, shead, seq_len(length(used) + 1L), txt = c("Sample", used),
                style = .pex_xl_style[["header"]])
    .pex_xl_put(ssh, srows, 1L, num = seq_len(n))
    sprefix <- paste0(.pex_xl_sheet_name(ssh$name), "!$")
    for (j in seq_along(used)) {
      .pex_xl_put(ssh, srows, j + 1L, num = samples[, used[j]], style = .pex_xl_style[["input"]])
      L <- .pex_xlsx_columns(j + 1L)
      cols[[used[j]]] <- paste0(sprefix, L, "$", min(srows), ":$", L, "$", max(srows))
    }
    ssh$widths <- c(8, rep(14, length(used)))
  }

  bold <- .pex_xl_style[["bold"]]
  if (fixed) {
    sh <- .pex_xl_new(wb, "Live PSA", paste(
      "Live: PExEasy's PSA of the simulation, each sample's results with the acceptability curve",
      "and the EVPI at the threshold."))
    .pex_xl_heading(sh, "Live PSA", c(
      paste("Each sample's costs and QALYs as PExEasy's PSA gave them, each sample with random",
            "numbers of its own, or as the macro PEX_RunPSA runs them again (Live PSA runs):",
            "each sample with the base case's random numbers, so they differ by chance."),
      paste("The net benefits, the acceptability curve and the EVPI follow the threshold in",
            "Settings, and the base case's row the macro's results on the sheet Simulation.")))
    .pex_xl_put(sh, 5L, 1L, txt = "Sample (0 for the base case)", style = bold)
    .pex_xl_put(sh, 5L, 2L, num = 0, style = .pex_xl_style[["input"]])
    .pex_xl_add_name(wb, "psa_run", sh$name, 5L, 2L)
    .pex_xl_put(sh, 6L, 1L, txt = "Results used: 1 PExEasy's PSA, 2 the macro's (PEX_RunPSA)",
                style = bold)
    .pex_xl_put(sh, 6L, 2L, num = 1, style = .pex_xl_style[["input"]])
    .pex_xl_add_name(wb, "psa_use", sh$name, 6L, 2L)
  } else {
    sh <- .pex_xl_new(wb, "Live PSA", paste(
      "Live: the PSA re-run by a data table over PExEasy's samples, with the acceptability curve",
      "and the EVPI."))
    .pex_xl_heading(sh, "Live PSA", c(
      paste("Each sample of PExEasy's PSA (Live PSA samples); set psa_run (below) to a sample's",
            "number to see the model with it."),
      paste("The data table runs the model for every sample: in Excel, press F9 to recalculate it",
            "after a change; until then it shows PExEasy's results.")))
    .pex_xl_put(sh, 5L, 1L, txt = "Sample (0 for the base case)", style = bold)
    .pex_xl_put(sh, 5L, 2L, num = 0, style = .pex_xl_style[["input"]])
    .pex_xl_add_name(wb, "psa_run", sh$name, 5L, 2L)
  }
  wtp <- model$settings$wtp
  cost <- matrix(psa$cost, n, K)
  qaly <- matrix(psa$qaly, n, K)
  nb <- qaly * wtp - cost
  best <- max.col(nb, ties.method = "first")
  top <- apply(nb, 1L, max)
  head <- 8L
  frow <- head + 1L
  # Run 0, the base case, is the data table's first row; a fixed PSA has no
  # table.
  zrow <- if (fixed) integer() else frow + 1L
  rows <- frow + length(zrow) + seq_len(n)
  # A block per strategy: the samples' numbers, then its costs and QALYs, a
  # data table of two columns each (LibreOffice computes the first two
  # columns of a table only).
  in_cols <- 1L + 3L * (seq_len(K) - 1L)
  out_cols <- as.vector(rbind(in_cols + 1L, in_cols + 2L))
  nb_cols <- max(out_cols) + seq_len(K)
  best_col <- max(nb_cols) + 1L
  top_col <- best_col + 1L
  .pex_xl_put(sh, head, as.vector(rbind(in_cols, in_cols + 1L, in_cols + 2L)),
              style = .pex_xl_style[["header"]],
              txt = as.vector(rbind("Sample", paste0(prep$strategies, ": costs"),
                                    paste0(prep$strategies, ": QALYs"))))
  .pex_xl_put(sh, head, c(nb_cols, best_col, top_col), style = .pex_xl_style[["header"]],
              txt = c(paste0(prep$strategies, ": net benefit"), "Most cost-effective (number)",
                      "Largest net benefit"))
  sh$widths <- c(rep(c(8, 15, 15), K), rep(15, K + 2L))
  L <- function(col) .pex_xlsx_columns(col)
  base_cost <- base$res_totals[, "cost"]
  base_qaly <- base$res_totals[, "qaly"]
  .pex_xl_put(sh, frow, in_cols, txt = "Base case", style = .pex_xl_style[["note"]])
  .pex_xl_put(sh, frow, out_cols, num = as.vector(rbind(base_cost, base_qaly)),
              formula = as.vector(rbind(outputs$cost, outputs$qaly)),
              style = rep(.pex_xl_style[c("money", "value")], K))
  # A simulation's samples: PExEasy's results and the macro's (stage 8c) on
  # Live PSA runs, which psa_use picks between.
  runs <- NULL
  pick <- NULL
  if (fixed) {
    rsh <- .pex_xl_new(wb, "Live PSA runs", paste(
      "Live: each sample's results of PExEasy's PSA and of the macro's run again (PEX_RunPSA),",
      "which Live PSA uses as psa_use says."))
    .pex_xl_heading(rsh, "Live PSA runs", c(
      paste("Each sample's mean costs and QALYs: as PExEasy's PSA gave them, each sample with",
            "random numbers of its own, and as the macro PEX_RunPSA runs them again with the",
            "base case's random numbers (empty until it runs)."),
      "Live PSA uses the macro's once psa_use is 2, which the macro sets."))
    rhead <- 4L
    rrows <- rhead + seq_len(n)
    p_cols <- 1L + seq_len(2L * K)
    r_cols <- 1L + 2L * K + seq_len(2L * K)
    .pex_xl_put(rsh, rhead, c(1L, p_cols, r_cols), style = .pex_xl_style[["header"]],
                txt = c("Sample", paste0(rep(prep$strategies, each = 2L),
                                         c(": costs", ": QALYs"), " (PExEasy's PSA)"),
                        paste0(rep(prep$strategies, each = 2L), c(": costs", ": QALYs"),
                               " (run again by the macro)")))
    .pex_xl_put(rsh, rrows, 1L, num = seq_len(n))
    for (s in seq_len(K)) {
      .pex_xl_put(rsh, rrows, p_cols[2L * s - 1L], num = cost[, s], style = .pex_xl_style[["money"]])
      .pex_xl_put(rsh, rrows, p_cols[2L * s], num = qaly[, s], style = .pex_xl_style[["value"]])
    }
    rsh$widths <- c(8, rep(16, 4L * K))
    runs <- list(sheet = rsh$name, row = min(rrows), col = min(r_cols), n = n)
    rref <- function(col) paste0(.pex_xl_sheet_name(rsh$name), "!$", .pex_xlsx_columns(col), "$",
                                 rrows)
    pick <- function(k) {
      paste0("IF(AND(psa_use=2,ISNUMBER(", rref(r_cols[k]), ")),", rref(r_cols[k]), ",",
             rref(p_cols[k]), ")")
    }
  }
  for (s in seq_len(K)) {
    .pex_xl_put(sh, c(zrow, rows), in_cols[s], num = c(if (!fixed) 0, seq_len(n)))
    .pex_xl_put(sh, c(zrow, rows), out_cols[2L * s - 1L],
                num = c(if (!fixed) base_cost[s], cost[, s]), style = .pex_xl_style[["money"]],
                formula = if (fixed) pick(2L * s - 1L) else NA_character_)
    .pex_xl_put(sh, c(zrow, rows), out_cols[2L * s],
                num = c(if (!fixed) base_qaly[s], qaly[, s]), style = .pex_xl_style[["value"]],
                formula = if (fixed) pick(2L * s) else NA_character_)
  }
  rr <- c(frow, zrow, rows)
  base_nb <- base_qaly * wtp - base_cost
  nb_all <- rbind(base_nb, if (!fixed) base_nb, nb)
  for (s in seq_len(K)) {
    .pex_xl_put(sh, rr, nb_cols[s], num = nb_all[, s], style = .pex_xl_style[["money"]],
                formula = paste0(L(out_cols[2L * s]), rr, "*pex_threshold-", L(out_cols[2L * s - 1L]),
                                 rr))
  }
  nb_range <- paste0("$", L(min(nb_cols)), rr, ":$", L(max(nb_cols)), rr)
  .pex_xl_put(sh, rr, best_col, num = max.col(nb_all, ties.method = "first"),
              formula = paste0("MATCH(MAX(", nb_range, "),", nb_range, ",0)"))
  .pex_xl_put(sh, rr, top_col, num = apply(nb_all, 1L, max), style = .pex_xl_style[["money"]],
              formula = paste0("MAX(", nb_range, ")"))
  if (!fixed) {
    sh$tables <- lapply(seq_len(K), function(s) {
      list(row = zrow, col = in_cols[s] + 1L, r1 = "B5",
           ref = paste0(L(in_cols[s] + 1L), zrow, ":", L(in_cols[s] + 2L), max(rows)))
    })
  }
  col_range <- function(col) paste0("$", L(col), "$", min(rows), ":$", L(col), "$", max(rows))
  # The summary at the threshold.
  c0 <- top_col + 2L
  .pex_xl_put(sh, head, c0 + 0:4, style = .pex_xl_style[["header"]],
              txt = c("Strategy", "Mean costs", "Mean QALYs", "Mean net benefit",
                      "Probability of being the most cost-effective"))
  srow <- head + seq_len(K)
  .pex_xl_put(sh, srow, c0, txt = prep$strategies)
  for (s in seq_len(K)) {
    .pex_xl_put(sh, srow[s], c0 + 1L, num = mean(cost[, s]), style = .pex_xl_style[["money"]],
                formula = paste0("AVERAGE(", col_range(out_cols[2L * s - 1L]), ")"))
    .pex_xl_put(sh, srow[s], c0 + 2L, num = mean(qaly[, s]), style = .pex_xl_style[["value"]],
                formula = paste0("AVERAGE(", col_range(out_cols[2L * s]), ")"))
    .pex_xl_put(sh, srow[s], c0 + 3L, num = mean(nb[, s]), style = .pex_xl_style[["money"]],
                formula = paste0("AVERAGE(", col_range(nb_cols[s]), ")"))
    .pex_xl_put(sh, srow[s], c0 + 4L, num = sum(best == s) / n, style = .pex_xl_style[["prob"]],
                formula = paste0("COUNTIF(", col_range(best_col), ",", s, ")/", n))
  }
  # The acceptability curve and the EVPI over thresholds: 0 to twice the
  # threshold in steps of a tenth. A strategy is the most cost-effective in a
  # sample when its net benefit is above those of the strategies before it
  # and not below those after it, as PExEasy counts the first of equals. The
  # EVPI is the mean over samples of the largest net benefit less that of
  # the strategy best on average (a column per threshold, beside the table),
  # which is 0 exactly when one strategy is best in every sample.
  mult <- (0:20) / 10
  lam_num <- if (wtp > 0) wtp * mult else 1e5 * mult
  er <- max(srow) + 1L
  # The 95% intervals of the samples' costs, QALYs and net benefits, by
  # Excel's PERCENTILE(), R's quantile() of type 7 (survey K14), under the
  # EVPI at the threshold.
  irow <- er + 2L
  .pex_xl_put(sh, irow, c0 + 0:6, style = .pex_xl_style[["header"]],
              txt = c("Strategy", "Costs, 2.5%", "Costs, 97.5%", "QALYs, 2.5%", "QALYs, 97.5%",
                      "Net benefit, 2.5%", "Net benefit, 97.5%"))
  .pex_xl_put(sh, irow + seq_len(K), c0, txt = prep$strategies)
  for (s in seq_len(K)) {
    by <- list(list(cost[, s], out_cols[2L * s - 1L], "money"),
               list(qaly[, s], out_cols[2L * s], "value"), list(nb[, s], nb_cols[s], "money"))
    for (j in seq_along(by)) {
      for (q in 1:2) {
        prob <- c(0.025, 0.975)[q]
        .pex_xl_put(sh, irow + s, c0 + 2L * j - 2L + q,
                    num = unname(stats::quantile(by[[j]][[1L]], prob, type = 7L)),
                    style = .pex_xl_style[[by[[j]][[3L]]]],
                    formula = paste0("PERCENTILE(", col_range(by[[j]][[2L]]), ",", prob, ")"))
      }
    }
  }
  g0 <- irow + K + 3L
  .pex_xl_put(sh, g0, c0, txt = "Over thresholds", style = bold)
  .pex_xl_put(sh, g0 + 1L, c0 + 0:(2L * K + 2L), style = .pex_xl_style[["header"]],
              txt = c("Threshold", paste0(prep$strategies, ": probability most cost-effective"),
                      paste0(prep$strategies, ": mean net benefit"), "Best on average (number)",
                      "EVPI per person"))
  grows <- g0 + 1L + seq_along(mult)
  nb_expr <- function(s, lam) {
    paste0("(", col_range(out_cols[2L * s]), "*", lam, "-", col_range(out_cols[2L * s - 1L]), ")")
  }
  ev_cols <- max(c0 + 2L * K + 3L, c0 + 7L, top_col + 1L) + seq_along(mult)
  .pex_xl_put(sh, head, ev_cols, style = .pex_xl_style[["header"]],
              txt = paste0("Largest net benefit less the best on average's, at threshold ",
                           seq_along(mult)))
  evpi <- numeric(length(mult))
  for (gi in seq_along(mult)) {
    lam <- paste0("$", L(c0), "$", grows[gi])
    w <- lam_num[gi]
    nb_w <- qaly * w - cost
    best_w <- max.col(nb_w, ties.method = "first")
    .pex_xl_put(sh, grows[gi], c0, num = w, style = .pex_xl_style[["money"]],
                formula = if (wtp > 0) paste0("pex_threshold*", .pex_xl_num(mult[gi])))
    for (s in seq_len(K)) {
      conds <- vapply(setdiff(seq_len(K), s), function(j) {
        paste0("(", nb_expr(s, lam), if (j < s) ">" else ">=", nb_expr(j, lam), ")")
      }, "")
      f <- if (length(conds)) paste0("SUMPRODUCT(", paste(conds, collapse = "*"), ")/", n) else "1"
      .pex_xl_put(sh, grows[gi], c0 + s, num = sum(best_w == s) / n, formula = f,
                  style = .pex_xl_style[["prob"]])
      .pex_xl_put(sh, grows[gi], c0 + K + s, num = mean(nb_w[, s]), style = .pex_xl_style[["money"]],
                  formula = paste0("SUMPRODUCT(", nb_expr(s, lam), ")/", n))
    }
    means <- paste0("$", L(c0 + K + 1L), "$", grows[gi], ":$", L(c0 + 2L * K), "$", grows[gi])
    star <- which.max(colMeans(nb_w))
    .pex_xl_put(sh, grows[gi], c0 + 2L * K + 1L, num = star,
                formula = paste0("MATCH(MAX(", means, "),", means, ",0)"))
    star_cell <- paste0("$", L(c0 + 2L * K + 1L), "$", grows[gi])
    gap <- apply(nb_w, 1L, max) - nb_w[, star]
    nb_cell <- vapply(seq_len(K), function(s) {
      paste0(L(out_cols[2L * s]), rows, "*", lam, "-", L(out_cols[2L * s - 1L]), rows)
    }, character(n))
    nb_cell <- matrix(nb_cell, n, K)
    f <- vapply(seq_len(n), function(i) {
      paste0("MAX(", paste(nb_cell[i, ], collapse = ","), ")-CHOOSE(", star_cell, ",",
             paste(nb_cell[i, ], collapse = ","), ")")
    }, "")
    .pex_xl_put(sh, rows, ev_cols[gi], num = gap, formula = f, style = .pex_xl_style[["money"]])
    evpi[gi] <- mean(gap)
    .pex_xl_put(sh, grows[gi], c0 + 2L * K + 2L, num = evpi[gi], style = .pex_xl_style[["money"]],
                formula = paste0("AVERAGE(", col_range(ev_cols[gi]), ")"))
  }
  # The EVPI at the threshold is the curve's at a multiple of 1.
  .pex_xl_put(sh, er, c0, txt = "EVPI at the threshold, per person", style = bold)
  at <- which(mult == 1)
  .pex_xl_put(sh, er, c0 + 3L, num = evpi[at], style = .pex_xl_style[["result_money"]],
              formula = paste0("$", L(c0 + 2L * K + 2L), "$", grows[at]))
  list(cols = cols, sheet = sh$name, rows = rows, nb_cols = nb_cols, srows = srows, runs = runs)
}
