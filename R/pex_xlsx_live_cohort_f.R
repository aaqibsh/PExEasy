# Live sheets of Markov and partitioned survival models (D384) ----------------------------

# The live sheets of a Markov or partitioned survival model: the
# calculations, the time in a state, the cycles (and the boundaries of the
# curves), each strategy's sheet and the results.
.pex_xl_markov <- function(model, prep, wb, base) {
  .pex_xl_calculations(model, prep, wb, base)
  .pex_xl_time_in_state(model, prep, wb, base)
  .pex_xl_cycles(model, prep, wb, base)
  if (model$type == "psm") .pex_xl_boundaries(model, prep, wb, base)
  out <- lapply(seq_len(prep$K), function(s) .pex_xl_markov_strategy(model, prep, wb, base, s))
  .pex_xl_results(model, prep, wb, base, out)
}

# A sum of terms as a formula: "0" when there are none.
.pex_xl_sum <- function(terms) if (length(terms)) paste(terms, collapse = "+") else "0"

# The formula of a check of a row of probabilities (cells, as references):
# none below 0 or above 1 beyond the tolerances, adding up to 1; `ok` and
# `bad` are the results (as formulas).
.pex_xl_row_check <- function(cells, ok, bad) {
  x <- paste(cells, collapse = ",")
  paste0("IF(AND(MIN(", x, ")>=-1E-9,MAX(", x, ")<=1+1E-9,ABS(SUM(", x, ")-1)<=1E-6),", ok, ",",
         bad, ")")
}

# Whether a row of probabilities passes .pex_xl_row_check().
.pex_xl_row_ok <- function(p) {
  min(p) >= -.pex_tol_cell && max(p) <= 1 + .pex_tol_cell && abs(sum(p) - 1) <= .pex_tol_row
}

# Live time in state: for the states that track the time spent in them
# (tunnels, D54), each cycle in the state, from 1 to the longest tunnel, its
# time, and the calculations that change with it but not with the cycle,
# evaluated there. Formulas of a tunnel use them; others use the first cycle
# in the state, as the engine does.
.pex_xl_time_in_state <- function(model, prep, wb, base) {
  tunnels <- which(prep$L > 1L)
  if (!length(tunnels) || prep$type == "psm") return(invisible(NULL))
  Lmax <- max(prep$L)
  calc <- model$calculations
  sd_static <- which(prep$calc_sd & !prep$calc_td)
  sh <- .pex_xl_new(wb, "Live time in state", paste(
    "Live: each cycle in a state that tracks the time spent in it, and the calculations",
    "that change with it."))
  r <- .pex_xl_heading(sh, "Live time in state", c(
    paste("The states", paste(.pex_q(prep$states[tunnels]), collapse = ", "),
          "track the time spent in them: each cycle in the state, its time in years and the",
          "calculations that change with it."),
    paste("A calculation that changes with both the cycle and the time in the state has",
          "a column per cycle in the state on Live cycles.")))
  head <- r + 1L
  rows <- head + seq_len(Lmax)
  labels <- c("Cycle in the state", "Time in the state", calc$name[sd_static])
  cols <- stats::setNames(seq_along(labels), labels)
  .pex_xl_put(sh, head, cols, txt = labels, style = .pex_xl_style[["header"]])
  sh$widths <- c(14, 14, rep(16, length(sd_static)))
  .pex_xl_put(sh, rows, 1L, num = seq_len(Lmax))
  .pex_xl_put(sh, rows, 2L, num = (seq_len(Lmax) - 1) * prep$h,
              formula = paste0("(A", rows, "-1)*cycle_length"))
  e <- new.env(parent = base$env)
  assign("cycle_in_state", as.double(seq_len(Lmax)), envir = e)
  assign("time_in_state", (seq_len(Lmax) - 1) * prep$h, envir = e)
  prefix <- paste0(.pex_xl_sheet_name(sh$name), "!")
  # The references at the cycle in the state `k`: on this sheet ("{c}" for
  # its row) or, with `k`, from elsewhere.
  refs_at <- function(k = NULL) {
    out <- stats::setNames(paste0("$", .pex_xlsx_columns(cols), if (is.null(k)) "{c}" else
      paste0("$", rows[k])), c("cycle_in_state", "time_in_state", calc$name[sd_static]))
    if (!is.null(k)) out[] <- paste0(prefix, out)
    out
  }
  ctx <- .pex_xl_ctx(base, base$calc_xl, over = refs_at())
  for (k in prep$calc_order) {
    if (!(k %in% sd_static)) next
    nm <- calc$name[k]
    v <- .pex_eval(prep$calc_expr[[k]], e, Lmax, prep$calc_where[k], n_runs = 1L)
    assign(nm, v, envir = e)
    .pex_xl_put(sh, rows, cols[[nm]], num = v,
                formula = .pex_xl_calc_formula(prep, k, model$calculations$name[k], \(e) {
                  .pex_xl_translate(e, ctx, prep$calc_where[k], rows)
                }))
  }
  base$tis_env <- e
  base$tis_refs <- refs_at
  invisible(NULL)
}

