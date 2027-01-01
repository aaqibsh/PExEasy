# Simulations: their formulas checked and translated for the simulation engine ---

# A formula of an item or a reaction against the whitelist of simulations:
# `symbols` are the names it may use, `events` the events get_event() and
# has_event() may name, `in_reaction` whether those two may be used, and
# `streams` the random streams, used only through draw_n() and random_n().
# `patient_vars` are the variables of the patient data, or NULL where a
# formula is for a whole run and cannot read them. `resources` are the kinds
# of the resources, named by resource; a formula uses a resource only
# through the functions of .pex_des_resource_funs.
.pex_check_des_ast <- function(expr, symbols, events, where, in_reaction,
                               streams = character(), patient_vars = NULL,
                               resources = character(), tables = character()) {
  fail <- function(...) stop(where, ": ", ..., call. = FALSE)
  is_missing <- function(a) is.symbol(a) && !nzchar(as.character(a))
  # A call matched to its function's arguments, or its refusal in R's words;
  # `...` and `..1`, which no formula has, are refused first, as match.call()
  # would look for the dots of a function.
  match_args <- function(template, e, fname) {
    dots <- Filter(\(x) is.symbol(x) && grepl("^[.][.]([.]|[0-9]+)$", as.character(x)),
                   as.list(e)[-1L])
    if (length(dots) > 0L) fail("unknown name '", as.character(dots[[1L]]), "'.")
    tryCatch(match.call(template, e), error = \(err) fail(fname, "(): ", conditionMessage(err)))
  }
  walk <- function(e) {
    if (is.numeric(e)) {
      # Inf is WARDEN's time of an event that does not happen.
      if (length(e) != 1L || is.na(e)) fail("numbers must be finite, or Inf.")
    } else if (is.logical(e)) {
      # NA is a missing value; WARDEN stops on an event time that is NA, and
      # the outcomes are checked after each event.
      if (length(e) != 1L) fail("this kind of value is not allowed.")
    } else if (is.character(e)) {
      if (length(e) != 1L || is.na(e)) fail("text must be one value in quotes.")
    } else if (is.symbol(e)) {
      nm <- as.character(e)
      if (nm %in% tables) {
        fail("table '", nm, "' can only be used inside lookup() or lookup_linear(), such as ",
             "lookup(", nm, ", age).")
      }
      if (nm %in% names(resources)) {
        fail(if (resources[[nm]] == "shared") "the shared value '" else "the resource '", nm,
             "' is used through its functions, such as ",
             switch(resources[[nm]],
                    shared = paste0("shared_value(", nm, ") or shared_add(", nm, ", 1)"),
                    sessions = paste0("book_session(", nm, ")"),
                    stock = paste0("stock_level(", nm, ") or stock_add(", nm, ", 10)"),
                    paste0("n_free(", nm, ") or seize(", nm, ")")), ".")
      }
      if (!nm %in% symbols) fail("unknown name '", nm, "'.")
      if (nm %in% streams) {
        fail("the random stream '", nm, "' is used through draw_n(", nm, ") or random_n(",
             nm, ").")
      }
    } else if (is.call(e)) {
      fn <- e[[1L]]
      if (!is.symbol(fn)) fail("this kind of expression is not allowed.")
      fname <- as.character(fn)
      if (fname %in% names(.pex_des_resource_funs)) {
        kind <- .pex_des_resource_funs[[fname]]
        what <- .pex_des_kind_words[[kind]]
        if (fname %in% .pex_des_event_only && !in_reaction) {
          fail(fname, "() can only be used in reactions to events.")
        }
        a <- as.list(e)[-1L]
        n_args <- switch(fname, shared_add = , stock_add = , time_to_stock = 2L,
                         stock_flow = 3L, 1L)
        # seize() may give the patient's priority in the queue (item 136):
        # a formula, lower numbers first, 1 by default.
        if (fname == "seize" && length(a) == 2L) {
          arg_names <- names(a) %||% c("", "")
          if (!nzchar(arg_names[1L]) && arg_names[2L] %in% c("", "priority")) {
            problem <- .pex_des_refusal(a[[2L]], "priority", deparse(a[[1L]]))
            if (!is.null(problem)) fail(problem, ".")
            walk(a[[2L]])
            a <- a[1L]
            names(a) <- NULL
          }
        }
        if (length(a) != n_args || !is.null(names(a)) || !is.symbol(a[[1L]])) {
          example <- names(resources)[resources == kind][1L]
          if (is.na(example)) example <- .pex_des_kind_examples[[kind]]
          more <- switch(fname, shared_add = c(" and the number to add", ", 1"),
                         stock_add = c(" and the amount to add", ", 10"),
                         time_to_stock = c(" and the level", ", 0"),
                         stock_flow = c(" and its inflow and outflow rate", ", 50, 0.1"),
                         c("", ""))
          fail(fname, "() takes the name of ", what, more[1L], ", such as ", fname, "(",
               example, more[2L], ").")
        }
        nm <- as.character(a[[1L]])
        if (!nm %in% names(resources)) {
          fail(fname, "() takes the name of ", what, ", and '", nm, "' is not a resource.")
        }
        if (resources[[nm]] != kind) {
          fail(fname, "() takes the name of ", what, ", and '", nm, "' is not ", what, ".")
        }
        if (fname == "shared_add") {
          problem <- .pex_des_refusal(a[[2L]], "amount", nm)
          if (!is.null(problem)) fail(problem, ".")
          walk(a[[2L]])
        }
        rule <- switch(fname, stock_add = "stock_amount", stock_flow = "stock_rate",
                       time_to_stock = "stock_level", NULL)
        for (arg in a[-1L][!is.null(rule)]) {
          problem <- .pex_des_refusal(arg, rule, nm)
          if (!is.null(problem)) fail(problem, ".")
          walk(arg)
        }
        return(invisible(NULL))
      }
      if (fname == "random_stream") {
        fail("random_stream() must be the whole formula of an item, such as ",
             "random_stream(100).")
      }
      if (fname %in% c("draw_n", "random_n")) {
        a <- as.list(e)[-1L]
        if (length(a) != 1L || !is.null(names(a)) || !is.symbol(a[[1L]])) {
          fail(fname, "() takes the name of a random stream, such as ", fname, "(stream).")
        }
        nm <- as.character(a[[1L]])
        if (!nm %in% symbols) fail("unknown name '", nm, "'.")
        if (!nm %in% streams) {
          fail("'", nm, "' is not a random stream (an item whose formula is ",
               "random_stream(n)), so ", fname, "() cannot use it.")
        }
        return(invisible(NULL))
      }
      if (fname == "next_event_time") {
        if (!in_reaction) {
          fail("next_event_time() can only be used in reactions to events, once the ",
               "patient's events are scheduled.")
        }
        if (length(e) != 1L) fail("next_event_time() takes no arguments.")
        return(invisible(NULL))
      }
      if (fname == "patient_value") {
        if (is.null(patient_vars)) {
          fail("patient_value() cannot be used in items computed once per run, which are ",
               "the same for every patient.")
        }
        a <- as.list(e)[-1L]
        if (length(a) != 1L || !is.null(names(a)) || !is.character(a[[1L]]) ||
            length(a[[1L]]) != 1L || is.na(a[[1L]])) {
          fail("patient_value() takes the name of a variable of the patient data in quotes, ",
               "such as patient_value(\"", if (length(patient_vars)) patient_vars[1L] else "age",
               "\").")
        }
        if (!a[[1L]] %in% patient_vars) {
          fail(.pex_q(a[[1L]]), " is not a variable of the patient data",
               if (length(patient_vars)) {
                 paste0(" (", paste(.pex_q(patient_vars), collapse = ", "), ")")
               }, ".")
        }
        return(invisible(NULL))
      }
      if (fname %in% names(.pex_des_compiled)) {
        template <- .pex_des_compiled[[fname]]
        m <- match_args(template, e, fname)
        a <- as.list(m)[-1L]
        if (any(vapply(a, is_missing, logical(1)))) fail("a function argument is missing.")
        f <- formals(template)
        absent <- setdiff(names(f)[vapply(f, is_missing, logical(1))], names(a))
        if (length(absent) > 0L) fail(fname, "() needs its argument '", absent[1L], "'.")
        # Values written in the formula are checked here, others as they run.
        for (nm in names(a)) {
          v <- a[[nm]]
          written <- is.numeric(v) || is.character(v) || is.logical(v) ||
            !is.null(.pex_number_value(v))
          if (nm == "condq" && written && !isTRUE(v) && !isFALSE(v)) {
            fail(fname, "(): condq must be TRUE or FALSE, not ",
                 deparse(v, nlines = 1L, control = NULL), ".")
          }
          if (nm != "condq" && (is.character(v) || is.logical(v))) {
            fail(fname, "(): ", nm, " must be a number or numbers, not ",
                 deparse(v, nlines = 1L, control = NULL), ".")
          }
          walk(v)
        }
        return(invisible(NULL))
      }
      if (fname %in% names(.pex_des_timed)) {
        m <- match_args(.pex_des_timed[[fname]], e, fname)
        a <- as.list(m)[-1L]
        needed <- if (fname == "qtimecov") c("luck", "a") else c("from", "to", "by", "value")
        absent <- setdiff(needed, names(a))
        if (length(absent) > 0L) fail(fname, "() needs its argument '", absent[1L], "'.")
        if (fname == "qtimecov") {
          dist <- if (is.null(a$dist)) "exp" else a$dist
          if (!is.character(dist) || length(dist) != 1L || !dist %in% .pex_qtimecov_dists) {
            fail("qtimecov(): dist must be one of ",
                 paste(.pex_q(.pex_qtimecov_dists), collapse = ", "), ", in quotes.")
          }
          if (dist != "exp" && is.null(a$b)) {
            fail("qtimecov(): the distribution ", .pex_q(dist), " needs its second ",
                 "parameter, b.")
          }
          if (dist == "exp" && !is.null(a$b)) {
            fail("qtimecov(): the distribution \"exp\" has one parameter, a; remove b.")
          }
          # Values written as numbers are checked here, others as they run.
          refuse <- function(check, values) {
            problem <- tryCatch(eval(check, values, baseenv()), error = conditionMessage)
            if (is.character(problem)) fail(problem)
          }
          luck <- .pex_number_value(a$luck)
          if (!is.null(luck)) refuse(.pex_qtimecov_luck_check, list(.luck = luck))
          for (par in intersect(c("a", "b"), names(a))) {
            v <- .pex_number_value(a[[par]])
            if (!is.null(v)) refuse(.pex_qtimecov_check(dist, par), list(.pex_value = v))
          }
          steps <- .pex_qtimecov_steps(a)
          if (!is.null(steps)) refuse(.pex_qtimecov_checks, steps)
          a$dist <- NULL
        }
        if (fname == "adj_val") {
          for (what in intersect(c("from", "to", "by", "discount"), names(a))) {
            problem <- .pex_des_refusal(a[[what]], what)
            if (is.null(problem)) next
            # A discount of TRUE or FALSE is likely vectorized given without its name.
            v <- a[[what]]
            fail(problem, if (what == "discount" && (isTRUE(v) || isFALSE(v))) {
              paste0(" (write vectorized = ", v, " with its name)")
            }, ".")
          }
        }
        if (fname == "adj_val" && !is.null(a$vectorized)) {
          v <- a$vectorized
          if (!is.logical(v) || length(v) != 1L || is.na(v)) {
            fail("adj_val(): vectorized must be TRUE or FALSE.")
          }
          a$vectorized <- NULL
        }
        if (any(vapply(a, is_missing, logical(1)))) fail("a function argument is missing.")
        for (nm in names(a)) {
          if (nm %in% .pex_des_time_args[[fname]]) {
            .pex_check_des_ast(a[[nm]], c(symbols, "at"), events, where, in_reaction, streams,
                               patient_vars, resources, tables)
          } else {
            walk(a[[nm]])
          }
        }
        return(invisible(NULL))
      }
      if (fname == "draw_tte") {
        if (any(vapply(as.list(e)[-1L], is_missing, logical(1)))) {
          fail("a function argument is missing.")
        }
        m <- match_args(.pex_des_seeded$draw_tte, e, fname)
        a <- as.list(m)[-1L]
        problem <- .pex_draw_tte_refusal(a)
        if (!is.null(problem)) fail(problem)
        for (v in a) walk(v)
        return(invisible(NULL))
      }
      if (fname == "rpoisgamma") {
        # These make it return the rates or a table with the times, which a
        # formula cannot tell from the times once unlist() joins them (D130).
        if (any(vapply(as.list(e)[-1L], is_missing, logical(1)))) {
          fail("a function argument is missing.")
        }
        given <- names(as.list(match_args(.pex_des_seeded$rpoisgamma, e, fname)))
        more <- intersect(given, c("return_ind_rate", "return_df"))
        if (length(more) > 0L) {
          fail("rpoisgamma(): ", more[1L], " makes it return more than the times; remove it.")
        }
      }
      # A model's table read by a patient's formula (survey C38): its name,
      # then a value, and for a table with a second key that key's value.
      if (fname %in% c("lookup", "lookup_linear") && length(tables) > 0L) {
        a <- as.list(e)[-1L]
        if (!length(a) %in% 2:3 || !is.null(names(a)) || !is.symbol(a[[1L]]) ||
            !as.character(a[[1L]]) %in% tables) {
          fail(fname, "() needs a table's name and a value, such as ", fname, "(", tables[1L],
               ", age), and for a table with a second key that key's value too.")
        }
        for (v in a[-1L]) walk(v)
        return(invisible(NULL))
      }
      if (!fname %in% .pex_des_funs) {
        fail("'", fname, "' is not allowed in formulas. See the formula reference for ",
             "the functions you can use.")
      }
      args <- as.list(e)[-1L]
      if (any(vapply(args, is_missing, logical(1)))) fail("a function argument is missing.")
      # outer() and kronecker() take a function as their third argument, even
      # as text, which R looks up by its name: only their two matrices are
      # allowed, so that no formula can call a function of its own choosing
      # (D417).
      if (fname %in% c("outer", "kronecker") &&
          (length(args) != 2L || !all(names(args) %in% c("", "X", "Y")))) {
        fail(fname, "() takes two arguments here, its two matrices (X and Y), such as ",
             fname, "(a, b): their products.")
      }
      if (fname == "if" && length(args) != 3L) {
        fail("write if (condition) value else other_value: a formula needs both values.")
      }
      # The values of the other patients of the group (item 252): the name of
      # an item, or nothing for group_count().
      if (fname %in% .pex_des_group_funs) {
        if (!in_reaction) {
          fail(fname, "() can only be used in reactions to events, once every patient of ",
               "the group is in the simulation.")
        }
        want <- if (fname == "group_count") 0L else 1L
        if (length(args) != want || (want == 1L && (!is.symbol(args[[1L]]) ||
                                                     !as.character(args[[1L]]) %in% symbols))) {
          fail(fname, "() takes ", if (want == 0L) "nothing" else "the name of an item",
               ", such as ", if (want == 0L) "group_count()" else paste0(fname, "(age)"), ".")
        }
        return(invisible(NULL))
      }
      if (fname %in% c("level_at", "time_to_level", "mean_level")) {
        law <- args[["law"]]
        if (!is.null(law) && !(is.character(law) && length(law) == 1L &&
                               law %in% c("linear", "exponential", "logistic"))) {
          fail(fname, "(): law must be \"linear\", \"exponential\" or \"logistic\".")
        }
        for (a in args[names(args) %||% character(length(args)) != "law"]) walk(a)
        return(invisible(NULL))
      }
      if (fname %in% c("get_event", "has_event")) {
        if (!in_reaction) {
          fail(fname, "() can only be used in reactions to events, once the patient's ",
               "events are scheduled.")
        }
        nms <- names(args)
        if (is.null(nms)) nms <- rep("", length(args))
        first_ok <- length(args) >= 1L && nms[1L] %in% c("", "event_name") &&
          is.character(args[[1L]]) && length(args[[1L]]) == 1L
        extra_ok <- if (fname == "get_event") length(args) == 1L else {
          length(args) == 1L ||
            (length(args) == 2L && nms[2L] == "exclude_inf" && is.logical(args[[2L]]) &&
               length(args[[2L]]) == 1L && !is.na(args[[2L]]))
        }
        if (!first_ok || !extra_ok) {
          fail(fname, "() takes the name of an event in quotes, such as ", fname, "(\"",
               if (length(events)) events[1L] else "death", "\")",
               if (fname == "has_event") ", and optionally exclude_inf = TRUE" else "", ".")
        }
        if (!args[[1L]] %in% events) fail("unknown event '", args[[1L]], "' in ", fname, "().")
        return(invisible(NULL))
      }
      for (a in args) walk(a)
    } else {
      fail("this kind of value is not allowed.")
    }
    invisible(NULL)
  }
  walk(expr)
  invisible(TRUE)
}

