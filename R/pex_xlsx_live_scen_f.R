# The live workbook's scenarios and subgroups (D384, stage 9d): Live scenarios
# and Live subgroups, each with a cell that picks the run (scen_run, sub_run;
# 0 is the base case), the runs' changes as inputs, and each strategy's
# results in every run by data tables (a simulation's by its macro). Each
# parameter, calculation, discount rate and the time horizon that a run
# changes takes its value in the run by IF() on the run's cell.

# What the scenarios' runs (`scenarios`, a result of pex_run_scenarios()) and
# the subgroups' (`subgroups`, of pex_run_subgroups()) change, and where their
# sheets keep it: per sheet (`sheets`), its runs and changes, with the rows of
# the changes and the cells of their values; per parameter (`par`),
# calculation (`calc`), discount rate (`disc`) and the time horizon
# (`horizon`), the runs that change it, as the condition on the run's cell
# with the cell of its value (a calculation: its formula, read by the
# engine's parser; another member of a Dirichlet group whose members the run
# changes: the members and their cells); the cycles of the base case (`N`)
# and of the longest run (`N_max`); the symbols of each calculation's other
# formulas (`alt_vars`); and each run's model.
.pex_xl_scen_plan <- function(model, scenarios = NULL, subgroups = NULL) {
  if (is.null(scenarios) && is.null(subgroups)) return(NULL)
  cohort <- model$type %in% c("markov", "psm")
  N <- if (cohort) as.integer(model$settings$n_cycles) else NA_integer_
  plan <- list(sheets = list(), par = list(), calc = list(), disc = list(), horizon = list(),
               method = list(), N = N, N_max = N, alt_vars = list())
  groups <- .pex_dirichlet_groups(model)
  parts <- list()
  if (!is.null(scenarios)) {
    ch <- .pex_scenario_changes(model)
    parts$scen <- list(name = "Live scenarios", cell = "scen_run", runs = unique(ch$scenario),
                       ch = ch, run_of = ch$scenario, bare = model)
  }
  if (!is.null(subgroups)) {
    sc <- .pex_subgroup_changes(model)
    x <- unclass(model)
    x$subgroups <- NULL
    x$subgroup_values <- NULL
    parts$sub <- list(name = "Live subgroups", cell = "sub_run", runs = model$subgroups$name,
                      ch = sc$values, run_of = sc$values$subgroup, bare = .pex_as_model(x),
                      weights = sc$weights)
  }
  add <- function(slot, name, entry) {
    plan[[slot]][[name]] <<- c(plan[[slot]][[name]], list(entry))
  }
  for (kind in names(parts)) {
    pt <- parts[[kind]]
    ch <- pt$ch
    sheet <- .pex_xl_sheet_name(pt$name)
    pt$run_ref <- paste0(sheet, "!$B$5")
    ch$run <- match(pt$run_of, pt$runs)
    ch$row <- .pex_xl_scen_first + seq_len(nrow(ch)) - 1L
    ch$value_ref <- paste0(sheet, "!$E$", ch$row)
    ch$cycles_ref <- paste0(sheet, "!$F$", ch$row)
    models <- vector("list", length(pt$runs))
    for (j in seq_along(pt$runs)) {
      at <- which(ch$run == j)
      chj <- ch[at, , drop = FALSE]
      models[[j]] <- mj <- if (length(at)) .pex_apply_changes(pt$bare, chj) else pt$bare
      if (!length(at)) next
      cond <- paste0(pt$run_ref, "=", j)
      cj <- .pex_compile(mj)
      for (i in at) {
        input <- ch$input[i]
        if (ch$kind[i] == "parameter") {
          add("par", input, list(cond = cond, ref = ch$value_ref[i]))
          # A cohort model's discount rate held by a parameter holds for the
          # whole time horizon in the run (D261).
          if (cohort && input %in% .pex_discount_names) add("disc", input, list(cond = cond))
        } else if (ch$kind[i] == "calculation") {
          e <- cj$calc_expr[[match(input, model$calculations$name)]]
          add("calc", input, list(cond = cond, expr = e))
          plan$alt_vars[[input]] <- union(plan$alt_vars[[input]], all.vars(e))
        } else if (input == "time_horizon") {
          plan$horizon <- c(plan$horizon, list(list(cond = cond, ref = ch$cycles_ref[i])))
          plan$N_max <- max(plan$N_max, as.integer(mj$settings$n_cycles))
        } else if (input %in% .pex_scenario_words) {
          # The within-cycle correction, the discount timing and steps
          # (stage 9e).
          add("method", input, list(cond = cond, value = ch$text[i]))
        } else {
          add("disc", input, list(cond = cond, ref = ch$value_ref[i]))
        }
      }
      # The other members of a Dirichlet group whose members the run
      # changes share what those leave, as the engine's.
      pars <- chj[chj$kind == "parameter", , drop = FALSE]
      for (g in groups) {
        set <- g$parameter %in% pars$input
        if (!any(set) || all(set)) next
        for (m in g$parameter[!set]) {
          add("par", m, list(cond = cond, self = m, group = g$parameter, set = g$parameter[set],
                             refs = pars$value_ref[match(g$parameter[set], pars$input)]))
        }
      }
    }
    pt$ch <- ch
    pt$models <- models
    parts[[kind]] <- pt
  }
  plan$sheets <- parts
  plan
}