# The sheet of strategy `s` of a Markov or partitioned survival model: its
# results, its transitions (or curves) and values that stay the same every
# cycle, and a row per cycle with the trace (the shares at the cycle's end),
# the people counted in each state, the transitions and values that change
# with the cycle, and the cycle's values, undiscounted and discounted. A
# state that tracks the time spent in it (a tunnel) has its people by cycle
# in the state to the right, with its transitions and values that change
# with it; transitions given as rates have their matrices on a sheet of their
# own. Gives where its totals are and their values.
.pex_xl_markov_strategy <- function(model, prep, wb, base, s) {
  st <- prep$strat[[s]]
  S <- prep$S
  N <- prep$N
  states <- prep$states
  cats <- prep$cats
  outs <- prep$outs
  n_cat <- length(cats)
  n_out <- length(outs)
  psm <- prep$type == "psm"
  rates <- isTRUE(prep$rates)
  floored <- !is.null(prep$floor)
  normed <- !is.null(prep$norms)
  exact <- identical(prep$correction, "exact")
  L <- prep$L
  dead_j <- which(prep$dead)
  alive <- which(!prep$dead)
  J <- length(alive)
  tunnels <- if (psm) integer() else which(L > 1L)
  plain <- setdiff(seq_len(S), tunnels)
  # Tunnels whose transitions change with the cycle in the state, and those
  # transitions.
  var_rows <- tunnels[lengths(st$var_cols[tunnels]) > 0L]
  is_var <- function(i, j) i %in% var_rows && j %in% st$var_cols[[i]]
  sh <- .pex_xl_new(wb, paste(.pex_xl_live_name, st$name), paste0(
    "Live: strategy ", .pex_q(st$name), ": its ", if (psm) "survival curves" else
      "transitions", ", values, the cohort's trace and each cycle's values."))
  bold <- .pex_xl_style[["bold"]]
  note <- .pex_xl_style[["note"]]
  prob <- .pex_xl_style[["prob"]]
  # A value's format: money for the cost categories (kinds 2 to 1 + their
  # number, after utility or QALYs), 4 decimals for the others.
  kind_style <- function(k) .pex_xl_style[[if (k >= 2L && k <= 1L + n_cat) "money" else "value"]]
  label_style <- function(label) {
    .pex_xl_style[[if (label == "Costs" || startsWith(label, "Cost ")) "money" else "value"]]
  }
  result_style <- function(label) {
    .pex_xl_style[[if (label == "Costs" || startsWith(label, "Cost ")) "result_money" else
      "result_value"]]
  }
  .pex_xl_heading(sh, paste("Strategy:", st$name), c(
    paste("The cohort's trace and each cycle's values, computed from Live parameters,",
          "Live calculations and Live cycles as PExEasy computes them."),
    paste("Transitions and values that change with the cycle have a column in the table of",
          "cycles; the others are in the blocks above it."),
    if (length(tunnels)) paste("A state that tracks the time spent in it has its people by",
                               "cycle in the state to the right of the table.")))
  ctx1 <- .pex_xl_ctx(base, base$calc_xl)
  ctxc <- .pex_xl_ctx(base, base$calc_xl, base$cyc_refs)
  crow <- base$cyc_rows
  cyc_ref <- function(label) {
    paste0(.pex_xl_sheet_name(base$cyc_sheet), "!$", base$cyc_cols[[label]], crow)
  }
  dfc_ref <- cyc_ref("Discount factor (costs)")
  dfe_ref <- cyc_ref("Discount factor (effects)")
  g_ref <- if (floored) cyc_ref("Probability of death (general population)")
  h_ref <- base$h_ref
  hs <- base$hs
  eval1 <- function(cl) .pex_eval(cl$expr, base$env, 1L, cl$where)
  evalN <- function(cl) .pex_eval(cl$expr, base$cenv, N, cl$where, n_runs = 1L)

  # The tunnels' parts: per tunnel, its transitions that change with the
  # cycle in the state, as a row of values above the table of cycles (`vec`)
  # or, when they also change with the cycle, columns of the table (grid);
  # its values that change with it, likewise.
  tun <- lapply(seq_len(S), function(X) {
    if (!(X %in% tunnels)) return(NULL)
    comp_j <- st$comp_col[X]
    tr <- lapply(if (X %in% var_rows) st$var_cols[[X]] else integer(), function(j) {
      comp <- identical(comp_j, j)
      cl <- if (!comp) Find(\(cl) cl$i == X && cl$j == j && !cl$comp, st$cells)
      list(j = j, cl = cl, comp = comp, grid = if (comp) st$row_td[X] else cl$td)
    })
    vals <- list()
    for (k in seq_along(st$sv)) {
      for (cl in st$sv[[k]]) if (cl$j == X && cl$sd) vals[[length(vals) + 1L]] <- list(k = k, cl = cl)
    }
    n_vec <- sum(!vapply(tr, `[[`, TRUE, "grid")) + sum(!vapply(vals, \(x) x$cl$td, TRUE)) +
      (X %in% var_rows && !st$row_td[X])
    list(tr = tr, vals = vals, n_vec = n_vec)
  })

  # The layout: results, transitions (or curves), values, then the cycles.
  res_labels <- c("Costs", "QALYs", "Life years", paste("Cost", cats), outs)
  r_res <- 5L
  res_rows <- r_res + seq_along(res_labels)
  r_tr <- max(res_rows) + 2L
  tr_rows <- r_tr + 1L + seq_len(S)
  kinds <- c("utility", cats, outs)
  kind_labels <- c("Utility", paste("Cost", cats), outs)
  r_val <- max(tr_rows) + 2L
  val_rows <- r_val + 1L + seq_along(kinds)
  r_next <- max(val_rows) + 2L
  ev_kinds <- c("qaly", cats, outs)
  if (st$has_entry) {
    r_ent <- r_next
    ent_rows <- r_ent + 1L + seq_along(ev_kinds)
    r_next <- max(ent_rows) + 2L
  }
  if (st$has_bv) {
    r_bv <- r_next
    bv_rows <- r_bv + 1L + seq_along(ev_kinds)
    r_next <- max(bv_rows) + 2L
  }
  n_above <- if (length(tunnels)) 2L + max(vapply(tun[tunnels], `[[`, 0L, "n_vec")) else 0L
  r_cyc <- max(r_next, r_tr + n_above + 1L)
  r0 <- r_cyc + 2L
  rows <- r0 + seq_len(N)
  all_rows <- c(r0, rows)
  sh$widths <- c(24, rep(14, max(S + 2L, 3L)))

  # Transitions (or curves): each row of the matrix, its static cells as
  # formulas, its complement and its check; a row that changes with the cycle
  # has its cells that change, and its complement, in columns of the cycles'
  # table; a tunnel's row that changes with the cycle in the state has them
  # to the right.
  Ps <- matrix(0, S, S)
  defined <- matrix(FALSE, S, S)
  td_cells <- list()
  matrix_ref <- function(i, j) .pex_xl_ref(tr_rows[i], 1L + j, absolute = TRUE)
  static_bad <- 0
  if (psm) {
    .pex_xl_put(sh, r_tr, 1L, txt = paste("Survival curves: the share of the cohort in each alive",
                                          "state or a later one, at the end of each cycle"),
                style = bold)
    .pex_xl_put(sh, r_tr + 1L, 1:2, txt = c("Curve of", "Formula in PExEasy"), style = bold)
    cv <- model$curves
    .pex_xl_put(sh, tr_rows[seq_len(J)], 1L, txt = states[alive])
    .pex_xl_put(sh, tr_rows[seq_len(J)], 2L,
                txt = cv$expression[match(paste(st$name, states[alive]),
                                          paste(cv$strategy, cv$state))])
  } else {
    .pex_xl_put(sh, r_tr, 1L, style = bold, txt = if (rates) {
      paste("Rates per year (rows: from; columns: to); staying (C) is what the moves out leave")
    } else "Transitions in a cycle (rows: from; columns: to)")
    .pex_xl_put(sh, r_tr + 1L, seq_len(S + 2L), txt = c("From", states, "Check"), style = bold)
    .pex_xl_put(sh, tr_rows, 1L, txt = states)
    for (cl in st$cells) {
      defined[cl$i, cl$j] <- TRUE
      if (cl$comp) next
      if (is_var(cl$i, cl$j)) {
        .pex_xl_put(sh, tr_rows[cl$i], 1L + cl$j, style = note, txt = if (cl$td) {
          "each cycle, by cycle in the state" } else "by cycle in the state")
      } else if (cl$td) {
        td_cells[[length(td_cells) + 1L]] <- cl
      } else {
        Ps[cl$i, cl$j] <- eval1(cl)
        .pex_xl_put(sh, tr_rows[cl$i], 1L + cl$j, num = Ps[cl$i, cl$j], style = prob,
                    formula = .pex_xl_translate(cl$expr, ctx1, cl$where))
      }
    }
    for (i in seq_len(S)) {
      for (j in which(!defined[i, ])) .pex_xl_put(sh, tr_rows[i], 1L + j, num = 0, style = prob)
      comp_j <- st$comp_col[i]
      td_here <- vapply(td_cells, \(cl) cl$i == i, TRUE)
      for (cl in td_cells[td_here]) {
        .pex_xl_put(sh, tr_rows[i], 1L + cl$j, txt = "each cycle", style = note)
      }
      if (rates) {
        # Staying is minus the rates of the moves out (the matrices' sheet).
        if (!is.na(comp_j)) {
          .pex_xl_put(sh, tr_rows[i], 1L + comp_j, txt = "C", style = note)
        }
        if (st$row_td[i]) {
          .pex_xl_put(sh, tr_rows[i], S + 2L, txt = "each cycle", style = note)
          next
        }
        cells <- vapply(setdiff(which(defined[i, ]), comp_j), \(j) matrix_ref(i, j), "")
        ok <- !length(cells) || min(Ps[i, ]) >= -.pex_tol_cell
        static_bad <- static_bad + !ok
        .pex_xl_put(sh, tr_rows[i], S + 2L, txt = if (ok) "OK" else "Check this row",
                    formula = if (length(cells)) paste0("IF(MIN(", paste(cells, collapse = ","),
                                                        ")>=-1E-9,\"OK\",\"Check this row\")"))
        next
      }
      if (i %in% var_rows) {
        if (!is.na(comp_j)) {
          .pex_xl_put(sh, tr_rows[i], 1L + comp_j, style = note, txt = if (st$row_td[i]) {
            "each cycle, by cycle in the state (C)" } else "by cycle in the state (C)")
        }
        .pex_xl_put(sh, tr_rows[i], S + 2L, txt = "by cycle in the state", style = note)
        next
      }
      if (st$row_td[i]) {
        if (!is.na(comp_j)) {
          .pex_xl_put(sh, tr_rows[i], 1L + comp_j, txt = "each cycle (C)", style = note)
        }
        .pex_xl_put(sh, tr_rows[i], S + 2L, txt = "each cycle", style = note)
        next
      }
      if (!is.na(comp_j)) {
        others <- setdiff(which(defined[i, ]), comp_j)
        Ps[i, comp_j] <- max(1 - sum(Ps[i, -comp_j]), 0)
        .pex_xl_put(sh, tr_rows[i], 1L + comp_j, num = Ps[i, comp_j], style = prob,
                    formula = paste0("MAX(1-(",
                                     .pex_xl_sum(vapply(others, \(j) matrix_ref(i, j), "")), "),0)"))
      }
      cells <- vapply(which(defined[i, ]), \(j) matrix_ref(i, j), "")
      ok <- .pex_xl_row_ok(Ps[i, ])
      static_bad <- static_bad + !ok
      .pex_xl_put(sh, tr_rows[i], S + 2L, txt = if (ok) "OK" else "Check this row",
                  formula = .pex_xl_row_check(cells, "\"OK\"", "\"Check this row\""))
    }
  }

  # Values of each state that stay the same every cycle; a tunnel's values
  # that change with the cycle in the state are to the right of the table.
  .pex_xl_put(sh, r_val, 1L, txt = paste("Values of a person in each state for a cycle",
                                         "(utilities per year; costs as their unit says)"),
              style = bold)
  .pex_xl_put(sh, r_val + 1L, seq_len(S + 1L), txt = c("Value", states), style = bold)
  .pex_xl_put(sh, val_rows, 1L, txt = kind_labels)
  value_block <- function(cells_by_kind, block_rows) {
    V <- lapply(cells_by_kind, function(cells) {
      v <- list(static = rep(NA_real_, S), td = vector("list", S), cell = vector("list", S))
      for (cl in cells) {
        if (cl$sd && L[cl$j] > 1L) next
        if (cl$td) {
          v$td[[cl$j]] <- evalN(cl)
          v$cell[[cl$j]] <- cl
        } else {
          v$static[cl$j] <- eval1(cl)
        }
      }
      v
    })
    for (k in seq_along(cells_by_kind)) {
      for (cl in cells_by_kind[[k]]) {
        if (cl$sd && L[cl$j] > 1L) {
          .pex_xl_put(sh, block_rows[k], 1L + cl$j, style = note, txt = if (cl$td) {
            "each cycle, by cycle in the state" } else "by cycle in the state")
        } else if (cl$td) {
          .pex_xl_put(sh, block_rows[k], 1L + cl$j, txt = "each cycle", style = note)
        } else {
          .pex_xl_put(sh, block_rows[k], 1L + cl$j, num = V[[k]]$static[cl$j], style = kind_style(k),
                      formula = .pex_xl_translate(cl$expr, ctx1, cl$where))
        }
      }
    }
    V
  }
  sv <- value_block(st$sv, val_rows)
  ev <- if (st$has_entry) {
    .pex_xl_put(sh, r_ent, 1L, txt = "Values of a person on entering each state", style = bold)
    .pex_xl_put(sh, r_ent + 1L, seq_len(S + 1L), txt = c("Value", states), style = bold)
    .pex_xl_put(sh, ent_rows, 1L, txt = c("QALYs", paste("Cost", cats), outs))
    value_block(st$ev, ent_rows)
  }
  bv <- if (st$has_bv) {
    .pex_xl_put(sh, r_bv, 1L, txt = paste("Values of a person in each state at the start,",
                                          "counted once, undiscounted"), style = bold)
    .pex_xl_put(sh, r_bv + 1L, seq_len(S + 1L), txt = c("Value", states), style = bold)
    .pex_xl_put(sh, bv_rows, 1L, txt = c("QALYs", paste("Cost", cats), outs))
    value_block(st$bv, bv_rows)
  }

  # The table of cycles: its columns.
  next_col <- 3L
  take <- function(n) {
    out <- next_col + seq_len(n) - 1L
    next_col <<- next_col + n
    out
  }
  curve_cols <- take(if (psm) J else 0L)
  clamp_cols <- take(if (psm) J else 0L)
  low_cols <- take(if (psm && floored) J else 0L)
  lim_cols <- take(if (psm) J else 0L)
  curve_check_col <- take(if (psm) 1L else 0L)
  trace_cols <- take(S)
  occ_cols <- take(S)
  entry_states <- if (st$has_entry) {
    which(vapply(seq_len(S), function(j) {
      any(vapply(st$ev, function(cells) any(vapply(cells, \(cl) cl$j == j, TRUE)), TRUE))
    }, TRUE))
  } else integer()
  # A partitioned survival model's arrivals are its new deaths (values on
  # entry are only for death).
  if (psm) entry_states <- intersect(entry_states, dead_j)
  arr_cols <- stats::setNames(take(length(entry_states)), entry_states)
  td_tr_cols <- take(length(td_cells))
  comp_rows <- if (rates) integer() else
    setdiff(which(st$row_td & !is.na(st$comp_col)), var_rows)
  comp_cols <- stats::setNames(take(length(comp_rows)), comp_rows)
  check_rows <- setdiff(which(st$row_td), var_rows)
  check_col <- if (length(check_rows)) take(1L) else integer()
  # The general population's risk of death (D225) on transitions given as
  # probabilities: for each alive state (but a tunnel whose transitions
  # change with the cycle in the state), its probability of death before it,
  # and the transitions with it.
  floor_rows <- if (floored && !psm && !rates) setdiff(alive, var_rows) else integer()
  floor_targets <- lapply(seq_len(S), function(i) {
    if (i %in% floor_rows) sort(union(which(defined[i, ]), dead_j)) else integer()
  })
  pd_cols <- stats::setNames(take(length(floor_rows)), floor_rows)
  fl_cols <- lapply(seq_len(S), function(i) stats::setNames(take(length(floor_targets[[i]])),
                                                            floor_targets[[i]]))
  td_values <- list()
  for (k in seq_along(kinds)) for (j in seq_len(S)) {
    if (!is.null(sv[[k]]$cell[[j]])) {
      td_values[[length(td_values) + 1L]] <- list(set = "sv", k = k, j = j)
    }
  }
  if (st$has_entry) for (k in seq_along(ev_kinds)) for (j in seq_len(S)) {
    if (!is.null(ev[[k]]$cell[[j]])) {
      td_values[[length(td_values) + 1L]] <- list(set = "ev", k = k, j = j)
    }
  }
  tdv_cols <- take(length(td_values))
  out_labels <- c("QALYs", "Life years", paste("Cost", cats), outs, "Costs")
  und_cols <- stats::setNames(take(length(out_labels)), out_labels)
  dis_cols <- stats::setNames(take(length(out_labels)), out_labels)
  # A label for each of a group of columns; none when the group is empty
  # (paste() would give one).
  lab <- function(...) {
    parts <- list(...)
    if (any(lengths(parts) == 0L)) character() else do.call(paste, parts)
  }
  header <- c("Cycle", "Time",
              if (psm) c(paste("Curve of", states[alive]),
                         paste("Curve of", states[alive], "(0 to 1)"),
                         if (floored) paste("Curve of", states[alive],
                                            "(with the population's risk of death)"),
                         paste("Alive in", states[alive], "or later"), "Curves to check"),
              paste("In", states), paste("Counted in", states),
              lab("Entering", states[entry_states]),
              vapply(td_cells, \(cl) paste(states[cl$i], "to", states[cl$j]), ""),
              lab(states[comp_rows], "to", states[st$comp_col[comp_rows]], "(C)"),
              if (length(check_col)) "Rows to check",
              lab("Death from", states[floor_rows], "before the population's risk"),
              unlist(lapply(floor_rows, function(i) {
                paste(states[i], "to", states[floor_targets[[i]]], "with the population's risk")
              })),
              vapply(td_values, function(x) {
                lab <- if (x$set == "sv") kind_labels[x$k] else
                  c("QALYs", paste("Cost", cats), outs)[x$k]
                paste0(lab, if (x$set == "ev") " on entering " else " in ", states[x$j])
              }, ""),
              out_labels, paste(out_labels, "(discounted)"))
  .pex_xl_put(sh, r_cyc, 1L, style = bold,
              txt = "Each cycle (the trace is the cohort's shares at the end of the cycle)")
  .pex_xl_put(sh, r_cyc + 1L, seq_along(header), txt = header, style = .pex_xl_style[["header"]])
  .pex_xl_put(sh, r0, 1L, num = 0)
  .pex_xl_put(sh, rows, 1L, num = seq_len(N))
  .pex_xl_put(sh, rows, 2L, num = if (isTRUE(prep$varying)) prep$times[seq_len(N)] else
    (seq_len(N) - 1) * prep$h, formula = cyc_ref("Time"))
  col_ref <- function(col, rr) paste0("$", .pex_xlsx_columns(col), rr)
  L_of <- function(col) .pex_xlsx_columns(col)

  # Transitions that change with the cycle, and the complements of their rows.
  Ptd <- lapply(td_cells, evalN)
  for (q in seq_along(td_cells)) {
    cl <- td_cells[[q]]
    .pex_xl_put(sh, rows, td_tr_cols[q], num = Ptd[[q]], style = prob,
                formula = .pex_xl_translate(cl$expr, ctxc, cl$where, crow))
  }
  # Each cycle's matrix as R values, before the population's risk of death:
  # P[[t]], from the static cells, the cells that change and the complements.
  Pt <- lapply(seq_len(N), function(t) {
    m <- Ps
    for (q in seq_along(td_cells)) m[td_cells[[q]]$i, td_cells[[q]]$j] <- Ptd[[q]][t]
    for (i in comp_rows) {
      cj <- st$comp_col[i]
      m[i, cj] <- 0
      m[i, cj] <- max(1 - sum(m[i, ]), 0)
    }
    m
  })
  # The references of transition i -> j on the cycles' rows, before the
  # population's risk of death; NULL if none (or if it changes with the
  # cycle in the state, or is staying under rates).
  p_ref <- function(i, j) {
    if (!defined[i, j] || is_var(i, j)) return(NULL)
    q <- which(vapply(td_cells, \(cl) cl$i == i && cl$j == j, TRUE))
    if (length(q)) return(col_ref(td_tr_cols[q], rows))
    if (identical(st$comp_col[i], j)) {
      if (rates) return(NULL)
      if (st$row_td[i]) return(col_ref(comp_cols[[as.character(i)]], rows))
    }
    rep(matrix_ref(i, j), N)
  }
  for (i in comp_rows) {
    cj <- st$comp_col[i]
    others <- setdiff(which(defined[i, ]), cj)
    refs <- lapply(others, \(j) p_ref(i, j))
    f <- vapply(seq_len(N), function(t) {
      paste0("MAX(1-(", .pex_xl_sum(vapply(refs, `[`, "", t)), "),0)")
    }, "")
    .pex_xl_put(sh, rows, comp_cols[[as.character(i)]], style = prob,
                num = vapply(Pt, \(m) m[i, cj], 0), formula = f)
  }
  if (length(check_col)) {
    f <- vapply(seq_len(N), function(t) {
      .pex_xl_sum(vapply(check_rows, function(i) {
        cells <- unlist(lapply(which(defined[i, ]), \(j) p_ref(i, j)[t]))
        if (rates) {
          if (!length(cells)) return("0")
          return(paste0("IF(MIN(", paste(cells, collapse = ","), ")>=-1E-9,0,1)"))
        }
        .pex_xl_row_check(cells, "0", "1")
      }, ""))
    }, "")
    td_bad <- vapply(Pt, function(m) {
      sum(vapply(check_rows, function(i) {
        if (rates) !(min(m[i, ]) >= -.pex_tol_cell) else !.pex_xl_row_ok(m[i, ])
      }, TRUE))
    }, 0)
    .pex_xl_put(sh, rows, check_col, num = td_bad, formula = f)
  } else {
    td_bad <- 0
  }

  # A tunnel's transitions and values that change with the cycle in the
  # state: rows of values above the table (in the columns of its people by
  # cycle in the state) or columns of the table. `at(x, t, k)` and
  # `range_at(x, t)` give their references.
  tcols <- tlab <- vec_next <- list()
  for (X in tunnels) {
    tlab[[X]] <- take(1L)
    tcols[[X]] <- take(L[X])
    vec_next[[X]] <- r_tr + 2L
    .pex_xl_put(sh, r_tr, tlab[[X]], style = bold,
                txt = paste0(states[X], ": by cycle in the state (1 to ", L[X], ")"))
    .pex_xl_put(sh, r_tr + 1L, tlab[[X]], txt = "Cycle in the state", style = bold)
    .pex_xl_put(sh, r_tr + 1L, tcols[[X]], num = seq_len(L[X]), style = bold)
  }
  at <- function(x, t, k) {
    if (x$type == "one") return(x$ref[t])
    paste0("$", L_of(x$cols[k]), "$", if (x$type == "vec") x$row else rows[t])
  }
  range_at <- function(x, t) {
    a <- L_of(x$cols[1L])
    b <- L_of(x$cols[length(x$cols)])
    r <- if (x$type == "vec") paste0("$", x$row) else rows[t]
    paste0("$", a, r, ":$", b, r)
  }
  put_vec <- function(X, label, num, f, style = prob) {
    r <- vec_next[[X]]
    vec_next[[X]] <<- r + 1L
    .pex_xl_put(sh, r, tlab[[X]], txt = label)
    .pex_xl_put(sh, r, tcols[[X]], num = num, formula = f, style = style)
    list(type = "vec", row = r, cols = tcols[[X]], num = matrix(num, N, L[X], byrow = TRUE))
  }
  put_grid <- function(X, label, num, f, style = prob) {
    cols <- take(L[X])
    .pex_xl_put(sh, r_cyc + 1L, cols, txt = paste0(label, " (cycle ", seq_len(L[X]), " in ",
                                                   states[X], ")"),
                style = .pex_xl_style[["header"]])
    for (k in seq_len(L[X])) .pex_xl_put(sh, rows, cols[k], num = num[, k], formula = f[, k],
                                         style = style)
    list(type = "grid", cols = cols, num = num)
  }
  # The contexts of a tunnel's formulas at the cycle in the state k: without
  # the cycle (`vec`) or with it (grid).
  tis_over <- function(k) base$tis_refs(k)
  grid_over <- function(k) c(base$tis_refs(k), base$tdsd_refs(k))
  vec_ctx <- function(k) .pex_xl_ctx(base, base$calc_xl, over = tis_over(k))
  grid_ctx <- function(k) .pex_xl_ctx(base, base$calc_xl, base$cyc_refs, over = grid_over(k))
  vec_vals <- function(expr, where, X) {
    .pex_eval(expr, base$tis_env, max(L), where, n_runs = 1L)[seq_len(L[X])]
  }
  grid_vals <- function(expr, where, X) {
    v <- .pex_eval(expr, base$tdsd_env, N * max(L), where, n_runs = 1L)
    matrix(v, N, max(L))[, seq_len(L[X]), drop = FALSE]
  }
  cell_vec <- function(cl, X, label) {
    f <- vapply(seq_len(L[X]), \(k) .pex_xl_translate(cl$expr, vec_ctx(k), cl$where), "")
    put_vec(X, label, vec_vals(cl$expr, cl$where, X), f)
  }
  cell_grid <- function(cl, X, label, style = prob) {
    f <- vapply(seq_len(L[X]), \(k) .pex_xl_translate(cl$expr, grid_ctx(k), cl$where, crow),
                character(N))
    put_grid(X, label, grid_vals(cl$expr, cl$where, X), matrix(f, N, L[X]), style)
  }
  # pv[[X]][[j]]: transition X -> j of a tunnel by cycle in the state, before
  # the population's risk of death ("one" where it does not change with it).
  one <- function(i, j) {
    r <- p_ref(i, j)
    list(type = "one", ref = r %||% rep("0", N),
         num = matrix(if (is.null(r)) 0 else vapply(Pt, \(m) m[i, j], 0), N, L[i]))
  }
  pv <- vector("list", S)
  tun_bad <- 0
  tun_checks <- character()
  for (X in var_rows) {
    pv[[X]] <- lapply(seq_len(S), \(j) if (defined[X, j]) one(X, j))
    for (x in Filter(\(x) !x$comp, tun[[X]]$tr)) {
      label <- paste(states[X], "to", states[x$j])
      pv[[X]][[x$j]] <- if (x$grid) cell_grid(x$cl, X, label) else cell_vec(x$cl, X, label)
    }
    comp <- Filter(\(x) x$comp, tun[[X]]$tr)
    if (length(comp)) {
      cj <- comp[[1L]]$j
      others <- setdiff(which(defined[X, ]), cj)
      num <- pmax(1 - Reduce(`+`, lapply(others, \(j) pv[[X]][[j]]$num), 0), 0)
      grid <- comp[[1L]]$grid
      f <- outer(seq_len(if (grid) N else 1L), seq_len(L[X]), Vectorize(function(t, k) {
        paste0("MAX(1-(", .pex_xl_sum(vapply(others, \(j) at(pv[[X]][[j]], t, k), "")), "),0)")
      }))
      label <- paste(states[X], "to", states[cj], "(C)")
      pv[[X]][[cj]] <- if (grid) put_grid(X, label, num, f) else put_vec(X, label, num[1L, ], f[1L, ])
    }
    # The rows to check, by cycle in the state.
    targets <- which(defined[X, ])
    ok <- matrix(TRUE, N, L[X])
    for (t in seq_len(N)) for (k in seq_len(L[X])) {
      ok[t, k] <- .pex_xl_row_ok(vapply(targets, \(j) pv[[X]][[j]]$num[t, k], 0))
    }
    grid <- st$row_td[X]
    f <- outer(seq_len(if (grid) N else 1L), seq_len(L[X]), Vectorize(function(t, k) {
      .pex_xl_row_check(vapply(targets, \(j) at(pv[[X]][[j]], t, k), ""), "0", "1")
    }))
    label <- paste("Rows of", states[X], "to check")
    chk <- if (grid) put_grid(X, label, 1 * !ok, f, 0L) else
      put_vec(X, label, 1 * !ok[1L, ], f[1L, ], 0L)
    tun_bad <- tun_bad + if (grid) sum(!ok) else sum(!ok[1L, ])
    here <- paste0(.pex_xl_sheet_name(sh$name), "!")
    whole <- if (grid) {
      .pex_xl_horizon_range(prep, paste0("$", L_of(chk$cols[1L])), rows[1L], max(rows),
                            paste0("$", L_of(chk$cols[L[X]])), sheet = here, zero = FALSE)
    } else paste0(here, range_at(chk, 1L))
    tun_checks <- c(tun_checks, paste0("SUM(", whole, ")"))
  }

  # The transitions used for the trace: with the population's risk of death
  # as the lowest, or from the rates by the matrix exponential. pt_ref(i, j)
  # gives their references (NULL where always 0), Pe[[t]] their values; a
  # tunnel's that change with the cycle in the state are in pe[[X]].
  Pe <- Pt
  pt_ref <- p_ref
  rt <- NULL
  if (rates) {
    q_ref <- function(i, j) {
      r <- p_ref(i, j)
      if (is.null(r)) NULL else paste0(.pex_xl_sheet_name(sh$name), "!", r)
    }
    Q <- lapply(Pt, function(m) {
      diag(m) <- 0
      m[m < 0] <- 0
      m
    })
    rt <- .pex_xl_rates(prep, wb, base, st, q_ref, Q)
    Pe <- rt$P
    pt_ref <- rt$P_ref
  } else if (floored && !psm) {
    raise <- function(p, g) {
      pd <- sum(p[dead_j])
      if (!(pd < g)) return(p)
      p[alive] <- p[alive] * ((1 - g) / (1 - pd))
      if (length(dead_j) == 1L) {
        p[dead_j] <- g
      } else {
        share <- if (pd > 0) p[dead_j] / pd else c(1, numeric(length(dead_j) - 1L))
        p[dead_j] <- share * g
      }
      p
    }
    for (t in seq_len(N)) for (i in floor_rows) Pe[[t]][i, ] <- raise(Pt[[t]][i, ], base$g[t])
    for (i in floor_rows) {
      pd_c <- pd_cols[[as.character(i)]]
      pd_terms <- lapply(intersect(dead_j, which(defined[i, ])), \(j) p_ref(i, j))
      .pex_xl_put(sh, rows, pd_c, style = prob,
                  num = vapply(Pt, \(m) sum(m[i, dead_j]), 0),
                  formula = vapply(seq_len(N), function(t) {
                    .pex_xl_sum(vapply(pd_terms, `[`, "", t))
                  }, ""))
      pd <- col_ref(pd_c, rows)
      for (j in floor_targets[[i]]) {
        p <- p_ref(i, j) %||% rep("0", N)
        f <- if (!(j %in% dead_j)) {
          paste0("IF(", pd, "<", g_ref, ",", p, "*((1-", g_ref, ")/(1-", pd, ")),", p, ")")
        } else if (length(dead_j) == 1L) {
          paste0("IF(", pd, "<", g_ref, ",", g_ref, ",", p, ")")
        } else {
          paste0("IF(", pd, "<", g_ref, ",IF(", pd, ">0,", p, "/", pd, ",",
                 if (j == dead_j[1L]) 1 else 0, ")*", g_ref, ",", p, ")")
        }
        .pex_xl_put(sh, rows, fl_cols[[i]][[as.character(j)]], style = prob, formula = f,
                    num = vapply(Pe, \(m) m[i, j], 0))
      }
    }
    pt_ref <- function(i, j) {
      if (i %in% floor_rows) {
        if (!(j %in% floor_targets[[i]])) return(NULL)
        return(col_ref(fl_cols[[i]][[as.character(j)]], rows))
      }
      p_ref(i, j)
    }
  }
  # A tunnel's transitions by cycle in the state, as the trace uses them.
  pe <- pv
  if (floored) {
    for (X in var_rows) {
      targets <- sort(union(which(defined[X, ]), dead_j))
      base_x <- lapply(seq_len(S), \(j) pv[[X]][[j]] %||% list(type = "one", ref = rep("0", N),
                                                                 num = matrix(0, N, L[X])))
      pd_num <- Reduce(`+`, lapply(dead_j, \(j) base_x[[j]]$num), 0)
      f <- outer(seq_len(N), seq_len(L[X]), Vectorize(function(t, k) {
        .pex_xl_sum(vapply(intersect(dead_j, which(defined[X, ])), \(j) at(base_x[[j]], t, k), ""))
      }))
      pdg <- put_grid(X, paste("Death from", states[X], "before the population's risk"),
                      pd_num, f)
      g <- matrix(base$g, N, L[X])
      low <- pd_num < g
      pe[[X]] <- vector("list", S)
      for (j in targets) {
        p <- base_x[[j]]$num
        num <- if (!(j %in% dead_j)) {
          ifelse(low, p * ((1 - g) / (1 - pd_num)), p)
        } else if (length(dead_j) == 1L) {
          ifelse(low, g, p)
        } else {
          ifelse(low, ifelse(pd_num > 0, p / pd_num, 1 * (j == dead_j[1L])) * g, p)
        }
        f <- outer(seq_len(N), seq_len(L[X]), Vectorize(function(t, k) {
          pd <- at(pdg, t, k)
          gg <- g_ref[t]
          pp <- at(base_x[[j]], t, k)
          if (!(j %in% dead_j)) {
            paste0("IF(", pd, "<", gg, ",", pp, "*((1-", gg, ")/(1-", pd, ")),", pp, ")")
          } else if (length(dead_j) == 1L) {
            paste0("IF(", pd, "<", gg, ",", gg, ",", pp, ")")
          } else {
            paste0("IF(", pd, "<", gg, ",IF(", pd, ">0,", pp, "/", pd, ",",
                   if (j == dead_j[1L]) 1 else 0, ")*", gg, ",", pp, ")")
          }
        }))
        pe[[X]][[j]] <- put_grid(X, paste(states[X], "to", states[j], "with the population's risk"),
                                 num, f)
      }
    }
  }
  # Whether transition i -> j can be other than 0 in the trace.
  moves <- function(i, j) {
    if (rates) return(TRUE)
    if (i %in% var_rows) return(!is.null(pe[[i]][[j]]))
    !is.null(pt_ref(i, j))
  }

  # The trace: the starting shares, then each cycle's shares from the last;
  # or, in a partitioned survival model, the shares from the curves.
  prev_ref <- function(j) paste0(L_of(trace_cols[j]), rows - 1L)
  here_ref <- function(j) paste0(L_of(trace_cols[j]), rows)
  M <- list()
  if (psm) {
    trace <- .pex_xl_psm_trace(prep, st, base, sh, r0, rows, curve_cols, clamp_cols, low_cols,
                               lim_cols, curve_check_col, trace_cols, alive, dead_j)
    m0 <- trace[1L, ]
    curve_bad <- attr(trace, "bad")
    curve_check <- attr(trace, "check")
  } else {
    m0 <- .pex_xl_start(model, prep, st, base, sh, r0, trace_cols, .pex_xl_ctx(base, base$calc_xl))
    trace <- matrix(0, N + 1L, S)
    trace[1L, ] <- m0
    for (X in tunnels) {
      M[[X]] <- matrix(0, N + 1L, L[X])
      M[[X]][1L, 1L] <- m0[X]
    }
    # The flow into state j from tunnel X at cycle t, as a formula and a
    # number (`Mt`: X's people by cycle in the state at the cycle's start).
    m_range <- function(X, e) {
      paste0("$", L_of(tcols[[X]][1L]), all_rows[e + 1L], ":$", L_of(tcols[[X]][L[X]]),
             all_rows[e + 1L])
    }
    flow_from <- function(X, j, t) {
      if (X %in% var_rows && !is.null(pe[[X]][[j]]) && pe[[X]][[j]]$type != "one") {
        return(paste0("SUMPRODUCT(", m_range(X, t - 1L), ",", range_at(pe[[X]][[j]], t), ")"))
      }
      r <- if (X %in% var_rows) pe[[X]][[j]]$ref[t] else pt_ref(X, j)[t]
      paste0(prev_ref(X)[t], "*", r)
    }
    flow_num <- function(X, j, t, Mt) {
      if (X %in% var_rows) {
        x <- pe[[X]][[j]]
        if (x$type != "one") return(sum(Mt * x$num[t, ]))
        return(trace[t, X] * x$num[t, 1L])
      }
      trace[t, X] * Pe[[t]][X, j]
    }
    stay_at <- function(X, t, k) {
      if (X %in% var_rows) {
        x <- pe[[X]][[X]]
        if (is.null(x)) return("0")
        return(at(x, t, k))
      }
      pt_ref(X, X)[t] %||% "0"
    }
    stay_num <- function(X, t) {
      if (X %in% var_rows) {
        x <- pe[[X]][[X]]
        return(if (is.null(x)) rep(0, L[X]) else x$num[t, ])
      }
      rep(if (moves(X, X)) Pe[[t]][X, X] else 0, L[X])
    }
    # The terms of the people moving into state j in cycle t: from the
    # ordinary states (but j itself when `others`), then from the tunnels.
    into <- function(j, t, others = FALSE) {
      terms <- character()
      for (i in plain) {
        if (moves(i, j) && !(others && i == j)) {
          terms <- c(terms, paste0(prev_ref(i)[t], "*", pt_ref(i, j)[t]))
        }
      }
      for (X in setdiff(tunnels, j)) if (moves(X, j)) terms <- c(terms, flow_from(X, j, t))
      terms
    }
    into_num <- function(j, t, others = FALSE) {
      x <- 0
      for (i in plain) {
        if (moves(i, j) && !(others && i == j)) x <- x + trace[t, i] * Pe[[t]][i, j]
      }
      for (X in setdiff(tunnels, j)) if (moves(X, j)) x <- x + flow_num(X, j, t, M[[X]][t, ])
      x
    }
    # Numbers: each cycle as the formulas compute it.
    for (t in seq_len(N)) {
      flow <- vapply(seq_len(S), \(j) into_num(j, t), 0)
      for (X in tunnels) {
        stay <- M[[X]][t, ] * stay_num(X, t)
        new <- stay[c(1L, seq_len(L[X] - 1L))]
        new[1L] <- flow[X]
        new[L[X]] <- stay[L[X] - 1L] + stay[L[X]]
        M[[X]][t + 1L, ] <- new
        flow[X] <- sum(new)
      }
      trace[t + 1L, ] <- flow
    }
    for (j in seq_len(S)) {
      if (j %in% tunnels) {
        .pex_xl_put(sh, rows, trace_cols[j], num = trace[-1L, j], style = prob,
                    formula = paste0("SUM(", vapply(seq_len(N), \(t) m_range(j, t), ""), ")"))
        next
      }
      f <- vapply(seq_len(N), \(t) .pex_xl_sum(into(j, t)), "")
      .pex_xl_put(sh, rows, trace_cols[j], num = trace[-1L, j], formula = f, style = prob)
    }
    # A tunnel's people by cycle in the state: arrivals in the first, those who
    # stay moving on by one, and staying in the last.
    for (X in tunnels) {
      .pex_xl_put(sh, r_cyc + 1L, tcols[[X]], style = .pex_xl_style[["header"]],
                  txt = paste0("In ", states[X], " (cycle ", seq_len(L[X]), " in it)"))
      .pex_xl_put(sh, r0, tcols[[X]], num = M[[X]][1L, ], style = prob,
                  formula = c(paste0(L_of(trace_cols[X]), r0), rep(NA_character_, L[X] - 1L)))
      for (k in seq_len(L[X])) {
        f <- vapply(seq_len(N), function(t) {
          prev <- function(kk) paste0(L_of(tcols[[X]][kk]), all_rows[t])
          if (k == 1L) return(.pex_xl_sum(into(X, t)))
          x <- paste0(prev(k - 1L), "*", stay_at(X, t, k - 1L))
          if (k == L[X]) x <- paste0(x, "+", prev(k), "*", stay_at(X, t, k))
          x
        }, "")
        .pex_xl_put(sh, rows, tcols[[X]][k], num = M[[X]][-1L, k], formula = f, style = prob)
      }
    }
  }
  # The people counted in each state in each cycle (the within-cycle
  # correction); with the exact time in each state, the people at the start
  # times their shares of the cycle in each state (J).
  before <- trace[-(N + 1L), , drop = FALSE]
  after <- trace[-1L, , drop = FALSE]
  w <- .pex_xl_cycle_weights(prep, if (exact) "start" else prep$correction)
  occ <- if (exact) {
    t(vapply(seq_len(N), \(t) drop(before[t, ] %*% rt$J[[t]]), numeric(S)))
  } else {
    switch(prep$correction, start = before, end = after, trapezoid = (before + after) * 0.5,
           before * w[, 1L] + after * w[, 2L])
  }
  if (S == 1L) occ <- matrix(occ, ncol = 1L)
  w_start <- if (.pex_xl_uses_correction(prep, "simpson")) cyc_ref("Weight at the start")
  w_end <- if (.pex_xl_uses_correction(prep, "simpson")) cyc_ref("Weight at the end")
  occ_formula <- function(correction, j) {
    switch(correction,
           start = prev_ref(j), end = here_ref(j),
           trapezoid = paste0("(", prev_ref(j), "+", here_ref(j), ")*0.5"),
           exact = vapply(seq_len(N), function(t) {
             paste(vapply(seq_len(S), \(i) paste0(prev_ref(i)[t], "*", rt$J_ref(i, j)[t]), ""),
                   collapse = "+")
           }, ""),
           paste0(prev_ref(j), "*", w_start, "+", here_ref(j), "*", w_end))
  }
  # A run of scenarios with another correction (stage 9e) counts its own.
  corr_alts <- prep$scen$method$correction
  for (j in seq_len(S)) {
    f <- .pex_xl_scen_if(corr_alts, occ_formula(prep$correction, j),
                         \(a) occ_formula(a$value, j))
    .pex_xl_put(sh, rows, occ_cols[j], num = occ[, j], formula = f, style = prob)
  }
  occ_ref <- function(j) paste0("$", L_of(occ_cols[j]), rows)
  # Arrivals, from the moves into each state rather than its shares less
  # those who stayed, which would subtract numbers close to 1 near the end:
  # in a partitioned survival model, the fall of the last alive state's curve
  # (the new deaths); in a tunnel, those in its first cycle; otherwise the
  # people moving in from the other states.
  arr <- matrix(0, N, S)
  for (j in entry_states) {
    if (psm) {
      lim_j <- attr(trace, "lim")
      arr[, j] <- lim_j[-(N + 1L)] - lim_j[-1L]
      lc <- L_of(lim_cols[J])
      f <- paste0(lc, rows - 1L, "-", lc, rows)
    } else if (j %in% tunnels) {
      arr[, j] <- M[[j]][-1L, 1L]
      f <- paste0(L_of(tcols[[j]][1L]), rows)
    } else {
      arr[, j] <- vapply(seq_len(N), \(t) into_num(j, t, TRUE), 0)
      f <- vapply(seq_len(N), \(t) .pex_xl_sum(into(j, t, TRUE)), "")
    }
    .pex_xl_put(sh, rows, arr_cols[[as.character(j)]], num = arr[, j], formula = f, style = prob)
  }
  arr_ref <- function(j) paste0("$", L_of(arr_cols[[as.character(j)]]), rows)

  # Values that change with the cycle.
  for (q in seq_along(td_values)) {
    x <- td_values[[q]]
    set <- if (x$set == "sv") sv else ev
    cl <- set[[x$k]]$cell[[x$j]]
    .pex_xl_put(sh, rows, tdv_cols[q], num = set[[x$k]]$td[[x$j]], style = kind_style(x$k),
                formula = .pex_xl_translate(cl$expr, ctxc, cl$where, crow))
  }
  # A tunnel's values that change with the cycle in the state, and the people
  # counted by cycle in the state (as a formula of the cycle t and its value).
  tv <- list()
  for (X in tunnels) {
    for (x in tun[[X]]$vals) {
      label <- paste(kind_labels[x$k], "in", states[X])
      tv[[length(tv) + 1L]] <- list(k = x$k, X = X, at = if (x$cl$td) {
        cell_grid(x$cl, X, label, kind_style(x$k)) } else {
        cell_vec(x$cl, X, label) })
    }
  }
  counted_by_cycle <- function(X, t) {
    p <- paste0("$", L_of(tcols[[X]][1L]), all_rows[t], ":$", L_of(tcols[[X]][L[X]]), all_rows[t])
    n <- paste0("$", L_of(tcols[[X]][1L]), all_rows[t + 1L], ":$", L_of(tcols[[X]][L[X]]),
                all_rows[t + 1L])
    switch(prep$correction, start = p, end = n, trapezoid = paste0("(", p, "+", n, ")*0.5"),
           paste0(p, "*", w_start[t], "+", n, "*", w_end[t]))
  }
  counted_num <- function(X, t) {
    b <- M[[X]][t, ]
    a <- M[[X]][t + 1L, ]
    switch(prep$correction, start = b, end = a, trapezoid = (b + a) * 0.5,
           b * w[t, 1L] + a * w[t, 2L])
  }
  # The value of kind k of state j on the cycles' rows, as references and as
  # numbers, NULL if it has none; `set` is "sv" or "ev".
  v_ref <- function(V, set, k, j, block_rows) {
    if (!is.null(V[[k]]$cell[[j]])) {
      q <- which(vapply(td_values, \(x) x$set == set && x$k == k && x$j == j, TRUE))
      return(list(ref = col_ref(tdv_cols[q], rows), num = V[[k]]$td[[j]]))
    }
    if (is.na(V[[k]]$static[j])) return(NULL)
    list(ref = rep(.pex_xl_ref(block_rows[k], 1L + j, absolute = TRUE), N),
         num = rep(V[[k]]$static[j], N))
  }
  # A cycle's value of kind k: the people counted times the state values
  # (with a tunnel's by cycle in the state), times the length of the cycle
  # where `per_year`, with QALYs times the population's utility factor
  # (D226), plus arrivals times the values on entry (kind `ek`).
  value_of <- function(k, per_year, ek) {
    terms <- list()
    num <- 0
    for (j in seq_len(S)) {
      v <- v_ref(sv, "sv", k, j, val_rows)
      if (is.null(v)) next
      terms[[length(terms) + 1L]] <- paste0(occ_ref(j), "*", v$ref)
      num <- num + occ[, j] * v$num
    }
    for (x in Filter(\(x) x$k == k, tv)) {
      terms[[length(terms) + 1L]] <- vapply(seq_len(N), function(t) {
        paste0("SUMPRODUCT(", counted_by_cycle(x$X, t), ",", range_at(x$at, t), ")")
      }, "")
      num <- num + vapply(seq_len(N), \(t) sum(counted_num(x$X, t) * x$at$num[t, ]), 0)
    }
    used <- length(terms) > 0L
    f <- if (used) do.call(paste, c(terms, sep = "+")) else rep("0", N)
    if (used && per_year) {
      f <- paste0("(", f, ")*", h_ref)
      num <- num * hs
    }
    if (used && k == 1L && normed) {
      f <- paste0(f, "*", cyc_ref("Utility factor"))
      num <- num * base$u_fac
    }
    if (!used) num <- rep(0, N)
    if (st$has_entry) {
      for (j in entry_states) {
        v <- v_ref(ev, "ev", ek, j, ent_rows)
        if (is.null(v)) next
        f <- paste0(f, "+", arr_ref(j), "*", v$ref)
        num <- num + arr[, j] * v$num
      }
    }
    list(f = f, num = num)
  }
  # Each column of values: its cached numbers per cycle, with the start in
  # the row of cycle 0 (undiscounted and discounted alike).
  und <- dis <- stats::setNames(rep(list(rep(0, N)), length(out_labels)), out_labels)
  start <- stats::setNames(rep(0, length(out_labels)), out_labels)
  put_value <- function(label, x, disc, df_ref, df) {
    .pex_xl_put(sh, rows, und_cols[[label]], num = x$num, formula = x$f, style = label_style(label))
    u <- paste0("$", L_of(und_cols[[label]]), rows)
    und[[label]] <<- x$num
    dis[[label]] <<- if (disc) x$num * df else x$num
    .pex_xl_put(sh, rows, dis_cols[[label]], num = dis[[label]], style = label_style(label),
                formula = if (disc) paste0(u, "*", df_ref) else u)
  }
  put_value("QALYs", value_of(1L, TRUE, 1L), TRUE, dfe_ref, base$df_e)
  ly <- list(f = if (J) paste0("(", do.call(paste, c(lapply(alive, occ_ref), sep = "+")), ")*",
                               h_ref) else rep("0", N),
             num = if (J) rowSums(occ[, alive, drop = FALSE]) * hs else rep(0, N))
  put_value("Life years", ly, TRUE, dfe_ref, base$df_e)
  cat_labels <- paste("Cost", cats)
  for (c in seq_len(n_cat)) {
    put_value(cat_labels[c], value_of(1L + c, prep$cat_year[c], 1L + c), TRUE, dfc_ref, base$df_c)
  }
  for (o in seq_len(n_out)) {
    put_value(outs[o], value_of(1L + n_cat + o, prep$out_year[o], 1L + n_cat + o),
              prep$out_disc[o], dfe_ref, base$df_e)
  }
  # Values at the start (D98), counted once in the row of cycle 0.
  if (st$has_bv) {
    for (k in seq_along(ev_kinds)) {
      terms <- character()
      v0 <- 0
      for (j in seq_len(S)) {
        if (is.na(bv[[k]]$static[j])) next
        terms <- c(terms, paste0(L_of(trace_cols[j]), r0, "*",
                                 .pex_xl_ref(bv_rows[k], 1L + j, absolute = TRUE)))
        v0 <- v0 + m0[j] * bv[[k]]$static[j]
      }
      if (!length(terms)) next
      label <- out_labels[k + (k > 1L)]
      start[[label]] <- v0
      .pex_xl_put(sh, r0, und_cols[[label]], num = v0, formula = .pex_xl_sum(terms),
                  style = label_style(label))
      .pex_xl_put(sh, r0, dis_cols[[label]], num = v0, style = label_style(label),
                  formula = paste0(L_of(und_cols[[label]]), r0))
    }
  }
  # Costs: the categories that the perspective counts (D278).
  counted <- which(prep$cat_w > 0)
  und$Costs <- Reduce(`+`, und[cat_labels[counted]], rep(0, N))
  dis$Costs <- Reduce(`+`, dis[cat_labels[counted]], rep(0, N))
  start[["Costs"]] <- sum(start[cat_labels[counted]])
  for (d in list(list(cols = und_cols, num = und$Costs), list(cols = dis_cols, num = dis$Costs))) {
    refs <- lapply(counted, \(c) paste0("$", L_of(d$cols[[cat_labels[c]]]), rows))
    f <- if (length(refs)) do.call(paste, c(refs, sep = "+")) else rep("0", N)
    .pex_xl_put(sh, rows, d$cols[["Costs"]], num = d$num, formula = f,
                style = .pex_xl_style[["money"]])
  }
  if (start[["Costs"]] != 0 || st$has_bv) {
    refs <- paste0(L_of(vapply(cat_labels[counted], \(l) und_cols[[l]], 0L)), r0)
    .pex_xl_put(sh, r0, und_cols[["Costs"]], num = start[["Costs"]], formula = .pex_xl_sum(refs),
                style = .pex_xl_style[["money"]])
    refs <- paste0(L_of(vapply(cat_labels[counted], \(l) dis_cols[[l]], 0L)), r0)
    .pex_xl_put(sh, r0, dis_cols[["Costs"]], num = start[["Costs"]], formula = .pex_xl_sum(refs),
                style = .pex_xl_style[["money"]])
  }

  # Totals: each column summed over the start and the cycles; the costs, the
  # categories that the perspective counts.
  # With runs that change the time horizon (stage 9d), the cycles of the
  # run's; the rows are written to the longest.
  col_sum <- function(col) paste0("SUM(", .pex_xl_horizon_range(prep, L_of(col), r0, max(rows)), ")")
  nb <- prep$N_base %||% N
  .pex_xl_put(sh, r_res, 1:3, txt = c("Results", "Discounted", "Undiscounted"), style = bold)
  .pex_xl_put(sh, res_rows, 1L, txt = res_labels)
  tot <- matrix(NA_real_, length(res_labels), 2L, dimnames = list(res_labels, NULL))
  for (k in seq_along(res_labels)[-1L]) {
    lab <- res_labels[k]
    tot[k, ] <- c(start[[lab]] + sum(dis[[lab]][seq_len(nb)]),
                  start[[lab]] + sum(und[[lab]][seq_len(nb)]))
    .pex_xl_put(sh, res_rows[k], 2L, num = tot[k, 1L], formula = col_sum(dis_cols[[lab]]),
                style = result_style(lab))
    .pex_xl_put(sh, res_rows[k], 3L, num = tot[k, 2L], formula = col_sum(und_cols[[lab]]),
                style = result_style(lab))
  }
  cat_rows <- res_rows[3L + counted]
  tot[1L, ] <- c(sum(tot[3L + counted, 1L]), sum(tot[3L + counted, 2L]))
  .pex_xl_put(sh, res_rows[1L], 2:3, num = tot[1L, ],
              formula = c(.pex_xl_sum(paste0("B", cat_rows)), .pex_xl_sum(paste0("C", cat_rows))),
              style = .pex_xl_style[["result_money"]])
  sheet <- .pex_xl_sheet_name(sh$name)
  checks <- c(
    if (psm) curve_check,
    if (!psm) paste0("COUNTIF(", sheet, "!", L_of(S + 2L), min(tr_rows), ":", L_of(S + 2L),
                     max(tr_rows), ",\"Check this row\")"),
    if (length(check_col)) {
      paste0("SUM(", .pex_xl_horizon_range(prep, L_of(check_col), min(rows), max(rows),
                                           sheet = paste0(sheet, "!"), zero = FALSE), ")")
    },
    tun_checks, rt$check)
  # An optimal policy's parts (Live MDP, stage 4e of D384), as references
  # that other sheets can use: the transitions the trace uses, what the
  # within-cycle correction counts of a person starting a cycle in a state,
  # the state values, the values on entry and at the start, the cycles'
  # lengths, utility factors and discount factors, and the starting shares.
  mdp <- if (!psm && !length(tunnels)) {
    here <- function(ref) {
      ifelse(grepl("!", ref, fixed = TRUE), ref, paste0(.pex_xl_sheet_name(sh$name), "!", ref))
    }
    value_at <- function(V, set, k, j, block_rows) {
      v <- v_ref(V, set, k, j, block_rows)
      if (!is.null(v)) v$ref <- here(v$ref)
      v
    }
    list(P = function(i, j) if (moves(i, j)) here(pt_ref(i, j)),
         correction = if (exact) "exact" else prep$correction,
         w_start = w_start, w_end = w_end,
         J = if (exact) function(i, j) {
           r <- rt$J_ref(i, j)
           if (length(r)) here(r)
         },
         sv = function(k, j) value_at(sv, "sv", k, j, val_rows),
         ev = function(k, j) if (j %in% entry_states) value_at(ev, "ev", k, j, ent_rows),
         bv = function(k, j) {
           if (st$has_bv && !is.na(bv[[k]]$static[j])) {
             here(.pex_xl_ref(bv_rows[k], 1L + j, absolute = TRUE))
           }
         },
         h = rep_len(h_ref, N), u = if (normed) cyc_ref("Utility factor"),
         dfc = dfc_ref, dfe = dfe_ref,
         m0 = here(paste0("$", L_of(trace_cols), "$", r0)))
  }
  list(sheet = sh$name, rows = stats::setNames(res_rows, res_labels), totals = tot,
       bad = static_bad + sum(td_bad) + tun_bad + (rt$bad %||% 0) + if (psm) sum(curve_bad) else 0,
       checks = checks, trace = trace, und = und, dis = dis, start = start,
       r0 = r0, cycle_rows = rows, und_cols = und_cols, trace_cols = trace_cols, mdp = mdp)
}

