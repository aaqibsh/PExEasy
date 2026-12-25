# Exercises for courses (D310): steps whose checks are declared, not written as
# code, so that the app and R run the same checks and an exercise file from a
# teacher can never run code.

# The kinds of check, and the results an `answer` step can ask for.
.pex_exercise_checks <- c("setting", "has", "count", "parameter", "runs", "answer")
.pex_answer_measures <- c(cost = "cost", qaly = "QALYs", life_years = "life years",
                          icer = "ICER", inmb = "incremental net monetary benefit")
.pex_exercise_sections <- c("states", "strategies", "parameters", "calculations",
                            "cost_categories", "tables", "scenarios")

.pex_exercises <- list(
  list(
    id = "discounting", title = "Discounting and the ICER", example = "hiv",
    intro = paste("The HIV example (Chancellor et al.) discounts costs at 6% a year and",
                  "QALYs not at all. Change both rates to 3.5% a year, as NICE's reference",
                  "case does, and see how the ICER moves."),
    steps = list(
      list(text = "On 2. Settings, set the discount rate for costs to 3.5% a year.",
           check = list(type = "setting", name = "discount_costs", value = 0.035),
           hint = "The page shows rates as percentages: type 3.5."),
      list(text = "Set the discount rate for QALYs and life years to 3.5% a year too.",
           check = list(type = "setting", name = "discount_effects", value = 0.035)),
      list(text = paste("Look at Results. What is the ICER of Combination against Monotherapy,",
                        "in pounds per QALY?"),
           check = list(type = "answer", measure = "icer", strategy = "Combination"),
           hint = paste("The ICER is the difference in costs divided by the difference in",
                        "QALYs, Combination minus Monotherapy.")))),
  list(
    id = "correction", title = "Counting people within a cycle", example = "hiv",
    intro = paste("The HIV example counts people at the end of each yearly cycle. The",
                  "trapezoidal (half-cycle) correction counts them as if moves happened",
                  "half-way through the cycle."),
    steps = list(
      list(text = "On 2. Settings, choose the trapezoidal within-cycle correction.",
           check = list(type = "setting", name = "correction", value = "trapezoid")),
      list(text = "Look at Results. How many QALYs does Monotherapy give now?",
           check = list(type = "answer", measure = "qaly", strategy = "Monotherapy"),
           hint = "The QALYs are in the results table, discounted."))),
  list(
    id = "first_model", title = "A three-state model of your own", example = "",
    intro = paste("Start a new Markov model on 1. Start (Start a new model) and build a",
                  "model of a disease with three states."),
    steps = list(
      list(text = "Make the health states Healthy, Sick and Dead (3. Health states).",
           check = list(type = "has", section = "states",
                        names = c("Healthy", "Sick", "Dead"))),
      list(text = "Make a strategy called Standard care (4. Strategies).",
           check = list(type = "has", section = "strategies", names = "Standard care")),
      list(text = paste("Give each move a probability (6. Transitions): Healthy to Sick 0.1,",
                        "Healthy to Dead 0.02, Sick to Dead 0.2, staying the rest (C); and",
                        "utilities of 1 for Healthy and 0.6 for Sick (7. Costs and",
                        "utilities). The model has to run."),
           check = list(type = "runs")),
      list(text = "What are the discounted QALYs of Standard care?",
           check = list(type = "answer", measure = "qaly", strategy = "Standard care")))))

#' Exercises for courses
#'
#' Lists the exercises that come with PExEasy, reads one from a file, and
#' checks a step of an exercise against a model (D310). Each step has a check
#' of one of these kinds, so that an exercise never runs code: `setting` (a
#' setting has a value), `has` (a section has rows with these names), `count`
#' (a section has at least `n` rows), `parameter` (a parameter has a value),
#' `runs` (the model runs) and `answer` (a number matches a result of the
#' model: the `cost`, `qaly`, `life_years`, `icer` or `inmb` of a strategy,
#' the last two against the comparator, within a relative `tolerance`, by
#' default 1%). The app's card *Exercises for courses* runs them step by step.
#'
#' @param id A built-in exercise's id, from `pex_exercises()`.
#' @param file A JSON file of an exercise of your own: `id`, `title`, `intro`,
#'   `example` (an example to open first, or empty) and `steps`, each with
#'   `text`, `check` (its `type` and fields) and, if you like, `hint`.
#' @return `pex_exercises()`: a data frame of the built-in exercises (`id`,
#'   `title`, `steps`). `pex_exercise()`: the exercise, a list.
#' @export
#' @examples
#' pex_exercises()
#' ex <- pex_exercise("discounting")
#' m <- pex_example("hiv")
#' pex_check_step(m, ex, 1)
#' m$settings$discount_costs <- 0.035
#' pex_check_step(m, ex, 1)
pex_exercises <- function() {
  data.frame(id = vapply(.pex_exercises, `[[`, "", "id"),
             title = vapply(.pex_exercises, `[[`, "", "title"),
             steps = vapply(.pex_exercises, function(x) length(x$steps), 1L),
             stringsAsFactors = FALSE)
}

