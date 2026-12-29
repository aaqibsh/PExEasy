# A network's workbook (D384, stage 4d): a Bayesian network or influence
# diagram from pex_network(), its tables and results, and with live = TRUE
# sheets of Excel formulas: each chance node's probabilities (as
# .pex_net_table() and .pex_net_noisy_cpt() make them), the joint table of
# every combination of states, the query with evidence as likelihoods, and an
# influence diagram's equivalent decision tree rolled back as
# .pex_net_solve_order() rolls it back.

# The most rows of a live joint table and of a live tree.
.pex_xl_net_max_joint <- 4096L
.pex_xl_net_max_tree <- 5000L

# The workbook of `net` (a pex_network), as raw bytes; `wtp` is the threshold
# of an influence diagram's net benefit and `evidence` the query's, as in
# pex_network_query().
.pex_net_xlsx <- function(net, live, wtp = 20000, evidence = NULL) {
  dec <- names(net$kind)[net$kind == "decision"]
  valued <- any(net$kind %in% c("cost", "effect"))
  sheets <- list()
  about <- character()
  add <- function(name, df, what) {
    if (is.null(df) || nrow(df) == 0L) return()
    sheets[[name]] <<- df
    about[[name]] <<- what
  }
  settings <- data.frame(setting = "wtp", value = wtp)
  add("Settings", settings, "The willingness to pay per unit of effect.")
  add("nodes", net$nodes, "Inputs: the nodes.")
  add("probabilities", net$probabilities, "Inputs: the chance nodes' probabilities.")
  add("values", net$values, "Inputs: the value nodes' values.")
  add("restrictions", net$restrictions, "Inputs: the options that cannot be chosen.")
  query <- sol <- NULL
  if (!length(dec)) {
    query <- pex_network_query(net, evidence)
    add("Query", query, "Each chance node's probabilities before and after the evidence.")
  } else if (valued) {
    sol <- pex_network_solve(net, wtp)
    add("Strategies", sol$strategies,
        "The first decision's options, with the policy's later choices.")
    add("Policy", sol$policy, "The option chosen for each decision and what is known.")
    add("Tree", sol$tree, "The paths of the equivalent decision tree under the policy.")
  }
  live_x <- NULL
  if (isTRUE(live)) live_x <- .pex_xl_net_live(net, c("About", names(sheets)), query, sol,
                                               evidence)
  type <- if (length(dec)) "Influence diagram" else "Bayesian network"
  head <- data.frame(
    Item = c("Type", "Written", if (!is.null(sol)) "Threshold", names(about)),
    Value = c(type, paste0(format(Sys.time(), "%Y-%m-%d %H:%M"), " with PExEasy ",
                           .pex_version()),
              if (!is.null(sol)) format(wtp, big.mark = ",", scientific = FALSE),
              unname(about)))
  if (!is.null(live_x)) {
    head <- rbind(head, data.frame(
      Item = c("Live sheets", names(live_x$about)),
      Value = c(paste("The sheets whose names start with Live compute the network with Excel",
                      "formulas, as PExEasy does: change a probability, a value, the",
                      "threshold or the evidence and they follow; the nodes, their states",
                      "and links, and the order of the decisions are fixed when the workbook",
                      "is written."), unname(live_x$about))))
  }
  out <- c(list(About = head), sheets)
  if (is.null(live_x)) .pex_xlsx(out) else .pex_xlsx(c(out, live_x$sheets), live_x$names)
}