# The starting shares of a strategy in the row of cycle 0: the states sheet's,
# or the strategy's own (D97), formulas of the parameters with a complement.
.pex_xl_start <- function(model, prep, st, base, sh, r0, trace_cols, ctx1) {
  S <- prep$S
  if (is.null(st$start)) {
    init_col <- .pex_xl_col_of(model$states, "initial")
    m0 <- prep$init
    .pex_xl_put(sh, r0, trace_cols, num = m0, style = .pex_xl_style[["prob"]],
                formula = .pex_xl_ref(seq_len(S) + 1L, init_col, "states", absolute = TRUE))
    return(m0)
  }
  m0 <- numeric(S)
  for (cl in st$start$cells) {
    m0[cl$j] <- .pex_eval(cl$expr, base$env, 1L, cl$where)
    .pex_xl_put(sh, r0, trace_cols[cl$j], num = m0[cl$j], style = .pex_xl_style[["prob"]],
                formula = .pex_xl_translate(cl$expr, ctx1, cl$where))
  }
  given <- vapply(st$start$cells, `[[`, 0L, "j")
  for (j in setdiff(seq_len(S), c(given, st$start$comp))) {
    .pex_xl_put(sh, r0, trace_cols[j], num = 0, style = .pex_xl_style[["prob"]])
  }
  cj <- st$start$comp
  if (!is.na(cj)) {
    m0[cj] <- max(1 - sum(m0), 0)
    .pex_xl_put(sh, r0, trace_cols[cj], num = m0[cj], style = .pex_xl_style[["prob"]],
                formula = paste0("MAX(1-(",
                                 .pex_xl_sum(paste0(.pex_xlsx_columns(trace_cols[given]), r0)),
                                 "),0)"))
  }
  m0
}
# A matrix product summed as a formula sums it, left to right: X Y with
# element (i, j) the sum over m of X[i, m] Y[m, j].
.pex_xl_mm <- function(X, Y) {
  Z <- X[, 1L] %o% Y[1L, ]
  for (m in seq_len(ncol(X))[-1L]) Z <- Z + X[, m] %o% Y[m, ]
  Z
}

