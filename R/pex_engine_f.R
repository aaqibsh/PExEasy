# PExEasy cohort engine -------------------------------------------------------
#
# One engine serves the base case, DSA and PSA: `pm` is a matrix of parameter
# values with one row per run. Every formula is evaluated once for all runs.
# Time-dependent formulas are evaluated for a block of cycles at a time, with
# values ordered run-fastest (index = (cycle - 1) * runs + run), so a vector
# with one value per run recycles correctly against a block.
#
# A state that tracks the time spent in it (D54) also keeps its cohort by the
# number of cycles spent in it: a tunnel of runs x L columns next to the
# trace, whose rows add up to the state's column of the trace. Its transitions
# and values are evaluated for all L cycles at once, as L * runs rows ordered
# run-fastest (row = (cycle in state - 1) * runs + run); in a block of cycles
# the index is ((cycle in state - 1) * cycles in block + cycle - 1) * runs + run.

.pex_block_size <- 50000L
.pex_max_cells <- 4e6
.pex_tol_cell <- 1e-9
.pex_tol_row <- 1e-6

.pex_base_values <- function(model) {
  stats::setNames(model$parameters$value, model$parameters$name)
}

# Runs of an analysis that set some parameters of a Dirichlet group (D183),
# such as a one-way analysis of one probability, and leave the others at
# their base values: those others share what the set ones leave of the
# group's total, in proportion to their base values, so that the group still
# adds up to it. Runs that set all of a group (a PSA) or none are left as
# they are; set parameters that add up to more than the total stop the run.
.pex_dirichlet_rescale <- function(pm, groups, run_labels = NULL) {
  for (g in groups) {
    x <- pm[, g$col, drop = FALSE]
    base <- matrix(g$value, nrow(x), ncol(x), byrow = TRUE)
    set <- x != base
    n_set <- rowSums(set)
    rows <- which(n_set > 0L & n_set < ncol(x))
    if (length(rows) == 0L) next
    x <- x[rows, , drop = FALSE]
    set <- set[rows, , drop = FALSE]
    left <- sum(g$value) - rowSums(x * set)
    over <- which(left < -1e-9)
    if (length(over) > 0L) {
      r <- over[1L]
      stop(.pex_label_fun(run_labels)(rows[r]), ": the probabilities of Dirichlet group ",
           .pex_q(g$group), " that it sets (",
           paste0(g$parameter[set[r, ]], " = ", signif(x[r, set[r, ]], 6), collapse = ", "),
           ") add up to more than ", signif(sum(g$value), 6), ", so the others of the ",
           "group cannot make up the rest. Keep them within the group's total.", call. = FALSE)
    }
    free <- base[rows, , drop = FALSE] * !set
    shared <- free * (pmax(left, 0) / rowSums(free))
    x[!set] <- shared[!set]
    pm[rows, g$col] <- x
  }
  pm
}

.pex_label_fun <- function(run_labels) {
  if (is.null(run_labels)) return(function(i) paste("run", i))
  if (is.function(run_labels)) return(run_labels)
  function(i) run_labels[i]
}

# A curve's formula with each surv_from_tp(p) replaced by the name
# "surv_from_tp <i>", which no input can have, and its probabilities p in the
# order of the names (D129). The checks allow one p and no surv_from_tp()
# inside it.
.pex_split_products <- function(expr) {
  probs <- list()
  swap <- function(e) {
    if (!is.call(e)) return(e)
    if (identical(e[[1L]], as.name("surv_from_tp"))) {
      probs[[length(probs) + 1L]] <<- e[[2L]]
      return(as.name(paste("surv_from_tp", length(probs))))
    }
    for (i in seq_along(e)[-1L]) e[[i]] <- swap(e[[i]])
    e
  }
  expr <- swap(expr)
  list(expr = expr, probs = probs)
}

# `alt_calc_vars` (the live workbook's scenarios and subgroups, stage 9d of
# D384): for calculations by name, the symbols of their formulas in other
# runs, which then count among the symbols they use.
.pex_prepare <- function(model, alt_calc_vars = NULL) {
  if (model$type == "des") return(.pex_des_prepare(model))
  if (model$type == "decision_tree") return(.pex_tree_prepare(model))
  comp <- .pex_compile(model)
  psm <- model$type == "psm"
  states <- model$states$name
  strategies <- model$strategies$name
  cats <- model$cost_categories$name
  # Outcomes counted in their own units (D255) follow the cost categories
  # among each kind of value.
  outs <- model$natural_outcomes$name
  S <- length(states)
  calc_names <- model$calculations$name
  calc_vars <- lapply(comp$calc_expr, all.vars)
  for (nm in intersect(names(alt_calc_vars), calc_names)) {
    k <- match(nm, calc_names)
    calc_vars[[k]] <- union(calc_vars[[k]], alt_calc_vars[[nm]])
  }
  calc_order <- .pex_calc_order(calc_names, calc_vars)$order
  if (length(calc_order) != length(calc_names) ||
      any(vapply(comp$calc_expr, is.null, logical(1)))) {
    stop("The model has errors; run pex_validate() for details.", call. = FALSE)
  }
  # td: depends on the cycle; sd: depends on the time in the state. With
  # cycles that change length (item 137), cycle_length changes with the cycle.
  varying <- .pex_varying_cycles(model$settings)
  td_vars <- c("cycle", "time", if (varying) "cycle_length")
  calc_td <- .pex_calc_depends(calc_names, calc_vars, calc_order, td_vars)
  calc_sd <- .pex_calc_depends(calc_names, calc_vars, calc_order, .pex_state_vars)
  depends <- function(vars, on, calc_dep) {
    any(vars %in% on) || any(calc_dep[match(intersect(vars, calc_names), calc_names)])
  }
  # The calculations that formulas use, directly or through others.
  calcs_used <- function(exprs) {
    used <- calc_names %in% unlist(lapply(exprs, all.vars))
    for (k in rev(calc_order)) if (used[k]) used[calc_names %in% calc_vars[[k]]] <- TRUE
    used
  }

  cell <- function(expr, where, ...) {
    vars <- all.vars(expr)
    list(expr = expr, where = where, td = depends(vars, td_vars, calc_td),
         sd = depends(vars, .pex_state_vars, calc_sd), ...)
  }
  tr <- model$transitions
  # The general population's risk of death as the lowest (D225): moves from
  # every alive state to the dead states.
  mt <- model$settings$mortality_table
  has_floor <- length(mt) == 1L && !is.na(mt)
  un <- model$settings$utility_norms
  has_norms <- length(un) == 1L && !is.na(un)
  value_cells <- function(df, exprs, wheres, keys, s) {
    lapply(keys, function(key) {
      rows <- which(df$strategy == s & df$value == key)
      lapply(rows, function(k) cell(exprs[[k]], wheres[k], j = match(df$state[k], states)))
    })
  }
  strat <- lapply(strategies, function(s) {
    rows <- if (psm) integer(0) else which(tr$strategy == s)
    cells <- lapply(rows, function(k) {
      cell(comp$tr_expr[[k]], comp$tr_where[k], i = match(tr$from[k], states),
           j = match(tr$to[k], states), comp = comp$tr_comp[k])
    })
    comp_col <- rep(NA_integer_, S)
    row_td <- logical(S)
    # Per state: the states it leads to, and the columns of its row that
    # change with the time in the state (with the complement, if any does).
    targets <- var_cols <- replicate(S, integer(), simplify = FALSE)
    for (cl in cells) {
      if (cl$comp) comp_col[cl$i] <- cl$j
      if (cl$td) row_td[cl$i] <- TRUE
      if (cl$j != cl$i) targets[[cl$i]] <- union(targets[[cl$i]], cl$j)
      if (cl$sd) var_cols[[cl$i]] <- union(var_cols[[cl$i]], cl$j)
    }
    for (i in which(lengths(var_cols) > 0L & !is.na(comp_col))) {
      var_cols[[i]] <- union(var_cols[[i]], comp_col[i])
    }
    if (has_floor) {
      for (i in which(!model$states$dead)) {
        targets[[i]] <- union(targets[[i]], which(model$states$dead))
      }
    }
    sv <- value_cells(model$state_values, comp$sv_expr, comp$sv_where,
                      c("utility", cats, outs), s)
    ev <- value_cells(model$entry_values, comp$ev_expr, comp$ev_where,
                      c("qaly", cats, outs), s)
    # States with a time-dependent transition from them or state value.
    state_td <- row_td
    for (cl in unlist(sv, recursive = FALSE)) if (cl$td) state_td[cl$j] <- TRUE
    any_td <- any(row_td) ||
      any(vapply(c(sv, ev), function(l) any(vapply(l, `[[`, logical(1), "td")), logical(1)))
    # The strategy's own starting shares (D97), NULL when it starts as the
    # states table says: the cells of its formulas and the column of its
    # complement (NA without one). The checks refuse what is guarded here.
    ini <- model$initial_shares
    own <- if (psm) integer(0) else which(ini$strategy == s)
    start <- NULL
    if (length(own) > 0L) {
      own_comp <- own[comp$is_comp[own]]
      start_j <- match(ini$state[own], states)
      start_cells <- lapply(setdiff(own, own_comp), function(k) {
        cell(comp$is_expr[[k]], comp$is_where[k], j = match(ini$state[k], states))
      })
      if (length(own_comp) > 1L || anyNA(start_j) || anyDuplicated(start_j) > 0L ||
          any(vapply(start_cells, \(cl) is.null(cl$expr) || cl$td || cl$sd, TRUE))) {
        stop("The model has errors; run pex_validate() for details.", call. = FALSE)
      }
      comp_j <- if (length(own_comp) == 1L) match(ini$state[own_comp], states) else NA_integer_
      start <- list(cells = start_cells, comp = comp_j)
    }
    # Values counted once at the start (D98): QALYs then cost categories, the
    # cells of the states they are for. The checks refuse what is guarded here.
    bv <- value_cells(model$start_values, comp$start_expr, comp$start_where,
                      c("qaly", cats, outs), s)
    if (any(vapply(unlist(bv, recursive = FALSE),
                   \(cl) is.null(cl$expr) || is.na(cl$j) || cl$td || cl$sd, TRUE))) {
      stop("The model has errors; run pex_validate() for details.", call. = FALSE)
    }
    # The curves of a partitioned survival model, in the order of the alive
    # states; `products` are the probabilities of the curve's surv_from_tp()
    # calls (D129).
    curves <- if (psm) {
      cv <- model$curves
      lapply(which(!model$states$dead), function(j) {
        k <- which(cv$strategy == s & cv$state == states[j])
        sp <- .pex_split_products(comp$cv_expr[[k]])
        cell(sp$expr, comp$cv_where[k], j = j, products = sp$probs)
      })
    }
    # The calculations that the probabilities of the products use.
    product_calcs <- calcs_used(unlist(lapply(curves, `[[`, "products"), recursive = FALSE))
    list(name = s, cells = cells, comp_col = comp_col, row_td = row_td,
         targets = targets, var_cols = var_cols, state_td = state_td,
         sv = sv, ev = ev, has_entry = any(lengths(ev) > 0L), any_td = any_td,
         start = start, bv = bv, has_bv = any(lengths(bv) > 0L), curves = curves,
         product_calcs = product_calcs)
  })
  tables <- list()
  for (nm in unique(model$tables$name)) {
    rows <- model$tables$name == nm
    tables[[nm]] <- .pex_table(model$tables$x[rows], model$tables$y[rows], nm,
                               by = model$tables$by[rows])
  }
  # The table's ages, yearly rates and cumulative hazards at its ages, and
  # the formula of the cohort's age at the start (D225); a table with a
  # second key has a set for each of its keys (`groups`), mixed by the
  # cohort's shares (D393).
  parts_of <- function(tb) if (is.null(tb$parts)) list(tb) else tb$parts
  hazards_of <- function(t) {
    rate <- -log1p(-t$y)
    list(x = t$x, rate = rate, cum = c(0, cumsum(rate[-length(rate)] * diff(t$x))))
  }
  floor <- NULL
  if (has_floor) {
    tb <- tables[[mt]]
    ys <- unlist(lapply(parts_of(tb), `[[`, "y"))
    if (is.null(tb) || is.null(comp$age_expr) || any(ys < 0 | ys > 1) ||
        !any(model$states$dead) || (!is.null(tb$parts) && is.null(comp$share_expr))) {
      stop("The model has errors; run pex_validate() for details.", call. = FALSE)
    }
    floor <- if (is.null(tb$parts)) {
      c(list(table = mt), hazards_of(tb))
    } else {
      list(table = mt, keys = tb$by, groups = lapply(tb$parts, hazards_of))
    }
  }
  # The general population's utilities by age (D226): the table's ages,
  # values and their integrals from its first age; a set for each key of a
  # table with a second key, which the risk of death must have too (D393).
  integrals_of <- function(t) {
    list(x = t$x, y = t$y, cum = c(0, cumsum(t$y[-length(t$y)] * diff(t$x))))
  }
  norms <- NULL
  if (has_norms) {
    tb <- tables[[un]]
    ys <- unlist(lapply(parts_of(tb), `[[`, "y"))
    if (is.null(tb) || is.null(comp$age_expr) || any(!(ys > 0 & ys <= 1)) ||
        (!is.null(tb$parts) && !identical(tb$by, floor$keys))) {
      stop("The model has errors; run pex_validate() for details.", call. = FALSE)
    }
    norms <- if (is.null(tb$parts)) {
      c(list(table = un), integrals_of(tb))
    } else {
      list(table = un, keys = tb$by, groups = lapply(tb$parts, integrals_of))
    }
  }
  s <- model$settings
  list(
    type = model$type,
    states = states, S = S, dead = model$states$dead, init = model$states$initial,
    strategies = strategies, K = length(strategies), cats = cats,
    # An outcome's count per year counts for the length of each cycle, and it
    # is discounted at the effects' rate unless it is counted as it is (D255).
    outs = outs,
    out_h = ifelse(model$natural_outcomes$unit == "year", model$settings$cycle_length, 1),
    out_disc = model$natural_outcomes$discount,
    par_names = model$parameters$name, dirichlet = .pex_dirichlet_groups(model),
    # Values typed in days, weeks or months made years (D262).
    par_scale = .pex_par_scale(model),
    calc_names = calc_names, calc_expr = comp$calc_expr, calc_order = calc_order,
    calc_td = calc_td, calc_sd = calc_sd, L = unname(.pex_tracked_states(model, comp)),
    calc_where = paste0("Calculation ", .pex_q(calc_names)),
    strat = strat, tables = tables,
    h = s$cycle_length, N = as.integer(s$n_cycles), r_c = s$discount_costs,
    # Cycles that change length (item 137): their boundaries and lengths, and
    # which categories and outcomes count per year.
    varying = varying, times = .pex_cycle_times(s), hs = diff(.pex_cycle_times(s)),
    cat_year = .pex_cost_units(model) == "year",
    out_year = model$natural_outcomes$unit == "year",
    # A category's costs per year count for the length of each cycle (D178).
    cat_h = ifelse(.pex_cost_units(model) == "year", s$cycle_length, 1),
    # Categories counted in the costs of the perspective chosen (D278).
    cat_w = .pex_cat_weights(model),
    r_e = s$discount_effects, disc_times = .pex_discount_times(s),
    # Parameters that hold the discount rates (item 109).
    disc_pars = intersect(.pex_discount_names, model$parameters$name),
    # Rates that change after some years (D249).
    disc_after = s$discount_after %||% NA_real_,
    r_c_after = s$discount_costs_after %||% NA_real_,
    r_e_after = s$discount_effects_after %||% NA_real_,
    correction = s$correction, sandbox = .pex_sandbox(),
    # Transitions given as yearly rates (D186), only in a Markov model.
    rates = model$type == "markov" && identical(s$transitions, "rates"),
    floor = floor, norms = norms, age = comp$age_expr, shares = comp$share_expr
  )
}

