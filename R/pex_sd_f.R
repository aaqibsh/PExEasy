# System dynamics (item 145, its parts outside transmission models): stocks,
# flows and the variables between them, solved in continuous time, with
# delays, smoothing, lookups and stocks stratified by named dimensions, their
# costs and effects compared between strategies, and their PSA.

#' System dynamics models
#'
#' Builds a stock-and-flow model: stocks (such as people on a waiting list or
#' living with a disease) that flows fill and empty at rates per year, with
#' the variables between them, solved by [pex_sd_run()] in continuous time.
#' Feedback loops pass through stocks. Each table is a data frame (or a list of
#' columns):
#'
#' - `stocks`: `name`, `initial` (a formula of the value at time 0) and
#'   optionally `dims` (dimensions, separated by commas) and `description`.
#' - `flows`: `name`, `from` and `to` (stocks; blank for outside the model),
#'   `rate` (a formula of the amount per year) and optionally `dims`.
#' - `variables`: `name`, `formula` and optionally `dims`: values computed from
#'   the others at each time.
#' - `parameters`: `name`, `value` and optionally `at` (the dimension levels it
#'   holds for, as `"sex = female, age = old"`; blank or `*` for all), `dist`
#'   (`"normal"`, `"gamma"`, `"beta"` or `"lognormal"`) and `se` for the PSA, and
#'   `description`. A parameter with rows for different levels has the
#'   dimensions those rows name.
#' - `tables`: lookups, as PExEasy's tables: `name`, `x`, `y`, read by
#'   `lookup(name, x)` (steps) or `lookup_linear(name, x)` (straight lines).
#' - `dimensions`: `name` and `levels` (separated by commas), such as sex or
#'   age group; a stock, flow or variable with dimensions is a value for each
#'   combination of their levels, and a formula reads a value of fewer
#'   dimensions as the same for each of the others.
#' - `outcomes`: `name`, `kind` (`"cost"` or `"effect"`) and `rate` (a formula
#'   per year, such as a cost per person times a stock), integrated over the
#'   horizon and discounted continuously; a rate that reads stratified values
#'   is summed over their dimensions. An outcome named `cost` or `effect` must
#'   be the only one of its kind, as [pex_sd_run()]'s summary gives each
#'   kind's total under those names, and the names of the summary's other
#'   columns (`strategy`, `nmb`, the comparison's, and names ending in
#'   `_undisc`) are refused.
#' - `strategies`: `strategy`, `parameter`, `value`: each strategy's values of
#'   some parameters, the others at their base values.
#'
#' Formulas use the formula functions of other PExEasy models, `time` (years
#' since the start), `total(x)` (the sum of a stratified value) and the system
#' dynamics functions `step(height, start)`, `ramp(slope, start, end)`,
#' `pulse(amount, start, width)` (the amount spread over the width),
#' `delay1(input, time)` and `delay3(input, time)` (first- and third-order
#' exponential delays of a flow), and `smooth(input, time)` and
#' `smooth3(input, time)` (first- and third-order exponential smoothing). A
#' delay or smooth is a stock of its own, which starts at its input's first
#' value.
#'
#' @param stocks,flows,variables,parameters,tables,dimensions,outcomes,strategies
#'   Tables: see Details.
#' @param horizon The years to simulate.
#' @param dt The time step in years.
#' @param method `"rk4"` (Runge-Kutta of order 4, the default) or `"euler"`.
#' @param discount The yearly discount rate of the outcomes.
#' @param name The model's name.
#'
#' @return An object of class `pex_sd_model`.
#' @seealso [pex_sd_run()], [pex_sd_psa()], [pex_sd_example()]
#' @examples
#' m <- pex_sd_example("waiting_list")
#' r <- pex_sd_run(m)
#' r$summary
#' @export
pex_sd_model <- function(stocks, flows = NULL, variables = NULL, parameters = NULL,
                         tables = NULL, dimensions = NULL, outcomes = NULL, strategies = NULL,
                         horizon = 10, dt = 0.125, method = c("rk4", "euler"), discount = 0.035,
                         name = "System dynamics model") {
  fn <- "pex_sd_model"
  method <- match.arg(method)
  fail <- function(...) stop(fn, "(): ", ..., call. = FALSE)
  st <- .pex_net_frame(stocks, "stocks", fn, list(name = "", initial = "", dims = "",
                                                  description = ""))
  fl <- .pex_net_frame(flows, "flows", fn, list(name = "", from = "", to = "", rate = "",
                                                dims = ""))
  va <- .pex_net_frame(variables, "variables", fn, list(name = "", formula = "", dims = ""))
  pa <- .pex_net_frame(parameters, "parameters", fn,
                       list(name = "", value = NA_real_, at = "", dist = "", se = NA_real_,
                            description = ""))
  tb <- .pex_net_frame(tables, "tables", fn, list(name = "", x = NA_real_, y = NA_real_))
  dm <- .pex_net_frame(dimensions, "dimensions", fn, list(name = "", levels = ""))
  oc <- .pex_net_frame(outcomes, "outcomes", fn, list(name = "", kind = "", rate = ""))
  sg <- .pex_net_frame(strategies, "strategies", fn, list(strategy = "", parameter = "",
                                                          value = NA_real_))
  if (nrow(st) == 0L) fail("the model needs a stock.")
  for (v in list(horizon, dt, discount)) {
    if (!(is.numeric(v) && length(v) == 1L && is.finite(v) && v >= 0)) {
      fail("'horizon', 'dt' and 'discount' must be numbers of 0 or more.")
    }
  }
  if (dt <= 0 || horizon <= 0 || horizon / dt > 1e6) {
    fail("'horizon' and 'dt' must be above 0, with at most a million steps.")
  }
  levels <- stats::setNames(lapply(dm$levels, .pex_net_split), dm$name)
  if (any(lengths(levels) < 1L) || anyDuplicated(dm$name)) {
    fail("each dimension needs a name of its own and its levels, separated by commas.")
  }
  names_all <- c(st$name, fl$name, va$name, unique(pa$name), unique(tb$name), oc$name)
  ok <- grepl("^[A-Za-z][A-Za-z0-9_.]*$", names_all) & !names_all %in% c("time", "total",
                                                                          .pex_sd_funs)
  if (!all(ok)) fail("names must start with a letter and hold letters, digits, _ or .; ",
                     .pex_q(names_all[!ok][1L]), " cannot be used.")
  dup <- duplicated(c(st$name, fl$name, va$name, unique(pa$name), unique(tb$name), oc$name))
  if (any(dup)) fail(.pex_q(names_all[dup][1L]), " is named twice.")
  dims_of <- function(text, what) {
    d <- .pex_net_split(text)
    bad <- setdiff(d, dm$name)
    if (length(bad)) fail(what, ": ", .pex_q(bad[1L]), " is not a dimension.")
    d
  }
  dims <- list()
  for (k in seq_len(nrow(st))) dims[[st$name[k]]] <- dims_of(st$dims[k], st$name[k])
  for (k in seq_len(nrow(fl))) dims[[fl$name[k]]] <- dims_of(fl$dims[k], fl$name[k])
  for (k in seq_len(nrow(va))) dims[[va$name[k]]] <- dims_of(va$dims[k], va$name[k])
  for (k in seq_len(nrow(oc))) dims[[oc$name[k]]] <- character(0)
  # Parameters: a value for each combination of the levels of the dimensions
  # their rows name.
  par_values <- list()
  for (p in unique(pa$name)) {
    rows <- pa[pa$name == p, , drop = FALSE]
    if (any(!is.finite(rows$value))) fail("parameter ", .pex_q(p), " needs a number.")
    conf <- lapply(rows$at, \(a) .pex_net_config(a, dm$name, levels, fn,
                                                 paste0("parameter ", .pex_q(p))))
    pd <- unique(unlist(lapply(conf, names)))
    pd <- dm$name[dm$name %in% pd]
    dims[[p]] <- pd
    grid <- .pex_sd_grid(pd, levels)
    val <- rep(NA_real_, nrow(grid))
    spec <- lengths(conf)
    for (j in seq_len(nrow(grid))) {
      here <- stats::setNames(vapply(pd, \(d) grid[[d]][j], ""), pd)
      hit <- which(vapply(conf, \(cf) all(here[names(cf)] == cf), logical(1)))
      if (length(hit) == 0L) fail("parameter ", .pex_q(p), " has no value for ",
                                  .pex_net_text(here), ".")
      best <- hit[spec[hit] == max(spec[hit])]
      if (length(best) > 1L) fail("parameter ", .pex_q(p), " has two values for ",
                                  .pex_net_text(here), ".")
      val[j] <- rows$value[best]
    }
    par_values[[p]] <- val
  }
  bad <- setdiff(c(fl$from[nzchar(fl$from)], fl$to[nzchar(fl$to)]), st$name)
  if (length(bad)) fail("flow from or to ", .pex_q(bad[1L]), ", which is not a stock.")
  for (k in seq_len(nrow(fl))) {
    for (s in c(fl$from[k], fl$to[k])) {
      if (nzchar(s) && !identical(dims[[s]], dims[[fl$name[k]]])) {
        fail("flow ", .pex_q(fl$name[k]), " has other dimensions than stock ", .pex_q(s), ".")
      }
    }
  }
  if (any(!oc$kind %in% c("cost", "effect"))) fail("an outcome's kind is cost or effect.")
  # pex_sd_run()'s summary has columns of its own: each outcome's, the
  # outcome's undiscounted (_undisc), the totals cost and effect of each kind,
  # the comparison and the net benefit.
  for (k in c("cost", "effect")) {
    if (k %in% oc$name && (oc$kind[oc$name == k] != k || sum(oc$kind == k) > 1L)) {
      fail("outcome ", .pex_q(k), " must be the only ", k, " outcome, as the summary's ", k,
           " is the total of the ", k, " outcomes; rename it.")
    }
  }
  bad <- oc$name[oc$name %in% c("strategy", "nmb", "status", "compared_to", "inc_cost",
                                "inc_effect", "icer", "note") | endsWith(oc$name, "_undisc")]
  if (length(bad)) {
    fail("outcome ", .pex_q(bad[1L]), " takes the name of a column of the summary; rename it.")
  }
  tables_obj <- list()
  for (t in unique(tb$name)) {
    rows <- tb$name == t
    tables_obj[[t]] <- .pex_table(tb$x[rows], tb$y[rows], t)
  }
  bad <- setdiff(sg$parameter, names(par_values))
  if (length(bad)) fail("strategies: ", .pex_q(bad[1L]), " is not a parameter.")
  model <- list(name = name, stocks = st, flows = fl, variables = va, parameters = pa,
                tables = tb, dimensions = dm, outcomes = oc, strategies = sg,
                levels = levels, dims = dims, par_values = par_values, tables_obj = tables_obj,
                horizon = horizon, dt = dt, method = method, discount = discount)
  model$compiled <- .pex_sd_compile(model, fn)
  structure(model, class = "pex_sd_model")
}