# The matrices of a strategy whose transitions are yearly rates (D186), on a
# sheet of their own: for each cycle (or once, when nothing changes from one
# cycle to the next), the rates used, with the general population's risk of
# death as the lowest (D225), A = the rates times the cycle length with each
# diagonal cell minus the others of its row, and exp(A) as the engine computes
# it (.pex_rates_expm()): A / 2^s with s the squarings that bring its norm to
# 1/2 or less, a Taylor polynomial of degree 14 by Horner's rule, squared s
# times. The sheet has 3 squarings more than the base case needs, done only
# when s asks for them; a check counts the cycles that would need more. With
# the exact time in each state (item 207), J = phi1(A) too, by its own Taylor
# polynomial and phi1(2A) = phi1(A) (exp(A) + I) / 2. `q_ref(i, j)` gives the
# references of the rate i -> j for each cycle (NULL where none), `Q` each
# cycle's rates as numbers. Gives the references of each cycle's
# probabilities (and shares of the cycle) and their values.
.pex_xl_rates <- function(prep, wb, base, st, q_ref, Q) {
  S <- prep$S
  N <- prep$N
  states <- prep$states
  floored <- !is.null(prep$floor)
  # J also when a run of scenarios takes the exact time in each state (stage
  # 9e).
  exact <- .pex_xl_uses_correction(prep, "exact")
  per_cycle <- any(st$row_td) || isTRUE(prep$varying) || floored
  blocks <- if (per_cycle) seq_len(N) else 1L
  dead_j <- which(prep$dead)
  alive <- which(!prep$dead)
  eye <- diag(S)
  mm <- .pex_xl_mm
  # The values, as the engine computes them.
  vals <- lapply(blocks, function(t) {
    q <- Q[[t]]
    hh <- base$hs[t]
    mu <- NA_real_
    pd <- rep(NA_real_, S)
    if (floored) {
      mu <- -log1p(-min(base$g[t], 1 - 1e-12)) / hh
      for (i in alive) {
        pd[i] <- sum(q[i, dead_j])
        if (!(pd[i] < mu)) next
        if (length(dead_j) == 1L) {
          q[i, dead_j] <- mu
        } else {
          share <- if (pd[i] > 0) q[i, dead_j] / pd[i] else c(1, numeric(length(dead_j) - 1L))
          q[i, dead_j] <- share * mu
        }
      }
    }
    A <- q * hh
    diag(A) <- 0
    diag(A) <- -rowSums(A)
    norm <- max(rowSums(abs(A)))
    sq <- if (norm > 0.5) ceiling(log2(norm / 0.5)) else 0
    list(q = q, mu = mu, pd = pd, A = A, norm = norm, sq = sq, B = A / 2^sq)
  })
  smax <- as.integer(max(vapply(vals, `[[`, 0, "sq"))) + 3L
  for (b in seq_along(vals)) {
    v <- vals[[b]]
    Tk <- list(eye + v$B / 14)
    for (k in 13:1) Tk[[length(Tk) + 1L]] <- eye + mm(v$B, Tk[[length(Tk)]]) / k
    Jk <- if (exact) {
      x <- list(eye + v$B / 15)
      for (k in 14:2) x[[length(x) + 1L]] <- eye + mm(v$B, x[[length(x)]]) / k
      x
    }
    P <- Tk[[14L]]
    Jm <- if (exact) Jk[[14L]]
    Pq <- Jq <- list()
    for (q in seq_len(smax)) {
      if (q <= v$sq) {
        if (exact) Jm <- mm(Jm, P + eye) / 2
        P <- mm(P, P)
      }
      Pq[[q]] <- P
      if (exact) Jq[[q]] <- Jm
    }
    vals[[b]]$Tk <- Tk
    vals[[b]]$Jk <- Jk
    vals[[b]]$Pq <- Pq
    vals[[b]]$Jq <- Jq
    vals[[b]]$P <- pmin(pmax(P, 0), 1)
    vals[[b]]$J <- if (exact) pmax(Jm, 0)
  }

  sh <- .pex_xl_new(wb, paste(.pex_xl_live_name, st$name, "matrices"), paste0(
    "Live: strategy ", .pex_q(st$name), ": the probabilities of each cycle from the ",
    "yearly rates, by the matrix exponential."))
  .pex_xl_heading(sh, paste("Strategy:", st$name, "- probabilities from the rates"), c(
    paste("Each cycle's probabilities are exp(A), A being the rates times the cycle length,",
          "with each diagonal cell minus the rest of its row, as PExEasy computes them:"),
    paste("A / 2^s, s the squarings that bring the norm of A to 1/2 or less; a Taylor",
          "polynomial of degree 14 by Horner's rule; then squared s times."),
    if (exact) paste("J, the share of the cycle that a person starting it in a state spends",
                     "in each state, comes from the same steps (the exact time in each state).")))
  # The columns: groups of S columns (one per state moved to) with labels.
  next_col <- 2L
  group <- function(label, n = S) {
    out <- next_col + seq_len(n) - 1L
    next_col <<- next_col + n
    attr(out, "label") <- label
    out
  }
  c_h <- group("Cycle length", 1L)
  c_mu <- if (floored) group("Population's rate of death (row: the rates of death given)", 1L)
  c_q <- group("Rates per year used")
  c_qf <- if (floored) group("Rates with the population's risk of death")
  c_a <- group("A: rates times the cycle length; staying: minus the rest of the row")
  c_norm <- group("Norm (title row: the largest)", 1L)
  c_s <- group("Squarings s", 1L)
  c_b <- group("A / 2^s")
  c_t <- lapply(14:1, \(k) group(paste("Taylor term", k)))
  c_sq <- lapply(seq_len(smax), \(q) group(paste("Squaring", q, "(if s asks for it)")))
  c_p <- group("Probabilities (between 0 and 1)")
  c_j <- if (exact) lapply(15:2, \(k) group(paste("J: Taylor term", k)))
  c_jsq <- if (exact) lapply(seq_len(smax), \(q) group(paste("J: squaring", q)))
  c_jf <- if (exact) group("J: shares of the cycle in each state")
  groups <- c(list(c_h, c_mu, c_q, c_qf, c_a, c_norm, c_s, c_b), c_t, c_sq, list(c_p), c_j, c_jsq,
              list(c_jf))
  groups <- groups[!vapply(groups, is.null, TRUE)]
  head1 <- 5L
  head2 <- 6L
  for (g in groups) {
    .pex_xl_put(sh, head1, g[1L], txt = attr(g, "label"), style = .pex_xl_style[["bold"]])
    if (length(g) == S) .pex_xl_put(sh, head2, g, txt = states, style = .pex_xl_style[["header"]])
  }
  .pex_xl_put(sh, head2, 1L, txt = "From", style = .pex_xl_style[["header"]])
  sh$widths <- c(22, rep(13, next_col - 2L))
  prefix <- paste0(.pex_xl_sheet_name(sh$name), "!")
  ref <- function(r, col) .pex_xl_ref(r, col)
  cyc_ref <- function(label, t) {
    paste0(.pex_xl_sheet_name(base$cyc_sheet), "!$", base$cyc_cols[[label]], base$cyc_rows[t])
  }
  prob <- .pex_xl_style[["prob"]]
  # A matrix product as a formula: the sum over m of X[i, m] Y[m, j], each
  # matrix given by its first row and first column.
  prod_f <- function(rb, xc, yc, i, j, y_plus_eye = FALSE) {
    terms <- vapply(seq_len(S), function(m) {
      y <- ref(rb + m, yc[j])
      if (y_plus_eye && m == j) y <- paste0("(", y, "+1)")
      paste0(ref(rb + i, xc[m]), "*", y)
    }, "")
    paste(terms, collapse = "+")
  }
  row0 <- head2 + 2L
  starts <- row0 + (seq_along(blocks) - 1L) * (S + 2L)
  for (b in seq_along(blocks)) {
    t <- blocks[b]
    v <- vals[[b]]
    rb <- starts[b]
    rr <- rb + seq_len(S)
    .pex_xl_put(sh, rb, 1L, txt = if (per_cycle) paste("Cycle", t) else "Every cycle",
                style = .pex_xl_style[["bold"]])
    .pex_xl_put(sh, rr, 1L, txt = states)
    .pex_xl_put(sh, rb, c_h, num = base$hs[t], formula = base$h_ref[t])
    h_cell <- .pex_xl_ref(rb, c_h, absolute = TRUE)
    for (i in seq_len(S)) {
      for (j in seq_len(S)) {
        r_ij <- if (i != j) q_ref(i, j) else NULL
        .pex_xl_put(sh, rr[i], c_q[j], num = if (i == j) 0 else Q[[t]][i, j],
                    style = prob,
                    formula = if (is.null(r_ij)) NA_character_ else paste0("MAX(", r_ij[t], ",0)"))
      }
    }
    q_src <- c_q
    if (floored) {
      mu_cell <- .pex_xl_ref(rb, c_mu, absolute = TRUE)
      .pex_xl_put(sh, rb, c_mu, num = v$mu, style = prob, formula = paste0(
        "-LN(1-MIN(", cyc_ref("Probability of death (general population)", t), ",1-1E-12))/",
        h_cell))
      for (i in seq_len(S)) {
        if (prep$dead[i]) {
          .pex_xl_put(sh, rr[i], c_qf, num = v$q[i, ], style = prob, formula = ref(rr[i], c_q))
          next
        }
        pd_cell <- ref(rr[i], c_mu)
        .pex_xl_put(sh, rr[i], c_mu, num = v$pd[i], style = prob,
                    formula = .pex_xl_sum(vapply(dead_j, \(j) ref(rr[i], c_q[j]), "")))
        for (j in seq_len(S)) {
          q_ij <- ref(rr[i], c_q[j])
          f <- if (!(j %in% dead_j)) q_ij else if (length(dead_j) == 1L) {
            paste0("IF(", pd_cell, "<", mu_cell, ",", mu_cell, ",", q_ij, ")")
          } else {
            paste0("IF(", pd_cell, "<", mu_cell, ",IF(", pd_cell, ">0,", q_ij, "/", pd_cell, ",",
                   if (j == dead_j[1L]) 1 else 0, ")*", mu_cell, ",", q_ij, ")")
          }
          .pex_xl_put(sh, rr[i], c_qf[j], num = v$q[i, j], style = prob, formula = f)
        }
      }
      q_src <- c_qf
    }
    for (i in seq_len(S)) {
      others <- setdiff(seq_len(S), i)
      f <- vapply(seq_len(S), function(j) {
        if (j != i) return(paste0(ref(rr[i], q_src[j]), "*", h_cell))
        paste0("-(", paste(vapply(others, \(m) ref(rr[i], c_a[m]), ""), collapse = "+"), ")")
      }, "")
      if (S == 1L) f <- "0"
      .pex_xl_put(sh, rr[i], c_a, num = v$A[i, ], formula = f)
      .pex_xl_put(sh, rr[i], c_norm, num = sum(abs(v$A[i, ])),
                  formula = paste(paste0("ABS(", vapply(seq_len(S), \(j) ref(rr[i], c_a[j]), ""),
                                         ")"), collapse = "+"))
    }
    .pex_xl_put(sh, rb, c_norm, num = v$norm,
                formula = paste0("MAX(", ref(rr[1L], c_norm), ":", ref(rr[S], c_norm), ")"))
    norm_cell <- .pex_xl_ref(rb, c_norm, absolute = TRUE)
    .pex_xl_put(sh, rb, c_s, num = v$sq, formula = paste0("IF(", norm_cell, ">0.5,ROUNDUP(LOG(",
                                                           norm_cell, "/0.5,2),0),0)"))
    s_cell <- .pex_xl_ref(rb, c_s, absolute = TRUE)
    for (i in seq_len(S)) {
      .pex_xl_put(sh, rr[i], c_b, num = v$B[i, ],
                  formula = paste0(vapply(seq_len(S), \(j) ref(rr[i], c_a[j]), ""), "/2^", s_cell))
    }
    # Horner's rule: T14 = I + B / 14, T(k) = I + B T(k + 1) / k.
    horner <- function(cols, kk, vals_k) {
      for (n in seq_along(cols)) {
        k <- kk[n]
        for (i in seq_len(S)) {
          f <- vapply(seq_len(S), function(j) {
            x <- if (n == 1L) paste0(ref(rr[i], c_b[j]), "/", k) else
              paste0("(", prod_f(rb, c_b, cols[[n - 1L]], i, j), ")/", k)
            if (i == j) paste0("1+", x) else x
          }, "")
          .pex_xl_put(sh, rr[i], cols[[n]], num = vals_k[[n]][i, ], formula = f)
        }
      }
    }
    horner(c_t, 14:1, v$Tk)
    if (exact) horner(c_j, 15:2, v$Jk)
    for (q in seq_len(smax)) {
      p_prev <- if (q == 1L) c_t[[14L]] else c_sq[[q - 1L]]
      j_prev <- if (exact) (if (q == 1L) c_j[[14L]] else c_jsq[[q - 1L]])
      for (i in seq_len(S)) {
        f <- vapply(seq_len(S), function(j) {
          paste0("IF(", q, "<=", s_cell, ",", prod_f(rb, p_prev, p_prev, i, j), ",",
                 ref(rr[i], p_prev[j]), ")")
        }, "")
        .pex_xl_put(sh, rr[i], c_sq[[q]], num = v$Pq[[q]][i, ], formula = f)
        if (exact) {
          f <- vapply(seq_len(S), function(j) {
            paste0("IF(", q, "<=", s_cell, ",(", prod_f(rb, j_prev, p_prev, i, j, TRUE), ")/2,",
                   ref(rr[i], j_prev[j]), ")")
          }, "")
          .pex_xl_put(sh, rr[i], c_jsq[[q]], num = v$Jq[[q]][i, ], formula = f)
        }
      }
    }
    for (i in seq_len(S)) {
      last <- c_sq[[smax]]
      .pex_xl_put(sh, rr[i], c_p, num = v$P[i, ], style = prob,
                  formula = paste0("MIN(MAX(", vapply(seq_len(S), \(j) ref(rr[i], last[j]), ""),
                                   ",0),1)"))
      if (exact) {
        last <- c_jsq[[smax]]
        .pex_xl_put(sh, rr[i], c_jf, num = v$J[i, ], style = prob,
                    formula = paste0("MAX(", vapply(seq_len(S), \(j) ref(rr[i], last[j]), ""),
                                     ",0)"))
      }
    }
  }
  block_of <- if (per_cycle) seq_len(N) else rep(1L, N)
  cell_refs <- function(cols) {
    function(i, j) {
      paste0(prefix, .pex_xl_ref(starts[block_of] + i, cols[j], absolute = TRUE))
    }
  }
  s_col <- .pex_xlsx_columns(c_s)
  list(
    P_ref = cell_refs(c_p), P = lapply(block_of, \(b) vals[[b]]$P),
    J_ref = if (exact) cell_refs(c_jf), J = if (exact) lapply(block_of, \(b) vals[[b]]$J),
    check = paste0("COUNTIF(", prefix, "$", s_col, "$", starts[1L], ":$", s_col, "$",
                   max(starts), ",\">", smax, "\")"),
    bad = sum(vapply(vals, `[[`, 0, "sq") > smax)
  )
}
# Partitioned survival models ---------------------------------------------------------------