# The live sheets of a network.
.pex_xl_net_live <- function(net, taken, query, sol, evidence) {
  fn <- "pex_write_xlsx"
  wb <- .pex_xl_book(taken)
  L <- function(col) .pex_xlsx_columns(col)
  states <- net$states
  pr <- net$probabilities
  va <- net$values
  chance <- net$order[net$kind[net$order] == "chance"]
  dec <- net$order[net$kind[net$order] == "decision"]
  vals <- names(net$value)
  pcol <- .pex_xl_col_of(pr, "probability")
  prob_cell <- function(i) .pex_xl_ref(i + 1L, pcol, "probabilities", absolute = TRUE)
  configs_of <- function(pa) {
    if (!length(pa)) return(data.frame(row.names = 1L))
    expand.grid(lapply(states[pa], seq_along), KEEP.OUT.ATTRS = FALSE)
  }
  # The states of the parents `pa` in their combination j.
  state_names <- function(pa, cf, j) vapply(seq_along(pa), \(k) states[[pa[k]]][cf[j, k]], "")
  num <- .pex_xl_style[["value"]]
  if (prod(lengths(states[c(chance, dec)])) > .pex_xl_net_max_joint) {
    stop("pex_write_xlsx(live = TRUE): the network's joint table would have ",
         format(prod(lengths(states[c(chance, dec)])), big.mark = ",", scientific = FALSE),
         " rows, more than ", format(.pex_xl_net_max_joint, big.mark = ","),
         "; write the workbook with live = FALSE.", call. = FALSE)
  }

  # Live probabilities: a block per chance node, a row per combination of its
  # parents' states (the first parent's changing fastest), a column per state.
  ps <- .pex_xl_new(wb, "Live probabilities", paste(
    "Live: each chance node's probability of each state given its parents, from the",
    "probabilities sheet."))
  .pex_xl_heading(ps, "Live probabilities", c(
    paste("A table node's probabilities are its rows on the probabilities sheet (those that",
          "name the most parents), each divided by their sum, as PExEasy does."),
    paste("A noisy-OR or noisy-MAX node's are the differences of F, the chance of a state",
          "or a lower one: the product of the leak's and each parent's cumulative chances.")))
  cpt_ref <- list()
  r <- 4L
  width <- 1L
  for (x in chance) {
    pa <- net$parents[[x]]
    st <- states[[x]]
    S <- length(st)
    cf <- configs_of(pa)
    nconf <- max(1L, nrow(cf))
    noisy <- net$model[[x]] != "table"
    idx <- which(pr$node == x)
    rows <- pr[idx, , drop = FALSE]
    P <- length(pa)
    fcols <- if (noisy) P + seq_len(S) else integer(0)
    pcols <- P + length(fcols) + seq_len(S)
    width <- max(width, max(pcols))
    label <- if (noisy) paste0(x, " (", sub("_", "-", net$model[[x]]), ")") else x
    .pex_xl_put(ps, r, 1L, txt = label, style = .pex_xl_style[["bold"]])
    r <- r + 1L
    .pex_xl_put(ps, r, c(seq_len(P), fcols, pcols), style = .pex_xl_style[["header"]],
                txt = c(pa, if (noisy) paste0("F(", st, ")"), st))
    m <- matrix(net$cpt[[x]], S)
    refs <- matrix("", nconf, S)
    if (!noisy) {
      groups <- .pex_net_resolve(x, pa, states, rows, fn, "probabilities")
    } else {
      parts <- .pex_xl_net_noisy_rows(x, net, rows, idx)
    }
    for (j in seq_len(nconf)) {
      r <- r + 1L
      if (P) .pex_xl_put(ps, r, seq_len(P), txt = state_names(pa, cf, j))
      if (!noisy) {
        g <- idx[groups[[j]]]
        gs <- g[match(st, pr$state[g])]
        den <- paste(prob_cell(gs), collapse = "+")
        f <- paste0(prob_cell(gs), "/(", den, ")")
      } else {
        # Cumulative chances: the leak's and those of each parent not in its
        # first state, each a sum of its distribution's first y entries.
        cum <- function(d, y) paste0("(", paste(d[seq_len(y)], collapse = "+"), ")")
        fs <- vapply(seq_len(S), function(y) {
          terms <- character()
          if (!is.null(parts$leak)) terms <- cum(parts$leak, y)
          for (k in seq_len(P)) {
            s <- cf[j, k]
            if (s > 1L) terms <- c(terms, cum(parts$links[[pa[k]]][[s]], y))
          }
          if (length(terms)) paste(terms, collapse = "*") else "1"
        }, "")
        # F as .pex_net_noisy_cpt() computes it, for the cells' values.
        fnum <- cumsum(net$noisy[[x]]$leak)
        for (k in seq_len(P)) fnum <- fnum * cumsum(net$noisy[[x]]$links[[pa[k]]][cf[j, k], ])
        .pex_xl_put(ps, r, fcols, num = fnum, formula = fs, style = num)
        fc <- paste0(L(fcols), r)
        f <- c(paste0("MAX(MIN(", fc[1L], ",1),0)"),
               if (S > 1L) paste0("MAX(MIN(", fc[-1L], ",1)-MIN(", fc[-S], ",1),0)"))
      }
      .pex_xl_put(ps, r, pcols, num = m[, j], formula = f, style = .pex_xl_style[["prob"]])
      refs[j, ] <- .pex_xl_ref(r, pcols, ps$name, absolute = TRUE)
    }
    cpt_ref[[x]] <- refs
    r <- r + 2L
  }
  ps$widths <- c(rep(16, width))

  # Live values: each value node's value for each combination of its parents.
  val_ref <- list()
  if (length(vals)) {
    vs <- .pex_xl_new(wb, "Live values", "Live: each value node's value, from the values sheet.")
    .pex_xl_heading(vs, "Live values",
                    "Each cost or effect for each combination of its parents' states.")
    vcol <- .pex_xl_col_of(va, "value")
    r <- 4L
    for (v in vals) {
      pa <- net$parents[[v]]
      P <- length(pa)
      cf <- configs_of(pa)
      idx <- which(va$node == v)
      groups <- .pex_net_resolve(v, pa, states, va[idx, , drop = FALSE], fn, "values")
      .pex_xl_put(vs, r, 1L, txt = paste0(v, " (", net$kind[[v]], ")"),
                  style = .pex_xl_style[["bold"]])
      r <- r + 1L
      .pex_xl_put(vs, r, seq_len(P + 1L), txt = c(pa, "Value"), style = .pex_xl_style[["header"]])
      refs <- character(length(groups))
      for (j in seq_along(groups)) {
        r <- r + 1L
        if (P) .pex_xl_put(vs, r, seq_len(P), txt = state_names(pa, cf, j))
        gi <- idx[groups[[j]]]
        .pex_xl_put(vs, r, P + 1L, num = va$value[gi], style = num,
                    formula = .pex_xl_ref(gi + 1L, vcol, "values", absolute = TRUE))
        refs[j] <- .pex_xl_ref(r, P + 1L, vs$name, absolute = TRUE)
      }
      val_ref[[v]] <- refs
      r <- r + 2L
    }
    vs$widths <- rep(16, 8L)
  }

  # Live joint: a row per combination of the states of the chance nodes and
  # the options of the decisions, each a number (its place in the node's list).
  jn <- net$order[net$order %in% c(chance, dec)]
  n <- prod(lengths(states[jn]))
  grid <- expand.grid(lapply(states[jn], seq_along), KEEP.OUT.ATTRS = FALSE)
  names(grid) <- jn
  js <- .pex_xl_new(wb, "Live joint", paste(
    "Live: every combination of the states of the chance nodes (and the options of the",
    "decisions) with its probability."))
  .pex_xl_heading(js, "Live joint", c(
    paste("Each node's column holds the number of its state in its list (in the header);",
          "the probability is the product of each chance node's probability given its",
          "parents."),
    if (length(dec)) paste("For each choice of the decisions' options, the probabilities of",
                           "the chance nodes add up to 1.")))
  head <- 5L
  first <- head + 1L
  last <- head + n
  rows_j <- first:last
  code_col <- stats::setNames(seq_along(jn), jn)
  p_col <- length(jn) + 1L
  bn <- !length(dec)
  w_col <- if (bn) p_col + 1L else NA_integer_
  e_col <- if (bn) p_col + 2L else NA_integer_
  v_col <- stats::setNames(p_col + seq_along(vals), vals)
  .pex_xl_put(js, head, seq_along(jn), style = .pex_xl_style[["header"]],
              txt = vapply(jn, \(x) paste0(x, " (", paste(seq_along(states[[x]]), states[[x]],
                                                         collapse = ", "), ")"), ""))
  .pex_xl_put(js, head, p_col, txt = "Probability", style = .pex_xl_style[["header"]])
  if (bn) .pex_xl_put(js, head, c(w_col, e_col), txt = c("Evidence weight", "Weighted"),
                      style = .pex_xl_style[["header"]])
  if (length(vals)) .pex_xl_put(js, head, v_col, txt = vals, style = .pex_xl_style[["header"]])
  for (x in jn) .pex_xl_put(js, rows_j, code_col[[x]], num = grid[[x]])
  # The place of a node's parents' combination in its table.
  conf_index <- function(pa) {
    if (!length(pa)) return(rep(1L, n))
    d <- lengths(states[pa])
    stride <- cumprod(c(1L, d))[seq_along(d)]
    1L + Reduce(`+`, lapply(seq_along(pa), \(k) (grid[[pa[k]]] - 1L) * stride[k]))
  }
  pv <- rep(1, n)
  pf <- rep("", n)
  for (x in chance) {
    j <- conf_index(net$parents[[x]])
    s <- grid[[x]]
    cells <- cpt_ref[[x]][cbind(j, s)]
    pf <- if (all(!nzchar(pf))) cells else paste0(pf, "*", cells)
    pv <- pv * matrix(net$cpt[[x]], length(states[[x]]))[cbind(s, j)]
  }
  if (!length(chance)) pf <- rep("1", n)
  .pex_xl_put(js, rows_j, p_col, num = pv, formula = pf, style = .pex_xl_style[["prob"]])
  vv <- list()
  for (v in vals) {
    j <- conf_index(net$parents[[v]])
    vv[[v]] <- as.vector(net$value[[v]])[j]
    .pex_xl_put(js, rows_j, v_col[[v]], num = vv[[v]], formula = val_ref[[v]][j], style = num)
  }
  rng <- function(col) paste0(.pex_xl_sheet_name(js$name), "!$", L(col), "$", first, ":$",
                              L(col), "$", last)
  js$widths <- c(rep(14, length(jn)), rep(14, 3L + length(vals)))
  result <- list()

  # Live query (a network without decisions): evidence as a likelihood of
  # each state (1 for all: no evidence; 1 for one state and 0 for the others:
  # that state observed), and each state's probability before and after.
  if (bn && !is.null(query)) {
    ev <- .pex_net_evidence(net, evidence, fn)
    qs <- .pex_xl_new(wb, "Live query", paste(
      "Live: each chance node's probabilities before and after the evidence, which is set",
      "as a likelihood of each state."))
    .pex_xl_heading(qs, "Live query", c(
      paste("Evidence: a likelihood for each state of a node, 1 for every state when it is not",
            "observed; a state seen is 1 for it and 0 for the others; soft evidence is other",
            "numbers, as in pex_network_query()."),
      "The probability of the evidence is the sum of the weighted probabilities."))
    qh <- 6L
    .pex_xl_put(qs, qh, 1:5, txt = c("Node", "State", "Likelihood", "Before", "After"),
                style = .pex_xl_style[["header"]])
    qs$widths <- c(18, 18, 12, 14, 14)
    lik_ref <- list()
    r <- qh
    lik_all <- list()
    for (x in chance) {
      st <- states[[x]]
      lik <- rep(1, length(st))
      if (x %in% names(ev$hard)) lik <- as.numeric(st == ev$hard[[x]])
      if (x %in% names(ev$soft)) lik <- as.numeric(ev$soft[[x]][st])
      lik_all[[x]] <- lik
      rr <- r + seq_along(st)
      .pex_xl_put(qs, rr, 1L, txt = rep(x, length(st)))
      .pex_xl_put(qs, rr, 2L, txt = st)
      .pex_xl_put(qs, rr, 3L, num = lik, style = .pex_xl_style[["input"]])
      lik_ref[[x]] <- .pex_xl_ref(rr, 3L, qs$name, absolute = TRUE)
      r <- max(rr)
    }
    # The evidence weight of each joint row and its weighted probability.
    wf <- rep("", n)
    wv <- rep(1, n)
    for (x in chance) {
      cells <- lik_ref[[x]][grid[[x]]]
      wf <- if (all(!nzchar(wf))) cells else paste0(wf, "*", cells)
      wv <- wv * lik_all[[x]][grid[[x]]]
    }
    .pex_xl_put(js, rows_j, w_col, num = wv, formula = wf, style = num)
    .pex_xl_put(js, rows_j, e_col, num = pv * wv, style = .pex_xl_style[["prob"]],
                formula = paste0(L(p_col), rows_j, "*", L(w_col), rows_j))
    r <- qh
    for (x in chance) {
      st <- states[[x]]
      rr <- r + seq_along(st)
      qx <- query[query$node == x, , drop = FALSE]
      cond <- paste0("(", rng(code_col[[x]]), "=", seq_along(st), ")")
      .pex_xl_put(qs, rr, 4L, num = qx$prior, style = .pex_xl_style[["prob"]],
                  formula = paste0("SUMPRODUCT(", cond, "*", rng(p_col), ")/SUM(", rng(p_col), ")"))
      .pex_xl_put(qs, rr, 5L, num = qx$posterior, style = .pex_xl_style[["result"]],
                  formula = paste0("IF(SUM(", rng(e_col), ")=0,0,SUMPRODUCT(", cond, "*",
                                   rng(e_col), ")/SUM(", rng(e_col), "))"))
      r <- max(rr)
    }
    .pex_xl_put(qs, 4L, 1L, txt = "Probability of the evidence", style = .pex_xl_style[["bold"]])
    .pex_xl_put(qs, 4L, 2L, num = attr(query, "p_evidence"), style = .pex_xl_style[["result"]],
                formula = paste0("SUM(", rng(e_col), ")"))
    result$p_evidence <- .pex_xl_ref(4L, 2L, qs$name, absolute = TRUE)
  }

  # Live tree (an influence diagram with values).
  if (!is.null(sol)) {
    result$tree <- .pex_xl_net_tree(net, wb, sol, grid, pv, vv, val_ref, code_col, rng, p_col,
                                    v_col)
  }
  list(sheets = wb$sheets, names = wb$names, about = wb$about, result = result)
}