.pex_sd_funs <- c("step", "ramp", "pulse", "delay1", "delay3", "smooth", "smooth3")

# The combinations of the levels of `dims` (the first changing fastest).
.pex_sd_grid <- function(dims, levels) {
  if (length(dims) == 0L) return(data.frame(row.names = 1L))
  expand.grid(levels[dims], stringsAsFactors = FALSE, KEEP.OUT.ATTRS = FALSE)
}

# The formulas made ready to run: system dynamics functions rewritten (delays
# and smoothing as hidden stocks, step, ramp and pulse as formulas of time,
# total() as hidden sums), checked against the formula whitelist, and the
# order of the variables and flows.
.pex_sd_compile <- function(model, fn) {
  hidden <- list()
  totals <- character(0)
  breaks <- list()
  counter <- 0L
  known <- c(model$stocks$name, model$flows$name, model$variables$name,
             names(model$par_values), "time")
  rewrite <- function(e, dims, where) {
    if (!is.call(e)) return(e)
    f <- if (is.symbol(e[[1L]])) as.character(e[[1L]]) else ""
    args <- as.list(e)[-1L]
    if (f %in% .pex_sd_funs || f == "total") args <- lapply(args, rewrite, dims, where)
    if (f == "total") {
      if (length(args) != 1L || !is.symbol(args[[1L]]) ||
          !as.character(args[[1L]]) %in% setdiff(known, "time")) {
        stop(fn, "(): ", where, ": total() takes the name of a stock, flow, variable or ",
             "parameter.", call. = FALSE)
      }
      totals <<- union(totals, as.character(args[[1L]]))
      return(as.name(paste0(".total.", as.character(args[[1L]]))))
    }
    need <- c(step = 2L, ramp = 3L, pulse = 3L, delay1 = 2L, delay3 = 2L, smooth = 2L,
              smooth3 = 2L)
    if (f %in% names(need)) {
      if (length(args) != need[[f]] || !is.null(names(args))) {
        stop(fn, "(): ", where, ": ", f, "() takes ", need[[f]], " values.", call. = FALSE)
      }
      tm <- as.name("time")
      # The times where step, ramp and pulse change, for the time grid.
      breaks <<- c(breaks, switch(f, step = list(args[[2L]]), ramp = args[2:3],
                                  pulse = list(args[[2L]], call("+", args[[2L]], args[[3L]])),
                                  NULL))
      return(switch(f,
        step = call("ifelse", call(">=", tm, args[[2L]]), args[[1L]], 0),
        ramp = call("*", args[[1L]], call("-", call("pmin", call("pmax", tm, args[[2L]]),
                                                    args[[3L]]), args[[2L]])),
        pulse = call("ifelse", call("&", call(">=", tm, args[[2L]]),
                                    call("<", tm, call("+", args[[2L]], args[[3L]]))),
                     call("/", args[[1L]], args[[3L]]), 0),
        {
          order <- if (f %in% c("delay3", "smooth3")) 3L else 1L
          counter <<- counter + 1L
          ids <- paste0(".sd", counter, "_", seq_len(order))
          hidden[[length(hidden) + 1L]] <<- list(kind = sub("3$|1$", "", f), ids = ids,
                                                  input = args[[1L]], time = args[[2L]],
                                                  dims = dims, where = where)
          # A delay's output is its last stock over its time; a smooth's, the stock.
          last <- as.name(ids[order])
          if (startsWith(f, "delay")) call("/", last, call("/", call("(", args[[2L]]), order))
          else last
        }))
    }
    as.call(c(e[[1L]], lapply(args, rewrite, dims, where)))
  }
  parse_one <- function(text, dims, where) {
    if (!nzchar(text)) stop(fn, "(): ", where, ": the formula is blank.", call. = FALSE)
    e <- .pex_parse(text, where)
    rewrite(e, dims, where)
  }
  st <- model$stocks
  fl <- model$flows
  va <- model$variables
  oc <- model$outcomes
  init <- stats::setNames(lapply(seq_len(nrow(st)), \(k) {
    parse_one(st$initial[k], model$dims[[st$name[k]]], paste0("Stock ", .pex_q(st$name[k])))
  }), st$name)
  rate <- stats::setNames(lapply(seq_len(nrow(fl)), \(k) {
    parse_one(fl$rate[k], model$dims[[fl$name[k]]], paste0("Flow ", .pex_q(fl$name[k])))
  }), fl$name)
  form <- stats::setNames(lapply(seq_len(nrow(va)), \(k) {
    parse_one(va$formula[k], model$dims[[va$name[k]]], paste0("Variable ", .pex_q(va$name[k])))
  }), va$name)
  out <- stats::setNames(lapply(seq_len(nrow(oc)), \(k) {
    parse_one(oc$rate[k], character(0), paste0("Outcome ", .pex_q(oc$name[k])))
  }), oc$name)
  hidden_ids <- unlist(lapply(hidden, `[[`, "ids"))
  symbols <- c(known, hidden_ids, paste0(".total.", totals))
  tables <- unique(model$tables$name)
  check <- function(e, where) .pex_check_ast(e, symbols, tables, where)
  for (nm in names(init)) check(init[[nm]], paste0("Stock ", .pex_q(nm)))
  for (nm in names(rate)) check(rate[[nm]], paste0("Flow ", .pex_q(nm)))
  for (nm in names(form)) check(form[[nm]], paste0("Variable ", .pex_q(nm)))
  for (nm in names(out)) check(out[[nm]], paste0("Outcome ", .pex_q(nm)))
  for (h in hidden) {
    check(h$input, h$where)
    check(h$time, h$where)
  }
  # Each value's dimensions must include those of what its formula reads.
  for (nm in c(names(rate), names(form))) {
    e <- if (nm %in% names(rate)) rate[[nm]] else form[[nm]]
    for (v in intersect(all.vars(e), names(model$dims))) {
      extra <- setdiff(model$dims[[v]], model$dims[[nm]])
      if (length(extra)) {
        stop(fn, "(): ", .pex_q(nm), " reads ", .pex_q(v), ", which has the dimension ",
             .pex_q(extra[1L]), " that ", .pex_q(nm), " has not: use total(", v, ").",
             call. = FALSE)
      }
    }
  }
  # An outcome is evaluated over the dimensions of the values it reads, in the
  # order of the dimensions table, and summed.
  dim_order <- model$dimensions$name
  out_dims <- lapply(out, function(e) {
    d <- unique(unlist(model$dims[intersect(all.vars(e), names(model$dims))]))
    dim_order[dim_order %in% d]
  })
  # The order of the variables, flows and totals: each after what it reads,
  # stocks (and hidden stocks) being known.
  calc <- c(form, rate)
  reads <- lapply(calc, function(e) {
    v <- all.vars(e)
    out <- intersect(v, names(calc))
    tot <- sub("^\\.total\\.", "", v[startsWith(v, ".total.")])
    union(out, intersect(tot, names(calc)))
  })
  order <- character(0)
  left <- names(calc)
  while (length(left)) {
    ready <- left[vapply(left, \(x) all(reads[[x]] %in% order), logical(1))]
    if (length(ready) == 0L) {
      stop(fn, "(): ", paste(.pex_q(left), collapse = ", "), " depend on each other with no ",
           "stock between them: a feedback loop needs a stock.", call. = FALSE)
    }
    order <- c(order, ready)
    left <- setdiff(left, ready)
  }
  list(init = init, rate = rate, form = form, out = out, out_dims = out_dims, hidden = hidden,
       totals = totals, order = order, breaks = breaks)
}