# Whether a model's cycles are discounted by whole years (D09): asked for, and
# cycles shorter than a year.
.pex_discount_by_year <- function(s) {
  identical(s$discount_steps, "year") && s$cycle_length < 1
}

# The time in years at which each cycle is discounted (D09): its start, middle
# or end, or by whole years, the start, middle or end of the year it starts in.
.pex_discount_times <- function(s) {
  at <- c(start = 0, middle = 0.5, end = 1)[[s$discount_timing]]
  # Cycles that change length (item 137): each cycle's start plus its share
  # of its own length, or by whole years the start of the year it starts in.
  if (.pex_varying_cycles(s)) {
    times <- .pex_cycle_times(s)
    start <- times[-length(times)]
    if (identical(s$discount_steps, "year")) return(floor(start + 1e-9) + at)
    return(start + at * diff(times))
  }
  before <- seq_len(s$n_cycles) - 1L
  if (.pex_discount_by_year(s)) {
    floor(before * s$cycle_length + 1e-9) + at
  } else {
    (before + at) * s$cycle_length
  }
}

# The discount factors at `times` (years) of the annual rate `r` (D09), which
# changes after the years `after` (D249; several, increasing, D261) to the
# rates `r_after` (one for every change, or one each; a missing one keeps the
# rate before): each rate holds for its period's years, so a factor is the
# product over the periods of (1 + rate)^-(the years of the period before t),
# with one change (1 + r)^-min(t, a) (1 + r')^-max(t - a, 0). Several rates
# `r`, one per run (item 109), give a runs x times matrix.
.pex_discount_factors <- function(r, times, after = NA_real_, r_after = NA_real_) {
  if (length(r) > 1L) {
    u <- unique(r)
    f <- matrix(vapply(u, .pex_discount_factors, numeric(length(times)), times = times,
                       after = after, r_after = r_after), nrow = length(times))
    return(t(f)[match(r, u), , drop = FALSE])
  }
  if (all(is.na(after))) return((1 + r)^(-times))
  rates <- c(r, rep_len(r_after, length(after)))
  for (k in seq_along(rates)[-1L]) if (is.na(rates[k])) rates[k] <- rates[k - 1L]
  starts <- c(0, after)
  ends <- c(after, Inf)
  out <- 1
  for (k in seq_along(rates)) {
    out <- out * (1 + rates[k])^(-pmax(pmin(times, ends[k]) - starts[k], 0))
  }
  out
}

# The weights of the cohort at the start and at the end of each of `n` cycles
# in the people counted in it (D08, D193), an n x 2 matrix whose rows add up to
# 1: the start, the end, the trapezoid's halves, or Simpson's 1/3 rule with
# the weight of each cycle boundary shared evenly by the two cycles it
# separates (1/3 and 2/3 in odd cycles, 2/3 and 1/3 in even ones). With an odd
# number of cycles the last three follow Simpson's 3/8 rule, shared the same
# way; a single cycle takes the trapezoid.
.pex_cycle_weights <- function(correction, n) {
  if (correction != "simpson" || n == 1L) {
    w <- switch(correction, start = c(1, 0), end = c(0, 1), c(0.5, 0.5))
    return(matrix(w, n, 2L, byrow = TRUE))
  }
  odd <- seq_len(n) %% 2L == 1L
  w <- cbind(2 - odd, 1 + odd) / 3
  if (n %% 2L == 1L) w[n - 2:0, ] <- rbind(c(3, 5), c(4, 4), c(5, 3)) / 8
  w
}

# A row that is not a set of probabilities: the transitions from a state, a
# strategy's starting shares when `ctx$start` is TRUE (D97), or the branches
# of a node of a decision tree when `ctx$tree` is TRUE (D119).
.pex_row_error <- function(kind, ctx, r, j, value) {
  start <- isTRUE(ctx$start)
  tree <- isTRUE(ctx$tree)
  head <- if (start) {
    paste0("Strategy ", .pex_q(ctx$strategy), ", starting shares: ")
  } else if (tree) {
    paste0("Strategy ", .pex_q(ctx$strategy), ", branches of ", .pex_q(ctx$from), ": ")
  } else {
    paste0("Strategy ", .pex_q(ctx$strategy), ", transitions from ",
           .pex_q(ctx$from), if (nzchar(ctx$when)) " ", ctx$when, ": ")
  }
  what <- if (start) "shares" else "probabilities"
  body <- switch(
    kind,
    rate = paste0("the yearly rate to ", .pex_q(ctx$states[j]), " is ",
                  format(value, digits = 6), ", which is below 0"),
    prob = paste0(if (start) "the share starting in " else if (tree) "the probability of " else
                    "the probability to ",
                  .pex_q(ctx$states[j]), " is ", format(value, digits = 6),
                  ", which is not between 0 and 1"),
    complement = paste0("the ", what, " sum to ", format(value, digits = 6),
                        ", which is more than 1, so the complement (C) would ",
                        "be negative"),
    sum = paste0("the ", what, " must sum to 1 but sum to ",
                 format(value, digits = 6), "; correct them or use C for one ",
                 "of them")
  )
  stop(head, body, " (", ctx$label(r), ").", call. = FALSE)
}

# Checks one row of probabilities (runs x states) whose complement column
# `comp_j` holds 0, and returns the complement (NULL without one). The caller
# writes it into the row, and sets the cells within the tolerance below 0 to
# 0, in place: a function that changed the row would copy it, at every cycle
# of a PSA for a row that depends on the time. The smallest and largest cells
# tell whether any is out of range without building a matrix of the row's
# size.
.pex_row_complement <- function(Pi, comp_j, ctx) {
  if (min(Pi) < -.pex_tol_cell || max(Pi) > 1 + .pex_tol_cell) {
    bad <- Pi < -.pex_tol_cell | Pi > 1 + .pex_tol_cell
    pos <- which(bad, arr.ind = TRUE)
    first <- which.min(pos[, 1L])
    r <- pos[first, 1L]
    j <- pos[first, 2L]
    .pex_row_error("prob", ctx, r, j, Pi[r, j])
  }
  total <- rowSums(Pi)
  if (is.na(comp_j)) {
    off <- abs(total - 1) > .pex_tol_row
    if (any(off)) {
      r <- which(off)[1L]
      .pex_row_error("sum", ctx, r, NA, total[r])
    }
    return(NULL)
  }
  over <- total > 1 + .pex_tol_row
  if (any(over)) {
    r <- which(over)[1L]
    .pex_row_error("complement", ctx, r, comp_j, total[r])
  }
  pmax(1 - total, 0)
}