#' @rdname pex_exercises
#' @export
pex_exercise <- function(id = NULL, file = NULL) {
  fn <- "pex_exercise"
  if (is.null(file)) {
    ids <- vapply(.pex_exercises, `[[`, "", "id")
    if (!is.character(id) || length(id) != 1L || !id %in% ids) {
      stop(fn, "(): 'id' must be one of ", paste(.pex_q(ids), collapse = ", "), ".",
           call. = FALSE)
    }
    return(.pex_exercises[[match(id, ids)]])
  }
  if (!is.character(file) || length(file) != 1L || !file.exists(file)) {
    stop(fn, "(): 'file' must be the path of an exercise's JSON file.", call. = FALSE)
  }
  if (file.size(file) > 1e6) stop(fn, "(): the file is larger than 1 MB.", call. = FALSE)
  json <- .pex_utf8(.pex_drop_bom(readChar(file, file.size(file), useBytes = TRUE)),
                    guess = FALSE)
  if (.pex_json_depth(json) > .pex_json_max_depth) {
    stop(fn, "(): the file is nested too deeply to be an exercise.", call. = FALSE)
  }
  x <- tryCatch(jsonlite::parse_json(json, simplifyVector = FALSE),
                error = function(e) stop(fn, "(): the file is not valid JSON.", call. = FALSE))
  .pex_exercise_valid(x, fn)
}

# An exercise read from a file, checked field by field: texts are single
# texts, the steps a list, and each check one of the declared kinds with the
# fields it needs. Returns the exercise with its numbers as numbers.
.pex_exercise_valid <- function(x, fn) {
  bad <- function(...) stop(fn, "(): ", ..., call. = FALSE)
  text1 <- function(v) is.character(v) && length(v) == 1L && !is.na(v)
  if (!is.list(x) || !text1(x$id) || !text1(x$title)) {
    bad("an exercise needs an 'id' and a 'title'.")
  }
  x$intro <- if (is.null(x$intro)) "" else x$intro
  x$example <- if (is.null(x$example)) "" else x$example
  if (!text1(x$intro) || !text1(x$example)) bad("'intro' and 'example' must be texts.")
  examples <- c(eval(formals(pex_example)$name), names(.pex_example_aliases))
  if (nzchar(x$example) && !x$example %in% examples) {
    bad("'example' is not one of PExEasy's examples.")
  }
  if (!is.list(x$steps) || length(x$steps) == 0L || length(x$steps) > 100L) {
    bad("'steps' must be a list of 1 to 100 steps.")
  }
  x$steps <- lapply(seq_along(x$steps), function(k) {
    s <- x$steps[[k]]
    where <- paste0("step ", k, ": ")
    if (!is.list(s) || !text1(s$text)) bad(where, "it needs a 'text'.")
    if (!is.null(s$hint) && !text1(s$hint)) bad(where, "'hint' must be a text.")
    ck <- s$check
    if (!is.list(ck) || !text1(ck$type) || !ck$type %in% .pex_exercise_checks) {
      bad(where, "'check' needs a 'type': ", paste(.pex_exercise_checks, collapse = ", "), ".")
    }
    num1 <- function(v) is.numeric(v) && length(v) == 1L && is.finite(v)
    ok <- switch(ck$type,
      setting = text1(ck$name) && length(ck$value) == 1L &&
        (num1(ck$value) || text1(ck$value) || is.logical(ck$value)),
      has = text1(ck$section) && ck$section %in% .pex_exercise_sections &&
        length(ck$names) > 0L && all(vapply(ck$names, text1, TRUE)),
      count = text1(ck$section) && ck$section %in% .pex_exercise_sections && num1(ck$n),
      parameter = text1(ck$name) && num1(ck$value),
      runs = TRUE,
      answer = text1(ck$measure) && ck$measure %in% names(.pex_answer_measures) &&
        text1(ck$strategy) && (is.null(ck$tolerance) || num1(ck$tolerance)))
    if (!isTRUE(ok)) {
      bad(where, "its '", ck$type, "' check is missing a field or has a wrong one.")
    }
    if (!is.null(ck$names)) ck$names <- unlist(ck$names)
    s$check <- ck
    s
  })
  x
}

