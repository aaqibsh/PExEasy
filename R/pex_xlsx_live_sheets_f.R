# The sheets of a live Excel model (D384) ------------------------------------------------
#
# Each builder writes a sheet's cells: an Excel formula where the engine
# computes a value, with the engine's value as the cell's cached value, which
# R computes here with the engine's arithmetic. A Markov model has these
# sheets: Live parameters (each parameter's value used, from its input on the
# parameters sheet), Live calculations, Live tables, Live cycles (each cycle's
# time, the calculations that change with it and the discount factors), a
# sheet per strategy (its transitions, its values, the cohort's trace and each
# cycle's values) and Live results.

.pex_xl_live_name <- "Live"

# What stage 1 of the live workbook (D384) does not write yet: a message
# naming the first such feature of `model`, or NULL.
.pex_xl_unsupported <- function(model, prep) {
  type <- model$type
  if (!type %in% c("markov", "psm", "decision_tree")) {
    return(paste0("a live workbook of a ", .pex_type_labels[[type]] %||% type,
                  " is not written yet; this version writes Markov, partitioned survival and ",
                  "decision tree models"))
  }
  if (any(model$parameters$confidential %in% TRUE)) {
    return(paste0("the model has confidential values (",
                  paste(.pex_q(model$parameters$name[model$parameters$confidential %in% TRUE]),
                        collapse = ", "),
                  "), which a live workbook would show; write it without live = TRUE"))
  }
  if (type == "decision_tree") return(NULL)
  if (type == "psm") {
    built <- unlist(lapply(prep$strat, function(st) {
      lapply(st$curves, \(cl) length(cl$products) > 0L)
    }))
    if (any(built)) {
      return("survival curves built cycle by cycle (surv_from_tp()) are not written yet")
    }
  }
  if (isTRUE(prep$rates)) return("transitions given as yearly rates are not written yet")
  if (any(prep$L > 1L)) return("states that track the time spent in them are not written yet")
  if (!is.null(prep$floor)) {
    return("the general population's risk of death as the lowest is not written yet")
  }
  if (!is.null(prep$norms)) return("utilities that fall with age are not written yet")
  if (isTRUE(prep$varying)) return("cycles of several lengths are not written yet")
  if (identical(prep$correction, "exact")) return("the exact time in each state is not written yet")
  NULL
}

# A workbook being built: its live sheets, its names, and the function that
# gives PExEasy's names their Excel names.
.pex_xl_book <- function(taken) {
  wb <- new.env(parent = emptyenv())
  wb$sheets <- list()
  wb$names <- data.frame(name = character(), ref = character())
  wb$taken <- tolower(taken)
  wb$namer <- .pex_xl_namer(.pex_xl_own_names)
  wb$about <- character()
  wb
}

# A new live sheet of the workbook, its name made unique and valid; `about`
# says what it holds, for the About sheet.
.pex_xl_new <- function(wb, name, about) {
  name <- substr(gsub("[\\[\\]:*?/\\\\]", " ", name, perl = TRUE), 1L, 31L)
  k <- 1L
  base <- name
  while (tolower(name) %in% wb$taken) {
    k <- k + 1L
    name <- paste0(substr(base, 1L, 31L - nchar(k) - 1L), " ", k)
  }
  wb$taken <- c(wb$taken, tolower(name))
  sh <- .pex_xl_sheet(name)
  wb$sheets[[name]] <- sh
  wb$about[[name]] <- about
  sh
}

.pex_xl_add_name <- function(wb, name, sheet, row, col, row2 = row, col2 = col) {
  ref <- .pex_xl_ref(row, col, sheet, absolute = TRUE)
  if (row2 != row || col2 != col) ref <- paste0(ref, ":", .pex_xl_ref(row2, col2, absolute = TRUE))
  wb$names[nrow(wb$names) + 1L, ] <- list(name, ref)
}

# A sheet's title and the lines of its note, in rows 1 and 2 onwards.
.pex_xl_heading <- function(sh, title, note) {
  .pex_xl_put(sh, 1L, 1L, txt = title, style = .pex_xl_style[["title"]])
  .pex_xl_put(sh, 1L + seq_along(note), 1L, txt = note, style = .pex_xl_style[["note"]])
  invisible(2L + length(note))
}

# The column of `name` in the data frame `df` written below a header row.
.pex_xl_col_of <- function(df, name) match(name, names(df))

# The live sheets of `model` (the model of the analyses), after the sheets of
# values whose names are `taken`: a list of `sheets` and the workbook's
# `names`. The inputs are linked to the sheets `parameters`, `states` and
# `tables` and to Settings, which the workbook of values holds as
# .pex_xlsx_sheets() writes them.
.pex_xlsx_live <- function(model, taken, settings) {
  prep <- .pex_prepare(model)
  why <- .pex_xl_unsupported(model, prep)
  if (!is.null(why)) stop("pex_write_xlsx(live = TRUE): ", why, ".", call. = FALSE)
  wb <- .pex_xl_book(taken)
  base <- .pex_xl_parameters(model, prep, wb, settings)
  .pex_xl_tables(model, prep, wb, base)
  if (model$type == "decision_tree") .pex_xl_tree(model, prep, wb, base) else
    .pex_xl_markov(model, prep, wb, base)
  list(sheets = wb$sheets, names = wb$names, about = wb$about)
}

# Live parameters, and the settings the live sheets use ----------------------------------

# The sheet of the parameters' values used, with the settings the live sheets
# use under them; gives the environment of the base case's values (as the
# engine's for a strategy, before its calculations), the Excel name of each
# parameter, and the translation contexts' first part.
.pex_xl_parameters <- function(model, prep, wb, settings) {
  sh <- .pex_xl_new(wb, "Live parameters", paste(
    "Live: each parameter's value used, from its input on the parameters sheet, and the",
    "settings that the live sheets use."))
  sh$widths <- c(26, 22, 14, 12, 16, 12, 50)
  r0 <- .pex_xl_heading(sh, "Live parameters", c(
    paste("The value of each parameter that the live sheets use: its input on the",
          "parameters sheet, in years where its unit is days, weeks or months."),
    paste("Change an input on the parameters sheet and every live sheet follows;",
          "pex_read_xlsx() reads the inputs back into PExEasy.")))
  p <- model$parameters
  head_row <- r0 + 1L
  .pex_xl_put(sh, head_row, 1:7, txt = c("Parameter", "Name in formulas", "Input",
                                        "Factor to years", "Value used", "Unit", "Description"),
              style = .pex_xl_style[["header"]])
  rows <- head_row + seq_len(nrow(p))
  value_col <- .pex_xl_col_of(p, "value")
  scale <- rep(1, nrow(p))
  scale[match(names(prep$par_scale), p$name)] <- unname(prep$par_scale)
  xl <- vapply(p$name, wb$namer, "")
  .pex_xl_put(sh, rows, 1L, txt = p$name)
  .pex_xl_put(sh, rows, 2L, txt = xl)
  .pex_xl_put(sh, rows, 3L, num = p$value,
              formula = paste0(.pex_xl_ref(seq_len(nrow(p)) + 1L, value_col, "parameters",
                                           absolute = TRUE)))
  .pex_xl_put(sh, rows, 4L, num = scale)
  used <- ifelse(scale == 1, p$value, p$value * scale)
  .pex_xl_put(sh, rows, 5L, num = used, formula = paste0("C", rows, "*D", rows),
              style = .pex_xl_style[["result"]])
  .pex_xl_put(sh, rows, 6L, txt = p$unit %||% "")
  .pex_xl_put(sh, rows, 7L, txt = p$description %||% "")
  for (k in seq_along(rows)) .pex_xl_add_name(wb, xl[[k]], sh$name, rows[k], 5L)
  names(xl) <- p$name
  # The settings: the cycle length and the structure are fixed when the
  # workbook is written; the discount rates and the threshold follow
  # Settings, or the parameters that hold the rates (item 109).
  s <- model$settings
  set_row <- function(name) {
    k <- which(settings$group == "model" & settings$setting == name)
    if (length(k) == 1L) k + 1L else NA_integer_
  }
  r <- max(rows, head_row) + 2L
  .pex_xl_put(sh, r, 1L, txt = "Settings that the live sheets use", style = .pex_xl_style[["bold"]])
  if (model$type != "decision_tree") {
    .pex_xl_put(sh, r + 1L, 1L, txt = paste(
      "The cycle length, the number of cycles and the within-cycle correction are fixed when",
      "the workbook is written; change them in PExEasy and write the workbook again."),
      style = .pex_xl_style[["note"]])
  }
  r <- r + 2L
  put_setting <- function(label, name, value, formula = NA_character_, note = "") {
    .pex_xl_put(sh, r, 1L, txt = label)
    .pex_xl_put(sh, r, 2L, txt = name %||% "")
    .pex_xl_put(sh, r, 5L, num = value, formula = formula, style = .pex_xl_style[["result"]])
    .pex_xl_put(sh, r, 7L, txt = note)
    if (!is.null(name)) .pex_xl_add_name(wb, name, sh$name, r, 5L)
    r <<- r + 1L
  }
  link <- function(setting) {
    k <- set_row(setting)
    if (is.na(k)) NA_character_ else .pex_xl_ref(k, 3L, "Settings", absolute = TRUE)
  }
  tree <- model$type == "decision_tree"
  rate_c <- rate_e <- NA_real_
  if (!tree) {
    put_setting("Cycle length (years)", "cycle_length", prep$h)
    put_setting("Number of cycles", NULL, prep$N)
    rate_formula <- function(k, setting) {
      if (k %in% prep$disc_pars) {
        return(.pex_xl_ref(rows[match(k, p$name)], 3L, absolute = TRUE))
      }
      link(setting)
    }
    rate_c <- if ("discount_costs" %in% prep$disc_pars) {
      p$value[p$name == "discount_costs"]
    } else prep$r_c
    rate_e <- if ("discount_effects" %in% prep$disc_pars) {
      p$value[p$name == "discount_effects"]
    } else prep$r_e
    put_setting("Discount rate of costs (per year)", "pex_disc_costs", rate_c,
                rate_formula("discount_costs", "discount_costs"),
                if ("discount_costs" %in% prep$disc_pars) "the parameter discount_costs" else
                  "Settings: discount_costs")
    put_setting("Discount rate of effects (per year)", "pex_disc_effects", rate_e,
                rate_formula("discount_effects", "discount_effects"),
                if ("discount_effects" %in% prep$disc_pars) "the parameter discount_effects" else
                  "Settings: discount_effects")
    put_setting("Threshold (per QALY)", "pex_threshold", s$wtp, link("wtp"), "Settings: wtp")
    put_setting("Within-cycle correction", NULL, NA_real_)
    .pex_xl_put(sh, r - 1L, 5L, txt = prep$correction)
  } else {
    put_setting("Threshold (per QALY)", "pex_threshold", s$wtp, link("wtp"), "Settings: wtp")
  }
  # The base case's values, as the engine sees them for a strategy.
  env <- new.env(parent = prep$sandbox)
  for (k in seq_len(nrow(p))) assign(p$name[k], used[k], envir = env)
  if (!tree) {
    assign("cycle_length", prep$h, envir = env)
    assign("cycle_in_state", 1, envir = env)
    assign("time_in_state", 0, envir = env)
  }
  for (tn in names(prep$tables)) assign(tn, prep$tables[[tn]], envir = env)
  base <- new.env(parent = emptyenv())
  base$env <- env
  base$xl <- xl
  base$sheet <- sh$name
  base$rows <- stats::setNames(rows, p$name)
  base$tables <- list()
  base$pex_rate_c <- rate_c
  base$pex_rate_e <- rate_e
  base
}