# The texts a parsed formula compares with `strategy`: in strategy == "A",
# "A" != strategy, strategy %in% "A" and strategy %in% c("A", "B").
.pex_des_strategy_texts <- function(e) {
  if (!is.call(e)) return(character())
  is_strategy <- function(a) identical(a, quote(strategy))
  texts <- function(a) {
    if (is.character(a)) return(a)
    if (is.call(a) && identical(a[[1L]], quote(c))) {
      return(unlist(Filter(is.character, as.list(a)[-1L])))
    }
    character()
  }
  fn <- e[[1L]]
  args <- as.list(e)[-1L]
  own <- character()
  if (length(args) == 2L) {
    if (identical(fn, quote(`==`)) || identical(fn, quote(`!=`))) {
      if (is_strategy(args[[1L]])) own <- texts(args[[2L]])
      if (is_strategy(args[[2L]])) own <- texts(args[[1L]])
    } else if (identical(fn, quote(`%in%`)) && is_strategy(args[[1L]])) {
      own <- texts(args[[2L]])
    }
  }
  unique(c(own, unlist(lapply(args, .pex_des_strategy_texts))))
}

# Parses and checks every formula of a simulation; returns the parsed
# expressions (NULL where there is an error) and whether any failed. The
# names a formula sees:
# * calculations: parameters and calculations (they are PExEasy formulas,
#   evaluated once per run);
# * run items: also the run items above them, `patients` and `run`;
# * patient items: also every run item, the patient items above them and
#   `patient`;
# * patient-and-strategy items: also every patient item, the items of their
#   level above them and `strategy`;
# * the start: every item, the events scheduled at the start in the rows
#   above for every strategy the row is for, in rows for all strategies or
#   for that strategy (their times; Inf when such a row's condition was
#   FALSE), `strategy`, `patient`, `patients` and `run`;
# * reactions: every item and every built-in name;
# * resources: parameters, calculations and tables, as calculations.
# Items and reactions use resources through their functions only; the
# formula of a release is the name of an event, checked with the reactions.
.pex_des_compile <- function(model, log = NULL) {
  failed <- FALSE
  attempt <- function(section, item, code) {
    tryCatch(code, error = function(e) {
      failed <<- TRUE
      if (!is.null(log)) log$add("error", section, item, conditionMessage(e))
      NULL
    })
  }
  par <- model$parameters$name
  calc <- model$calculations$name
  tbl <- unique(model$tables$name)
  ev <- model$events$name
  base <- c(par, calc)
  # A typo, or a strategy renamed outside the app, would match no patient.
  check_strategies <- function(e, where) {
    unknown <- setdiff(.pex_des_strategy_texts(e), model$strategies$name)
    if (length(unknown) > 0L) {
      stop(where, ": strategy is compared with ", .pex_q(unknown[1L]), ", which is not a ",
           "strategy (", paste(.pex_q(model$strategies$name), collapse = ", "), ").",
           call. = FALSE)
    }
  }
  calc_expr <- lapply(seq_along(calc), function(k) {
    where <- paste0("Calculation ", .pex_q(calc[k]))
    attempt("Calculations", calc[k], {
      e <- .pex_parse(model$calculations$expression[k], where)
      .pex_check_ast(e, base, tbl, where)
      e
    })
  })
  rs <- model$resources
  resources <- stats::setNames(rs$kind, rs$name)
  resource_expr <- lapply(seq_len(nrow(rs)), function(k) {
    where <- paste0("Resource ", .pex_q(rs$name[k]))
    attempt("Resources", rs$name[k], {
      e <- .pex_parse(rs$expression[k], where)
      .pex_check_ast(e, base, tbl, where)
      e
    })
  })
  it <- model$items
  streams <- .pex_des_streams(it)
  patient_vars <- unique(model$patient_data$variable)
  item_expr <- vector("list", nrow(it))
  # Each patient's arrival time (D330), after the items of the patient.
  arrival <- model$settings$arrival
  arrives <- length(arrival) == 1L && !is.na(arrival)
  builtins <- list(run = c("patients", "run", "psa"),
                   patient = c("patients", "run", "psa", "patient", if (arrives) "arrival"),
                   patient_strategy = c("patients", "run", "psa", "patient", "strategy",
                                        if (arrives) "arrival"))
  visible <- base
  for (lv in .pex_des_levels) {
    above <- character()
    if (lv == "patient" && arrives) {
      arrival_expr <- attempt("Settings", "arrival", {
        where <- "The arrival time (Settings)"
        e <- .pex_parse(arrival, where)
        .pex_check_des_ast(e, c(visible, setdiff(builtins$patient, "arrival")), ev, where,
                           FALSE, streams, patient_vars, resources)
        check_strategies(e, where)
        e
      })
    }
    for (k in which(it$level == lv)) {
      where <- paste0("Item ", .pex_q(it$name[k]))
      item_expr[k] <- list(attempt("Items", it$name[k], {
        e <- .pex_parse(it$expression[k], where)
        seen <- c(visible, above, builtins[[lv]])
        pv <- if (lv != "run") patient_vars
        if (it$name[k] %in% streams) {
          if (length(e) != 2L || !is.null(names(e))) {
            stop(where, ": write random_stream(n), with n the number of random numbers ",
                 "to make for each patient.", call. = FALSE)
          }
          .pex_check_des_ast(e[[2L]], seen, ev, where, FALSE, streams, pv, resources, tbl)
        } else {
          .pex_check_des_ast(e, seen, ev, where, FALSE, streams, pv, resources, tbl)
        }
        check_strategies(e, where)
        e
      }))
      above <- c(above, it$name[k])
    }
    visible <- c(visible, above)
  }
  rx <- model$reactions
  react_expr <- cond_expr <- vector("list", nrow(rx))
  scheduled <- scheduled_for <- character()
  # The events a start row for `strategy` (empty: all) can use: those each
  # of its strategies has scheduled in the rows above.
  scheduled_by <- function(strategy) {
    for_one <- function(s) scheduled[scheduled_for %in% c("", s)]
    if (nzchar(strategy)) return(for_one(strategy))
    Reduce(intersect, lapply(model$strategies$name, for_one))
  }
  for (k in seq_len(nrow(rx))) {
    at_start <- !nzchar(rx$event[k])
    symbols <- c(base, it$name, if (arrives) "arrival", if (at_start) {
      c("strategy", "patient", "patients", "run", "psa", "discount_costs", "discount_effects",
        scheduled_by(rx$strategy[k]))
    } else {
      names(.pex_des_builtins)
    })
    where <- .pex_des_row_where(rx, k)
    timed <- rx$action[k] %in% c("schedule", "change_time")
    check <- function(text, part) {
      attempt("Reactions", paste("row", k), {
        w <- paste0(where, ", ", part)
        e <- .pex_parse(text, w)
        .pex_check_des_ast(e, symbols, ev, w, !at_start, streams, patient_vars, resources,
                           tbl)
        check_strategies(e, w)
        if (part == "formula" && timed && (is.character(e) || is.logical(e))) {
          stop(w, ": ", .pex_des_time_rule(rx$target[k], rx$action[k] == "change_time"),
               deparse(e, nlines = 1L, control = NULL), ".", call. = FALSE)
        }
        if (part == "formula" && rx$action[k] == "set_random_n") {
          problem <- .pex_des_refusal(e, "random_n", rx$target[k])
          if (!is.null(problem)) stop(w, ": ", problem, ".", call. = FALSE)
        }
        e
      })
    }
    if (nzchar(rx$expression[k]) && !rx$action[k] %in% c("release", "join")) {
      react_expr[k] <- list(check(rx$expression[k], "formula"))
    }
    if (nzchar(rx$condition[k])) cond_expr[k] <- list(check(rx$condition[k], "condition"))
    if (at_start && rx$action[k] == "schedule") {
      scheduled <- c(scheduled, rx$target[k])
      scheduled_for <- c(scheduled_for, rx$strategy[k])
    }
  }
  # Changes at set times (item 258).
  tc <- model$timed_changes
  change_expr <- lapply(seq_len(NROW(tc)), function(k) {
    attempt("Changes at set times", paste("row", k),
            .pex_des_change_expr(model, tc$value[k], paste0("Changes at set times, row ", k)))
  })
  list(calc_expr = calc_expr, item_expr = item_expr, react_expr = react_expr,
       cond_expr = cond_expr, resource_expr = resource_expr,
       arrival_expr = if (arrives) arrival_expr, change_expr = change_expr, failed = failed)
}