# Checks one row of yearly rates (runs x states, D186): none below 0, beyond
# the tolerance of the cells of probabilities, below which they are 0 (set in
# place by the caller).
.pex_row_rates <- function(Qi, ctx) {
  if (min(Qi) < -.pex_tol_cell) {
    pos <- which(Qi < -.pex_tol_cell, arr.ind = TRUE)
    first <- which.min(pos[, 1L])
    .pex_row_error("rate", ctx, pos[first, 1L], pos[first, 2L],
                   Qi[pos[first, 1L], pos[first, 2L]])
  }
}

# The probabilities of a cycle of `h` years from the rows `Q` of yearly rates
# of moving between states (runs x states each, D186): the matrix exponential
# exp(A) of A = Q h with each diagonal cell minus the sum of the others of its
# row, which lets moves follow one another within the cycle. Scaling and
# squaring with a Taylor polynomial of degree 14, vectorised over the runs:
# the scaled matrix has a norm of at most 1/2, where the polynomial's error is
# below 1e-16. A product skips the cells of A that are 0 in every run, such as
# the rows of absorbing states. The rows of the result are those of the
# probabilities (runs x states each).
.pex_rates_expm <- function(Q, h) {
  S <- length(Q)
  A <- lapply(seq_len(S), function(i) {
    a <- Q[[i]] * h
    a[, i] <- 0
    a[, i] <- -rowSums(a)
    a
  })
  norm <- max(vapply(A, \(a) max(rowSums(abs(a))), numeric(1)))
  squarings <- if (norm > 0.5) ceiling(log2(norm / 0.5)) else 0
  if (squarings > 0) A <- lapply(A, \(a) a / 2^squarings)
  used <- lapply(A, \(a) which(colSums(a != 0) > 0))
  times <- function(X, Y, cols) {
    lapply(seq_len(S), function(i) {
      out <- 0 * Y[[1L]]
      for (k in cols[[i]]) out <- out + X[[i]][, k] * Y[[k]]
      out
    })
  }
  R <- nrow(A[[1L]])
  eye <- lapply(seq_len(S), function(i) {
    e <- matrix(0, R, S)
    e[, i] <- 1
    e
  })
  P <- eye
  for (k in 14:1) P <- Map(\(e, ap) e + ap / k, eye, times(A, P, used))
  every <- rep(list(seq_len(S)), S)
  for (q in seq_len(squarings)) P <- times(P, P, every)
  lapply(P, \(p) pmin(pmax(p, 0), 1))
}

# The matrix exponential P = exp(Q h) of .pex_rates_expm() together with
# J = phi1(Q h) = (1 / h) times the integral of exp(Q s) for s from 0 to h,
# each person's share of the cycle in each state, for the exact time in each
# state (item 207): the Taylor series of both with scaling and squaring,
# phi1(2A) = phi1(A) (exp(A) + I) / 2. Rows by state, as Q's.
.pex_rates_expm_phi <- function(Q, h) {
  S <- length(Q)
  A <- lapply(seq_len(S), function(i) {
    a <- Q[[i]] * h
    a[, i] <- 0
    a[, i] <- -rowSums(a)
    a
  })
  norm <- max(vapply(A, \(a) max(rowSums(abs(a))), numeric(1)))
  squarings <- if (norm > 0.5) ceiling(log2(norm / 0.5)) else 0
  if (squarings > 0) A <- lapply(A, \(a) a / 2^squarings)
  every <- rep(list(seq_len(S)), S)
  times <- function(X, Y) {
    lapply(seq_len(S), function(i) {
      out <- 0 * Y[[1L]]
      for (k in seq_len(S)) out <- out + X[[i]][, k] * Y[[k]]
      out
    })
  }
  R <- nrow(A[[1L]])
  eye <- lapply(seq_len(S), function(i) {
    e <- matrix(0, R, S)
    e[, i] <- 1
    e
  })
  P <- eye
  for (k in 14:1) P <- Map(\(e, ap) e + ap / k, eye, times(A, P))
  J <- eye
  for (k in 15:2) J <- Map(\(e, aj) e + aj / k, eye, times(A, J))
  for (q in seq_len(squarings)) {
    J <- lapply(times(J, Map(`+`, P, eye)), \(j) j / 2)
    P <- times(P, P)
  }
  list(P = lapply(P, \(p) pmin(pmax(p, 0), 1)), J = lapply(J, \(j) pmax(j, 0)))
}