#' Run a system dynamics model
#'
#' Solves the model's stocks over its horizon for each strategy, by
#' Runge-Kutta of order 4 (or Euler) at its time step, and integrates its
#' outcomes, discounted continuously at its rate and undiscounted.
#'
#' @param model A model from [pex_sd_model()].
#' @param strategies The strategies to run; by default all of them (or the
#'   base case alone when the model has none).
#' @param wtp The willingness to pay per unit of effect, for the net benefit.
#' @param values Optional: parameters' values in place of the model's, named.
#'
#' @return A list of class `pex_sd_results`: `trajectory` (a data frame of
#'   `strategy`, `time`, `name`, `level` and `value`, for each stock, flow and
#'   variable at each time step), `summary` (each strategy's discounted and
#'   undiscounted costs and effects, with [pex_icer()]'s columns and the net
#'   benefit when the model has costs and effects) and `warnings`.
#' @seealso [pex_sd_model()], [pex_sd_psa()]
#' @examples
#' r <- pex_sd_run(pex_sd_example("waiting_list"))
#' plot(r, "waiting")
#' @export
pex_sd_run <- function(model, strategies = NULL, wtp = 20000, values = NULL) {
  fn <- "pex_sd_run"
  if (!inherits(model, "pex_sd_model")) stop(fn, "(): 'model' must be from pex_sd_model().",
                                             call. = FALSE)
  all_s <- unique(model$strategies$strategy)
  if (length(all_s) == 0L) all_s <- "Base case"
  strategies <- strategies %||% all_s
  bad <- setdiff(strategies, all_s)
  if (length(bad)) stop(fn, "(): ", .pex_q(bad[1L]), " is not a strategy.", call. = FALSE)
  runs <- lapply(strategies, \(s) .pex_sd_solve(model, s, values, keep = TRUE, fn = fn))
  traj <- do.call(rbind, lapply(seq_along(runs), \(k) {
    cbind(strategy = strategies[k], runs[[k]]$trajectory, stringsAsFactors = FALSE)
  }))
  rownames(traj) <- NULL
  oc <- model$outcomes
  sm <- data.frame(strategy = strategies, stringsAsFactors = FALSE)
  for (nm in oc$name) {
    sm[[nm]] <- vapply(runs, \(r) r$outcomes[[nm]], numeric(1))
    sm[[paste0(nm, "_undisc")]] <- vapply(runs, \(r) r$undisc[[nm]], numeric(1))
  }
  cost_n <- oc$name[oc$kind == "cost"]
  eff_n <- oc$name[oc$kind == "effect"]
  sm$cost <- if (length(cost_n)) rowSums(sm[, cost_n, drop = FALSE]) else 0
  sm$effect <- if (length(eff_n)) rowSums(sm[, eff_n, drop = FALSE]) else 0
  if (length(cost_n) && length(eff_n) && length(strategies) > 1L) {
    ic <- pex_icer(sm$cost, sm$effect, sm$strategy)
    sm <- merge(sm, ic[setdiff(names(ic), c("cost", "effect"))], by = "strategy", sort = FALSE)
  }
  sm$nmb <- wtp * sm$effect - sm$cost
  structure(list(model = model, trajectory = traj, summary = sm,
                 warnings = unique(unlist(lapply(runs, `[[`, "warnings")))),
            class = "pex_sd_results")
}

