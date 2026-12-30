# The live workbook's budget impact (D384, stage 4): the costs of the people
# who start each strategy in each year with the current and with the new
# mix, as pex_budget_impact() gives them for the base case (D72, D214, D222).

# Live budget, for a model whose budget table pex_budget_impact() can use.
# From the budget sheet (rows added in Excel count) and the price changes,
# with each strategy's costs, QALYs and life years per person in each year
# after starting it (from its live sheet, its cycles shared between the years
# as the engine shares them): the costs in each year of the budget by
# strategy and category with each mix, the budget impact, the life years,
# QALYs and people in each state, and the totals of each scenario of the
# budget table. People already in a state at the start are PExEasy's numbers,
# fixed when the workbook is written: a run that starts in a state has no
# live sheet. The structure (the years, strategies, categories and which
# price changes apply to what) is fixed when the workbook is written.
.pex_xl_budget <- function(model, prep, wb, base) {
  b <- .pex_budget(model)
  usable <- function(x) all(is.na(x$problem))
  if (nrow(b) == 0L || !usable(b) || !is.null(.pex_budget_too_long(model, b))) {
    return(invisible(NULL))
  }
  pc <- .pex_price_change_rows(model)
  bp <- .pex_budget_prevalent_rows(model)
  if (!usable(pc) || !usable(bp)) return(invisible(NULL))
  bp <- bp[bp$current > 0 | bp$new > 0, , drop = FALSE]
  all_c <- model$cost_categories$name
  chosen <- .pex_budget_choice(model$analysis_settings$budget_categories, all_c)
  cats <- if (length(chosen) > 0L && length(chosen) < length(all_c)) chosen else
    all_c[!model$cost_categories$perspective %in% "societal"]
  cats <- all_c[all_c %in% cats]
  if (!length(cats)) return(invisible(NULL))
  tree <- model$type == "decision_tree"
  out <- base$strategy_out
  strategies <- prep$strategies
  K <- length(strategies)
  C <- length(cats)
  Y <- max(b$year)
  L <- function(col) .pex_xlsx_columns(col)
  q <- function(x) paste0("\"", gsub("\"", "\"\"", x, fixed = TRUE), "\"")
  money <- .pex_xl_style[["money"]]
  value <- .pex_xl_style[["value"]]
  header <- .pex_xl_style[["header"]]
  bold <- .pex_xl_style[["bold"]]

  # The numbers, as PExEasy computes them: people, multipliers, the costs,
  # QALYs and life years per person in each year after starting, and the
  # shares of each strategy's cohort in each state at the end of each year.
  people <- .pex_budget_people(b, Y, strategies)
  mult <- .pex_budget_multipliers(pc, strategies, cats, Y)
  priced <- nrow(pc) > 0L
  if (tree) {
    total <- function(s, label) out[[s]]$totals[label, 2L]
    pp <- array(0, c(Y, K, C))
    po <- array(0, c(Y, K, 2L))
    for (s in seq_len(K)) {
      pp[1L, s, ] <- vapply(cats, \(c) total(s, paste("Cost", c)), 0)
      po[1L, s, ] <- c(total(s, "QALYs"), total(s, "Life years"))
    }
  } else {
    # The base case's cycles (the runs of scenarios and subgroups, stage 9d,
    # may have more rows).
    N <- prep$N_base %||% prep$N
    share <- .pex_year_shares(N, prep$h, Y, times = .pex_varying_times(model$settings))
    Kc <- max(which(colSums(share) > 0))
    per <- function(s, label) {
      x <- as.vector(share %*% out[[s]]$und[[label]][seq_len(N)])
      x[1L] <- x[1L] + (out[[s]]$start[[label]] %||% 0)
      x
    }
    pp <- array(0, c(Y, K, C))
    po <- array(0, c(Y, K, 2L))
    for (s in seq_len(K)) {
      for (c in seq_len(C)) pp[, s, c] <- per(s, paste("Cost", cats[c]))
      po[, s, 1L] <- per(s, "QALYs")
      po[, s, 2L] <- per(s, "Life years")
    }
  }
  prev <- if (nrow(bp) > 0L) .pex_budget_prevalent(model, bp, Y, cats)
  states <- if (!tree) model$states$name
  occ <- if (!tree) {
    times <- .pex_varying_times(model$settings)
    at <- if (is.null(times)) seq_len(Y) / prep$h else
      stats::approx(times, seq_along(times) - 1, seq_len(Y), rule = 2)$y
    whole <- abs(at - round(at)) < 1e-9 * at
    at[whole] <- round(at[whole])
    lo <- floor(at)
    w <- at - lo
    hi <- pmin(lo + 1L, prep$N_base %||% prep$N)
    o <- array(0, c(Y, K, length(states)))
    for (s in seq_len(K)) {
      tr <- out[[s]]$trace
      o[, s, ] <- tr[lo + 1L, , drop = FALSE] * (1 - w) + tr[hi + 1L, , drop = FALSE] * w
    }
    o
  }

  sh <- .pex_xl_new(wb, "Live budget", paste(
    "Live: the budget impact, the costs of the people who start each strategy in each year",
    "with the current and with the new mix."))
  .pex_xl_heading(sh, "Live budget", c(
    paste("The people who start each strategy in each year come from the budget sheet, each",
          "strategy's costs per person in each year after starting from its live sheet."),
    paste("Costs are undiscounted, as a budget is the money spent in each year; a cycle that",
          "spans the end of a year is shared between the two years."),
    if (!is.null(prev)) {
      paste("People already in a state at the start: their costs, life years, QALYs and",
            "states in each year are PExEasy's, fixed when this workbook was written.")
    }))
  sh$widths <- c(14, rep(16, 60))
  years <- seq_len(Y)

  # The budget impact, at the top: filled in below once the costs are placed.
  r_sum <- 6L
  sum_rows <- r_sum + years
  .pex_xl_put(sh, r_sum - 1L, 1L, txt = "Budget impact", style = bold)
  .pex_xl_put(sh, r_sum, 1:5, style = header,
              txt = c("Year", "Costs with the current mix", "Costs with the new mix",
                      "Budget impact", "Cumulative budget impact"))
  .pex_xl_put(sh, sum_rows, 1L, num = years)

  # The people who start each strategy in each year, with each mix.
  r <- max(sum_rows) + 3L
  .pex_xl_put(sh, r - 1L, 1L, txt = "People who start each strategy in each year",
              style = bold)
  mixes <- c("current", "new")
  mix_label <- c(current = "current mix", new = "new mix")
  .pex_xl_put(sh, r, 1L, txt = "Year", style = header)
  pcol <- matrix(1L + seq_len(2L * K), 2L, K, dimnames = list(mixes, strategies))
  .pex_xl_put(sh, r, as.vector(pcol), style = header,
              txt = as.vector(outer(mix_label, strategies, \(m, s) paste0(s, ": ", m))))
  p_rows <- r + years
  .pex_xl_put(sh, p_rows, 1L, num = years)
  bud <- model$budget
  last <- nrow(bud) + 501L
  in_rng <- function(sheet, df, field) {
    col <- L(.pex_xl_col_of(df, field))
    paste0(.pex_xl_sheet_name(sheet), "!$", col, "$2:$", col, "$", last)
  }
  for (s in seq_len(K)) {
    for (m in mixes) {
      f <- paste0("SUMPRODUCT((", in_rng("budget", bud, "year"), "=$A", p_rows, ")*(",
                  in_rng("budget", bud, "strategy"), "=", q(strategies[s]), "),",
                  in_rng("budget", bud, m), ")")
      .pex_xl_put(sh, p_rows, pcol[m, s], num = people[[m]][, s], formula = f)
    }
  }
  people_at <- function(m, s, y) paste0("$", L(pcol[m, s]), "$", p_rows[y])

  # The price changes' multipliers: a later change of the same strategy and
  # category overrides an earlier one from its year on.
  r <- max(p_rows) + 3L
  mult_at <- NULL
  if (priced) {
    .pex_xl_put(sh, r - 1L, 1L, txt = paste("Price multipliers in each year of the budget",
                                            "(from the price_changes sheet)"), style = bold)
    mcol <- matrix(1L + seq_len(K * C), C, K)
    .pex_xl_put(sh, r, 1L, txt = "Year", style = header)
    .pex_xl_put(sh, r, as.vector(mcol), style = header,
                txt = as.vector(outer(cats, strategies, \(c, s) paste0(s, ", ", c))))
    m_rows <- r + years
    .pex_xl_put(sh, m_rows, 1L, num = years)
    pcm <- model$price_changes
    in_cell <- function(row, field) {
      .pex_xl_ref(row + 1L, .pex_xl_col_of(pcm, field), "price_changes", absolute = TRUE)
    }
    for (s in seq_len(K)) {
      for (c in seq_len(C)) {
        k <- which(pcm$strategy == strategies[s] & pcm$category == cats[c])
        k <- k[order(pcm$year[k])]
        f <- if (length(k)) {
          x <- "1"
          for (j in k) {
            x <- paste0("IF($A", m_rows, ">=", in_cell(j, "year"), ",", in_cell(j, "multiplier"),
                        ",", x, ")")
          }
          x
        } else NA_character_
        .pex_xl_put(sh, m_rows, mcol[c, s], num = mult[, s, c], formula = f)
      }
    }
    mult_at <- function(s, c, y) paste0("$", L(mcol[c, s]), "$", m_rows[y])
    r <- max(m_rows) + 3L
  }

  # The share of each cycle in each year after starting (cohort models).
  if (!tree) {
    .pex_xl_put(sh, r - 1L, 1L, txt = "Share of each cycle in each year after starting",
                style = bold)
    .pex_xl_put(sh, r, 1:(Y + 1L), txt = c("Cycle", paste("Year", years)), style = header)
    s_rows <- r + seq_len(Kc)
    .pex_xl_put(sh, s_rows, 1L, num = seq_len(Kc))
    # A run with a shorter time horizon (stage 9d) counts none of the cycles
    # after it.
    horizon <- length(prep$scen$horizon) > 0L
    for (y in years) {
      .pex_xl_put(sh, s_rows, 1L + y, num = share[y, seq_len(Kc)],
                  formula = if (horizon) {
                    paste0(vapply(share[y, seq_len(Kc)], .pex_xl_num, ""), "*(A", s_rows,
                           "<=pex_n_cycles)")
                  } else NA_character_,
                  style = .pex_xl_style[["prob"]])
    }
    share_col <- function(y) paste0("$", L(1L + y), "$", min(s_rows), ":$", L(1L + y), "$",
                                    max(s_rows))
    r <- max(s_rows) + 3L
  }

  # Each strategy's costs of each category, QALYs and life years per person
  # in each year after starting it.
  .pex_xl_put(sh, r - 1L, 1L, style = bold, txt = paste(
    "Per person, in each year after starting the strategy (before price changes)"))
  .pex_xl_put(sh, r, 1L, txt = "Year after starting", style = header)
  width <- C + 2L
  ocol <- function(s, j) 1L + (s - 1L) * width + j
  for (s in seq_len(K)) {
    .pex_xl_put(sh, r, ocol(s, seq_len(width)), style = header,
                txt = paste0(strategies[s], ": ", c(paste("costs of", cats), "QALYs", "life years")))
  }
  o_rows <- r + years
  .pex_xl_put(sh, o_rows, 1L, num = years)
  labels <- c(paste("Cost", cats), "QALYs", "Life years")
  for (s in seq_len(K)) {
    sheet <- .pex_xl_sheet_name(out[[s]]$sheet)
    nums <- cbind(pp[, s, , drop = FALSE][, 1L, ], po[, s, 1L], po[, s, 2L])
    nums <- matrix(nums, Y, width)
    for (j in seq_len(width)) {
      lab <- labels[j]
      f <- if (tree) {
        c(paste0(sheet, "!$C$", out[[s]]$rows[[lab]]), rep(NA_character_, Y - 1L))
      } else {
        col <- L(out[[s]]$und_cols[[lab]])
        rng <- paste0(sheet, "!$", col, "$", out[[s]]$cycle_rows[1L], ":$", col, "$",
                      out[[s]]$cycle_rows[Kc])
        f <- paste0("SUMPRODUCT(", vapply(years, share_col, ""), ",", rng, ")")
        if (!is.null(out[[s]]$start[[lab]])) {
          f[1L] <- paste0(f[1L], "+", sheet, "!$", col, "$", out[[s]]$r0)
        }
        f
      }
      .pex_xl_put(sh, o_rows, ocol(s, j), num = nums[, j], formula = f,
                  style = if (j <= C) money else value)
    }
  }
  per_at <- function(s, j, y) paste0("$", L(ocol(s, j)), "$", o_rows[y])
  r <- max(o_rows) + 3L

  # The costs in each year of the budget, by mix, strategy and category: the
  # people who started in each year up to it times their cost per person in
  # its year after starting, times the price multiplier of the year.
  .pex_xl_put(sh, r - 1L, 1L, txt = "Costs in each year of the budget", style = bold)
  .pex_xl_put(sh, r, 1L, txt = "Year", style = header)
  ccol <- array(1L + seq_len(2L * K * C), c(C, K, 2L))
  for (mi in 1:2) {
    .pex_xl_put(sh, r, as.vector(ccol[, , mi]), style = header,
                txt = as.vector(outer(cats, strategies, \(c, s) {
                  paste0(mix_label[[mi]], ": ", s, ", ", c)
                })))
  }
  c_rows <- r + years
  .pex_xl_put(sh, c_rows, 1L, num = years)
  cost_num <- lapply(mixes, \(m) .pex_budget_costs(people[[m]], pp) * mult)
  names(cost_num) <- mixes
  if (!is.null(prev)) {
    for (m in mixes) cost_num[[m]] <- cost_num[[m]] + prev$cost[[m]] * mult
  }
  cohort <- function(m, s, y, j) {
    paste(vapply(seq_len(y), \(x) paste0(people_at(m, s, x), "*", per_at(s, j, y - x + 1L)), ""),
          collapse = "+")
  }
  for (mi in 1:2) {
    m <- mixes[mi]
    for (s in seq_len(K)) {
      for (c in seq_len(C)) {
        f <- vapply(years, function(y) {
          x <- cohort(m, s, y, c)
          if (!is.null(prev)) x <- paste0(x, "+", .pex_xl_num(prev$cost[[m]][y, s, c]))
          if (priced) paste0(mult_at(s, c, y), "*(", x, ")") else x
        }, "")
        .pex_xl_put(sh, c_rows, ccol[c, s, mi], num = cost_num[[m]][, s, c], formula = f,
                    style = money)
      }
    }
  }
  row_sum <- function(cols, rows) {
    paste0("SUM(", vapply(rows, \(y) paste(paste0("$", L(cols), "$", y), collapse = ","), ""), ")")
  }
  tot <- lapply(cost_num, rowSums)
  for (mi in 1:2) {
    .pex_xl_put(sh, sum_rows, 1L + mi, num = tot[[mi]], style = money,
                formula = row_sum(as.vector(ccol[, , mi]), c_rows))
  }
  impact <- tot$new - tot$current
  .pex_xl_put(sh, sum_rows, 4L, num = impact, style = .pex_xl_style[["result_money"]],
              formula = paste0("C", sum_rows, "-B", sum_rows))
  .pex_xl_put(sh, sum_rows, 5L, num = cumsum(impact), style = money,
              formula = c(paste0("D", sum_rows[1L]),
                          paste0("E", sum_rows[-1L] - 1L, "+D", sum_rows[-1L])))
  r <- max(c_rows) + 3L

  # By strategy and by category.
  .pex_xl_put(sh, r - 1L, 1L, txt = "Costs by strategy", style = bold)
  .pex_xl_put(sh, r, 1L, txt = "Year", style = header)
  scol <- matrix(1L + seq_len(3L * K), 3L, K)
  .pex_xl_put(sh, r, as.vector(scol), style = header, txt = as.vector(outer(
    c("current mix", "new mix", "budget impact"), strategies, \(m, s) paste0(s, ": ", m))))
  by_rows <- r + years
  .pex_xl_put(sh, by_rows, 1L, num = years)
  for (s in seq_len(K)) {
    a <- rowSums(cost_num$current[, s, , drop = FALSE])
    n <- rowSums(cost_num$new[, s, , drop = FALSE])
    .pex_xl_put(sh, by_rows, scol[1L, s], num = a, style = money,
                formula = row_sum(ccol[, s, 1L], c_rows))
    .pex_xl_put(sh, by_rows, scol[2L, s], num = n, style = money,
                formula = row_sum(ccol[, s, 2L], c_rows))
    .pex_xl_put(sh, by_rows, scol[3L, s], num = n - a, style = money,
                formula = paste0(L(scol[2L, s]), by_rows, "-", L(scol[1L, s]), by_rows))
  }
  r <- max(by_rows) + 3L
  .pex_xl_put(sh, r - 1L, 1L, txt = "Costs by category", style = bold)
  .pex_xl_put(sh, r, 1L, txt = "Year", style = header)
  kcol <- matrix(1L + seq_len(3L * C), 3L, C)
  .pex_xl_put(sh, r, as.vector(kcol), style = header, txt = as.vector(outer(
    c("current mix", "new mix", "budget impact"), cats, \(m, c) paste0(c, ": ", m))))
  bc_rows <- r + years
  .pex_xl_put(sh, bc_rows, 1L, num = years)
  for (c in seq_len(C)) {
    a <- rowSums(cost_num$current[, , c, drop = FALSE])
    n <- rowSums(cost_num$new[, , c, drop = FALSE])
    .pex_xl_put(sh, bc_rows, kcol[1L, c], num = a, style = money,
                formula = row_sum(ccol[c, , 1L], c_rows))
    .pex_xl_put(sh, bc_rows, kcol[2L, c], num = n, style = money,
                formula = row_sum(ccol[c, , 2L], c_rows))
    .pex_xl_put(sh, bc_rows, kcol[3L, c], num = n - a, style = money,
                formula = paste0(L(kcol[2L, c]), bc_rows, "-", L(kcol[1L, c]), bc_rows))
  }
  r <- max(bc_rows) + 3L

  # Life years and QALYs lived in each year (undiscounted).
  .pex_xl_put(sh, r - 1L, 1L, txt = "Life years and QALYs in each year (undiscounted)",
              style = bold)
  .pex_xl_put(sh, r, 1:7, style = header,
              txt = c("Year", "Life years, current mix", "Life years, new mix",
                      "Life years, difference", "QALYs, current mix", "QALYs, new mix",
                      "QALYs, difference"))
  ol_rows <- r + years
  .pex_xl_put(sh, ol_rows, 1L, num = years)
  oc <- lapply(people, \(p) apply(.pex_budget_costs(p, po), c(1L, 3L), sum))
  if (!is.null(prev)) oc <- Map(\(a, p) a + apply(p, c(1L, 3L), sum), oc, prev$outcomes)
  outcome_f <- function(m, j, k) {
    vapply(years, function(y) {
      x <- paste(vapply(seq_len(K), \(s) cohort(m, s, y, j), ""), collapse = "+")
      if (!is.null(prev)) x <- paste0(x, "+", .pex_xl_num(sum(prev$outcomes[[m]][y, , k])))
      x
    }, "")
  }
  for (k in 1:2) {
    first <- if (k == 2L) 2L else 5L
    j <- C + k
    .pex_xl_put(sh, ol_rows, first, num = oc$current[, k], style = value,
                formula = outcome_f("current", j, k))
    .pex_xl_put(sh, ol_rows, first + 1L, num = oc$new[, k], style = value,
                formula = outcome_f("new", j, k))
    .pex_xl_put(sh, ol_rows, first + 2L, num = oc$new[, k] - oc$current[, k], style = value,
                formula = paste0(L(first + 1L), ol_rows, "-", L(first), ol_rows))
  }
  r <- max(ol_rows) + 3L

  # People in each state at the end of each year (cohort models): each
  # strategy's trace at the end of each year after starting, linear between
  # the cycles around it.
  if (!tree) {
    .pex_xl_put(sh, r - 1L, 1L, style = bold, txt = paste(
      "Share of each strategy's cohort in each state at the end of each year after starting"))
    S <- length(states)
    tcol <- matrix(1L + seq_len(K * S), S, K)
    .pex_xl_put(sh, r, 1L, txt = "Year after starting", style = header)
    .pex_xl_put(sh, r, as.vector(tcol), style = header,
                txt = as.vector(outer(states, strategies, \(st, s) paste0(s, ": ", st))))
    t_rows <- r + years
    .pex_xl_put(sh, t_rows, 1L, num = years)
    for (s in seq_len(K)) {
      sheet <- .pex_xl_sheet_name(out[[s]]$sheet)
      for (j in seq_len(S)) {
        col <- L(out[[s]]$trace_cols[j])
        f <- paste0(sheet, "!$", col, "$", out[[s]]$r0 + lo)
        part <- w > 0
        f[part] <- paste0(f[part], "*", vapply(1 - w[part], .pex_xl_num, ""), "+", sheet, "!$",
                          col, "$", out[[s]]$r0 + hi[part], "*", vapply(w[part], .pex_xl_num, ""))
        .pex_xl_put(sh, t_rows, tcol[j, s], num = occ[, s, j], formula = f,
                    style = .pex_xl_style[["prob"]])
      }
    }
    occ_at <- function(s, j, y) paste0("$", L(tcol[j, s]), "$", t_rows[y])
    r <- max(t_rows) + 3L
    .pex_xl_put(sh, r - 1L, 1L, txt = "People in each state at the end of each year",
                style = bold)
    xcol <- matrix(1L + seq_len(3L * S), 3L, S)
    .pex_xl_put(sh, r, 1L, txt = "Year", style = header)
    .pex_xl_put(sh, r, as.vector(xcol), style = header, txt = as.vector(outer(
      c("current mix", "new mix", "difference"), states, \(m, st) paste0(st, ": ", m))))
    x_rows <- r + years
    .pex_xl_put(sh, x_rows, 1L, num = years)
    sc <- lapply(people, \(p) apply(.pex_budget_costs(p, occ), c(1L, 3L), sum))
    if (!is.null(prev)) sc <- Map(\(a, p) a + apply(p, c(1L, 3L), sum), sc, prev$states)
    for (j in seq_len(S)) {
      for (mi in 1:2) {
        m <- mixes[mi]
        f <- vapply(years, function(y) {
          x <- paste(vapply(seq_len(K), function(s) {
            paste(vapply(seq_len(y), \(z) paste0(people_at(m, s, z), "*", occ_at(s, j, y - z + 1L)),
                         ""), collapse = "+")
          }, ""), collapse = "+")
          if (!is.null(prev)) x <- paste0(x, "+", .pex_xl_num(sum(prev$states[[m]][y, , j])))
          x
        }, "")
        .pex_xl_put(sh, x_rows, xcol[mi, j], num = sc[[m]][, j], formula = f, style = value)
      }
      .pex_xl_put(sh, x_rows, xcol[3L, j], num = sc$new[, j] - sc$current[, j], style = value,
                  formula = paste0(L(xcol[2L, j]), x_rows, "-", L(xcol[1L, j]), x_rows))
    }
    r <- max(x_rows) + 3L
  }

  # The scenarios of the budget table: each one's rows replace the table's
  # rows of the same year and strategy; its costs per person are the base
  # case's.
  .pex_xl_budget_scenarios(model, sh, r, list(
    K = K, C = C, Y = Y, strategies = strategies, cats = cats, pp = pp, mult = mult,
    priced = priced, people = people, prev = prev, per_at = per_at, mult_at = mult_at,
    pcol = pcol, p_rows = p_rows, q = q))
  invisible(NULL)
}