.pex_engine <- function(prep, pm, run_labels = NULL, keep_cycles = FALSE,
                        keep_trace = FALSE, max_cells = .pex_max_cells,
                        budget_years = 0L, keep_matrices = FALSE, keep_rewards = FALSE) {
  pm <- .pex_dirichlet_rescale(pm, prep$dirichlet, run_labels)
  # One-way and threshold-like runs of a simulation simulate the same patients.
  if (prep$type == "des") return(.pex_des_engine(prep, pm, run_labels))
  if (prep$type == "decision_tree") {
    return(.pex_tree_engine(prep, pm, run_labels, keep_cycles, budget_years))
  }
  R <- nrow(pm)
  S <- prep$S
  K <- prep$K
  N <- prep$N
  h <- prep$h
  L <- prep$L
  # Cycles that change length (item 137): a cycle's length, the start of
  # cycle `cyc` and the time after `e` cycles; with cycles of one length the
  # arithmetic is as before.
  varying <- isTRUE(prep$varying)
  hs <- prep$hs
  times <- prep$times
  h_at <- function(t) if (varying) hs[t] else h
  time_at <- function(cyc) if (varying) times[cyc] else (cyc - 1) * h
  bound_at <- function(e) if (varying) times[e + 1L] else e * h
  n_cat <- length(prep$cats)
  cat_h <- prep$cat_h
  cat_w <- prep$cat_w
  n_out <- length(prep$outs)
  if (keep_cycles && R != 1L) stop("keep_cycles needs a single run.", call. = FALSE)
  # Each cycle's matrix of transitions of the single run (item 128).
  keep_matrices <- keep_matrices && keep_cycles && prep$type == "markov"
  # Each strategy's matrices and values per cycle and starting state, for an
  # optimal policy (item 146): a single run of a Markov model without tunnels.
  keep_rewards <- keep_rewards && prep$type == "markov" && R == 1L && all(L == 1L)
  # Rates cannot follow the time in a state (D186); the checks refuse it.
  rates <- isTRUE(prep$rates)
  if (rates && any(L > 1L)) {
    stop("The model has errors; run pex_validate() for details.", call. = FALSE)
  }
  label <- .pex_label_fun(run_labels)

  res_mat <- function() matrix(0, R, K, dimnames = list(NULL, prep$strategies))
  out <- list(cost = res_mat(), qaly = res_mat(), ly = res_mat(),
              cost_undisc = res_mat(), qaly_undisc = res_mat(),
              ly_undisc = res_mat(),
              cat_disc = array(0, c(R, n_cat, K)),
              cat_undisc = array(0, c(R, n_cat, K)),
              oc_disc = array(0, c(R, n_out, K)), oc_undisc = array(0, c(R, n_out, K)))
  # The undiscounted cost of each category in each of the first
  # `budget_years` years after starting (runs x years x strategies x
  # categories), for the budget impact of a PSA (D94).
  if (budget_years > 0L) out$cat_years <- array(0, c(R, budget_years, K, n_cat))
  # The shares in each state at each cycle boundary, for every run: per
  # strategy, runs x (cycles + 1) x states, the start first (D101).
  if (keep_trace) {
    out$traces <- stats::setNames(lapply(prep$strategies, function(nm) {
      array(0, c(R, N + 1L, S), dimnames = list(NULL, NULL, prep$states))
    }), prep$strategies)
  }

  # A tunnel has a row of transitions per run and cycle in the state: run
  # large batches of runs in chunks.
  chunk <- max(1, max_cells %/% (max(L) * S))
  if (max(L) > 1L && R > chunk) {
    for (from in seq.int(1L, R, by = chunk)) {
      rows <- from:min(R, from + chunk - 1)
      part <- .pex_engine(prep, pm[rows, , drop = FALSE],
                          run_labels = function(i) label(rows[i]), keep_trace = keep_trace,
                          max_cells = max_cells, budget_years = budget_years)
      for (nm in c("cost", "qaly", "ly", "cost_undisc", "qaly_undisc", "ly_undisc")) {
        out[[nm]][rows, ] <- part[[nm]]
      }
      out$cat_disc[rows, , ] <- part$cat_disc
      out$cat_undisc[rows, , ] <- part$cat_undisc
      out$oc_disc[rows, , ] <- part$oc_disc
      out$oc_undisc[rows, , ] <- part$oc_undisc
      if (budget_years > 0L) out$cat_years[rows, , , ] <- part$cat_years
      if (keep_trace) {
        for (nm in prep$strategies) out$traces[[nm]][rows, , ] <- part$traces[[nm]]
      }
    }
    return(out)
  }
  # Each cycle's costs go to the years it spans, in proportion to its time in
  # each, as in pex_budget_impact(): the years of cycle t are years_of[[t]].
  if (budget_years > 0L) {
    year_share <- .pex_year_shares(N, h, budget_years, times = if (varying) times)
    years_of <- lapply(seq_len(N), \(t) which(year_share[, t] > 0))
  }

  # Each run's rate from a parameter that holds it (item 109), one number when
  # all runs have the same; the factors are then runs x cycles.
  run_rate <- function(k, rate) {
    if (!(k %in% prep$disc_pars)) return(rate)
    r <- unname(pm[, k])
    bad <- which(!is.finite(r) | r < 0 | r >= 1)
    if (length(bad) > 0L) {
      stop("The discount rate of the parameter ", .pex_q(k), " is ", format(r[bad[1L]]),
           " in ", label(bad[1L]), "; it must be at least 0 and less than 1 per year.",
           call. = FALSE)
    }
    if (all(r == r[1L])) r[1L] else r
  }
  df_c <- .pex_discount_factors(run_rate("discount_costs", prep$r_c), prep$disc_times,
                                prep$disc_after, prep$r_c_after)
  df_e <- .pex_discount_factors(run_rate("discount_effects", prep$r_e), prep$disc_times,
                                prep$disc_after, prep$r_e_after)
  tunnels <- which(L > 1L)
  plain <- which(L == 1L)
  alive <- which(!prep$dead)

  # The general population's risk of death as the lowest (D225): each run's
  # age at the start, and gp_cum(t), the table's cumulative hazard t cycles
  # later, its yearly probabilities being constant hazards within their ages.
  # raise_death() raises each row's probability of moving to the dead states
  # to at least `g`, the general population's in the cycle, the other moves
  # keeping their proportions; with rates, it raises the rate of death and
  # keeps the others. Several dead states keep their proportions, the first
  # taking all where none had any.
  fl <- prep$floor
  nr <- prep$norms
  floored <- !is.null(fl)
  normed <- !is.null(nr)
  if (floored || normed) {
    e0 <- new.env(parent = prep$sandbox)
    for (p in prep$par_names) assign(p, unname(pm[, p]), envir = e0)
    for (p in names(prep$par_scale)) assign(p, unname(pm[, p]) * prep$par_scale[[p]], envir = e0)
    for (tn in names(prep$tables)) assign(tn, prep$tables[[tn]], envir = e0)
    age0 <- .pex_eval(prep$age, e0, R, .pex_age_where, label)
    for (tb in list(fl, nr)) {
      if (is.null(tb)) next
      first <- if (is.null(tb$groups)) tb$x[1L] else max(vapply(tb$groups, \(g) g$x[1L], 0))
      bad <- which(!is.finite(age0) | age0 < first)
      if (length(bad) > 0L) {
        k <- bad[1L]
        stop(.pex_age_where, " is ", format(age0[k], digits = 6), ", ",
             if (is.finite(age0[k])) {
               paste0("below the first age of the table ", .pex_q(tb$table), " (",
                      format(first), ")")
             } else {
               "not a number"
             }, " (", label(k), ").", call. = FALSE)
      }
    }
    # The cohort's share in each key of a table with a second key at the
    # start (D393), a column for each key in the table's order, adding up to 1.
    if (!is.null(fl$groups)) {
      sh <- prep$shares
      w <- vapply(fl$keys, function(key) {
        k <- match(key, sh$keys)
        where <- paste0(.pex_shares_where, ", key ", format(key))
        if (is.na(k)) {
          stop("The model has errors; run pex_validate() for details.", call. = FALSE)
        }
        v <- .pex_eval(sh$expr[[k]], e0, R, where, label)
        bad <- which(!is.finite(v) | v < 0 | v > 1)
        if (length(bad) > 0L) {
          stop(where, " must be a share from 0 to 1, not ", format(v[bad[1L]], digits = 6),
               " (", label(bad[1L]), ").", call. = FALSE)
        }
        v
      }, numeric(R))
      w <- matrix(w, R)
      bad <- which(abs(rowSums(w) - 1) > 1e-9)
      if (length(bad) > 0L) {
        stop(.pex_shares_where, " must add up to 1, not ",
             format(sum(w[bad[1L], ]), digits = 10), " (", label(bad[1L]), ").", call. = FALSE)
      }
    }
  }
  if (floored) {
    gp_cum <- function(t) {
      a <- age0 + bound_at(t)
      k <- findInterval(a, fl$x)
      over <- a - fl$x[k]
      fl$cum[k] + ifelse(over > 0, fl$rate[k] * over, 0)
    }
    if (!is.null(fl$groups)) {
      # With a second key (D393), each group dies by its own table: gp_cum(t)
      # is the mix's cumulative hazard from the start, minus the log of the
      # groups' shares still alive, added up, so that the cycle's risk is
      # that of the mix of the groups' survivors.
      cum_at <- function(g, a) {
        k <- findInterval(a, g$x)
        over <- a - g$x[k]
        g$cum[k] + ifelse(over > 0, g$rate[k] * over, 0)
      }
      H0 <- lapply(fl$groups, cum_at, a = age0)
      gp_cum <- function(t) {
        a <- age0 + bound_at(t)
        alive <- 0
        for (j in seq_along(fl$groups)) {
          alive <- alive + w[, j] * exp(-(cum_at(fl$groups[[j]], a) - H0[[j]]))
        }
        -log(alive)
      }
      # Each group's time alive from t0 to t1 years after the start, the
      # integral of its survival, whose hazard is constant between its ages.
      alive_time <- function(j, t0, t1) {
        g <- fl$groups[[j]]
        n_x <- length(g$x)
        at <- age0 + t0
        b <- age0 + t1
        k <- findInterval(at, g$x)
        out <- numeric(R)
        repeat {
          open <- at < b
          if (!any(open)) break
          end <- ifelse(k < n_x, g$x[pmin(k + 1L, n_x)], Inf)
          to <- pmin(end, b)
          lam <- g$rate[k]
          span <- to - at
          s_at <- exp(-(cum_at(g, at) - H0[[j]]))
          add <- ifelse(lam > 0, s_at * -expm1(-lam * span) / lam, s_at * span)
          out[open] <- out[open] + add[open]
          at[open] <- to[open]
          k[open] <- k[open] + 1L
        }
        out
      }
    }
    dead_j <- which(prep$dead)
    raise_death <- function(P, g, rates = FALSE) {
      pd <- if (length(dead_j) == 1L) P[, dead_j] else rowSums(P[, dead_j, drop = FALSE])
      low <- which(pd < g)
      if (length(low) == 0L) return(P)
      if (!rates) P[low, alive] <- P[low, alive, drop = FALSE] * ((1 - g[low]) / (1 - pd[low]))
      if (length(dead_j) == 1L) {
        P[low, dead_j] <- g[low]
      } else {
        share <- P[low, dead_j, drop = FALSE] / pd[low]
        none <- !(pd[low] > 0)
        share[none, ] <- rep(c(1, numeric(length(dead_j) - 1L)), each = sum(none))
        P[low, dead_j] <- share * g[low]
      }
      P
    }
  }
  if (normed) {
    # The general population's utilities by age (D226): each run's value at
    # the age at the start, and u_cum(t), the integral of the table's values
    # from its first age to the cohort's age t cycles later.
    u0 <- nr$y[findInterval(age0, nr$x)]
    u_cum <- function(t) {
      a <- age0 + bound_at(t)
      k <- findInterval(a, nr$x)
      nr$cum[k] + nr$y[k] * (a - nr$x[k])
    }
    u_factor <- function(U_prev, U_now, t, h_t) (U_now - U_prev) / (h_t * u0)
    if (!is.null(nr$groups)) {
      # With a second key (D393): each group's integral (a column each); the
      # value at the start weighted by the shares; and each cycle's factor,
      # the groups' mean values in the cycle weighted by their shares of the
      # general population's time alive in it (the shares at the start when
      # none is left), over the value at the start.
      int_at <- function(g, a) {
        k <- findInterval(a, g$x)
        g$cum[k] + g$y[k] * (a - g$x[k])
      }
      G <- length(nr$groups)
      u0 <- 0
      for (j in seq_len(G)) {
        g <- nr$groups[[j]]
        u0 <- u0 + w[, j] * g$y[findInterval(age0, g$x)]
      }
      u_cum <- function(t) {
        a <- age0 + bound_at(t)
        vapply(nr$groups, int_at, numeric(R), a = a)
      }
      u_factor <- function(U_prev, U_now, t, h_t) {
        U_now <- matrix(U_now, R)
        U_prev <- matrix(U_prev, R)
        alive <- vapply(seq_len(G), \(j) w[, j] * alive_time(j, bound_at(t - 1L), bound_at(t)),
                        numeric(R))
        alive <- matrix(alive, R)
        total <- rowSums(alive)
        mixed <- rowSums(alive * (U_now - U_prev)) / total
        start <- rowSums(w * (U_now - U_prev))
        ifelse(total > 0, mixed, start) / (h_t * u0)
      }
    }
  }
  L_td <- max(1L, unlist(lapply(prep$strat, function(st) L[st$state_td])))
  nb_max <- max(1L, min(N, .pex_block_size %/% (R * L_td)))
  calc_static <- prep$calc_order[!prep$calc_td[prep$calc_order]]
  calc_block <- prep$calc_order[prep$calc_td[prep$calc_order]]
  sd_static <- calc_static[prep$calc_sd[calc_static]]
  sd_all <- prep$calc_order[prep$calc_sd[prep$calc_order]]
  w_cycle <- .pex_cycle_weights(prep$correction, N)
  # The exact time in each state of a model of rates (item 207): the people
  # of each state at the start of the cycle times J, their shares of the
  # cycle in each state (.pex_rates_expm_phi()), kept in Jt for the cycle.
  exact <- identical(prep$correction, "exact")
  Jrow <- Jt <- NULL
  rates_expm <- function(Q, hh) {
    if (!exact) return(.pex_rates_expm(Q, hh))
    x <- .pex_rates_expm_phi(Q, hh)
    Jrow <<- x$J
    x$P
  }
  occupancy <- function(before, after, t) {
    switch(prep$correction, start = before, end = after, trapezoid = (before + after) * 0.5,
           exact = {
             out <- before[, 1L] * Jt[[1L]]
             if (S > 1L) for (i in 2:S) out <- out + before[, i] * Jt[[i]]
             out
           },
           before * w_cycle[t, 1L] + after * w_cycle[t, 2L])
  }

  # Labels of the rows of a tunnel, for all cycles or for a block `tb`.
  tunnel_label <- function(X, tb = NULL) {
    nb <- length(tb)
    where <- paste0(" in ", .pex_q(prep$states[X]))
    function(idx) {
      run <- label((idx - 1L) %% R + 1L)
      if (nb == 0L) return(paste0(run, ", cycle ", (idx - 1L) %/% R + 1L, where))
      paste0(run, ", cycle ", tb[((idx - 1L) %/% R) %% nb + 1L], ", cycle ",
             (idx - 1L) %/% (R * nb) + 1L, where)
    }
  }
  # Environment of a tunnel with `n` values per cycle in the state; it
  # re-evaluates the calculations `calcs` that depend on the time in a state.
  tunnel_env <- function(parent, X, n, lab, calcs) {
    e <- new.env(parent = parent)
    cis <- rep(seq_len(L[X]), each = n)
    assign("cycle_in_state", cis, envir = e)
    assign("time_in_state", (cis - 1) * h, envir = e)
    for (k in calcs) {
      assign(prep$calc_names[k],
             .pex_eval(prep$calc_expr[[k]], e, n * L[X], prep$calc_where[k], lab,
                       n_runs = R),
             envir = e)
    }
    e
  }

  # A partitioned survival model takes the shares of the cohort from its
  # curves (runs x alive states, in the order of the states), at a cycle
  # boundary at `time` years: each must be between 0 and 1 and must not go up
  # since the previous boundary (`C_prev`); a curve above the curve of a later
  # state is lowered to the lowest later curve (`lim`). The first alive state
  # has its curve, each later one its curve minus the previous one, and the
  # dead state 1 minus the last.
  psm <- prep$type == "psm"
  if (psm) {
    alive_states <- which(!prep$dead)
    dead_state <- which(prep$dead)
    J <- length(alive_states)
  }
  psm_shares <- function(C, C_prev, time, curves, A_prev = NULL, g = NULL) {
    at <- function(pos) paste0(label(pos[1L]), ", at year ", signif(time, 6))
    bad <- C < -.pex_tol_cell | C > 1 + .pex_tol_cell
    if (any(bad)) {
      pos <- which(bad, arr.ind = TRUE)[1L, ]
      stop(curves[[pos[2L]]]$where, ": the share is ", format(C[pos[1L], pos[2L]], digits = 6),
           ", which is not between 0 and 1 (", at(pos), ").", call. = FALSE)
    }
    if (!is.null(C_prev)) {
      up <- C > C_prev + .pex_tol_cell
      if (any(up)) {
        pos <- which(up, arr.ind = TRUE)[1L, ]
        stop(curves[[pos[2L]]]$where, ": the curve goes up from ",
             format(C_prev[pos[1L], pos[2L]], digits = 6), " to ",
             format(C[pos[1L], pos[2L]], digits = 6), " (", at(pos), "); a survival curve ",
             "cannot go up.", call. = FALSE)
      }
    }
    C <- pmin(pmax(C, 0), 1)
    # With the general population's risk of death as the lowest (D225), each
    # curve keeps at most 1 - g of its value at the previous boundary: A, the
    # curves so lowered, which the limits below use.
    A <- C
    if (!is.null(g)) {
      kept <- C / C_prev
      kept[!(C_prev > 0)] <- 0
      A <- A_prev * pmin(kept, 1 - g)
    }
    lim <- A
    for (q in rev(seq_len(J - 1L))) lim[, q] <- pmin(A[, q], lim[, q + 1L])
    m <- matrix(0, R, S)
    m[, alive_states[1L]] <- lim[, 1L]
    for (q in seq_len(J)[-1L]) m[, alive_states[q]] <- lim[, q] - lim[, q - 1L]
    m[, dead_state] <- 1 - lim[, J]
    list(m = m, C = C, A = A, lim = lim)
  }
  # For the first run: the largest excess of each curve over the curve it is
  # lowered to, the first time it is lowered (NA if never) and, at that time,
  # the later alive state (its position among them) whose curve it takes.
  track_limits <- function(limited, sh, time) {
    ex <- sh$A[1L, ] - sh$lim[1L, ]
    for (q in which(ex > .pex_tol_cell & is.na(limited[, 2L]))) {
      later <- (q + 1L):J
      limited[q, 2:3] <- c(time, later[which(sh$A[1L, later] == sh$lim[1L, q])[1L]])
    }
    limited[, 1L] <- pmax(limited[, 1L], ex)
    limited
  }

  if (keep_rewards) out$rewards <- list()
  if (keep_cycles) {
    out$trace <- list()
    out$medians <- list()
    out$cycles <- list()
    out$cycles_by_category <- list()
    out$cycles_by_category_disc <- list()
    out$start_values <- list()
    out$by_state <- list()
    out$diag <- list()
  }

  for (s in seq_len(K)) {
    st <- prep$strat[[s]]
    env <- new.env(parent = prep$sandbox)
    for (p in prep$par_names) assign(p, unname(pm[, p]), envir = env)
    for (p in names(prep$par_scale)) assign(p, unname(pm[, p]) * prep$par_scale[[p]], envir = env)
    assign("cycle_length", h, envir = env)
    assign("cycle_in_state", 1, envir = env)
    assign("time_in_state", 0, envir = env)
    for (tn in names(prep$tables)) assign(tn, prep$tables[[tn]], envir = env)
    for (k in calc_static) {
      assign(prep$calc_names[k],
             .pex_eval(prep$calc_expr[[k]], env, R, prep$calc_where[k], label),
             envir = env)
    }
    t_env <- t_lab <- list()
    for (X in tunnels) {
      t_lab[[X]] <- tunnel_label(X)
      t_env[[X]] <- tunnel_env(env, X, R, t_lab[[X]], sd_static)
    }
    in_tunnel <- function(cl, X) cl$sd && L[X] > 1L
    row_ctx <- function(i, when) {
      list(strategy = st$name, states = prep$states, from = prep$states[i],
           when = when, label = if (L[i] > 1L) t_lab[[i]] else label)
    }

    # Transitions: runs x states from each state; a tunnel's rows are evaluated
    # in its environment for every cycle in the state. `t_row` keeps the first
    # rows of a tunnel (cycle 1 in the state, for the columns that do not
    # change with the time in it) and its columns that change.
    Prow <- lapply(L, function(l) matrix(0, R * l, S))
    td_cells <- list()
    for (cl in st$cells) {
      if (cl$comp) next
      if (cl$td) {
        td_cells[[length(td_cells) + 1L]] <- cl
      } else if (L[cl$i] > 1L) {
        Prow[[cl$i]][, cl$j] <- .pex_eval(cl$expr, t_env[[cl$i]], R * L[cl$i], cl$where,
                                          t_lab[[cl$i]], n_runs = R)
      } else {
        Prow[[cl$i]][, cl$j] <- .pex_eval(cl$expr, env, R, cl$where, label)
      }
    }
    t_row <- list()
    split_row <- function(X) {
      cols <- vector("list", S)
      for (j in st$var_cols[[X]]) cols[[j]] <- Prow[[X]][, j]
      list(first = Prow[[X]][seq_len(R), , drop = FALSE], cols = cols)
    }
    # The rows that do not depend on the cycle; their complement columns hold
    # 0, as the complement is not evaluated.
    for (i in which(!st$row_td & !psm)) {
      if (rates) {
        .pex_row_rates(Prow[[i]], row_ctx(i, "(all cycles)"))
        if (min(Prow[[i]]) < 0) Prow[[i]][Prow[[i]] < 0] <- 0
        next
      }
      comp_j <- st$comp_col[i]
      comp <- .pex_row_complement(Prow[[i]], comp_j,
                                  row_ctx(i, if (L[i] > 1L) "" else "(all cycles)"))
      if (!is.na(comp_j)) Prow[[i]][, comp_j] <- comp
      if (min(Prow[[i]]) < 0) Prow[[i]][Prow[[i]] < 0] <- 0
      if (L[i] > 1L) t_row[[i]] <- split_row(i)
    }
    # With rates (D186), Qrow keeps the rates, which the cycles that change
    # them update, and Prow the probabilities, from all the rows at once.
    if (rates) {
      Qrow <- Prow
      if (!any(st$row_td) && !varying) Prow <- rates_expm(Qrow, h)
      last_h <- NA_real_
    }

    # An environment for the runs at the cycles `cyc` and the years `time`
    # (both run-fastest), with the calculations `calcs`, of those that depend
    # on the time, evaluated again there.
    at_times <- function(cyc, time, lab, calcs = calc_block) {
      e <- new.env(parent = env)
      assign("cycle", cyc, envir = e)
      assign("time", time, envir = e)
      if (varying) assign("cycle_length", hs[pmin(pmax(round(cyc), 1), N)], envir = e)
      for (k in calcs) {
        assign(prep$calc_names[k],
               .pex_eval(prep$calc_expr[[k]], e, length(cyc), prep$calc_where[k], lab,
                         n_runs = R),
               envir = e)
      }
      e
    }
    # The curves of a partitioned survival model at the cycle boundaries
    # `ends` (cycles completed), runs x boundaries each. A curve built cycle
    # by cycle takes its products from `built` (see built_block()); at time 0
    # they are 1.
    curves_at <- function(ends, built = NULL) {
      n <- R * length(ends)
      cyc_end <- rep(ends, each = R)
      lab <- function(idx) {
        paste0(label((idx - 1L) %% R + 1L), ", at year ", signif(bound_at(cyc_end[idx]), 6))
      }
      e <- at_times(cyc_end, bound_at(cyc_end), lab)
      lapply(seq_along(st$curves), function(q) {
        cl <- st$curves[[q]]
        for (i in seq_along(cl$products)) {
          assign(paste("surv_from_tp", i), if (is.null(built)) 1 else as.vector(built[[q]][[i]]),
                 envir = e)
        }
        matrix(.pex_eval(cl$expr, e, n, cl$where, lab, n_runs = R), R, length(ends))
      })
    }
    # The medians of the base case's curves (D63, D143): the time each curve,
    # as the model used it (lowered to the later curves), falls to 50%, solved
    # from the curves' formulas between the two cycle boundaries where the
    # trace crosses 50%. NA where a curve stays above 50%, and where it or a
    # later curve is built cycle by cycle or cannot be evaluated between the
    # boundaries: the summary then joins the boundaries by straight lines.
    psm_medians <- function(trace) {
      lim <- trace[, alive_states, drop = FALSE] %*% (1 * upper.tri(diag(J), diag = TRUE))
      time <- bound_at(seq_len(nrow(lim)) - 1L)
      vapply(seq_len(J), function(q) {
        k <- match(TRUE, lim[, q] <= 0.5)
        if (is.na(k)) return(NA_real_)
        if (k == 1L) return(0)
        later <- st$curves[q:J]
        if (any(vapply(later, \(cl) length(cl$products) > 0L, TRUE))) return(NA_real_)
        if (floored && any(floor_from[q:J] < time[k], na.rm = TRUE)) return(NA_real_)
        lab <- "the median"
        above_half <- function(t) {
          e <- at_times(if (varying) stats::approx(times, 0:N, t, rule = 2)$y else t / h, t, lab)
          v <- vapply(later, \(cl) .pex_eval(cl$expr, e, 1L, cl$where, lab, n_runs = 1L), 0)
          min(pmin(pmax(v, 0), 1)) - 0.5
        }
        tryCatch(stats::uniroot(above_half, time[c(k - 1L, k)], tol = 1e-10 * h)$root,
                 error = \(e) NA_real_, warning = \(w) NA_real_)
      }, numeric(1))
    }
    # The products of the curves built cycle by cycle (D129) at the ends of
    # the cycles `tb` of a block, runs x cycles each, from `last`, the
    # products at the end of the cycle before. Each probability is evaluated
    # as the transitions of a Markov model are, at the start of its cycle.
    built_block <- function(tb, last) {
      nb <- length(tb)
      cyc <- rep(tb, each = R)
      lab <- \(idx) paste0(label((idx - 1L) %% R + 1L), ", cycle ", cyc[idx])
      e <- at_times(cyc, time_at(cyc), lab, calc_block[st$product_calcs[calc_block]])
      lapply(seq_along(st$curves), function(q) {
        cl <- st$curves[[q]]
        lapply(seq_along(cl$products), function(i) {
          p <- .pex_eval(cl$products[[i]], e, R * nb, cl$where, lab, n_runs = R)
          if (min(p) < -.pex_tol_cell || max(p) > 1 + .pex_tol_cell) {
            k <- which(p < -.pex_tol_cell | p > 1 + .pex_tol_cell)[1L]
            stop(cl$where, ": the probability in surv_from_tp() is ", format(p[k], digits = 6),
                 ", which is not between 0 and 1 (", lab(k), ").", call. = FALSE)
          }
          surv <- matrix(1 - pmin(pmax(p, 0), 1), R, nb)
          now <- last[[q]][[i]]
          for (ti in seq_len(nb)) {
            now <- now * surv[, ti]
            surv[, ti] <- now
          }
          surv
        })
      })
    }
    built_curves <- psm && any(vapply(st$curves, \(cl) length(cl$products) > 0L, TRUE))

    # Values: utility then cost categories (sv); QALYs on entry then cost
    # categories (ev); runs x states, except a value of a tunnel that changes
    # with the time in the state, kept as runs x cycles in the state in
    # `tun[[X]]`.
    fill_static <- function(cells) {
      V <- matrix(0, R, S)
      tun <- vector("list", S)
      td <- list()
      for (cl in cells) {
        if (cl$td) {
          td[[length(td) + 1L]] <- cl
        } else if (in_tunnel(cl, cl$j)) {
          tun[[cl$j]] <- matrix(.pex_eval(cl$expr, t_env[[cl$j]], R * L[cl$j], cl$where,
                                          t_lab[[cl$j]], n_runs = R), R, L[cl$j])
        } else {
          V[, cl$j] <- .pex_eval(cl$expr, env, R, cl$where, label)
        }
      }
      list(V = V, tun = tun, td = td, used = length(cells) > 0L)
    }
    sv <- lapply(st$sv, fill_static)
    ev <- lapply(st$ev, fill_static)
    Vs <- lapply(sv, `[[`, "V")
    Vt <- lapply(sv, `[[`, "tun")
    Ve <- lapply(ev, `[[`, "V")
    sv_used <- vapply(sv, `[[`, logical(1), "used")
    ev_used <- vapply(ev, `[[`, logical(1), "used")
    # Tunnels with a value that changes with the time in the state.
    sd_states <- tunnels[vapply(tunnels, function(X) {
      any(vapply(st$sv, function(l) any(vapply(l, function(cl) cl$j == X && cl$sd, TRUE)), TRUE))
    }, TRUE)]
    value <- function(v, occ, occ_t) {
      x <- rowSums(occ * Vs[[v]])
      for (X in sd_states) {
        if (!is.null(Vt[[v]][[X]])) x <- x + rowSums(occ_t[[X]] * Vt[[v]][[X]])
      }
      x
    }
    # The same for the first run, by state: a tunnel's cycles in the state
    # count for the state.
    value_by_state <- function(v, occ, occ_t) {
      x <- occ[1L, ] * Vs[[v]][1L, ]
      for (X in sd_states) {
        if (!is.null(Vt[[v]][[X]])) x[X] <- x[X] + sum(occ_t[[X]][1L, ] * Vt[[v]][[X]][1L, ])
      }
      x
    }

    if (psm) {
      # The products of the curves built cycle by cycle, 1 at the start.
      last <- lapply(st$curves, \(cl) rep(list(rep(1, R)), length(cl$products)))
      sh <- psm_shares(do.call(cbind, curves_at(0L)), NULL, 0, st$curves)
      m_prev <- sh$m
      C_prev <- sh$C
      A_prev <- sh$A
      limited <- track_limits(matrix(c(0, NA, NA), J, 3L, byrow = TRUE), sh, 0)
      # The time each curve of the first run was first lowered (D225).
      floor_from <- rep(NA_real_, J)
    } else if (is.null(st$start)) {
      m_prev <- matrix(prep$init, R, S, byrow = TRUE)
    } else {
      m_prev <- matrix(0, R, S)
      # The complement is not among the cells, so its column holds 0.
      for (cl in st$start$cells) m_prev[, cl$j] <- .pex_eval(cl$expr, env, R, cl$where, label)
      comp_j <- st$start$comp
      comp <- .pex_row_complement(m_prev, comp_j, list(strategy = st$name, start = TRUE,
                                                       states = prep$states, label = label))
      if (!is.na(comp_j)) m_prev[, comp_j] <- comp
      if (min(m_prev) < 0) m_prev[m_prev < 0] <- 0
    }
    # Values counted once at the start (D98): for each value (QALYs, then the
    # cost categories, then the outcomes counted in their own units), runs x
    # states per person, and in `v0` their totals for the starting shares,
    # undiscounted. They count in the first cycle.
    cat_cols <- 1L + seq_len(n_cat)
    out_cols <- 1L + n_cat + seq_len(n_out)
    v0 <- matrix(0, R, 1L + n_cat + n_out)
    if (st$has_bv) {
      V0 <- lapply(st$bv, function(cells) {
        V <- matrix(0, R, S)
        for (cl in cells) V[, cl$j] <- .pex_eval(cl$expr, env, R, cl$where, label)
        V
      })
      for (v in seq_along(V0)) v0[, v] <- rowSums(m_prev * V0[[v]])
    }
    cat_d <- cat_u <- v0[, cat_cols, drop = FALSE]
    oc_d <- oc_u <- v0[, out_cols, drop = FALSE]
    qaly_d <- qaly_u <- v0[, 1L]
    # An optimal policy's parts (item 146): each cycle's matrix, and the
    # discounted cost and QALYs of the cycle per person starting it in each
    # state, which add up to the run's (the values of a cycle are linear in
    # its starting shares); the values at the start per state, undiscounted.
    if (keep_rewards) {
      rw <- list(P = array(0, c(S, S, N), dimnames = list(prep$states, prep$states, NULL)),
                 cost = matrix(0, N, S, dimnames = list(NULL, prep$states)),
                 qaly = matrix(0, N, S, dimnames = list(NULL, prep$states)),
                 start = m_prev[1L, ], start_cost = numeric(S), start_qaly = numeric(S))
      if (st$has_bv) {
        rw$start_qaly <- V0[[1L]][1L, ]
        for (c in seq_len(n_cat)) rw$start_cost <- rw$start_cost + V0[[c + 1L]][1L, ] * cat_w[c]
      }
    }
    ly_d <- ly_u <- numeric(R)
    if (budget_years > 0L) {
      cat_y <- array(0, c(R, budget_years, n_cat))
      cat_y[, 1L, ] <- v0[, cat_cols]
    }
    # Tunnel occupancy: runs x cycles in the state; everyone starts in the
    # first cycle in their state.
    tun <- list()
    for (X in tunnels) {
      tun[[X]] <- matrix(0, R, L[X])
      tun[[X]][, 1L] <- m_prev[, X]
    }
    if (keep_trace) {
      tr_s <- out$traces[[s]]
      tr_s[, 1L, ] <- m_prev
    }
    if (keep_matrices) {
      mats <- array(0, c(S, S, N), dimnames = list(from = prep$states, to = prep$states,
                                                   cycle = NULL))
    }
    if (keep_cycles) {
      trace <- matrix(0, N + 1L, S, dimnames = list(NULL, prep$states))
      trace[1L, ] <- m_prev[1L, ]
      cyc <- matrix(0, N, 6L)
      cyc_cat <- cyc_cat_d <- matrix(0, N, n_cat)
      # Life years, QALYs and costs of each state: discounted, then
      # undiscounted; the values at the start count for the starting states.
      by_state <- matrix(0, S, 6L)
      if (st$has_bv) {
        by_state[, c(2L, 5L)] <- m_prev[1L, ] * V0[[1L]][1L, ]
        c0_s <- numeric(S)
        for (c in seq_len(n_cat)) c0_s <- c0_s + m_prev[1L, ] * V0[[c + 1L]][1L, ] * cat_w[c]
        by_state[, c(3L, 6L)] <- c0_s
      }
      util_max <- rep(-Inf, S)
      util_min <- rep(Inf, S)
      cost_min <- rep(Inf, S)
      cost_max <- rep(-Inf, S)
      dead_out <- rep(0, S)
    }

    if (floored) H_prev <- gp_cum(0)
    if (normed) U_prev <- u_cum(0)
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
        assign("time", time_at(cyc_vec), envir = env)
        if (varying) assign("cycle_length", hs[cyc_vec], envir = env)
        for (k in calc_block) {
          assign(prep$calc_names[k],
                 .pex_eval(prep$calc_expr[[k]], env, n_blk, prep$calc_where[k],
                           blk_label, n_runs = R),
                 envir = env)
        }
        b_env <- b_lab <- list()
        for (X in tunnels[st$state_td[tunnels]]) {
          b_lab[[X]] <- tunnel_label(X, tb)
          b_env[[X]] <- tunnel_env(env, X, n_blk, b_lab[[X]], sd_all)
        }
        # Per cell, a matrix of runs x cycles of the block, or in a tunnel of
        # (runs x cycles of the block) x cycles in the state.
        block_of <- function(cl, X, tunnel) {
          if (tunnel) {
            matrix(.pex_eval(cl$expr, b_env[[X]], n_blk * L[X], cl$where, b_lab[[X]],
                             n_runs = R), n_blk, L[X])
          } else {
            matrix(.pex_eval(cl$expr, env, n_blk, cl$where, blk_label, n_runs = R), R, nb)
          }
        }
        tr_blk <- lapply(td_cells, function(cl) block_of(cl, cl$i, L[cl$i] > 1L))
        sv_blk <- lapply(sv, function(x) lapply(x$td, function(cl) {
          block_of(cl, cl$j, in_tunnel(cl, cl$j))
        }))
        ev_blk <- lapply(ev, function(x) lapply(x$td, function(cl) block_of(cl, cl$j, FALSE)))
      }

      if (psm) {
        built <- NULL
        if (built_curves) {
          built <- built_block(tb, last)
          last <- lapply(built, \(x) lapply(x, \(surv) surv[, nb]))
        }
        cv_blk <- curves_at(tb, built)
      }

      for (ti in seq_len(nb)) {
        t <- tb[ti]
        h_t <- h_at(t)
        if (varying) {
          cat_ht <- ifelse(prep$cat_year, h_t, 1)
          out_ht <- ifelse(prep$out_year, h_t, 1)
        } else {
          cat_ht <- cat_h
          out_ht <- prep$out_h
        }
        if (floored) {
          H_now <- gp_cum(t)
          g <- ifelse(is.infinite(H_prev), 1, -expm1(H_prev - H_now))
          H_prev <- H_now
        }
        if (normed) {
          U_now <- u_cum(t)
          u_fac <- u_factor(U_prev, U_now, t, h_t)
          U_prev <- U_now
        }
        if (st$any_td) {
          rows_t <- (ti - 1L) * R + seq_len(R)
          if (rates) {
            for (q in seq_along(td_cells)) {
              Qrow[[td_cells[[q]]$i]][, td_cells[[q]]$j] <- tr_blk[[q]][, ti]
            }
            for (i in which(st$row_td)) {
              .pex_row_rates(Qrow[[i]], row_ctx(i, paste("at cycle", t)))
              if (min(Qrow[[i]]) < 0) Qrow[[i]][Qrow[[i]] < 0] <- 0
            }
            if (any(st$row_td) && !floored) Prow <- rates_expm(Qrow, h_t)
          } else {
            for (q in seq_along(td_cells)) {
              cl <- td_cells[[q]]
              Prow[[cl$i]][, cl$j] <- if (L[cl$i] > 1L) tr_blk[[q]][rows_t, ] else tr_blk[[q]][, ti]
            }
            for (i in which(st$row_td)) {
              # The complement column holds the last cycle's complement.
              comp_j <- st$comp_col[i]
              if (!is.na(comp_j)) Prow[[i]][, comp_j] <- 0
              comp <- .pex_row_complement(Prow[[i]], comp_j, row_ctx(i, paste("at cycle", t)))
              if (!is.na(comp_j)) Prow[[i]][, comp_j] <- comp
              if (min(Prow[[i]]) < 0) Prow[[i]][Prow[[i]] < 0] <- 0
              if (L[i] > 1L) t_row[[i]] <- split_row(i)
            }
          }
          for (v in seq_along(sv)) {
            for (q in seq_along(sv[[v]]$td)) {
              cl <- sv[[v]]$td[[q]]
              if (in_tunnel(cl, cl$j)) {
                Vt[[v]][[cl$j]] <- sv_blk[[v]][[q]][rows_t, , drop = FALSE]
              } else {
                Vs[[v]][, cl$j] <- sv_blk[[v]][[q]][, ti]
              }
            }
          }
          for (v in seq_along(ev)) {
            for (q in seq_along(ev[[v]]$td)) {
              Ve[[v]][, ev[[v]]$td[[q]]$j] <- ev_blk[[v]][[q]][, ti]
            }
          }
        }

        # Rates over a cycle whose length changes (item 137): the
        # probabilities again when the length differs from the last cycle's.
        if (rates && varying && !floored && !any(st$row_td) && !identical(h_t, last_h)) {
          Prow <- rates_expm(Qrow, h_t)
          last_h <- h_t
        }
        # The cycle's transitions (Pt, and Tt of the tunnels), with the
        # general population's risk of death as the lowest (D225).
        if (!psm) {
          Pt <- Prow
          Tt <- t_row
          if (exact) Jt <- Jrow
          if (floored && rates) {
            Qt <- Qrow
            mu <- -log1p(-pmin(g, 1 - 1e-12)) / h_t
            for (i in alive) Qt[[i]] <- raise_death(Qrow[[i]], mu, rates = TRUE)
            Pt <- rates_expm(Qt, h_t)
            if (exact) Jt <- Jrow
          } else if (floored) {
            for (i in alive) {
              Pt[[i]] <- raise_death(Prow[[i]], rep(g, L[i]))
              if (L[i] > 1L) {
                Tt[[i]] <- list(first = Pt[[i]][seq_len(R), , drop = FALSE],
                                cols = lapply(seq_len(S), \(j) Pt[[i]][, j]))
              }
            }
          }
        }
        if (psm) {
          sh <- psm_shares(do.call(cbind, lapply(cv_blk, function(x) x[, ti])), C_prev,
                           bound_at(t), st$curves, A_prev, if (floored) g)
          m_new <- sh$m
          C_prev <- sh$C
          A_prev <- sh$A
          if (keep_cycles) {
            limited <- track_limits(limited, sh, bound_at(t))
            if (floored) {
              now <- is.na(floor_from) & sh$A[1L, ] < sh$C[1L, ] - .pex_tol_cell
              floor_from[now] <- time_at(t)
            }
          }
        } else if (length(tunnels) == 0L) {
          m_new <- m_prev[, 1L] * Pt[[1L]]
          if (S > 1L) for (i in 2:S) m_new <- m_new + m_prev[, i] * Pt[[i]]
          flow <- m_new
        } else {
          # flow: people arriving in each state (in an ordinary state, also
          # those who stay). In a tunnel, those who stay move on by one cycle
          # in the state, and stay in its last cycle; a column of its
          # transitions that does not change with the time in the state
          # applies to everyone in the state (m_prev). Sums over the cycles in a
          # tunnel are rowSums(), not matrix products, which are faster: an
          # optimised BLAS such as OpenBLAS rounds a run's sum differently with
          # more runs in the matrix, so a run's results would change with the
          # runs computed alongside it (chunks of runs, above).
          flow <- matrix(0, R, S)
          for (i in plain) flow <- flow + m_prev[, i] * Pt[[i]]
          stay <- list()
          for (X in tunnels) {
            M <- tun[[X]]
            tr_x <- Tt[[X]]
            for (j in st$targets[[X]]) {
              pj <- tr_x$cols[[j]]
              flow[, j] <- flow[, j] +
                if (is.null(pj)) m_prev[, X] * tr_x$first[, j] else rowSums(M * pj)
            }
            pj <- tr_x$cols[[X]]
            stay[[X]] <- M * if (is.null(pj)) tr_x$first[, X] else pj
          }
          m_new <- flow
          tun_prev <- tun
          for (X in tunnels) {
            lx <- L[X]
            new <- stay[[X]][, c(1L, seq_len(lx - 1L)), drop = FALSE]
            new[, 1L] <- flow[, X]
            new[, lx] <- new[, lx] + stay[[X]][, lx]
            tun[[X]] <- new
            m_new[, X] <- flow[, X] + rowSums(stay[[X]])
          }
        }
        # The cycle's matrix (item 128): a row of an ordinary state is its
        # transitions; a row of a tunnel is the share of the people in it
        # who go to each state, over its cycles in the state, so that the
        # trace at the end of the cycle is the trace at its start times the
        # matrix. A tunnel no one is in shows its first cycle's transitions.
        if (keep_matrices) {
          for (i in plain) mats[i, , t] <- Pt[[i]][1L, ]
          for (X in tunnels) {
            if (!(m_prev[1L, X] > 0)) {
              mats[X, , t] <- Pt[[X]][1L, ]
              next
            }
            tr_x <- Tt[[X]]
            row <- numeric(S)
            for (j in st$targets[[X]]) {
              pj <- tr_x$cols[[j]]
              row[j] <- if (is.null(pj)) tr_x$first[1L, j] else
                sum(tun_prev[[X]][1L, ] * pj) / m_prev[1L, X]
            }
            row[X] <- sum(stay[[X]][1L, ]) / m_prev[1L, X]
            mats[X, , t] <- row
          }
        }
        occ <- occupancy(m_prev, m_new, t)
        occ_t <- list()
        for (X in sd_states) occ_t[[X]] <- occupancy(tun_prev[[X]], tun[[X]], t)
        dfc <- if (is.matrix(df_c)) df_c[, t] else df_c[t]
        dfe <- if (is.matrix(df_e)) df_e[, t] else df_e[t]
        if (keep_rewards) {
          # One person in each state at the cycle's start, a row each.
          Pm <- do.call(rbind, lapply(Pt, \(p) p[1L, ]))
          occ_b <- if (exact) do.call(rbind, lapply(Jt, \(j) j[1L, ])) else
            occupancy(diag(S), Pm, t)
          per_state <- function(V) matrix(V[1L, ], S, S, byrow = TRUE)
          q_b <- if (sv_used[1L]) rowSums(occ_b * per_state(Vs[[1L]])) * h_t else numeric(S)
          if (normed) q_b <- q_b * u_fac[1L]
          inflow_b <- Pm - diag(diag(Pm), S)
          if (st$has_entry && ev_used[1L]) q_b <- q_b + rowSums(inflow_b * per_state(Ve[[1L]]))
          c_b <- numeric(S)
          for (c in seq_len(n_cat)) {
            ct <- if (sv_used[c + 1L]) rowSums(occ_b * per_state(Vs[[c + 1L]])) * cat_ht[c] else 0
            if (st$has_entry && ev_used[c + 1L]) {
              ct <- ct + rowSums(inflow_b * per_state(Ve[[c + 1L]]))
            }
            c_b <- c_b + ct * cat_w[c]
          }
          rw$P[, , t] <- Pm
          rw$cost[t, ] <- c_b * dfc[1L]
          rw$qaly[t, ] <- q_b * dfe[1L]
        }

        q_t <- if (sv_used[1L]) value(1L, occ, occ_t) * h_t else numeric(R)
        if (normed) q_t <- q_t * u_fac
        l_t <- if (length(alive)) rowSums(occ[, alive, drop = FALSE]) * h_t else numeric(R)
        if (st$has_entry) {
          if (psm) {
            # Arrivals: the new deaths (values on entry are only for death).
            inflow <- matrix(0, R, S)
            inflow[, dead_state] <- m_new[, dead_state] - m_prev[, dead_state]
          } else {
            # Arrivals: in an ordinary state, everyone in it but those who stayed.
            pdiag <- matrix(0, R, S)
            for (j in plain) pdiag[, j] <- Pt[[j]][, j]
            inflow <- flow - m_prev * pdiag
          }
          if (ev_used[1L]) q_t <- q_t + rowSums(inflow * Ve[[1L]])
        }
        c_tot <- numeric(R)
        for (c in seq_len(n_cat)) {
          c_t <- if (sv_used[c + 1L]) value(c + 1L, occ, occ_t) * cat_ht[c] else numeric(R)
          if (st$has_entry && ev_used[c + 1L]) c_t <- c_t + rowSums(inflow * Ve[[c + 1L]])
          cat_u[, c] <- cat_u[, c] + c_t
          cat_d[, c] <- cat_d[, c] + c_t * dfc
          c_tot <- c_tot + c_t * cat_w[c]
          if (keep_cycles) {
            cyc_cat[t, c] <- c_t[1L]
            cyc_cat_d[t, c] <- c_t[1L] * dfc[1L]
          }
          if (budget_years > 0L) {
            for (y in years_of[[t]]) cat_y[, y, c] <- cat_y[, y, c] + year_share[y, t] * c_t
          }
        }
        # Outcomes counted in their own units (D255), as costs are, but
        # discounted at the effects' rate or not at all.
        for (o in seq_len(n_out)) {
          v <- 1L + n_cat + o
          o_t <- if (sv_used[v]) value(v, occ, occ_t) * out_ht[o] else numeric(R)
          if (st$has_entry && ev_used[v]) o_t <- o_t + rowSums(inflow * Ve[[v]])
          oc_u[, o] <- oc_u[, o] + o_t
          oc_d[, o] <- oc_d[, o] + if (prep$out_disc[o]) o_t * dfe else o_t
        }
        qaly_u <- qaly_u + q_t
        qaly_d <- qaly_d + q_t * dfe
        ly_u <- ly_u + l_t
        ly_d <- ly_d + l_t * dfe

        if (keep_cycles) {
          trace[t + 1L, ] <- m_new[1L, ]
          cyc[t, ] <- c(c_tot, q_t, l_t, c_tot * dfc, q_t * dfe, l_t * dfe)
          # The same values by state; values on entry count for the state entered.
          l_s <- occ[1L, ] * h_t * !prep$dead
          q_s <- value_by_state(1L, occ, occ_t) * h_t
          if (normed) q_s <- q_s * u_fac[1L]
          c_s <- 0
          for (c in seq_len(n_cat)) {
            c_s <- c_s + value_by_state(c + 1L, occ, occ_t) * cat_ht[c] * cat_w[c]
          }
          if (st$has_entry) {
            q_s <- q_s + inflow[1L, ] * Ve[[1L]][1L, ]
            for (c in seq_len(n_cat)) c_s <- c_s + inflow[1L, ] * Ve[[c + 1L]][1L, ] * cat_w[c]
          }
          by_state <- by_state + cbind(l_s * dfe, q_s * dfe, c_s * dfc, l_s, q_s, c_s)
          util_max <- pmax(util_max, Vs[[1L]][1L, ])
          util_min <- pmin(util_min, Vs[[1L]][1L, ])
          for (X in sd_states) {
            util_max[X] <- max(util_max[X], Vt[[1L]][[X]])
            util_min[X] <- min(util_min[X], Vt[[1L]][[X]])
          }
          for (c in seq_len(n_cat)) {
            cost_min <- pmin(cost_min, Vs[[c + 1L]][1L, ])
            cost_max <- pmax(cost_max, Vs[[c + 1L]][1L, ])
            for (X in sd_states) {
              cost_min[X] <- min(cost_min[X], Vt[[c + 1L]][[X]])
              cost_max[X] <- max(cost_max[X], Vt[[c + 1L]][[X]])
            }
          }
          if (!psm) {
            for (j in which(prep$dead)) dead_out[j] <- max(dead_out[j], 1 - Pt[[j]][, j])
          }
        }
        if (keep_trace) tr_s[, t + 1L, ] <- m_new
        m_prev <- m_new
      }
    }

    out$cost[, s] <- drop(cat_d %*% cat_w)
    out$cost_undisc[, s] <- drop(cat_u %*% cat_w)
    out$qaly[, s] <- qaly_d
    out$qaly_undisc[, s] <- qaly_u
    out$ly[, s] <- ly_d
    out$ly_undisc[, s] <- ly_u
    out$cat_disc[, , s] <- cat_d
    out$cat_undisc[, , s] <- cat_u
    out$oc_disc[, , s] <- oc_d
    out$oc_undisc[, , s] <- oc_u
    if (budget_years > 0L) out$cat_years[, , s, ] <- cat_y
    if (keep_trace) out$traces[[s]] <- tr_s
    if (keep_rewards) out$rewards[[st$name]] <- rw
    if (keep_cycles) {
      nm <- st$name
      # The values at the start count in the first cycle, undiscounted.
      c0 <- sum(v0[1L, cat_cols] * cat_w)
      cyc[1L, ] <- cyc[1L, ] + c(c0, v0[1L, 1L], 0, c0, v0[1L, 1L], 0)
      cyc_cat[1L, ] <- cyc_cat[1L, ] + v0[1L, cat_cols]
      cyc_cat_d[1L, ] <- cyc_cat_d[1L, ] + v0[1L, cat_cols]
      out$start_values[[nm]] <- v0[1L, c(1L, cat_cols)]
      out$trace[[nm]] <- trace
      if (keep_matrices) out$matrices[[nm]] <- mats
      if (psm) out$medians[[nm]] <- psm_medians(trace)
      out$by_state[[nm]] <- by_state
      out$cycles[[nm]] <- data.frame(
        cycle = seq_len(N), time = time_at(seq_len(N)),
        df_cost = if (is.matrix(df_c)) df_c[1L, ] else df_c,
        df_effect = if (is.matrix(df_e)) df_e[1L, ] else df_e,
        cost = cyc[, 1L], qaly = cyc[, 2L], ly = cyc[, 3L],
        cost_disc = cyc[, 4L], qaly_disc = cyc[, 5L], ly_disc = cyc[, 6L]
      )
      out$cycles_by_category[[nm]] <- cyc_cat
      out$cycles_by_category_disc[[nm]] <- cyc_cat_d
      limited_curves <- if (psm) {
        q <- which(limited[, 1L] > .pex_tol_cell)
        data.frame(state = alive_states[q], by = alive_states[limited[q, 3L]],
                   excess = limited[q, 1L], time = limited[q, 2L])
      }
      out$diag[[nm]] <- list(util_max = util_max, util_min = util_min,
                             cost_min = cost_min, cost_max = cost_max,
                             dead_out = dead_out, limited = limited_curves)
    }
  }
  out
}