# Live tables ------------------------------------------------------------------------------

# Each table's keys and values, linked to the tables sheet, as named ranges;
# a table with a second key has ranges for each of its values, in increasing
# order, and a range of those values.
.pex_xl_tables <- function(model, prep, wb, base) {
  tb <- model$tables
  if (length(prep$tables) == 0L) return(invisible(NULL))
  sh <- .pex_xl_new(wb, "Live tables",
                    "Live: each table's keys and values, linked to the tables sheet.")
  sh$widths <- c(22, 14, 14, 14)
  r <- .pex_xl_heading(sh, "Live tables", c(
    "Each table's keys and values, linked to the tables sheet.",
    paste("lookup() takes the value of the largest key not above the value looked up;",
          "lookup_linear() draws straight lines between the keys.")))
  x_col <- .pex_xl_col_of(tb, "x")
  y_col <- .pex_xl_col_of(tb, "y")
  by_col <- .pex_xl_col_of(tb, "by")
  out <- list()
  for (nm in names(prep$tables)) {
    t <- prep$tables[[nm]]
    rows_in <- which(tb$name == nm)
    xl <- wb$namer(nm)
    r <- r + 1L
    .pex_xl_put(sh, r, 1L, txt = paste("Table", nm), style = .pex_xl_style[["bold"]])
    r <- r + 1L
    groups <- if (is.null(t$parts)) list(list(t = t, by = NA_real_)) else
      lapply(seq_along(t$parts), function(g) list(t = t$parts[[g]], by = t$by[g]))
    .pex_xl_put(sh, r, 1:3, txt = c(if (is.null(t$parts)) "" else "Second key", "Key", "Value"),
                style = .pex_xl_style[["bold"]])
    ranges <- list()
    by_cells <- integer()
    for (g in seq_along(groups)) {
      part <- groups[[g]]
      src <- rows_in
      if (!is.na(part$by)) src <- rows_in[suppressWarnings(as.numeric(tb$by[rows_in])) == part$by]
      rr <- r + seq_along(src)
      if (!is.na(part$by)) {
        .pex_xl_put(sh, rr[1L], 1L, num = part$by,
                    formula = .pex_xl_ref(src[1L] + 1L, by_col, "tables", absolute = TRUE))
        by_cells <- c(by_cells, rr[1L])
      }
      .pex_xl_put(sh, rr, 2L, num = part$t$x,
                  formula = .pex_xl_ref(src + 1L, x_col, "tables", absolute = TRUE))
      .pex_xl_put(sh, rr, 3L, num = part$t$y,
                  formula = .pex_xl_ref(src + 1L, y_col, "tables", absolute = TRUE))
      suffix <- if (is.na(part$by)) "" else paste0("_", g)
      keys <- wb$namer(paste0(xl, suffix, "_keys"))
      values <- wb$namer(paste0(xl, suffix, "_values"))
      .pex_xl_add_name(wb, keys, sh$name, rr[1L], 2L, rr[length(rr)], 2L)
      .pex_xl_add_name(wb, values, sh$name, rr[1L], 3L, rr[length(rr)], 3L)
      ranges[[g]] <- list(keys = keys, values = values, n = length(rr))
      r <- max(rr)
    }
    if (is.null(t$parts)) {
      out[[nm]] <- ranges[[1L]]
    } else {
      # The second key's values, one per group, in a column of their own for
      # MATCH(): the groups' first rows are not next to each other.
      first <- by_cells[1L]
      cells <- first + seq_along(t$by) - 1L
      .pex_xl_put(sh, first - 1L, 4L, txt = "Second keys", style = .pex_xl_style[["bold"]])
      .pex_xl_put(sh, cells, 4L, num = t$by, formula = paste0("A", by_cells))
      by_name <- wb$namer(paste0(xl, "_second_keys"))
      .pex_xl_add_name(wb, by_name, sh$name, first, 4L, cells[length(cells)], 4L)
      out[[nm]] <- list(by = by_name, groups = ranges)
    }
  }
  base$tables <- out
  invisible(NULL)
}

# Translation contexts --------------------------------------------------------------------

# The context of formulas evaluated once (`cycles` NULL), or on a row of each
# cycle: `cycles` gives the reference of cycle, time and each calculation that
# changes with the time, with "{c}" for the row of the cycle on Live cycles.
.pex_xl_ctx <- function(base, calc_xl = character(), cycles = NULL) {
  list(
    ref = function(nm) {
      if (nm %in% names(base$xl)) return(base$xl[[nm]])
      if (nm %in% names(calc_xl)) return(calc_xl[[nm]])
      if (nm == "cycle_length") return("cycle_length")
      if (nm == "cycle_in_state") return("1")
      if (nm == "time_in_state") return("0")
      if (!is.null(cycles) && nm %in% names(cycles)) return(cycles[[nm]])
      NULL
    },
    table = function(nm) base$tables[[nm]]
  )
}

# The Excel formula of a formula (`where` names it in a message), with "{c}"
# replaced by each of the rows `rows` when given.
.pex_xl_translate <- function(expr, ctx, where, rows = NULL) {
  f <- tryCatch(.pex_xl_formula(expr, ctx), error = function(err) {
    stop("pex_write_xlsx(live = TRUE): ", where, ": ", conditionMessage(err), call. = FALSE)
  })
  if (is.null(rows)) return(f)
  if (!grepl("{c}", f, fixed = TRUE)) return(rep(f, length(rows)))
  parts <- strsplit(paste0(f, "\r"), "{c}", fixed = TRUE)[[1L]]
  parts[length(parts)] <- sub("\r$", "", parts[length(parts)])
  vapply(as.character(rows), function(r) paste(parts, collapse = r), "", USE.NAMES = FALSE)
}