# The formula of a change at set times (item 258), checked as a formula of a
# reaction to an event: it sees the parameters, calculations and items, and
# the built-in names, such as time.
.pex_des_change_expr <- function(model, text, where) {
  it <- model$items
  arrival <- model$settings$arrival
  arrives <- length(arrival) == 1L && !is.na(arrival)
  rs <- model$resources
  symbols <- c(model$parameters$name, model$calculations$name, it$name,
               if (arrives) "arrival", names(.pex_des_builtins))
  e <- .pex_parse(text, where)
  .pex_check_des_ast(e, symbols, model$events$name, where, TRUE, .pex_des_streams(it),
                     unique(model$patient_data$variable), stats::setNames(rs$kind, rs$name))
  unknown <- setdiff(.pex_des_strategy_texts(e), model$strategies$name)
  if (length(unknown) > 0L) {
    stop(where, ": strategy is compared with ", .pex_q(unknown[1L]), ", which is not a ",
         "strategy (", paste(.pex_q(model$strategies$name), collapse = ", "), ").",
         call. = FALSE)
  }
  e
}

# The rows of changes at set times (item 258): patient-level simulations only;
# each a time of 0 or more on the simulation's clock, a parameter or an item
# that is not a stream of random numbers, and a formula (checked when it is
# compiled).
.pex_check_timed_changes <- function(log, model) {
  tc <- model$timed_changes
  if (NROW(tc) == 0L) return(invisible(NULL))
  sec <- "Changes at set times"
  if (!identical(model$type, "des")) {
    log$add("error", sec, "", "Changes at set times are for patient-level simulations ",
            "(type \"des\"); remove them from this model.")
    return(invisible(NULL))
  }
  streams <- .pex_des_streams(model$items)
  for (k in seq_len(nrow(tc))) {
    where <- paste0(sec, ", row ", k)
    nm <- tc$input[k]
    if (!(is.finite(tc$time[k]) && tc$time[k] >= 0)) {
      log$add("error", sec, paste("row", k), where, ": the time must be a number of 0 or ",
              "more, on the simulation's clock.")
    }
    if (nm %in% streams) {
      log$add("error", sec, paste("row", k), where, ": ", .pex_q(nm), " is a stream of ",
              "random numbers, which a change cannot set.")
    } else if (nm %in% model$calculations$name) {
      log$add("error", sec, paste("row", k), where, ": ", .pex_q(nm), " is a calculation, ",
              "which is computed from the parameters again after a change of one: change a ",
              "parameter.")
    } else if (!nm %in% c(model$parameters$name, model$items$name)) {
      log$add("error", sec, paste("row", k), where, ": ", .pex_q(nm), " is not a parameter ",
              "or an item of the model.")
    }
    if (!nzchar(tc$value[k])) {
      log$add("error", sec, paste("row", k), where, ": give the formula of the new value.")
    }
  }
  invisible(NULL)
}

