# A system dynamics model's workbook (D384, stage 4c): its tables, results
# and trajectory, and with live = TRUE sheets of Excel formulas that solve it
# as pex_sd_run() does: each strategy's stocks stepped by Runge-Kutta of order
# 4 (or Euler) over the solver's time grid, a column for each level of a
# stratified value, delays and smooths as stocks of their own, and the
# outcomes integrated with continuous discounting.

# The workbook of `model` (a pex_sd_model), as raw bytes; `wtp` is the
# threshold of the net benefit on the Results sheet, as in pex_sd_run().
.pex_sd_xlsx <- function(model, live, wtp = 20000) {
  r <- pex_sd_run(model, wtp = wtp)
  about <- character()
  sheets <- list()
  add <- function(name, df, what) {
    if (is.null(df) || nrow(df) == 0L) return()
    sheets[[name]] <<- df
    about[[name]] <<- what
  }
  settings <- data.frame(setting = c("name", "horizon", "dt", "method", "discount"))
  settings$value <- I(list(model$name, model$horizon, model$dt, model$method, model$discount))
  add("Settings", settings,
      "The model's name, horizon (years), time step (years), solver and discount rate.")
  for (s in c("stocks", "flows", "variables", "parameters", "tables", "dimensions", "outcomes",
              "strategies")) {
    add(s, as.data.frame(model[[s]], stringsAsFactors = FALSE),
        paste0("Inputs: the model's ", s, "."))
  }
  add("Results", r$summary, "Each strategy's outcomes, discounted and undiscounted.")
  add("Trajectory", r$trajectory, "Each stock, flow and variable at each time of the solver.")
  live_x <- NULL
  if (isTRUE(live)) live_x <- .pex_xl_sd_live(model, c("About", names(sheets)))
  head <- data.frame(
    Item = c("Model", "Type", "Written", "Results", names(about)),
    Value = c(model$name, "System dynamics model",
              paste0(format(Sys.time(), "%Y-%m-%d %H:%M"), " with PExEasy ", .pex_version()),
              paste0("Each strategy's run, with the net monetary benefit at a threshold of ",
                     format(wtp, big.mark = ",", scientific = FALSE), " per unit of effect."),
              unname(about)))
  if (!is.null(live_x)) {
    head <- rbind(head, data.frame(
      Item = c("Live sheets", names(live_x$about)),
      Value = c(paste("The sheets whose names start with Live solve the model with Excel",
                      "formulas, as PExEasy does: change a parameter, a strategy's value or a",
                      "table and they follow; the time grid and the solver are fixed when the",
                      "workbook is written."), unname(live_x$about))))
  }
  out <- c(list(About = head), sheets)
  if (is.null(live_x)) .pex_xlsx(out) else .pex_xlsx(c(out, live_x$sheets), live_x$names)
}