# The rows on the probabilities sheet of a noisy node's leak and of each
# parent's states: for each, its distribution over the node's states as cell
# formulas (a noisy-OR row gives the second state's chance, the first's being
# 1 minus it), and the leak's numbers.
.pex_xl_net_noisy_rows <- function(x, net, rows, idx) {
  fn <- "pex_write_xlsx"
  st <- net$states[[x]]
  pa <- net$parents[[x]]
  pcol <- .pex_xl_col_of(net$probabilities, "probability")
  cell <- function(i) .pex_xl_ref(i + 1L, pcol, "probabilities", absolute = TRUE)
  conf <- lapply(seq_len(nrow(rows)), function(k) {
    .pex_net_config(rows$parents[k], pa, net$states, fn, x)
  })
  noisy_or <- net$model[[x]] == "noisy_or"
  dist_of <- function(sel) {
    if (!any(sel)) return(NULL)
    i <- idx[sel]
    if (noisy_or) return(c(paste0("(1-", cell(i), ")"), cell(i)))
    cell(i[match(st, rows$state[sel])])
  }
  leak <- dist_of(lengths(conf) == 0L)
  links <- lapply(stats::setNames(nm = pa), function(p) {
    lapply(seq_along(net$states[[p]]), function(s) {
      if (s == 1L) return(NULL)
      dist_of(vapply(conf, \(cf) identical(unname(cf[p]), net$states[[p]][s]), logical(1)))
    })
  })
  list(leak = leak, links = links)
}