.pex_make_results <- function(model, out, checks) {
  if (model$type == "des") return(.pex_des_results(model, out, checks))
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
  # Outcomes counted in their own units (D255): each strategy's total as the
  # outcome counts it (discounted at the effects' rate when its `discount` is
  # TRUE) and without discounting; NULL when the model counts none.
  no <- model$natural_outcomes
  natural_outcomes <- if (nrow(no) > 0L) {
    undisc <- as.vector(out$oc_undisc[1L, , , drop = FALSE])
    data.frame(strategy = rep(strategies, each = nrow(no)), outcome = rep(no$name, K),
               value = ifelse(rep(no$discount, K), as.vector(out$oc_disc[1L, , , drop = FALSE]),
                              undisc),
               value_undisc = undisc, stringsAsFactors = FALSE)
  }
  # A decision tree has no cycles or states, but paths (D119).
  if (model$type == "decision_tree") {
    paths <- do.call(rbind, unname(out$paths[strategies]))
    rownames(paths) <- NULL
    return(structure(list(model = model, summary = summary,
                          costs_by_category = costs_by_category,
                          natural_outcomes = natural_outcomes, paths = paths,
                          checks = checks[checks$severity == "warning", , drop = FALSE]),
                     class = "pex_results"))
  }
  # Each strategy's cost per cycle by category, category after category
  # (no rows without categories).
  cycles_by_category <- do.call(rbind, lapply(strategies, function(nm) {
    m <- out$cycles_by_category[[nm]]
    cy <- out$cycles[[nm]]
    data.frame(strategy = rep(nm, length(m)), category = rep(cats, each = nrow(m)),
               cycle = rep(cy$cycle, length(cats)), time = rep(cy$time, length(cats)),
               cost = as.vector(m), cost_disc = as.vector(out$cycles_by_category_disc[[nm]]),
               stringsAsFactors = FALSE)
  }))
  # The values counted once at the start of each strategy (D98): its cost
  # categories, then QALYs.
  start_values <- data.frame(
    strategy = rep(strategies, each = length(cats) + 1L),
    value = rep(c(cats, "qaly"), K),
    amount = unlist(lapply(strategies, function(nm) {
      v <- out$start_values[[nm]]
      unname(c(v[-1L], v[1L]))
    })),
    stringsAsFactors = FALSE
  )
  states <- model$states$name
  # Unnamed: do.call() makes names symbols, which a session whose encoding has
  # no accents writes with a warning for each run.
  bs <- do.call(rbind, unname(out$by_state[strategies]))
  by_state <- data.frame(strategy = rep(strategies, each = length(states)),
                         state = rep(states, K), ly = bs[, 1L], qaly = bs[, 2L],
                         cost = bs[, 3L], ly_undisc = bs[, 4L], qaly_undisc = bs[, 5L],
                         cost_undisc = bs[, 6L], stringsAsFactors = FALSE)
  structure(list(model = model, summary = summary,
                 costs_by_category = costs_by_category,
                 natural_outcomes = natural_outcomes, by_state = by_state,
                 trace = out$trace, cycles = out$cycles,
                 cycles_by_category = cycles_by_category, start_values = start_values,
                 medians = out$medians,
                 checks = checks[checks$severity == "warning", , drop = FALSE]),
            class = "pex_results")
}