# Live boundaries: the curves of a partitioned survival model are evaluated
# at the end of each cycle, with `cycle` the number of cycles completed (0 to
# the number of cycles) and `time` its time; so are the calculations that
# change with the time, again, for the curves. The curves built cycle by
# cycle (D129) add their products' columns to the right.
.pex_xl_boundaries <- function(model, prep, wb, base) {
  sh <- .pex_xl_new(wb, "Live boundaries", paste(
    "Live: the end of each cycle, where the survival curves are evaluated, and the",
    "calculations that change with the time there."))
  N <- prep$N
  varying <- isTRUE(prep$varying)
  r <- .pex_xl_heading(sh, "Live boundaries", c(
    paste("The survival curves are evaluated at the end of each cycle: cycle is the number of",
          "cycles completed and time its time in years."),
    "The calculations that change with the time are evaluated here again for the curves.",
    paste("A curve built cycle by cycle (surv_from_tp()) has its probabilities, evaluated at",
          "the start of each cycle as Live cycles gives it, and their products to the right.")))
  head <- r + 1L
  rows <- head + 1L + 0:N
  calc <- model$calculations
  td <- which(prep$calc_td)
  labels <- c("Cycles completed", "Time", if (varying) "Cycle length", calc$name[td])
  cols <- stats::setNames(seq_along(labels), labels)
  .pex_xl_put(sh, head, cols, txt = labels, style = .pex_xl_style[["header"]])
  sh$widths <- c(16, 12, rep(16, length(labels) - 2L))
  e <- 0:N
  time <- if (varying) prep$times else e * prep$h
  .pex_xl_put(sh, rows, 1L, num = e)
  if (varying) {
    lens <- prep$hs[pmin(pmax(e, 1L), N)]
    .pex_xl_put(sh, rows, 2L, num = time)
    .pex_xl_put(sh, rows, 3L, num = lens)
  } else {
    .pex_xl_put(sh, rows, 2L, num = time, formula = paste0("A", rows, "*cycle_length"))
  }
  benv <- new.env(parent = base$env)
  assign("cycle", as.double(e), envir = benv)
  assign("time", time, envir = benv)
  if (varying) assign("cycle_length", lens, envir = benv)
  prefix <- paste0(.pex_xl_sheet_name(sh$name), "!")
  local <- c(cycle = "$A{c}", time = "$B{c}", if (varying) c(cycle_length = "$C{c}"))
  for (nm in calc$name[td]) local[[nm]] <- paste0("$", .pex_xlsx_columns(cols[[nm]]), "{c}")
  refs <- stats::setNames(paste0(prefix, local), names(local))
  ctx_here <- .pex_xl_ctx(base, base$calc_xl, local)
  for (k in prep$calc_order) {
    if (!prep$calc_td[k]) next
    nm <- calc$name[k]
    v <- .pex_eval(prep$calc_expr[[k]], benv, N + 1L, prep$calc_where[k], n_runs = 1L)
    assign(nm, v, envir = benv)
    .pex_xl_put(sh, rows, cols[[nm]], num = v,
                formula = .pex_xl_calc_formula(prep, k, model$calculations$name[k], \(e) {
                  .pex_xl_translate(e, ctx_here, prep$calc_where[k], rows)
                }))
  }
  base$benv <- benv
  base$bnd_refs <- refs
  base$bnd_rows <- rows
  base$bnd_sheet <- sh
  base$bnd_head <- head
  base$bnd_next_col <- length(labels) + 1L
  invisible(NULL)
}