# The kinds of the resources (their names are checked with those of items
# and events, their formulas when compiled), and warnings: resources in a
# model that is not constrained; when the model has no errors, random
# numbers drawn in reactions to events of a constrained model, a resource of
# units seized but never released and a resource nothing uses. `comp` holds
# the compiled formulas.
.pex_check_des_resources <- function(log, model, comp) {
  rs <- model$resources
  rx <- model$reactions
  for (k in which(!rs$kind %in% .pex_des_resource_kinds)) {
    log$add("error", "Resources", rs$name[k], "Resource ", .pex_q(rs$name[k]), ": the kind ",
            "must be 'units' (whole units, such as beds), 'shared' (a value the patients ",
            "share, such as a counter), 'sessions' (group sessions at set times) or ",
            "'batches' (groups that start when full), not ", .pex_q(rs$kind[k]), ".")
  }
  # Stocks with a flow (survey C41): their flow, and patients who share them.
  for (k in which(rs$kind == "stock")) {
    flow <- .pex_res_stock(rs$schedule[k])
    if (is.character(flow)) {
      log$add("error", "Resources", rs$name[k], "Resource ", .pex_q(rs$name[k]), ": its flow ",
              "cannot be read (column schedule): ", flow, ".")
    }
    if (!isTRUE(model$settings$constrained)) {
      log$add("error", "Resources", rs$name[k], "Resource ", .pex_q(rs$name[k]), ": a stock ",
              "needs the patients to share it: set constrained on (Settings).")
    }
  }
  # Batches that start when full (survey C31): patients who share them.
  for (k in which(rs$kind == "batches")) {
    if (!isTRUE(model$settings$constrained)) {
      log$add("error", "Resources", rs$name[k], "Resource ", .pex_q(rs$name[k]), ": batches ",
              "need the patients to share them: set constrained on (Settings).")
    }
  }
  # Group sessions (item 222): their times, and patients who share them.
  for (k in which(rs$kind == "sessions")) {
    where <- paste0("Resource ", .pex_q(rs$name[k]))
    plan <- .pex_res_sessions(rs$schedule[k])
    if (is.character(plan)) {
      log$add("error", "Resources", rs$name[k], where, ": its sessions' times cannot be read ",
              "(column schedule): ", plan, ".")
    }
    if (!isTRUE(model$settings$constrained)) {
      log$add("error", "Resources", rs$name[k], where, ": group sessions need the patients ",
              "to share them: set constrained on (Settings).")
    }
  }
  # Units that change at set times (item 117, D347).
  for (k in which(nzchar(trimws(rs$schedule %||% character(nrow(rs)))) &
                    !rs$kind %in% c("sessions", "stock"))) {
    where <- paste0("Resource ", .pex_q(rs$name[k]))
    if (!identical(rs$kind[k], "units")) {
      log$add("error", "Resources", rs$name[k], where, ": units over time are for a resource ",
              "of units.")
      next
    }
    plan <- .pex_res_schedule(rs$schedule[k])
    if (is.character(plan)) {
      log$add("error", "Resources", rs$name[k], where, ": its units over time cannot be read: ",
              plan, ".")
    }
    if (!isTRUE(model$settings$constrained)) {
      log$add("error", "Resources", rs$name[k], where, ": units over time need the patients ",
              "to share the resource: set constrained on (Settings).")
    }
    resume <- unique(rx$expression[rx$action == "release" & rx$target == rs$name[k] &
                                     nzchar(rx$expression)])
    if (length(resume) != 1L) {
      log$add("error", "Resources", rs$name[k], where, ": with units over time, its releases ",
              "must name one event, which the next patient in the queue takes when a unit is ",
              "free, also after a rise in units; ",
              if (length(resume) == 0L) "none names one." else
                paste0("they name ", paste(.pex_q(resume), collapse = " and "), "."))
    }
  }
  # Pre-emptive resources (item 246): units, shared by the patients, and one
  # event that ends a use.
  for (k in which(rs$preempt %in% TRUE)) {
    where <- paste0("Resource ", .pex_q(rs$name[k]))
    if (!identical(rs$kind[k], "units")) {
      log$add("error", "Resources", rs$name[k], where, ": only a resource of units can be ",
              "pre-emptive.")
      next
    }
    if (!isTRUE(model$settings$constrained)) {
      log$add("error", "Resources", rs$name[k], where, ": a pre-emptive resource needs the ",
              "patients to share it: set constrained on (Settings).")
    }
    ends <- unique(rx$event[rx$action == "release" & rx$target == rs$name[k]])
    if (length(ends) != 1L || !nzchar(ends)) {
      log$add("error", "Resources", rs$name[k], where, ": to be pre-emptive, one event must ",
              "release it, the end of a patient's use, set ahead when the unit is taken; ",
              if (length(ends) == 0L) "no event releases it." else
                paste0("it is released ", if (any(!nzchar(ends))) "at the start and " else "",
                       "by ", paste(.pex_q(ends[nzchar(ends)]), collapse = " and "), "."))
    }
  }
  # Resources need the patients of a strategy on one clock (item 72, D392):
  # simulated one after another, each patient would find free every unit the
  # patients before gave back, and a shared value would keep its starting
  # value, so the queues and their numbers would mean nothing.
  constrained <- isTRUE(model$settings$constrained)
  if (nrow(rs) > 0L && !constrained) {
    log$add("error", "Resources", "", "The patients do not share the resources: the model ",
            "is not constrained, so its patients are simulated one after another, each ",
            "finding free every unit the patients before gave back, and a shared value keeps ",
            "its starting value. Tick Patients share the resources (constrained) in the ",
            "settings, or remove the resources.")
  }
  if (any(vapply(log$rows, `[`, "", 1L) == "error")) return(invisible(NULL))
  in_events <- which(nzchar(rx$event))
  # With each event's own random numbers, a wait changes no other event's
  # numbers (D397).
  if (constrained && !isTRUE(model$settings$event_streams)) {
    for (k in in_events) {
      if (.pex_des_draws(comp$react_expr[[k]]) || .pex_des_draws(comp$cond_expr[[k]])) {
        log$add("warning", "Reactions", paste("row", k), .pex_des_row_where(rx, k), ": the ",
                "row draws random numbers in a constrained model, where a patient's waits ",
                "for resources can change the order of its events, and so which of its ",
                "random numbers each event gets. Tick Each event has its own random ",
                "numbers (event_streams) in the settings, draw them in items at the patient ",
                "level, or give the draw a seed.")
      }
    }
  }
  released <- rx$target[rx$action == "release"]
  seized <- unlist(lapply(c(comp$react_expr[in_events], comp$cond_expr[in_events]),
                          .pex_des_seized))
  for (nm in setdiff(intersect(rs$name, seized), released)) {
    log$add("warning", "Resources", nm, "Resource ", .pex_q(nm), " is seized but never ",
            "released, so a patient keeps the unit to the end of the simulation and the ",
            "patients in the queue wait to the end. Release it in the reaction to the event ",
            "that ends its use, such as death.")
  }
  used <- c(unlist(lapply(c(comp$item_expr, comp$react_expr, comp$cond_expr), all.vars)),
            released, rx$target[rx$action %in% "join"])
  for (nm in setdiff(rs$name[nzchar(rs$name)], used)) {
    log$add("warning", "Resources", nm, "Resource ", .pex_q(nm), " is not used: no formula ",
            "or reaction refers to it.")
  }
  invisible(NULL)
}