#' Run the base case of a PExEasy model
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
#'   * `by_state`: discounted and undiscounted life years, QALYs and costs by
#'     strategy and state (see [pex_by_state()]).
#'   * `trace`: per strategy, a matrix with the proportion of the cohort in
#'     each state at the start (row 1) and at the end of each cycle (row
#'     `t + 1` for cycle `t`).
#'   * `cycles`: per strategy, the undiscounted and discounted cost, QALYs
#'     and life years of each cycle, with the discount factors. Cycle 1 also
#'     holds the values counted at the start (`start_values`), undiscounted
#'     in both, so that the cycles add up to `summary`.
#'   * `cycles_by_category`: the undiscounted (`cost`) and discounted
#'     (`cost_disc`) cost of each strategy, cost category and cycle, with the
#'     cycle's start `time` in years. Cycle 1 also holds the costs counted at
#'     the start, undiscounted in both.
#'   * `start_values`: the costs (by category) and QALYs of each strategy
#'     counted once at the start (see the `start_values` argument of
#'     [pex_model()]), with `strategy`, `value` (a cost category or
#'     `"qaly"`) and `amount`; 0 when the model has none. Included in the
#'     other results.
#'   * `checks`: warnings from [pex_validate()].
#'
#'   For a patient-level simulation (`type = "des"`), `by_state` and `trace`
#'   are `NULL`, and the list also holds `outcomes` (the total of each
#'   outcome), `mc_se` (Monte Carlo standard errors), `events` (how often
#'   each event happens), `patients` (the results of each patient) and
#'   `survival` (the share of patients whose simulation has not ended, at
#'   time 0 and at each time a simulation ends). Its `cycles` and
#'   `cycles_by_category` hold the mean results of each year, without the
#'   discount factors: year `k` runs from time `k - 1` up to `k`, so a value
#'   counted at an event at exactly time `k` falls in year `k + 1`. The years
#'   add up to `summary`.
#'
#'   For a decision tree (`type = "decision_tree"`), whose values are not
#'   discounted (the undiscounted results are the same), `by_state`,
#'   `trace`, `cycles`, `cycles_by_category` and `start_values` are `NULL`,
#'   and the list also holds `paths`: a row for each strategy and end node,
#'   in the order of a walk of the tree that takes each node's children in
#'   the order of `nodes`, with `strategy`, `node` (the end node), `path` (the
#'   nodes after the first one, joined by `" > "`; the first node's name in a
#'   tree of one node), `probability` (of taking the path) and the `cost`,
#'   `qaly` and `ly` of a person who takes it (the sums of the values of the
#'   nodes on it, the first node's included). A strategy's probabilities add
#'   up to 1, and the sums of probability times value are its results.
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
  model <- .pex_read_model(model, "pex_run", analysis = TRUE)
  chk <- .pex_check_and_run(model)
  .pex_stop_on_errors(chk$checks)
  .pex_make_results(model, chk$out, chk$checks)
}