# Live calculations and Live cycles ------------------------------------------------------

# The calculations that do not change with the time, as named cells, and a
# list of the others, which Live cycles holds. Gives the Excel names of the
# former and evaluates them into `base$env`.
.pex_xl_calculations <- function(model, prep, wb, base) {
  calc <- model$calculations
  base$calc_xl <- character()
  if (nrow(calc) == 0L) return(invisible(NULL))
  sh <- .pex_xl_new(wb, "Live calculations", "Live: each calculation as an Excel formula.")
  sh$widths <- c(24, 50, 16, 70)
  r <- .pex_xl_heading(sh, "Live calculations", c(
    "Each calculation as written in PExEasy and as an Excel formula.",
    "A calculation that changes with the cycle has a column on Live cycles."))
  r <- r + 1L
  .pex_xl_put(sh, r, 1:4, txt = c("Calculation", "Formula in PExEasy", "Value", "Excel formula"),
              style = .pex_xl_style[["bold"]])
  td <- prep$calc_td %||% rep(FALSE, nrow(calc))
  ctx <- .pex_xl_ctx(base)
  row_of <- stats::setNames(r + seq_len(nrow(calc)), calc$name)
  # Names first, so that a calculation can use one listed after it.
  for (k in which(!td)) base$calc_xl[[calc$name[k]]] <- wb$namer(calc$name[k])
  ctx <- .pex_xl_ctx(base, base$calc_xl)
  for (k in prep$calc_order) {
    if (td[k]) next
    nm <- calc$name[k]
    v <- .pex_eval(prep$calc_expr[[k]], base$env, 1L, prep$calc_where[k])
    assign(nm, v, envir = base$env)
    f <- .pex_xl_translate(prep$calc_expr[[k]], ctx, prep$calc_where[k])
    .pex_xl_put(sh, row_of[[nm]], 3L, num = v, formula = f, style = .pex_xl_style[["result"]])
    .pex_xl_put(sh, row_of[[nm]], 4L, txt = paste0("=", f))
    .pex_xl_add_name(wb, base$calc_xl[[nm]], sh$name, row_of[[nm]], 3L)
  }
  .pex_xl_put(sh, row_of, 1L, txt = calc$name)
  .pex_xl_put(sh, row_of, 2L, txt = calc$expression)
  .pex_xl_put(sh, row_of[td], 3L, txt = "each cycle", style = .pex_xl_style[["note"]])
  base$calc_sheet <- sh
  base$calc_rows <- row_of
  invisible(NULL)
}

# Live cycles: each cycle's number, time, discount time and factors, the
# weights of the within-cycle correction (Simpson's rule) and the calculations
# that change with the time. Its rows start at `base$cyc_first` for cycle 1.
.pex_xl_cycles <- function(model, prep, wb, base) {
  sh <- .pex_xl_new(wb, "Live cycles", paste(
    "Live: each cycle's time and discount factors, and the calculations that change with",
    "the cycle."))
  N <- prep$N
  h <- prep$h
  r <- .pex_xl_heading(sh, "Live cycles", c(
    "Each cycle's time, discount factors and the calculations that change with the cycle.",
    paste("A cycle's time is the time at its start; a discount factor is (1 + rate) to the",
          "power of minus the discount time.")))
  head <- r + 1L
  first <- head + 1L
  rows <- first + seq_len(N) - 1L
  base$cyc_first <- first
  base$cyc_sheet <- sh$name
  simpson <- identical(prep$correction, "simpson")
  calc <- model$calculations
  td <- which(prep$calc_td)
  cols <- c("Cycle", "Time", "Discount time", "Discount factor (costs)",
            "Discount factor (effects)", if (simpson) c("Weight at the start", "Weight at the end"),
            calc$name[td])
  .pex_xl_put(sh, head, seq_along(cols), txt = cols, style = .pex_xl_style[["header"]])
  sh$widths <- c(8, 12, 14, 16, 16, if (simpson) c(12, 12), rep(16, length(td)))
  cyc <- seq_len(N)
  time <- (cyc - 1) * h
  .pex_xl_put(sh, rows, 1L, num = cyc)
  .pex_xl_put(sh, rows, 2L, num = time, formula = paste0("(A", rows, "-1)*cycle_length"))
  # The discount time (D09): the cycle's start, middle or end, or that of the
  # year it starts in.
  s <- model$settings
  at <- c(start = 0, middle = 0.5, end = 1)[[s$discount_timing]]
  by_year <- .pex_discount_by_year(s)
  dt_formula <- if (by_year) {
    paste0("INT((A", rows, "-1)*cycle_length+1E-9)", if (at != 0) paste0("+", at))
  } else if (at == 0) {
    paste0("(A", rows, "-1)*cycle_length")
  } else {
    paste0("(A", rows, "-1+", at, ")*cycle_length")
  }
  .pex_xl_put(sh, rows, 3L, num = prep$disc_times, formula = dt_formula)
  df_formula <- function(rate_name, after_rates) {
    if (all(is.na(prep$disc_after))) return(paste0("(1+", rate_name, ")^(-C", rows, ")"))
    rates <- c(rate_name, vapply(rep_len(after_rates, length(prep$disc_after)), function(v) {
      if (is.na(v)) NA_character_ else .pex_xl_num(v)
    }, ""))
    for (k in seq_along(rates)[-1L]) if (is.na(rates[k])) rates[k] <- rates[k - 1L]
    starts <- c(0, prep$disc_after)
    ends <- c(prep$disc_after, Inf)
    terms <- vapply(seq_along(rates), function(k) {
      span <- if (is.finite(ends[k])) paste0("MIN(C{r},", .pex_xl_num(ends[k]), ")") else "C{r}"
      paste0("(1+", rates[k], ")^(-MAX(", span, "-", .pex_xl_num(starts[k]), ",0))")
    }, "")
    vapply(rows, function(r) gsub("{r}", r, paste(terms, collapse = "*"), fixed = TRUE), "")
  }
  rate_c <- get("pex_rate_c", envir = base)
  rate_e <- get("pex_rate_e", envir = base)
  df_c <- .pex_discount_factors(rate_c, prep$disc_times, prep$disc_after, prep$r_c_after)
  df_e <- .pex_discount_factors(rate_e, prep$disc_times, prep$disc_after, prep$r_e_after)
  .pex_xl_put(sh, rows, 4L, num = df_c, formula = df_formula("pex_disc_costs", prep$r_c_after),
              style = .pex_xl_style[["prob"]])
  .pex_xl_put(sh, rows, 5L, num = df_e, formula = df_formula("pex_disc_effects", prep$r_e_after),
              style = .pex_xl_style[["prob"]])
  base$df_c <- df_c
  base$df_e <- df_e
  col <- 6L
  if (simpson) {
    w <- .pex_cycle_weights("simpson", N)
    .pex_xl_put(sh, rows, 6L, num = w[, 1L])
    .pex_xl_put(sh, rows, 7L, num = w[, 2L])
    base$w_cols <- c(6L, 7L)
    col <- 8L
  }
  # The calculations that change with the time, evaluated as the engine does
  # for a block of cycles, and their references on the cycles' rows.
  cenv <- new.env(parent = base$env)
  assign("cycle", as.double(cyc), envir = cenv)
  assign("time", time, envir = cenv)
  td_cols <- stats::setNames(col + seq_along(td) - 1L, calc$name[td])
  prefix <- .pex_xl_sheet_name(sh$name)
  refs <- c(cycle = paste0(prefix, "!$A{c}"), time = paste0(prefix, "!$B{c}"))
  for (nm in names(td_cols)) {
    refs[[nm]] <- paste0(prefix, "!$", .pex_xlsx_columns(td_cols[[nm]]), "{c}")
  }
  local_refs <- sub(paste0("^", gsub("([][{}()+*.^$|?\\\\])", "\\\\\\1", prefix), "!"), "",
                    refs)
  names(local_refs) <- names(refs)
  ctx_here <- .pex_xl_ctx(base, base$calc_xl, local_refs)
  for (k in prep$calc_order) {
    if (!prep$calc_td[k]) next
    nm <- calc$name[k]
    v <- .pex_eval(prep$calc_expr[[k]], cenv, N, prep$calc_where[k], n_runs = 1L)
    assign(nm, v, envir = cenv)
    f <- .pex_xl_translate(prep$calc_expr[[k]], ctx_here, prep$calc_where[k], rows)
    .pex_xl_put(sh, rows, td_cols[[nm]], num = v, formula = f)
    if (!is.null(base$calc_sheet)) {
      .pex_xl_put(base$calc_sheet, base$calc_rows[[nm]], 4L, txt = paste0("=", f[1L]))
      .pex_xl_put(base$calc_sheet, base$calc_rows[[nm]], 3L,
                  txt = paste0("each cycle: Live cycles, column ", .pex_xlsx_columns(td_cols[[nm]])),
                  style = .pex_xl_style[["note"]])
    }
  }
  base$cenv <- cenv
  base$cyc_refs <- refs
  base$cyc_rows <- rows
  invisible(NULL)
}