# One strategy's run: the stocks' derivatives at a time from the stocks'
# values (and those of the hidden stocks of delays and smoothing).
.pex_sd_solve <- function(model, strategy, values = NULL, keep = TRUE, fn = "pex_sd_run",
                          stages = FALSE) {
  cp <- model$compiled
  dims <- model$dims
  levels <- model$levels
  size <- function(nm) if (length(dims[[nm]])) prod(lengths(levels[dims[[nm]]])) else 1L
  pv <- model$par_values
  ov <- model$strategies[model$strategies$strategy == strategy, , drop = FALSE]
  for (k in seq_len(nrow(ov))) pv[[ov$parameter[k]]][] <- ov$value[k]
  for (nm in names(values)) {
    if (!nm %in% names(pv)) stop(fn, "(): ", .pex_q(nm), " is not a parameter.", call. = FALSE)
    pv[[nm]][] <- values[[nm]]
  }
  # The lookup tables, in an environment of their own above the formula
  # sandbox (which is locked).
  sandbox <- new.env(parent = .pex_sandbox())
  for (t in names(model$tables_obj)) assign(t, model$tables_obj[[t]], envir = sandbox)
  # A value of `from` dimensions read where `to` ones are: repeated for the others.
  expand <- function(v, from, to) {
    if (identical(from, to) || length(to) == 0L) return(v)
    d <- lengths(levels[to])
    v[.pex_fac_index(d, to, from)]
  }
  eval_in <- function(e, target_dims, vals, time) {
    env <- new.env(parent = sandbox)
    env$time <- time
    for (v in all.vars(e)) {
      if (v == "time" || v %in% names(model$tables_obj)) next
      x <- vals[[v]]
      if (is.null(x)) stop(fn, "(): ", .pex_q(v), " has no value here.", call. = FALSE)
      d <- if (startsWith(v, ".total.") || startsWith(v, ".sd")) attr(x, "dims") %||%
        character(0) else dims[[v]]
      assign(v, expand(x, d, target_dims), envir = env)
    }
    n_out <- if (length(target_dims)) prod(lengths(levels[target_dims])) else 1L
    r <- eval(e, env)
    if (!is.numeric(r) || !(length(r) %in% c(1L, n_out)) || any(!is.finite(r))) {
      stop(fn, "(): a formula gives ", if (any(!is.finite(r))) "a value that is not finite"
           else "the wrong number of values", " at time ", format(time), ".", call. = FALSE)
    }
    rep_len(as.numeric(r), n_out)
  }
  st <- model$stocks$name
  hidden <- cp$hidden
  hid <- unlist(lapply(hidden, `[[`, "ids"))
  hid_dims <- stats::setNames(unlist(lapply(hidden, \(h) rep(list(h$dims), length(h$ids))),
                                     recursive = FALSE), hid)
  # Values at a time: parameters, stocks, hidden stocks, then the variables
  # and flows in order (totals as they become known).
  compute <- function(state, time) {
    vals <- pv
    for (s in st) vals[[s]] <- state$stocks[[s]]
    for (h in hid) vals[[h]] <- structure(state$hidden[[h]], dims = hid_dims[[h]])
    for (tt in intersect(cp$totals, c(names(pv), st))) {
      vals[[paste0(".total.", tt)]] <- sum(vals[[tt]])
    }
    for (nm in cp$order) {
      e <- if (nm %in% names(cp$form)) cp$form[[nm]] else cp$rate[[nm]]
      vals[[nm]] <- eval_in(e, dims[[nm]], vals, time)
      if (nm %in% cp$totals) vals[[paste0(".total.", nm)]] <- sum(vals[[nm]])
    }
    vals
  }
  deriv <- function(state, time) {
    vals <- compute(state, time)
    ds <- lapply(stats::setNames(nm = st), \(s) numeric(size(s)))
    fl <- model$flows
    for (k in seq_len(nrow(fl))) {
      q <- vals[[fl$name[k]]]
      if (nzchar(fl$from[k])) ds[[fl$from[k]]] <- ds[[fl$from[k]]] - q
      if (nzchar(fl$to[k])) ds[[fl$to[k]]] <- ds[[fl$to[k]]] + q
    }
    dh <- list()
    for (h in hidden) {
      input <- eval_in(h$input, h$dims, vals, time)
      tau <- eval_in(h$time, h$dims, vals, time)
      if (any(tau <= 0)) stop(fn, "(): ", h$where, ": a delay or smoothing time must be ",
                              "above 0.", call. = FALSE)
      tau <- tau / length(h$ids)
      prev <- input
      for (id in h$ids) {
        x <- state$hidden[[id]]
        dh[[id]] <- if (h$kind == "delay") prev - x / tau else (prev - x) / tau
        prev <- if (h$kind == "delay") x / tau else x
      }
    }
    oc <- model$outcomes
    rates <- vapply(seq_len(nrow(oc)), \(k) sum(eval_in(cp$out[[k]], cp$out_dims[[k]], vals,
                                                        time)), numeric(1))
    list(stocks = ds, hidden = dh, out = rates * exp(-model$discount * time), undisc = rates,
         vals = vals)
  }
  # The start: stocks from their initial formulas (which can read the
  # parameters and stocks above them), hidden stocks from their inputs.
  vals0 <- pv
  state <- list(stocks = list(), hidden = list())
  for (k in seq_along(st)) {
    s <- st[k]
    state$stocks[[s]] <- eval_in(cp$init[[s]], dims[[s]], c(vals0, state$stocks), 0)
  }
  state$out <- numeric(nrow(model$outcomes))
  state$undisc <- numeric(nrow(model$outcomes))
  # The delays start at their inputs' first values, computed with the delays'
  # outputs at 0.
  start <- state
  start$hidden <- lapply(stats::setNames(nm = hid), function(h) {
    numeric(if (length(hid_dims[[h]])) prod(lengths(levels[hid_dims[[h]]])) else 1L)
  })
  v0 <- compute(start, 0)
  for (h in hidden) {
    input <- eval_in(h$input, h$dims, v0, 0)
    tau <- eval_in(h$time, h$dims, v0, 0) / length(h$ids)
    for (id in h$ids) state$hidden[[id]] <- if (h$kind == "delay") input * tau else input
  }
  # With `stages`, every step's state and stages, for the live workbook (D384).
  rec <- if (stages) list(v0 = v0, steps = list())
  add <- function(a, b, w) {
    list(stocks = Map(\(x, y) x + w * y, a$stocks, b$stocks),
         hidden = Map(\(x, y) x + w * y, a$hidden, b$hidden),
         out = a$out + w * b$out, undisc = a$undisc + w * b$undisc)
  }
  dt <- model$dt
  # The time grid: steps of dt, and the times at which steps, ramps and pulses
  # change where those are numbers or parameters, so that each step of the
  # solver sees a smooth input.
  at <- vapply(cp$breaks, function(e) {
    v <- all.vars(e)
    if (!all(v %in% names(pv)) || any(lengths(pv[v]) != 1L)) return(NA_real_)
    r <- tryCatch(eval(e, pv[v], sandbox), error = \(err) NA_real_)
    if (is.numeric(r) && length(r) == 1L) r else NA_real_
  }, numeric(1))
  grid <- c(seq(0, model$horizon, by = dt), model$horizon,
            at[is.finite(at) & at > 0 & at < model$horizon])
  grid <- sort(grid)
  grid <- grid[c(TRUE, diff(grid) > 1e-9 * max(1, model$horizon))]
  n_steps <- length(grid) - 1L
  record <- list()
  warn <- character(0)
  snapshot <- function(vals, time) {
    names_k <- c(st, model$flows$name, model$variables$name)
    do.call(rbind, lapply(names_k, function(nm) {
      g <- .pex_sd_grid(dims[[nm]], levels)
      lev <- if (ncol(g)) apply(g, 1L, \(r) paste(names(g), r, sep = "=", collapse = ", ")) else ""
      data.frame(time = time, name = nm, level = lev, value = vals[[nm]],
                 stringsAsFactors = FALSE)
    }))
  }
  time <- 0
  for (i in seq_len(n_steps)) {
    h <- grid[i + 1L] - time
    k1 <- deriv(state, time)
    if (keep) record[[length(record) + 1L]] <- snapshot(k1$vals, time)
    if (model$method == "euler") {
      if (stages) rec$steps[[i]] <- list(time = time, h = h, s = list(state), k = list(k1))
      state <- add(state, k1, h)
    } else {
      s2 <- add(state, k1, h / 2)
      k2 <- deriv(s2, time + h / 2)
      s3 <- add(state, k2, h / 2)
      k3 <- deriv(s3, time + h / 2)
      # The last stage just inside the step, where a step or pulse that starts
      # at its end has not started yet.
      s4 <- add(state, k3, h)
      k4 <- deriv(s4, time + h * (1 - 1e-9))
      if (stages) {
        rec$steps[[i]] <- list(time = time, h = h, s = list(state, s2, s3, s4),
                               k = list(k1, k2, k3, k4))
      }
      state <- add(add(add(add(state, k1, h / 6), k2, h / 3), k3, h / 3), k4, h / 6)
    }
    time <- grid[i + 1L]
    low <- vapply(state$stocks, \(x) any(x < -1e-9 * max(1, abs(x))), logical(1))
    if (any(low)) warn <- union(warn, paste0("Stock ", .pex_q(names(low)[low][1L]),
                                             " fell below 0 by time ", format(time, digits = 4),
                                             ": its outflows should depend on it, or the ",
                                             "time step be shorter."))
  }
  kf <- if (keep || stages) deriv(state, time)
  if (keep) record[[length(record) + 1L]] <- snapshot(kf$vals, time)
  if (stages) rec$final <- list(time = time, s = list(state), k = list(kf))
  list(trajectory = if (keep) do.call(rbind, record),
       outcomes = stats::setNames(state$out, model$outcomes$name),
       undisc = stats::setNames(state$undisc, model$outcomes$name), warnings = warn,
       stages = rec, grid = grid)
}

