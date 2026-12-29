# The live workbook's severity weights and distributional analysis (D384,
# stage 4b): pex_severity() for a model with the expected QALYs of the
# general population, and pex_dcea() when its result is given, as formulas
# of the base case on Live results.

# Live severity, for a model whose analysis setting general_qalys is a number
# above 0, as the report gives pex_severity(): NICE's weights at the
# threshold. The general population's QALYs follow Settings; the weights and
# their cut-offs are inputs on the sheet (which cut-offs a weight has is
# fixed when the workbook is written).
.pex_xl_severity <- function(model, prep, wb, base, settings) {
  g <- model$analysis_settings$general_qalys
  if (!is.numeric(g) || length(g) != 1L || !is.finite(g) || g <= 0) return(invisible(NULL))
  w <- .pex_nice_severity
  strategies <- prep$strategies
  comp <- match(.pex_comparator(model), strategies)
  others <- setdiff(seq_along(strategies), comp)
  tot <- base$res_totals
  res <- .pex_xl_sheet_name(base$res_sheet)
  cost_at <- function(s) paste0(res, "!$B$", base$res_rows[s])
  qaly_at <- function(s) paste0(res, "!$C$", base$res_rows[s])
  money <- .pex_xl_style[["money"]]
  value <- .pex_xl_style[["value"]]
  header <- .pex_xl_style[["header"]]

  sh <- .pex_xl_new(wb, "Live severity", paste(
    "Live: the severity of the condition from the QALY shortfall, and each strategy's",
    "incremental QALYs weighted for it."))
  .pex_xl_heading(sh, "Live severity", c(
    paste("The QALY shortfall of the comparator against the general population of the same",
          "age and sex (Settings), and the weight its shortfall earns (NICE's, which can be",
          "changed below)."),
    "A shortfall on a cut-off takes the higher weight."))
  sh$widths <- c(34, 18, 18, 18, 18, 18, 18, 18)
  set_k <- which(settings$group == "analyses" & settings$setting == "general_qalys")
  g_f <- if (length(set_k) == 1L) .pex_xl_ref(set_k + 1L, 3L, "Settings", absolute = TRUE)
  q_c <- tot[comp, "qaly"]
  absolute <- g - q_c
  proportional <- absolute / g
  hit <- (!is.na(w$proportional) & round(proportional, 10) >= w$proportional) |
    (!is.na(w$absolute) & round(absolute, 10) >= w$absolute)
  weight <- if (any(hit)) max(w$weight[hit]) else 1
  rows <- 6:10
  .pex_xl_put(sh, rows, 1L, txt = c(
    "Expected QALYs of the general population",
    paste0("QALYs of the comparator (", strategies[comp], ")"),
    "Absolute QALY shortfall", "Proportional QALY shortfall", "Weight"))
  .pex_xl_put(sh, rows[1L], 2L, num = g, formula = g_f %||% NA_character_, style = value)
  .pex_xl_put(sh, rows[2L], 2L, num = q_c, formula = qaly_at(comp), style = value)
  .pex_xl_put(sh, rows[3L], 2L, num = absolute, formula = "B6-B7", style = value)
  .pex_xl_put(sh, rows[4L], 2L, num = proportional, formula = "B8/B6",
              style = .pex_xl_style[["prob"]])
  # The weights: a row each, with the shortfalls from which it applies.
  r_w <- 13L
  .pex_xl_put(sh, r_w - 1L, 1:3, style = header,
              txt = c("Weight", "From a proportional shortfall of", "Or an absolute shortfall of"))
  w_rows <- r_w + seq_len(nrow(w)) - 1L
  input <- .pex_xl_style[["input"]]
  .pex_xl_put(sh, w_rows, 1L, num = w$weight, style = input)
  for (k in seq_len(nrow(w))) {
    if (!is.na(w$proportional[k])) {
      .pex_xl_put(sh, w_rows[k], 2L, num = w$proportional[k], style = input)
    }
    if (!is.na(w$absolute[k])) .pex_xl_put(sh, w_rows[k], 3L, num = w$absolute[k], style = input)
  }
  terms <- vapply(seq_len(nrow(w)), function(k) {
    conds <- c(if (!is.na(w$proportional[k])) paste0("ROUND($B$9,10)>=$B$", w_rows[k]),
               if (!is.na(w$absolute[k])) paste0("ROUND($B$8,10)>=$C$", w_rows[k]))
    paste0("IF(OR(", paste(conds, collapse = ","), "),$A$", w_rows[k], ",1)")
  }, "")
  .pex_xl_put(sh, rows[5L], 2L, num = weight,
              formula = paste0("MAX(1,", paste(terms, collapse = ","), ")"),
              style = .pex_xl_style[["result_value"]])

  # Each strategy against the comparator.
  r_c <- max(w_rows) + 3L
  .pex_xl_put(sh, r_c, 1:7, style = header,
              txt = c("Strategy", "Incremental costs", "Incremental QALYs",
                      "Weighted incremental QALYs", "Weighted ICER", "Net monetary benefit",
                      "Weighted net monetary benefit"))
  c_rows <- r_c + seq_along(others)
  for (j in seq_along(others)) {
    s <- others[j]
    r <- c_rows[j]
    dc <- tot[s, "cost"] - tot[comp, "cost"]
    dq <- tot[s, "qaly"] - tot[comp, "qaly"]
    wq <- weight * dq
    same <- (dc > 0 && wq > 0) || (dc < 0 && wq < 0)
    wtp <- model$settings$wtp
    .pex_xl_put(sh, r, 1L, txt = strategies[s])
    .pex_xl_put(sh, r, 2L, num = dc, formula = paste0(cost_at(s), "-", cost_at(comp)), style = money)
    .pex_xl_put(sh, r, 3L, num = dq, formula = paste0(qaly_at(s), "-", qaly_at(comp)), style = value)
    .pex_xl_put(sh, r, 4L, num = wq, formula = paste0("$B$10*C", r), style = value)
    .pex_xl_put(sh, r, 5L, num = if (same) dc / wq else NA_real_,
                txt = if (same) NA_character_ else "not defined", style = money,
                formula = paste0("IF(OR(AND(B", r, ">0,D", r, ">0),AND(B", r, "<0,D", r,
                                 "<0)),B", r, "/D", r, ",\"not defined\")"))
    .pex_xl_put(sh, r, 6L, num = wtp * dq - dc, formula = paste0("pex_threshold*C", r, "-B", r),
                style = money)
    .pex_xl_put(sh, r, 7L, num = wtp * wq - dc, formula = paste0("pex_threshold*D", r, "-B", r),
                style = .pex_xl_style[["result_money"]])
  }
  invisible(NULL)
}

