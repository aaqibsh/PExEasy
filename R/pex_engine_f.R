# PEx Easy cohort engine -------------------------------------------------------
#
# One engine serves the base case, DSA and PSA: `pm` is a matrix of parameter
# values with one row per run. Every formula is evaluated once for all runs.
# Time-dependent formulas are evaluated for a block of cycles at a time, with
# values ordered run-fastest (index = (cycle - 1) * runs + run), so a vector
# with one value per run recycles correctly against a block.

.pex_block_size <- 50000L
.pex_tol_cell <- 1e-9
.pex_tol_row <- 1e-6

.pex_base_values <- function(model) {
  stats::setNames(model$parameters$value, model$parameters$name)
}

.pex_label_fun <- function(run_labels) {
  if (is.null(run_labels)) return(function(i) paste("run", i))
  if (is.function(run_labels)) return(run_labels)
  function(i) run_labels[i]
}

.pex_prepare <- function(model) {
  comp <- .pex_compile(model)
  states <- model$states$name
  strategies <- model$strategies$name
  cats <- model$cost_categories$name
  S <- length(states)
  calc_names <- model$calculations$name
  calc_vars <- lapply(comp$calc_expr, all.vars)
  calc_order <- .pex_calc_order(calc_names, calc_vars)$order
  if (length(calc_order) != length(calc_names) ||
      any(vapply(comp$calc_expr, is.null, logical(1)))) {
    stop("The model has errors; run pex_validate() for details.", call. = FALSE)
  }
  calc_td <- logical(length(calc_names))
  depends_on_time <- function(vars) {
    any(vars %in% c("cycle", "time")) ||
      any(calc_td[match(intersect(vars, calc_names), calc_names)])
  }
  for (k in calc_order) calc_td[k] <- depends_on_time(calc_vars[[k]])

  cell <- function(expr, where, ...) {
    list(expr = expr, where = where, td = !is.null(expr) && depends_on_time(all.vars(expr)), ...)
  }
  tr <- model$transitions
  value_cells <- function(df, exprs, wheres, keys, s) {
    lapply(keys, function(key) {
      rows <- which(df$strategy == s & df$value == key)
      lapply(rows, function(k) cell(exprs[[k]], wheres[k], j = match(df$state[k], states)))
    })
  }
  strat <- lapply(strategies, function(s) {
    rows <- which(tr$strategy == s)
    cells <- lapply(rows, function(k) {
      cell(comp$tr_expr[[k]], comp$tr_where[k], i = match(tr$from[k], states),
           j = match(tr$to[k], states), comp = comp$tr_comp[k])
    })
    comp_col <- rep(NA_integer_, S)
    row_td <- logical(S)
    for (cl in cells) {
      if (cl$comp) comp_col[cl$i] <- cl$j
      if (cl$td) row_td[cl$i] <- TRUE
    }
    sv <- value_cells(model$state_values, comp$sv_expr, comp$sv_where,
                      c("utility", cats), s)
    ev <- value_cells(model$entry_values, comp$ev_expr, comp$ev_where,
                      c("qaly", cats), s)
    any_td <- any(row_td) ||
      any(vapply(c(sv, ev), function(l) any(vapply(l, `[[`, logical(1), "td")), logical(1)))
    list(name = s, cells = cells, comp_col = comp_col, row_td = row_td,
         sv = sv, ev = ev, has_entry = any(lengths(ev) > 0L), any_td = any_td)
  })
  tables <- list()
  for (nm in unique(model$tables$name)) {
    rows <- model$tables$name == nm
    tables[[nm]] <- .pex_table(model$tables$x[rows], model$tables$y[rows], nm)
  }
  s <- model$settings
  list(
    states = states, S = S, dead = model$states$dead, init = model$states$initial,
    strategies = strategies, K = length(strategies), cats = cats,
    par_names = model$parameters$name,
    calc_names = calc_names, calc_expr = comp$calc_expr, calc_order = calc_order,
    calc_td = calc_td,
    calc_where = paste0("Calculation ", .pex_q(calc_names)),
    strat = strat, tables = tables,
    h = s$cycle_length, N = as.integer(s$n_cycles), r_c = s$discount_costs,
    r_e = s$discount_effects, timing = s$discount_timing,
    correction = s$correction, sandbox = .pex_sandbox()
  )
}

.pex_row_error <- function(kind, ctx, r, j, value) {
  head <- paste0("Strategy ", .pex_q(ctx$strategy), ", transitions from ",
                 .pex_q(ctx$from), " ", ctx$when, ": ")
  body <- switch(
    kind,
    prob = paste0("the probability to ", .pex_q(ctx$states[j]), " is ",
                  format(value, digits = 6), ", which is not between 0 and 1"),
    complement = paste0("the probabilities sum to ", format(value, digits = 6),
                        ", which is more than 1, so the complement (C) would ",
                        "be negative"),
    sum = paste0("the probabilities must sum to 1 but sum to ",
                 format(value, digits = 6), "; correct them or use C for one ",
                 "of them")
  )
  stop(head, body, " (", ctx$label(r), ").", call. = FALSE)
}