# The live sheets of a system dynamics model: Live SD parameters (each
# parameter's value in each strategy), Live SD tables (the lookup tables,
# sorted), a sheet per strategy and Live SD results.
.pex_xl_sd_live <- function(model, taken) {
  wb <- .pex_xl_book(taken)
  cp <- model$compiled
  dims <- model$dims
  levels <- model$levels
  L <- function(col) .pex_xlsx_columns(col)
  strategies <- unique(model$strategies$strategy)
  if (length(strategies) == 0L) strategies <- "Base case"
  K <- length(strategies)
  grid_of <- function(d) .pex_sd_grid(d, levels)
  n_of <- function(d) if (length(d)) nrow(grid_of(d)) else 1L
  lab_of <- function(d) {
    if (!length(d)) return("")
    g <- grid_of(d)
    apply(g, 1L, \(r) paste(names(g), r, sep = " = ", collapse = ", "))
  }
  # The element of a value with dimensions `from` read where `to` ones are.
  proj <- function(from, to) {
    n <- n_of(to)
    if (!length(from)) return(rep(1L, n))
    if (identical(from, to)) return(seq_len(n))
    .pex_fac_index(lengths(levels[to]), to, from)
  }

  # Live SD parameters: each parameter's elements, their inputs and each
  # strategy's values.
  ps <- .pex_xl_new(wb, "Live SD parameters", paste(
    "Live: each parameter's value in each strategy, from the parameters and strategies",
    "sheets."))
  .pex_xl_heading(ps, "Live SD parameters", c(
    paste("Each parameter's value for each level it holds for, from its row on the parameters",
          "sheet; a strategy's own value, on the strategies sheet, replaces it in that strategy.")))
  pa <- model$parameters
  sg <- model$strategies
  head <- 4L
  .pex_xl_put(ps, head, 1:(3L + K), style = .pex_xl_style[["header"]],
              txt = c("Parameter", "Level", "Input", strategies))
  ps$widths <- c(22, 26, 14, rep(16, K))
  value_col <- .pex_xl_col_of(pa, "value")
  r <- head
  par_cell <- list()
  for (p in names(model$par_values)) {
    pd <- dims[[p]]
    rows <- which(pa$name == p)
    conf <- lapply(pa$at[rows], \(a) .pex_net_config(a, model$dimensions$name, levels,
                                                     "pex_write_xlsx", p))
    spec <- lengths(conf)
    g <- grid_of(pd)
    labs <- lab_of(pd)
    cells <- matrix("", n_of(pd), K)
    for (j in seq_len(n_of(pd))) {
      here <- if (length(pd)) stats::setNames(vapply(pd, \(d) g[[d]][j], ""), pd) else character()
      hit <- which(vapply(conf, \(cf) all(here[names(cf)] == cf), logical(1)))
      src <- rows[hit[spec[hit] == max(spec[hit])][1L]]
      r <- r + 1L
      .pex_xl_put(ps, r, 1L, txt = p)
      .pex_xl_put(ps, r, 2L, txt = labs[j])
      .pex_xl_put(ps, r, 3L, num = pa$value[src],
                  formula = .pex_xl_ref(src + 1L, value_col, "parameters", absolute = TRUE))
      for (k in seq_len(K)) {
        ov <- which(sg$strategy == strategies[k] & sg$parameter == p)
        f <- if (length(ov)) {
          .pex_xl_ref(ov[length(ov)] + 1L, .pex_xl_col_of(sg, "value"), "strategies",
                      absolute = TRUE)
        } else paste0("$C$", r)
        v <- if (length(ov)) sg$value[ov[length(ov)]] else pa$value[src]
        .pex_xl_put(ps, r, 3L + k, num = v, formula = f, style = .pex_xl_style[["result"]])
        cells[j, k] <- paste0(.pex_xl_sheet_name(ps$name), "!$", L(3L + k), "$", r)
      }
    }
    par_cell[[p]] <- cells
  }

  # Live SD tables: each lookup table's keys and values in order of the keys.
  tables <- list()
  tb <- model$tables
  if (nrow(tb)) {
    ts <- .pex_xl_new(wb, "Live SD tables", "Live: the lookup tables, in order of their keys.")
    .pex_xl_heading(ts, "Live SD tables", "Each table's keys and values, from the tables sheet.")
    col <- 1L
    for (t in unique(tb$name)) {
      rows <- which(tb$name == t)
      rows <- rows[order(tb$x[rows])]
      .pex_xl_put(ts, 4L, col + 0:1, txt = c(t, "Value"), style = .pex_xl_style[["header"]])
      rr <- 4L + seq_along(rows)
      .pex_xl_put(ts, rr, col, num = tb$x[rows], formula = .pex_xl_ref(
        rows + 1L, .pex_xl_col_of(tb, "x"), "tables", absolute = TRUE))
      .pex_xl_put(ts, rr, col + 1L, num = tb$y[rows], formula = .pex_xl_ref(
        rows + 1L, .pex_xl_col_of(tb, "y"), "tables", absolute = TRUE))
      at <- function(c) paste0(.pex_xl_sheet_name(ts$name), "!$", L(c), "$", min(rr), ":$", L(c),
                               "$", max(rr))
      tables[[t]] <- list(keys = at(col), values = at(col + 1L), n = length(rows))
      col <- col + 3L
    }
  }

  out <- lapply(seq_len(K), function(k) {
    .pex_xl_sd_strategy(model, wb, strategies[k], par_cell, k, tables, proj, n_of, lab_of)
  })

  # Live SD results.
  rs <- .pex_xl_new(wb, "Live SD results", "Live: each strategy's outcomes.")
  .pex_xl_heading(rs, "Live SD results", c(
    paste("Each strategy's outcomes over the horizon, discounted continuously at the rate in",
          "Settings and undiscounted, from its live sheet.")))
  oc <- model$outcomes
  .pex_xl_put(rs, 4L, 1L + seq_len(2L * nrow(oc)), style = .pex_xl_style[["header"]],
              txt = as.vector(rbind(oc$name, paste(oc$name, "(undiscounted)"))))
  .pex_xl_put(rs, 4L, 1L, txt = "Strategy", style = .pex_xl_style[["header"]])
  rs$widths <- c(24, rep(18, 2L * nrow(oc)))
  for (k in seq_len(K)) {
    .pex_xl_put(rs, 4L + k, 1L, txt = strategies[k])
    o <- out[[k]]
    for (j in seq_len(nrow(oc))) {
      .pex_xl_put(rs, 4L + k, 2L * j, num = o$out[j], formula = o$out_ref[j],
                  style = .pex_xl_style[["result_value"]])
      .pex_xl_put(rs, 4L + k, 2L * j + 1L, num = o$undisc[j], formula = o$undisc_ref[j],
                  style = .pex_xl_style[["value"]])
    }
  }
  list(sheets = wb$sheets, names = wb$names, about = wb$about)
}

