# Units checked through formulas (item 250) ---------------------------------------

# Units of parameters that only say what they measure (item 250), beside the
# times and rates of D262, which are also scaled: they are not scaled.
.pex_dimension_units <- c("probability", "ratio", "utility", "count", "cost")

# A unit as powers of years and of money; NULL is unknown.
.pex_unit_dims <- function(unit) {
  if (unit %in% c("years", "months", "weeks", "days")) return(c(time = 1, money = 0))
  if (startsWith(unit, "per ") && unit %in% names(.pex_param_units)) {
    return(c(time = -1, money = 0))
  }
  if (unit %in% c("probability", "ratio", "utility", "count")) return(c(time = 0, money = 0))
  if (identical(unit, "cost")) return(c(time = 0, money = 1))
  NULL
}

# A unit in words.
.pex_unit_words <- function(d) {
  if (is.null(d)) return("unknown")
  t <- d[["time"]]
  m <- d[["money"]]
  if (t == 0 && m == 0) return("no unit")
  part <- function(x, word) {
    if (x == 0) return(character(0))
    if (x == 1) word else paste0(word, "^", format(x))
  }
  if (m == 0 && t == 1) return("years")
  if (m == 0 && t == -1) return("per year")
  if (m == 1 && t == 0) return("cost")
  if (m == 1 && t == -1) return("cost per year")
  paste(c(part(m, "cost"), part(t, "years")), collapse = " x ")
}