# Whether a checked formula draws random numbers: a function of
# .pex_des_random_funs, or one of WARDEN's draws without a seed.
.pex_des_draws <- function(e) {
  if (!is.call(e)) return(FALSE)
  fname <- if (is.symbol(e[[1L]])) as.character(e[[1L]]) else ""
  if (fname %in% .pex_des_random_funs) return(TRUE)
  if (fname %in% names(.pex_des_seeded)) {
    m <- tryCatch(match.call(.pex_des_seeded[[fname]], e), error = \(err) NULL)
    if (is.null(m) || is.null(m$seed)) return(TRUE)
  }
  any(vapply(as.list(e)[-1L], .pex_des_draws, logical(1)))
}

# The resources a checked formula seizes.
.pex_des_seized <- function(e) {
  if (!is.call(e)) return(character())
  own <- if (identical(e[[1L]], as.name("seize"))) as.character(e[[2L]])
  c(own, unlist(lapply(as.list(e)[-1L], .pex_des_seized)))
}

# Whether a checked formula has a call of `fname` that `pick` picks, given
# the call matched to `template`.
.pex_des_has_call <- function(e, fname, template, pick) {
  if (!is.call(e)) return(FALSE)
  if (identical(e[[1L]], as.name(fname))) {
    m <- tryCatch(match.call(template, e), error = \(err) NULL)
    if (!is.null(m) && pick(m)) return(TRUE)
  }
  any(vapply(as.list(e)[-1L], .pex_des_has_call, logical(1), fname, template, pick))
}

# pex_validate()'s warnings about calls of WARDEN's functions whose values
# are off in a way the formula can avoid, in the items and reactions
# (formula or condition); calculations and resources cannot call them.
# "poisgamma" draws the times of the events up to obs_time, 1 unless it is
# given (D130). Only a distribution and an obs_time written in the formula
# are known before the run. draw_tte()'s normal draws and qtimecov()'s steps
# no longer need a warning: PExEasy's copies are corrected (D170, D171;
# calls.md, test questions 7 and 9).
.pex_check_des_calls <- function(log, model, comp) {
  warn <- function(fname, template, pick, msg) {
    found <- \(e) .pex_des_has_call(e, fname, template, pick)
    it <- model$items
    for (k in which(vapply(comp$item_expr, found, logical(1)))) {
      log$add("warning", "Items", it$name[k], "Item ", .pex_q(it$name[k]), ": ", msg)
    }
    rx <- model$reactions
    hit <- vapply(comp$react_expr, found, logical(1)) | vapply(comp$cond_expr, found, logical(1))
    for (k in which(hit)) {
      log$add("warning", "Reactions", paste("row", k), .pex_des_row_where(rx, k), ": ", msg)
    }
  }
  one_year <- paste("gives the times of the events up to obs_time, which is 1 when it is not",
                    "given, so the events after the first year are left out. Give obs_time,",
                    "such as obs_time = 1 for one year or obs_time = 100 for a lifetime.")
  warn("draw_tte", .pex_des_seeded$draw_tte,
       \(m) identical(m[["dist"]], "poisgamma") && is.null(m[["obs_time"]]),
       paste("draw_tte() with \"poisgamma\"", one_year))
  warn("rpoisgamma", .pex_des_seeded$rpoisgamma, \(m) is.null(m[["obs_time"]]),
       paste("rpoisgamma()", one_year))
  invisible(NULL)
}

.pex_check_des_structure <- function(model) {
  log <- .pex_new_log()
  .pex_check_settings(log, model)
  .pex_check_des_settings(log, model)
  .pex_check_strategies(log, model)
  par <- model$parameters$name
  calc <- model$calculations$name
  tbl <- unique(model$tables$name)
  reserved <- .pex_des_reserved()
  .pex_check_names(log, "Parameters", "Parameter, calculation and table", c(par, calc, tbl))
  .pex_check_identifiers(log, "Parameters", "Parameter", par, reserved, .pex_warden_suffixes)
  .pex_check_identifiers(log, "Calculations", "Calculation", calc, reserved,
                         .pex_warden_suffixes)
  .pex_check_identifiers(log, "Tables", "Table", tbl, reserved, .pex_warden_suffixes)
  .pex_check_parameters(log, model)
  .pex_check_correlations(log, model)
  .pex_check_constraints(log, model)
  .pex_check_expected(log, model)
  .pex_check_dossier(log, model)
  .pex_check_front(log, model)
  .pex_check_cell_links(log, model)
  .pex_check_tables(log, model)
  .pex_check_des_names(log, model, reserved)
  .pex_check_des_items(log, model)
  .pex_check_des_reactions(log, model)
  .pex_check_des_outcomes(log, model)
  .pex_check_des_patient_data(log, model)
  .pex_check_timed_changes(log, model)
  .pex_check_initial_shares(log, model)
  .pex_check_start_values(log, model)
  comp <- .pex_des_compile(model, log)
  deps <- lapply(comp$calc_expr, \(e) if (is.null(e)) character() else all.vars(e))
  ord <- .pex_calc_order(calc, deps)
  if (length(ord$cyclic) > 0L) {
    log$add("error", "Calculations", paste(ord$cyclic, collapse = ", "),
            "These calculations depend on each other in a circular way: ",
            paste(.pex_q(ord$cyclic), collapse = ", "), ".")
  }
  .pex_check_des_resources(log, model, comp)
  .pex_check_des_calls(log, model, comp)
  if (!any(vapply(log$rows, `[`, "", 1L) == "error")) {
    .pex_check_unused(log, model, c(comp$item_expr, comp$react_expr, comp$cond_expr,
                                    comp$resource_expr), deps)
  }
  .pex_check_scenarios(log, model)
  .pex_check_subgroups(log, model)
  .pex_check_observed(log, model)
  .pex_check_parameter_groups(log, model)
  .pex_check_budget(log, model)
  .pex_log_df(log)
}

# Translation ---------------------------------------------------------------------

# A checked formula as the simulation engine runs it: PExEasy's names made
# WARDEN's, times moved to the engine's clock where patients arrive over time
# (D330), and the checks of values that reach WARDEN's code added (D125, D126).
.pex_des_translate <- function(e, arrives, always = FALSE) {
  e <- .pex_des_group_calls(.pex_des_rename(e))
  if (arrives) e <- .pex_des_since_arrival(e)
  # Recording or replaying the draws for a live workbook (D384, stage 6).
  if (!is.null(.pex_sim_state$rec)) e <- .pex_draws_logged(e)
  e |> .pex_qtimecov_checked() |> .pex_helpers_checked() |> .pex_compiled_checked() |>
    .pex_draws_checked(always)
}

# Changes at set times (item 258) --------------------------------------------------

# The block of the patient's values with the parameters changed at its start
# (its arrival, or 0) made first, after the arrival time, so that the
# patient's items are computed with them.
.pex_des_with_start_changes <- function(patient_block, timed, arrives) {
  if (!timed) return(patient_block)
  make <- call(".pex_change_apply", quote(environment()), "parameters",
               if (arrives) as.name("arrival") else 0)
  statements <- if (is.null(patient_block)) list() else as.list(patient_block)[-1L]
  at <- if (arrives) 2L else 0L
  as.call(c(list(as.name("{")), append(statements, list(make), after = at)))
}

# The reaction to the change event: the changes due by now, then the next
# change's event while the patient has other events.
.pex_change_react <- quote({
  .pex_change_next <- .pex_change_apply(environment(), "event", curtime)
  if (is.finite(.pex_change_next) && .pex_change_real(environment())) {
    new_event(c(.pex_change = .pex_change_next))
  }
})

# Last in each reaction to an event of the model: the change event goes once
# it is the patient's only event left.
.pex_change_guard <- quote(
  if (is.finite(curtime) && .pex_change_alone(environment())) remove_event(".pex_change"))

# TRUE when the only event with a finite time of the patient of `env` is the
# change event. The engine's queue functions are called in `env`, where the
# run finds them.
.pex_change_alone <- function(env) {
  ev <- eval(quote(next_event_pt(2L, cur_evtlist, i)), env)
  finite <- is.finite(ev$time)
  sum(finite) == 1L && identical(ev$event_name[finite], ".pex_change")
}

# TRUE when the patient of `env` has an event with a finite time other than
# the change event, which a patient has at most one of.
.pex_change_real <- function(env) {
  ev <- eval(quote(next_event_pt(2L, cur_evtlist, i)), env)
  any(is.finite(ev$time) & ev$event_name != ".pex_change")
}