# Completes the complement of one row (runs x states) and checks it.
.pex_finalize_row <- function(Pi, comp_j, ctx) {
  if (!is.na(comp_j)) Pi[, comp_j] <- 0
  bad <- Pi < -.pex_tol_cell | Pi > 1 + .pex_tol_cell
  if (any(bad)) {
    pos <- which(bad, arr.ind = TRUE)
    first <- which.min(pos[, 1L])
    r <- pos[first, 1L]
    j <- pos[first, 2L]
    .pex_row_error("prob", ctx, r, j, Pi[r, j])
  }
  total <- rowSums(Pi)
  if (!is.na(comp_j)) {
    over <- total > 1 + .pex_tol_row
    if (any(over)) {
      r <- which(over)[1L]
      .pex_row_error("complement", ctx, r, comp_j, total[r])
    }
    Pi[, comp_j] <- pmax(1 - total, 0)
  } else {
    off <- abs(total - 1) > .pex_tol_row
    if (any(off)) {
      r <- which(off)[1L]
      .pex_row_error("sum", ctx, r, NA, total[r])
    }
  }
  Pi[Pi < 0] <- 0
  Pi
}

.pex_engine <- function(prep, pm, run_labels = NULL, keep_cycles = FALSE) {
  R <- nrow(pm)
  S <- prep$S
  K <- prep$K
  N <- prep$N
  h <- prep$h
  n_cat <- length(prep$cats)
  if (keep_cycles && R != 1L) stop("keep_cycles needs a single run.", call. = FALSE)
  label <- .pex_label_fun(run_labels)
  k_exp <- if (prep$timing == "start") 0:(N - 1L) else seq_len(N)
  df_c <- (1 + prep$r_c)^(-k_exp * h)
  df_e <- (1 + prep$r_e)^(-k_exp * h)
  nb_max <- max(1L, min(N, .pex_block_size %/% R))
  alive <- which(!prep$dead)

  res_mat <- function() matrix(0, R, K, dimnames = list(NULL, prep$strategies))
  out <- list(cost = res_mat(), qaly = res_mat(), ly = res_mat(),
              cost_undisc = res_mat(), qaly_undisc = res_mat(),
              ly_undisc = res_mat(),
              cat_disc = array(0, c(R, n_cat, K)),
              cat_undisc = array(0, c(R, n_cat, K)))
  if (keep_cycles) {
    out$trace <- list()
    out$cycles <- list()
    out$diag <- list()
  }

  for (s in seq_len(K)) {
    st <- prep$strat[[s]]
    env <- new.env(parent = prep$sandbox)
    for (p in prep$par_names) assign(p, unname(pm[, p]), envir = env)
    assign("cycle_length", h, envir = env)
    for (tn in names(prep$tables)) assign(tn, prep$tables[[tn]], envir = env)
    for (k in prep$calc_order[!prep$calc_td[prep$calc_order]]) {
      assign(prep$calc_names[k],
             .pex_eval(prep$calc_expr[[k]], env, R, prep$calc_where[k], label),
             envir = env)
    }

    ctx <- list(strategy = st$name, states = prep$states, label = label)
    Prow <- replicate(S, matrix(0, R, S), simplify = FALSE)
    td_cells <- list()
    for (cl in st$cells) {
      if (cl$comp) next
      if (cl$td) {
        td_cells[[length(td_cells) + 1L]] <- cl
      } else {
        Prow[[cl$i]][, cl$j] <- .pex_eval(cl$expr, env, R, cl$where, label)
      }
    }
    for (i in which(!st$row_td)) {
      ctx$from <- prep$states[i]
      ctx$when <- "(all cycles)"
      Prow[[i]] <- .pex_finalize_row(Prow[[i]], st$comp_col[i], ctx)
    }

    # Value matrices (runs x states): utility then cost categories (sv);
    # QALYs on entry then cost categories (ev).
    fill_static <- function(cells) {
      V <- matrix(0, R, S)
      td <- list()
      for (cl in cells) {
        if (cl$td) {
          td[[length(td) + 1L]] <- cl
        } else {
          V[, cl$j] <- .pex_eval(cl$expr, env, R, cl$where, label)
        }
      }
      list(V = V, td = td, used = length(cells) > 0L)
    }
    sv <- lapply(st$sv, fill_static)
    ev <- lapply(st$ev, fill_static)
    Vs <- lapply(sv, `[[`, "V")
    Ve <- lapply(ev, `[[`, "V")
    sv_used <- vapply(sv, `[[`, logical(1), "used")
    ev_used <- vapply(ev, `[[`, logical(1), "used")

    cat_d <- matrix(0, R, n_cat)
    cat_u <- matrix(0, R, n_cat)
    qaly_d <- qaly_u <- ly_d <- ly_u <- numeric(R)
    m_prev <- matrix(prep$init, R, S, byrow = TRUE)
    if (keep_cycles) {
      trace <- matrix(0, N + 1L, S, dimnames = list(NULL, prep$states))
      trace[1L, ] <- prep$init
      cyc <- matrix(0, N, 6L)
      util_max <- rep(-Inf, S)
      cost_min <- rep(Inf, S)
      dead_out <- rep(0, S)
    }

    for (b0 in seq.int(1L, N, by = nb_max)) {
      tb <- b0:min(N, b0 + nb_max - 1L)
      nb <- length(tb)
      n_blk <- R * nb
      if (st$any_td) {
        blk_label <- function(idx) {
          paste0(label(((idx - 1L) %% R) + 1L), ", cycle ", tb[((idx - 1L) %/% R) + 1L])
        }
        cyc_vec <- rep(tb, each = R)
        assign("cycle", cyc_vec, envir = env)
        assign("time", (cyc_vec - 1) * h, envir = env)
        for (k in prep$calc_order[prep$calc_td[prep$calc_order]]) {
          assign(prep$calc_names[k],
                 .pex_eval(prep$calc_expr[[k]], env, n_blk, prep$calc_where[k],
                           blk_label, n_runs = R),
                 envir = env)
        }
        block_of <- function(cells) {
          lapply(cells, function(cl) {
            matrix(.pex_eval(cl$expr, env, n_blk, cl$where, blk_label, n_runs = R),
                   R, nb)
          })
        }
        tr_blk <- block_of(td_cells)
        sv_blk <- lapply(sv, function(x) block_of(x$td))
        ev_blk <- lapply(ev, function(x) block_of(x$td))
      }

      for (ti in seq_len(nb)) {
        t <- tb[ti]
        if (st$any_td) {
          for (q in seq_along(td_cells)) {
            cl <- td_cells[[q]]
            Prow[[cl$i]][, cl$j] <- tr_blk[[q]][, ti]
          }
          for (i in which(st$row_td)) {
            ctx$from <- prep$states[i]
            ctx$when <- paste("at cycle", t)
            Prow[[i]] <- .pex_finalize_row(Prow[[i]], st$comp_col[i], ctx)
          }
          for (v in seq_along(sv)) {
            for (q in seq_along(sv[[v]]$td)) {
              Vs[[v]][, sv[[v]]$td[[q]]$j] <- sv_blk[[v]][[q]][, ti]
            }
          }
          for (v in seq_along(ev)) {
            for (q in seq_along(ev[[v]]$td)) {
              Ve[[v]][, ev[[v]]$td[[q]]$j] <- ev_blk[[v]][[q]][, ti]
            }
          }
        }

        m_new <- m_prev[, 1L] * Prow[[1L]]
        if (S > 1L) for (i in 2:S) m_new <- m_new + m_prev[, i] * Prow[[i]]
        occ <- switch(prep$correction,
                      start = m_prev,
                      end = m_new,
                      trapezoid = (m_prev + m_new) * 0.5)
        dfc <- df_c[t]
        dfe <- df_e[t]

        q_t <- if (sv_used[1L]) rowSums(occ * Vs[[1L]]) * h else numeric(R)
        l_t <- if (length(alive)) rowSums(occ[, alive, drop = FALSE]) * h else numeric(R)
        if (st$has_entry) {
          pdiag <- matrix(0, R, S)
          for (j in seq_len(S)) pdiag[, j] <- Prow[[j]][, j]
          inflow <- m_new - m_prev * pdiag
          if (ev_used[1L]) q_t <- q_t + rowSums(inflow * Ve[[1L]])
        }
        c_tot <- numeric(R)
        for (c in seq_len(n_cat)) {
          c_t <- if (sv_used[c + 1L]) rowSums(occ * Vs[[c + 1L]]) else numeric(R)
          if (st$has_entry && ev_used[c + 1L]) c_t <- c_t + rowSums(inflow * Ve[[c + 1L]])
          cat_u[, c] <- cat_u[, c] + c_t
          cat_d[, c] <- cat_d[, c] + c_t * dfc
          c_tot <- c_tot + c_t
        }
        qaly_u <- qaly_u + q_t
        qaly_d <- qaly_d + q_t * dfe
        ly_u <- ly_u + l_t
        ly_d <- ly_d + l_t * dfe

        if (keep_cycles) {
          trace[t + 1L, ] <- m_new[1L, ]
          cyc[t, ] <- c(c_tot, q_t, l_t, c_tot * dfc, q_t * dfe, l_t * dfe)
          util_max <- pmax(util_max, Vs[[1L]][1L, ])
          for (c in seq_len(n_cat)) cost_min <- pmin(cost_min, Vs[[c + 1L]][1L, ])
          for (j in which(prep$dead)) dead_out[j] <- max(dead_out[j], 1 - Prow[[j]][1L, j])
        }
        m_prev <- m_new
      }
    }

    out$cost[, s] <- rowSums(cat_d)
    out$cost_undisc[, s] <- rowSums(cat_u)
    out$qaly[, s] <- qaly_d
    out$qaly_undisc[, s] <- qaly_u
    out$ly[, s] <- ly_d
    out$ly_undisc[, s] <- ly_u
    out$cat_disc[, , s] <- cat_d
    out$cat_undisc[, , s] <- cat_u
    if (keep_cycles) {
      nm <- st$name
      out$trace[[nm]] <- trace
      out$cycles[[nm]] <- data.frame(
        cycle = seq_len(N), time = (seq_len(N) - 1) * h,
        df_cost = df_c, df_effect = df_e,
        cost = cyc[, 1L], qaly = cyc[, 2L], ly = cyc[, 3L],
        cost_disc = cyc[, 4L], qaly_disc = cyc[, 5L], ly_disc = cyc[, 6L]
      )
      out$diag[[nm]] <- list(util_max = util_max, cost_min = cost_min,
                             dead_out = dead_out)
    }
  }
  out
}