#' Check the units of a model's formulas
#'
#' Carries the units of the parameters through every formula of a Markov
#' model, a partitioned survival model or a decision tree (item 250) and
#' lists the formulas whose units do not agree: a sum of a rate and a
#' probability, a transition probability in years, a cost that is not a cost,
#' and so on. Units come from the parameters' column `unit`: times
#' (`"years"`, `"months"`, `"weeks"`, `"days"`), rates (`"per year"` and the
#' others), and `"probability"`, `"ratio"`, `"utility"`, `"count"` (no unit)
#' and `"cost"`. A parameter without a unit is unknown and checks nothing,
#' so the check grows with the units given; numbers written in formulas take
#' the unit their place needs. `time`, `time_in_state` and `cycle_length`
#' are years; `cycle` and `cycle_in_state` counts. Calculations take the
#' units their formulas give.
#'
#' What each place needs: transition probabilities, starting shares,
#' utilities and survival curves have no unit (rates per year in a model of
#' rates); costs are costs; QALYs and life years counted once (at the start,
#' on entry, in a tree) are years. A sum, a difference, a comparison, the two
#' sides of `ifelse()` and the values of `min()` and `max()` need the same
#' unit; `exp()` and `log()` need none.
#'
#' @param model A `pex_model` of type `"markov"`, `"psm"` or
#'   `"decision_tree"`.
#'
#' @return A data frame of the problems, one row each: `section`, `row`,
#'   `where`, `formula` and `problem`; none when the units agree. The
#'   attribute `calculations` gives each calculation's unit.
#' @export
#' @examples
#' m <- pex_example("hiv")
#' m$parameters$unit[m$parameters$name == "c_zido"] <- "cost"
#' m$parameters$unit[m$parameters$name == "rr_comb"] <- "ratio"
#' pex_check_units(m)
pex_check_units <- function(model) {
  model <- .pex_read_model(model, "pex_check_units")
  if (!model$type %in% c("markov", "psm", "decision_tree")) {
    stop("pex_check_units(): simulations' formulas use their patients' items, which have no ",
         "units; the check is for Markov, partitioned survival and tree models.", call. = FALSE)
  }
  units <- list()
  p <- model$parameters
  for (k in seq_len(nrow(p))) {
    d <- .pex_unit_dims(p$unit[k] %||% "")
    if (!is.null(d)) units[[p$name[k]]] <- d
  }
  if (!identical(model$type, "decision_tree")) {
    units$time <- units$time_in_state <- units$cycle_length <- c(time = 1, money = 0)
    units$cycle <- units$cycle_in_state <- c(time = 0, money = 0)
  }
  problems <- list()
  note <- function(section, row, where, formula, msg) {
    problems[[length(problems) + 1L]] <<- data.frame(
      section = section, row = row, where = where, formula = formula, problem = msg,
      stringsAsFactors = FALSE)
  }
  infer <- function(text, section, row, where) {
    e <- tryCatch(.pex_parse(text, "A formula"), error = function(err) NULL)
    if (is.null(e)) return(NULL)
    e <- tryCatch(.pex_expand_functions(e, .pex_function_defs(model), "A formula"),
                  error = function(err) NULL)
    if (is.null(e)) return(NULL)
    out <- .pex_unit_of(e, units, function(msg) note(section, row, where, text, msg))
    if (identical(out, "any")) NULL else out
  }
  # Calculations in their order, each taking the unit its formula gives.
  calc <- model$calculations
  calc_units <- character(0)
  if (nrow(calc) > 0L) {
    deps <- lapply(calc$expression, function(x) {
      e <- tryCatch(.pex_parse(x, "A calculation"), error = function(err) NULL)
      if (is.null(e)) character(0) else all.vars(e)
    })
    for (k in .pex_calc_order(calc$name, deps)$order) {
      d <- infer(calc$expression[k], "calculations", k, calc$name[k])
      calc_units[calc$name[k]] <- .pex_unit_words(d)
      if (!is.null(d)) units[[calc$name[k]]] <- d
    }
  }
  none <- c(time = 0, money = 0)
  years <- c(time = 1, money = 0)
  money <- c(time = 0, money = 1)
  need <- function(section, rows, wanted_for) {
    df <- model[[section]]
    if (!is.data.frame(df) || nrow(df) == 0L) return(invisible(NULL))
    for (k in rows) {
      text <- df$expression[k]
      if (is.na(text) || !nzchar(trimws(text)) || trimws(text) %in% c("C", "#")) next
      wanted <- wanted_for(df, k)
      where <- .pex_row_labels(df, k, c("expression", "description"))
      d <- infer(text, section, k, where)
      if (!is.null(wanted) && !is.null(d) && !isTRUE(all(d == wanted))) {
        note(section, k, where, text, paste0("gives ", .pex_unit_words(d), " where ",
                                             .pex_unit_words(wanted), " is needed."))
      }
    }
  }
  rates <- identical(model$settings$transitions, "rates")
  cats <- model$cost_categories$name
  value_unit <- function(v, one_off) {
    if (v %in% cats) return(money)
    if (v %in% c("utility", "probability")) return(none)
    if (v %in% c("qaly", "ly")) return(if (one_off) years else none)
    NULL
  }
  if (model$type == "decision_tree") {
    need("node_values", seq_len(NROW(model$node_values)),
         function(df, k) value_unit(df$value[k], TRUE))
  } else {
    need("transitions", seq_len(NROW(model$transitions)),
         function(df, k) if (rates) c(time = -1, money = 0) else none)
    need("initial_shares", seq_len(NROW(model$initial_shares)), function(df, k) none)
    need("curves", seq_len(NROW(model$curves)), function(df, k) none)
    need("state_values", seq_len(NROW(model$state_values)),
         function(df, k) value_unit(df$value[k], FALSE))
    for (sec in c("entry_values", "start_values")) {
      need(sec, seq_len(NROW(model[[sec]])), function(df, k) value_unit(df$value[k], TRUE))
    }
  }
  out <- if (length(problems) > 0L) unique(do.call(rbind, problems)) else
    data.frame(section = character(), row = integer(), where = character(),
               formula = character(), problem = character(), stringsAsFactors = FALSE)
  rownames(out) <- NULL
  attr(out, "calculations") <- calc_units
  out
}