#' @export
print.pex_sd_results <- function(x, ...) {
  cat("System dynamics model:", x$model$name, "\n")
  print(x$summary, row.names = FALSE)
  if (length(x$warnings)) cat("\n", paste("Warning:", x$warnings, collapse = "\n"), "\n")
  invisible(x)
}

#' @export
plot.pex_sd_results <- function(x, name = NULL, ...) {
  tr <- x$trajectory
  name <- name %||% x$model$stocks$name[1L]
  d <- tr[tr$name == name, , drop = FALSE]
  if (nrow(d) == 0L) stop("plot.pex_sd_results(): ", .pex_q(name), " is not in the results.",
                          call. = FALSE)
  keys <- unique(paste(d$strategy, d$level))
  pal <- grDevices::hcl.colors(max(length(keys), 2L), "Dark 3")
  graphics::plot(range(d$time), range(d$value), type = "n", xlab = "Years", ylab = name,
                 main = name)
  for (k in seq_along(keys)) {
    s <- d[paste(d$strategy, d$level) == keys[k], ]
    graphics::lines(s$time, s$value, col = pal[k], lwd = 2)
  }
  graphics::legend("topleft", legend = trimws(keys), col = pal[seq_along(keys)], lwd = 2,
                   bty = "n", cex = 0.8)
  invisible(x)
}