# Makes the changes at set times of a patient's environment `env` (item 258):
# at its start (`mode` "parameters", before its items, or "items", before its
# first events) those whose time is `upto` or earlier, or at the change event
# ("event") those due by `upto` that it has not made yet. A parameter's new
# value is computed once for the patient and the calculations again from
# the patient's parameters; an item's is the formula's value for the patient.
# "items" and "event" keep the number of changes made and return the time of
# the next one (Inf when none is left).
.pex_change_apply <- function(env, mode, upto) {
  ch <- get(".pex_changes", envir = env, inherits = TRUE)
  n <- length(ch$time)
  done <- if (mode == "event") get(".pex_change_n", envir = env, inherits = FALSE) else 0L
  due <- which(ch$time <= upto)
  rows <- switch(mode,
    parameters = due[ch$kind[due] == "parameter"],
    items = due[ch$kind[due] == "item"],
    event = due[due > done])
  # The calculations, computed again from the patient's parameters as the run
  # computed them, before a later formula reads them and at the end.
  stale <- FALSE
  recompute <- function(where) {
    calc_env <- new.env(parent = ch$sandbox)
    for (p in ch$par_names) assign(p, get(p, envir = env, inherits = TRUE), envir = calc_env)
    for (tn in names(ch$tables)) assign(tn, ch$tables[[tn]], envir = calc_env)
    for (j in ch$calc_order) {
      value <- tryCatch(eval(ch$calc_expr[[j]], calc_env), error = function(e) {
        stop(ch$calc_where[j], ", after ", where, ": ", conditionMessage(e), call. = FALSE)
      })
      assign(ch$calc_names[j], value, envir = calc_env)
      assign(ch$calc_names[j], value, envir = env)
    }
    stale <<- FALSE
  }
  where <- ""
  for (k in rows) {
    if (stale) recompute(where)
    where <- paste0("the change of ", ch$input[k], " at time ", format(ch$time[k]))
    v <- tryCatch(eval(ch$expr[[k]], env), error = function(e) {
      stop("In ", where, ": ", conditionMessage(e), call. = FALSE)
    })
    if (ch$kind[k] == "parameter") {
      if (!(is.numeric(v) && length(v) == 1L && is.finite(v))) {
        stop("In ", where, ": a parameter takes one finite number, not ",
             deparse(v, nlines = 1L, control = NULL), ".", call. = FALSE)
      }
      stale <- TRUE
    } else if (ch$input[k] %in% ch$numbers &&
               !(length(v) == 1L && (is.numeric(v) || is.logical(v)) && is.finite(v))) {
      stop("In ", where, ": ", ch$input[k], " is an outcome or kept for each patient, so ",
           "it takes one number, not ", deparse(v, nlines = 1L, control = NULL), ".",
           call. = FALSE)
    }
    assign(ch$input[k], v, envir = env)
  }
  if (stale) recompute(where)
  if (mode == "parameters") return(invisible(NULL))
  made <- if (mode == "items") length(due) else done + length(rows)
  assign(".pex_change_n", made, envir = env)
  if (made < n) ch$time[made + 1L] else Inf
}


# Renames PExEasy's built-in names to WARDEN's and calls the functions of
# stats as stats::f, and mvrnorm() as MASS's, in a checked formula. The
# functions of resources become WARDEN's, and seize() .pex_res_seize() (D339).
.pex_des_rename <- function(expr) {
  if (is.symbol(expr)) {
    nm <- as.character(expr)
    return(if (nm %in% names(.pex_des_builtins)) as.name(.pex_des_builtins[[nm]]) else expr)
  }
  if (!is.call(expr)) return(expr)
  fn <- expr[[1L]]
  if (identical(fn, as.name("next_event_time"))) return(quote(next_event()$time))
  # A decision (survey F08): its default, or under pex_rl() the agent's choice.
  if (identical(fn, as.name("decide"))) {
    return(as.call(c(list(as.name(".pex_decide")), lapply(as.list(expr)[-1L], .pex_des_rename))))
  }
  # The state of a resource, r$method(), and a shared value's increase
  # (checked: the name of a resource, and in shared_add() the amount).
  if (is.symbol(fn) && as.character(fn) %in% names(.pex_des_resource_methods)) {
    method <- as.name(.pex_des_resource_methods[[as.character(fn)]])
    return(as.call(list(call("$", expr[[2L]], method))))
  }
  if (identical(fn, as.name("shared_add"))) {
    return(call("shared_incr", expr[[2L]], .pex_des_rename(expr[[3L]])))
  }
  # WARDEN's seize() through .pex_res_seize(), which logs a base case's use,
  # with the patient's priority in the queue (item 136).
  if (identical(fn, as.name("seize"))) {
    out <- call(".pex_res_seize", expr[[2L]], as.character(expr[[2L]]))
    if (length(expr) == 3L) out$priority <- .pex_des_rename(expr[[3L]])
    return(out)
  }
  # A stock with a flow (survey C41), at the current time.
  stock <- c(stock_level = ".pex_stock_level", stock_add = ".pex_stock_add",
             stock_flow = ".pex_stock_flow", time_to_stock = ".pex_stock_time")
  if (is.symbol(fn) && as.character(fn) %in% names(stock)) {
    args <- lapply(as.list(expr)[-c(1L, 2L)], .pex_des_rename)
    return(as.call(c(list(as.name(stock[[as.character(fn)]]), expr[[2L]]), args,
                     list(as.name("curtime")))))
  }
  # A model's table (survey C38), its name kept.
  if (is.symbol(fn) && as.character(fn) %in% c("lookup", "lookup_linear")) {
    out <- as.call(c(list(as.name(paste0(".pex_", as.character(fn))), expr[[2L]]),
                     lapply(as.list(expr)[-c(1L, 2L)], .pex_des_rename)))
    return(out)
  }
  # A place in a group session (item 222), at the current time.
  if (identical(fn, as.name("book_session"))) {
    return(call(".pex_book_session", expr[[2L]], as.name("curtime")))
  }
  # A patient who stops waiting (item 189).
  if (identical(fn, as.name("leave_queue"))) {
    return(call(".pex_res_leave", expr[[2L]], as.character(expr[[2L]])))
  }
  # The patient's value (checked: the name of a variable, in quotes).
  if (identical(fn, as.name("patient_value"))) {
    return(call("[", call("[[", as.name("patient_data"), expr[[2L]]), as.name("pat_i")))
  }
  if (is.symbol(fn) && as.character(fn) %in% names(.pex_des_timed)) {
    return(.pex_des_rename_timed(expr))
  }
  # A random stream's next number and last number drawn (checked: one name).
  if (identical(fn, as.name("draw_n"))) return(as.call(list(call("$", expr[[2L]], fn))))
  if (identical(fn, as.name("random_n"))) return(call("$", expr[[2L]], fn))
  if (is.symbol(fn) && as.character(fn) %in% .pex_des_stats_funs) {
    fn <- call("::", as.name("stats"), fn)
  }
  if (identical(fn, as.name("mvrnorm"))) fn <- call("::", as.name("MASS"), fn)
  as.call(c(list(fn), lapply(as.list(expr)[-1L], .pex_des_rename)))
}

# qtimecov() and adj_val() as WARDEN takes them, from a checked formula: a
# formula of time becomes a function of `.time` for qtimecov(), whose value
# is the time to the event, and an expression of `.time` for adj_val().
# qtimecov()'s values are checked as they run by .pex_qtimecov_checked(),
# which .pex_des_prepare() applies to the translated code.
# With vectorized = TRUE, WARDEN evaluates adj_val()'s value once for all the
# times, and would average a value of another length recycled (or stop with
# an unclear message) and keep a missing value, which it stops on time by
# time; so the expression checks its values first, and returns them as they
# are.
.pex_des_rename_timed <- function(expr) {
  fname <- as.character(expr[[1L]])
  a <- as.list(match.call(.pex_des_timed[[fname]], expr))[-1L]
  at_time <- function(e) {
    if (identical(e, quote(at))) return(quote(.time))
    if (is.call(e)) as.call(lapply(as.list(e), at_time)) else e
  }
  of_time <- function(e) .pex_des_rename(at_time(e))
  if (fname == "adj_val") {
    value <- of_time(a$value)
    if (isTRUE(a$vectorized)) {
      value <- bquote({
        .pex_value <- .(value)
        if (length(.pex_value) != length(.time)) {
          stop("adj_val() with vectorized = TRUE: the formula of the value gives ",
               length(.pex_value), " values for ", length(.time), " times; it must give ",
               "one value for each time (ifelse() rather than if, pmin() rather than min()).",
               call. = FALSE)
        }
        if (anyNA(.pex_value)) {
          stop("adj_val() with vectorized = TRUE: the formula of the value gives a missing ",
               "value.", call. = FALSE)
        }
        .pex_value
      })
    }
    out <- c(list(as.name("adj_val"), .pex_des_rename(a$from), .pex_des_rename(a$to),
                  by = .pex_des_rename(a$by), value),
             if (!is.null(a$discount)) list(discount = .pex_des_rename(a$discount)),
             if (!is.null(a$vectorized)) list(vectorized_f = a$vectorized))
    return(as.call(out))
  }
  as_function <- function(e) call("function", as.pairlist(alist(.time = )), of_time(e))
  out <- list(as.name("qtimecov"), luck = .pex_des_rename(a$luck), a_fun = as_function(a$a))
  if (!is.null(a$b)) out$b_fun <- as_function(a$b)
  for (nm in c("dist", "dt", "max_time", "start_time")) {
    if (!is.null(a[[nm]])) out[[nm]] <- .pex_des_rename(a[[nm]])
  }
  call("$", as.call(out), as.name("tte"))
}