# The unit of an expression: powers of years and money, NULL (unknown) or
# "any" (a number written in the formula, which takes the unit its place
# needs). `say` records a problem.
.pex_unit_of <- function(e, units, say) {
  none <- c(time = 0, money = 0)
  known <- function(u) is.numeric(u)
  same <- function(a, b) known(a) && known(b) && all(a == b)
  # The unit two or more values must share, or a problem.
  agree <- function(us, what) {
    k <- Filter(known, us)
    if (length(k) == 0L) return(if (any(vapply(us, identical, NA, "any"))) "any" else NULL)
    first <- k[[1L]]
    for (u in k[-1L]) {
      if (!all(u == first)) {
        say(paste0(what, " ", .pex_unit_words(first), " and ", .pex_unit_words(u), "."))
        return(NULL)
      }
    }
    if (length(k) < length(us) && any(vapply(us, is.null, NA))) return(NULL)
    first
  }
  unitless <- function(u, fn) {
    if (known(u) && !all(u == 0)) {
      say(paste0(fn, "() takes a value without a unit, not ", .pex_unit_words(u), "."))
    }
  }
  if (is.numeric(e) || is.logical(e)) return("any")
  if (is.character(e)) return(NULL)
  if (is.name(e)) return(units[[as.character(e)]])
  if (!is.call(e)) return(NULL)
  f <- if (is.name(e[[1L]])) as.character(e[[1L]]) else ""
  args <- as.list(e)[-1L]
  u <- function(k) .pex_unit_of(args[[k]], units, say)
  switch(f,
    "(" = u(1L),
    "+" = , "-" = {
      if (length(args) == 1L) return(u(1L))
      agree(list(u(1L), u(2L)), if (f == "+") "adds" else "subtracts")
    },
    "*" = {
      a <- u(1L)
      b <- u(2L)
      if (identical(a, "any")) return(b)
      if (identical(b, "any")) return(a)
      if (known(a) && known(b)) a + b else NULL
    },
    "/" = {
      a <- u(1L)
      b <- u(2L)
      if (identical(b, "any")) return(a)
      if (identical(a, "any")) return(if (known(b)) -b else NULL)
      if (known(a) && known(b)) a - b else NULL
    },
    "^" = {
      a <- u(1L)
      b <- u(2L)
      unitless(b, "A power")
      if (identical(a, "any") || (known(a) && all(a == 0))) return(a)
      if (known(a) && is.numeric(args[[2L]]) && length(args[[2L]]) == 1L) return(a * args[[2L]])
      NULL
    },
    "<" = , ">" = , "<=" = , ">=" = , "==" = , "!=" = {
      agree(list(u(1L), u(2L)), "compares")
      none
    },
    "&" = , "|" = , "!" = , "&&" = , "||" = none,
    ifelse = {
      if (length(args) < 3L) return(NULL)
      agree(list(u(2L), u(3L)), "ifelse() gives")
    },
    min = , max = , pmin = , pmax = {
      agree(lapply(seq_along(args), u), paste0(f, "() takes"))
    },
    exp = , log = , log1p = , expm1 = , log10 = , log2 = {
      unitless(u(1L), f)
      none
    },
    sqrt = {
      a <- u(1L)
      if (known(a)) a / 2 else a
    },
    abs = , round = , floor = , ceiling = , signif = u(1L),
    rate_to_prob = {
      r <- u(1L)
      t <- if (length(args) >= 2L) u(2L) else "any"
      if (known(r) && known(t) && !all(r + t == 0)) {
        say(paste0("rate_to_prob() takes a rate times a time without a unit, not ",
                   .pex_unit_words(r + t), "."))
      } else if (known(r) && identical(t, "any") && !all(r == c(time = -1, money = 0)) &&
                 !all(r == 0)) {
        say(paste0("rate_to_prob() takes a rate, not ", .pex_unit_words(r), "."))
      }
      none
    },
    prob_to_rate = {
      unitless(u(1L), "prob_to_rate")
      c(time = -1, money = 0)
    },
    apply_hr = , apply_rr = , apply_or = , rescale_prob = , combine_prob = {
      for (k in seq_along(args)) {
        if (f == "rescale_prob" && k > 1L) next
        unitless(u(k), f)
      }
      none
    },
    {
      if (startsWith(f, "tp_") || startsWith(f, "surv_")) return(none)
      NULL
    })
}

# Warnings of formulas whose units do not agree (item 250), when parameters
# have units that say what they measure or times and rates.
.pex_check_units <- function(log, model) {
  if (!model$type %in% c("markov", "psm", "decision_tree")) return(invisible(NULL))
  u <- model$parameters$unit %||% character(0)
  if (!any(nzchar(u) & !is.na(u))) return(invisible(NULL))
  found <- tryCatch(pex_check_units(model), error = function(e) NULL)
  if (is.null(found) || nrow(found) == 0L) return(invisible(NULL))
  for (k in seq_len(nrow(found))) {
    log$add("warning", "Units", found$where[k], "Units: ",
            .pex_change_sections[found$section[k]] %||% found$section[k], ", ", found$where[k],
            ": the formula ", found$formula[k], " ", found$problem[k])
  }
  invisible(NULL)
}