.pex_make_results <- function(model, out, checks) {
  strategies <- model$strategies$name
  cats <- model$cost_categories$name
  K <- length(strategies)
  summary <- data.frame(
    strategy = strategies,
    cost = unname(out$cost[1L, ]), qaly = unname(out$qaly[1L, ]),
    ly = unname(out$ly[1L, ]),
    cost_undisc = unname(out$cost_undisc[1L, ]),
    qaly_undisc = unname(out$qaly_undisc[1L, ]),
    ly_undisc = unname(out$ly_undisc[1L, ]),
    stringsAsFactors = FALSE
  )
  costs_by_category <- data.frame(
    strategy = rep(strategies, each = length(cats)),
    category = rep(cats, K),
    cost = as.vector(out$cat_disc[1L, , , drop = FALSE]),
    cost_undisc = as.vector(out$cat_undisc[1L, , , drop = FALSE]),
    stringsAsFactors = FALSE
  )
  structure(list(model = model, summary = summary,
                 costs_by_category = costs_by_category, trace = out$trace,
                 cycles = out$cycles,
                 checks = checks[checks$severity == "warning", , drop = FALSE]),
            class = "pex_results")
}

#' Run the base case of a PEx Easy model
#'
#' Validates the model with [pex_validate()] (stopping if there are errors)
#' and runs the deterministic base case.
#'
#' @param model A `pex_model` from [pex_model()].
#'
#' @return An object of class `pex_results`, a list with:
#'   * `model`: the model.
#'   * `summary`: one row per strategy with discounted `cost`, `qaly` and `ly`
#'     and their undiscounted versions.
#'   * `costs_by_category`: discounted and undiscounted costs by strategy and
#'     cost category.
#'   * `trace`: per strategy, a matrix with the proportion of the cohort in
#'     each state at the start (row 1) and at the end of each cycle (row
#'     `t + 1` for cycle `t`).
#'   * `cycles`: per strategy, the undiscounted and discounted cost, QALYs
#'     and life years of each cycle, with the discount factors.
#'   * `checks`: warnings from [pex_validate()].
#'
#'   Use [summary()] for incremental results.
#' @seealso [pex_run_dsa()], [pex_run_psa()], [pex_icer()]
#' @export
#'
#' @examples
#' res <- pex_run(pex_example("hiv"))
#' res$summary
#' summary(res)
pex_run <- function(model) {
  .pex_assert_model(model)
  chk <- .pex_check_and_run(model)
  .pex_stop_on_errors(chk$checks)
  .pex_make_results(model, chk$out, chk$checks)
}

#' @export
print.pex_results <- function(x, ...) {
  cat("PEx Easy base case:", x$model$name, "\n\n")
  s <- x$summary
  out <- data.frame(Strategy = s$strategy,
                    Cost = .pex_fmt(s$cost, 0), QALYs = .pex_fmt(s$qaly, 3),
                    `Life years` = .pex_fmt(s$ly, 3), check.names = FALSE)
  print(out, row.names = FALSE, right = FALSE)
  if (nrow(x$checks) > 0L) {
    cat("\n", nrow(x$checks), " warning(s); see $checks.\n", sep = "")
  }
  cat("\nUse summary() for incremental results.\n")
  invisible(x)
}

.pex_fmt <- function(x, digits) {
  ifelse(is.na(x), "-", formatC(x, format = "f", digits = digits, big.mark = ","))
}