# A partitioned survival model's trace (boundaries 0 to N, a row each): each
# curve as its formula gives it, held between 0 and 1; with the general
# population's risk of death as the lowest (D225), each kept at most 1 - g
# of its value at the boundary before; lowered to the lowest later curve; and
# the shares: the first alive state its curve, each later one its curve minus
# the one before, the dead state 1 minus the last. A curve built cycle by
# cycle (D129) has each surv_from_tp() on Live boundaries: its probability in
# each cycle and the product of 1 minus them so far. A column counts the
# curves to check: outside 0 to 1, going up, or with a probability outside 0
# to 1. Gives the trace, with the counts and the formula of their sum as its
# attributes "bad" and "check".
.pex_xl_psm_trace <- function(prep, st, base, sh, r0, rows, curve_cols, clamp_cols, low_cols,
                              lim_cols, check_col, trace_cols, alive_states, dead_state) {
  N <- prep$N
  J <- length(alive_states)
  all_rows <- c(r0, rows)
  floored <- !is.null(prep$floor)
  prob <- .pex_xl_style[["prob"]]
  cell <- function(cols, q, rr) paste0(.pex_xlsx_columns(cols[q]), rr)
  bsh <- base$bnd_sheet
  bpre <- paste0(.pex_xl_sheet_name(bsh$name), "!")
  br <- base$bnd_rows
  ctxp <- .pex_xl_ctx(base, base$calc_xl, base$cyc_refs)
  C <- matrix(0, N + 1L, J)
  p_bad <- rep(0, N + 1L)
  p_check <- rep("", N + 1L)
  for (q in seq_len(J)) {
    cl <- st$curves[[q]]
    over <- character()
    e <- new.env(parent = base$benv)
    for (i in seq_along(cl$products)) {
      p <- .pex_eval(cl$products[[i]], base$cenv, N, cl$where, n_runs = 1L)
      surv <- numeric(N + 1L)
      surv[1L] <- 1
      for (t in seq_len(N)) surv[t + 1L] <- surv[t] * (1 - min(max(p[t], 0), 1))
      pc <- base$bnd_next_col
      sc <- pc + 1L
      base$bnd_next_col <- pc + 2L
      lab <- paste0(st$name, ": ", prep$states[alive_states[q]], ", surv_from_tp() ", i)
      .pex_xl_put(bsh, base$bnd_head, c(pc, sc), txt = paste(lab, c("probability", "survival")),
                  style = .pex_xl_style[["header"]])
      P <- .pex_xlsx_columns(pc)
      Sv <- .pex_xlsx_columns(sc)
      .pex_xl_put(bsh, br[-1L], pc, num = p, style = prob,
                  formula = .pex_xl_translate(cl$products[[i]], ctxp, cl$where, base$cyc_rows))
      .pex_xl_put(bsh, br, sc, num = surv, style = prob, formula = c(NA_character_, paste0(
        Sv, br[-(N + 1L)], "*(1-MIN(MAX(", P, br[-1L], ",0),1))")))
      nm <- paste("surv_from_tp", i)
      assign(nm, surv, envir = e)
      over[[nm]] <- paste0(bpre, "$", Sv, "{c}")
      p_bad[-1L] <- p_bad[-1L] + (p < -.pex_tol_cell | p > 1 + .pex_tol_cell)
      x <- paste0(bpre, P, br[-1L])
      p_check[-1L] <- paste0(p_check[-1L], "+IF(OR(", x, "<-1E-9,", x, ">1+1E-9),1,0)")
    }
    ctx <- .pex_xl_ctx(base, base$calc_xl, base$bnd_refs, over = over)
    C[, q] <- .pex_eval(cl$expr, e, N + 1L, cl$where, n_runs = 1L)
    .pex_xl_put(sh, all_rows, curve_cols[q], num = C[, q], style = prob,
                formula = .pex_xl_translate(cl$expr, ctx, cl$where, br))
  }
  Cc <- pmin(pmax(C, 0), 1)
  A <- Cc
  if (floored) {
    for (e in seq_len(N)) {
      kept <- Cc[e + 1L, ] / Cc[e, ]
      kept[!(Cc[e, ] > 0)] <- 0
      A[e + 1L, ] <- A[e, ] * pmin(kept, 1 - base$g[e])
    }
  }
  lim <- A
  for (q in rev(seq_len(J - 1L))) lim[, q] <- pmin(A[, q], lim[, q + 1L])
  src <- if (floored) low_cols else clamp_cols
  g_ref <- if (floored) {
    paste0(.pex_xl_sheet_name(base$cyc_sheet), "!$",
           base$cyc_cols[["Probability of death (general population)"]], base$cyc_rows)
  }
  for (q in seq_len(J)) {
    .pex_xl_put(sh, all_rows, clamp_cols[q], num = Cc[, q], style = prob,
                formula = paste0("MIN(MAX(", cell(curve_cols, q, all_rows), ",0),1)"))
    if (floored) {
      prev_c <- cell(clamp_cols, q, all_rows[-(N + 1L)])
      prev_a <- cell(low_cols, q, all_rows[-(N + 1L)])
      .pex_xl_put(sh, all_rows, low_cols[q], num = A[, q], style = prob, formula = c(
        cell(clamp_cols, q, r0),
        paste0("IF(", prev_c, ">0,", prev_a, "*MIN(", cell(clamp_cols, q, rows), "/", prev_c,
               ",1-", g_ref, "),0)")))
    }
    .pex_xl_put(sh, all_rows, lim_cols[q], num = lim[, q], style = prob,
                formula = if (q == J) cell(src, q, all_rows) else
                  paste0("MIN(", cell(src, q, all_rows), ",", cell(lim_cols, q + 1L, all_rows), ")"))
  }
  trace <- matrix(0, N + 1L, prep$S)
  trace[, alive_states[1L]] <- lim[, 1L]
  for (q in seq_len(J)[-1L]) trace[, alive_states[q]] <- lim[, q] - lim[, q - 1L]
  for (d in dead_state) trace[, d] <- 1 - lim[, J]
  for (q in seq_len(J)) {
    .pex_xl_put(sh, all_rows, trace_cols[alive_states[q]], num = trace[, alive_states[q]],
                style = prob,
                formula = if (q == 1L) cell(lim_cols, 1L, all_rows) else
                  paste0(cell(lim_cols, q, all_rows), "-", cell(lim_cols, q - 1L, all_rows)))
  }
  for (d in dead_state) {
    .pex_xl_put(sh, all_rows, trace_cols[d], num = trace[, d], style = prob,
                formula = paste0("1-", cell(lim_cols, J, all_rows)))
  }
  bad <- rowSums(C < -.pex_tol_cell | C > 1 + .pex_tol_cell) +
    rowSums(rbind(FALSE, C[-1L, , drop = FALSE] > Cc[-(N + 1L), , drop = FALSE] + .pex_tol_cell)) +
    p_bad
  f <- vapply(seq_along(all_rows), function(k) {
    x <- .pex_xl_sum(vapply(seq_len(J), function(q) {
      x <- cell(curve_cols, q, all_rows[k])
      cond <- paste0(x, "<-1E-9,", x, ">1+1E-9")
      if (k > 1L) cond <- paste0(cond, ",", x, ">", cell(clamp_cols, q, all_rows[k - 1L]), "+1E-9")
      paste0("IF(OR(", cond, "),1,0)")
    }, ""))
    paste0(x, p_check[k])
  }, "")
  .pex_xl_put(sh, all_rows, check_col, num = bad, formula = f)
  col <- .pex_xlsx_columns(check_col)
  attr(trace, "bad") <- bad
  attr(trace, "lim") <- lim[, J]
  attr(trace, "check") <- paste0("SUM(", .pex_xl_horizon_range(
    prep, col, r0, max(rows), sheet = paste0(.pex_xl_sheet_name(sh$name), "!")), ")")
  trace
}
