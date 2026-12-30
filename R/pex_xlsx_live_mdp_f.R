# A Markov model's best policy (D384, stage 4e): pex_mdp()'s backward
# induction as Excel formulas. Each strategy's cost and QALYs in a cycle of a
# person starting it in each state come from the strategy's live sheet (the
# transitions its trace uses, what the within-cycle correction counts, the
# state values, the values on entry and at the start, discounting); each
# state's value from a cycle on is the most, over the strategies, of the
# cycle's net benefit plus the value of where the strategy's transitions
# lead; the policy and each strategy followed throughout are then run
# forward from the starting shares.

# Live MDP for `mdp`, a result of pex_mdp() on this model, when given; for a
# policy learned by simulation (pex_rl()) or a policy by what is seen
# (pex_pomdp()), the best policy with a choice in every state, against which
# those are measured. `extra` adds the run of another policy (stage 10b): its
# label, its strategy in state s at cycle t as a cell (choose(t, s)) and as
# numbers (choice, states x cycles). Gives the cells that Live RL reads.
.pex_xl_mdp <- function(model, prep, wb, base, mdp, extra = NULL) {
  if (is.null(mdp)) return(invisible(NULL))
  fn <- "pex_write_xlsx"
  st <- .pex_mdp_setup(model, mdp$wtp, mdp$strategies, mdp$default, mdp$start, fn)
  rw <- st$rw
  strategies <- st$strategies
  K <- length(strategies)
  S <- prep$S
  N <- prep$N_base %||% prep$N
  states <- prep$states
  decide <- if (inherits(mdp, "pex_mdp")) states %in% mdp$states else rep(TRUE, S)
  d_idx <- match(st$default, strategies)
  sol <- .pex_mdp_solve(rw, st$wtp, decide, d_idx)
  names_all <- vapply(prep$strat, `[[`, "", "name")
  parts <- lapply(match(strategies, names_all), \(s) base$strategy_out[[s]]$mdp)
  m0_ref <- base$strategy_out[[match(st$start, names_all)]]$mdp$m0
  L <- function(col) .pex_xlsx_columns(col)
  num <- .pex_xl_style[["value"]]
  money <- .pex_xl_style[["money"]]

  sh <- .pex_xl_new(wb, "Live MDP", paste(
    "Live: the best policy, a strategy for each state and cycle, by backward induction",
    "as pex_mdp() finds it."))
  .pex_xl_heading(sh, "Live MDP: the best policy", c(
    paste("Each strategy's cost and QALYs in a cycle per person starting it in each state come",
          "from its live sheet; Q is a strategy's net benefit in the cycle plus the value of",
          "where its transitions lead; each state's value is the highest Q."),
    paste("Where a choice is made, the default strategy is kept unless another is better by",
          "more than 1 in a billion of the value (the first of equal ones); elsewhere the",
          "default is followed. The values at the start count in the first cycle.")))
  wtp_f <- if (isTRUE(all.equal(st$wtp, model$settings$wtp))) "pex_threshold" else NA
  .pex_xl_put(sh, 5L, 1:2, txt = c("Willingness to pay", NA))
  .pex_xl_put(sh, 5L, 2L, num = st$wtp, formula = wtp_f,
              style = .pex_xl_style[[if (is.na(wtp_f)) "input" else "value"]])
  .pex_xl_put(sh, 6L, 1:2, txt = c("Default strategy", st$default))
  .pex_xl_put(sh, 7L, 1:2, txt = c("Choices made in", paste(states[decide], collapse = ", ")))
  .pex_xl_put(sh, 8L, 1:2, txt = c("Starting shares of", st$start))
  wtp <- "$B$5"
  # The strategies' names, in order (for the chosen strategy's name).
  .pex_xl_put(sh, 9L, 1L, txt = "Strategies")
  .pex_xl_put(sh, 9L, 1L + seq_len(K), txt = strategies)
  names_rng <- paste0("$", L(2L), "$9:$", L(1L + K), "$9")

  # Values at the start, per person in each state, undiscounted.
  r_bv <- 11L
  .pex_xl_put(sh, r_bv, 1L, txt = "Values at the start per person in each state (undiscounted)",
              style = .pex_xl_style[["bold"]])
  .pex_xl_put(sh, r_bv + 1L, 1L + seq_len(2L * S), style = .pex_xl_style[["header"]],
              txt = c(paste("Cost:", states), paste("QALYs:", states)))
  bv_cost <- bv_qaly <- matrix("", K, S)
  counted <- which(prep$cat_w > 0)
  for (k in seq_len(K)) {
    r <- r_bv + 1L + k
    p <- parts[[k]]
    .pex_xl_put(sh, r, 1L, txt = strategies[k])
    fc <- vapply(seq_len(S), function(s) {
      .pex_xl_sum(unlist(lapply(counted, \(c) p$bv(1L + c, s))))
    }, "")
    fq <- vapply(seq_len(S), \(s) p$bv(1L, s) %||% "0", "")
    .pex_xl_put(sh, r, 1L + seq_len(S), num = rw[[k]]$start_cost, formula = fc, style = money)
    .pex_xl_put(sh, r, 1L + S + seq_len(S), num = rw[[k]]$start_qaly, formula = fq, style = num)
    bv_cost[k, ] <- paste0("$", L(1L + seq_len(S)), "$", r)
    bv_qaly[k, ] <- paste0("$", L(1L + S + seq_len(S)), "$", r)
  }

  # The table of cycles: its columns.
  col <- 1L
  take <- function(n) {
    out <- col + seq_len(n)
    col <<- col + n
    out
  }
  c_cost <- lapply(seq_len(K), \(k) take(S))
  c_qaly <- lapply(seq_len(K), \(k) take(S))
  c_q <- lapply(seq_len(S), \(s) take(K))
  c_best <- take(S)
  c_name <- take(S)
  c_v <- take(S)
  c_margin <- take(S)
  c_m <- take(S)
  c_pol <- take(2L)
  c_fix_m <- lapply(seq_len(K), \(k) take(S))
  c_fix <- lapply(seq_len(K), \(k) take(2L))
  if (!is.null(extra)) {
    c_xm <- take(S)
    c_x <- take(2L)
  }
  hr <- r_bv + K + 4L
  rows <- hr + seq_len(N)
  hdr <- function(cols, txt) .pex_xl_put(sh, hr, cols, txt = txt, style = .pex_xl_style[["header"]])
  hdr(1L, "Cycle")
  for (k in seq_len(K)) {
    hdr(c_cost[[k]], paste0("Cost, ", strategies[k], ": ", states))
    hdr(c_qaly[[k]], paste0("QALYs, ", strategies[k], ": ", states))
  }
  for (s in seq_len(S)) hdr(c_q[[s]], paste0("Q, ", states[s], ": ", strategies))
  hdr(c_best, paste("Best (number):", states))
  hdr(c_name, paste("Best:", states))
  hdr(c_v, paste("Value:", states))
  hdr(c_margin, paste("Margin:", states))
  hdr(c_m, paste("Policy's shares:", states))
  hdr(c_pol, c("Policy's cost", "Policy's QALYs"))
  for (k in seq_len(K)) {
    hdr(c_fix_m[[k]], paste0(strategies[k], " throughout, shares: ", states))
    hdr(c_fix[[k]], paste0(strategies[k], " throughout: ", c("cost", "QALYs")))
  }
  if (!is.null(extra)) {
    hdr(c_xm, paste0(extra$label, ", shares: ", states))
    hdr(c_x, paste0(extra$label, ": ", c("cost", "QALYs")))
  }
  sh$widths <- c(8, rep(13, col - 1L))
  cell <- function(cl, r) paste0("$", L(cl), "$", r)
  .pex_xl_put(sh, rows, 1L, num = seq_len(N))

  # Each strategy's cost and QALYs of a cycle per person starting it in s:
  # what the correction counts of j (1 for s itself at the start, the
  # transitions at the end, J with the exact time in each state) times j's
  # values, per year times the cycle's length, QALYs times the utility
  # factor, plus the moves into j times its values on entry; discounted.
  for (k in seq_len(K)) {
    p <- parts[[k]]
    for (t in seq_len(N)) {
      r <- rows[t]
      P <- function(s, j) p$P(s, j)[t]
      counted_of <- function(s, j) {
        pj <- if (!is.null(p$P(s, j))) P(s, j)
        stay <- j == s
        switch(p$correction,
               start = if (stay) "1",
               end = pj,
               trapezoid = if (stay) paste0("(1+", pj %||% "0", ")*0.5") else if (!is.null(pj)) {
                 paste0("(", pj, ")*0.5")
               },
               exact = p$J(s, j)[t],
               if (stay) paste0("(", p$w_start[t], "+", pj %||% "0", "*", p$w_end[t], ")") else
                 if (!is.null(pj)) paste0("(", pj, "*", p$w_end[t], ")"))
      }
      reward <- function(s, kind, per_year) {
        terms <- character()
        for (j in seq_len(S)) {
          v <- p$sv(kind, j)
          occ <- counted_of(s, j)
          if (is.null(v) || is.null(occ)) next
          terms <- c(terms, paste0(occ, "*", v$ref[t]))
        }
        f <- if (length(terms)) paste(terms, collapse = "+") else NULL
        if (!is.null(f) && per_year) f <- paste0("(", f, ")*", p$h[t])
        if (!is.null(f) && kind == 1L && !is.null(p$u)) f <- paste0(f, "*", p$u[t])
        for (j in setdiff(seq_len(S), s)) {
          e <- p$ev(kind, j)
          if (is.null(e) || is.null(p$P(s, j))) next
          f <- paste0(if (is.null(f)) "" else paste0(f, "+"), P(s, j), "*", e$ref[t])
        }
        f
      }
      fq <- vapply(seq_len(S), function(s) {
        x <- reward(s, 1L, TRUE)
        if (is.null(x)) "0" else paste0("(", x, ")*", p$dfe[t])
      }, "")
      fc <- vapply(seq_len(S), function(s) {
        x <- unlist(lapply(counted, \(c) reward(s, 1L + c, prep$cat_year[c])))
        if (!length(x)) "0" else paste0("(", paste0("(", x, ")", collapse = "+"), ")*", p$dfc[t])
      }, "")
      .pex_xl_put(sh, r, c_cost[[k]], num = rw[[k]]$cost[t, ], formula = fc, style = money)
      .pex_xl_put(sh, r, c_qaly[[k]], num = rw[[k]]$qaly[t, ], formula = fq, style = num)
    }
  }

  # Backward induction: Q, the best strategy, the value and the margin.
  for (t in rev(seq_len(N))) {
    r <- rows[t]
    for (s in seq_len(S)) {
      fq <- vapply(seq_len(K), function(k) {
        p <- parts[[k]]
        f <- paste0(wtp, "*", cell(c_qaly[[k]][s], r), "-", cell(c_cost[[k]][s], r))
        if (t < N) {
          pv <- unlist(lapply(seq_len(S), function(j) {
            if (is.null(p$P(s, j))) NULL else paste0(p$P(s, j)[t], "*", cell(c_v[j], rows[t + 1L]))
          }))
          if (length(pv)) f <- paste0(f, "+(", paste(pv, collapse = "+"), ")")
        }
        if (t == 1L) f <- paste0(f, "+(", wtp, "*", bv_qaly[k, s], "-", bv_cost[k, s], ")")
        f
      }, "")
      .pex_xl_put(sh, r, c_q[[s]], num = sol$q[t, s, ], formula = fq, style = money)
      rng <- paste0(cell(c_q[[s]][1L], r), ":", cell(c_q[[s]][K], r))
      top <- paste0("MAX(", rng, ")")
      best <- sol$choice[s, t]
      fb <- if (decide[s]) {
        paste0("IF(", top, "-", cell(c_q[[s]][d_idx], r), "<=1E-9*MAX(1,ABS(", top, ")),", d_idx,
               ",MATCH(", top, ",", rng, ",0))")
      } else NA
      .pex_xl_put(sh, r, c_best[s], num = best, formula = fb)
      .pex_xl_put(sh, r, c_name[s], txt = strategies[best], style = .pex_xl_style[["result"]],
                  formula = paste0("INDEX(", names_rng, ",", cell(c_best[s], r), ")"))
      .pex_xl_put(sh, r, c_v[s], num = sol$q[t, s, best], style = money,
                  formula = paste0("INDEX(", rng, ",", cell(c_best[s], r), ")"))
      if (decide[s]) {
        others <- paste0("IF(", cell(c_best[s], r), "=", seq_len(K), ",-1E+308,",
                         cell(c_q[[s]], r), ")", collapse = ",")
        .pex_xl_put(sh, r, c_margin[s], num = sol$margin[s, t], style = money,
                    formula = paste0(cell(c_v[s], r), "-MAX(", others, ")"))
      }
    }
  }

  # The policy run forward from the starting shares, and each strategy
  # followed throughout.
  forward <- function(m_cols, out_cols, chosen, pick) {
    m <- st$m0
    cost <- qaly <- numeric(N)
    for (t in seq_len(N)) {
      r <- rows[t]
      a <- chosen(t)
      fm <- if (t == 1L) m0_ref else paste0(cell(m_cols, rows[t - 1L]))
      if (t > 1L) {
        fm <- vapply(seq_len(S), function(j) {
          terms <- unlist(lapply(seq_len(S), function(s) {
            refs <- lapply(seq_len(K), \(k) parts[[k]]$P(s, j))
            if (all(vapply(refs, is.null, NA))) return(NULL)
            pr <- vapply(refs, \(x) if (is.null(x)) "0" else x[t - 1L], "")
            paste0(cell(m_cols[s], rows[t - 1L]), "*", pick(t - 1L, s, pr))
          }))
          .pex_xl_sum(terms)
        }, "")
      }
      .pex_xl_put(sh, r, m_cols, num = m, formula = fm, style = .pex_xl_style[["prob"]])
      cs <- vapply(seq_len(S), \(s) rw[[a[s]]]$cost[t, s], 0)
      qs <- vapply(seq_len(S), \(s) rw[[a[s]]]$qaly[t, s], 0)
      cost[t] <- sum(m * cs)
      qaly[t] <- sum(m * qs)
      # The people in each state times the chosen strategy's value there.
      weighted <- function(cols) {
        paste(vapply(seq_len(S), function(s) {
          at_s <- vapply(seq_len(K), \(k) cell(cols[[k]][s], r), "")
          paste0(cell(m_cols[s], r), "*", pick(t, s, at_s))
        }, ""), collapse = "+")
      }
      fcs <- weighted(c_cost)
      fqs <- weighted(c_qaly)
      .pex_xl_put(sh, r, out_cols[1L], num = cost[t], formula = fcs, style = money)
      .pex_xl_put(sh, r, out_cols[2L], num = qaly[t], formula = fqs, style = num)
      P <- t(vapply(seq_len(S), \(s) rw[[a[s]]]$P[s, , t], numeric(S)))
      m <- drop(m %*% P)
    }
    a1 <- chosen(1L)
    c0 <- sum(st$m0 * vapply(seq_len(S), \(s) rw[[a1[s]]]$start_cost[s], 0))
    q0 <- sum(st$m0 * vapply(seq_len(S), \(s) rw[[a1[s]]]$start_qaly[s], 0))
    f0 <- function(bv) paste(vapply(seq_len(S), function(s) {
      paste0(m0_ref[s], "*", pick(1L, s, bv[, s]))
    }, ""), collapse = "+")
    list(cost = c0 + sum(cost), qaly = q0 + sum(qaly), f0c = f0(bv_cost), f0q = f0(bv_qaly),
         cols = out_cols)
  }
  pol <- forward(c_m, c_pol, \(t) sol$choice[, t],
                 \(t, s, x) paste0("CHOOSE(", cell(c_best[s], rows[t]), ",", paste(x, collapse = ","),
                                   ")"))
  fixed <- lapply(seq_len(K), function(k) {
    forward(c_fix_m[[k]], c_fix[[k]], \(t) rep(k, S), \(t, s, x) x[k])
  })
  more <- if (!is.null(extra)) {
    list(forward(c_xm, c_x, \(t) extra$choice[, t], function(t, s, x) {
      paste0("CHOOSE(", extra$choose(t, s), ",", paste(x, collapse = ","), ")")
    }))
  }

  # The values: the policy's and each strategy's followed throughout.
  r_val <- max(rows) + 2L
  .pex_xl_put(sh, r_val, 1:4, txt = c("Option", "Cost", "QALYs", "Net benefit"),
              style = .pex_xl_style[["header"]])
  total <- function(x) {
    paste0(c(x$f0c, x$f0q), "+SUM(", cell(x$cols, rows[1L]), ":", cell(x$cols, max(rows)), ")")
  }
  runs <- c(list(pol), fixed, more)
  labels <- c("Best policy", strategies, extra$label)
  for (q in seq_along(runs)) {
    r <- r_val + q
    .pex_xl_put(sh, r, 1L, txt = labels[q])
    .pex_xl_put(sh, r, 2:3, num = c(runs[[q]]$cost, runs[[q]]$qaly), formula = total(runs[[q]]),
                style = c(.pex_xl_style[["result_money"]], .pex_xl_style[["result_value"]]))
    .pex_xl_put(sh, r, 4L, num = st$wtp * runs[[q]]$qaly - runs[[q]]$cost,
                style = .pex_xl_style[["result_money"]],
                formula = paste0(wtp, "*C", r, "-B", r))
  }
  q <- function(ref) paste0("'", sh$name, "'!", ref)
  invisible(list(sheet = sh$name, value_rows = r_val + seq_along(runs), wtp = q(wtp),
                 cost = \(k, t, s) q(cell(c_cost[[k]][s], rows[t])),
                 qaly = \(k, t, s) q(cell(c_qaly[[k]][s], rows[t])),
                 start_cost = \(k, s) q(bv_cost[k, s]), start_qaly = \(k, s) q(bv_qaly[k, s]),
                 P = \(k, t, s, j) parts[[k]]$P(s, j)[t], m0 = m0_ref,
                 q = \(t, s, k) q(cell(c_q[[s]][k], rows[t])),
                 shares = \(t, s) q(cell(c_m[s], rows[t])),
                 value = \(i, col) q(paste0("$", col, "$", r_val + i))))
}