#' @export
print.pex_results <- function(x, ...) {
  cat("PExEasy base case:", x$model$name, "\n\n")
  s <- x$summary
  out <- data.frame(Strategy = s$strategy,
                    Cost = .pex_fmt_cost(s$cost), QALYs = .pex_fmt_small(s$qaly),
                    `Life years` = .pex_fmt_small(s$ly), check.names = FALSE)
  print(out, row.names = FALSE, right = FALSE)
  if (identical(x$model$type, "des")) {
    cat("\nMeans over ", format(x$model$settings$patients, big.mark = ","),
        " simulated patients in each strategy.\n", sep = "")
  }
  if (nrow(x$checks) > 0L) {
    cat("\n", nrow(x$checks), " warning(s); see $checks.\n", sep = "")
  }
  cat("\nUse summary() for incremental results",
      if (identical(x$model$type, "des")) " and Monte Carlo errors", ".\n", sep = "")
  invisible(x)
}

.pex_fmt <- function(x, digits) {
  # A value that rounds to zero shows as 0, not as -0.000.
  x[!is.na(x) & round(x, digits) == 0] <- 0
  ifelse(is.na(x), "-", formatC(x, format = "f", digits = digits, big.mark = ","))
}

# The decimals for a set of values that are not money, such as a column of
# QALYs: `digits`, or more when its smallest value needs them to show two
# significant digits, so that small values that differ do not look the same (a
# decision tree's QALYs per attack are 0.0011 and 0.0006, D120). Values below a
# hundredth of the largest, or below 1e-9 (rounding errors), do not count: they
# show as they would beside the others, rather than give the set 6 decimals.
.pex_small_digits <- function(x, digits = 3) {
  a <- abs(x[is.finite(x)])
  a <- a[a >= max(1e-9, a / 100)]
  if (length(a) == 0L) return(digits)
  max(digits, 1 - floor(log10(min(a))))
}