# The first row of a sheet's changes.
.pex_xl_scen_first <- 8L

# The engine's preparation of `model` for the live sheets; with the runs of
# scenarios and subgroups (`plan`, from .pex_xl_scen_plan()), the cycles of
# the longest time horizon, the calculations that change with the time in any
# run's formula and the states that track the time spent in them in any run.
.pex_xl_prepare <- function(model, plan = NULL) {
  if (is.null(plan)) return(.pex_prepare(model))
  longer <- isTRUE(plan$N_max > plan$N)
  with_cycles <- function(m) {
    if (!longer) return(m)
    x <- unclass(m)
    x$settings$n_cycles <- plan$N_max
    .pex_as_model(x)
  }
  if (length(plan$alt_vars)) {
    calc <- model$calculations$name
    vars <- lapply(.pex_compile(model)$calc_expr, all.vars)
    for (nm in names(plan$alt_vars)) {
      k <- match(nm, calc)
      vars[[k]] <- union(vars[[k]], plan$alt_vars[[nm]])
    }
    order <- .pex_calc_order(calc, vars)$order
    if (length(order) != length(calc)) {
      stop("pex_write_xlsx(live = TRUE): with the formulas of the scenarios or subgroups, ",
           "calculations use each other in a circle, which the cells of one workbook cannot ",
           "hold.", call. = FALSE)
    }
  }
  prep <- .pex_prepare(with_cycles(model), alt_calc_vars = plan$alt_vars)
  if (model$type %in% c("markov", "psm")) {
    for (pt in plan$sheets) for (mj in pt$models) {
      prep$L <- pmax(prep$L, unname(.pex_tracked_states(with_cycles(mj))))
    }
  }
  prep$N_base <- plan$N
  prep$scen <- plan
  # The corrections of the base case and the runs (stage 9e): Simpson's
  # weights and the exact time in each state are written when any uses them.
  prep$corrections <- unique(c(prep$correction,
                               vapply(plan$method$correction, `[[`, "", "value")))
  prep
}

# Whether the live sheets of `prep` use the within-cycle correction
# `correction`: in the base case or in a run of scenarios (stage 9e).
.pex_xl_uses_correction <- function(prep, correction) {
  correction %in% (prep$corrections %||% prep$correction)
}

# `f` (a formula, or one per row) with its values in the runs that `alts`
# list around it: IF(the first run's condition, its value, IF(..., f)).
# `value` gives an alternative's formula.
.pex_xl_scen_if <- function(alts, f, value) {
  for (a in rev(alts)) f <- paste0("IF(", a$cond, ",", value(a), ",", f, ")")
  f
}

# The formula of calculation `k` (named `name`) of the live sheets: its base
# formula translated by `translate` and, around it, its formulas in the runs
# that change it (stage 9d).
.pex_xl_calc_formula <- function(prep, k, name, translate) {
  f <- translate(prep$calc_expr[[k]])
  alts <- prep$scen$calc[[name]]
  if (is.null(alts)) return(f)
  .pex_xl_scen_if(alts, f, \(a) translate(a$expr))
}