# An influence diagram's equivalent decision tree, as .pex_net_solve_order()
# rolls it back for the order PExEasy found best: a row per node, depth
# first, with the probability of what is known (from the joint table), the
# chance of each branch, the expected cost and effect, the net benefit, and
# at a decision the option with the highest net benefit (the first of equal
# ones). Every branch is written, whatever its chance; a node reached with
# chance 0 is worth 0. The first decision is written with every option,
# those its restrictions forbid left out of its choice, for the strategies.
.pex_xl_net_tree <- function(net, wb, sol, grid, pv, vv, val_ref, code_col, rng, p_col, v_col) {
  fn <- "pex_write_xlsx"
  L <- function(col) .pex_xlsx_columns(col)
  states <- net$states
  order <- sol$order
  k <- length(order)
  vals <- names(net$value)
  observes <- .pex_net_observes(net, order)
  wtp_ref <- .pex_xl_ref(2L, 2L, "Settings", absolute = TRUE)
  wtp <- sol$wtp
  num <- .pex_xl_style[["value"]]
  ts <- .pex_xl_new(wb, "Live tree", paste(
    "Live: the influence diagram's equivalent decision tree, rolled back: the policy and",
    "each strategy's cost and effect."))
  .pex_xl_heading(ts, "Live tree", c(
    paste("A row per node of the tree, after the branch that leads to it: a decision, a",
          "chance node observed before the next decision, or the values at the end."),
    paste("The probability of what is known sums the joint table's rows that agree with it;",
          "a branch's chance is its probability over its parent's.")))
  head <- 6L
  max_opts <- max(lengths(states[order]))
  oc <- 10L + seq_len(max_opts)
  nc <- 10L + max_opts + seq_len(max_opts)
  .pex_xl_put(ts, head, 1:9, style = .pex_xl_style[["header"]],
              txt = c("Depth", "Branch", "Node", "Probability known", "Chance", "Cost",
                      "Effect", "Net benefit", "Choice"))
  .pex_xl_put(ts, head, c(oc, nc), style = .pex_xl_style[["header"]],
              txt = c(paste("Net benefit", seq_len(max_opts)), paste("Option", seq_len(max_opts))))
  ts$widths <- c(7, 30, 22, 14, 10, 14, 12, 14, 18, 4, rep(14, 2L * max_opts))
  row <- head
  code_of <- function(x, s) match(s, states[[x]])
  match_rows <- function(h) {
    keep <- rep(TRUE, nrow(grid))
    for (x in names(h)) keep <- keep & grid[[x]] == code_of(x, h[[x]])
    keep
  }
  p_formula <- function(h) {
    if (!length(h)) return(paste0("SUM(", rng(p_col), ")"))
    cond <- paste0("(", vapply(names(h), \(x) rng(code_col[[x]]), ""), "=",
                   vapply(names(h), \(x) code_of(x, h[[x]]), 1L), ")", collapse = "*")
    paste0("SUMPRODUCT(", cond, "*", rng(p_col), ")")
  }
  revealed <- function(history, j) {
    out <- character(0)
    for (x in names(net$reveals)) {
      cond <- net$reveals[[x]]
      d <- names(cond)
      pos <- match(d, order)
      if (!is.na(pos) && pos < j && identical(unname(history[d]), unname(cond[[d]]))) {
        out <- c(out, x)
      }
    }
    out
  }
  allowed <- function(d, history) {
    opts <- states[[d]]
    for (r in net$restrict) {
      if (r$decision == d && all(history[names(r$when)] == r$when)) opts <- setdiff(opts, r$option)
    }
    opts
  }
  # Each node returns its row and its values (probability known, cost, effect).
  build <- function(history, j, label, depth) {
    row <<- row + 1L
    if (row - head > .pex_xl_net_max_tree) {
      stop("pex_write_xlsx(live = TRUE): the influence diagram's tree has more than ",
           format(.pex_xl_net_max_tree, big.mark = ","), " nodes; write the workbook with ",
           "live = FALSE.", call. = FALSE)
    }
    me <- row
    keep <- match_rows(history)
    ph <- sum(pv[keep])
    .pex_xl_put(ts, me, 1L, num = depth)
    .pex_xl_put(ts, me, 2L, txt = label)
    .pex_xl_put(ts, me, 4L, num = ph, formula = p_formula(history), style = .pex_xl_style[["prob"]])
    put_value <- function(cost, effect, fc, fe) {
      .pex_xl_put(ts, me, 6:7, num = c(cost, effect), formula = c(fc, fe), style = num)
      .pex_xl_put(ts, me, 8L, num = wtp * effect - cost, style = .pex_xl_style[["result_value"]],
                  formula = paste0(wtp_ref, "*G", me, "-F", me))
    }
    if (j > k) {
      .pex_xl_put(ts, me, 3L, txt = "values")
      out <- c(cost = 0, effect = 0)
      fs <- list(cost = character(), effect = character())
      for (v in vals) {
        pa <- net$parents[[v]]
        if (all(pa %in% names(history))) {
          jv <- 1L
          if (length(pa)) {
            d <- lengths(states[pa])
            stride <- cumprod(c(1L, d))[seq_along(d)]
            jv <- 1L + sum(vapply(seq_along(pa), \(q) (code_of(pa[q], history[[pa[q]]]) - 1L) *
                                    stride[q], numeric(1)))
          }
          val <- as.vector(net$value[[v]])[jv]
          f <- val_ref[[v]][jv]
        } else {
          val <- if (ph > 0) sum(pv[keep] * vv[[v]][keep]) / ph else 0
          cond <- if (length(history)) {
            paste0(paste0("(", vapply(names(history), \(x) rng(code_col[[x]]), ""), "=",
                          vapply(names(history), \(x) code_of(x, history[[x]]), 1L), ")",
                          collapse = "*"), "*")
          } else ""
          f <- paste0("IF(D", me, "=0,0,SUMPRODUCT(", cond, rng(p_col), "*", rng(v_col[[v]]),
                      ")/D", me, ")")
        }
        kd <- net$kind[[v]]
        out[[kd]] <- out[[kd]] + val
        fs[[kd]] <- c(fs[[kd]], f)
      }
      fc <- if (length(fs$cost)) paste(fs$cost, collapse = "+") else "0"
      fe <- if (length(fs$effect)) paste(fs$effect, collapse = "+") else "0"
      put_value(out[["cost"]], out[["effect"]], fc, fe)
      return(list(row = me, p = ph, cost = out[["cost"]], effect = out[["effect"]]))
    }
    d <- order[j]
    due <- setdiff(union(observes[[j]], revealed(history, j)), names(history))
    if (length(due)) {
      .pex_xl_put(ts, me, 3L, txt = paste("observe", paste(due, collapse = ", ")))
      cfg <- expand.grid(states[due], stringsAsFactors = FALSE, KEEP.OUT.ATTRS = FALSE)
      kids <- lapply(seq_len(nrow(cfg)), function(r) {
        h <- c(history, stats::setNames(unlist(cfg[r, , drop = TRUE]), due))
        build(h, j, .pex_net_text(h[due]), depth + 1L)
      })
      cost <- effect <- 0
      for (kd in kids) {
        p <- if (ph > 0) kd$p / ph else 0
        .pex_xl_put(ts, kd$row, 5L, num = p, style = .pex_xl_style[["prob"]],
                    formula = paste0("IF(D", me, "=0,0,D", kd$row, "/D", me, ")"))
        if (p > 1e-15) {
          cost <- cost + p * kd$cost
          effect <- effect + p * kd$effect
        }
      }
      fc <- paste(paste0("E", vapply(kids, `[[`, 1L, "row"), "*F",
                         vapply(kids, `[[`, 1L, "row")), collapse = "+")
      fe <- paste(paste0("E", vapply(kids, `[[`, 1L, "row"), "*G",
                         vapply(kids, `[[`, 1L, "row")), collapse = "+")
      put_value(cost, effect, fc, fe)
      return(list(row = me, p = ph, cost = cost, effect = effect, kids = kids, due = due))
    }
    .pex_xl_put(ts, me, 3L, txt = paste("decide", d))
    opts <- if (j == 1L) states[[d]] else allowed(d, history)
    ok <- opts %in% allowed(d, history)
    if (!any(ok)) {
      stop("pex_write_xlsx(live = TRUE): every option of ", .pex_q(d), " is forbidden when ",
           .pex_net_text(history), ".", call. = FALSE)
    }
    kids <- lapply(opts, \(o) build(c(history, stats::setNames(o, d)), j + 1L,
                                    paste0(d, " = ", o), depth + 1L))
    nmb <- vapply(kids, \(kd) wtp * kd$effect - kd$cost, numeric(1))
    best <- which(ok)[which.max(nmb[ok])]
    kr <- vapply(kids, `[[`, 1L, "row")
    .pex_xl_put(ts, me, oc[seq_along(opts)], num = ifelse(ok, nmb, NA), style = num,
                formula = ifelse(ok, paste0("H", kr), "\"\""))
    .pex_xl_put(ts, me, nc[seq_along(opts)], txt = opts)
    pick <- paste0("MATCH(MAX(", L(oc[1L]), me, ":", L(oc[length(opts)]), me, "),",
                   L(oc[1L]), me, ":", L(oc[length(opts)]), me, ",0)")
    .pex_xl_put(ts, me, 9L, txt = opts[best], style = .pex_xl_style[["result"]],
                formula = paste0("INDEX(", L(nc[1L]), me, ":", L(nc[length(opts)]), me, ",", pick,
                                 ")"))
    put_value(kids[[best]]$cost, kids[[best]]$effect,
              paste0("CHOOSE(", pick, ",", paste0("F", kr, collapse = ","), ")"),
              paste0("CHOOSE(", pick, ",", paste0("G", kr, collapse = ","), ")"))
    list(row = me, p = ph, cost = kids[[best]]$cost, effect = kids[[best]]$effect, kids = kids,
         opts = opts, decision = TRUE)
  }
  root <- build(stats::setNames(character(0), character(0)), 1L, "Start", 0L)

  # Live results: each option of the first decision (the strategies) with the
  # later decisions as the policy makes them, and the policy's value.
  rs <- .pex_xl_new(wb, "Live results", "Live: each strategy's cost, effect and net benefit.")
  .pex_xl_heading(rs, "Live results", c(
    paste("The strategies are the options of the first decision,", .pex_q(order[1L]),
          "with the later decisions made as the policy makes them, from Live tree."),
    "The net benefit is the threshold in Settings times the effect less the cost."))
  .pex_xl_put(rs, 6L, 1:4, txt = c("Strategy", "Cost", "Effect", "Net benefit"),
              style = .pex_xl_style[["header"]])
  rs$widths <- c(24, 16, 14, 16)
  # The first decision's nodes: the root, or the root's branches when the
  # first decision observes nodes, each with its chance.
  tree_ref <- function(row, col) .pex_xl_ref(row, col, ts$name, absolute = TRUE)
  first_nodes <- if (isTRUE(root$decision)) list(list(node = root, p = NULL, pn = 1)) else {
    lapply(root$kids, function(kd) {
      list(node = kd, p = tree_ref(kd$row, 5L), pn = if (root$p > 0) kd$p / root$p else 0)
    })
  }
  opts <- states[[order[1L]]]
  strat <- data.frame(strategy = opts, cost = 0, effect = 0)
  for (i in seq_along(opts)) {
    terms_c <- terms_e <- character()
    for (fnode in first_nodes) {
      kd <- fnode$node$kids[[i]]
      w <- if (is.null(fnode$p)) "" else paste0(fnode$p, "*")
      terms_c <- c(terms_c, paste0(w, tree_ref(kd$row, 6L)))
      terms_e <- c(terms_e, paste0(w, tree_ref(kd$row, 7L)))
      if (fnode$pn > 1e-15) {
        strat$cost[i] <- strat$cost[i] + fnode$pn * kd$cost
        strat$effect[i] <- strat$effect[i] + fnode$pn * kd$effect
      }
    }
    r <- 6L + i
    .pex_xl_put(rs, r, 1L, txt = opts[i])
    .pex_xl_put(rs, r, 2:3, num = c(strat$cost[i], strat$effect[i]), style = num,
                formula = c(paste(terms_c, collapse = "+"), paste(terms_e, collapse = "+")))
    .pex_xl_put(rs, r, 4L, num = wtp * strat$effect[i] - strat$cost[i],
                style = .pex_xl_style[["result_value"]],
                formula = paste0(wtp_ref, "*C", r, "-B", r))
  }
  r <- 6L + length(opts) + 2L
  .pex_xl_put(rs, r, 1L, txt = "The policy", style = .pex_xl_style[["bold"]])
  .pex_xl_put(rs, r, 2:3, num = c(root$cost, root$effect), style = num,
              formula = tree_ref(root$row, 6:7))
  .pex_xl_put(rs, r, 4L, num = wtp * root$effect - root$cost,
              style = .pex_xl_style[["result_value"]], formula = tree_ref(root$row, 8L))
  list(strategies = strat, value = c(cost = root$cost, effect = root$effect),
       first_row = 7L, value_row = r)
}