# The translated code `e` with the checks of qtimecov()'s luck and steps as
# they run (D115). The luck is checked before each call, and the steps
# (WARDEN's defaults for those not given) where one is a formula other than a
# number; a luck or steps given by such formulas are evaluated once, in a
# local environment and in the order qtimecov() evaluates them. The values of
# a and b are checked by qtimecov() itself at each step, with messages that
# name them, their values and the time (D238), where PExEasy's own checks at
# each step added 7% to 39% to the runs. Steps given by numbers keep their
# plain code: numbers are checked before the run.
.pex_qtimecov_checked <- function(e) {
  if (!is.call(e)) return(e)
  for (j in seq_along(e)) {
    if (is.call(e[[j]])) e[[j]] <- .pex_qtimecov_checked(e[[j]])
  }
  if (!identical(e[[1L]], as.name("qtimecov"))) return(e)
  a <- as.list(e)
  values <- list()
  if (!is.name(a$luck) && is.null(.pex_number_value(a$luck))) {
    values$.luck <- a$luck
    a$luck <- as.name(".luck")
  }
  checks <- list(do.call(substitute, list(.pex_qtimecov_luck_check, list(.luck = a$luck))))
  if (is.null(.pex_qtimecov_steps(a))) {
    defaults <- .pex_qtimecov_steps(list())
    for (nm in names(defaults)) {
      arg <- substring(nm, 2L)
      values[[nm]] <- if (is.null(a[[arg]])) defaults[[nm]] else a[[arg]]
      a[[arg]] <- as.name(nm)
    }
    checks <- c(checks, as.list(.pex_qtimecov_checks)[-1L])
  }
  keep <- Map(\(nm, v) call("<-", as.name(nm), v), names(values), values)
  block <- as.call(c(list(as.name("{")), unname(keep), checks, list(as.call(a))))
  if (length(values) == 0L) block else call("local", block)
}

# The rule of an event's time (D125): WARDEN's queue takes one number, and
# text stops its compiled code with an unclear message (or R aborts in a debug
# build), TRUE is time 1, and two values or a name make an unknown event.
# `!x` as code that the script writes and reads back unchanged: deparse()
# writes brackets around an x joined by && or ||, which read back as a call of
# `(`, so the brackets are made part of the code (else the script writes its
# numbers with 17 digits, to read back exactly).
.pex_des_not <- function(x) {
  joined <- is.call(x) && (identical(x[[1L]], as.name("&&")) || identical(x[[1L]], as.name("||")))
  call("!", if (joined) call("(", x) else x)
}

.pex_des_time_rule <- function(event, new = FALSE) {
  paste0("the ", if (new) "new ", "time of event ", .pex_q(event),
         " must be one number, or Inf if it does not happen, not ")
}

# Whether a translated time is WARDEN's time plus or minus a finite number,
# such as `curtime + 1`, the cycles of most models: one number, as WARDEN's
# time is one number (finite as it runs the events, and Inf after an end row).
.pex_des_time_plain <- function(e) {
  now <- as.name("curtime")
  finite <- function(x) {
    v <- .pex_number_value(x)
    !is.null(v) && is.finite(v)
  }
  is.call(e) && length(e) == 3L &&
    (identical(e[[1L]], as.name("+")) || identical(e[[1L]], as.name("-"))) &&
    ((identical(e[[2L]], now) && finite(e[[3L]])) || (finite(e[[2L]]) && identical(e[[3L]], now)))
}

# A time of `event` checked as it runs, from the translated formula `e` of its
# row (a number is checked before the run, and a plain time needs no check:
# NULL at the start, `e` in a reaction). At the start, the check of the
# event's name after the row. In a reaction, the value passed to WARDEN: the
# formula's value without its name, which WARDEN would paste to the event's,
# or a stop. A formula other than a name is evaluated once, by
# evalq(check, list(.value = formula)), which binds its value without an
# assignment, so WARDEN's reading of the rows (extract_from_reactions()) finds
# the same rows; it takes about 1.9 us, with() 3.2 us. `new` for a change of
# time.
.pex_des_time_checked <- function(e, event, at_start = FALSE, new = FALSE) {
  if (!is.null(.pex_number_value(e)) || .pex_des_time_plain(e)) return(if (!at_start) e)
  v <- if (at_start) as.name(event) else if (is.name(e)) e else as.name(".value")
  ok <- bquote(is.numeric(.(v)) && length(.(v)) == 1L && !is.na(.(v)))
  fail <- call("stop", .pex_des_time_rule(event, new),
               call("deparse", v, nlines = 1L, control = NULL), ".", call. = FALSE)
  if (at_start) return(call("if", .pex_des_not(ok), fail))
  checked <- call("if", ok, call("unname", v), fail)
  if (is.name(e)) checked else call("evalq", checked, call("list", .value = e))
}

# The translated code `e` with the checks of the arguments of WARDEN's
# compiled helpers as they run (D125): numbers, and luck_adj()'s condq TRUE or
# FALSE. The conditional quantiles and, in PExEasy's copy, luck_adj() check
# the lengths of their numbers (WARDEN's luck_adj() read prevsurv and cursurv
# past their ends, D115); this check names the formula. Arguments
# given by names are checked before the call, in a block; those given by
# other formulas are evaluated once, by evalq() (no assignment, as for times),
# in the order of the helper's arguments, which is the order in which its
# call evaluates them. Values written in the formula keep their plain code:
# they are checked before the run.
.pex_compiled_checked <- function(e) {
  if (!is.call(e)) return(e)
  for (j in seq_along(e)) {
    if (is.call(e[[j]])) e[[j]] <- .pex_compiled_checked(e[[j]])
  }
  fn <- e[[1L]]
  if (!is.symbol(fn) || !as.character(fn) %in% names(.pex_des_compiled)) return(e)
  fname <- as.character(fn)
  a <- as.list(match.call(.pex_des_compiled[[fname]], e))[-1L]
  values <- checks <- list()
  for (nm in names(a)) {
    v <- a[[nm]]
    if (is.logical(v) || !is.null(.pex_number_value(v))) next
    if (!is.name(v)) {
      values[[paste0(".", nm)]] <- v
      v <- a[[nm]] <- as.name(paste0(".", nm))
    }
    if (nm == "condq") {
      ok <- bquote(is.logical(.(v)) && length(.(v)) == 1L && !is.na(.(v)))
      rule <- " must be TRUE or FALSE, not "
    } else {
      ok <- bquote(is.numeric(.(v)))
      rule <- " must be a number or numbers, not "
    }
    checks[[nm]] <- call("if", .pex_des_not(ok), call(
      "stop", paste0(fname, "(): ", nm, rule), call("deparse", v, nlines = 1L, control = NULL),
      ".", call. = FALSE))
  }
  # After the loop, which binds a luck given by a formula to .luck.
  for (nm in if (fname == "luck_adj") c("prevsurv", "cursurv")) {
    v <- a[[nm]]
    if (!is.null(.pex_number_value(v))) next
    checks[[paste(nm, "length")]] <- bquote(
      if (length(.(v)) != 1L && length(.(v)) != length(.(a$luck))) {
        stop(.(paste0("luck_adj(): ", nm, " must have one value or as many as luck (")),
             length(.(a$luck)), "), not ", length(.(v)), ".", call. = FALSE)
      })
  }
  if (length(checks) == 0L) return(e)
  checked <- as.call(c(list(as.name("{")), unname(checks), list(as.call(c(list(fn), a)))))
  if (length(values) == 0L) return(checked)
  call("evalq", checked, as.call(c(list(as.name("list")), values)))
}

# Whether a parsed formula is a value written in it: a number, minus a
# number, text, TRUE, FALSE or NA.
.pex_des_written <- function(e) {
  is.numeric(e) || is.character(e) || is.logical(e) || !is.null(.pex_number_value(e))
}

# The refusal, without its full stop, of a value written in a formula, `e`,
# that breaks the rule `what` of .pex_des_value_rules (`name` is the stream or
# shared value), or NULL: for a value that keeps it, and for other formulas,
# which are checked as they run.
.pex_des_refusal <- function(e, what, name = "") {
  if (!.pex_des_written(e)) return(NULL)
  v <- if (is.null(.pex_number_value(e))) e else .pex_number_value(e)
  rule <- .pex_des_value_rules[[what]]
  if (eval(rule$ok, list(.value = v), baseenv())) return(NULL)
  paste0(sub("%s", name, rule$words, fixed = TRUE), deparse(v, nlines = 1L, control = NULL))
}