# A parameter's value in the runs of scenarios and subgroups (`alts`) around
# `f`, its value otherwise; `input_of` gives parameters' input cells. Another
# member of a Dirichlet group whose members the run changes is its input
# times what the changed members leave of the group's total, over the total
# of the members unchanged, as .pex_apply_changes() computes it.
.pex_xl_scen_par <- function(alts, f, input_of) {
  .pex_xl_scen_if(alts, f, function(a) {
    if (is.null(a$group)) return(a$ref)
    kept <- setdiff(a$group, a$set)
    paste0(input_of(a$self), "*((", paste(input_of(a$group), collapse = "+"), ")-(",
           paste(a$refs, collapse = "+"), "))/(", paste(input_of(kept), collapse = "+"), ")")
  })
}

# The range of a sheet's table of cycles from row `first` to the last cycle
# of the run's time horizon (pex_n_cycles, stage 9d), its rows written to
# `last`, in the columns from `col` to `col2` (letters, with `sheet`, its name
# and "!", in front); `first` is the row of the start (cycle 0) when `zero`,
# else of cycle 1. Without runs that change the time horizon, to `last`.
.pex_xl_horizon_range <- function(prep, col, first, last, col2 = col, sheet = "", zero = TRUE) {
  whole <- paste0(sheet, col, first, ":", col2, last)
  if (!length(prep$scen$horizon)) return(whole)
  width <- if (identical(col2, col)) "" else
    paste0(",", .pex_xl_col_number(col2) - .pex_xl_col_number(col) + 1L)
  paste0(sheet, col, first, ":INDEX(", whole, ",pex_n_cycles", if (zero) "+1", width, ")")
}

# The within-cycle correction's weights on the rows of the live sheets: the
# base case's cycles weighted as its time horizon weighs them, the cycles
# after it (rows written for longer runs of scenarios and subgroups, stage
# 9d) as a longer horizon's.
.pex_xl_cycle_weights <- function(prep, correction) {
  N <- prep$N
  nb <- prep$N_base %||% N
  w <- .pex_cycle_weights(correction, N)
  if (nb < N) w[seq_len(nb), ] <- .pex_cycle_weights(correction, nb)
  w
}

# The number of a column from its letters (with or without "$").
.pex_xl_col_number <- function(letters) {
  ch <- utf8ToInt(gsub("$", "", letters, fixed = TRUE)) - 64L
  sum(ch * 26L^(rev(seq_along(ch)) - 1L))
}

# Live scenarios and Live subgroups (stage 9d), from the plan on `prep`, after
# the base case's sheets: each sheet's run cell, changes and results (see
# .pex_xl_scen_sheet()). `outputs` are each strategy's costs, QALYs and life
# years on Live results (or the simulation's means). Gives the layouts the
# simulation's macro needs.
.pex_xl_scenarios <- function(model, prep, wb, base, outputs, scenarios, subgroups, fixed) {
  plan <- prep$scen
  if (is.null(plan)) return(NULL)
  lay <- list()
  for (kind in names(plan$sheets)) {
    res <- if (kind == "scen") scenarios$runs else subgroups$runs
    lay[[kind]] <- .pex_xl_scen_sheet(model, prep, wb, base, plan$sheets[[kind]], kind, res,
                                      outputs, fixed)
  }
  lay
}