#' PSA of a system dynamics model
#'
#' Draws the parameters with a distribution (`dist` and `se` of the
#' parameters table: normal, gamma or lognormal with that mean and standard
#' error, beta by its method of moments), each row drawn on its own, runs
#' every strategy with each sample and returns the costs and effects, as
#' [pex_psa()] does, for CEACs and the value of information.
#'
#' @inheritParams pex_sd_run
#' @param n_samples The number of samples.
#' @param seed The seed of the random numbers (the session's are left as they
#'   were).
#' @return The PSA, as [pex_psa()] returns it.
#' @seealso [pex_sd_run()], [pex_psa()]
#' @examples
#' \donttest{
#' psa <- pex_sd_psa(pex_sd_example("waiting_list"), n_samples = 100)
#' }
#' @export
pex_sd_psa <- function(model, n_samples = 500, wtp = 20000, seed = 1) {
  fn <- "pex_sd_psa"
  if (!inherits(model, "pex_sd_model")) stop(fn, "(): 'model' must be from pex_sd_model().",
                                             call. = FALSE)
  strategies <- unique(model$strategies$strategy)
  if (length(strategies) < 2L) stop(fn, "(): the model needs two or more strategies.",
                                    call. = FALSE)
  oc <- model$outcomes
  if (!any(oc$kind == "cost") || !any(oc$kind == "effect")) {
    stop(fn, "(): the model needs cost and effect outcomes.", call. = FALSE)
  }
  pa <- model$parameters
  uncertain <- which(nzchar(pa$dist) & is.finite(pa$se) & pa$se > 0)
  had <- exists(".Random.seed", envir = globalenv(), inherits = FALSE)
  old <- if (had) get(".Random.seed", envir = globalenv(), inherits = FALSE)
  on.exit(if (had) assign(".Random.seed", old, envir = globalenv()) else
    if (exists(".Random.seed", envir = globalenv(), inherits = FALSE))
      rm(".Random.seed", envir = globalenv()), add = TRUE)
  set.seed(seed)
  cost <- effect <- matrix(NA_real_, n_samples, length(strategies),
                           dimnames = list(NULL, strategies))
  params <- matrix(NA_real_, n_samples, length(uncertain),
                   dimnames = list(NULL, make.unique(pa$name[uncertain])))
  for (s in seq_len(n_samples)) {
    drawn <- model
    for (j in seq_along(uncertain)) {
      k <- uncertain[j]
      m <- pa$value[k]
      se <- pa$se[k]
      v <- switch(tolower(pa$dist[k]),
        normal = stats::rnorm(1L, m, se),
        gamma = if (m > 0) stats::rgamma(1L, (m / se)^2, m / se^2) else m,
        lognormal = if (m > 0) {
          sdl <- sqrt(log(1 + (se / m)^2))
          stats::rlnorm(1L, log(m) - sdl^2 / 2, sdl)
        } else m,
        beta = {
          f <- m * (1 - m) / se^2 - 1
          if (m > 0 && m < 1 && f > 0) stats::rbeta(1L, m * f, (1 - m) * f) else m
        },
        stop(fn, "(): parameter ", .pex_q(pa$name[k]), ": the distribution must be normal, ",
             "gamma, beta or lognormal.", call. = FALSE))
      drawn$parameters$value[k] <- v
      params[s, j] <- v
    }
    drawn <- .pex_sd_refresh(drawn, fn)
    for (j in seq_along(strategies)) {
      r <- .pex_sd_solve(drawn, strategies[j], keep = FALSE, fn = fn)
      cost[s, j] <- sum(r$outcomes[oc$kind == "cost"])
      effect[s, j] <- sum(r$outcomes[oc$kind == "effect"])
    }
  }
  pex_psa(cost, effect, parameters = if (ncol(params)) params, strategies = strategies,
          wtp = wtp)
}