.pex_fmt_small <- function(x, digits = 3) .pex_fmt(x, .pex_small_digits(x, digits))

# The decimals of a set of costs: whole units, or cents when its largest cost
# is below 100, such as a decision tree's costs per attack, 22.06 and 4.71,
# which whole units show as 22 and 5 beside an ICER from the exact values
# (D120). A set of zeros keeps whole units.
.pex_cost_digits <- function(x) {
  a <- abs(x[is.finite(x)])
  if (length(a) && max(a) > 0 && max(a) < 100) 2 else 0
}

.pex_fmt_cost <- function(x) .pex_fmt(x, .pex_cost_digits(x))

# A column whose rows hold different outcomes: each row with its `digits`, and
# the rows of each `set` (NA for none, as for costs) with the decimals of
# .pex_small_digits() for their values together.
.pex_fmt_rows <- function(x, digits, set) {
  for (s in unique(set[!is.na(set)])) {
    k <- which(set == s)
    digits[k] <- .pex_small_digits(x[k], max(digits[k]))
  }
  vapply(seq_along(x), \(k) .pex_fmt(x[k], digits[[k]]), "")
}

# Means with their 95% intervals, "mean (lower to upper)"; with `small`, all
# three take the decimals of .pex_small_digits() for their values together, and
# with `cost` those of .pex_cost_digits().
.pex_fmt_interval <- function(m, lo, hi, digits, small = FALSE, cost = FALSE) {
  if (small) digits <- .pex_small_digits(c(m, lo, hi), digits)
  if (cost) digits <- .pex_cost_digits(c(m, lo, hi))
  paste0(.pex_fmt(m, digits), " (", .pex_fmt(lo, digits), " to ", .pex_fmt(hi, digits), ")")
}