# The budget impact of each scenario of the budget table on Live budget,
# from row `r`: the people who start each strategy in each year (the
# scenario's row where it has one, else the budget table's) and the costs
# in each year with each mix, the budget impact and its cumulative sum. A
# scenario with rows that cannot be used is left out, as PExEasy leaves out
# its budget impact.
.pex_xl_budget_scenarios <- function(model, sh, r, z) {
  bs <- .pex_budget_scenario_rows(model)
  if (nrow(bs) == 0L) return(invisible(NULL))
  bad <- unique(bs$scenario[!is.na(bs$problem)])
  names_sc <- setdiff(unique(bs$scenario), bad)
  if (!length(names_sc)) return(invisible(NULL))
  L <- function(col) .pex_xlsx_columns(col)
  money <- .pex_xl_style[["money"]]
  header <- .pex_xl_style[["header"]]
  bold <- .pex_xl_style[["bold"]]
  K <- z$K
  Y <- z$Y
  years <- seq_len(Y)
  mixes <- c("current", "new")
  raw <- model$budget_scenarios
  last <- nrow(raw) + 501L
  in_rng <- function(field) {
    col <- L(.pex_xl_col_of(raw, field))
    paste0(.pex_xl_sheet_name("budget_scenarios"), "!$", col, "$2:$", col, "$", last)
  }
  priced_pp <- function(s, k, y) {
    # The cost per person of strategy s in year k after starting, priced in
    # budget year y.
    if (!z$priced) return(paste0("(", paste(vapply(seq_len(z$C), \(c) z$per_at(s, c, k), ""),
                                           collapse = "+"), ")"))
    paste0("(", paste(vapply(seq_len(z$C), \(c) paste0(z$mult_at(s, c, y), "*", z$per_at(s, c, k)),
                             ""), collapse = "+"), ")")
  }
  for (nm in names_sc) {
    rows_sc <- bs[bs$scenario == nm, , drop = FALSE]
    people <- z$people
    for (k in seq_len(nrow(rows_sc))) {
      s <- match(rows_sc$strategy[k], z$strategies)
      for (m in mixes) people[[m]][rows_sc$year[k], s] <- rows_sc[[m]][k]
    }
    .pex_xl_put(sh, r - 1L, 1L, txt = paste0("Scenario of the budget table: ", nm), style = bold)
    .pex_xl_put(sh, r, 1L, txt = "Year", style = header)
    pcol <- z$pcol
    .pex_xl_put(sh, r, as.vector(pcol), style = header, txt = as.vector(outer(
      c("current mix", "new mix"), z$strategies, \(m, s) paste0(s, ": people, ", m))))
    p_rows <- r + years
    .pex_xl_put(sh, p_rows, 1L, num = years)
    for (s in seq_len(K)) {
      for (m in mixes) {
        match_f <- paste0("(", in_rng("scenario"), "=", z$q(nm), ")*(", in_rng("year"), "=$A",
                          p_rows, ")*(", in_rng("strategy"), "=", z$q(z$strategies[s]), ")")
        base_cell <- paste0("$", L(z$pcol[m, s]), "$", z$p_rows)
        f <- paste0("IF(SUMPRODUCT(", match_f, ")>0,SUMPRODUCT(", match_f, ",", in_rng(m), "),",
                    base_cell, ")")
        .pex_xl_put(sh, p_rows, pcol[m, s], num = people[[m]][, s], formula = f)
      }
    }
    cost <- lapply(mixes, \(m) .pex_budget_costs(people[[m]], z$pp) * z$mult)
    names(cost) <- mixes
    if (!is.null(z$prev)) {
      for (m in mixes) cost[[m]] <- cost[[m]] + z$prev$cost[[m]] * z$mult
    }
    tot <- lapply(cost, rowSums)
    c0 <- max(pcol) + 2L
    .pex_xl_put(sh, r, c0 + 0:3, style = header,
                txt = c("Costs with the current mix", "Costs with the new mix", "Budget impact",
                        "Cumulative budget impact"))
    for (mi in 1:2) {
      m <- mixes[mi]
      f <- vapply(years, function(y) {
        x <- paste(vapply(seq_len(K), function(s) {
          paste(vapply(seq_len(y), \(x) paste0("$", L(pcol[m, s]), "$", p_rows[x], "*",
                                               priced_pp(s, y - x + 1L, y)), ""), collapse = "+")
        }, ""), collapse = "+")
        if (!is.null(z$prev)) {
          x <- paste0(x, "+", .pex_xl_num(sum(z$prev$cost[[m]][y, , ] * z$mult[y, , ])))
        }
        x
      }, "")
      .pex_xl_put(sh, p_rows, c0 + mi - 1L, num = tot[[m]], formula = f, style = money)
    }
    impact <- tot$new - tot$current
    .pex_xl_put(sh, p_rows, c0 + 2L, num = impact, style = money,
                formula = paste0(L(c0 + 1L), p_rows, "-", L(c0), p_rows))
    .pex_xl_put(sh, p_rows, c0 + 3L, num = cumsum(impact), style = money,
                formula = c(paste0(L(c0 + 2L), p_rows[1L]),
                            paste0(L(c0 + 3L), p_rows[-1L] - 1L, "+", L(c0 + 2L), p_rows[-1L])))
    r <- max(p_rows) + 3L
  }
  invisible(NULL)
}