# A model's parameter values made again from its parameters table.
.pex_sd_refresh <- function(model, fn) {
  pa <- model$parameters
  for (p in names(model$par_values)) {
    rows <- pa[pa$name == p, , drop = FALSE]
    pd <- model$dims[[p]]
    grid <- .pex_sd_grid(pd, model$levels)
    conf <- lapply(rows$at, \(a) .pex_net_config(a, model$dimensions$name, model$levels, fn,
                                                 paste0("parameter ", .pex_q(p))))
    spec <- lengths(conf)
    model$par_values[[p]] <- vapply(seq_len(nrow(grid)), function(j) {
      here <- stats::setNames(vapply(pd, \(d) grid[[d]][j], ""), pd)
      hit <- which(vapply(conf, \(cf) all(here[names(cf)] == cf), logical(1)))
      rows$value[hit[spec[hit] == max(spec[hit])][1L]]
    }, numeric(1))
  }
  model
}

#' Example system dynamics models
#'
#' `"waiting_list"`: people join a waiting list for surgery, are treated at a
#' rate the theatre capacity limits, and some leave the list; a strategy adds
#' capacity. People waiting have a lower quality of life; treatment costs
#' money. `"chronic"`: a chronic disease by sex, with people moving from
#' undiagnosed to diagnosed to treated, a screening programme raising the
#' diagnosis rate after a delay, and treatment rising with a smoothed demand.
#'
#' @param name The example's name.
#' @return A model from [pex_sd_model()].
#' @examples
#' pex_sd_example("chronic")
#' @export
pex_sd_example <- function(name = c("waiting_list", "chronic")) {
  name <- match.arg(name)
  if (name == "waiting_list") {
    return(pex_sd_model(
      stocks = data.frame(name = c("waiting", "treated"), initial = c("4000", "0")),
      flows = data.frame(
        name = c("referrals", "surgery", "dropouts"),
        from = c("", "waiting", "waiting"), to = c("waiting", "treated", ""),
        rate = c("referral_rate * (1 + growth * time)", "pmin(capacity, waiting / min_wait)",
                 "dropout * waiting")),
      parameters = data.frame(
        name = c("referral_rate", "growth", "capacity", "min_wait", "dropout", "cost_op",
                 "u_wait", "u_after"),
        value = c(5000, 0.02, 4800, 0.25, 0.05, 6000, 0.6, 0.85),
        dist = c("gamma", "normal", "", "", "beta", "gamma", "beta", "beta"),
        se = c(250, 0.005, NA, NA, 0.01, 600, 0.05, 0.03)),
      outcomes = data.frame(
        name = c("cost", "qalys"), kind = c("cost", "effect"),
        rate = c("cost_op * surgery", "u_wait * waiting + u_after * treated")),
      strategies = data.frame(strategy = c("Current capacity", "More theatres"),
                              parameter = c("capacity", "capacity"), value = c(4800, 5600)),
      horizon = 10, name = "Waiting list for surgery"))
  }
  pex_sd_model(
    dimensions = data.frame(name = "sex", levels = "female, male"),
    stocks = data.frame(name = c("undiagnosed", "diagnosed", "treated"),
                        initial = c("pop * prev0", "0", "0"), dims = "sex"),
    flows = data.frame(
      name = c("onset", "diagnosis", "start_treatment", "deaths_u", "deaths_t"),
      from = c("", "undiagnosed", "diagnosed", "undiagnosed", "treated"),
      to = c("undiagnosed", "diagnosed", "treated", "", ""),
      rate = c("incidence * pop", "undiagnosed * (dx_rate + delay1(screen_boost, 2))",
               "diagnosed * smooth(uptake, 1)", "undiagnosed * mort", "treated * mort * 0.6"),
      dims = "sex"),
    variables = data.frame(name = "screen_boost", formula = "step(screen, 1)", dims = ""),
    parameters = data.frame(
      name = c("pop", "pop", "prev0", "incidence", "incidence", "dx_rate", "screen", "uptake",
               "mort", "c_treat", "u_u", "u_t"),
      value = c(500000, 480000, 0.04, 0.004, 0.005, 0.15, 0, 0.5, 0.03, 900, 0.7, 0.85),
      at = c("sex = female", "sex = male", "", "sex = female", "sex = male", rep("", 7L)),
      dist = c("", "", "beta", "gamma", "gamma", "beta", "", "beta", "beta", "gamma", "beta",
               "beta"),
      se = c(NA, NA, 0.005, 0.0004, 0.0005, 0.02, NA, 0.05, 0.003, 90, 0.05, 0.03)),
    outcomes = data.frame(
      name = c("cost", "qalys"), kind = c("cost", "effect"),
      rate = c("c_treat * total(treated) + 40 * screen * total(undiagnosed)",
               "u_u * total(undiagnosed) + u_u * total(diagnosed) + u_t * total(treated)")),
    strategies = data.frame(strategy = c("No screening", "Screening"),
                            parameter = c("screen", "screen"), value = c(0, 0.3)),
    horizon = 15, name = "Chronic disease by sex")
}