#' @rdname pex_exercises
#' @param model The student's model.
#' @param exercise An exercise, from `pex_exercise()`.
#' @param step The step's number.
#' @param answer The student's number, for an `answer` step.
#' @return `pex_check_step()`: a list of `pass` (`TRUE` or `FALSE`) and
#'   `feedback`, a sentence for the student.
#' @export
pex_check_step <- function(model, exercise, step, answer = NULL) {
  fn <- "pex_check_step"
  model <- .pex_read_model(model, fn)
  if (!is.list(exercise) || !is.list(exercise$steps)) {
    stop(fn, "(): 'exercise' must be an exercise from pex_exercise().", call. = FALSE)
  }
  if (!is.numeric(step) || length(step) != 1L || !step %in% seq_along(exercise$steps)) {
    stop(fn, "(): 'step' must be a step's number, 1 to ", length(exercise$steps), ".",
         call. = FALSE)
  }
  s <- exercise$steps[[step]]
  ck <- s$check
  hint <- if (is.null(s$hint)) "" else paste0(" Hint: ", s$hint)
  result <- function(pass, feedback) {
    list(pass = pass, feedback = if (pass) feedback else paste0(feedback, hint))
  }
  same <- function(a, b) {
    if (is.numeric(b)) {
      is.numeric(a) && length(a) == 1L && !is.na(a) && abs(a - b) <= 1e-9 * max(1, abs(b))
    } else {
      identical(as.character(a), as.character(b))
    }
  }
  switch(ck$type,
    setting = {
      v <- model$settings[[ck$name]]
      if (same(v, ck$value)) result(TRUE, "Done.")
      else result(FALSE, paste0("Not yet: the setting ", ck$name, " is ",
                                if (is.null(v)) "not set" else format(v), "."))
    },
    has = {
      missing <- setdiff(ck$names, model[[ck$section]]$name)
      if (length(missing) == 0L) result(TRUE, "Done.")
      else result(FALSE, paste0("Not yet: ", paste(.pex_q(missing), collapse = ", "),
                                if (length(missing) == 1L) " is" else " are", " missing."))
    },
    count = {
      n <- NROW(model[[ck$section]])
      if (n >= ck$n) result(TRUE, "Done.")
      else result(FALSE, paste0("Not yet: there are ", n, ", and ", ck$n, " are needed."))
    },
    parameter = {
      v <- model$parameters$value[match(ck$name, model$parameters$name)]
      if (length(v) == 1L && same(suppressWarnings(as.numeric(v)), ck$value)) {
        result(TRUE, "Done.")
      } else {
        result(FALSE, paste0("Not yet: check the parameter ", .pex_q(ck$name), "."))
      }
    },
    runs = {
      err <- tryCatch({
        pex_run(model)
        NULL
      }, error = function(e) conditionMessage(e))
      if (is.null(err)) result(TRUE, "The model runs.")
      else result(FALSE, paste("The model does not run yet:", err))
    },
    answer = .pex_check_answer(model, ck, answer, result))
}

# An `answer` step: the student's number against the model's result, within
# a relative tolerance (1% unless the step gives one). The feedback never
# gives the result away when the answer is wrong.
.pex_check_answer <- function(model, ck, answer, result) {
  if (!is.numeric(answer) || length(answer) != 1L || !is.finite(answer)) {
    return(result(FALSE, "Type a number as your answer."))
  }
  res <- tryCatch(pex_run(model), error = function(e) conditionMessage(e))
  if (is.character(res)) return(result(FALSE, paste("The model does not run:", res)))
  sm <- res$summary
  row <- match(ck$strategy, sm$strategy)
  if (is.na(row)) {
    return(result(FALSE, paste0("The model has no strategy ", .pex_q(ck$strategy), ".")))
  }
  ref <- match(model$settings$comparator %||% sm$strategy[1L], sm$strategy)
  if (is.na(ref)) ref <- 1L
  wtp <- model$settings$wtp
  truth <- switch(ck$measure,
    cost = sm$cost[row], qaly = sm$qaly[row], life_years = sm$ly[row],
    icer = (sm$cost[row] - sm$cost[ref]) / (sm$qaly[row] - sm$qaly[ref]),
    inmb = wtp * (sm$qaly[row] - sm$qaly[ref]) - (sm$cost[row] - sm$cost[ref]))
  if (ck$measure %in% c("icer", "inmb") && row == ref) {
    return(result(FALSE, paste0(.pex_q(ck$strategy), " is the comparator: choose another ",
                                "comparator on 2. Settings.")))
  }
  tol <- if (is.null(ck$tolerance)) 0.01 else ck$tolerance
  if (is.finite(truth) && abs(answer - truth) <= max(tol * abs(truth), 1e-9)) {
    result(TRUE, paste0("Right: the model gives ", format(signif(truth, 6), big.mark = ","),
                        " (", .pex_answer_measures[[ck$measure]], ")."))
  } else {
    result(FALSE, paste0("Not quite: check the ", .pex_answer_measures[[ck$measure]], " of ",
                         .pex_q(ck$strategy), " in the results."))
  }
}