# Live DCEA, for the result `dcea` of pex_dcea() without subgroups: its
# patients, threshold, aversions and groups as inputs, each strategy's net
# health benefit shared among the groups from its incremental costs and QALYs
# on Live results, and the inequality before and after. The aversion at which
# the welfare change turns sign is PExEasy's number (a search, not a
# formula).
.pex_xl_dcea <- function(model, prep, wb, base, dcea) {
  if (is.null(dcea) || isTRUE(dcea$settings$use_subgroups)) return(invisible(NULL))
  st <- dcea$settings
  strategies <- prep$strategies
  sm <- dcea$summary
  comp <- match(sm$comparator[1L], strategies)
  ivs <- match(sm$strategy, strategies)
  g1 <- dcea$groups[dcea$groups$strategy == sm$strategy[1L], , drop = FALSE]
  G <- nrow(g1)
  res <- .pex_xl_sheet_name(base$res_sheet)
  cost_at <- function(s) paste0(res, "!$B$", base$res_rows[s])
  qaly_at <- function(s) paste0(res, "!$C$", base$res_rows[s])
  L <- function(col) .pex_xlsx_columns(col)
  money <- .pex_xl_style[["money"]]
  value <- .pex_xl_style[["value"]]
  prob <- .pex_xl_style[["prob"]]
  header <- .pex_xl_style[["header"]]
  bold <- .pex_xl_style[["bold"]]
  input <- .pex_xl_style[["input"]]

  sh <- .pex_xl_new(wb, "Live DCEA", paste(
    "Live: the distributional cost-effectiveness analysis, each strategy's net health benefit",
    "shared among groups of the population, and its effect on inequality."))
  .pex_xl_heading(sh, "Live DCEA", c(
    paste("The patients gain the strategy's incremental QALYs, shared by the groups' shares of",
          "the patients; its incremental costs displace care elsewhere, a QALY for each",
          "threshold's worth, shared by the groups' shares of the opportunity cost."),
    paste("The numbers in yellow can be changed; the incremental costs and QALYs come from",
          "Live results.")))
  sh$widths <- c(34, rep(16, 12))
  .pex_xl_put(sh, 6:9, 1L, txt = c("Patients treated", "Threshold (cost of a QALY elsewhere)",
                                   "Inequality aversion (Atkinson)", "Inequality aversion (Kolm)"))
  .pex_xl_put(sh, 6:9, 2L, num = c(st$patients, st$threshold, st$aversion, st$kolm),
              style = input)

  # The groups: inputs, and their shares.
  r_g <- 12L
  .pex_xl_put(sh, r_g - 1L, 1L, txt = "Groups, from the worst off to the best off", style = bold)
  .pex_xl_put(sh, r_g, 1:9, style = header,
              txt = c("Group", "Population", "Lifetime health (QALYs)", "Share of the patients",
                      "Share of the opportunity cost", "Population share", "Rank (middle)",
                      "(1 - aversion) x ln(health)", "Health before"))
  gr <- r_g + seq_len(G)
  rng <- function(col, rows = gr) paste0("$", L(col), "$", min(rows), ":$", L(col), "$", max(rows))
  w <- g1$population / sum(g1$population)
  rank <- cumsum(w) - w / 2
  .pex_xl_put(sh, gr, 1L, txt = g1$group)
  .pex_xl_put(sh, gr, 2L, num = g1$population, style = input)
  .pex_xl_put(sh, gr, 3L, num = g1$health, style = input)
  .pex_xl_put(sh, gr, 4L, num = g1$share_patients, style = input)
  .pex_xl_put(sh, gr, 5L, num = g1$share_cost, style = input)
  .pex_xl_put(sh, gr, 6L, num = w, formula = paste0("B", gr, "/SUM(", rng(2L), ")"), style = prob)
  .pex_xl_put(sh, gr, 7L, num = rank, style = prob,
              formula = c(paste0("F", gr[1L], "/2"),
                          paste0("G", gr[-1L] - 1L, "+F", gr[-1L] - 1L, "/2+F", gr[-1L], "/2")))
  # The measures of a column of health (`hcol`, with its helper column of
  # (1 - e) log h, `lcol`), as formulas and as PExEasy's numbers.
  measures <- function(hcol, lcol, num) {
    h <- rng(hcol)
    l <- rng(lcol)
    wr <- rng(6L)
    mean_f <- paste0("SUMPRODUCT(", wr, ",", h, ")")
    r_mean <- paste0("SUMPRODUCT(", wr, ",", rng(7L), ")")
    ede_a <- paste0("IF($B$8=0,", mean_f, ",IF(ABS($B$8-1)<1E-6,EXP(SUMPRODUCT(", wr, ",LN(", h,
                    "))),EXP((MAX(", l, ")+LN(SUMPRODUCT(", wr, ",EXP(", l, "-MAX(", l,
                    ")))))/(1-$B$8))))")
    ede_k <- paste0("IF($B$9=0,", mean_f, ",MIN(", h, ")-LN(SUMPRODUCT(", wr, ",EXP(-$B$9*(", h,
                    "-MIN(", h, ")))))/$B$9)")
    list(f = c(mean = mean_f, gap = paste0("$", L(hcol), "$", max(gr), "-$", L(hcol), "$", min(gr)),
               sii = paste0("SUMPRODUCT(", wr, ",", rng(7L), "-", r_mean, ",", h, "-", mean_f,
                            ")/SUMPRODUCT(", wr, ",(", rng(7L), "-", r_mean, ")^2)"),
               atkinson = NA, kolm = NA, ede_atkinson = ede_a, ede_kolm = ede_k),
         num = num)
  }
  ineq <- dcea$inequality[dcea$inequality$strategy == sm$strategy[1L], , drop = FALSE]
  .pex_xl_put(sh, gr, 9L, num = g1$health, formula = paste0("C", gr), style = value)
  .pex_xl_put(sh, gr, 8L, num = (1 - st$aversion) * log(g1$health), style = value,
              formula = paste0("(1-$B$8)*LN(I", gr, ")"))
  put_measures <- function(r0, col, hcol, lcol, num) {
    m <- measures(hcol, lcol, num)
    f <- m$f
    at <- function(k) paste0("$", L(col), "$", r0 + k - 1L)
    f[["atkinson"]] <- paste0("1-", at(6L), "/", at(1L))
    f[["kolm"]] <- paste0(at(1L), "-", at(7L))
    .pex_xl_put(sh, r0 + 0:6, col, num = num, formula = unname(f), style = value)
  }
  r_m <- max(gr) + 3L
  .pex_xl_put(sh, r_m - 1L, 1L, txt = "Inequality in lifetime health", style = bold)
  .pex_xl_put(sh, r_m - 1L, 2L, txt = "Before", style = header)
  m_rows <- r_m + 0:6
  .pex_xl_put(sh, m_rows, 1L, txt = ineq$measure)
  put_measures(r_m, 2L, 9L, 8L, ineq$before)

  # Each strategy against the comparator.
  r <- max(m_rows) + 3L
  for (k in seq_along(ivs)) {
    s <- ivs[k]
    g <- dcea$groups[dcea$groups$strategy == sm$strategy[k], , drop = FALSE]
    iq <- dcea$inequality[dcea$inequality$strategy == sm$strategy[k], , drop = FALSE]
    .pex_xl_put(sh, r, 1L, txt = paste0(strategies[s], " against ", strategies[comp]), style = bold)
    .pex_xl_put(sh, r + 1:2, 1L,
                txt = c("Incremental costs per patient", "Incremental QALYs per patient"))
    .pex_xl_put(sh, r + 1L, 2L, num = g$inc_cost[1L],
                formula = paste0(cost_at(s), "-", cost_at(comp)),
                style = money)
    .pex_xl_put(sh, r + 2L, 2L, num = g$inc_qaly[1L],
                formula = paste0(qaly_at(s), "-", qaly_at(comp)),
                style = value)
    ic <- paste0("$B$", r + 1L)
    iqc <- paste0("$B$", r + 2L)
    hr <- r + 4L
    .pex_xl_put(sh, hr, 1:8, style = header,
                txt = c("Group", "QALYs gained", "QALYs lost elsewhere", "Net health benefit",
                        "Per 100,000 people", "Health after", "(1 - aversion) x ln(health after)",
                        "Group's share of the patients"))
    rows <- hr + seq_len(G)
    sp <- paste0("$D$", gr, "/SUM(", rng(4L), ")")
    sc <- paste0("$E$", gr, "/SUM(", rng(5L), ")")
    .pex_xl_put(sh, rows, 1L, txt = g$group)
    .pex_xl_put(sh, rows, 8L, num = g$share_patients, formula = sp, style = prob)
    .pex_xl_put(sh, rows, 2L, num = g$qalys_gained, style = value,
                formula = paste0("$B$6*H", rows, "*", iqc))
    .pex_xl_put(sh, rows, 3L, num = g$qalys_lost, style = value,
                formula = paste0(sc, "*$B$6*", ic, "/$B$7"))
    .pex_xl_put(sh, rows, 4L, num = g$net_health, formula = paste0("B", rows, "-C", rows),
                style = value)
    .pex_xl_put(sh, rows, 5L, num = g$per_100k, formula = paste0("100000*D", rows, "/$B$", gr),
                style = value)
    .pex_xl_put(sh, rows, 6L, num = g$health_after,
                formula = paste0("$C$", gr, "+D", rows, "/$B$", gr),
                style = value)
    .pex_xl_put(sh, rows, 7L, num = (1 - st$aversion) * log(g$health_after), style = value,
                formula = paste0("(1-$B$8)*LN(F", rows, ")"))
    # The measures after, beside those before: their columns are on this
    # block's rows, so they get their own ranges.
    a_r <- max(rows) + 2L
    .pex_xl_put(sh, a_r, 1:4, style = header,
                txt = c("Inequality in lifetime health", "Before", "After",
                                                     "Change"))
    a_rows <- a_r + 1:7
    .pex_xl_put(sh, a_rows, 1L, txt = iq$measure)
    .pex_xl_put(sh, a_rows, 2L, num = iq$before, formula = paste0("$B$", m_rows), style = value)
    hcol <- function(col) paste0("$", L(col), "$", min(rows), ":$", L(col), "$", max(rows))
    wr <- rng(6L)
    h <- hcol(6L)
    l <- hcol(7L)
    mean_f <- paste0("SUMPRODUCT(", wr, ",", h, ")")
    r_mean <- paste0("SUMPRODUCT(", wr, ",", rng(7L), ")")
    after_f <- c(
      mean_f,
      paste0("$F$", max(rows), "-$F$", min(rows)),
      paste0("SUMPRODUCT(", wr, ",", rng(7L), "-", r_mean, ",", h, "-", mean_f, ")/SUMPRODUCT(", wr,
             ",(", rng(7L), "-", r_mean, ")^2)"),
      paste0("1-C", a_rows[6L], "/C", a_rows[1L]),
      paste0("C", a_rows[1L], "-C", a_rows[7L]),
      paste0("IF($B$8=0,", mean_f, ",IF(ABS($B$8-1)<1E-6,EXP(SUMPRODUCT(", wr, ",LN(", h,
             "))),EXP((MAX(", l, ")+LN(SUMPRODUCT(", wr, ",EXP(", l, "-MAX(", l, ")))))/(1-$B$8))))"),
      paste0("IF($B$9=0,", mean_f, ",MIN(", h, ")-LN(SUMPRODUCT(", wr, ",EXP(-$B$9*(", h, "-MIN(", h,
             ")))))/$B$9)"))
    .pex_xl_put(sh, a_rows, 3L, num = iq$after, formula = after_f, style = value)
    .pex_xl_put(sh, a_rows, 4L, num = iq$change, formula = paste0("C", a_rows, "-B", a_rows),
                style = value)
    # The summary.
    s_r <- max(a_rows) + 2L
    sk <- sm[k, ]
    labels <- c("Incremental costs of the patients", "QALYs gained by the patients",
                "QALYs lost elsewhere", "Net health benefit",
                "Net health benefit weighted for equity (Atkinson)",
                "Net health benefit weighted for equity (Kolm)",
                "Fall in the slope index of inequality", "Impact")
    s_rows <- s_r + seq_along(labels) - 1L
    .pex_xl_put(sh, s_rows, 1L, txt = labels)
    total_pop <- paste0("SUM(", rng(2L), ")")
    .pex_xl_put(sh, s_rows[1:7], 2L, style = c(money, rep(value, 6L)),
                num = c(sk$cost, sk$qalys_gained, sk$qalys_lost, sk$net_health, sk$welfare_atkinson,
                        sk$welfare_kolm, sk$sii_reduction),
                formula = c(paste0("$B$6*", ic), paste0("SUM(B", min(rows), ":B", max(rows), ")"),
                            paste0("SUM(C", min(rows), ":C", max(rows), ")"),
                            paste0("SUM(D", min(rows), ":D", max(rows), ")"),
                            paste0(total_pop, "*(C", a_rows[6L], "-B", a_rows[6L], ")"),
                            paste0(total_pop, "*(C", a_rows[7L], "-B", a_rows[7L], ")"),
                            paste0("B", a_rows[3L], "-C", a_rows[3L])))
    net <- paste0("B", s_rows[4L])
    red <- paste0("B", s_rows[7L])
    .pex_xl_put(sh, s_rows[8L], 2L, txt = sk$quadrant, formula = paste0(
      "IF(", net, ">0,\"More health\",IF(", net, "<0,\"Less health\",",
      "\"No change in health\"))&\", \"&",
      "IF(", red, ">0,\"less inequality\",IF(", red, "<0,\"more inequality\",",
      "\"no change in inequality\"))"))
    sw <- sk$aversion_switch
    .pex_xl_put(sh, s_rows[8L] + 1L, 1L,
                txt = "Atkinson aversion at which the welfare change turns sign (PExEasy's, fixed)")
    .pex_xl_put(sh, s_rows[8L] + 1L, 2L, num = if (is.finite(sw)) sw else NA_real_,
                txt = if (is.finite(sw)) NA_character_ else "none from 0 to 50", style = value)
    r <- s_rows[8L] + 4L
  }
  invisible(NULL)
}