# One sheet of scenarios or subgroups (`pt`, a part of the plan; `kind` "scen"
# or "sub"): the run's cell; the changes, their values as inputs (a
# calculation's formula as text: its Excel formula is in the calculation's
# cell; a time horizon in years, with its cycles); for subgroups, their
# weights and shares; each strategy's costs, QALYs and life years in every
# run, by data tables of two columns each (LibreOffice computes the first two
# columns of a table only), or written by the simulation's macro; each
# strategy's net benefit, the best strategy and the others' ICERs against
# the comparator; for subgroups, the population, the subgroups' results
# weighted by their shares. The cells hold PExEasy's results (`res`, the runs
# of pex_run_scenarios() or pex_run_subgroups()) until they are recalculated.
.pex_xl_scen_sheet <- function(model, prep, wb, base, pt, kind, res, outputs, fixed) {
  sub <- kind == "sub"
  strategies <- prep$strategies
  K <- length(strategies)
  J <- length(pt$runs)
  macro <- if (sub) "PEX_RunSubgroups" else "PEX_RunScenarios"
  word <- if (sub) "subgroup" else "scenario"
  sh <- .pex_xl_new(wb, pt$name, paste0(
    "Live: each ", word, "'s changes and each strategy's results in it, re-run by ",
    if (fixed) paste("the macro", macro) else "data tables", "."))
  .pex_xl_heading(sh, pt$name, c(
    paste0("Each run makes the changes listed for its ", word, "; set ", pt$cell, " (below) to ",
           "a run's number to see the whole model in that run, and back to 0 for the base case ",
           "(the other analyses' tables run the model as it is)."),
    if (fixed) {
      paste("The macro", macro, "runs the simulation for every run, each with the base case's",
            "random numbers as PExEasy does; until then the runs hold PExEasy's results.")
    } else {
      paste("The data tables run the model for every run: in Excel, press F9 to recalculate them",
            "after a change; until then they show PExEasy's results.")
    }))
  bold <- .pex_xl_style[["bold"]]
  header <- .pex_xl_style[["header"]]
  note <- .pex_xl_style[["note"]]
  L <- function(col) .pex_xlsx_columns(col)
  .pex_xl_put(sh, 5L, 1L, txt = "Run (0 for the base case)", style = bold)
  .pex_xl_put(sh, 5L, 2L, num = 0, style = .pex_xl_style[["input"]])
  .pex_xl_add_name(wb, pt$cell, sh$name, 5L, 2L)

  # The changes.
  ch <- pt$ch
  .pex_xl_put(sh, .pex_xl_scen_first - 1L, 1:7, style = header,
              txt = c("Run", if (sub) "Subgroup" else "Scenario", "Changes", "Kind", "Value",
                      "Cycles", "Note"))
  .pex_xl_put(sh, ch$row, 1L, num = ch$run)
  .pex_xl_put(sh, ch$row, 2L, txt = pt$runs[ch$run])
  .pex_xl_put(sh, ch$row, 3L, txt = ch$input)
  .pex_xl_put(sh, ch$row, 4L, txt = ch$kind)
  for (i in seq_len(nrow(ch))) {
    r <- ch$row[i]
    if (ch$kind[i] == "calculation") {
      .pex_xl_put(sh, r, 5L, txt = ch$text[i], style = note)
      .pex_xl_put(sh, r, 7L, txt = "its Excel formula is in the calculation's cell", style = note)
      next
    }
    .pex_xl_put(sh, r, 5L, num = ch$number[i], style = .pex_xl_style[["input"]])
    if (ch$input[i] != "time_horizon") next
    n <- as.integer(pt$models[[ch$run[i]]]$settings$n_cycles)
    if (isTRUE(prep$varying)) {
      .pex_xl_put(sh, r, 6L, num = n)
      .pex_xl_put(sh, r, 7L, style = note, txt = paste(
        "cycles of several lengths: the cycles of this time horizon are fixed when the",
        "workbook is written"))
    } else {
      # The years made whole cycles as R's round() does, halves to even.
      x <- paste0("E", r, "/cycle_length")
      .pex_xl_put(sh, r, 6L, num = n, formula = paste0(
        "IF(MOD(", x, ",1)=0.5,2*ROUND(", x, "/2,0),ROUND(", x, ",0))"))
      .pex_xl_put(sh, r, 7L, txt = "", style = note, formula = paste0(
        "IF(F", r, ">", prep$N, ",\"longer than the ", prep$N, " cycles written: write the ",
        "workbook again from PExEasy\",\"\")"))
    }
  }
  r <- max(ch$row, .pex_xl_scen_first) + 2L

  # Subgroups: their weights (blank for all: equal shares) and shares.
  if (sub) {
    w <- model$subgroups$weight
    .pex_xl_put(sh, r, 1:5, style = header,
                txt = c("Run", "Subgroup", "Description", "Weight", "Share of the population"))
    wr <- r + seq_len(J)
    .pex_xl_put(sh, wr, 1L, num = seq_len(J))
    .pex_xl_put(sh, wr, 2L, txt = pt$runs)
    .pex_xl_put(sh, wr, 3L, txt = model$subgroups$description %||% rep("", J))
    .pex_xl_put(sh, wr, 4L, num = w, style = .pex_xl_style[["input"]])
    rng <- paste0("$D$", min(wr), ":$D$", max(wr))
    .pex_xl_put(sh, wr, 5L, num = pt$weights, style = .pex_xl_style[["prob"]],
                formula = paste0("IF(COUNT(", rng, ")=0,1/", J, ",D", wr, "/SUM(", rng, "))"))
    share <- paste0("$E$", min(wr), ":$E$", max(wr))
    r <- max(wr) + 2L
  }

  # The results: a block per strategy, its runs' numbers, costs and QALYs
  # (one table), and its runs' numbers and life years (another).
  head <- r
  frow <- head + 1L
  zrow <- frow + 1L
  rows <- zrow + seq_len(J)
  prow <- if (sub) max(rows) + 1L
  all_rows <- c(zrow, rows, prow)
  c0 <- 3L + 5L * (seq_len(K) - 1L)
  cost_c <- c0 + 1L
  qaly_c <- c0 + 2L
  ly_c <- c0 + 4L
  .pex_xl_put(sh, head, 1:2, txt = c("Run", if (sub) "Subgroup" else "Scenario"), style = header)
  .pex_xl_put(sh, head, as.vector(rbind(c0, cost_c, qaly_c, c0 + 3L, ly_c)), style = header,
              txt = as.vector(rbind("Run", paste0(strategies, ": costs"),
                                    paste0(strategies, ": QALYs"), "Run",
                                    paste0(strategies, ": life years"))))
  label <- c(.pex_base_label, pt$runs, if (sub) .pex_population_label)
  .pex_xl_put(sh, all_rows, 2L, txt = label)
  .pex_xl_put(sh, c(zrow, rows), 1L, num = 0:J)
  at <- function(run, s, what) {
    v <- res[[what]][res[[if (sub) "subgroup" else "scenario"]] == run &
                       res$strategy == strategies[s]]
    if (length(v)) v[1L] else NA_real_
  }
  num <- function(s, what) vapply(label, \(run) at(run, s, what), 0)
  .pex_xl_put(sh, frow, c0, txt = .pex_base_label, style = note)
  for (s in seq_len(K)) {
    .pex_xl_put(sh, frow, c(cost_c[s], qaly_c[s], ly_c[s]),
                num = c(num(s, "cost")[1L], num(s, "qaly")[1L], num(s, "ly")[1L]),
                formula = c(outputs$cost[s], outputs$qaly[s], outputs$ly[s]),
                style = .pex_xl_style[c("money", "value", "value")])
    .pex_xl_put(sh, c(zrow, rows), c0[s], num = 0:J)
    .pex_xl_put(sh, c(zrow, rows), c0[s] + 3L, num = 0:J)
    for (w in list(list(col = cost_c[s], what = "cost", st = "money"),
                   list(col = qaly_c[s], what = "qaly", st = "value"),
                   list(col = ly_c[s], what = "ly", st = "value"))) {
      v <- num(s, w$what)
      .pex_xl_put(sh, c(zrow, rows), w$col, num = v[seq_len(J + 1L)],
                  style = .pex_xl_style[[w$st]])
      if (sub) {
        rr <- paste0(L(w$col), min(rows), ":", L(w$col), max(rows))
        .pex_xl_put(sh, prow, w$col, num = v[J + 2L], style = .pex_xl_style[[w$st]],
                    formula = paste0("SUMPRODUCT(", share, ",", rr, ")"))
      }
    }
  }
  if (!fixed) {
    sh$tables <- c(
      lapply(seq_len(K), function(s) {
        list(row = zrow, col = cost_c[s], r1 = "B5",
             ref = paste0(L(cost_c[s]), zrow, ":", L(qaly_c[s]), max(rows)))
      }),
      lapply(seq_len(K), function(s) {
        list(row = zrow, col = ly_c[s], r1 = "B5",
             ref = paste0(L(ly_c[s]), zrow, ":", L(ly_c[s]), max(rows)))
      }))
  }

  # Net benefits, the best strategy and the ICERs against the comparator.
  nb_c <- max(ly_c) + seq_len(K)
  best_c <- max(nb_c) + 1L
  comp <- match(.pex_comparator(model), strategies)
  others <- setdiff(seq_len(K), comp)
  icer_c <- best_c + seq_along(others)
  .pex_xl_put(sh, head, c(nb_c, best_c, icer_c), style = header,
              txt = c(paste0(strategies, ": net benefit"), "Best strategy",
                      paste0(strategies[others], ": ICER against ", strategies[comp])))
  wtp <- model$settings$wtp
  nb <- vapply(seq_len(K), \(s) num(s, "qaly") * wtp - num(s, "cost"), numeric(length(label)))
  nb <- matrix(nb, ncol = K)
  for (s in seq_len(K)) {
    .pex_xl_put(sh, all_rows, nb_c[s], num = nb[, s], style = .pex_xl_style[["money"]],
                formula = paste0(L(qaly_c[s]), all_rows, "*pex_threshold-", L(cost_c[s]),
                                 all_rows))
  }
  nb_rng <- paste0(L(min(nb_c)), all_rows, ":", L(max(nb_c)), all_rows)
  names_q <- paste(.pex_xl_str(strategies), collapse = ",")
  .pex_xl_put(sh, all_rows, best_c, txt = strategies[max.col(nb, ties.method = "first")],
              formula = paste0("CHOOSE(MATCH(MAX(", nb_rng, "),", nb_rng, ",0),", names_q, ")"))
  for (q in seq_along(others)) {
    s <- others[q]
    dc <- num(s, "cost") - num(comp, "cost")
    dq <- num(s, "qaly") - num(comp, "qaly")
    same <- (dc > 0 & dq > 0) | (dc < 0 & dq < 0)
    dcf <- paste0("(", L(cost_c[s]), all_rows, "-", L(cost_c[comp]), all_rows, ")")
    dqf <- paste0("(", L(qaly_c[s]), all_rows, "-", L(qaly_c[comp]), all_rows, ")")
    .pex_xl_put(sh, all_rows, icer_c[q], num = ifelse(same, dc / dq, NA_real_),
                txt = ifelse(same, NA_character_, "-"), style = .pex_xl_style[["money"]],
                formula = paste0("IF(OR(AND(", dcf, ">0,", dqf, ">0),AND(", dcf, "<0,", dqf,
                                 "<0)),", dcf, "/", dqf, ",\"-\")"))
  }
  sh$widths <- c(8, 28, rep(c(8, 16, 16, 8, 16), K), rep(16, K + 1L + length(others)))
  list(sheet = sh$name, n = J, row = zrow, cell = "B5",
       cols = as.vector(rbind(cost_c, qaly_c, ly_c)))
}

# The macro's PexScenarioInfo and PexSubgroupInfo (stage 9d): where
# PEX_RunScenarios and PEX_RunSubgroups find their sheet, runs and run cell
# and put each strategy's costs, QALYs and life years (`lay`, from
# .pex_xl_scenarios(); none: no runs).
.pex_vb_scen_info <- function(lay) {
  one <- function(proc, x) {
    c(paste0("Private Sub ", proc, "(sheetName As String, nRuns As Long, rowZero As Long, ",
             "runCell As String, outCols As Variant)"),
      if (is.null(x)) "    nRuns = 0" else c(
        paste0("    sheetName = ", .pex_vb_str(x$sheet)), paste0("    nRuns = ", x$n),
        paste0("    rowZero = ", x$row), paste0("    runCell = ", .pex_vb_str(x$cell)),
        paste0("    outCols = Array(", paste(x$cols, collapse = ", "), ")")),
      "End Sub", "")
  }
  c(one("PexScenarioInfo", lay$scen), one("PexSubgroupInfo", lay$sub))
}