# A strategy's live sheet: the start (delays at 0), then a row for each time
# of the solver's grid with the state (stocks, delays' stocks, outcomes so
# far) and each stage of the step: the stage's state, its totals, variables
# and flows, and the derivatives; the next row's state is Runge-Kutta's sum.
.pex_xl_sd_strategy <- function(model, wb, strategy, par_cell, k, tables, proj, n_of, lab_of) {
  run <- .pex_sd_solve(model, strategy, keep = FALSE, stages = TRUE, fn = "pex_write_xlsx")
  rec <- run$stages
  grid <- run$grid
  n <- length(grid)
  cp <- model$compiled
  dims <- model$dims
  L <- function(col) .pex_xlsx_columns(col)
  st <- model$stocks$name
  hidden <- cp$hidden
  hid <- unlist(lapply(hidden, `[[`, "ids"))
  hid_dims <- stats::setNames(unlist(lapply(hidden, \(h) rep(list(h$dims), length(h$ids))),
                                     recursive = FALSE), hid)
  all_st <- c(st, hid)
  dims_of <- function(nm) if (nm %in% hid) hid_dims[[nm]] else dims[[nm]]
  oc <- model$outcomes
  O <- nrow(oc)
  rk4 <- model$method == "rk4"
  calc <- cp$order
  totals <- cp$totals
  form_of <- function(nm) if (nm %in% names(cp$form)) cp$form[[nm]] else cp$rate[[nm]]
  num_style <- .pex_xl_style[["value"]]

  sh <- .pex_xl_new(wb, paste("Live", strategy), paste0(
    "Live: the system dynamics model solved for ", strategy, ", a row for each time step."))
  .pex_xl_heading(sh, paste("Strategy:", strategy), c(
    paste("Each row is a time of the solver; its stages evaluate the variables and flows,",
          "and the next row's stocks are", if (rk4) "Runge-Kutta's weighted sum of the stages'",
          if (rk4) "derivatives." else "the stocks plus the step times the derivatives."),
    paste("The first row evaluates the model at the start with the delays and smooths at 0,",
          "to start them at their inputs' first values, as PExEasy does.")))
  # The columns: row, time and step, the state, then each stage's block (its
  # time, its state after the first, totals, variables and flows in the order
  # they are computed, the derivatives, and the outcomes' rates).
  col <- 3L
  take <- function(n) {
    out <- col + seq_len(n)
    col <<- col + n
    out
  }
  take_each <- function(nms) lapply(stats::setNames(nm = nms), \(nm) take(n_of(dims_of(nm))))
  state_cols <- take_each(all_st)
  out_cols <- take(O)
  und_cols <- take(O)
  block <- lapply(seq_len(if (rk4) 4L else 1L), function(j) {
    b <- list(time = take(1L))
    if (j == 1L) {
      b$state <- state_cols
      b$out <- out_cols
      b$und <- und_cols
    } else {
      b$state <- take_each(all_st)
      b$out <- take(O)
      b$und <- take(O)
    }
    b$total <- lapply(stats::setNames(nm = totals), \(t) take(1L))
    b$val <- take_each(calc)
    b$d <- take_each(all_st)
    b$rate <- take(O)
    b$drate <- take(O)
    b
  })
  if (col > 16384L) {
    stop("pex_write_xlsx(live = TRUE): the live sheet of ", .pex_q(strategy), " needs ", col,
         " columns, more than Excel's 16,384; write the workbook with live = FALSE.",
         call. = FALSE)
  }
  hrow <- 6L
  header <- function(cols, nm, d, prefix = "") {
    labs <- lab_of(d)
    .pex_xl_put(sh, hrow, cols, style = .pex_xl_style[["header"]],
                txt = paste0(prefix, nm, ifelse(nzchar(labs), paste0(" [", labs, "]"), "")))
  }
  .pex_xl_put(sh, hrow, 1:3, txt = c("Row", "Time", "Step"), style = .pex_xl_style[["header"]])
  for (s in all_st) header(state_cols[[s]], s, dims_of(s))
  header(out_cols, oc$name, character(), "Discounted so far: ")
  header(und_cols, oc$name, character(), "Undiscounted so far: ")
  for (j in seq_along(block)) {
    b <- block[[j]]
    pre <- paste0("Stage ", j, ": ")
    header(b$time, "time", character(), pre)
    if (j > 1L) {
      for (s in all_st) header(b$state[[s]], s, dims_of(s), pre)
      header(b$out, oc$name, character(), paste0(pre, "discounted so far: "))
      header(b$und, oc$name, character(), paste0(pre, "undiscounted so far: "))
    }
    for (t in totals) header(b$total[[t]], paste0("total(", t, ")"), character(), pre)
    for (nm in calc) header(b$val[[nm]], nm, dims[[nm]], pre)
    for (s in all_st) header(b$d[[s]], paste0("change in ", s), dims_of(s), pre)
    header(b$rate, oc$name, character(), paste0(pre, "rate of "))
    header(b$drate, oc$name, character(), paste0(pre, "discounted rate of "))
  }
  sh$widths <- c(6, 10, 10, rep(14, col - 3L))
  start_row <- hrow + 1L
  rows <- start_row + seq_len(n)
  cell <- function(cols, row) paste0("$", L(cols), "$", row)

  # The formulas of `e` for each element of a value with dimensions `d`, at
  # stage `b` on `row`; a formula's functions work element by element (min and
  # max are pmin and pmax). At the start (`start`), the time and the delays
  # are 0 and the stocks are on the first row of the grid.
  translate <- function(e, d, b, row, where, start = FALSE) {
    stock_row <- if (start) rows[1L] else row
    ref_at <- function(nm, idx) {
      if (nm %in% names(par_cell)) return(par_cell[[nm]][idx, k])
      if (nm %in% hid) return(if (start) "0" else cell(b$state[[nm]][idx], row))
      if (nm %in% st) return(cell(b$state[[nm]][idx], stock_row))
      if (nm %in% calc) return(cell(b$val[[nm]][idx], row))
      NULL
    }
    vapply(seq_len(n_of(d)), function(j) {
      ctx <- list(table = function(nm) tables[[nm]], ref = function(nm) {
        if (nm == "time") return(if (start) "0" else cell(b$time, row))
        if (startsWith(nm, ".total.")) return(cell(b$total[[sub("^\\.total\\.", "", nm)]], row))
        if (nm %in% c(names(par_cell), all_st, calc)) {
          return(ref_at(nm, proj(dims_of(nm), d)[j]))
        }
        NULL
      })
      .pex_xl_translate(e, ctx, where)
    }, "")
  }
  total_of <- function(t, b, row, stock_row = row) {
    cells <- if (t %in% names(par_cell)) par_cell[[t]][, k] else if (t %in% st) {
      cell(b$state[[t]], stock_row)
    } else cell(b$val[[t]], row)
    paste0("SUM(", paste(cells, collapse = ","), ")")
  }
  # A stage's totals, variables and flows on `row`.
  put_vals <- function(row, b, vals, start = FALSE) {
    for (t in totals) {
      .pex_xl_put(sh, row, b$total[[t]], num = vals[[paste0(".total.", t)]], style = num_style,
                  formula = total_of(t, b, row, if (start) rows[1L] else row))
    }
    for (nm in calc) {
      .pex_xl_put(sh, row, b$val[[nm]], num = vals[[nm]], style = num_style,
                  formula = translate(form_of(nm), dims[[nm]], b, row, nm, start))
    }
  }
  # A stage's derivatives and the outcomes' rates on `row`. A flow has the
  # dimensions of the stocks it joins.
  put_derivs <- function(row, b, kk) {
    fl <- model$flows
    for (s in st) {
      ins <- fl$name[fl$to == s]
      outs <- fl$name[fl$from == s]
      f <- vapply(seq_len(n_of(dims[[s]])), function(j) {
        at <- function(q) vapply(q, \(x) cell(b$val[[x]][j], row), "")
        terms <- c(if (length(ins)) paste0("+", at(ins)), if (length(outs)) paste0("-", at(outs)))
        if (!length(terms)) "0" else sub("^\\+", "", paste(terms, collapse = ""))
      }, "")
      .pex_xl_put(sh, row, b$d[[s]], num = kk$stocks[[s]], formula = f, style = num_style)
    }
    for (h in hidden) {
      tau <- paste0("((", translate(h$time, h$dims, b, row, h$where), ")/", length(h$ids), ")")
      prev <- paste0("(", translate(h$input, h$dims, b, row, h$where), ")")
      for (id in h$ids) {
        x <- cell(b$state[[id]], row)
        f <- if (h$kind == "delay") paste0(prev, "-", x, "/", tau) else
          paste0("(", prev, "-", x, ")/", tau)
        .pex_xl_put(sh, row, b$d[[id]], num = kk$hidden[[id]], formula = f, style = num_style)
        prev <- if (h$kind == "delay") paste0(x, "/", tau) else x
      }
    }
    for (o in seq_len(O)) {
      f <- paste(translate(cp$out[[o]], cp$out_dims[[o]], b, row, oc$name[o]), collapse = "+")
      .pex_xl_put(sh, row, b$rate[o], num = kk$undisc[o], formula = f, style = num_style)
      .pex_xl_put(sh, row, b$drate[o], num = kk$out[o], style = num_style,
                  formula = paste0(cell(b$rate[o], row), "*EXP(-", .pex_xl_sd_discount(), "*",
                                   cell(b$time, row), ")"))
    }
  }
  state_num <- function(x) {
    c(unlist(x$stocks[st], use.names = FALSE), unlist(x$hidden[hid], use.names = FALSE), x$out,
      x$undisc)
  }
  b1 <- block[[1L]]
  state_all <- c(unlist(state_cols, use.names = FALSE), out_cols, und_cols)
  d_all <- lapply(block, \(b) c(unlist(b$d, use.names = FALSE), b$drate, b$rate))

  # The start: the values at time 0 with the delays at 0, which give the
  # delays' first values.
  .pex_xl_put(sh, start_row, 1L, txt = "Start")
  .pex_xl_put(sh, start_row, b1$time, num = 0)
  put_vals(start_row, b1, rec$v0, start = TRUE)

  for (i in seq_len(n)) {
    row <- rows[i]
    last <- i == n
    step <- if (last) rec$final else rec$steps[[i]]
    s0 <- step$s[[1L]]
    .pex_xl_put(sh, row, 1:2, num = c(i - 1L, grid[i]))
    if (!last) .pex_xl_put(sh, row, 3L, num = grid[i + 1L] - grid[i])
    if (i == 1L) {
      # Stocks from their initial formulas, which read the parameters and the
      # stocks before them; delays and smooths from their inputs at the start.
      for (s in st) {
        .pex_xl_put(sh, row, state_cols[[s]], num = s0$stocks[[s]], style = num_style,
                    formula = translate(cp$init[[s]], dims[[s]], b1, row, paste("Stock", s),
                                        start = TRUE))
      }
      for (h in hidden) {
        inp <- translate(h$input, h$dims, b1, start_row, h$where, start = TRUE)
        tau <- translate(h$time, h$dims, b1, start_row, h$where, start = TRUE)
        f <- if (h$kind == "delay") paste0("(", inp, ")*((", tau, ")/", length(h$ids), ")") else inp
        for (id in h$ids) {
          .pex_xl_put(sh, row, state_cols[[id]], num = s0$hidden[[id]], formula = f,
                      style = num_style)
        }
      }
      .pex_xl_put(sh, row, c(out_cols, und_cols), num = 0)
    } else {
      prev <- rows[i - 1L]
      w <- if (rk4) c("/6", "/3", "/3", "/6") else ""
      f <- vapply(seq_along(state_all), function(q) {
        ks <- vapply(d_all, \(dc) cell(dc[q], prev), "")
        paste0(cell(state_all[q], prev), paste0("+$C$", prev, w, "*", ks, collapse = ""))
      }, "")
      .pex_xl_put(sh, row, state_all, num = state_num(s0), formula = f, style = num_style)
    }
    for (j in seq_len(if (last) 1L else length(block))) {
      b <- block[[j]]
      kk <- step$k[[j]]
      tf <- c(paste0("$B$", row), rep(paste0("$B$", row, "+$C$", row, "/2"), 2L),
              paste0("$B$", row, "+$C$", row, "*(1-1E-9)"))[j]
      tn <- grid[i] + c(0, step$h / 2, step$h / 2, step$h * (1 - 1e-9))[j]
      .pex_xl_put(sh, row, b$time, num = tn, formula = tf)
      if (j > 1L) {
        # The stage's state: the row's state plus half a step (the whole step
        # at the fourth stage) times the previous stage's derivatives.
        frac <- if (j < 4L) "/2" else ""
        bp <- block[[j - 1L]]
        sj <- step$s[[j]]
        from <- c(unlist(state_cols, use.names = FALSE), out_cols, und_cols)
        by <- c(unlist(bp$d, use.names = FALSE), bp$drate, bp$rate)
        to <- c(unlist(b$state, use.names = FALSE), b$out, b$und)
        .pex_xl_put(sh, row, to, num = state_num(sj), style = num_style,
                    formula = paste0(cell(from, row), "+$C$", row, frac, "*", cell(by, row)))
      }
      put_vals(row, b, kk$vals)
      put_derivs(row, b, kk)
    }
  }
  sheet <- .pex_xl_sheet_name(sh$name)
  list(out = rec$final$s[[1L]]$out, undisc = rec$final$s[[1L]]$undisc,
       out_ref = paste0(sheet, "!", cell(out_cols, rows[n])),
       undisc_ref = paste0(sheet, "!", cell(und_cols, rows[n])))
}

# The discount rate of a system dynamics model on Settings (its fifth row).
.pex_xl_sd_discount <- function() .pex_xl_ref(6L, 2L, "Settings", absolute = TRUE)