# Markov models ---------------------------------------------------------------------------

.pex_xl_markov <- function(model, prep, wb, base) {
  .pex_xl_calculations(model, prep, wb, base)
  .pex_xl_cycles(model, prep, wb, base)
  if (model$type == "psm") .pex_xl_boundaries(model, prep, wb, base)
  out <- lapply(seq_len(prep$K), function(s) .pex_xl_markov_strategy(model, prep, wb, base, s))
  .pex_xl_results(model, prep, wb, base, out)
}

# A sum of terms as a formula: "0" when there are none.
.pex_xl_sum <- function(terms) if (length(terms)) paste(terms, collapse = "+") else "0"

# The sheet of strategy `s` of a Markov model: its results, its transitions
# and values that stay the same every cycle, and a row per cycle with the
# trace (the shares at the cycle's end), the people counted in each state, the
# transitions and values that change with the cycle, and the cycle's values,
# undiscounted and discounted. Gives where its totals are and their values.
.pex_xl_markov_strategy <- function(model, prep, wb, base, s) {
  st <- prep$strat[[s]]
  S <- prep$S
  N <- prep$N
  states <- prep$states
  cats <- prep$cats
  outs <- prep$outs
  n_cat <- length(cats)
  n_out <- length(outs)
  sh <- .pex_xl_new(wb, paste(.pex_xl_live_name, st$name), paste0(
    "Live: strategy ", .pex_q(st$name), ": its ", if (prep$type == "psm") "survival curves" else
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
          "cycles; the others are in the blocks above it.")))
  ctx1 <- .pex_xl_ctx(base, base$calc_xl)
  ctxc <- .pex_xl_ctx(base, base$calc_xl, base$cyc_refs)
  crow <- base$cyc_rows
  cyc_col <- function(col) paste0(.pex_xl_sheet_name(base$cyc_sheet), "!$", col, crow)
  dfc_ref <- cyc_col("D")
  dfe_ref <- cyc_col("E")
  eval1 <- function(cl) .pex_eval(cl$expr, base$env, 1L, cl$where)
  evalN <- function(cl) .pex_eval(cl$expr, base$cenv, N, cl$where, n_runs = 1L)
  # A partitioned survival model takes the cohort's shares from its curves,
  # one per alive state, at each cycle's end (boundary).
  psm <- prep$type == "psm"
  alive_states <- which(!prep$dead)
  dead_state <- which(prep$dead)
  J <- length(alive_states)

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
  r_cyc <- r_next
  r0 <- r_cyc + 2L
  rows <- r0 + seq_len(N)
  sh$widths <- c(24, rep(14, max(S + 2L, 3L)))

  Ps <- matrix(0, S, S)
  defined <- matrix(FALSE, S, S)
  td_cells <- list()
  matrix_ref <- function(i, j) .pex_xl_ref(tr_rows[i], 1L + j, absolute = TRUE)
  if (psm) {
    .pex_xl_put(sh, r_tr, 1L, txt = paste("Survival curves: the share of the cohort in each alive",
                                          "state or a later one, at the end of each cycle"),
                style = bold)
    .pex_xl_put(sh, r_tr + 1L, 1:2, txt = c("Curve of", "Formula in PExEasy"), style = bold)
    cv <- model$curves
    .pex_xl_put(sh, tr_rows[seq_len(J)], 1L, txt = states[alive_states])
    .pex_xl_put(sh, tr_rows[seq_len(J)], 2L,
                txt = cv$expression[match(paste(st$name, states[alive_states]),
                                          paste(cv$strategy, cv$state))])
  } else {
    # Transitions: each row of the matrix, its static cells as formulas, its
    # complement and its check; a row that changes with the cycle has its
    # cells that change, and its complement, in columns of the cycles' table.
    .pex_xl_put(sh, r_tr, 1L, txt = "Transitions in a cycle (rows: from; columns: to)",
                style = bold)
    .pex_xl_put(sh, r_tr + 1L, seq_len(S + 2L), txt = c("From", states, "Check"), style = bold)
    .pex_xl_put(sh, tr_rows, 1L, txt = states)
    for (cl in st$cells) {
      defined[cl$i, cl$j] <- TRUE
      if (cl$comp) next
      if (cl$td) {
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
      if (st$row_td[i]) {
        for (j in which(defined[i, ])) {
          if (any(vapply(td_cells, \(cl) cl$i == i && cl$j == j, TRUE)) || identical(comp_j, j)) {
            .pex_xl_put(sh, tr_rows[i], 1L + j, txt = if (identical(comp_j, j)) "each cycle (C)"
                        else "each cycle", style = note)
          }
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
      ok <- min(Ps[i, ]) >= -.pex_tol_cell && max(Ps[i, ]) <= 1 + .pex_tol_cell &&
        abs(sum(Ps[i, ]) - 1) <= .pex_tol_row
      .pex_xl_put(sh, tr_rows[i], S + 2L, txt = if (ok) "OK" else "Check this row",
                  formula = .pex_xl_row_check(cells, "\"OK\"", "\"Check this row\""))
    }
  }

  # Values of each state that stay the same every cycle.
  .pex_xl_put(sh, r_val, 1L, txt = paste("Values of a person in each state for a cycle",
                                         "(utilities per year; costs as their unit says)"),
              style = bold)
  .pex_xl_put(sh, r_val + 1L, seq_len(S + 1L), txt = c("Value", states), style = bold)
  .pex_xl_put(sh, val_rows, 1L, txt = kind_labels)
  value_block <- function(cells_by_kind, block_rows) {
    V <- lapply(cells_by_kind, function(cells) {
      v <- list(static = rep(NA_real_, S), td = vector("list", S), cell = vector("list", S))
      for (cl in cells) {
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
        if (cl$td) {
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
  if (psm) entry_states <- intersect(entry_states, dead_state)
  arr_cols <- stats::setNames(take(length(entry_states)), entry_states)
  td_tr_cols <- take(length(td_cells))
  comp_rows <- which(st$row_td & !is.na(st$comp_col))
  comp_cols <- stats::setNames(take(length(comp_rows)), comp_rows)
  check_col <- if (any(st$row_td)) take(1L) else integer()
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
  header <- c("Cycle", "Time",
              if (psm) c(paste("Curve of", states[alive_states]),
                         paste("Curve of", states[alive_states], "(0 to 1)"),
                         paste("Alive in", states[alive_states], "or later"), "Curves to check"),
              paste("In", states), paste("Counted in", states),
              paste("Entering", states[entry_states]),
              vapply(td_cells, \(cl) paste(states[cl$i], "to", states[cl$j]), ""),
              paste(states[comp_rows], "to", states[st$comp_col[comp_rows]], "(C)"),
              if (length(check_col)) "Rows to check",
              vapply(td_values, function(x) {
                lab <- if (x$set == "sv") kind_labels[x$k] else
                  c("QALYs", paste("Cost", cats), outs)[x$k]
                paste0(lab, if (x$set == "ev") " on entering " else " in ", states[x$j])
              }, ""),
              out_labels, paste(out_labels, "(discounted)"))
  .pex_xl_put(sh, r_cyc, 1L, style = bold,
              txt = "Each cycle (the trace is the cohort's shares at the end of the cycle)")
  .pex_xl_put(sh, r_cyc + 1L, seq_along(header), txt = header, style = .pex_xl_style[["header"]])
  sh$widths <- c(24, rep(14, length(header) - 1L))
  .pex_xl_put(sh, r0, 1L, num = 0)
  .pex_xl_put(sh, rows, 1L, num = seq_len(N))
  .pex_xl_put(sh, rows, 2L, num = (seq_len(N) - 1) * prep$h, formula = cyc_col("B"))
  col_ref <- function(col, rr) paste0("$", .pex_xlsx_columns(col), rr)

  # Transitions that change with the cycle, and the complements of their rows.
  Ptd <- lapply(td_cells, evalN)
  for (q in seq_along(td_cells)) {
    cl <- td_cells[[q]]
    .pex_xl_put(sh, rows, td_tr_cols[q], num = Ptd[[q]], style = prob,
                formula = .pex_xl_translate(cl$expr, ctxc, cl$where, crow))
  }
  # Each cycle's matrix as R values: P[[t]], from the static cells, the cells
  # that change and the complements.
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
  # The reference of transition i -> j on the cycles' rows `rr`, NULL if none.
  p_ref <- function(i, j) {
    if (!defined[i, j]) return(NULL)
    q <- which(vapply(td_cells, \(cl) cl$i == i && cl$j == j, TRUE))
    if (length(q)) return(col_ref(td_tr_cols[q], rows))
    if (st$row_td[i] && identical(st$comp_col[i], j)) {
      return(col_ref(comp_cols[[as.character(i)]], rows))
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
    td_rows <- which(st$row_td)
    f <- vapply(seq_len(N), function(t) {
      .pex_xl_sum(vapply(td_rows, function(i) {
        cells <- unlist(lapply(which(defined[i, ]), \(j) p_ref(i, j)[t]))
        .pex_xl_row_check(cells, "0", "1")
      }, ""))
    }, "")
    bad <- vapply(Pt, function(m) {
      sum(vapply(td_rows, function(i) {
        !(min(m[i, ]) >= -.pex_tol_cell && max(m[i, ]) <= 1 + .pex_tol_cell &&
            abs(sum(m[i, ]) - 1) <= .pex_tol_row)
      }, TRUE))
    }, 0)
    .pex_xl_put(sh, rows, check_col, num = bad, formula = f)
  }

  # The trace: the starting shares, then each cycle's shares from the last;
  # or, in a partitioned survival model, the shares from the curves.
  prev_ref <- function(j) paste0(.pex_xlsx_columns(trace_cols[j]), rows - 1L)
  here_ref <- function(j) paste0(.pex_xlsx_columns(trace_cols[j]), rows)
  if (psm) {
    trace <- .pex_xl_psm_trace(prep, st, base, sh, r0, rows, curve_cols, clamp_cols, lim_cols,
                               curve_check_col, trace_cols, alive_states, dead_state)
    m0 <- trace[1L, ]
    bad <- attr(trace, "bad")
  } else {
    m0 <- .pex_xl_start(model, prep, st, base, sh, r0, trace_cols, ctx1)
    trace <- matrix(0, N + 1L, S)
    trace[1L, ] <- m0
    for (t in seq_len(N)) {
      m <- 0 * m0
      for (i in seq_len(S)) m <- m + trace[t, i] * Pt[[t]][i, ]
      trace[t + 1L, ] <- m
    }
    for (j in seq_len(S)) {
      from <- which(defined[, j])
      terms <- lapply(from, function(i) paste0(prev_ref(i), "*", p_ref(i, j)))
      f <- if (length(terms)) do.call(paste, c(terms, sep = "+")) else rep("0", N)
      .pex_xl_put(sh, rows, trace_cols[j], num = trace[-1L, j], formula = f, style = prob)
    }
  }
  # The people counted in each state in each cycle (the within-cycle correction).
  before <- trace[-(N + 1L), , drop = FALSE]
  after <- trace[-1L, , drop = FALSE]
  w <- .pex_cycle_weights(prep$correction, N)
  occ <- switch(prep$correction, start = before, end = after,
                trapezoid = (before + after) * 0.5, before * w[, 1L] + after * w[, 2L])
  for (j in seq_len(S)) {
    f <- switch(prep$correction,
                start = prev_ref(j), end = here_ref(j),
                trapezoid = paste0("(", prev_ref(j), "+", here_ref(j), ")*0.5"),
                paste0(prev_ref(j), "*", cyc_col(.pex_xlsx_columns(base$w_cols[1L])), "+",
                       here_ref(j), "*", cyc_col(.pex_xlsx_columns(base$w_cols[2L]))))
    .pex_xl_put(sh, rows, occ_cols[j], num = occ[, j], formula = f, style = prob)
  }
  occ_ref <- function(j) paste0("$", .pex_xlsx_columns(occ_cols[j]), rows)
  # Arrivals: everyone in a state at the cycle's end but those who stayed.
  arr <- matrix(0, N, S)
  for (j in entry_states) {
    if (psm) {
      arr[, j] <- trace[-1L, j] - trace[-(N + 1L), j]
      f <- paste0(here_ref(j), "-", prev_ref(j))
      .pex_xl_put(sh, rows, arr_cols[[as.character(j)]], num = arr[, j], formula = f, style = prob)
      next
    }
    pjj <- vapply(Pt, \(m) m[j, j], 0)
    arr[, j] <- trace[-1L, j] - trace[-(N + 1L), j] * pjj
    stay <- p_ref(j, j)
    f <- if (is.null(stay)) here_ref(j) else paste0(here_ref(j), "-", prev_ref(j), "*", stay)
    .pex_xl_put(sh, rows, arr_cols[[as.character(j)]], num = arr[, j], formula = f, style = prob)
  }
  arr_ref <- function(j) paste0("$", .pex_xlsx_columns(arr_cols[[as.character(j)]]), rows)

  # Values that change with the cycle.
  for (q in seq_along(td_values)) {
    x <- td_values[[q]]
    set <- if (x$set == "sv") sv else ev
    cl <- set[[x$k]]$cell[[x$j]]
    .pex_xl_put(sh, rows, tdv_cols[q], num = set[[x$k]]$td[[x$j]], style = kind_style(x$k),
                formula = .pex_xl_translate(cl$expr, ctxc, cl$where, crow))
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
  # A cycle's value of kind k: the people counted times the state values,
  # times the length of the cycle where `per_year`, plus arrivals times the
  # values on entry (kind `ek` of the entry values).
  value_of <- function(k, per_year, ek) {
    terms <- list()
    num <- 0
    for (j in seq_len(S)) {
      v <- v_ref(sv, "sv", k, j, val_rows)
      if (is.null(v)) next
      terms[[length(terms) + 1L]] <- paste0(occ_ref(j), "*", v$ref)
      num <- num + occ[, j] * v$num
    }
    used <- length(terms) > 0L
    f <- if (used) do.call(paste, c(terms, sep = "+")) else rep("0", N)
    if (used && per_year) {
      f <- paste0("(", f, ")*cycle_length")
      num <- num * prep$h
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
    u <- paste0("$", .pex_xlsx_columns(und_cols[[label]]), rows)
    und[[label]] <<- x$num
    dis[[label]] <<- if (disc) x$num * df else x$num
    .pex_xl_put(sh, rows, dis_cols[[label]], num = dis[[label]], style = label_style(label),
                formula = if (disc) paste0(u, "*", df_ref) else u)
  }
  put_value("QALYs", value_of(1L, TRUE, 1L), TRUE, dfe_ref, base$df_e)
  alive <- which(!prep$dead)
  ly <- list(f = if (length(alive)) paste0("(", do.call(paste, c(lapply(alive, occ_ref), sep = "+")),
                                           ")*cycle_length") else rep("0", N),
             num = if (length(alive)) rowSums(occ[, alive, drop = FALSE]) * prep$h else rep(0, N))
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
        terms <- c(terms, paste0(.pex_xlsx_columns(trace_cols[j]), r0, "*",
                                 .pex_xl_ref(bv_rows[k], 1L + j, absolute = TRUE)))
        v0 <- v0 + m0[j] * bv[[k]]$static[j]
      }
      if (!length(terms)) next
      label <- out_labels[k + (k > 1L)]
      start[[label]] <- v0
      .pex_xl_put(sh, r0, und_cols[[label]], num = v0, formula = .pex_xl_sum(terms),
                  style = label_style(label))
      .pex_xl_put(sh, r0, dis_cols[[label]], num = v0, style = label_style(label),
                  formula = paste0(.pex_xlsx_columns(und_cols[[label]]), r0))
    }
  }
  # Costs: the categories that the perspective counts (D278).
  counted <- which(prep$cat_w > 0)
  und$Costs <- Reduce(`+`, und[cat_labels[counted]], rep(0, N))
  dis$Costs <- Reduce(`+`, dis[cat_labels[counted]], rep(0, N))
  start[["Costs"]] <- sum(start[cat_labels[counted]])
  for (d in list(list(cols = und_cols, num = und$Costs), list(cols = dis_cols, num = dis$Costs))) {
    refs <- lapply(counted, \(c) paste0("$", .pex_xlsx_columns(d$cols[[cat_labels[c]]]), rows))
    f <- if (length(refs)) do.call(paste, c(refs, sep = "+")) else rep("0", N)
    .pex_xl_put(sh, rows, d$cols[["Costs"]], num = d$num, formula = f,
                style = .pex_xl_style[["money"]])
  }
  if (start[["Costs"]] != 0 || st$has_bv) {
    refs <- paste0(.pex_xlsx_columns(vapply(cat_labels[counted], \(l) und_cols[[l]], 0L)), r0)
    .pex_xl_put(sh, r0, und_cols[["Costs"]], num = start[["Costs"]], formula = .pex_xl_sum(refs),
                style = .pex_xl_style[["money"]])
    refs <- paste0(.pex_xlsx_columns(vapply(cat_labels[counted], \(l) dis_cols[[l]], 0L)), r0)
    .pex_xl_put(sh, r0, dis_cols[["Costs"]], num = start[["Costs"]], formula = .pex_xl_sum(refs),
                style = .pex_xl_style[["money"]])
  }

  # Totals: each column summed over the start and the cycles; the costs, the
  # categories that the perspective counts.
  col_sum <- function(col) paste0("SUM(", .pex_xlsx_columns(col), r0, ":", .pex_xlsx_columns(col),
                                  max(rows), ")")
  .pex_xl_put(sh, r_res, 1:3, txt = c("Results", "Discounted", "Undiscounted"), style = bold)
  .pex_xl_put(sh, res_rows, 1L, txt = res_labels)
  tot <- matrix(NA_real_, length(res_labels), 2L, dimnames = list(res_labels, NULL))
  for (k in seq_along(res_labels)[-1L]) {
    lab <- res_labels[k]
    tot[k, ] <- c(start[[lab]] + sum(dis[[lab]]), start[[lab]] + sum(und[[lab]]))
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
  static_bad <- if (psm) 0 else sum(vapply(which(!st$row_td), function(i) {
    !(min(Ps[i, ]) >= -.pex_tol_cell && max(Ps[i, ]) <= 1 + .pex_tol_cell &&
        abs(sum(Ps[i, ]) - 1) <= .pex_tol_row)
  }, TRUE))
  list(sheet = sh$name, rows = stats::setNames(res_rows, res_labels), totals = tot,
       bad = static_bad + if (length(check_col) || psm) sum(bad) else 0,
       check = if (psm) {
         paste0("SUM(", .pex_xl_sheet_name(sh$name), "!", .pex_xlsx_columns(curve_check_col), r0, ":",
                .pex_xlsx_columns(curve_check_col), max(rows), ")")
       } else if (length(check_col)) {
         paste0("SUM(", .pex_xl_sheet_name(sh$name), "!", .pex_xlsx_columns(check_col), min(rows),
                ":", .pex_xlsx_columns(check_col), max(rows), ")")
       },
       check_static = if (!psm) {
         paste0("COUNTIF(", .pex_xl_sheet_name(sh$name), "!", .pex_xlsx_columns(S + 2L),
                min(tr_rows), ":", .pex_xlsx_columns(S + 2L), max(tr_rows), ",\"Check this row\")")
       },
       trace = trace, und = und, dis = dis, start = start)
}

# The formula of a check of a row of probabilities (cells, as references):
# none below 0 or above 1 beyond the tolerances, adding up to 1; `ok` and
# `bad` are the results (as formulas).
.pex_xl_row_check <- function(cells, ok, bad) {
  x <- paste(cells, collapse = ",")
  paste0("IF(AND(MIN(", x, ")>=-1E-9,MAX(", x, ")<=1+1E-9,ABS(SUM(", x, ")-1)<=1E-6),", ok, ",",
         bad, ")")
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

# Live results ------------------------------------------------------------------------------

# Each strategy's totals, the comparison with the comparator at the threshold,
# and the checks of the transitions.
.pex_xl_results <- function(model, prep, wb, base, out) {
  sh <- .pex_xl_new(wb, "Live results", paste(
    "Live: each strategy's results and the comparison with the comparator, from the",
    "strategies' live sheets, and the checks of the transitions."))
  sh$widths <- c(26, 16, 14, 14, 16, 14, 14, 18)
  r <- .pex_xl_heading(sh, "Live results", c(
    "Each strategy's results from its live sheet, and the comparison with the comparator.",
    "The threshold is on Live parameters (Settings: wtp)."))
  bold <- .pex_xl_style[["bold"]]
  res <- .pex_xl_style[["result"]]
  r <- r + 1L
  .pex_xl_put(sh, r, 1:8, style = .pex_xl_style[["header"]],
              txt = c("Strategy", "Costs", "QALYs", "Life years", "Costs (undiscounted)",
                                 "QALYs (undiscounted)", "Life years (undiscounted)",
                                 "Net monetary benefit"))
  K <- length(out)
  rows <- r + seq_len(K)
  wtp <- model$settings$wtp
  for (s in seq_len(K)) {
    o <- out[[s]]
    ref <- function(label, col) paste0(.pex_xl_sheet_name(o$sheet), "!$", col, "$", o$rows[[label]])
    .pex_xl_put(sh, rows[s], 1L, txt = prep$strategies[s])
    .pex_xl_put(sh, rows[s], 2:4, num = o$totals[c("Costs", "QALYs", "Life years"), 1L],
                formula = c(ref("Costs", "B"), ref("QALYs", "B"), ref("Life years", "B")),
                style = .pex_xl_style[c("result_money", "result_value", "result_value")])
    .pex_xl_put(sh, rows[s], 5:7, num = o$totals[c("Costs", "QALYs", "Life years"), 2L],
                formula = c(ref("Costs", "C"), ref("QALYs", "C"), ref("Life years", "C")),
                style = .pex_xl_style[c("money", "value", "value")])
    .pex_xl_put(sh, rows[s], 8L, num = o$totals["QALYs", 1L] * wtp - o$totals["Costs", 1L],
                formula = paste0("C", rows[s], "*pex_threshold-B", rows[s]),
                style = .pex_xl_style[["money"]])
  }
  comp <- .pex_comparator(model)
  ref_s <- match(comp, prep$strategies)
  others <- setdiff(seq_len(K), ref_s)
  r <- max(rows) + 2L
  if (length(others)) {
    .pex_xl_put(sh, r, 1L, txt = paste("Compared with", comp), style = bold)
    .pex_xl_put(sh, r + 1L, 1:5, txt = c("Strategy", "Incremental costs", "Incremental QALYs",
                                         "ICER", "Incremental net monetary benefit"), style = bold)
    cr <- r + 1L + seq_along(others)
    for (q in seq_along(others)) {
      s <- others[q]
      dc <- out[[s]]$totals["Costs", 1L] - out[[ref_s]]$totals["Costs", 1L]
      de <- out[[s]]$totals["QALYs", 1L] - out[[ref_s]]$totals["QALYs", 1L]
      .pex_xl_put(sh, cr[q], 1L, txt = prep$strategies[s])
      .pex_xl_put(sh, cr[q], 2L, num = dc, formula = paste0("B", rows[s], "-B", rows[ref_s]),
                  style = .pex_xl_style[["money"]])
      .pex_xl_put(sh, cr[q], 3L, num = de, formula = paste0("C", rows[s], "-C", rows[ref_s]),
                  style = .pex_xl_style[["value"]])
      same <- (dc > 0 && de > 0) || (dc < 0 && de < 0)
      .pex_xl_put(sh, cr[q], 4L, num = if (same) dc / de else NA_real_,
                  style = .pex_xl_style[["money"]],
                  txt = if (same) NA_character_ else "-",
                  formula = paste0("IF(OR(AND(B", cr[q], ">0,C", cr[q], ">0),AND(B", cr[q], "<0,C",
                                   cr[q], "<0)),B", cr[q], "/C", cr[q], ",\"-\")"))
      .pex_xl_put(sh, cr[q], 5L, num = wtp * de - dc,
                  formula = paste0("pex_threshold*C", cr[q], "-B", cr[q]),
                  style = .pex_xl_style[["result_money"]])
    }
    r <- max(cr) + 2L
  }
  if (nrow(model$subgroups %||% data.frame()) > 0L) {
    .pex_xl_put(sh, r, 1L, style = .pex_xl_style[["note"]], txt = paste(
      "The base case, as pex_run() gives it: the subgroups' changes are not in the live sheets;",
      "pex_run_subgroups() and the app's Subgroups tab give each subgroup's results."))
    r <- r + 2L
  }
  .pex_xl_put(sh, r, 1L, txt = "Checks", style = bold)
  checks <- unlist(lapply(out, function(o) c(o$check_static, o$check)))
  .pex_xl_put(sh, r + 1L, 1L, txt = "Rows of transitions to check")
  bad <- sum(vapply(out, `[[`, 0, "bad"))
  .pex_xl_put(sh, r + 1L, 2L, num = bad, formula = .pex_xl_sum(checks))
  .pex_xl_put(sh, r + 2L, 1L, txt = if (bad == 0) "All rows of transitions add up to 1" else
    paste("Some rows of transitions are not probabilities that add up to 1:",
          "see Check and Rows to check on the strategies' sheets"),
              formula = paste0("IF(B", r + 1L, "=0,\"All rows of transitions add up to 1\",",
                               "\"Some rows of transitions are not probabilities that add up to 1:",
                               " see Check and Rows to check on the strategies' sheets\")"))
  invisible(NULL)
}

# Partitioned survival models ---------------------------------------------------------------

# Live boundaries: the curves of a partitioned survival model are evaluated
# at the end of each cycle, with `cycle` the number of cycles completed (0 to
# the number of cycles) and `time` its time; so are the calculations that
# change with the time, again, for the curves.
.pex_xl_boundaries <- function(model, prep, wb, base) {
  sh <- .pex_xl_new(wb, "Live boundaries", paste(
    "Live: the end of each cycle, where the survival curves are evaluated, and the",
    "calculations that change with the time there."))
  N <- prep$N
  r <- .pex_xl_heading(sh, "Live boundaries", c(
    paste("The survival curves are evaluated at the end of each cycle: cycle is the number of",
          "cycles completed and time its time in years."),
    "The calculations that change with the time are evaluated here again for the curves."))
  head <- r + 1L
  rows <- head + 1L + 0:N
  calc <- model$calculations
  td <- which(prep$calc_td)
  .pex_xl_put(sh, head, seq_len(2L + length(td)),
              txt = c("Cycles completed", "Time", calc$name[td]), style = .pex_xl_style[["bold"]])
  sh$widths <- c(16, 12, rep(16, length(td)))
  e <- 0:N
  .pex_xl_put(sh, rows, 1L, num = e)
  .pex_xl_put(sh, rows, 2L, num = e * prep$h, formula = paste0("A", rows, "*cycle_length"))
  benv <- new.env(parent = base$env)
  assign("cycle", as.double(e), envir = benv)
  assign("time", e * prep$h, envir = benv)
  cols <- stats::setNames(2L + seq_along(td), calc$name[td])
  prefix <- paste0(.pex_xl_sheet_name(sh$name), "!")
  refs <- c(cycle = paste0(prefix, "$A{c}"), time = paste0(prefix, "$B{c}"))
  local <- c(cycle = "$A{c}", time = "$B{c}")
  for (nm in names(cols)) {
    refs[[nm]] <- paste0(prefix, "$", .pex_xlsx_columns(cols[[nm]]), "{c}")
    local[[nm]] <- paste0("$", .pex_xlsx_columns(cols[[nm]]), "{c}")
  }
  ctx_here <- .pex_xl_ctx(base, base$calc_xl, local)
  for (k in prep$calc_order) {
    if (!prep$calc_td[k]) next
    nm <- calc$name[k]
    v <- .pex_eval(prep$calc_expr[[k]], benv, N + 1L, prep$calc_where[k], n_runs = 1L)
    assign(nm, v, envir = benv)
    .pex_xl_put(sh, rows, cols[[nm]], num = v,
                formula = .pex_xl_translate(prep$calc_expr[[k]], ctx_here, prep$calc_where[k], rows))
  }
  base$benv <- benv
  base$bnd_refs <- refs
  base$bnd_rows <- rows
  invisible(NULL)
}

# A partitioned survival model's trace (boundaries 0 to N, a row each): each
# curve as its formula gives it, held between 0 and 1, lowered to the lowest
# later curve, and the shares: the first alive state its curve, each later
# one its curve minus the one before, the dead state 1 minus the last. A
# column counts the curves to check: outside 0 to 1, or going up. Gives the
# trace, with the counts as its attribute "bad".
.pex_xl_psm_trace <- function(prep, st, base, sh, r0, rows, curve_cols, clamp_cols, lim_cols,
                              check_col, trace_cols, alive_states, dead_state) {
  N <- prep$N
  J <- length(alive_states)
  all_rows <- c(r0, rows)
  ctx <- .pex_xl_ctx(base, base$calc_xl, base$bnd_refs)
  cell <- function(cols, q, rr) paste0(.pex_xlsx_columns(cols[q]), rr)
  C <- matrix(0, N + 1L, J)
  for (q in seq_len(J)) {
    cl <- st$curves[[q]]
    C[, q] <- .pex_eval(cl$expr, base$benv, N + 1L, cl$where, n_runs = 1L)
    .pex_xl_put(sh, all_rows, curve_cols[q], num = C[, q], style = .pex_xl_style[["prob"]],
                formula = .pex_xl_translate(cl$expr, ctx, cl$where, base$bnd_rows))
  }
  Cc <- pmin(pmax(C, 0), 1)
  lim <- Cc
  for (q in rev(seq_len(J - 1L))) lim[, q] <- pmin(Cc[, q], lim[, q + 1L])
  for (q in seq_len(J)) {
    .pex_xl_put(sh, all_rows, clamp_cols[q], num = Cc[, q], style = .pex_xl_style[["prob"]],
                formula = paste0("MIN(MAX(", cell(curve_cols, q, all_rows), ",0),1)"))
    .pex_xl_put(sh, all_rows, lim_cols[q], num = lim[, q], style = .pex_xl_style[["prob"]],
                formula = if (q == J) cell(clamp_cols, q, all_rows) else
                  paste0("MIN(", cell(clamp_cols, q, all_rows), ",",
                         cell(lim_cols, q + 1L, all_rows), ")"))
  }
  trace <- matrix(0, N + 1L, prep$S)
  trace[, alive_states[1L]] <- lim[, 1L]
  for (q in seq_len(J)[-1L]) trace[, alive_states[q]] <- lim[, q] - lim[, q - 1L]
  for (d in dead_state) trace[, d] <- 1 - lim[, J]
  for (q in seq_len(J)) {
    .pex_xl_put(sh, all_rows, trace_cols[alive_states[q]], num = trace[, alive_states[q]],
                style = .pex_xl_style[["prob"]],
                formula = if (q == 1L) cell(lim_cols, 1L, all_rows) else
                  paste0(cell(lim_cols, q, all_rows), "-", cell(lim_cols, q - 1L, all_rows)))
  }
  for (d in dead_state) {
    .pex_xl_put(sh, all_rows, trace_cols[d], num = trace[, d], style = .pex_xl_style[["prob"]],
                formula = paste0("1-", cell(lim_cols, J, all_rows)))
  }
  bad <- rowSums(C < -.pex_tol_cell | C > 1 + .pex_tol_cell) +
    rowSums(rbind(FALSE, C[-1L, , drop = FALSE] > Cc[-(N + 1L), , drop = FALSE] + .pex_tol_cell))
  f <- vapply(seq_along(all_rows), function(k) {
    .pex_xl_sum(vapply(seq_len(J), function(q) {
      x <- cell(curve_cols, q, all_rows[k])
      cond <- paste0(x, "<-1E-9,", x, ">1+1E-9")
      if (k > 1L) cond <- paste0(cond, ",", x, ">", cell(clamp_cols, q, all_rows[k - 1L]), "+1E-9")
      paste0("IF(OR(", cond, "),1,0)")
    }, ""))
  }, "")
  .pex_xl_put(sh, all_rows, check_col, num = bad, formula = f)
  attr(trace, "bad") <- bad
  trace
}

# Decision trees ------------------------------------------------------------------------------

.pex_xl_tree <- function(model, prep, wb, base) {
  .pex_xl_calculations(model, prep, wb, base)
  out <- lapply(seq_len(prep$K), function(s) .pex_xl_tree_strategy(model, prep, wb, base, s))
  .pex_xl_results(model, prep, wb, base, out)
}

# The sheet of strategy `s` of a decision tree: a row per node in the order
# of the tree, its branch's probability (or the condition of a logic node's
# branch, or a summation node's multiplier), the share of the cohort that
# reaches it, its values, and the strategy's totals: each value times the
# share that reaches its node. A tree's values are not discounted.
.pex_xl_tree_strategy <- function(model, prep, wb, base, s) {
  st <- prep$strat[[s]]
  nodes <- prep$nodes
  n <- length(nodes)
  cats <- prep$cats
  outs <- prep$outs
  n_cat <- length(cats)
  sh <- .pex_xl_new(wb, paste(.pex_xl_live_name, st$name), paste0(
    "Live: strategy ", .pex_q(st$name), ": its tree node by node, and its totals."))
  bold <- .pex_xl_style[["bold"]]
  .pex_xl_heading(sh, paste("Strategy:", st$name), c(
    paste("Each node's probability, the share of the cohort that reaches it and its values;",
          "the totals are each value times the share that reaches its node."),
    "A decision tree's values are not discounted."))
  ctx <- .pex_xl_ctx(base, base$calc_xl)
  res_labels <- c("Costs", "QALYs", "Life years", paste("Cost", cats), outs)
  r_res <- 5L
  res_rows <- r_res + seq_along(res_labels)
  r_tab <- max(res_rows) + 2L
  walk <- function(i) c(i, unlist(lapply(prep$children[[i]], walk)))
  order <- walk(prep$root)
  parent <- integer(n)
  for (i in seq_along(prep$children)) parent[prep$children[[i]]] <- i
  depth <- integer(n)
  for (i in order[-1L]) depth[i] <- depth[parent[i]] + 1L
  row_of <- integer(n)
  row_of[order] <- r_tab + 1L + seq_along(order)
  value_labels <- c(paste("Cost", cats), "QALYs", "Life years", outs)
  header <- c("Node", "Path", "Kind", "Probability", "Reaches it", "Check", value_labels)
  vcols <- 6L + seq_along(prep$kinds)
  .pex_xl_put(sh, r_tab, 1L, txt = "The tree, node by node", style = bold)
  .pex_xl_put(sh, r_tab + 1L, seq_along(header), txt = header, style = .pex_xl_style[["header"]])
  sh$widths <- c(28, 40, 10, 14, 14, 16, rep(14, length(value_labels)))
  path <- vapply(seq_len(n), function(i) {
    p <- i
    while (parent[p[1L]] > 0L) p <- c(parent[p[1L]], p)
    paste(nodes[p[-1L]], collapse = " > ")
  }, "")
  kind <- ifelse(lengths(prep$children) > 0L,
                 ifelse(prep$node_kind %in% c("sum", "label", "logic"), prep$node_kind, "chance"),
                 "end")
  .pex_xl_put(sh, row_of, 1L, txt = paste0(strrep("  ", depth), nodes))
  .pex_xl_put(sh, row_of, 2L, txt = path)
  .pex_xl_put(sh, row_of, 3L, txt = kind)
  prob_ref <- function(i) paste0("D", row_of[i])
  reach_ref <- function(i) paste0("E", row_of[i])
  reach <- numeric(n)
  reach[prep$root] <- 1
  .pex_xl_put(sh, row_of[prep$root], 5L, num = 1, style = .pex_xl_style[["prob"]])
  bad <- 0
  for (i in prep$chance) {
    ch <- prep$children[[i]]
    k <- prep$node_kind[i]
    if (identical(k, "label")) {
      reach[ch] <- reach[i]
      .pex_xl_put(sh, row_of[ch], 4L, num = 1, style = .pex_xl_style[["prob"]])
      .pex_xl_put(sh, row_of[ch], 5L, num = reach[i], formula = reach_ref(i),
                  style = .pex_xl_style[["prob"]])
      next
    }
    if (identical(k, "logic")) {
      # The first branch whose condition holds is taken.
      held <- character()
      left <- 1
      for (q in seq_along(ch)) {
        cl <- st$prob[[ch[q]]]
        holds <- if (is.null(cl)) 0 else if (cl$comp) 1 else
          as.numeric(.pex_eval(cl$expr, base$env, 1L, cl$where) != 0)
        f <- if (is.null(cl)) NA_character_ else if (cl$comp) NA_character_ else
          paste0("IF((", .pex_xl_translate(cl$expr, ctx, cl$where), ")<>0,1,0)")
        .pex_xl_put(sh, row_of[ch[q]], 4L, num = holds, formula = f)
        reach[ch[q]] <- reach[i] * left * holds
        .pex_xl_put(sh, row_of[ch[q]], 5L, num = reach[ch[q]], style = .pex_xl_style[["prob"]],
                    formula = paste0(reach_ref(i), paste0("*(1-", held, ")", collapse = ""), "*",
                                     prob_ref(ch[q])))
        held <- c(held, prob_ref(ch[q]))
        left <- left * (1 - holds)
      }
      next
    }
    sum_node <- identical(k, "sum")
    P <- rep(if (sum_node) 1 else 0, length(ch))
    comp_q <- NA_integer_
    for (q in seq_along(ch)) {
      cl <- st$prob[[ch[q]]]
      if (is.null(cl)) {
        .pex_xl_put(sh, row_of[ch[q]], 4L, num = P[q], style = .pex_xl_style[["prob"]])
        next
      }
      if (cl$comp) {
        comp_q <- q
        next
      }
      P[q] <- .pex_eval(cl$expr, base$env, 1L, cl$where)
      .pex_xl_put(sh, row_of[ch[q]], 4L, num = P[q], style = .pex_xl_style[["prob"]],
                  formula = .pex_xl_translate(cl$expr, ctx, cl$where))
    }
    if (!sum_node) {
      if (!is.na(comp_q)) {
        P[comp_q] <- max(1 - sum(P), 0)
        .pex_xl_put(sh, row_of[ch[comp_q]], 4L, num = P[comp_q], style = .pex_xl_style[["prob"]],
                    formula = paste0("MAX(1-(", .pex_xl_sum(vapply(ch[-comp_q], prob_ref, "")),
                                     "),0)"))
      }
      ok <- min(P) >= -.pex_tol_cell && max(P) <= 1 + .pex_tol_cell &&
        abs(sum(P) - 1) <= .pex_tol_row
      bad <- bad + !ok
      .pex_xl_put(sh, row_of[i], 6L, txt = if (ok) "OK" else "Check its branches",
                  formula = .pex_xl_row_check(vapply(ch, prob_ref, ""), "\"OK\"",
                                              "\"Check its branches\""))
    }
    reach[ch] <- reach[i] * P
    .pex_xl_put(sh, row_of[ch], 5L, num = reach[ch], style = .pex_xl_style[["prob"]],
                formula = paste0(reach_ref(i), "*", vapply(ch, prob_ref, "")))
  }
  # Values, and the totals of each kind: each value times the share that
  # reaches its node, in the order of the node values.
  totals <- numeric(length(prep$kinds))
  tot_f <- character(length(prep$kinds))
  for (v in seq_along(prep$kinds)) {
    terms <- character()
    for (cl in st$values[[v]]) {
      x <- .pex_eval(cl$expr, base$env, 1L, cl$where)
      .pex_xl_put(sh, row_of[cl$j], vcols[v], num = x,
                  style = .pex_xl_style[[if (v <= n_cat) "money" else "value"]],
                  formula = .pex_xl_translate(cl$expr, ctx, cl$where))
      totals[v] <- totals[v] + reach[cl$j] * x
      terms <- c(terms, paste0(reach_ref(cl$j), "*", .pex_xlsx_columns(vcols[v]), row_of[cl$j]))
    }
    tot_f[v] <- .pex_xl_sum(terms)
  }
  .pex_xl_put(sh, r_res, 1:3, txt = c("Results", "Discounted", "Undiscounted"), style = bold)
  .pex_xl_put(sh, res_rows, 1L, txt = res_labels)
  # Rows of the results: categories, QALYs, life years and outcomes take the
  # totals; costs the categories that the perspective counts.
  at <- c(3L + seq_len(n_cat), 2L, 3L, 3L + n_cat + seq_along(outs))
  tot <- matrix(NA_real_, length(res_labels), 2L, dimnames = list(res_labels, NULL))
  for (v in seq_along(prep$kinds)) {
    tot[at[v], ] <- totals[v]
    st_v <- .pex_xl_style[[if (v <= n_cat) "result_money" else "result_value"]]
    .pex_xl_put(sh, res_rows[at[v]], 2L, num = totals[v], formula = tot_f[v], style = st_v)
    .pex_xl_put(sh, res_rows[at[v]], 3L, num = totals[v], formula = paste0("B", res_rows[at[v]]),
                style = st_v)
  }
  counted <- which(prep$cat_w > 0)
  tot[1L, ] <- sum(totals[counted])
  .pex_xl_put(sh, res_rows[1L], 2L, num = tot[1L, 1L],
              formula = .pex_xl_sum(paste0("B", res_rows[3L + counted])),
              style = .pex_xl_style[["result_money"]])
  .pex_xl_put(sh, res_rows[1L], 3L, num = tot[1L, 2L], formula = paste0("B", res_rows[1L]),
              style = .pex_xl_style[["result_money"]])
  list(sheet = sh$name, rows = stats::setNames(res_rows, res_labels), totals = tot, bad = bad,
       check = NULL,
       check_static = paste0("COUNTIF(", .pex_xl_sheet_name(sh$name), "!F", min(row_of), ":F",
                             max(row_of), ",\"Check its branches\")"))
}