# The translated formula `e` checked as it runs by the rule `what` of
# .pex_des_value_rules (`name` is the stream or shared value): code that gives
# the formula's value if it keeps the rule, and otherwise stops with the
# rule's words, the value and `end`. A name is checked as it is; another
# formula is evaluated once, by evalq(), as a time is
# (.pex_des_time_checked()).
.pex_des_value_checked <- function(e, what, name = "", end = ".") {
  rule <- .pex_des_value_rules[[what]]
  v <- if (is.name(e)) e else as.name(".value")
  checked <- call("if", do.call(substitute, list(rule$ok, list(.value = v))), v,
                  call("stop", sub("%s", name, rule$words, fixed = TRUE),
                       call("deparse", v, nlines = 1L, control = NULL), end, call. = FALSE))
  if (is.name(e)) checked else call("evalq", checked, call("list", .value = e))
}

# The translated code `e` with the checks of the values that WARDEN's R
# helpers take, as they run (D126): adj_val()'s from, to, by and discount,
# each an argument that adj_val() evaluates where it evaluated the formula,
# so that WARDEN's order, and the values it leaves alone (by and discount
# when to is from), stay as they were; the amount shared_incr() adds; and
# each read of a random stream's last number, which is one number once drawn
# or set. Values written in the formula are checked before the run, and
# WARDEN's time and previous time, the time plus or minus a number and the
# settings' discount rates need no check.
.pex_helpers_checked <- function(e) {
  if (!is.call(e)) return(e)
  if (identical(e[[1L]], as.name("$")) && identical(e[[3L]], as.name("random_n"))) {
    s <- as.character(e[[2L]])
    return(call("if", call("==", call("length", e), 1L), e, call(
      "stop", paste0("random_n(", s, "): no number has been drawn from the random stream ",
                     .pex_q(s), " for the patient yet; draw_n(", s, ") draws one."),
      call. = FALSE)))
  }
  for (j in seq_along(e)) {
    if (is.call(e[[j]])) e[[j]] <- .pex_helpers_checked(e[[j]])
  }
  if (identical(e[[1L]], as.name("shared_incr")) && !.pex_des_written(e[[3L]])) {
    e[[3L]] <- .pex_des_value_checked(e[[3L]], "amount", as.character(e[[2L]]))
  }
  if (!identical(e[[1L]], as.name("adj_val"))) return(e)
  for (what in c("from", "to", "by", "discount")) {
    j <- switch(what, from = 2L, to = 3L, what)
    v <- e[[j]]
    if (is.null(v) || .pex_des_written(v)) next
    name <- if (is.name(v)) as.character(v) else ""
    if (what %in% c("from", "to") &&
        (name %in% c("curtime", "prevtime") || .pex_des_time_plain(v))) next
    if (what == "discount" && name %in% c("drc", "drq")) next
    end <- if (identical(v, quote(next_event()$time)) ||
               identical(v, quote((next_event()$time - arrival)))) {
      paste0(" (next_event_time() gives no time at a patient's last event, and Inf when the ",
             "events left never happen).")
    } else {
      "."
    }
    e[[j]] <- .pex_des_value_checked(v, what, end = end)
  }
  e
}

# The draws whose parameters are checked as the run goes (D126, D143): R's
# draws of numbers and WARDEN's draw_tte() and rpoisgamma(), with their
# parameters in the order the draws use them. They use the first of several
# values of a parameter for one draw, or recycle them over several draws, and
# take TRUE as 1, without a word. rpoisgamma() mixes the values of a rate or
# theta given for each patient (its number of times to draw comes from all of
# them), so it takes one number each, as draw_tte()'s "poisgamma" does, and
# its count, time observed and repetitions too (L18, D415); draw_tte()'s
# "mvnorm" takes vectors.
.pex_des_draw_pars <- list(
  rexp = "rate", rweibull = c("shape", "scale"), rgamma = c("shape", "rate", "scale"),
  rlnorm = c("meanlog", "sdlog"), rnorm = c("mean", "sd"), runif = c("min", "max"),
  rbeta = c("shape1", "ncp", "shape2"), rbinom = c("size", "prob"), rpois = "lambda",
  rlogis = c("location", "scale"), rnbinom = c("size", "prob", "mu"),
  draw_tte = c("coef1", "coef2", "coef3", "beta_tx"),
  rpoisgamma = c("n", "rate", "theta", "obs_time", "t_reps"))

# The translated code `e` with each draw of .pex_des_draw_pars checked for the
# first patient of each run (WARDEN's patient `pat_i` is 1), or every time
# (`always`, for the items of a run, which come before its patients): the
# draw goes to a function of exactly the arguments given, which stops at a
# parameter that is not a number, or not one number or one for each draw, and
# then makes the draw with those arguments alone, so that the draw sees the
# others missing as when it is called directly (R's rbeta() takes another
# algorithm when ncp is given, and rgamma() refuses both rate and scale). The
# arguments are evaluated once, the number of draws first and the parameters
# in the draw's order, so the draws take the same random numbers; the other
# patients' draws are called as they are, after one comparison. The function
# assigns nothing, as WARDEN reads the assignments of the reactions as the
# items they change.
.pex_draws_checked <- function(e, always = FALSE) {
  if (!is.call(e)) return(e)
  for (j in seq_along(e)) {
    if (is.call(e[[j]])) e[[j]] <- .pex_draws_checked(e[[j]], always)
  }
  fn <- e[[1L]]
  # The translated code names R's draws with their package (stats::rexp).
  fname <- if (is.symbol(fn)) as.character(fn) else if (is.call(fn) && length(fn) == 3L &&
                                                         identical(fn[[1L]], as.name("::"))) {
    as.character(fn[[3L]])
  } else {
    ""
  }
  if (!fname %in% names(.pex_des_draw_pars)) return(e)
  # The engine's draws by the copies of their arguments above, as the web
  # version's engine is not on the search path.
  def <- if (fname %in% c("draw_tte", "rpoisgamma")) .pex_des_seeded[[fname]] else
    get(fname, envir = asNamespace("stats"))
  # The arguments as R matches them, by name in the order of the draw's
  # arguments; a call R would refuse is left to R's own message.
  matched <- tryCatch(match.call(def, as.call(c(list(as.name(fname)), as.list(e)[-1L]))),
                      error = function(err) NULL)
  if (is.null(matched)) return(e)
  given <- as.list(matched)[-1L]
  given_names <- names(given) %||% rep("", length(given))
  named <- given_names[nzchar(given_names)]
  dots <- any(!nzchar(given_names))
  # The number of draws, as R counts them, for which a parameter may give one
  # value each.
  n_name <- if (fname == "draw_tte") "n_chosen" else "n"
  n <- as.name(n_name)
  k <- if (fname == "rpoisgamma" || !n_name %in% named) 1L else
    bquote(if (length(.(n)) == 1L && is.numeric(.(n))) trunc(.(n)) else length(.(n)))
  by_dist <- fname == "draw_tte" && "dist" %in% named
  if (by_dist) k <- bquote(if (!missing(dist) && isTRUE(dist == "poisgamma")) 1L else .(k))
  pars <- intersect(intersect(names(formals(def)), .pex_des_draw_pars[[fname]]), named)
  # An argument given as a name that is missing where it comes from (the live
  # workbook's recording passes each of a draw's arguments on) is missing here
  # too, and is not checked.
  checks <- lapply(pars, function(par) {
    v <- as.name(par)
    bquote(if (!missing(.(v)) && !(is.numeric(.(v)) && length(.(v)) %in% c(1L, .(k)))) {
      stop(.(paste0(fname, "(): ", par, " must be one number")),
           if (isTRUE(.(k) > 1)) paste0(", or one for each of the ", .(k), " draws"), ", not ",
           deparse(.(v), nlines = 1L, control = NULL), ".", call. = FALSE)
    })
  })
  if (by_dist) {
    checks <- list(call("if", quote(missing(dist) || !isTRUE(dist == "mvnorm")),
                        as.call(c(list(as.name("{")), checks))))
  }
  # The number of draws first, as R's draws take it first.
  first <- if (fname != "rpoisgamma" && n_name %in% named) list(n)
  pass <- lapply(named, as.name)
  names(pass) <- named
  if (dots) pass <- c(pass, list(as.name("...")))
  formals_of <- rep(list(quote(expr = )), length(named))
  names(formals_of) <- named
  if (dots) formals_of <- c(formals_of, alist(... = ))
  draw <- call("function", as.pairlist(formals_of),
               as.call(c(list(as.name("{")), first, checks, list(as.call(c(list(fn), pass))))))
  call_to <- call("(", if (always) draw else call("if", quote(pat_i == 1L), draw, fn))
  as.call(c(list(call_to), given))
}

# In a constrained model the patients of a strategy share one event queue,
# whose next event can be another patient's, so next_event_time() reads the
# patient's own with WARDEN's next_event_pt(): the translated code with
# next_event() replaced.
.pex_des_own_queue <- function(e) {
  if (!is.call(e)) return(e)
  if (identical(e, quote(next_event()))) return(quote(next_event_pt()))
  for (j in seq_along(e)) {
    if (is.call(e[[j]])) e[[j]] <- .pex_des_own_queue(e[[j]])
  }
  e
}
