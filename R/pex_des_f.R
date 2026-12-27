# PExEasy patient-level simulations (D86) ---------------------------------------
#
# A simulation model (type "des") is run by WARDEN's run_sim(): the parameters
# and calculations become constants of each run, the items the inputs of each
# run, patient and patient in a strategy, and the reactions the code of
# WARDEN's events. WARDEN evaluates that code in its own environments, not in
# PExEasy's sandbox, so every formula is checked against the functions of
# .pex_des_funs and the names it may use before it is translated; the
# translation adds only fixed code around the formulas.

.pex_des_levels <- c("run", "patient", "patient_strategy")
.pex_des_actions <- c("set", "schedule", "change_time", "remove", "end", "set_random_n",
                      "release", "signal")
.pex_des_kinds <- c("cost", "qaly", "other")
.pex_des_accruals <- c("ongoing", "instant", "cycle")
.pex_des_max_patients <- 1e6
# The most health states that the results of a simulation show (D176).
.pex_des_max_states <- 50L

# Resources the patients of a strategy share (D90): their kinds, the
# functions of formulas that use them with the kind of resource each takes,
# those that only reactions to events can use, and the methods of WARDEN's
# resources that the others call, as r$method().
.pex_des_resource_kinds <- c("units", "shared", "sessions")
.pex_des_resource_funs <- c(seize = "units", n_free = "units", n_using = "units",
                            utilization = "units", queue_size = "units",
                            had_to_queue = "units", queue_time = "units",
                            leave_queue = "units",
                            shared_value = "shared", shared_add = "shared",
                            book_session = "sessions")
.pex_des_event_only <- c("seize", "had_to_queue", "queue_time", "shared_add", "leave_queue",
                         "book_session")
# The names of the kinds of resources in messages, and examples of their names.
.pex_des_kind_words <- c(units = "a resource of units", shared = "a shared value",
                         sessions = "a resource of group sessions")
.pex_des_kind_examples <- c(units = "beds", shared = "counter", sessions = "groups")

# A resource of group sessions (item 222): patients are seen in groups, in
# sessions held every `interval` (in the simulation's time) from `first`,
# each with `seats` places. book_session() gives the patient whose reaction
# calls it the place in the first session at or after the current time that
# has one free, and returns that session's time; the places booked are the
# resource's shared value, so that the patients of a strategy share them (a
# constrained model, whose patients run in the order of their events).
.pex_book_session <- function(sessions, now) {
  s <- sessions$value()
  if (!(is.numeric(now) && length(now) == 1L && is.finite(now))) {
    stop("book_session(): the time is not a finite number.", call. = FALSE)
  }
  j <- max(1L, as.integer(ceiling((now - s$first) / s$interval - 1e-9)) + 1L)
  counts <- s$counts
  while (j <= length(counts) && counts[j] >= s$seats) j <- j + 1L
  if (j > length(counts)) counts[(length(counts) + 1L):j] <- 0L
  counts[j] <- counts[j] + 1L
  s$counts <- counts
  sessions$modify(s)
  s$first + (j - 1L) * s$interval
}

# A schedule of sessions, "interval" or "interval; first" (item 222): a list
# of the two numbers, or the reason it cannot be read.
.pex_res_sessions <- function(text) {
  parts <- trimws(strsplit(trimws(text %||% ""), ";", fixed = TRUE)[[1L]])
  v <- .pex_as_number(parts)
  if (!length(parts) %in% 1:2 || anyNA(v)) {
    return(paste0("write the time between sessions, and optionally the first session's ",
                  "time, as \"0.25\" or \"0.25; 0.1\""))
  }
  if (!is.finite(v[1L]) || v[1L] <= 0) return("the time between sessions must be above 0")
  first <- if (length(v) == 2L) v[2L] else 0
  if (!is.finite(first) || first < 0) return("the first session's time must be 0 or more")
  list(interval = v[1L], first = first)
}
.pex_des_resource_methods <- c(n_free = "n_free", n_using = "n_using",
                               utilization = "utilization", queue_size = "queue_size",
                               had_to_queue = "had_to_queue",
                               queue_time = "queue_wait_time_current", shared_value = "value")

# The functions of formulas that draw random numbers, and WARDEN's draws
# that do unless they are given a seed, with their arguments (a seed can be
# given by position). In a constrained model, a patient's waits for resources
# can change the order of its events, and so which of its random numbers each
# event gets.
.pex_des_random_funs <- c("rexp", "rweibull", "rgamma", "rlnorm", "rnorm", "runif", "rbeta",
                          "rbinom", "rpois", "rlogis", "rnbinom", "rgengamma", "rgenf",
                          "rgompertz",
                          "rllogis", "rweibullPH", "mvrnorm", "sample", "sample.int")
.pex_des_seeded <- list(
  draw_tte = \(n_chosen, dist, coef1 = NULL, coef2 = NULL, coef3 = NULL, ..., beta_tx = NULL,
              seed = NULL) NULL,
  rcond_gompertz = \(n, shape, rate, lower_bound, seed) NULL,
  rcond_gompertz_lu = \(n, shape, rate, lower_bound, upper_bound, seed) NULL,
  rgamma_mse = \(n, mean_v, se, seed) NULL,
  rbeta_mse = \(n, mean_v, se, seed) NULL,
  rdirichlet = \(n, alpha, seed) NULL,
  rdirichlet_prob = \(n, alpha, se, seed) NULL,
  rpoisgamma = \(n, rate, theta = NULL, obs_time = 1, t_reps, seed = NULL,
                return_ind_rate = FALSE, return_df = FALSE) NULL
)

# PExEasy's built-in names and WARDEN's names for them. `psa` is TRUE in
# the runs of a probabilistic analysis, where an item can draw its own
# values, as WARDEN's articles do with `psa_bool`.
.pex_des_builtins <- c(strategy = "arm", time = "curtime", previous_time = "prevtime",
                       patient = "pat_i", patients = "npats", run = "simulation",
                       discount_costs = "drc", discount_effects = "drq", psa = "psa_bool")

# Functions whose arguments include formulas of time: in `a` and `b` of
# qtimecov() and `value` of adj_val(), the name `at` is the time at which
# WARDEN evaluates them (its `.time`). The templates match the arguments;
# adj_val()'s `vectorized` is WARDEN's `vectorized_f`.
.pex_des_timed <- list(
  qtimecov = function(luck, a, b, dist, dt, max_time, start_time) NULL,
  adj_val = function(from, to, by, value, discount, vectorized) NULL
)
.pex_des_time_args <- list(qtimecov = c("a", "b"), adj_val = "value")
# WARDEN's compiled helpers that formulas can call, with their arguments as
# WARDEN takes them (those without a default are needed). They take numbers,
# and luck_adj()'s condq TRUE or FALSE: Rcpp stops on text with an unclear
# message (or R aborts in a debug build) and takes TRUE as 1 and condq = NA as
# TRUE (D125). Values written in a formula are checked before the run, others
# as it runs (.pex_compiled_checked()).
.pex_des_compiled <- list(
  luck_adj = \(prevsurv, cursurv, luck, condq = TRUE) NULL,
  qcond_exp = \(rnd, rate) NULL,
  qcond_weibull = \(rnd, shape, scale, lower_bound = 0) NULL,
  qcond_weibullPH = \(rnd, shape, scale, lower_bound = 0) NULL,
  qcond_llogis = \(rnd, shape, scale, lower_bound = 0) NULL,
  qcond_gompertz = \(rnd, shape, rate, lower_bound = 0) NULL,
  qcond_lnorm = \(rnd, meanlog, sdlog, lower_bound, s_obs) NULL,
  qcond_norm = \(rnd, mean, sd, lower_bound, s_obs) NULL,
  qcond_gamma = \(rnd, shape, rate, lower_bound, s_obs) NULL
)
# The values that WARDEN's R helpers take, and a random stream's last number
# (D126): the condition each value, .value, must meet, and the words that
# refuse it, before the value (%s is the name of the stream or shared value).
# A random stream's last number is a uniform number, which quantile functions
# take from 0 to 1, and an amount added to a shared value keeps it one finite
# number (TRUE counts 1). adj_val()'s from and to are times and by a step of
# time, which seq() takes, stopping with an unclear message on Inf and going
# past to with a step below 0; discount is a rate, as the settings' rates,
# which WARDEN's compiled discounting takes (text stops it, or aborts R where
# it is built for debugging). Values written in a formula are checked before
# the run, others as it runs (.pex_helpers_checked()).
.pex_des_value_rules <- list(
  # A patient's priority in a queue (item 136): lower numbers first.
  priority = list(
    ok = quote(is.numeric(.value) && length(.value) == 1L && is.finite(.value) &&
                 .value == round(.value) && abs(.value) < 1e9),
    words = "seize(): the priority in the queue of '%s' must be one whole number, not "),
  random_n = list(
    ok = quote(is.numeric(.value) && length(.value) == 1L && !is.na(.value) && .value >= 0 &&
                 .value <= 1),
    words = paste0("the last number drawn from the random stream '%s' must be one number from ",
                   "0 to 1, not ")),
  amount = list(
    ok = quote((is.numeric(.value) || is.logical(.value)) && length(.value) == 1L &&
                 is.finite(.value)),
    words = paste0("shared_add(): the amount added to '%s' must be one finite number, or TRUE ",
                   "or FALSE, not ")),
  from = list(ok = quote(is.numeric(.value) && length(.value) == 1L && is.finite(.value)),
              words = "adj_val(): from must be one finite number, not "),
  to = list(ok = quote(is.numeric(.value) && length(.value) == 1L && is.finite(.value)),
            words = "adj_val(): to must be one finite number, not "),
  by = list(ok = quote(is.numeric(.value) && length(.value) == 1L && is.finite(.value) &&
                         .value > 0),
            words = "adj_val(): by, the step of time, must be one finite number above 0, not "),
  discount = list(
    ok = quote(is.numeric(.value) && length(.value) == 1L && !is.na(.value) && .value >= 0 &&
                 .value < 1),
    words = paste0("adj_val(): discount must be a discount rate, one number of 0 or more and ",
                   "below 1, such as discount_effects, not "))
)
# The parameters a and b of qtimecov() for each of WARDEN's distributions:
# what each is and the values it takes, "any" number, "positive" (above 0) or
# "nonnegative" (0 or more), all finite. A rate or scale that multiplies the
# hazard can be 0, a hazard of 0 until a formula of `at` changes it. A
# Gompertz shape can be any number: 0 is the exponential distribution, and
# below 0 some never have the event (calls.md, test question 10). For other
# values WARDEN gave a time the curve does not give, or none; PExEasy's copy of
# qtimecov() refuses them too, with a message that does not name the formula
# (D115, D171).
.pex_qtimecov_pars <- list(
  exp = list(a = c("the rate", "nonnegative")),
  gamma = list(a = c("the shape", "positive"), b = c("the rate", "positive")),
  lnorm = list(a = c("the mean of the log of the time", "any"),
               b = c("the SD of the log of the time", "positive")),
  norm = list(a = c("the mean", "any"), b = c("the SD", "positive")),
  weibull = list(a = c("the shape", "positive"), b = c("the scale", "positive")),
  weibullPH = list(a = c("the shape", "positive"), b = c("the scale", "nonnegative")),
  llogis = list(a = c("the shape", "positive"), b = c("the scale", "positive")),
  gompertz = list(a = c("the shape", "any"), b = c("the rate", "nonnegative"))
)
.pex_qtimecov_dists <- names(.pex_qtimecov_pars)

# qtimecov() takes steps of dt from start_time until the event comes within
# a step or the time reaches max_time, both times of the simulation like
# curtime. PExEasy's copy refuses a dt of 0 or below, a max_time of Inf and a
# max_time before start_time, with which WARDEN's never ended or gave a time
# in the past (D115); these checks name the formula, and also refuse a
# max_time of 0, a start_time of max_time and more than a million steps, which
# take about half a second, for each call.
# The checks of the values .dt, .max_time and .start_time, and of the luck,
# .luck, a probability below 1 (1 is a time after any max_time): of the
# numbers written in a formula before the run, of other formulas as they run,
# and of the luck at each call (.pex_qtimecov_checked()).
.pex_qtimecov_checks <- quote({
  if (!(is.numeric(.dt) && length(.dt) == 1L && !is.na(.dt) && .dt > 0)) {
    stop("qtimecov(): dt must be a number of years above 0, not ", deparse1(.dt), ".",
         call. = FALSE)
  }
  if (!(is.numeric(.max_time) && length(.max_time) == 1L && is.finite(.max_time) &&
        .max_time > 0)) {
    stop("qtimecov(): max_time must be a number of years above 0 and below Inf, not ",
         deparse1(.max_time), ".", call. = FALSE)
  }
  if (!(is.numeric(.start_time) && length(.start_time) == 1L && !is.na(.start_time) &&
        .start_time >= 0 && .start_time < .max_time)) {
    stop("qtimecov(): start_time must be a number of years, 0 or more and before max_time (",
         .max_time, "), not ", deparse1(.start_time), ".", call. = FALSE)
  }
  if ((.max_time - .start_time) / .dt > 1e6) {
    stop("qtimecov(): from start_time to max_time is more than a million steps of dt, ",
         "which can take hours; give a larger dt or a smaller max_time.", call. = FALSE)
  }
})
.pex_qtimecov_luck_check <- quote(
  if (!(is.numeric(.luck) && length(.luck) == 1L && !is.na(.luck) && .luck >= 0 &&
        .luck < 1)) {
    stop("qtimecov(): luck must be a number of 0 or more and below 1, not ", deparse1(.luck),
         ".", call. = FALSE)
  }
)

# The check of a number .pex_value written as qtimecov()'s parameter `par`
# ("a" or "b") of the distribution `dist`, before the run, as code that
# returns the value if it is a number of its kind and stops otherwise; the
# run checks the other values (D238).
.pex_qtimecov_check <- function(dist, par) {
  p <- .pex_qtimecov_pars[[dist]][[par]]
  ok <- quote(is.finite(.pex_value))
  range <- "between -Inf and Inf"
  if (p[2L] == "positive") {
    ok <- call("&&", ok, quote(.pex_value > 0))
    range <- "above 0 and below Inf"
  } else if (p[2L] == "nonnegative") {
    ok <- call("&&", ok, quote(.pex_value >= 0))
    range <- "of 0 or more and below Inf"
  }
  start <- paste0("qtimecov() with ", .pex_q(dist), ": ", par, " (", p[1L], ") must be a number ",
                  range, ", not ")
  call("if", ok, quote(.pex_value),
       bquote(stop(.(start), deparse1(.pex_value), ".", call. = FALSE)))
}

# The values of qtimecov()'s steps for its checks, with WARDEN's defaults for
# those not given, or NULL if one is given by a formula other than a number.
.pex_qtimecov_steps <- function(a) {
  steps <- list(.dt = 0.1, .max_time = 100, .start_time = 0)
  for (nm in intersect(c("dt", "max_time", "start_time"), names(a))) {
    v <- .pex_number_value(a[[nm]])
    if (is.null(v)) return(NULL)
    steps[[paste0(".", nm)]] <- v
  }
  steps
}

# Names that WARDEN keeps in the environments where it evaluates the model,
# or uses as columns of its patient-level data, and the endings of the
# columns it adds for each outcome. A parameter, item or event with one of
# these names would overwrite WARDEN's own.
.pex_warden_names <- c(
  "arm", "arm_list", "categories_for_export", "cur_evtlist", "curtime", "evt", "i", "pat_i",
  "prevtime", "sens", "simulation", "sens_name_used", "list_env", "uc_lists", "npats", "ipd",
  "psa_bool", "init_event_list", "precision_times", "evt_react_list", "input_out", "n_sim",
  "sensitivity_bool", "n_sensitivity", "length_sensitivities", "sensitivity_names",
  "sens_iter_local", "timed_freq", "debug", "accum_backwards", "continue_on_error",
  "log_list", "log_sink", "n_elem_before", "n_sens_before", "drc", "drq", "evt_arm",
  "evt_arm_lookup", "ongoing_inputs_lu", "env_setup_pt", "env_setup_arm", "names_rm_debug",
  "evtname", "evttime", "pat_id", "nexttime", "sensitivity", "number_events", "lys",
  "qalys", "costs", "lys_undisc", "qalys_undisc", "costs_undisc", "total_lys",
  "total_qalys", "total_costs", "total_lys_undisc", "total_qalys_undisc",
  "total_costs_undisc"
)
# The items that hold the cycles of an outcome counted per cycle, WARDEN's
# names for them, and their values when there is no such item: a year, from
# time 0, with no limit.
.pex_cycle_endings <- c(length = "_cycle_l", start = "_cycle_starttime", most = "_max_cycles")
.pex_cycle_defaults <- c(length = 1, start = 0, most = NA_real_)
.pex_cycle_items <- function(outcomes) {
  v <- outcomes$variable[outcomes$accrual == "cycle" & nzchar(outcomes$variable)]
  as.vector(outer(v, .pex_cycle_endings, paste0))
}

.pex_warden_suffixes <- c("_undisc", "_lastupdate", "_cycle_l", "_cycle_starttime",
                          "_max_cycles")

# A translated formula reading the time since the patient arrived (D330): the
# engine's clock (curtime), the time of the previous event (prevtime, 0 before
# a patient's first event, so at most the arrival then) and an event's time
# (get_event()), less the arrival.
.pex_des_since_arrival <- function(e) {
  arrival <- as.name("arrival")
  if (is.name(e)) {
    if (identical(e, as.name("curtime"))) return(call("(", call("-", e, arrival)))
    if (identical(e, as.name("prevtime"))) {
      return(call("max", call("-", e, arrival), 0))
    }
    return(e)
  }
  if (!is.call(e)) return(e)
  if (identical(e[[1L]], as.name("get_event"))) return(call("(", call("-", e, arrival)))
  # A group session is booked on the analysis's clock, which its patients
  # share, and its time given on the patient's (item 222).
  if (identical(e[[1L]], as.name(".pex_book_session"))) {
    return(call("(", call("-", e, arrival)))
  }
  for (j in seq_along(e)[-1L]) {
    if (!is.null(e[[j]]) && !identical(e[[j]], quote(expr = ))) {
      e[[j]] <- .pex_des_since_arrival(e[[j]])
    }
  }
  e
}

.pex_des_reserved <- function() {
  unique(c(.pex_reserved_names(), names(.pex_des_builtins), .pex_warden_names,
           .pex_des_sim_funs, "at", "patient_data"))
}

# Sections ------------------------------------------------------------------------

# Blank rows are dropped; a blank choice takes its default.
.pex_norm_items <- function(x) {
  out <- .pex_df(x, "items")
  out <- .pex_rows(out, nzchar(out$name) | nzchar(out$description) | nzchar(out$expression))
  out$level <- tolower(out$level)
  out$level[!nzchar(out$level)] <- "patient_strategy"
  out
}

.pex_norm_events <- function(x) {
  out <- .pex_named_df(x, "events")
  .pex_rows(out, nzchar(out$name) | nzchar(out$description))
}

.pex_norm_resources <- function(x) {
  out <- .pex_df(x, "resources")
  out <- .pex_rows(out, nzchar(out$name) | nzchar(out$description) | nzchar(out$expression))
  out$kind <- tolower(out$kind)
  out$kind[!nzchar(out$kind)] <- "units"
  out
}

.pex_norm_reactions <- function(x) {
  out <- .pex_df(x, "reactions")
  out <- .pex_rows(out, Reduce(`|`, lapply(out, nzchar)))
  out$action <- tolower(out$action)
  out$action[!nzchar(out$action)] <- "set"
  out
}

.pex_norm_outcomes <- function(x) {
  out <- .pex_df(x, "outcomes")
  out <- .pex_rows(out, nzchar(out$variable) | nzchar(out$description))
  out$kind <- tolower(out$kind)
  out$kind[!nzchar(out$kind)] <- "cost"
  out$accrual <- tolower(out$accrual)
  out$accrual[!nzchar(out$accrual)] <- "ongoing"
  # A blank perspective is the payer's, as in files written before (L38).
  out$perspective <- tolower(out$perspective)
  out$perspective[!nzchar(out$perspective)] <- "payer"
  out
}

# Checks --------------------------------------------------------------------------

.pex_check_des_settings <- function(log, model) {
  s <- model$settings
  # The warm-up of the resources' statistics (item 136).
  wu <- s$warmup %||% 0
  if (!(is.numeric(wu) && length(wu) == 1L && is.finite(wu) && wu >= 0)) {
    log$add("error", "Settings", "warmup", "The warm-up must be a number of years, 0 or more.")
  } else if (wu > 0 && !any(model$resources$kind == "units")) {
    log$add("warning", "Settings", "warmup", "The warm-up is for the statistics of resources ",
            "of units, and the simulation has none.")
  }
  res <- model$resources
  for (k in which(res$kind == "units")) {
    for (col in c("cost_per_use", "cost_in_use", "cost_per_unit")) {
      v <- res[[col]][k] %||% NA_real_
      if (!is.na(v) && !(is.finite(v) && v >= 0)) {
        log$add("error", "Resources", res$name[k], "Resource ", .pex_q(res$name[k]), ": its ",
                gsub("_", " ", col), " must be a number, 0 or more.")
      }
    }
  }
  ok_count <- function(x, lowest, highest = Inf) {
    is.numeric(x) && length(x) == 1L && is.finite(x) && x == round(x) && x >= lowest &&
      x <= highest
  }
  n_ok <- ok_count(s$patients, 1, .pex_des_max_patients)
  if (!n_ok) {
    log$add("error", "Settings", "patients", "The number of patients must be a whole ",
            "number from 1 to ", format(.pex_des_max_patients, big.mark = ",",
                                        scientific = FALSE), ".")
  }
  if (!ok_count(s$simulation_seed, 1, .Machine$integer.max)) {
    log$add("error", "Settings", "simulation_seed", "The simulation seed must be a whole ",
            "number from 1 to ", format(.Machine$integer.max, big.mark = ","), ".")
  }
  # Patients drawn from the patient data (WARDEN's replicate_profiles()); the
  # weights themselves are checked with the patient data.
  if (!identical(s$patient_rows, "in_order")) {
    if (nrow(model$patient_data) == 0L) {
      log$add("error", "Settings", "patient_rows", "The simulated patients are drawn from ",
              "the patient data, but the model has none: add patient data on the items ",
              "page, or give the patients its rows in order.")
    } else if (!is.na(s$patient_weight) &&
               !s$patient_weight %in% model$patient_data$variable) {
      log$add("error", "Settings", "patient_weight", .pex_q(s$patient_weight), " is not a ",
              "variable of the patient data, so it cannot give the weights of the draw.")
    }
  }
  # Patients who arrive over time (D330): their first events move by their
  # arrival time, so nothing may count before it, and the name is theirs.
  if (length(s$arrival) == 1L && !is.na(s$arrival)) {
    if (identical(s$accumulate, "backward")) {
      log$add("error", "Settings", "arrival", "Patients who arrive over time need values ",
              "that accumulate forward: accumulated backward, a patient's first event would ",
              "count the time before the patient arrived.")
    }
    taken <- c(model$parameters$name, model$calculations$name, unique(model$tables$name),
               .pex_norm_items(model$items)$name)
    if ("arrival" %in% taken) {
      log$add("error", "Settings", "arrival", "Patients who arrive over time keep their ",
              "arrival time in the name 'arrival', which the model already uses: rename it.")
    }
    it <- .pex_norm_items(model$items)
    run_start <- it$name[it$level == "run" & endsWith(it$name, .pex_cycle_endings[["start"]])]
    for (nm in run_start) {
      log$add("error", "Items", nm, "With patients who arrive over time, ", .pex_q(nm),
              " (when the cycles of an outcome start) is a time of each patient: give it ",
              "the level 'patient' or 'patient_strategy'.")
    }
  }
  # The item that holds each patient's group (item 252): a patient's item,
  # and the patients on one clock, so that a group's members run together.
  gi <- s$group_item
  if (length(gi) == 1L && !is.na(gi)) {
    it <- .pex_norm_items(model$items)
    if (!isTRUE(it$level[match(gi, it$name)] == "patient")) {
      log$add("error", "Settings", "group_item", .pex_q(gi), " is not an item of each patient ",
              "(of the level 'patient'), so it cannot hold the patients' groups.")
    }
    if (!isTRUE(s$constrained)) {
      log$add("error", "Settings", "group_item", "the patients of a group need to share one ",
              "clock: set constrained on.")
    }
  }
  # The item that holds each patient's health state (D176): its values are
  # checked as the base case runs.
  st <- s$state_item
  if (length(st) == 1L && !is.na(st)) {
    it <- .pex_norm_items(model$items)
    level <- it$level[match(st, it$name)]
    if (st %in% .pex_norm_outcomes(model$outcomes)$variable) {
      log$add("error", "Settings", "state_item", .pex_q(st), " is an outcome, so it cannot ",
              "hold the health states: give the health state an item of its own.")
    } else if (!isTRUE(level %in% c("patient", "patient_strategy"))) {
      log$add("error", "Settings", "state_item", .pex_q(st), " is not an item of each ",
              "patient (of the level 'patient' or 'patient_strategy'), so it cannot hold the ",
              "health states.")
    }
  }
}

# Names of items, events and resources: like other names, not reserved,
# different from every parameter, calculation and table and from each other;
# events need two characters and there must be two of them (WARDEN's rules).
.pex_check_des_names <- function(log, model, reserved) {
  it <- model$items$name
  ev <- model$events$name
  rs <- model$resources$name
  .pex_check_names(log, "Items", "Item", it)
  .pex_check_names(log, "Events", "Event", ev)
  .pex_check_names(log, "Resources", "Resource", rs)
  # The cycles of an outcome counted per cycle are items with WARDEN's names.
  .pex_check_identifiers(log, "Items", "Item", setdiff(it, .pex_cycle_items(model$outcomes)),
                         reserved, .pex_warden_suffixes)
  .pex_check_identifiers(log, "Events", "Event", ev, reserved, .pex_warden_suffixes)
  .pex_check_identifiers(log, "Resources", "Resource", rs, reserved, .pex_warden_suffixes)
  kinds <- c(rep("a parameter", nrow(model$parameters)),
             rep("a calculation", nrow(model$calculations)),
             rep("a table", length(unique(model$tables$name))))
  pool <- c(model$parameters$name, model$calculations$name, unique(model$tables$name))
  taken <- function(section, label, names, pool, kinds) {
    for (nm in unique(names[nzchar(names) & names %in% pool])) {
      log$add("error", section, nm, label, " ", .pex_q(nm), ": the name is already used by ",
              kinds[match(nm, pool)], "; parameters, calculations, tables, items, events ",
              "and resources need different names.")
    }
  }
  as_event <- rep("an event", length(ev))
  as_resource <- rep("a resource", length(rs))
  taken("Items", "Item", it, c(pool, ev, rs), c(kinds, as_event, as_resource))
  taken("Events", "Event", ev, c(pool, rs), c(kinds, as_resource))
  taken("Resources", "Resource", rs, pool, kinds)
  for (nm in unique(ev[nzchar(ev) & nchar(ev) < 2L])) {
    log$add("error", "Events", nm, "Event ", .pex_q(nm), ": an event name needs at ",
            "least two characters.")
  }
  if (length(ev) < 2L) {
    log$add("error", "Events", "", "Add at least two events, such as the start of the ",
            "simulation and death: the simulation engine needs two.")
  }
}

# The items that are random streams: those whose formula is a call to
# random_stream(), WARDEN's stream of uniform numbers for each patient.
.pex_des_streams <- function(items) {
  is_stream <- vapply(items$expression, function(x) {
    e <- tryCatch(str2lang(x), error = function(err) NULL)
    is.call(e) && identical(e[[1L]], as.name("random_stream"))
  }, logical(1), USE.NAMES = FALSE)
  items$name[is_stream]
}

.pex_check_des_items <- function(log, model) {
  it <- model$items
  streams <- .pex_des_streams(it)
  for (k in seq_len(nrow(it))) {
    lab <- paste0("Item ", .pex_q(it$name[k]), ": ")
    if (!it$level[k] %in% .pex_des_levels) {
      log$add("error", "Items", it$name[k], lab, "the level must be ",
              paste(.pex_q(.pex_des_levels), collapse = ", "), " (not ",
              .pex_q(it$level[k]), ").")
    } else if (it$name[k] %in% streams && it$level[k] == "run") {
      log$add("error", "Items", it$name[k], lab, "a random stream is made for each patient ",
              "or each patient in a strategy, not at the run level.")
    } else if (it$output[k] && it$level[k] == "run") {
      log$add("error", "Items", it$name[k], lab, "only items at the patient or ",
              "patient-and-strategy level can be kept for each patient.")
    }
    if (it$output[k] && it$name[k] %in% streams) {
      log$add("error", "Items", it$name[k], lab, "a random stream holds numbers still to be ",
              "drawn, so it cannot be kept for each patient; keep an item set to ",
              "random_n(", it$name[k], ") instead.")
    }
  }
}

# Where a row of the reactions is, in messages.
.pex_des_row_where <- function(rx, k) {
  paste0("Reactions row ", k, if (nzchar(rx$event[k])) {
    paste0(" (event ", .pex_q(rx$event[k]), ")")
  } else {
    " (at the start)"
  })
}

.pex_check_des_reactions <- function(log, model) {
  rx <- model$reactions
  it <- model$items
  ev <- model$events$name
  streams <- .pex_des_streams(it)
  units <- model$resources$name[model$resources$kind == "units"]
  for (k in seq_len(nrow(rx))) {
    where <- paste0(.pex_des_row_where(rx, k), ": ")
    add <- function(...) log$add("error", "Reactions", paste("row", k), where, ...)
    act <- rx$action[k]
    target <- rx$target[k]
    if (nzchar(rx$event[k]) && !rx$event[k] %in% ev) {
      add("there is no event ", .pex_q(rx$event[k]), ".")
    }
    if (nzchar(rx$strategy[k]) && !rx$strategy[k] %in% model$strategies$name) {
      add("there is no strategy ", .pex_q(rx$strategy[k]), ".")
    }
    if (!act %in% .pex_des_actions) {
      add("the action must be one of ", paste(.pex_q(.pex_des_actions), collapse = ", "),
          " (not ", .pex_q(act), ").")
      next
    }
    if (!nzchar(rx$event[k]) && !act %in% c("set", "schedule", "set_random_n")) {
      add("at the start only 'set', 'schedule' and 'set_random_n' can be used (not ",
          .pex_q(act), ").")
    }
    if (act == "set") {
      j <- match(target, it$name)
      if (is.na(j) || !it$level[j] %in% c("patient", "patient_strategy")) {
        add("'set' changes an item at the patient or patient-and-strategy level, ",
            if (!nzchar(target)) "so choose one as the target." else
              paste0("and ", .pex_q(target), " is not one."))
      } else if (target %in% streams) {
        add("'set' would replace the random stream ", .pex_q(target), "; use 'set_random_n' ",
            "to set the last number drawn from it.")
      }
    } else if (act == "set_random_n") {
      if (!target %in% streams) {
        add("'set_random_n' sets the last number drawn from a random stream (an item whose ",
            "formula is random_stream(n)), ",
            if (!nzchar(target)) "so choose one as the target." else
              paste0("and ", .pex_q(target), " is not one."))
      }
    } else if (act == "end") {
      if (nzchar(target)) add("'end' has no target; leave it empty.")
    } else if (act == "release") {
      if (!target %in% units) {
        add("'release' needs a resource of units as its target",
            if (nzchar(target)) paste0("; ", .pex_q(target), " is not one") else "", ".")
      }
    } else if (!target %in% ev) {
      add(.pex_q(act), " needs an event as its target",
          if (nzchar(target)) paste0("; ", .pex_q(target), " is not an event") else "", ".")
    }
    needs_formula <- act %in% c("set", "schedule", "change_time", "set_random_n")
    if (act == "release") {
      # The event the next patient in the queue has (WARDEN's resume_event).
      if (nzchar(rx$expression[k]) && !rx$expression[k] %in% ev) {
        add("the formula of 'release' is empty or the name of an event, which the next ",
            "patient in the queue then has; ", .pex_q(rx$expression[k]), " is not the name ",
            "of an event.")
      }
    } else if (needs_formula && !nzchar(rx$expression[k])) {
      add(.pex_q(act), " needs a formula.")
    } else if (!needs_formula && act != "signal" && nzchar(rx$expression[k])) {
      add(.pex_q(act), " has no formula; leave it empty.")
    }
    # A signal (item 252) gives the event to the other patients of the group,
    # after the delay its formula gives (blank: none).
    if (act == "signal" && !isTRUE(!is.na(model$settings$group_item %||% NA))) {
      add("'signal' gives the event to the other patients of a group: set the item of the ",
          "groups (Settings, group_item).")
    }
  }
  scheduled <- rx$target[rx$action %in% c("schedule", "signal")]
  for (nm in setdiff(ev[nzchar(ev)], scheduled)) {
    log$add("warning", "Events", nm, "Event ", .pex_q(nm), " is never scheduled, so it ",
            "never happens.")
  }
  # WARDEN resets instant outcomes to 0 before the reactions to each event.
  instant <- model$outcomes$variable[model$outcomes$accrual == "instant"]
  for (k in which(!nzchar(rx$event) & rx$action == "set" & rx$target %in% instant)) {
    log$add("warning", "Reactions", paste("row", k), .pex_des_row_where(rx, k), ": ",
            .pex_q(rx$target[k]), " is counted once at each event and is reset to 0 before ",
            "the reactions to each event, so a value set at the start never counts. Set it in ",
            "the reaction to the event it belongs to.")
  }
}

.pex_check_des_outcomes <- function(log, model) {
  streams <- .pex_des_streams(model$items)
  oc <- model$outcomes
  it <- model$items
  for (k in seq_len(nrow(oc))) {
    v <- oc$variable[k]
    add <- function(...) log$add("error", "Outcomes", v, ...)
    j <- match(v, it$name)
    if (!nzchar(v)) {
      log$add("error", "Outcomes", paste("row", k), "Outcomes row ", k,
              ": choose the item it counts.")
    } else if (is.na(j)) {
      add("Outcome ", .pex_q(v), " is not an item.")
    } else if (!it$level[j] %in% c("patient", "patient_strategy")) {
      add("Outcome ", .pex_q(v), ": an outcome must be an item at the patient or ",
          "patient-and-strategy level, which reactions can change.")
    } else if (v %in% streams) {
      add("Outcome ", .pex_q(v), " is a random stream, not a value to count.")
    }
    if (nzchar(v) && v %in% oc$variable[seq_len(k - 1L)]) {
      add("Outcome ", .pex_q(v), " is listed more than once.")
    }
    if (!oc$kind[k] %in% .pex_des_kinds) {
      add("Outcome ", .pex_q(v), ": the kind must be ",
          paste(.pex_q(.pex_des_kinds), collapse = ", "), " (not ", .pex_q(oc$kind[k]), ").")
    }
    if (!oc$perspective[k] %in% .pex_choices$perspective) {
      add("Outcome ", .pex_q(v), ": the perspective must be \"payer\" or \"societal\" (not ",
          .pex_q(oc$perspective[k]), ").")
    } else if (oc$perspective[k] == "societal" && oc$kind[k] != "cost") {
      log$add("warning", "Outcomes", v, "Outcome ", .pex_q(v), ": only a cost has a ",
              "perspective, so 'societal' changes nothing for an outcome of kind ",
              .pex_q(oc$kind[k]), ".")
    }
    if (!oc$accrual[k] %in% .pex_des_accruals) {
      add("Outcome ", .pex_q(v), ": the accrual must be ",
          paste(.pex_q(.pex_des_accruals), collapse = ", "), " (not ",
          .pex_q(oc$accrual[k]), ").")
    } else if (oc$accrual[k] == "cycle") {
      # WARDEN's cycle lists exist for costs and utilities only. Items with a
      # number as their formula are checked here, others when they run.
      if (oc$kind[k] == "other") {
        add("Outcome ", .pex_q(v), ": only costs and QALYs can be counted per cycle.")
      }
      for (part in names(.pex_cycle_endings)) {
        j <- match(paste0(v, .pex_cycle_endings[[part]]), it$name)
        x <- if (is.na(j)) NULL else .pex_plain_number(it$expression[j])
        if (!is.null(x) && !.pex_cycle_ok(part, x)) add(.pex_cycle_rule(v, part))
      }
    }
  }
  if (!"qaly" %in% oc$kind) {
    log$add("warning", "Outcomes", "", "No outcome is of kind 'qaly', so every strategy ",
            "gives 0 QALYs: add the item that holds the utility (or the QALYs of an event).")
  }
  if (!"cost" %in% oc$kind) {
    log$add("warning", "Outcomes", "", "No outcome is of kind 'cost', so every strategy ",
            "costs 0: add the items that hold the costs.")
  }
}

# Each variable of the patient data has one value for each patient from 1 to
# the last and the same patients for every variable. Taken in order or drawn
# without replacement, there are at least as many as the simulation
# simulates; a variable that gives the weights of a draw has finite values of
# at least 0, enough of them above 0.
.pex_check_des_patient_data <- function(log, model) {
  pd <- model$patient_data
  if (nrow(pd) == 0L) return(invisible(NULL))
  sec <- "Patient data"
  if (any(!nzchar(pd$variable))) log$add("error", sec, "", "Every row needs a variable.")
  bad <- is.na(pd$patient) | pd$patient < 1 | pd$patient != round(pd$patient)
  if (any(bad)) {
    log$add("error", sec, "", "Patients are numbered 1, 2, ...: each must be a whole ",
            "number of at least 1 (row ", which(bad)[1L], ").")
  }
  for (v in unique(pd$variable[is.na(pd$value) & nzchar(pd$variable)])) {
    log$add("error", sec, v, "Variable ", .pex_q(v), ": every value must be a number.")
  }
  if (any(bad) || any(!nzchar(pd$variable))) return(invisible(NULL))
  counts <- integer()
  for (v in unique(pd$variable)) {
    p <- sort(pd$patient[pd$variable == v])
    if (!identical(p, as.numeric(seq_along(p)))) {
      log$add("error", sec, v, "Variable ", .pex_q(v), " must have one value for each ",
              "patient from 1 to the last, with no gaps or repeats.")
      return(invisible(NULL))
    }
    counts[v] <- length(p)
  }
  if (length(unique(counts)) > 1L) {
    log$add("error", sec, "", "Every variable must have values for the same patients: ",
            paste0(.pex_q(names(counts)), " for ", counts, collapse = ", "), ".")
    return(invisible(NULL))
  }
  s <- model$settings
  n <- s$patients
  n_ok <- is.numeric(n) && length(n) == 1L && !is.na(n)
  available <- format(counts[[1L]], big.mark = ",")
  if (n_ok && n > counts[[1L]] && s$patient_rows == "in_order") {
    log$add("error", sec, "", "The simulation has ", format(n, big.mark = ","),
            " patients but the patient data has values for ", available,
            ": simulate at most ", available, " patients, add the others or draw the ",
            "patients with replacement.")
  }
  if (n_ok && n > counts[[1L]] && s$patient_rows == "without_replacement") {
    log$add("error", sec, "", "The simulation draws ", format(n, big.mark = ","),
            " patients without replacement but the patient data has values for ", available,
            ": draw at most ", available, " patients, or draw them with replacement.")
  }
  # The weights of patients drawn from the patient data (a missing value is
  # reported above).
  w_name <- s$patient_weight
  w <- if (!is.na(w_name)) pd$value[pd$variable == w_name]
  if (s$patient_rows != "in_order" && length(w) > 0L && !anyNA(w)) {
    if (any(!is.finite(w) | w < 0) || !any(w > 0)) {
      log$add("error", sec, w_name, "Variable ", .pex_q(w_name), " gives the weights of the ",
              "draw, so each value must be a finite number of at least 0, and one above 0.")
    } else if (n_ok && s$patient_rows == "without_replacement" && n <= counts[[1L]] &&
               sum(w > 0) < n) {
      log$add("error", sec, w_name, "Variable ", .pex_q(w_name), " gives ", sum(w > 0),
              " patients a weight above 0, but drawing ", format(n, big.mark = ","),
              " patients without replacement needs at least as many.")
    }
  }
  invisible(NULL)
}

# Whether `x` is a valid length, start or number of cycles, and the rule.
.pex_cycle_ok <- function(part, x) {
  is.numeric(x) && length(x) == 1L && !is.na(x) && switch(part,
    length = is.finite(x) && x > 0,
    start = is.finite(x) && x >= 0,
    most = x >= 1 && (is.infinite(x) || x == round(x)))
}
.pex_cycle_rule <- function(v, part) {
  paste0("Outcome ", .pex_q(v), ": ", switch(part,
    length = "the cycle length (item ", start = "the time of the first cycle (item ",
    most = "the number of cycles (item "),
    .pex_q(paste0(v, .pex_cycle_endings[[part]])), ") must be ", switch(part,
    length = "a number of years above 0.", start = "a number of years, 0 or more.",
    most = "a whole number of at least 1, or Inf for no limit."))
}

# The number a formula is, such as 0.5 or -1, or NULL for any other formula.
.pex_plain_number <- function(text) {
  .pex_number_value(tryCatch(str2lang(text), error = \(err) NULL))
}

# The number a parsed formula is (a number, or minus a number), or NULL.
.pex_number_value <- function(e) {
  if (is.call(e) && identical(e[[1L]], as.name("-")) && length(e) == 2L) {
    return(if (is.numeric(e[[2L]])) -e[[2L]] else NULL)
  }
  if (is.numeric(e)) e else NULL
}

# The refusal of a call of WARDEN's draw_tte(), from its arguments `a` as
# match.call() gives them, or NULL: the arguments it needs; a distribution
# written in the formula that is not one of WARDEN's; the coefficients and
# beta_tx the distribution needs and those it does not use, which WARDEN
# ignores; the other arguments, which WARDEN passes to the draws of "mvnorm"
# and "poisgamma", stop those of "lnorm" and "norm" and are dropped without a
# word by the others; and the values written in the formula that the draw
# does not take (.pex_draw_tte_dists). The arguments after `...` are matched
# by their full names only, so a shorter name or a value without a name never
# reaches beta_tx or seed, whatever the distribution. A distribution given by
# a formula is checked by WARDEN as the run goes, and the arguments that
# depend on it are then not checked; nor are values given by formulas (D126).
.pex_draw_tte_refusal <- function(a) {
  for (nm in c("n_chosen", "dist")) {
    if (is.null(a[[nm]])) return(paste0("draw_tte() needs its argument ", .pex_q(nm), "."))
  }
  dist <- a$dist
  known <- .pex_des_written(dist)
  dists <- names(.pex_draw_tte_dists)
  if (known && !(is.character(dist) && dist %in% dists)) {
    return(paste0("draw_tte(): dist must be one of ", paste(.pex_q(dists), collapse = ", "),
                  ", in quotes."))
  }
  d <- if (known) .pex_draw_tte_dists[[dist]]
  if (known) {
    the <- paste0("draw_tte(): the distribution ", .pex_q(dist))
    for (cf in c("coef1", "coef2", "coef3")) {
      used <- cf %in% names(d$coef)
      if (used && is.null(a[[cf]]) && !cf %in% d$optional) {
        return(paste0(the, " needs ", cf, " (", d$coef[[cf]][1L], ")."))
      }
      if (!used && !is.null(a[[cf]])) return(paste0(the, " has no ", cf, "; remove it."))
    }
    if (is.na(d$beta_tx) && !is.null(a[["beta_tx"]])) {
      return(paste0(the, " does not use beta_tx; remove it."))
    }
  }
  # The names after `...`, as given: R matches the arguments before it, so a
  # name given twice there is the only one match.call() does not refuse.
  more <- names(a)[!names(a) %in% names(formals(.pex_des_seeded$draw_tte))]
  short <- more[nzchar(more) & (startsWith("beta_tx", more) | startsWith("seed", more))]
  if (length(short) > 0L) {
    to_beta <- startsWith("beta_tx", short[1L])
    if (known && to_beta && is.na(d$beta_tx)) {
      return(paste0(the, " does not use beta_tx; remove ", .pex_q(short[1L]), "."))
    }
    return(paste0("draw_tte(): write ", if (to_beta) "beta_tx" else "seed", " in full, not ",
                  .pex_q(short[1L]), ": the arguments after coef3 are matched by their full ",
                  "names."))
  }
  if (!all(nzchar(more))) {
    return("draw_tte(): name the arguments after coef3, such as beta_tx = 0.8.")
  }
  if (anyDuplicated(more) > 0L) {
    return(paste0("draw_tte(): the argument ", .pex_q(more[duplicated(more)][1L]),
                  " is given more than once."))
  }
  if (known) {
    for (nm in more) {
      if (dist == "poisgamma" && nm %in% c("return_ind_rate", "return_df")) {
        return(paste0("draw_tte(): ", nm, " makes 'poisgamma' return more than times; remove it."))
      }
      if (!nm %in% names(d$more)) {
        takes <- c(names(d$coef), if (!is.na(d$beta_tx)) "beta_tx", "seed", names(d$more))
        return(paste0(the, " takes no argument ", .pex_q(nm), "; it takes ", .pex_and(takes), "."))
      }
    }
  }
  # The values written in the formula, each by the kind of value it takes.
  kinds <- c(n_chosen = "count", seed = "seed")
  if (known) {
    kinds <- c(kinds, vapply(d$coef, \(p) p[[2L]], ""),
               if (!is.na(d$beta_tx)) c(beta_tx = d$beta_tx), d$more)
  }
  for (nm in intersect(names(kinds), names(a))) {
    e <- a[[nm]]
    if (!.pex_des_written(e)) next
    v <- if (is.null(.pex_number_value(e))) e else .pex_number_value(e)
    number <- is.numeric(v) && is.finite(v)
    kind <- kinds[[nm]]
    ok <- switch(kind,
                 any = number,
                 seed = number && abs(v) <= .Machine$integer.max,
                 positive = number && v > 0,
                 nonnegative = number && v >= 0,
                 whole = number && v >= 0 && v == round(v),
                 count = number && v >= 1 && v == round(v),
                 flag = is.logical(v) && !is.na(v))
    if (ok) next
    what <- if (nm == "n_chosen") {
      "n_chosen, the number of times drawn,"
    } else if (nm %in% names(d$coef)) {
      paste0(nm, " (", d$coef[[nm]][1L], ")")
    } else {
      nm
    }
    return(paste0(if (nm %in% c("n_chosen", "seed")) "draw_tte(): "
                  else paste0("draw_tte() with ", .pex_q(dist), ": "),
                  what, " must be ", switch(kind,
                    any = "a number between -Inf and Inf",
                    positive = "a number above 0 and below Inf",
                    nonnegative = "a number of 0 or more and below Inf",
                    whole = "a whole number of 0 or more",
                    count = "a whole number of 1 or more",
                    flag = "TRUE or FALSE",
                    seed = if (number) {
                      "a number from -2147483647 to 2147483647, which set.seed() takes"
                    } else {
                      "a finite number"
                    }),
                  ", not ", deparse(v, nlines = 1L, control = NULL), "."))
  }
  if (known && dist == "mvnorm" && isTRUE(a[["empirical"]]) &&
      isTRUE(.pex_number_value(a[["n_chosen"]]) == 1)) {
    return(paste0("draw_tte(): empirical = TRUE gives times whose mean and covariance are ",
                  "exactly coef1 and coef2, which one time cannot have (it gives NaN); draw ",
                  "two or more, or remove empirical."))
  }
  NULL
}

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
                               resources = character()) {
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
      if (nm %in% names(resources)) {
        fail(if (resources[[nm]] == "shared") "the shared value '" else "the resource '", nm,
             "' is used through its functions, such as ",
             switch(resources[[nm]],
                    shared = paste0("shared_value(", nm, ") or shared_add(", nm, ", 1)"),
                    sessions = paste0("book_session(", nm, ")"),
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
        n_args <- if (fname == "shared_add") 2L else 1L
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
          fail(fname, "() takes the name of ", what,
               if (fname == "shared_add") " and the number to add", ", such as ", fname, "(",
               example, if (fname == "shared_add") ", 1", ").")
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
                               patient_vars, resources)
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
      if (!fname %in% .pex_des_funs) {
        fail("'", fname, "' is not allowed in formulas. See the formula reference for ",
             "the functions you can use.")
      }
      args <- as.list(e)[-1L]
      if (any(vapply(args, is_missing, logical(1)))) fail("a function argument is missing.")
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
          .pex_check_des_ast(e[[2L]], seen, ev, where, FALSE, streams, pv, resources)
        } else {
          .pex_check_des_ast(e, seen, ev, where, FALSE, streams, pv, resources)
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
        .pex_check_des_ast(e, symbols, ev, w, !at_start, streams, patient_vars, resources)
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
    if (nzchar(rx$expression[k]) && rx$action[k] != "release") {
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
            "share, such as a counter) or 'sessions' (group sessions at set times), not ",
            .pex_q(rs$kind[k]), ".")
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
                    rs$kind != "sessions")) {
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
  constrained <- isTRUE(model$settings$constrained)
  if (nrow(rs) > 0L && !constrained) {
    log$add("warning", "Resources", "", "The patients do not share the resources: the ",
            "model is not constrained, so its patients are simulated one after another. ",
            "Each patient finds free every unit the patients before gave back, and a shared ",
            "value keeps its starting value. Set constrained on for the patients of a ",
            "strategy to share them.")
  }
  if (any(vapply(log$rows, `[`, "", 1L) == "error")) return(invisible(NULL))
  in_events <- which(nzchar(rx$event))
  if (constrained) {
    for (k in in_events) {
      if (.pex_des_draws(comp$react_expr[[k]]) || .pex_des_draws(comp$cond_expr[[k]])) {
        log$add("warning", "Reactions", paste("row", k), .pex_des_row_where(rx, k), ": the ",
                "row draws random numbers in a constrained model, where a patient's waits ",
                "for resources can change the order of its events, and so which of its ",
                "random numbers each event gets. Draw them in items at the patient level, ",
                "or give the draw a seed.")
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
            released)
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
    end <- if (identical(v, quote(next_event()$time))) {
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
# them), so it takes one number each, as draw_tte()'s "poisgamma" does;
# draw_tte()'s "mvnorm" takes vectors.
.pex_des_draw_pars <- list(
  rexp = "rate", rweibull = c("shape", "scale"), rgamma = c("shape", "rate", "scale"),
  rlnorm = c("meanlog", "sdlog"), rnorm = c("mean", "sd"), runif = c("min", "max"),
  rbeta = c("shape1", "ncp", "shape2"), rbinom = c("size", "prob"), rpois = "lambda",
  rlogis = c("location", "scale"), rnbinom = c("size", "prob", "mu"),
  draw_tte = c("coef1", "coef2", "coef3", "beta_tx"), rpoisgamma = c("rate", "theta"))

# The translated code `e` with each draw of .pex_des_draw_pars checked for the
# first patient of each run (WARDEN's patient `i` is 1), or every time
# (`always`, for the items of a run, which come before its patients): the
# draw goes to a function with its arguments that stops at a parameter given
# that is not a number, or not one number or one for each draw, and then
# makes the draw. The arguments are evaluated once, in the draw's order, so
# the draws take the same random numbers; the other patients' draws are
# called as they are, after one comparison. The function assigns nothing, as
# WARDEN reads the assignments of the reactions as the items they change.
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
  args <- formals(if (fname %in% c("draw_tte", "rpoisgamma")) .pex_des_seeded[[fname]] else
    get(fname, envir = asNamespace("stats")))
  # The number of draws, as R counts them, for which a parameter may give one
  # value each.
  n <- as.name(if (fname == "draw_tte") "n_chosen" else "n")
  k <- if (fname == "rpoisgamma") 1L else
    bquote(if (length(.(n)) == 1L && is.numeric(.(n))) trunc(.(n)) else length(.(n)))
  if (fname == "draw_tte") k <- bquote(if (isTRUE(dist == "poisgamma")) 1L else .(k))
  checks <- lapply(.pex_des_draw_pars[[fname]], function(par) {
    v <- as.name(par)
    given <- if (is.null(args[[par]])) bquote(!missing(.(v)) && !is.null(.(v))) else
      bquote(!missing(.(v)))
    bquote(if (.(given) && !(is.numeric(.(v)) && length(.(v)) %in% c(1L, .(k)))) {
      stop(.(paste0(fname, "(): ", par, " must be one number")),
           if (isTRUE(.(k) > 1)) paste0(", or one for each of the ", .(k), " draws"), ", not ",
           deparse(.(v), nlines = 1L, control = NULL), ".", call. = FALSE)
    })
  })
  if (fname == "draw_tte") {
    checks <- list(call("if", quote(!isTRUE(dist == "mvnorm")),
                        as.call(c(list(as.name("{")), checks))))
  }
  pass <- lapply(names(args), as.name)
  names(pass) <- ifelse(names(args) == "...", "", names(args))
  draw <- call("function", as.pairlist(args),
               as.call(c(list(as.name("{")), checks, list(as.call(c(list(fn), pass))))))
  call_to <- call("(", if (always) draw else call("if", quote(pat_i == 1L), draw, fn))
  as.call(c(list(call_to), as.list(e)[-1L]))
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

# What runs the same in every run of a simulation: the translated items, the
# start of each strategy and the reactions, in WARDEN's formats, with what is
# needed to evaluate the calculations and resources of each run.
.pex_des_prepare <- function(model, change_event = FALSE) {
  comp <- .pex_des_compile(model)
  calc_names <- model$calculations$name
  calc_order <- .pex_calc_order(calc_names, lapply(comp$calc_expr, all.vars))$order
  if (comp$failed || length(calc_order) != length(calc_names)) {
    stop("The model has errors; run pex_validate() for details.", call. = FALSE)
  }
  it <- model$items
  rx <- model$reactions
  oc <- model$outcomes
  events <- model$events$name
  strategies <- model$strategies$name
  arrives <- !is.null(comp$arrival_expr)
  block <- function(statements) as.call(c(list(as.name("{")), statements))
  assign_to <- function(name, value) call("<-", as.name(name), value)
  translate <- function(e, always = FALSE) .pex_des_translate(e, arrives, always)
  # A time a formula gives the engine is the time since the patient arrived,
  # moved to the engine's clock (D330).
  to_clock <- function(time) if (arrives) call("+", as.name("arrival"), call("(", time)) else time
  cycle_start <- function(name) endsWith(name, .pex_cycle_endings[["start"]])
  item_block <- function(level) {
    rows <- which(it$level == level)
    if (length(rows) == 0L) return(NULL)
    block(lapply(rows, \(k) {
      value <- translate(comp$item_expr[[k]], always = level == "run")
      assign_to(it$name[k], if (cycle_start(it$name[k])) to_clock(value) else value)
    }))
  }
  # A row of the reactions as code: its action, under its condition and, in
  # a reaction to an event, its strategy (the start has a block per strategy).
  statement <- function(k, with_strategy) {
    e <- if (is.null(comp$react_expr[[k]])) NULL else translate(comp$react_expr[[k]])
    target <- rx$target[k]
    at_start <- !nzchar(rx$event[k])
    event_time <- function(new) {
      time <- to_clock(.pex_des_time_checked(e, target, new = new))
      as.call(c(list(as.name("c")), stats::setNames(list(time), target)))
    }
    s <- switch(rx$action[k],
      set = assign_to(target, if (cycle_start(target)) to_clock(e) else e),
      schedule = if (at_start) assign_to(target, e) else call("new_event", event_time(FALSE)),
      change_time = call("modify_event", event_time(TRUE), create_if_missing = FALSE),
      remove = call("remove_event", target),
      end = quote(curtime <- Inf),
      set_random_n = {
        number <- if (.pex_des_written(e)) e else .pex_des_value_checked(e, "random_n", target)
        call("<-", call("$", as.name(target), as.name("random_n")), number)
      },
      release = if (nzchar(rx$expression[k])) {
        call(".pex_res_release", as.name(target), target, resume_event = rx$expression[k])
      } else {
        call(".pex_res_release", as.name(target), target)
      },
      signal = call(".pex_signal", quote(environment()), target, if (is.null(e)) 0 else e))
    # A time scheduled at the start is checked after its row, in a block that
    # the start's block takes apart where the row has no condition.
    if (at_start && rx$action[k] == "schedule") {
      time_check <- .pex_des_time_checked(e, target, at_start = TRUE)
      if (!is.null(time_check)) s <- block(list(s, time_check))
    }
    cond <- if (is.null(comp$cond_expr[[k]])) NULL else translate(comp$cond_expr[[k]])
    strategy <- if (with_strategy && nzchar(rx$strategy[k])) {
      call("==", as.name("arm"), rx$strategy[k])
    }
    test <- if (is.null(strategy)) cond else if (is.null(cond)) strategy else {
      call("&&", strategy, call("(", cond))
    }
    if (is.null(test)) s else call("if", test, s)
  }
  # Outcomes must be one number each: WARDEN's totals would leave out a
  # missing value, and its compiled discounting stops on text with an unclear
  # message (D125). TRUE counts as 1. A list, such as the times "poisgamma"
  # draws, is not one number: is.finite() would stop on it in R's words.
  values <- oc$variable
  outcome_check <- reads <- list()
  if (length(values) > 0L) {
    vars <- lapply(values, as.name)
    tests <- lapply(vars, function(v) {
      list(bquote(length(.(v)) == 1L), bquote(is.atomic(.(v))), bquote(is.finite(.(v))))
    })
    ok <- Reduce(\(x, y) call("&&", x, y), unlist(tests, recursive = FALSE))
    parts <- unlist(lapply(seq_along(values), function(j) {
      list(paste0(if (j == 1L) "an outcome is missing or not one number: " else ", ",
                  values[j], " = "), call("deparse", vars[[j]], nlines = 1L, control = NULL))
    }), recursive = FALSE)
    outcome_check <- list(call("if", .pex_des_not(ok),
                               as.call(c(list(as.name("stop")), parts, call. = FALSE))))
    reads <- list(values)
  }
  # The cycles of an outcome counted per cycle, from items whose formula is
  # not a number (numbers are checked before the run).
  cycle_tests <- list(
    length = quote(is.finite(x) && x > 0), start = quote(is.finite(x) && x >= 0),
    most = quote(!is.na(x) && x >= 1 && (is.infinite(x) || x == round(x))))
  for (k in which(oc$accrual == "cycle")) {
    for (part in names(.pex_cycle_endings)) {
      nm <- paste0(oc$variable[k], .pex_cycle_endings[[part]])
      j <- match(nm, it$name)
      if (is.na(j) || !is.null(.pex_plain_number(it$expression[j]))) next
      ok <- call("&&", bquote(is.numeric(.(as.name(nm))) && length(.(as.name(nm))) == 1L),
                 do.call(substitute, list(cycle_tests[[part]], list(x = as.name(nm)))))
      outcome_check <- c(outcome_check, list(call("if", .pex_des_not(ok), call(
        "stop", sub("^Outcome ", "outcome ", .pex_cycle_rule(oc$variable[k], part))))))
      reads <- c(reads, list(nm))
    }
  }
  # An item kept for each patient must be one value, as WARDEN's table of the
  # patients' values otherwise stops at the end of the run in data.table's
  # words. TRUE counts as 1, and NA stays a missing value.
  for (nm in it$name[it$output]) {
    v <- as.name(nm)
    ok <- bquote(length(.(v)) == 1L && (is.numeric(.(v)) || is.logical(.(v))))
    outcome_check <- c(outcome_check, list(call("if", .pex_des_not(ok), as.call(c(
      list(as.name("stop"), paste0("item ", .pex_q(nm), " is kept for each patient, so it ",
                                   "must be one number, not "),
           call("deparse", v, nlines = 1L, control = NULL), "."), call. = FALSE)))))
    reads <- c(reads, list(nm))
  }
  # The start has every check; an event, those of the values its rows set.
  # Formulas cannot assign, and WARDEN only sets instant outcomes to 0 before
  # each event, so the other values are those checked before.
  checks_of <- function(rows) {
    sets <- rx$target[rows[rx$action[rows] == "set"]]
    outcome_check[vapply(reads, \(v) any(v %in% sets), logical(1))]
  }
  # A patient without an event would be left out of WARDEN's averages.
  event_check <- call("if", call("all", call("is.infinite", as.call(c(
    list(as.name("c")), lapply(events, as.name))))),
    call("stop", paste("no event of this patient has a finite time; schedule an event",
                       "that every patient has, such as death")))
  in_block <- function(st) if (identical(st[[1L]], as.name("{"))) as.list(st)[-1L] else list(st)
  # Changes at set times (item 258): those due at a patient's start (its
  # arrival, or 0) are made before its first events, and the others by an
  # event of PExEasy's own, .pex_change, last in the order of events, which no
  # model can name. It is there too in a run that stops between events, where
  # changes can be made as it runs.
  timed <- change_event || NROW(model$timed_changes) > 0L
  start_time <- if (arrives) as.name("arrival") else 0
  init <- lapply(strategies, function(s) {
    rows <- which(!nzchar(rx$event) & rx$strategy %in% c("", s))
    statements <- unlist(lapply(lapply(rows, statement, with_strategy = FALSE), in_block),
                         recursive = FALSE)
    moved <- if (arrives) lapply(events, \(ev) assign_to(ev, to_clock(as.name(ev))))
    first <- if (timed) {
      list(call("<-", as.name(".pex_change"),
                call(".pex_change_apply", quote(environment()), "items", start_time)))
    }
    list(expr = block(c(first, statements, moved, list(event_check), outcome_check)),
         evts = c(events, if (timed) ".pex_change"), other_inp = NULL)
  })
  names(init) <- strategies
  # A patient's simulation ends after the other rows of the event, which see
  # the time of the event; an end row with a condition tests it where it is,
  # in a flag no item can be named.
  react <- lapply(events, function(e) {
    rows <- which(rx$event == e)
    last <- rows[rx$action[rows] == "end"]
    conditional <- any(!vapply(comp$cond_expr[last], is.null, logical(1)))
    if (conditional) {
      flagged <- lapply(rows, function(k) {
        s <- statement(k, with_strategy = TRUE)
        if (rx$action[k] != "end") return(s)
        if (!identical(s[[1L]], as.name("if"))) return(quote(.pex_end <- TRUE))
        s[[3L]] <- quote(.pex_end <- TRUE)
        s
      })
      return(list(react = block(c(list(quote(.pex_end <- FALSE)), flagged, checks_of(rows),
                                  list(quote(if (.pex_end) curtime <- Inf))))))
    }
    first <- setdiff(rows, last)
    list(react = block(c(lapply(first, statement, with_strategy = TRUE),
                         checks_of(rows),
                         lapply(last, statement, with_strategy = TRUE))))
  })
  names(react) <- events
  if (timed) {
    # The change event is removed once it is the patient's only event left,
    # as it would make the patient's simulation last until it.
    react <- lapply(react, function(r) {
      list(react = block(c(in_block(r$react), list(.pex_change_guard))))
    })
    react[[".pex_change"]] <- list(react = .pex_change_react)
  }
  constrained <- isTRUE(model$settings$constrained)
  if (constrained) react <- lapply(react, \(r) list(react = .pex_des_own_queue(r$react)))
  lists <- list()
  for (kind in .pex_des_kinds) {
    for (accrual in .pex_des_accruals) {
      v <- oc$variable[oc$kind == kind & oc$accrual == accrual]
      if (length(v) > 0L) {
        lists[[paste0(c(cost = "cost", qaly = "util", other = "other")[[kind]], "_",
                      accrual, "_list")]] <- v
      }
    }
  }
  # WARDEN reads the cycles of an outcome counted per cycle from values with
  # its name and these endings; those the model has no item for take their
  # defaults.
  needed <- .pex_cycle_items(oc)
  absent <- needed[!needed %in% it$name]
  absent_start <- if (arrives) absent[cycle_start(absent)] else character()
  absent <- setdiff(absent, absent_start)
  cycle_items <- lapply(absent, function(nm) {
    part <- names(.pex_cycle_endings)[endsWith(nm, .pex_cycle_endings)][1L]
    assign_to(nm, .pex_cycle_defaults[[part]])
  })
  # The patient data as a list of vectors, each in the order of the patients.
  pd <- model$patient_data
  patient_data <- lapply(split(pd[c("patient", "value")], factor(pd$variable,
                                                                 unique(pd$variable))),
                         \(d) d$value[order(d$patient)])
  tables <- list()
  for (nm in unique(model$tables$name)) {
    rows <- model$tables$name == nm
    tables[[nm]] <- .pex_table(model$tables$x[rows], model$tables$y[rows], nm,
                               by = model$tables$by[rows])
  }
  s <- model$settings
  list(
    type = "des", strategies = strategies, events = events,
    par_names = model$parameters$name, dirichlet = .pex_dirichlet_groups(model),
    # Values typed in days, weeks or months made years (D262).
    par_scale = .pex_par_scale(model),
    calc_names = calc_names,
    calc_expr = comp$calc_expr, calc_order = calc_order,
    calc_where = paste0("Calculation ", .pex_q(calc_names)), tables = tables,
    resource_names = model$resources$name, resource_kinds = model$resources$kind,
    resource_expr = comp$resource_expr, constrained = constrained,
    # The times of group sessions (item 222).
    session_times = stats::setNames(
      lapply(seq_len(nrow(model$resources)), function(k) {
        if (identical(model$resources$kind[k], "sessions")) {
          .pex_res_sessions(model$resources$schedule[k])
        }
      }), model$resources$name),
    capacity_plan = .pex_res_plan(model),
    preempt = .pex_res_preempt_events(model),
    sandbox = .pex_sandbox(), run_items = item_block("run"), cycle_items = cycle_items,
    common_pt = .pex_des_with_start_changes(if (arrives) {
      # The arrival time first among the patient's values, one number of
      # years, 0 or more, and the default start of an outcome's cycles (D330).
      patient <- item_block("patient")
      block(c(list(assign_to("arrival", translate(comp$arrival_expr)),
                   quote(if (!(is.numeric(arrival) && length(arrival) == 1L &&
                               is.finite(arrival) && arrival >= 0)) {
                     stop("the arrival time of a patient must be one number of years, ",
                          "0 or more, not ", deparse(arrival, nlines = 1L, control = NULL),
                          ".", call. = FALSE)
                   })),
              lapply(absent_start, \(nm) assign_to(nm, quote(arrival))),
              if (!is.null(patient)) as.list(patient)[-1L]))
    } else {
      item_block("patient")
    }, timed, arrives),
    unique_pt = item_block("patient_strategy"), arrival = arrives,
    init = init, react = react, lists = lists, outcomes = oc, patient_data = patient_data,
    cost_outcomes = oc$variable[oc$kind == "cost"],
    # Each cost outcome's weight in the total cost: 0 for society's outcomes
    # under the payer's perspective (L38, D278).
    cost_weights = .pex_cat_weights(model),
    output_items = c(it$name[it$output], if (arrives) "arrival"),
    patients = as.integer(s$patients),
    seed = as.integer(s$simulation_seed), backward = s$accumulate == "backward",
    r_c = s$discount_costs, r_e = s$discount_effects,
    # The clock's units per year and the discount rates per unit of it (item
    # 221): (1 + r)^(1 / k) - 1 discounts as r does per year.
    clock = .pex_unit_per_year[[s$time_unit %||% "years"]],
    r_c_clock = (1 + s$discount_costs)^(1 / .pex_unit_per_year[[s$time_unit %||% "years"]]) - 1,
    r_e_clock = (1 + s$discount_effects)^(1 / .pex_unit_per_year[[s$time_unit %||% "years"]]) -
      1,
    patient_rows = s$patient_rows, patient_weight = s$patient_weight,
    state_item = if (is.null(s$state_item)) NA_character_ else s$state_item,
    group_item = if (is.null(s$group_item)) NA_character_ else s$group_item,
    # The warm-up and the costs of the resources (item 136).
    warmup = s$warmup %||% 0,
    # Changes at set times (item 258), in the order of their times, with their
    # formulas as the engine runs them; NULL when the run has no change event.
    timed_changes = if (timed) {
      tc <- model$timed_changes
      ord <- order(tc$time, seq_len(nrow(tc)))
      list(time = tc$time[ord], input = tc$input[ord],
           kind = ifelse(tc$input[ord] %in% model$parameters$name, "parameter", "item"),
           expr = lapply(comp$change_expr[ord], translate), text = tc$value[ord],
           numbers = unique(c(oc$variable, it$name[it$output])))
    },
    resource_costs = model$resources[model$resources$kind == "units", , drop = FALSE]
  )
}

# The statement that draws the run's patients from the patient data with
# WARDEN's replicate_profiles(), last in the run's inputs, which draw from the
# run's own random numbers (rng_states()): one-way and scenario runs draw the
# base case's patients and each PSA sample and repeated run its own, and the
# run's items keep the numbers they draw.
# replicate_profiles() returns the rows drawn from a one-column data frame as
# a vector. NULL when the patients take the rows in order.
.pex_des_draw <- function(prep) {
  if (prep$patient_rows == "in_order" || length(prep$patient_data) == 0L) return(NULL)
  weights <- if (!is.na(prep$patient_weight)) {
    call("[[", as.name("patient_data"), prep$patient_weight)
  }
  list(bquote(patient_data <- local({
    rows <- replicate_profiles(data.frame(row = seq_len(.(length(prep$patient_data[[1L]])))),
                               .(prep$patients), probabilities = .(weights),
                               replacement = .(prep$patient_rows == "with_replacement"))
    lapply(patient_data, \(v) v[rows])
  })))
}

# WARDEN's run_sim() arguments for runs with the parameter values of `pm`
# (runs x parameters). The values that differ between runs are chosen by
# `index`: WARDEN's `sens` (one-way and scenario runs, which simulate the
# same patients) or `simulation` (PSA samples and repeated runs, each with
# its own patients). `psa_bool` is TRUE in a PSA's runs only. `res_log` is
# the environment that keeps a base case's use of resources of units (D339).
.pex_des_args <- function(prep, pm, run_labels = NULL, index = "sens", ipd = 0L,
                          psa_bool = index == "simulation", res_log = NULL) {
  R <- nrow(pm)
  label <- .pex_label_fun(run_labels)
  env <- new.env(parent = prep$sandbox)
  for (p in prep$par_names) assign(p, unname(pm[, p]), envir = env)
  for (p in names(prep$par_scale)) assign(p, unname(pm[, p]) * prep$par_scale[[p]], envir = env)
  for (tn in names(prep$tables)) assign(tn, prep$tables[[tn]], envir = env)
  for (k in prep$calc_order) {
    assign(prep$calc_names[k],
           .pex_eval(prep$calc_expr[[k]], env, R, prep$calc_where[k], label), envir = env)
  }
  names_c <- c(prep$par_names, prep$calc_names[prep$calc_order])
  constants <- lapply(names_c, function(nm) {
    v <- get(nm, envir = env, inherits = FALSE)
    value <- if (length(unique(v)) == 1L) v[1L] else call("[", v, as.name(index))
    call("<-", as.name(nm), value)
  })
  rates <- list(call("<-", as.name("drc"), prep$r_c_clock %||% prep$r_c),
                call("<-", as.name("drq"), prep$r_e_clock %||% prep$r_e))
  # The resources, made after the parameters, calculations and discount
  # rates, and before the run items, which can read them; WARDEN copies them
  # for each strategy.
  resources <- lapply(seq_along(prep$resource_names), function(k) {
    nm <- prep$resource_names[k]
    where <- paste0("Resource ", .pex_q(nm))
    v <- .pex_eval(prep$resource_expr[[k]], env, R, where, label)
    kind <- prep$resource_kinds[k]
    units <- kind == "units"
    if (units) {
      bad <- which(v < 0 | v != round(v) | v > .Machine$integer.max)
      if (length(bad) > 0L) {
        stop(where, ": the number of units must be a whole number of at least 0, but it is ",
             format(v[bad[1L]]), " for ", label(bad[1L]), ".", call. = FALSE)
      }
    }
    if (kind == "sessions") {
      bad <- which(v < 1 | v != round(v) | v > .Machine$integer.max)
      if (length(bad) > 0L) {
        stop(where, ": the places in each session must be a whole number of at least 1, but ",
             "it is ", format(v[bad[1L]]), " for ", label(bad[1L]), ".", call. = FALSE)
      }
    }
    value <- if (length(unique(v)) == 1L) v[1L] else call("[", v, as.name(index))
    made <- if (units) {
      call("resource_discrete", value)
    } else if (kind == "sessions") {
      times <- prep$session_times[[nm]]
      call("shared_input", call("list", seats = value, interval = times$interval,
                                first = times$first, counts = integer(0)),
           constrained = prep$constrained)
    } else {
      call("shared_input", value, constrained = prep$constrained)
    }
    call("<-", as.name(nm), made)
  })
  patient_data <- if (length(prep$patient_data) > 0L) {
    list(call("<-", as.name("patient_data"), prep$patient_data))
  }
  run_items <- if (is.null(prep$run_items)) list() else as.list(prep$run_items)[-1L]
  logged <- if (any(prep$resource_kinds == "units")) .pex_res_inputs(res_log)
  if (!is.null(prep$capacity_plan)) {
    plan <- prep$capacity_plan
    plan$apply <- .pex_res_plan_apply
    logged <- c(logged, list(call("<-", as.name(".pex_capacity_plan"), plan)))
  }
  # Changes at set times (item 258), with what computes the calculations
  # again after a parameter's change.
  if (!is.null(prep$timed_changes)) {
    changes <- c(prep$timed_changes,
                 list(par_names = prep$par_names, calc_names = prep$calc_names,
                      calc_expr = prep$calc_expr, calc_order = prep$calc_order,
                      calc_where = prep$calc_where, tables = prep$tables,
                      sandbox = prep$sandbox))
    logged <- c(logged, list(call("<-", as.name(".pex_changes"), changes),
                             call("<-", as.name(".pex_change_apply"), .pex_change_apply),
                             call("<-", as.name(".pex_change_alone"), .pex_change_alone),
                             call("<-", as.name(".pex_change_real"), .pex_change_real)))
  }
  # Linked patients (item 252): the item of the groups and the helpers.
  if (isTRUE(!is.na(prep$group_item))) {
    logged <- c(logged, list(call("<-", as.name(".pex_group_item"), prep$group_item),
                             call("<-", as.name(".pex_group_arrives"), isTRUE(prep$arrival)),
                             call("<-", as.name(".pex_group_members"), .pex_group_members),
                             call("<-", as.name(".pex_group_value"), .pex_group_value),
                             call("<-", as.name(".pex_signal"), .pex_signal)))
  }
  # Pre-emptive resources (item 246): each one's event that ends a use.
  if (length(prep$preempt) > 0L) {
    logged <- c(logged, list(call("<-", as.name(".pex_preempt"), as.list(prep$preempt))))
  }
  # Helpers of simulation formulas (items 208, 224), and the booking of group
  # sessions (item 222).
  logged <- c(logged, list(call("<-", as.name("mat_pow"), .pex_mat_pow),
                           call("<-", as.name("pick_value"), pick_value)))
  if (any(prep$resource_kinds == "sessions")) {
    logged <- c(logged, list(call("<-", as.name(".pex_book_session"), .pex_book_session)))
  }
  common_all <- as.call(c(list(as.name("{")), constants, rates, resources, logged,
                          patient_data, prep$cycle_items, run_items, .pex_des_draw(prep)))
  c(list(arm_list = prep$strategies, common_all_inputs = common_all,
         common_pt_inputs = prep$common_pt, unique_pt_inputs = prep$unique_pt,
         init_event_list = prep$init, evt_react_list = prep$react),
    prep$lists,
    list(npats = prep$patients,
         n_sim = if (index == "simulation") R else 1L,
         n_sensitivity = if (index == "sens") R else 1L,
         psa_bool = psa_bool, ipd = ipd,
         # The health state is kept only where the patients' data are (D176).
         input_out = if (ipd == 1L && !is.na(prep$state_item)) {
           union(prep$output_items, prep$state_item)
         } else {
           prep$output_items
         },
         accum_backwards = prep$backward, seed = prep$seed, constrained = prep$constrained))
}

# The time, from `from` on, to an event whose yearly rate changes at given
# times (D237; D149 (1)): rates[k] from times[k] until times[k + 1], the last
# rate after the last time, each times the hazard ratio `hr`; the quantile u
# of its distribution, by the cumulative hazard -log(1 - u). With a life
# table's ages as `times` and -log(1 - q) as `rates`, the time to death of a
# person aged `from`. A rate of Inf is certain death at the start of its
# interval; the time is Inf where the rates are 0 from some time on, or where
# hr is 0. Vectorized over u, from and hr; simulation formulas call it, from
# PExEasy's namespace, where the simulation engine runs.
qpiecewise <- function(u, times, rates, from = times[1L], hr = 1) {
  refuse <- function(...) stop("qpiecewise(): ", ..., call. = FALSE)
  if (!is.numeric(times) || !is.numeric(rates) || length(times) == 0L ||
      length(times) != length(rates) || anyNA(times) || anyNA(rates) ||
      any(!is.finite(times))) {
    refuse("'times' and 'rates' must be numbers, as many of each, the times finite.")
  }
  if (any(diff(times) <= 0)) refuse("'times' must increase.")
  if (any(rates < 0)) refuse("'rates' must be 0 or more (Inf for certain death).")
  if (!is.numeric(u) || length(u) == 0L || anyNA(u) || any(u < 0 | u > 1)) {
    refuse("'u' must be a number from 0 to 1.")
  }
  if (!is.numeric(from) || length(from) == 0L || anyNA(from) || any(!is.finite(from)) ||
      any(from < times[1L])) {
    refuse("'from' must be a finite number at or after the first time (", format(times[1L]),
           ").")
  }
  if (!is.numeric(hr) || length(hr) == 0L || anyNA(hr) || any(!is.finite(hr) | hr < 0)) {
    refuse("'hr' must be a finite number of 0 or more.")
  }
  n <- max(length(u), length(from), length(hr))
  u <- rep_len(u, n)
  from <- rep_len(from, n)
  hr <- rep_len(hr, n)
  need <- -log1p(-u)
  out <- ifelse(need == 0, 0, Inf)
  open <- need > 0 & hr > 0
  ends <- c(times[-1L], Inf)
  k <- findInterval(from, times)
  at <- from
  for (step in seq_along(times)) {
    i <- which(open)
    if (length(i) == 0L) break
    rate <- rates[k[i]] * hr[i]
    used <- ifelse(rate == 0, 0, rate * (ends[k[i]] - at[i]))
    hit <- used >= need[i]
    j <- i[hit]
    add <- need[j] / rate[hit]
    add[is.infinite(rate[hit])] <- 0
    out[j] <- at[j] - from[j] + add
    open[j] <- FALSE
    rest <- i[!hit]
    need[rest] <- need[rest] - used[!hit]
    at[rest] <- ends[k[rest]]
    k[rest] <- k[rest] + 1L
    open[rest[k[rest] > length(times)]] <- FALSE
  }
  out
}

# Why the web version runs no simulation before its simulation engine is
# installed, which Run simulation does (D181).
.pex_des_web_refusal <- paste(
  "In the web version, a simulation runs once the simulation engine is installed:",
  "press Run simulation in the app, or run the model in R with the PExEasy package.")

# Where the simulation engine's functions are: PExEasy's namespace. The web
# version has it once it has installed its engine (D181, R/pex_app_engine_f.R),
# and names no package here, since the web build bundles each package that the
# code names.
.pex_warden <- function() {
  if (isTRUE(getOption("pexeasy.web")) && !isTRUE(getOption("pexeasy.web_engine"))) {
    stop(.pex_des_web_refusal, call. = FALSE)
  }
  asNamespace("PExEasy")
}

# Calls run_sim() quietly, or run_sim_parallel() on more than one core or on
# the session's own future plan (`cores = "plan"`, item 241). It
# is called from an empty environment, as it refuses to run when its caller
# holds one of its reserved names; its messages and progress bar are kept
# from the console, its warnings are returned, and an error names the run,
# strategy, patient and event where it happened. The random numbers, options
# and future plan of the session are left as they were.
.pex_des_call <- function(args, run_labels = NULL, index = "sens", cores = 1L) {
  use_plan <- identical(cores, "plan")
  if (use_plan) {
    # The plan the session has set, such as a cluster, cut into as many
    # chunks as it has workers; it is neither changed nor restored.
    args$ncores <- max(1L, as.integer(getExportedValue("future", "nbrOfWorkers")()))
    args$use_plan <- TRUE
    cores <- args$ncores
  }
  run_sim <- if (use_plan || cores > 1L) .pex_warden()$run_sim_parallel else .pex_warden()$run_sim
  if (!use_plan && cores > 1L) {
    args$ncores <- cores
    plan <- getExportedValue("future", "plan")  # by name: see .pex_cores_available()
    old_plan <- plan("list")
    on.exit(plan(old_plan), add = TRUE)
    # SIGPIPE is ignored until the plan's restore has stopped the workers, so
    # that a failed write to one cannot crash R on a Mac (src/pex_signals.cpp).
    on.exit(pex_ignore_sigpipe_cpp(FALSE), add = TRUE)
    pex_ignore_sigpipe_cpp(TRUE)
  }
  old_options <- options()
  old_namespaces <- loadedNamespaces()
  on.exit(.pex_restore_options(old_options, old_namespaces), add = TRUE)
  had_seed <- exists(".Random.seed", envir = globalenv(), inherits = FALSE)
  old_seed <- if (had_seed) get(".Random.seed", envir = globalenv(), inherits = FALSE)
  on.exit({
    if (had_seed) {
      assign(".Random.seed", old_seed, envir = globalenv())
    } else if (exists(".Random.seed", envir = globalenv(), inherits = FALSE)) {
      rm(".Random.seed", envir = globalenv())
    }
  }, add = TRUE)
  messages <- character()
  warnings <- character()
  result <- NULL
  err <- tryCatch({
    utils::capture.output(
      result <- withCallingHandlers(
        do.call(run_sim, args, quote = TRUE, envir = new.env(parent = baseenv())),
        message = function(m) {
          messages <<- c(messages, conditionMessage(m))
          invokeRestart("muffleMessage")
        },
        warning = function(w) {
          warnings <<- c(warnings, conditionMessage(w))
          invokeRestart("muffleWarning")
        }),
      type = "message")
    NULL
  }, error = identity)
  if (!is.null(err)) {
    stop(.pex_des_error(conditionMessage(err), messages, run_labels, index, cores),
         call. = FALSE)
  }
  list(result = result, warnings = unique(warnings))
}

# Sets back each option that has changed since `old` (from options()) and
# removes those set since, unless a package was loaded meanwhile (not in
# `namespaces`, from loadedNamespaces()), as its own options would go too.
.pex_restore_options <- function(old, namespaces) {
  now <- options()
  keys <- names(old)
  if (all(loadedNamespaces() %in% namespaces)) keys <- union(keys, names(now))
  changed <- keys[!vapply(keys, \(k) identical(old[[k]], now[[k]]), logical(1))]
  if (length(changed) > 0L) options(stats::setNames(lapply(changed, \(k) old[[k]]), changed))
  invisible(NULL)
}

# The cores available to runs on several cores (desktop only): as many as
# future's multisession plan would use, counted as the plan counts them, by
# parallelly's availableCores() (future's nbrOfWorkers() would start the
# plan's R sessions to count them, one per core). Packages of the desktop
# alone are looked up by name, as the web build bundles each package that
# the code names with ::, and the web version runs no simulation (D86).
.pex_cores_available <- function() {
  available_cores <- getExportedValue("parallelly", "availableCores")
  as.integer(available_cores(constraints = "connections-16"))
}

# The number of cores of a simulation's PSA or repeated runs: "plan" for the
# future plan the session has set, such as a cluster (item 241), or a whole
# number from 1 to the cores available (as many as future's multisession plan would
# use, which follows the mc.cores option). More than one starts that many R
# sessions, each of which loads the installed PExEasy, which the web version
# cannot do. A cohort model's PSA does not use them (`simulation = FALSE`).
.pex_check_cores <- function(cores, fn, simulation = TRUE) {
  plan <- identical(cores, "plan")
  if (!plan && (!is.numeric(cores) || length(cores) != 1L || !is.finite(cores) || cores < 1 ||
                cores != round(cores))) {
    stop(fn, "(): 'cores' must be a whole number of at least 1, or \"plan\" for the ",
         "future plan the session has set.", call. = FALSE)
  }
  if (!plan && cores == 1) return(1L)
  if (isTRUE(getOption("pexeasy.web"))) {
    stop(fn, "(): the web version runs on one core, so 'cores' must be 1.", call. = FALSE)
  }
  if (plan && !simulation) {
    stop(fn, "(): the session's future plan runs simulations only; a cohort model's runs ",
         "take a number of cores.", call. = FALSE)
  }
  available <- if (plan) Inf else .pex_cores_available()
  if (cores > available) {
    stop(fn, "(): 'cores' must be a whole number from 1 to ", available,
         ", the cores available on this computer.", call. = FALSE)
  }
  # Each core's R session loads the copy installed first in .libPaths(), so
  # this session must run that copy too (not the source, as with
  # devtools::load_all()).
  if (simulation) {
    installed <- find.package("PExEasy", lib.loc = .libPaths(), quiet = TRUE)
    same_copy <- length(installed) > 0L &&
      normalizePath(installed[1L], "/", mustWork = FALSE) ==
        normalizePath(getNamespaceInfo("PExEasy", "path"), "/", mustWork = FALSE)
    if (!same_copy) {
      stop(fn, "(): more than one core needs PExEasy installed and loaded with ",
           "library(PExEasy), as the R session of each core loads the installed copy.",
           call. = FALSE)
    }
  }
  if (plan) "plan" else as.integer(cores)
}

# WARDEN's error in plain words, with where it happened from WARDEN's last
# message before its note that an error occurred, such as "Error in
# engine:event reaction; Analysis 2; Simulation 1; Arm int; Patient 3; Event
# sicker; Time 2.31; ".
.pex_des_error <- function(message, messages, run_labels, index, cores = 1L) {
  note <- grep("^An error occurred", messages)
  ctx <- if (length(note) > 0L && note[1L] > 1L) messages[note[1L] - 1L] else ""
  parts <- strsplit(ctx, "; ", fixed = TRUE)[[1L]]
  part <- function(key) {
    p <- grep(paste0("^", key, " "), parts, value = TRUE)
    if (length(p) == 0L) NA_character_ else sub(paste0("^", key, " "), "", p[1L])
  }
  run <- suppressWarnings(as.integer(part(if (index == "sens") "Analysis" else "Simulation")))
  where <- c(
    if (!is.na(run) && !is.null(run_labels)) .pex_label_fun(run_labels)(run),
    if (!is.na(part("Arm"))) paste0("strategy ", .pex_q(part("Arm"))),
    if (!is.na(part("Patient"))) paste0("patient ", part("Patient")),
    if (!is.na(part("Event"))) paste0("event ", .pex_q(part("Event"))),
    if (!is.na(part("Time"))) paste0("time ", part("Time")),
    if (grepl("initiate_evt", parts[1L], fixed = TRUE)) "at the start"
  )
  # On several cores, WARDEN's messages on where it stopped are lost with
  # the R session that failed.
  paste0("The simulation stopped", if (length(where)) paste0(" (", paste(where, collapse = ", "),
                                                             ")"), ": ", message,
         if (cores > 1L) paste0(if (!grepl("[.!?]$", message)) ".",
                                " Run it on one core to see where it stopped."))
}

# Runs a simulation for the parameter values of `pm`: one run_sim() whose
# runs are one-way or scenario runs (the same patients in each), PSA
# samples (`psa = TRUE`) or repeated runs of the base case (`replicate =
# TRUE`), each with its own patients. Returns, like the cohort engine,
# runs x strategies matrices of mean discounted and undiscounted costs,
# QALYs and life years per patient, and runs x cost outcomes x strategies
# arrays; with `keep_patients` (a single run) also the patients' totals, the
# events, the outcomes and how many patients have a first event after time 0.
# A PSA's samples and repeated runs run on `cores` cores (checked by
# .pex_check_cores()).
.pex_des_engine <- function(prep, pm, run_labels = NULL, psa = FALSE,
                            keep_patients = FALSE, replicate = FALSE, cores = 1L,
                            simulations = NULL) {
  R <- nrow(pm)
  if (keep_patients && R != 1L) stop("keep_patients needs a single run.", call. = FALSE)
  .pex_des_engine_current(prep)
  index <- if (psa || replicate) "simulation" else "sens"
  # A base case keeps the use of its resources of units (D339).
  # Only patients who share the resources (constrained) use it over one clock.
  res_log <- if (keep_patients && isTRUE(prep$constrained) &&
                 any(prep$resource_kinds == "units")) {
    new.env(parent = emptyenv())
  }
  args <- .pex_des_args(prep, pm, run_labels, index, ipd = if (keep_patients) 1L else 0L,
                        psa_bool = psa, res_log = res_log)
  # Some of a PSA's samples (D331): each keeps its random numbers and row of
  # values, so the rows run are those of the whole run; the others stay 0.
  rows <- seq_len(R)
  if (!is.null(simulations) && index == "simulation") {
    args$simulations <- simulations
    rows <- as.integer(simulations)
  }
  called <- .pex_des_call(args, run_labels, index, if (index == "simulation") cores else 1L)
  .pex_des_collect(prep, called, R, rows, index, run_labels, keep_patients, res_log)
}

# Refuses a copy of the simulation engine older than the model needs, such as
# one a browser kept: units over time need an engine that applies them (D347),
# and runs that stop between events the engine split into steps (item 254).
.pex_des_engine_current <- function(prep, steps = FALSE) {
  w <- .pex_warden()
  old <- steps && is.null(get0("engine_pt_step", envir = w, inherits = FALSE))
  if (!old && !is.null(prep$capacity_plan)) {
    setup <- get0("engine_arm_setup", envir = w, inherits = FALSE) %||% w$run_engine_constrained
    old <- !any(grepl(".pex_capacity_plan", deparse(body(setup)), fixed = TRUE))
  }
  if (old) {
    stop("This copy of the simulation engine is older than the model needs; reload the page ",
         "to get the current engine.", call. = FALSE)
  }
  invisible(NULL)
}

# A run's results as .pex_des_engine() returns them, from run_sim()'s result
# and warnings (`called`); also the results of a run that stopped between
# events and went on to its end (pex_simulation_finish()).
.pex_des_collect <- function(prep, called, R, rows, index, run_labels, keep_patients,
                             res_log) {
  sims <- if (index == "simulation") called$result[[1L]] else lapply(called$result, `[[`, 1L)
  # A clock in months, weeks or days: the results in years (item 221).
  if (!is.null(prep$clock) && prep$clock != 1) {
    sims <- lapply(sims, .pex_des_clock_years, prep = prep)
  }
  strategies <- prep$strategies
  K <- length(strategies)
  n_cat <- length(prep$cost_outcomes)
  res_mat <- function() matrix(0, R, K, dimnames = list(NULL, strategies))
  out <- list(cost = res_mat(), qaly = res_mat(), ly = res_mat(), cost_undisc = res_mat(),
              qaly_undisc = res_mat(), ly_undisc = res_mat(),
              cat_disc = array(0, c(R, n_cat, K)), cat_undisc = array(0, c(R, n_cat, K)),
              warnings = called$warnings)
  label <- .pex_label_fun(run_labels)
  fields <- c(cost = "total_costs", qaly = "total_qalys", ly = "total_lys",
              cost_undisc = "total_costs_undisc", qaly_undisc = "total_qalys_undisc",
              ly_undisc = "total_lys_undisc")
  for (r in rows) {
    sim <- sims[[r]]
    for (nm in names(fields)) {
      v <- unname(sim[[fields[[nm]]]][strategies])
      if (length(v) != K || !all(is.finite(v))) {
        stop("The simulation gave no finite result for the ", nm, " of every strategy (",
             label(r), ").", call. = FALSE)
      }
      out[[nm]][r, ] <- v
    }
    for (j in seq_len(n_cat)) {
      out$cat_disc[r, j, ] <- unname(sim[[prep$cost_outcomes[j]]][strategies])
      out$cat_undisc[r, j, ] <- unname(sim[[paste0(prep$cost_outcomes[j], "_undisc")]][strategies])
    }
    # The payer's perspective leaves out society's cost outcomes (L38); the
    # engine's totals are kept whenever every outcome counts.
    w <- prep$cost_weights
    if (any(w == 0)) {
      out$cost[r, ] <- colSums(w * matrix(out$cat_disc[r, , ], n_cat, K))
      out$cost_undisc[r, ] <- colSums(w * matrix(out$cat_undisc[r, , ], n_cat, K))
    }
  }
  if (keep_patients) out <- c(out, .pex_des_patients(prep, sims[[1L]]))
  if (!is.null(res_log)) {
    out$resources <- .pex_res_summary(res_log, strategies, prep$warmup %||% 0,
                                      prep$resource_costs)
    # Each resource's changes, for its use in each period (item 188).
    out$resource_log <- .pex_res_changes(res_log, strategies)
  }
  out
}

# A run's results of a simulation whose clock is in months, weeks or days
# (item 221) in years: times, life years and the QALYs accrued over time
# divided by the clock's units per year; QALYs counted at events or per cycle,
# and every cost, as computed. `sim` is one run's results, with its patients'
# rows (merged_df) when kept.
.pex_des_clock_years <- function(sim, prep) {
  if (is.null(sim)) return(sim)
  k <- prep$clock
  ongoing <- prep$lists$util_ongoing_list %||% character(0)
  shrink <- 1 - 1 / k
  for (suffix in c("", "_undisc")) {
    excess <- 0
    for (v in paste0(ongoing, suffix)) {
      if (!is.null(sim[[v]])) {
        excess <- excess + sim[[v]]
        sim[[v]] <- sim[[v]] / k
      }
    }
    q <- paste0("total_qalys", suffix)
    if (!is.null(sim[[q]])) sim[[q]] <- sim[[q]] - excess * shrink
    l <- paste0("total_lys", suffix)
    if (!is.null(sim[[l]])) sim[[l]] <- sim[[l]] / k
  }
  md <- sim$merged_df
  if (!is.null(md)) {
    md <- as.data.frame(md)
    for (col in intersect(c("evttime", "prevtime", "nexttime", "arrival"), names(md))) {
      md[[col]] <- md[[col]] / k
    }
    key <- paste(md[["arm"]], md[["pat_id"]], sep = "\r")
    for (suffix in c("", "_undisc")) {
      cols <- intersect(paste0(ongoing, suffix), names(md))
      excess <- if (length(cols)) Reduce(`+`, lapply(cols, \(cl) md[[cl]])) else 0
      for (cl in cols) md[[cl]] <- md[[cl]] / k
      for (cl in intersect(paste0("qalys", suffix), names(md))) {
        md[[cl]] <- md[[cl]] - excess * shrink
      }
      for (cl in intersect(paste0("total_qalys", suffix), names(md))) {
        md[[cl]] <- md[[cl]] - stats::ave(excess * shrink + 0 * md[[cl]], key, FUN = sum)
      }
      for (cl in intersect(c(paste0("lys", suffix), paste0("total_lys", suffix)), names(md))) {
        md[[cl]] <- md[[cl]] / k
      }
    }
    sim$merged_df <- md
  }
  sim
}

# Some samples of a simulation's PSA, run in a browser worker of its own
# (D331): `job` holds the run's prepared model (`prep`), its matrix of values
# (`pm`) and the samples to run (`rows`); the result holds those rows of the
# outcomes that a PSA keeps, or the simulation's error. The formulas' sandbox
# is the worker's own: the website's R defines its functions in the global
# environment, which a worker's R does not share.
.pex_des_worker_job <- function(job) {
  rows <- job$rows
  prep <- job$prep
  prep$sandbox <- .pex_sandbox()
  out <- tryCatch(.pex_des_engine(prep, job$pm, \(i) paste("PSA sample", i), psa = TRUE,
                                  simulations = rows),
                  error = identity)
  if (inherits(out, "error")) return(list(rows = rows, error = conditionMessage(out)))
  c(list(rows = rows), lapply(stats::setNames(nm = .pex_psa_outcomes),
                              \(f) out[[f]][rows, , drop = FALSE]))
}
.pex_psa_outcomes <- c("cost", "qaly", "ly", "cost_undisc", "qaly_undisc", "ly_undisc")

# The results of the jobs of .pex_des_worker_job() put together as the run of
# all `R` samples would give them, or an error if a sample is missing or run
# twice.
.pex_des_merge_jobs <- function(results, R, strategies) {
  rows <- unlist(lapply(results, `[[`, "rows"))
  if (length(rows) != R || !setequal(rows, seq_len(R))) {
    stop("The browser's workers did not run each sample of the PSA once.", call. = FALSE)
  }
  lapply(stats::setNames(nm = .pex_psa_outcomes), function(f) {
    m <- matrix(0, R, length(strategies), dimnames = list(NULL, strategies))
    for (res in results) m[res$rows, ] <- res[[f]]
    m
  })
}

# The patients' totals, the events per patient and the outcomes of a run
# kept with WARDEN's patient-level data (ipd = 1), whose rows are in the
# order of the strategies, then the patients, then their events.
.pex_des_patients <- function(prep, sim) {
  md <- sim$merged_df
  strategies <- prep$strategies
  arm <- md[["arm"]]
  pid <- md[["pat_id"]]
  key <- paste(arm, pid, sep = "\r")
  first <- which(!duplicated(key))
  last <- which(!duplicated(key, fromLast = TRUE))
  n_found <- tabulate(match(arm[first], strategies), length(strategies))
  if (any(n_found != prep$patients)) {
    stop("The simulation engine returned results for ", min(n_found), " of ", prep$patients,
         " patients in a strategy; every patient needs an event.", call. = FALSE)
  }
  sv <- .pex_des_state_values(prep, md, key)
  ord <- order(match(arm[first], strategies), pid[first])
  first <- first[ord]
  last <- last[order(match(arm[last], strategies), pid[last])]
  patients <- data.frame(strategy = arm[first], patient = as.integer(pid[first]),
                         cost = md[["total_costs"]][first], qaly = md[["total_qalys"]][first],
                         ly = md[["total_lys"]][first],
                         cost_undisc = md[["total_costs_undisc"]][first],
                         qaly_undisc = md[["total_qalys_undisc"]][first],
                         ly_undisc = md[["total_lys_undisc"]][first],
                         stringsAsFactors = FALSE)
  # Under the payer's perspective, each patient's costs leave out society's
  # cost outcomes, the sums of their amounts at the patient's events (L38).
  w <- prep$cost_weights
  for (v in prep$cost_outcomes[w == 0]) {
    for (col in c("cost", "cost_undisc")) {
      amount <- md[[if (col == "cost") v else paste0(v, "_undisc")]]
      sums <- rowsum(amount, key, reorder = FALSE)
      patients[[col]] <- patients[[col]] - sums[match(key[first], rownames(sums)), 1L]
    }
  }
  for (nm in prep$output_items) {
    v <- md[[nm]]
    if (!is.numeric(v)) {
      stop("Item ", .pex_q(nm), " is kept for each patient, so it must be a single number.",
           call. = FALSE)
    }
    patients[[nm]] <- v[last]
  }
  events <- prep$events
  # Each row's patient's arrival time (D330): survival and the share of
  # patients in each state are given by the time since it.
  arrival <- if (isTRUE(prep$arrival)) md[["arrival"]] else numeric(length(arm))
  counts <- table(factor(arm, strategies), factor(md[["evtname"]], events))
  oc <- prep$outcomes
  K <- length(strategies)
  value <- function(suffix) {
    by_strategy <- lapply(strategies, function(s) {
      vapply(oc$variable, \(v) unname(sim[[paste0(v, suffix)]][s]), numeric(1))
    })
    unlist(by_strategy, use.names = FALSE)
  }
  list(
    patients = patients,
    events = data.frame(strategy = rep(strategies, each = length(events)),
                        event = rep(events, K), count = as.vector(t(counts)),
                        per_patient = as.vector(t(counts)) / prep$patients,
                        stringsAsFactors = FALSE),
    outcomes = data.frame(strategy = rep(strategies, each = nrow(oc)),
                          variable = rep(oc$variable, K), kind = rep(oc$kind, K),
                          accrual = rep(oc$accrual, K), value = value(""),
                          value_undisc = value("_undisc"), stringsAsFactors = FALSE),
    late_start = if (!prep$backward) {
      tabulate(match(arm[first][md[["evttime"]][first] > arrival[first]], strategies), K)
    } else {
      integer(K)
    },
    years = .pex_des_by_year(prep, md),
    by_state = .pex_des_by_state(prep, md, sv),
    state_trace = .pex_des_state_trace(prep, md, sv),
    survival = .pex_des_survival(strategies, arm[last],
                                 md[["evttime"]][last] - arrival[last]),
    # The first patients' events, for their histories (D305).
    histories = .pex_des_histories(md, prep)
  )
}

# Each event of the first `n` patients of each strategy (D305), from WARDEN's
# patient-level data `md`: strategy, patient, event, time, the times of the
# patient's next and previous events (`until`, `from`), and the discounted
# life years and outcomes of the row: from the event to the next, or, when
# outcomes accumulate backward, from the previous event to this one, which
# the attribute `backward` says (D343).
.pex_des_histories <- function(md, prep, n = 50L) {
  keep <- as.integer(md[["pat_id"]]) <= n
  out <- data.frame(strategy = as.character(md[["arm"]][keep]),
                    patient = as.integer(md[["pat_id"]][keep]),
                    event = sub("^[.]pex_change$", "values changed",
                                as.character(md[["evtname"]][keep])),
                    time = md[["evttime"]][keep],
                    until = if (is.null(md[["nexttime"]])) NA_real_ else md[["nexttime"]][keep],
                    from = if (is.null(md[["prevtime"]])) NA_real_ else md[["prevtime"]][keep],
                    life_years = if (is.null(md[["lys"]])) NA_real_ else md[["lys"]][keep],
                    stringsAsFactors = FALSE)
  for (v in setdiff(prep$outcomes$variable, names(out))) {
    if (is.numeric(md[[v]])) out[[v]] <- md[[v]][keep]
  }
  attr(out, "backward") <- isTRUE(prep$backward)
  out
}

# Each year's results of a run, from WARDEN's patient-level data `md`. Year
# k is the time from k - 1 up to k. Each time between two events keeps
# WARDEN's value for it, shared between the years it covers: a value counted
# over time by its discounted time in each year (its time, undiscounted),
# and a value counted per cycle by its cycles that start in each year, each
# discounted as WARDEN discounts it. A value counted at an event goes to the
# year of the event, as does a time between two events at the same instant.
# The years therefore add up to the run's totals. Returns the results of
# each year of each strategy, as a cohort model has them for each cycle, and
# the costs of each year by cost outcome.
.pex_des_by_year <- function(prep, md) {
  strategies <- prep$strategies
  S <- length(strategies)
  arm <- match(md[["arm"]], strategies)
  at <- md[["evttime"]]
  from <- if (prep$backward) md[["prevtime"]] else at
  to <- if (prep$backward) at else md[["nexttime"]]
  n_year <- floor(max(to, at, 0)) + 1
  year_of <- function(t) pmin(pmax(floor(t) + 1, 1), n_year)
  # The pieces of the times between events: piece p is the part of row
  # rows[p] that falls in year y[p], from t0 to t1. Year 1 also holds any
  # time before 0.
  first <- year_of(from)
  n_piece <- pmax(first, pmin(ceiling(to), n_year)) - first + 1
  rows <- rep.int(seq_along(from), n_piece)
  y <- first[rows] + sequence(n_piece) - 1
  t0 <- pmax(from[rows], ifelse(y == 1, -Inf, y - 1))
  t1 <- pmin(to[rows], y)
  point <- to[rows] <= from[rows]
  ends <- t1 >= to[rows]
  time_share <- (t1 - t0) / (to - from)[rows]
  time_share[point] <- 1
  discounted_share <- function(rate) {
    if (rate == 0) return(time_share)
    # The discounted time of the piece over that of its row, both measured
    # from the row's start.
    rho <- log1p(rate)
    share <- exp(-rho * (t0 - from[rows])) * expm1(-rho * (t1 - t0)) /
      expm1(-rho * (to - from)[rows])
    share[point] <- 1
    share
  }
  share_costs <- discounted_share(prep$r_c)
  share_effects <- if (prep$r_e == prep$r_c) share_costs else discounted_share(prep$r_e)
  # WARDEN counts the cycles of a time between events that start from its
  # beginning up to its end, at most the cycles left, and discounts the j-th
  # as at its beginning plus j - 1 cycles. A cycle that starts at a year's
  # end goes to the next year, despite rounding; the piece that ends a time
  # between events holds the rest of its cycles.
  cycle_share <- function(v, rate) {
    column <- function(ending, default) {
      x <- md[[paste0(v, ending)]]
      rep_len(if (is.null(x)) default else x, length(from))
    }
    len <- column("_cycle_l", 1)
    start <- column("_cycle_starttime", 0)
    most <- column("_max_cycles", NA_real_)
    before <- pmax(0, ceiling((from - start) / len))
    n <- pmax(0, ceiling((to - start) / len)) - before
    capped <- !is.na(most)
    n[capped] <- pmin(n[capped], pmax(0, most[capped] - before[capped]))
    started <- function(t) {
      pmin(n[rows], pmax(0, pmax(0, ceiling((t - start[rows]) / len[rows] - 1e-9)) - before[rows]))
    }
    m0 <- started(t0)
    m1 <- started(t1)
    m1[ends] <- n[rows][ends]
    none <- n[rows] == 0
    undisc <- (m1 - m0) / n[rows]
    disc <- if (rate == 0) undisc else {
      q <- (1 + rate)^-len[rows]
      (q^m0 - q^m1) / (1 - q^n[rows])
    }
    undisc[none] <- 0
    disc[none] <- 0
    undisc[point] <- 1
    disc[point] <- 1
    list(undisc = undisc, disc = disc)
  }
  N <- n_year * S
  piece_cell <- as.integer((y - 1) * S + arm[rows])
  event_cell <- as.integer((year_of(at) - 1) * S + arm)
  per_patient <- function(x, cell) {
    out <- numeric(N)
    sums <- rowsum(x, cell)
    out[as.integer(rownames(sums))] <- sums[, 1L]
    out / prep$patients
  }
  oc <- prep$outcomes
  # Society's cost outcomes stay out of the totals under the payer's
  # perspective (L38), not out of the costs by outcome.
  counted <- prep$cost_outcomes
  if (!is.null(prep$cost_weights)) counted <- counted[prep$cost_weights > 0]
  totals <- list(cost = numeric(N), qaly = numeric(N), cost_disc = numeric(N),
                 qaly_disc = numeric(N))
  by_outcome <- list()
  for (k in which(oc$kind != "other")) {
    v <- oc$variable[k]
    cost <- oc$kind[k] == "cost"
    disc <- md[[v]]
    undisc <- md[[paste0(v, "_undisc")]]
    if (oc$accrual[k] == "instant") {
      d <- per_patient(disc, event_cell)
      u <- per_patient(undisc, event_cell)
    } else {
      share <- if (oc$accrual[k] == "cycle") {
        cycle_share(v, if (cost) prep$r_c else prep$r_e)
      } else {
        list(undisc = time_share, disc = if (cost) share_costs else share_effects)
      }
      d <- per_patient(disc[rows] * share$disc, piece_cell)
      u <- per_patient(undisc[rows] * share$undisc, piece_cell)
    }
    if (cost) {
      if (v %in% counted) {
        totals$cost <- totals$cost + u
        totals$cost_disc <- totals$cost_disc + d
      }
      by_outcome[[v]] <- list(cost = u, cost_disc = d)
    } else {
      totals$qaly <- totals$qaly + u
      totals$qaly_disc <- totals$qaly_disc + d
    }
  }
  totals$ly <- per_patient(md[["lys_undisc"]][rows] * time_share, piece_cell)
  totals$ly_disc <- per_patient(md[["lys"]][rows] * share_effects, piece_cell)
  # Cell (y - 1) * S + s is year y of strategy s.
  of_strategy <- function(x, s) x[seq(s, N, by = S)]
  year <- seq_len(n_year)
  cycles <- lapply(seq_len(S), function(s) {
    data.frame(cycle = year, time = year - 1, cost = of_strategy(totals$cost, s),
               qaly = of_strategy(totals$qaly, s), ly = of_strategy(totals$ly, s),
               cost_disc = of_strategy(totals$cost_disc, s),
               qaly_disc = of_strategy(totals$qaly_disc, s),
               ly_disc = of_strategy(totals$ly_disc, s))
  })
  names(cycles) <- strategies
  cats <- as.character(names(by_outcome))
  column <- function(name) {
    unlist(lapply(seq_len(S), function(s) {
      lapply(cats, \(v) of_strategy(by_outcome[[v]][[name]], s))
    }), use.names = FALSE)
  }
  C <- length(cats)
  list(cycles = cycles,
       by_category = data.frame(strategy = rep(strategies, each = C * n_year),
                                category = rep(rep(cats, each = n_year), S),
                                cycle = rep(year, C * S), time = rep(year - 1, C * S),
                                cost = as.numeric(column("cost")),
                                cost_disc = as.numeric(column("cost_disc")),
                                stringsAsFactors = FALSE))
}

# Each health state's results of a run (D176), from WARDEN's patient-level
# data `md`, which keeps the value of the item that holds the health state
# after each event (`prep$state_item`): a time between two events counts for
# the state the patient is in during it, the state after the event that
# starts it (with values accumulated backward, after the event before it;
# a patient's first time, before the first event, after that event), and a
# value counted at an event for the state after the event. The states add up
# to the run's totals. Returns the life years, QALYs and costs of each state
# of each strategy, as a cohort model has them, NULL without an item, or the
# reason there are none as text.
# The health state of each row of WARDEN's patient-level data `md`: the
# value, after the row's event, of the item that holds it (D176). NULL
# without the item, the reason as text when its values cannot be states,
# else the states (numbers sorted, texts in their order of appearance), each
# row's state, and the rows in the order of the events of each patient of
# each strategy, whose `group` is pasted from both.
.pex_des_state_values <- function(prep, md,
                                  group = paste(md[["arm"]], md[["pat_id"]], sep = "\r")) {
  item <- prep$state_item
  if (is.na(item)) return(NULL)
  value <- md[[item]]
  why <- paste0("The results by health state are not given: the item ", .pex_q(item),
                ", which holds the health states, ")
  if (is.null(value) || length(value) != nrow(md) ||
      !(is.numeric(value) || is.character(value) || is.logical(value)) ||
      anyNA(value)) {
    return(paste0(why, "must be one number, one text or TRUE or FALSE after every event of ",
                  "every patient."))
  }
  states <- if (is.character(value)) unique(value) else sort(unique(value))
  if (length(states) > .pex_des_max_states) {
    return(paste0(why, "takes ", length(states), " values, and the results can show at most ",
                  .pex_des_max_states, " health states."))
  }
  list(states = states, st = match(value, states), group = group,
       o = order(match(group, unique(group)), seq_along(group)))
}

# Each patient's results by health state (D176), from the states `sv` of
# .pex_des_state_values(): NULL or its reason when there are none.
.pex_des_by_state <- function(prep, md, sv = .pex_des_state_values(prep, md)) {
  if (!is.list(sv)) return(sv)
  states <- sv$states
  strategies <- prep$strategies
  S <- length(strategies)
  J <- length(states)
  arm <- match(md[["arm"]], strategies)
  st <- sv$st
  o <- sv$o
  during <- st
  if (prep$backward) {
    first <- !duplicated(sv$group[o])
    during[o] <- ifelse(first, st[o], c(NA_integer_, st[o][-length(o)]))
  }
  # Cell (s - 1) * J + j is state j of strategy s.
  time_cell <- (arm - 1L) * J + during
  event_cell <- (arm - 1L) * J + st
  per_patient <- function(x, cell) {
    out <- numeric(S * J)
    sums <- rowsum(as.numeric(x), cell)
    out[as.integer(rownames(sums))] <- sums[, 1L]
    out / prep$patients
  }
  totals <- list(ly = per_patient(md[["lys"]], time_cell),
                 ly_undisc = per_patient(md[["lys_undisc"]], time_cell),
                 qaly = numeric(S * J), qaly_undisc = numeric(S * J),
                 cost = numeric(S * J), cost_undisc = numeric(S * J))
  oc <- prep$outcomes
  for (k in which(oc$kind %in% c("cost", "qaly"))) {
    v <- oc$variable[k]
    cell <- if (oc$accrual[k] == "instant") event_cell else time_cell
    kind <- oc$kind[k]
    totals[[kind]] <- totals[[kind]] + per_patient(md[[v]], cell)
    undisc <- paste0(kind, "_undisc")
    totals[[undisc]] <- totals[[undisc]] + per_patient(md[[paste0(v, "_undisc")]], cell)
  }
  data.frame(strategy = rep(strategies, each = J), state = rep(as.character(states), S),
             ly = totals$ly, qaly = totals$qaly, cost = totals$cost,
             ly_undisc = totals$ly_undisc, qaly_undisc = totals$qaly_undisc,
             cost_undisc = totals$cost_undisc, stringsAsFactors = FALSE)
}

# The share of the patients of each strategy in each health state over time
# (D177), from the states `sv` of .pex_des_state_values(): at times 0, dt,
# 2 dt and so on before the end of the last patient's simulation, dt a round
# number that gives at most 500 times. A patient is in the state of their
# last event at or before the time, before their first event in its state.
# Once their simulation has ended, a patient is in the state of their last
# event if no patient spends time in it (such as a state set at death), and
# otherwise dead, as the survival curve counts them (D168): in the state
# Dead, added unless the states have one. NULL without states.
.pex_des_state_trace <- function(prep, md, sv) {
  if (!is.list(sv)) return(NULL)
  strategies <- prep$strategies
  o <- sv$o
  t <- md[["evttime"]][o] - if (isTRUE(prep$arrival)) md[["arrival"]][o] else 0
  st <- sv$st[o]
  arm <- match(md[["arm"]][o], strategies)
  first <- !duplicated(sv$group[o])
  last <- c(first[-1L], TRUE)
  # Row r is the patient's state from `start` until the next event, and a
  # patient's last row from the end of their simulation.
  start <- ifelse(first, pmin(t, 0), t)
  stop <- ifelse(last, t, c(t[-1L], 0))
  stays <- stop > start
  names <- as.character(sv$states)
  J <- length(names)
  dead <- match("Dead", names, nomatch = J + 1L)
  ends <- st[last]
  ends[tabulate(st[stays], J)[ends] > 0L] <- dead
  K <- J + 1L
  cell <- c((arm[stays] - 1L) * K + st[stays], (arm[last] - 1L) * K + ends)
  from <- split(c(start[stays], t[last]), factor(cell, seq_len(length(strategies) * K)))
  to <- split(c(stop[stays], rep(Inf, sum(last))),
              factor(cell, seq_len(length(strategies) * K)))
  end <- max(t[last], 0)
  dt <- 1
  if (end > 0) {
    p <- 10^floor(log10(end / 500))
    dt <- p * c(1, 2, 2.5, 5, 10)[match(TRUE, p * c(1, 2, 2.5, 5, 10) >= end / 500 * (1 - 1e-9))]
  }
  time <- round(dt * (seq_len(max(1, ceiling(end / dt - 1e-9))) - 1L), 12)
  # The patients in a cell at a time: those whose stay in it starts at or
  # before the time, less those whose stay ends at or before it.
  n <- vapply(seq_along(from), function(k) {
    findInterval(time, sort(from[[k]])) - findInterval(time, sort(to[[k]]))
  }, integer(length(time)))
  n <- matrix(n, nrow = length(time))
  keep <- c(seq_len(J), if (any(n[, seq_along(from) %% K == 0L] > 0L)) K)
  shares <- lapply(seq_along(strategies), function(s) {
    x <- n[, (s - 1L) * K + keep, drop = FALSE] / prep$patients
    colnames(x) <- c(names, "Dead")[keep]
    x
  })
  list(time = time, shares = stats::setNames(shares, strategies))
}

# The share of patients whose simulation has not ended (life years are
# counted until then), at time 0 and at each time a simulation ends, for
# each strategy, from the time of each patient's last event.
.pex_des_survival <- function(strategies, arm, end) {
  end <- pmax(end, 0)
  out <- do.call(rbind, lapply(strategies, function(s) {
    e <- end[arm == s]
    time <- sort(unique(c(0, e)))
    data.frame(strategy = s, time = time,
               alive = 1 - cumsum(tabulate(match(e, time), length(time))) / length(e),
               stringsAsFactors = FALSE)
  }))
  rownames(out) <- NULL
  out
}

# Warnings from a run of a simulation: the simulation engine's own, and patients whose
# first event is after time 0 when values accumulate forward.
.pex_des_diagnostics <- function(log, model, out) {
  for (w in out$warnings) log$add("warning", "Run", "", "The simulation engine warned: ", w)
  if (is.character(out$by_state)) log$add("warning", "Settings", "state_item", out$by_state)
  strategies <- model$strategies$name
  n <- model$settings$patients
  for (k in which(out$late_start > 0L)) {
    log$add("warning", "Reactions", strategies[k], "Strategy ", .pex_q(strategies[k]),
            ": the first event of ", out$late_start[k], " of ", n, " patients is after ",
            "time 0, and values accumulate forward from each event, so nothing counts ",
            "before a patient's first event (no costs, QALYs or life years). Schedule an ",
            "event at time 0 for every patient, or accumulate backward.")
  }
}

# Results ---------------------------------------------------------------------------

.pex_des_results <- function(model, out, checks) {
  strategies <- model$strategies$name
  K <- length(strategies)
  cats <- .pex_cost_names(model)
  summary <- data.frame(strategy = strategies, cost = unname(out$cost[1L, ]),
                        qaly = unname(out$qaly[1L, ]), ly = unname(out$ly[1L, ]),
                        cost_undisc = unname(out$cost_undisc[1L, ]),
                        qaly_undisc = unname(out$qaly_undisc[1L, ]),
                        ly_undisc = unname(out$ly_undisc[1L, ]), stringsAsFactors = FALSE)
  costs_by_category <- data.frame(
    strategy = rep(strategies, each = length(cats)), category = rep(cats, K),
    cost = as.vector(out$cat_disc[1L, , , drop = FALSE]),
    cost_undisc = as.vector(out$cat_undisc[1L, , , drop = FALSE]), stringsAsFactors = FALSE)
  structure(list(model = model, summary = summary, costs_by_category = costs_by_category,
                 outcomes = out$outcomes, mc_se = .pex_des_mc_se(model, out$patients),
                 events = out$events, patients = out$patients,
                 by_state = if (is.data.frame(out$by_state)) out$by_state,
                 state_trace = out$state_trace, resources = out$resources,
                 resource_log = out$resource_log, trace = NULL,
                 cycles = out$years$cycles,
                 cycles_by_category = out$years$by_category, survival = out$survival,
                 histories = out$histories,
                 checks = checks[checks$severity == "warning", , drop = FALSE]),
            class = "pex_results")
}

# What a simulation's run depends on: the model without its name and
# descriptions (its own and its rows'), the sections that change no result
# (D80), what only the analyses use (scenarios, correlations, and the
# parameters' distributions and ranges), and the threshold, currency and
# comparator, from which the results are made again without a new run.
# Equal inputs give the same simulated patients.
.pex_des_run_inputs <- function(model) {
  x <- unclass(model)
  x <- x[!names(x) %in% c("name", "description", "observed", "parameter_groups", "budget",
                          "price_changes", "budget_scenarios", "budget_prevalent",
                          "calibration_targets", "calibration_parameters",
                          "analysis_settings", "scenarios", "correlations")]
  x <- lapply(x, \(s) if (is.data.frame(s)) s[names(s) != "description"] else s)
  x$parameters <- x$parameters[c("name", "value")]
  x$settings[c("wtp", "currency", "comparator")] <- NULL
  x
}

# Monte Carlo standard errors of each strategy's mean discounted cost, QALYs
# and life years per patient, and of its mean difference from the
# comparator, whose patients are the same people.
.pex_des_mc_se <- function(model, patients, comparator = NULL) {
  strategies <- model$strategies$name
  comparator <- .pex_comparator(model, comparator)
  se <- function(x) stats::sd(x) / sqrt(length(x))
  rows <- lapply(strategies, function(s) {
    lapply(c("cost", "qaly", "ly"), function(m) {
      x <- patients[[m]][patients$strategy == s]
      d <- if (s != comparator) x - patients[[m]][patients$strategy == comparator]
      data.frame(strategy = s, measure = m, mean = mean(x), se = se(x),
                 difference = if (is.null(d)) NA_real_ else mean(d),
                 se_difference = if (is.null(d)) NA_real_ else se(d),
                 stringsAsFactors = FALSE)
    })
  })
  do.call(rbind, unlist(rows, recursive = FALSE))
}

# Repeated runs --------------------------------------------------------------------

#' Repeat a simulation's base case with other patients
#'
#' Runs the base case of a patient-level simulation `n` times for each
#' number of patients, each run with other simulated patients, as
#' [run_sim()] does with `psa_bool = FALSE`. The spread of a result between
#' the runs is its Monte Carlo error: the part of it that comes from
#' simulating a finite number of patients, which more patients reduce.
#' Parameters keep their base values and the name `psa` is `FALSE`, so
#' nothing else changes between runs; a probabilistic analysis
#' ([pex_run_psa()]) adds the uncertainty of the parameters.
#'
#' From the model's seed, each simulated patient draws from a random number
#' stream of its own, and each run's patients take the streams after those
#' of the run before: run 1 has the patients of the base case ([pex_run()])
#' and, with the model's number of patients, run k those of the PSA's sample
#' k. A result whose coefficient of variation stays large with the largest
#' number of patients needs more patients; the ICER varies most, as a ratio
#' of two small differences.
#'
#' @param model A patient-level simulation (`type = "des"`).
#' @param n Number of runs for each number of patients, from 2 to 10,000
#'   (default 20).
#' @param patients Numbers of patients of a run, such as
#'   `c(100, 500, 1000)`; the default is the model's number of patients.
#' @param cores Number of the computer's cores to run on, from 1 to the
#'   cores available. With more than one, [run_sim_parallel()] runs
#'   the runs in that many R sessions, which take a few seconds to start; the
#'   results are the same, as each run's random numbers are set before the
#'   runs start. Each of those sessions loads the installed PExEasy, so more
#'   than one core needs PExEasy loaded with `library(PExEasy)` (not
#'   `devtools::load_all()`). Not available in the web version. `"plan"` runs
#'   on the future plan the session has set, such as a cluster (item 241).
#'
#' @return An object of class `pex_replicate`: a list with the `model`, `n`,
#'   the numbers of `patients` (sorted) and `runs`, a data frame with one row
#'   per number of patients, run and strategy and the run's discounted mean
#'   `cost`, `qaly` and `ly` per patient. `summary()` gives, for each number
#'   of patients, the mean, standard deviation (`sd`) and coefficient of
#'   variation (`cv`, 100 x SD / |mean|, missing when the mean is 0) over the
#'   runs of each strategy's cost, QALYs and life years and, against the
#'   comparator, of the incremental cost and QALYs, the ICER and the
#'   incremental net monetary benefit at the threshold (`measure` is
#'   `"cost"`, `"qaly"`, `"ly"`, `"inc_cost"`, `"inc_qaly"`, `"icer"` or
#'   `"inmb"`).
#' @seealso [pex_run()], whose summary gives the Monte Carlo standard errors
#'   of a single run, and [pex_run_psa()].
#' @export
#'
#' @examples
#' rep <- pex_replicate(pex_example("ssd_sim"), n = 5, patients = c(50, 200))
#' rep
#' summary(rep)
pex_replicate <- function(model, n = 20L, patients = NULL, cores = 1L) {
  model <- .pex_read_model(model, "pex_replicate")
  if (model$type != "des") {
    stop("pex_replicate() repeats patient-level simulations: a cohort model gives the same ",
         "results in every run.", call. = FALSE)
  }
  if (!is.numeric(n) || length(n) != 1L || !is.finite(n) || n < 2 || n > 1e4 ||
      n != round(n)) {
    stop("pex_replicate(): 'n' must be a whole number of runs from 2 to 10,000.", call. = FALSE)
  }
  n <- as.integer(n)
  cores <- .pex_check_cores(cores, "pex_replicate")
  patients <- patients %||% model$settings$patients
  limit <- .pex_des_max_patients
  if (!is.numeric(patients) || length(patients) == 0L || anyNA(patients) ||
      any(patients < 1 | patients > limit | patients != round(patients))) {
    stop("pex_replicate(): 'patients' must be whole numbers of patients from 1 to ",
         format(limit, big.mark = ",", scientific = FALSE), ".", call. = FALSE)
  }
  patients <- sort(unique(as.integer(patients)))
  .pex_stop_on_errors(.pex_check_structure(model))
  # In order, each simulated patient reads the values of the patient with its
  # number; drawn without replacement, each patient of the data with a weight
  # above 0 is drawn at most once. The checks above used the settings' number
  # of patients.
  s <- model$settings
  pd <- model$patient_data
  n_data <- length(unique(pd$patient))
  if (n_data > 0L && s$patient_rows != "with_replacement") {
    weighted <- s$patient_rows == "without_replacement" && !is.na(s$patient_weight)
    n_max <- if (weighted) sum(pd$value[pd$variable == s$patient_weight] > 0) else n_data
    if (max(patients) > n_max) {
      stop("pex_replicate(): the patient data has values for ", format(n_data, big.mark = ","),
           " patients", if (weighted) paste0(", ", format(n_max, big.mark = ","),
                                             " of them with a weight above 0"),
           ", so a run can simulate at most ", format(n_max, big.mark = ","), ".",
           call. = FALSE)
    }
  }
  prep <- .pex_prepare(model)
  pm <- rbind(.pex_base_values(model))[rep(1L, n), , drop = FALSE]
  strategies <- prep$strategies
  K <- length(strategies)
  runs <- lapply(patients, function(N) {
    prep$patients <- N
    label <- function(i) paste0("run ", i, " of ", format(N, big.mark = ","), " patients")
    out <- .pex_des_engine(prep, pm, label, replicate = TRUE, cores = cores)
    data.frame(patients = N, run = rep(seq_len(n), each = K), strategy = rep(strategies, n),
               cost = as.vector(t(out$cost)), qaly = as.vector(t(out$qaly)),
               ly = as.vector(t(out$ly)), stringsAsFactors = FALSE)
  })
  runs <- do.call(rbind, runs)
  rownames(runs) <- NULL
  structure(list(model = model, n = n, patients = patients, runs = runs),
            class = "pex_replicate")
}

#' @rdname pex_replicate
#' @param object A `pex_replicate` object.
#' @param comparator Comparator strategy; defaults to the model setting.
#' @param wtp Willingness-to-pay threshold of the incremental net monetary
#'   benefit; defaults to the model setting.
#' @param ... Not used.
#' @export
summary.pex_replicate <- function(object, comparator = NULL, wtp = NULL, ...) {
  model <- object$model
  strategies <- model$strategies$name
  comparator <- .pex_comparator(model, comparator)
  .pex_assert_strategy(comparator, strategies, "summary", "comparator")
  wtp <- wtp %||% model$settings$wtp
  one <- function(N, strategy, measure, x) {
    m <- mean(x)
    s <- stats::sd(x)
    data.frame(patients = N, strategy = strategy, measure = measure, mean = m, sd = s,
               cv = if (is.finite(m) && m != 0) 100 * s / abs(m) else NA_real_,
               stringsAsFactors = FALSE)
  }
  out <- lapply(object$patients, function(N) {
    r <- object$runs[object$runs$patients == N, , drop = FALSE]
    rows <- function(s, measures) {
      do.call(rbind, lapply(measures, function(m) {
        one(N, s, m, .pex_replicate_values(r, m, s, comparator, wtp))
      }))
    }
    own <- lapply(strategies, rows, measures = c("cost", "qaly", "ly"))
    versus <- lapply(setdiff(strategies, comparator), rows,
                     measures = c("inc_cost", "inc_qaly", "icer", "inmb"))
    do.call(rbind, c(own, versus))
  })
  out <- do.call(rbind, out)
  rownames(out) <- NULL
  attr(out, "comparator") <- comparator
  attr(out, "wtp") <- wtp
  out
}

# Each run's `outcome` of `strategy` in `runs` (rows of a pex_replicate's
# runs), in their order: its cost, QALYs or life years, or against the
# comparator its incremental cost or QALYs, its ICER (missing when the QALYs
# are the same) or its incremental net monetary benefit at `wtp`.
.pex_replicate_values <- function(runs, outcome, strategy, comparator, wtp) {
  of <- function(s, m) runs[[m]][runs$strategy == s]
  if (outcome %in% c("cost", "qaly", "ly")) return(of(strategy, outcome))
  dc <- of(strategy, "cost") - of(comparator, "cost")
  dq <- of(strategy, "qaly") - of(comparator, "qaly")
  switch(outcome, inc_cost = dc, inc_qaly = dq, icer = ifelse(dq != 0, dc / dq, NA_real_),
         inmb = wtp * dq - dc)
}

# The measures of repeated runs: their labels and digits.
.pex_replicate_measures <- c(cost = "Cost", qaly = "QALYs", ly = "Life years",
                             inc_cost = "Incremental cost", inc_qaly = "Incremental QALYs",
                             icer = "ICER", inmb = "INMB")
.pex_replicate_digits <- c(cost = 0, qaly = 3, ly = 3, inc_cost = 0, inc_qaly = 3, icer = 0,
                           inmb = 0)

# The summary of repeated runs as a table to show, its numbers formatted.
.pex_replicate_table <- function(s) {
  d <- .pex_replicate_digits[s$measure]
  # Each outcome that is not money is a set of its own (D120).
  set <- ifelse(s$measure %in% c("qaly", "ly", "inc_qaly"), s$measure, NA)
  fmt <- \(x, extra = 0) .pex_fmt_rows(x, d + extra, set)
  data.frame(Patients = format(s$patients, big.mark = ",", trim = TRUE),
             Strategy = s$strategy, Result = unname(.pex_replicate_measures[s$measure]),
             Mean = fmt(s$mean), SD = fmt(s$sd, 1), `CV (%)` = .pex_fmt(s$cv, 1),
             check.names = FALSE)
}

#' @rdname pex_replicate
#' @param x A `pex_replicate` object.
#' @export
print.pex_replicate <- function(x, ...) {
  s <- summary(x)
  st <- x$model$settings
  cat("Repeated runs of the base case, each with other patients: ", x$n, " runs for each ",
      "number of patients (seed ", st$simulation_seed, ")\n", sep = "")
  cat("Mean, standard deviation (SD) and coefficient of variation (CV) over the runs; ",
      "incremental results against ", attr(s, "comparator"), ", INMB at ",
      .pex_money(attr(s, "wtp"), st$currency), " per QALY\n", sep = "")
  tab <- .pex_replicate_table(s)
  for (N in unique(tab$Patients)) {
    cat("\n", N, " patients\n", sep = "")
    print(tab[tab$Patients == N, -1L], row.names = FALSE, right = FALSE)
  }
  invisible(x)
}

# Stops the analyses that need the cohort's results by cycle, which a
# simulation does not have.
.pex_assert_cohort <- function(model, fn, why = "it uses the results of each cycle of a cohort model") {
  if (identical(model$type, "des")) {
    stop(fn, "() is not available for patient-level simulations yet: ", why, ".",
         call. = FALSE)
  }
}

# What each event changes -----------------------------------------------------------

#' What each event of a simulation changes
#'
#' Lists the reactions of a patient-level simulation by event, in the form of
#' [extract_from_reactions()]: what the start of each patient's simulation and
#' each event change, with the formula and the condition of each change. That
#' function reads the code of the reactions; this one reads the model's rows,
#' so it also has the start, which the code schedules in `add_tte()`, and
#' removals of events.
#'
#' @param model A patient-level simulation (a `pex_model` with
#'   `type = "des"`).
#'
#' @return A data frame with a row per reaction: those at the start first,
#'   then those of each event in the order of the events table, each group
#'   in the order of the reactions (rows of an event that is not in the
#'   table, which the checks report, come last). Columns:
#'   \describe{
#'     \item{event}{The event, or `""` for the start.}
#'     \item{strategy}{The strategy the row is for, or `""` for all.}
#'     \item{action}{The row's action.}
#'     \item{type}{What it changes: `"item"` (`set`, `set_random_n`),
#'       `"event"` (`schedule`, `change_time`, `remove`), `"resource"`
#'       (`release`) or `"end"` (the patient's simulation). Missing for an
#'       action that is none of these.}
#'     \item{name}{The item, event or resource it changes (`""` for an
#'       end).}
#'     \item{definition}{The formula: the new value or time, or for a
#'       release the event the next patient in the queue has.}
#'     \item{condition}{The row's condition, or `""` for always.}
#'   }
#'   [extract_from_reactions()]'s `conditional_flag` is TRUE for the rows
#'   with a condition and,
#'   at events, for the rows of one strategy.
#' @seealso [pex_diagram_svg()] draws the events of a strategy and what each
#'   changes.
#' @export
#'
#' @examples
#' fx <- pex_event_effects(pex_example("ssd_sim"))
#' fx[fx$type == "event", c("event", "action", "name", "definition")]
#' # The events that change an item, and how:
#' fx[fx$name == "q_default", c("event", "definition")]
pex_event_effects <- function(model) {
  model <- .pex_read_model(model, "pex_event_effects")
  if (model$type != "des") {
    stop("pex_event_effects() lists the reactions of a patient-level simulation ",
         "(type = \"des\"); a cohort model has transitions instead.", call. = FALSE)
  }
  rx <- model$reactions
  groups <- c("", model$events$name)
  rx <- rx[order(match(rx$event, groups, nomatch = length(groups) + 1L)), , drop = FALSE]
  type <- c(set = "item", set_random_n = "item", schedule = "event", change_time = "event",
            remove = "event", end = "end", release = "resource")
  data.frame(event = rx$event, strategy = rx$strategy, action = rx$action,
             type = unname(type[rx$action]), name = rx$target, definition = rx$expression,
             condition = rx$condition)
}

# The app's table of what the start and each event change in a strategy:
# the events its rows schedule, move and remove, the items they set, the
# resources they release (a column for models that release one) and
# whether they end the simulation, each change followed by its condition.
.pex_event_summary <- function(model, strategy) {
  fx <- pex_event_effects(model)
  fx <- fx[fx$strategy %in% c("", strategy), , drop = FALSE]
  what <- ifelse(fx$action %in% "set_random_n",
                 paste("the last number drawn from", fx$name), fx$name)
  resumed <- fx$action %in% "release" & nzchar(fx$definition)
  what[resumed] <- paste0(what[resumed], " (the next patient in its queue: ",
                          fx$definition[resumed], ")")
  what <- paste0(what, ifelse(nzchar(fx$condition), paste0(" (if ", fx$condition, ")"), ""))
  groups <- c("", model$events$name)
  cell <- function(actions) {
    vapply(groups, \(e) paste(what[fx$event == e & fx$action %in% actions], collapse = ", "),
           character(1), USE.NAMES = FALSE)
  }
  ends <- vapply(groups, function(e) {
    cond <- fx$condition[fx$event == e & fx$action %in% "end"]
    if (length(cond) == 0L) "" else if (!all(nzchar(cond))) "Yes" else
      paste("If", paste(cond, collapse = " or "))
  }, character(1), USE.NAMES = FALSE)
  out <- data.frame(Event = c("At the start", model$events$name), Schedules = cell("schedule"),
                    `Changes the time of` = cell("change_time"), Removes = cell("remove"),
                    Sets = cell(c("set", "set_random_n")), check.names = FALSE)
  if (any(model$reactions$action == "release")) out$Releases <- cell("release")
  out$`Ends the simulation` <- ends
  out
}

# R script ----------------------------------------------------------------------

# One statement of the script. A number is written so that it reads back
# exactly; other code as R writes it, with 17 digits where 15 would change a
# number.
.pex_des_code <- function(e) {
  if (is.call(e) && identical(e[[1L]], as.name("<-")) && is.numeric(e[[3L]]) &&
      length(e[[3L]]) == 1L) {
    return(paste(as.character(e[[2L]]), "<-", .pex_num_text(e[[3L]])))
  }
  # The patient data, a list of vectors, with numbers that read back exactly:
  # on one line when it is short.
  if (is.call(e) && identical(e[[2L]], as.name("patient_data")) && is.list(e[[3L]])) {
    v <- e[[3L]]
    nm <- ifelse(make.names(names(v)) == names(v), names(v), .pex_r_str(names(v)))
    short <- paste0("patient_data <- list(", paste0(nm, " = ", vapply(v, .pex_r_vector, "", ""),
                                                    collapse = ", "), ")")
    if (nchar(short) <= 70L && !grepl("\n", short, fixed = TRUE)) return(short)
    parts <- paste0("  ", nm, " = ", vapply(v, .pex_r_vector, "", "    "))
    return(strsplit(paste0("patient_data <- list(\n", paste(parts, collapse = ",\n"), "\n)"),
                    "\n", fixed = TRUE)[[1L]])
  }
  text <- deparse(e, width.cutoff = 70L)
  if (!identical(str2lang(paste(text, collapse = "\n")), e)) {
    text <- deparse(e, width.cutoff = 70L,
                    control = c("keepNA", "keepInteger", "niceNames", "showAttributes",
                                "digits17"))
  }
  text
}

.pex_des_block_code <- function(b, indent = "  ") {
  statements <- as.list(b)[-1L]
  if (length(statements) == 0L) return("{}")
  lines <- unlist(lapply(statements, .pex_des_code))
  paste0("{\n", paste0(indent, lines, collapse = "\n"), "\n}")
}

# A WARDEN script with the base case of a simulation, which gives the same
# results as pex_run().
.pex_des_script <- function(model, all = FALSE) {
  .pex_stop_on_errors(.pex_check_structure(model))
  prep <- .pex_des_prepare(model)
  args <- .pex_des_args(prep, rbind(.pex_base_values(model)), ipd = 1L)
  str <- .pex_r_str
  vec <- function(x) if (length(x) == 1L) str(x) else paste0("c(", paste(str(x), collapse = ", "), ")")
  item_code <- function(name, b, comment) {
    if (is.null(b)) return(NULL)
    c(comment, paste0(name, " <- add_item(input = ", .pex_des_block_code(b), ")"), "")
  }
  # Strategies with the same start share one add_tte().
  starts <- vapply(prep$init, \(x) paste(.pex_des_block_code(x$expr), collapse = "\n"), "")
  groups <- split(prep$strategies, factor(starts, unique(starts)))
  tte <- vapply(seq_along(groups), function(g) {
    paste0(if (g > 1L) "  add_tte(" else "init_events <- add_tte(",
           "arm = ", vec(groups[[g]]), ", evts = ", vec(prep$events),
           ", input = ", gsub("\n", "\n  ", names(groups)[g], fixed = TRUE), ")")
  }, "")
  react <- vapply(seq_along(prep$react), function(k) {
    paste0(if (k > 1L) "  add_reactevt(" else "reactions <- add_reactevt(",
           "name_evt = ", str(prep$events[k]), ", input = ",
           gsub("\n", "\n  ", .pex_des_block_code(prep$react[[k]]$react), fixed = TRUE), ")")
  }, "")
  lists <- vapply(names(prep$lists), \(nm) paste0("  ", nm, " = ", vec(prep$lists[[nm]]), ","), "")
  # WARDEN 2.0.6 from CRAN, from which the simulation engine is adapted, stops when
  # seed * (1007 + 349 * patients) passes R's largest integer (its base case has
  # one run).
  cran_seed_max <- floor(.Machine$integer.max / (1007 + 349 * as.double(prep$patients)))
  c(
    paste0("# PExEasy simulation: ", gsub("[\r\n]+", " ", model$name)),
    paste0("# Exported from PExEasy ", .pex_version(), " as an R script of the model's base ",
           "case, run by"),
    "# run_sim() of PExEasy's simulation engine (adapted from WARDEN, by Sanchez",
    if (is.null(prep$capacity_plan)) {
      c("# Alvarez et al.). It also runs with WARDEN when library(WARDEN) replaces",
        "# library(PExEasy) below, but WARDEN installed from CRAN draws other numbers,",
        "# so its results differ from PExEasy's.")
    } else {
      c("# Alvarez et al.). Its resources' units over time need PExEasy's engine, which",
        "# applies them; WARDEN does not.")
    },
    if (prep$seed > cran_seed_max) {
      c(paste0("# WARDEN from CRAN refuses this seed (", prep$seed, ") for ",
               format(prep$patients, big.mark = ","), " patients: it takes"),
        paste0("# seeds up to ", format(cran_seed_max, big.mark = ","),
               ". PExEasy takes any seed up to 2,147,483,647."))
    },
    "",
    "library(PExEasy)",
    "",
    item_code("common_all", args$common_all_inputs,
              paste0("# The inputs of each run: parameters, calculations, discount rates, ",
                     if (length(prep$resource_names)) "resources, ", "run items")),
    item_code("common_pt", args$common_pt_inputs, "# The inputs of each patient"),
    item_code("unique_pt", args$unique_pt_inputs,
              "# The inputs of each patient in each strategy"),
    "# The events of each patient at the start",
    paste(tte, collapse = " |>\n"),
    "",
    "# What happens at each event",
    if (any(grepl(".pex_", react, fixed = TRUE))) {
      "# Names that start with .pex_ are the script's own (flags and checks), not the model's."
    },
    paste(react, collapse = " |>\n"),
    "",
    "results <- run_sim(",
    paste0("  arm_list = ", vec(prep$strategies), ","),
    "  common_all_inputs = common_all,",
    if (!is.null(args$common_pt_inputs)) "  common_pt_inputs = common_pt,",
    if (!is.null(args$unique_pt_inputs)) "  unique_pt_inputs = unique_pt,",
    "  init_event_list = init_events,",
    "  evt_react_list = reactions,",
    lists,
    if (length(prep$output_items)) paste0("  input_out = ", vec(prep$output_items), ","),
    paste0("  npats = ", prep$patients, ","),
    # The base case: formulas that use `psa` read WARDEN's psa_bool.
    "  psa_bool = FALSE,",
    paste0("  accum_backwards = ", prep$backward, ","),
    paste0("  seed = ", prep$seed, ","),
    # The patients of a strategy share the resources.
    if (prep$constrained) "  constrained = TRUE,",
    "  ipd = 1",
    ")",
    "",
    "# Mean discounted costs, QALYs and life years per patient",
    "print(results[[1]][[1]][c(\"total_costs\", \"total_qalys\", \"total_lys\")])",
    "",
    "# The same model in PExEasy, for its analyses, which run it as the app does",
    "# (uncomment them to run them; pex_run(model) gives the base case above).",
    .pex_model_call(model),
    .pex_script_expected(model, "pex_run(model)"),
    "",
    .pex_script_all(model, .pex_script_analyses(model, results = "pex_run(model)"), all),
    ""
  )
}

# Example -------------------------------------------------------------------------

# WARDEN's example_ssd (the vignette "Example for a Sick-Sicker-Dead model"):
# its inputs, its one-way ranges, the PSA distributions of its pick_psa()
# choices and its scenarios. Its second scenario lists nine values for
# eight parameters; the eighth, log(0.1), is left out, so the hazard ratio
# of that scenario is 0.9 as its one-way maximum.
.pex_example_ssd_sim <- function() {
  pv <- c(util.sick = 0.8, util.sicker = 0.5, cost.sick = 3000, cost.sicker = 7000,
          cost.int = 1000, coef_noint = log(0.2), coef_death = log(0.05), HR_int = 0.7)
  pex_model(
    type = "des",
    name = "Sick-Sicker-Dead simulation",
    description = paste(
      "A discrete event simulation of a Sick-Sicker-Dead model: patients start sick and",
      "may become sicker, which shortens their remaining life by 20%; the intervention",
      "lowers the hazard of becoming sicker and costs 1,000 a year. We took this example",
      "from the WARDEN package (Sanchez Alvarez et al.), whose vignette \"Example for a",
      "Sick-Sicker-Dead model\" builds it, with thanks to its authors; PExEasy reproduces",
      "the vignette's results exactly (see the validation article)."),
    settings = pex_settings(discount_costs = 0.035, discount_effects = 0.035,
                            comparator = "noint", patients = 1000L),
    strategies = data.frame(name = c("int", "noint"),
                            description = c("Intervention", "No intervention")),
    parameters = data.frame(
      name = names(pv),
      description = c("Utility while sick", "Utility while sicker",
                      "Cost per year while sick", "Cost per year while sicker",
                      "Cost per year of the intervention",
                      "Log of the rate of becoming sicker", "Log of the rate of death",
                      "Hazard ratio of becoming sicker with the intervention"),
      value = unname(pv),
      dist = c("normal", "beta", "gamma", "gamma", "gamma", "normal", "normal", "lognormal"),
      se = c(0.16, 0.1, 600, 1400, 200, abs(log(0.2) / 5), abs(log(0.05) / 5),
             abs(log(0.7) / 5)),
      dsa_low = c(0.6, 0.3, 1000, 5000, 800, log(0.1), log(0.1), 0.5),
      dsa_high = c(0.9, 0.7, 5000, 9000, 2000, log(0.4), log(0.03), 0.9)),
    items = data.frame(
      name = c("random_seed_sicker_i", "random_seed_death_i", "time_death", "fl.sick",
               "q_default", "c_default"),
      description = c("Seed of each patient's time to becoming sicker",
                      "Each patient's chance of dying", "Each patient's time to death",
                      "Sick (1) or sicker (0)", "Utility", "Cost per year"),
      level = c("run", "run", "patient", "patient_strategy", "patient_strategy",
                "patient_strategy"),
      expression = c("sample.int(100000, patients, replace = FALSE)", "runif(patients)",
                     "qexp(random_seed_death_i[patient], exp(coef_death))", "1",
                     "util.sick", "cost.sick + if (strategy == \"int\") cost.int else 0")),
    events = data.frame(name = c("sick", "sicker", "death"),
                        description = c("Start, sick", "Becomes sicker", "Death")),
    reactions = data.frame(
      event = c("", "", "", "sicker", "sicker", "sicker", "sicker", "death", "death",
                "death"),
      action = c("schedule", "schedule", "schedule", "set", "set", "set", "change_time",
                 "set", "set", "end"),
      target = c("sick", "sicker", "death", "q_default", "c_default", "fl.sick", "death",
                 "q_default", "c_default", ""),
      expression = c(
        "0",
        paste0("draw_tte(1, dist = \"exp\", coef1 = coef_noint, beta_tx = ",
               "ifelse(strategy == \"int\", HR_int, 1), seed = random_seed_sicker_i[patient])"),
        "time_death", "util.sicker", "cost.sicker + if (strategy == \"int\") cost.int else 0",
        "0", "max(time + (get_event(\"death\") - time) * 0.8, time)", "0", "0", "")),
    outcomes = data.frame(variable = c("q_default", "c_default"), kind = c("qaly", "cost"),
                          description = c("QALYs", "Costs")),
    scenarios = data.frame(
      scenario = rep(c("scenario_1", "scenario_2"), each = 8L),
      input = rep(names(pv), 2L),
      value = c(0.6, 0.3, 1000, 5000, 800, log(0.1), log(0.03), 0.5,
                0.9, 0.7, 5000, 9000, 2000, log(0.4), log(0.2), 0.9))
  )
}

# WARDEN's article "Example for a Markov Model", with each cycle counted
# backward as PExEasy corrected it (D45): one patient carries the trace of
# four states through 30 annual cycles. Its event `cycle` is named `annual`,
# as cycle is a reserved name. Each annual event sets the rewards of the cycle it ends, so
# they count backward, to the previous event; WARDEN's own article counts
# them forward, so its starting cohort counts twice and cycle 30 is left out
# (D45). The comparator pays cost_int. The PSA distributions are the
# article's, except that a value of 0 (util4, cost4) is fixed, as a beta or
# gamma distribution with mean 0 has none.
.pex_example_markov_sim <- function() {
  pv <- c(util1 = 0.9, util2 = 0.75, util3 = 0.6, util4 = 0, cost1 = 1000, cost2 = 3000,
          cost3 = 6000, cost4 = 0, cost_int = 1000, max_n_cycles = 30)
  utility <- "trace %*% c(util1, util2, util3, util4)"
  cost <- paste("if (strategy == \"noint\") trace %*% c(cost1 + cost_int, cost2 + cost_int,",
                "cost3 + cost_int, cost4) else trace %*% c(cost1, cost2, cost3, cost4)")
  matrix_of <- function(p) {
    paste0("matrix(c(", paste(p, collapse = ", "), "), nrow = 4, byrow = TRUE)")
  }
  transition <- paste0(
    "if (strategy == \"noint\") ",
    matrix_of(c(0.4, 0.3, 0.2, 0.1, 0.1, 0.4, 0.3, 0.2, 0.1, 0.1, 0.5, 0.3, 0, 0, 0, 1)),
    " else ",
    matrix_of(c(0.5, 0.3, 0.1, 0.1, 0.2, 0.4, 0.3, 0.1, 0.1, 0.2, 0.5, 0.2, 0, 0, 0, 1)))
  pex_model(
    type = "des",
    name = "A Markov model run as a simulation",
    description = paste(
      "A cohort Markov model run by the simulation engine: one patient carries the share",
      "of the cohort in each of four states (the trace) through 30 annual cycles, and",
      "the cost of the intervention is paid in the comparator. Each cycle's costs and",
      "QALYs are set by the event at the cycle's end, so they are counted backward, to",
      "the previous event (Count values that accrue over time, in 2. Settings, expert",
      "view). We took this example from the WARDEN package's article \"Example for a",
      "Markov Model\", with thanks to its authors; the article counts the values",
      "forward, from each event to the next, so its totals count the starting cohort",
      "twice and leave out the last cycle."),
    settings = pex_settings(discount_costs = 0.03, discount_effects = 0.03,
                            comparator = "noint", patients = 1L, accumulate = "backward"),
    strategies = data.frame(name = c("int", "noint"),
                            description = c("Intervention", "No intervention")),
    parameters = data.frame(
      name = names(pv),
      description = c(paste("Utility of state", 1:4), paste("Cost per year in state", 1:4),
                      "Cost per year of the intervention", "Number of cycles"),
      value = unname(pv),
      dist = c("beta", "beta", "beta", "fixed", "gamma", "gamma", "gamma", "fixed", "gamma",
               "fixed"),
      se = c(0.02, 0.02, 0.02, NA, 200, 600, 1200, NA, 200, NA)),
    items = data.frame(
      name = c("trace", "transition", "cycle_time", "q_default", "c_default"),
      description = c("Share of the cohort in each state", "Transition probabilities",
                      "Cycles so far", "Utility of the cohort", "Cost per year of the cohort"),
      level = "patient_strategy",
      expression = c("c(1, 0, 0, 0)", transition, "0", utility, cost)),
    events = data.frame(name = c("start", "annual"),
                        description = c("Start", "End of a cycle")),
    reactions = data.frame(
      event = c("", "", "start", rep("annual", 6L)),
      action = c("schedule", "schedule", "schedule", "set", "set", "set", "set", "end",
                 "schedule"),
      target = c("start", "annual", "annual", "q_default", "c_default", "cycle_time", "trace",
                 "", "annual"),
      expression = c("0", "1", "time + 1", utility, cost, "cycle_time + 1",
                     "trace %*% transition", "", "time + 1"),
      condition = c(rep("", 7L), "max_n_cycles == cycle_time", "max_n_cycles != cycle_time")),
    outcomes = data.frame(variable = c("q_default", "c_default"), kind = c("qaly", "cost"),
                          description = c("QALYs", "Costs"))
  )
}

# The model of WARDEN's article "Selecting inputs" (inputs_selector): its
# seven parameters with their base values, PSA distributions (only the first
# four vary, as its psa_indicators say), one-way ranges and scenarios, in a
# model of two years with a constant utility and cost.
.pex_example_ranges_sim <- function() {
  pv <- c(util.sick = 0.8, util.sicker = 0.5, cost.sick = 3000, cost.sicker = 7000,
          cost.int = 1000, coef_noint = log(0.2), HR_int = 0.8)
  low <- c(0.6, 0.3, 1000, 5000, 800, log(0.1), 0.5)
  high <- c(0.9, 0.7, 5000, 9000, 2000, log(0.4), 0.9)
  cost <- "cost.sick + if (strategy == \"int\") cost.int else 0"
  pex_model(
    type = "des",
    name = "One-way ranges and scenarios in a simulation",
    description = paste(
      "Seven parameters with base values, PSA distributions (the first four vary),",
      "one-way ranges and two scenarios, used by five patients who are sick for two",
      "years. Only the utility while sick and the costs while sick and of the",
      "intervention change the results. We took this example from the WARDEN package's",
      "article \"Selecting inputs\", with thanks to its authors; PExEasy reproduces its",
      "base case, one-way runs and scenarios exactly."),
    settings = pex_settings(discount_costs = 0.03, discount_effects = 0.03,
                            comparator = "noint", patients = 5L),
    strategies = data.frame(name = c("int", "noint"),
                            description = c("Intervention", "No intervention")),
    parameters = data.frame(
      name = names(pv),
      description = c("Utility while sick", "Utility while sicker", "Cost per year while sick",
                      "Cost per year while sicker", "Cost per year of the intervention",
                      "Log of the rate of becoming sicker",
                      "Hazard ratio of becoming sicker with the intervention"),
      value = unname(pv),
      dist = c("normal", "beta", "gamma", "gamma", "fixed", "fixed", "fixed"),
      se = c(0.16, 0.1, 600, 1400, NA, NA, NA),
      dsa_low = low, dsa_high = high),
    items = data.frame(name = c("q_default", "c_default"),
                       description = c("Utility", "Cost per year"), level = "patient_strategy",
                       expression = c("util.sick", cost)),
    events = data.frame(name = c("a1", "b1"), description = c("Start", "End, after two years")),
    reactions = data.frame(
      event = c("", "", "b1", "b1", "b1"),
      action = c("schedule", "schedule", "set", "set", "end"),
      target = c("a1", "b1", "q_default", "c_default", ""),
      expression = c("0", "2", "0", "0", "")),
    outcomes = data.frame(variable = c("q_default", "c_default"), kind = c("qaly", "cost"),
                          description = c("QALYs", "Costs")),
    scenarios = data.frame(scenario = rep(c("scenario_1", "scenario_2"), each = 7L),
                           input = rep(names(pv), 2L), value = c(low, high))
  )
}

# WARDEN's article "Example for a Resource Constrained Sick-Sicker-Dead
# model" (example_ssd_constrained) as its code writes it (D90): the patients
# of a strategy share 650 beds, asked for on becoming sicker and given back
# at death; a patient who finds no free bed joins the queue and dies sooner
# (the time to death is multiplied by 0.8), and the next patient in the
# queue becomes sicker again when a bed is freed. A shared counter counts
# the patients who became sick. The article's item had_to_queue is named
# queued, as had_to_queue() is a function; the values its reactions set
# without an input (acquired) or that its run inputs hold (beds_free,
# value_accum) are items of each patient in each strategy, which reactions
# can set; its times to death are a patient item that the start schedules.
# The parameters have the article's one-way ranges, PSA distributions and
# scenarios.
.pex_example_beds_sim <- function() {
  pv <- c(util.sick = 0.8, util.sicker = 0.5, cost.sick = 3000, cost.sicker = 7000,
          cost.int = 1000, coef_noint = log(0.2), HR_int = 0.8)
  low <- c(0.6, 0.3, 1000, 5000, 800, log(0.1), 0.5)
  high <- c(0.9, 0.7, 5000, 9000, 2000, log(0.4), 0.9)
  cost_sick <- "cost.sick + if (strategy == \"int\") cost.int else 0"
  cost_sicker <- "cost.sicker + if (strategy == \"int\") cost.int else 0"
  bed_state <- c("n_free(beds)", "utilization(beds)", "n_using(beds)")
  bed_items <- c("beds_free", "beds_util", "beds_n_using")
  pex_model(
    type = "des",
    name = "Shared beds: patients wait for a resource",
    description = paste(
      "A Sick-Sicker-Dead model whose patients share a resource: the patients of a",
      "strategy share 650 beds. A patient asks for a bed on becoming sicker and gives it",
      "back at death; a patient who finds no free bed joins the queue and dies sooner, and",
      "takes a bed when one is freed. The intervention lowers the hazard of becoming",
      "sicker and costs 1,000 a year. We took this example from the WARDEN package's",
      "article \"Example for a Resource Constrained Sick-Sicker-Dead model\", with thanks",
      "to its authors; PExEasy reproduces its results exactly."),
    settings = pex_settings(discount_costs = 0.035, discount_effects = 0.035,
                            comparator = "noint", patients = 1000L, constrained = TRUE),
    strategies = data.frame(name = c("int", "noint"),
                            description = c("Intervention", "No intervention")),
    parameters = data.frame(
      name = names(pv),
      description = c("Utility while sick", "Utility while sicker", "Cost per year while sick",
                      "Cost per year while sicker", "Cost per year of the intervention",
                      "Log of the rate of becoming sicker",
                      "Hazard ratio of becoming sicker with the intervention"),
      value = unname(pv),
      dist = c("normal", "beta", "gamma", "gamma", "gamma", "normal", "lognormal"),
      se = c(0.16, 0.1, 600, 1400, 200, abs(log(0.2)) / 5, abs(log(0.8)) / 5),
      dsa_low = low, dsa_high = high),
    resources = data.frame(
      name = c("beds", "shared_accumulator"),
      description = c("Beds of each strategy", "Patients who became sick"),
      kind = c("units", "shared"), expression = c("650", "0")),
    items = data.frame(
      name = c("random_seed_sicker_i", "time_death", "fl.sick", "q_default", "c_default",
               "queued", "time_in_queue", bed_items, "value_accum", "acquired"),
      description = c("Seed of each patient's time to becoming sicker", "Time to death",
                      "Sick (1) or sicker (0)", "Utility", "Cost per year",
                      "Queued for a bed (1) or not (0)", "Time spent in the queue",
                      "Free beds", "Share of beds in use", "Beds in use",
                      "Patients who became sick, so far", "Got a bed when asking"),
      level = c("run", "patient", rep("patient_strategy", 10L)),
      expression = c("sample.int(100000, patients, replace = FALSE)",
                     "max(0.0000001, rnorm(n = 1, mean = 12, sd = 3))", "1", "util.sick",
                     cost_sick, "0", "NA", "n_free(beds)", "0", "0",
                     "shared_value(shared_accumulator)", "FALSE"),
      output = c(rep(FALSE, 5L), TRUE, TRUE, TRUE, rep(FALSE, 4L))),
    events = data.frame(name = c("sick", "sicker", "death"),
                        description = c("Start, sick", "Becomes sicker", "Death")),
    reactions = data.frame(
      event = c("", "", "", rep("sick", 4L), rep("sicker", 9L), rep("death", 8L)),
      action = c(rep("schedule", 3L), rep("set", 4L), rep("set", 4L), "change_time",
                 rep("set", 5L), "release", rep("set", 5L), "end"),
      target = c("sick", "sicker", "death", "value_accum", bed_items, "acquired", bed_items,
                 "death", "queued", "q_default", "c_default", "fl.sick", "time_in_queue",
                 "beds", bed_items, "q_default", "c_default", ""),
      expression = c(
        "0",
        paste("draw_tte(1, dist = \"exp\", coef1 = coef_noint, beta_tx = ifelse(strategy ==",
              "\"int\", HR_int, 1), seed = random_seed_sicker_i[patient])"),
        "time_death",
        "shared_add(shared_accumulator, 1)", bed_state,
        "seize(beds)", bed_state, "max(time, get_event(\"death\") * 0.8)",
        "had_to_queue(beds)", "util.sicker", cost_sicker, "0",
        "queue_time(beds)", "sicker", bed_state, "0", "0", ""),
      condition = c(rep("", 11L), "!acquired", rep("", 12L))),
    outcomes = data.frame(variable = c("q_default", "c_default"), kind = c("qaly", "cost"),
                          description = c("QALYs", "Costs")),
    scenarios = data.frame(scenario = rep(c("scenario_1", "scenario_2"), each = 7L),
                           input = rep(names(pv), 2L), value = c(low, high))
  )
}

# WARDEN's article "Example for a Sick-Sicker-Dead model with random streams"
# (example_ssd_stream) as its code writes it: each patient's times come from
# two random streams, and a luck adjustment moves the time of death of some
# patients who become sicker. The parameters have the one-way ranges, PSA
# distributions (standard errors a tenth of the value) and scenarios of the
# article's sensitivity analysis.
.pex_example_ssd_streams_sim <- function() {
  pv <- c(util.sick = 0.8, util.sicker = 0.5, cost.sick = 3000, cost.sicker = 7000,
          cost.int = 1000, coef_noint = log(0.2), HR_int = 0.8)
  low <- c(0.6, 0.3, 1000, 5000, 800, log(0.1), 0.5)
  high <- c(0.9, 0.7, 5000, 9000, 2000, log(0.4), 0.9)
  cost <- "cost.sick + if (strategy == \"int\") cost.int else 0"
  luck <- "(common_luck + ifelse(strategy == \"noint\", 0.1, 0)) > 0.7"
  pex_model(
    type = "des",
    name = "Sick-Sicker-Dead with random number streams",
    description = paste(
      "A Sick-Sicker-Dead model with random number streams: each patient draws the time",
      "to becoming sicker and the time to death from streams of random numbers of their",
      "own. When a patient becomes sicker, a luck adjustment moves the time of death of",
      "some patients (more often without the intervention) to a curve with a shorter",
      "life, keeping their luck. We took this example from the WARDEN package's article",
      "\"Example for a Sick-Sicker-Dead model with random streams\", with thanks to its",
      "authors; PExEasy reproduces its results exactly."),
    settings = pex_settings(discount_costs = 0.035, discount_effects = 0.035,
                            comparator = "noint", patients = 1000L),
    strategies = data.frame(name = c("int", "noint"),
                            description = c("Intervention", "No intervention")),
    parameters = data.frame(
      name = names(pv),
      description = c("Utility while sick", "Utility while sicker", "Cost per year while sick",
                      "Cost per year while sicker", "Cost per year of the intervention",
                      "Log of the rate of becoming sicker",
                      "Hazard ratio of becoming sicker with the intervention"),
      value = unname(pv),
      dist = c("normal", "beta", "gamma", "gamma", "gamma", "normal", "lognormal"),
      se = c(0.08, 0.05, 300, 700, 100, abs(log(0.2) / 10), abs(log(0.8) / 10)),
      dsa_low = low, dsa_high = high),
    items = data.frame(
      name = c("rnd_stream_a", "rnd_stream_b", "common_luck", "fl.sick", "q_default",
               "c_default"),
      description = c("Random numbers of the time to becoming sicker",
                      "Random numbers of the time to death",
                      "Chance of a luck adjustment", "Sick (1) or sicker (0)", "Utility",
                      "Cost per year"),
      level = c(rep("patient", 5L), "patient_strategy"),
      expression = c("random_stream(100)", "random_stream(100)", "runif(1)", "1",
                     "util.sick", cost)),
    events = data.frame(name = c("sick", "sicker", "death"),
                        description = c("Start, sick", "Becomes sicker", "Death")),
    reactions = data.frame(
      event = c("", "", "", rep("sicker", 5L), rep("death", 3L)),
      action = c("schedule", "schedule", "schedule", "set", "set", "set", "set_random_n",
                 "change_time", "set", "set", "end"),
      target = c("sick", "sicker", "death", "q_default", "c_default", "fl.sick",
                 "rnd_stream_b", "death", "q_default", "c_default", ""),
      expression = c(
        "0",
        paste("qexp(draw_n(rnd_stream_a), exp(coef_noint + ifelse(strategy == \"int\",",
              "log(HR_int), 0)))"),
        "max(0.0000001, qnorm(draw_n(rnd_stream_b), mean = 12, sd = 3))",
        "util.sicker", "cost.sicker + if (strategy == \"int\") cost.int else 0", "0",
        paste("luck_adj(prevsurv = 1 - pnorm(q = time, 12, 3), cursurv = 1 - pnorm(q = time,",
              "8, 2), luck = random_n(rnd_stream_b), condq = FALSE)"),
        "max(time, qnorm(random_n(rnd_stream_b), mean = 8, sd = 2))", "0", "0", ""),
      condition = c(rep("", 6L), luck, luck, "", "", "")),
    outcomes = data.frame(variable = c("q_default", "c_default"), kind = c("qaly", "cost"),
                          description = c("QALYs", "Costs")),
    scenarios = data.frame(scenario = rep(c("scenario_1", "scenario_2"), each = 7L),
                           input = rep(names(pv), 2L), value = c(low, high))
  )
}

# WARDEN's article "Example in Early Breast Cancer" (example_eBC) as its code
# writes it. Its other_inp os.early and os.mbc are items that start at Inf,
# the value WARDEN gives one never assigned, and n_ae, assigned in reactions
# before any use, starts at 0. The event 2ndline_mbc is second_line_mbc, as
# a name starts with a letter. The utility's last else if has no else in
# the article; here the last case is the else, the same with flags of 0 or 1.
# With `uncertainty`, WARDEN's article "Structural and Parametric
# Uncertainty" (example_uncertainty): the same model, whose values are run
# items that a PSA draws in the article's order (utilities, costs, then the
# coefficients of the times to events), so that they use the same random
# numbers; the article draws coef16_psa but uses none of it.
.pex_example_ebc_sim <- function(uncertainty = FALSE) {
  util <- c(util.idfs.ontx = 0.75, util.idfs.offtx = 0.8, util.remission = 0.9,
            util.recurrence = 0.7, util.mbc.progression.mbc = 0.6, util.mbc.pps = 0.5)
  cost <- c(cost.idfs.tx = 40000, cost.recurrence = 5000, cost.mbc.tx = 3000,
            cost.tx.beva = 10000, cost.idfs.txnoint = 30000, cost.idfs = 10000,
            cost.mbc.progression.mbc = 20000, cost.mbc.pps = 30000, cost.2ndline = 20000,
            cost.ae = 1000)
  # The log-normal times' first coefficient (meanlog) for each time, their
  # second (log sdlog) and the factor that divides the times without the
  # intervention (beta_tx).
  coef1 <- if (uncertainty) {
    c(idfs = "coef11_psa", os = "coef12_psa", os_mbc = "coef13_psa", progression = "coef14_psa",
      early = "coef15_psa")
  } else {
    c(idfs = "2", os = "3", os_mbc = "0.8", progression = "0.5", early = "2.3")
  }
  coef2 <- if (uncertainty) "coef2_psa" else "log(0.2)"
  hr <- if (uncertainty) "hr_psa" else "1.2"
  tte <- function(time, noint = FALSE) {
    paste0("draw_tte(1, \"lnorm\", coef1 = ", coef1[[time]], ", coef2 = ", coef2,
           if (noint) paste0(", beta_tx = ", hr), ")")
  }
  q <- paste("if (fl.idfs == 1) util.idfs.ontx * fl.idfs.ontx + (1 - fl.idfs.ontx) *",
             "(1 - fl.idfs.ontx) else if (fl.idfs == 0 & fl.mbcs == 0) util.remission *",
             "fl.remission + fl.recurrence * util.recurrence else util.mbc.progression.mbc *",
             "fl.mbcs.progression.mbc + (1 - fl.mbcs.progression.mbc) * util.mbc.pps")
  c_mbc <- paste("cost.mbc.tx * fl.mbcs.ontx + cost.mbc.progression.mbc *",
                 "fl.mbcs.progression.mbc + cost.mbc.pps * (1 - fl.mbcs.progression.mbc) +",
                 "cost.2ndline * fl.mbcs_2ndline")
  c_idfs <- paste("if (strategy == \"noint\") cost.idfs.txnoint * fl.idfs.ontx + cost.idfs",
                  "else (cost.idfs.tx) * fl.idfs.ontx + cost.tx.beva * fl.tx.beva + cost.idfs")
  c_rec <- "cost.recurrence * fl.recurrence"
  n_ae <- "qpois(draw_n(rnd_stream_ae), lambda = 0.25 * (time - previous_time))"
  remission <- "fl.remission == 1"
  late <- "fl.remission == 1 && min(os.early, nat.os.s) > recurrence"
  early <- "fl.remission == 0"
  # One row of the reactions: event, strategy, action, target, formula,
  # condition.
  row <- function(event, strategy, action, target, expression = "", condition = "") {
    data.frame(event = event, strategy = strategy, action = action, target = target,
               expression = expression, condition = condition)
  }
  set_qc <- function(event, c_formula) {
    rbind(row(event, "", "set", "q_default", q), row(event, "", "set", "c_default", c_formula))
  }
  flags <- function(event, names, values) row(event, "", "set", names, values)
  ae_count <- function(event) {
    rbind(row(event, "", "set", "n_ae", n_ae),
          row(event, "", "schedule", "ae", "time + 0.0001", "n_ae > 0"),
          row(event, "", "set", "n_ae", "n_ae - 1", "n_ae > 0"))
  }
  start <- rbind(
    row("", "", "schedule", "start", "0"),
    row("", "int", "schedule", "idfs", tte("idfs")),
    row("", "noint", "schedule", "idfs", tte("idfs", TRUE)),
    row("", "int", "schedule", "ttot.early", paste0("min(", tte("idfs"), ", idfs)")),
    row("", "noint", "schedule", "ttot.early", paste0("min(", tte("idfs", TRUE), ", idfs)")),
    row("", "int", "schedule", "ttot.beva", tte("idfs")),
    row("", "int", "set", "os.early", tte("os")),
    row("", "noint", "set", "os.early", tte("os", TRUE)),
    row("", "", "schedule", "recurrence", paste("idfs +", tte("idfs")), remission),
    row("", "", "schedule", "remission", "idfs", remission),
    row("", "", "set", "os.mbc", paste(tte("os_mbc"), "+ idfs + recurrence"), late),
    row("", "", "schedule", "progression.mbc", paste(tte("progression"), "+ idfs + recurrence"),
        late),
    row("", "", "schedule", "ttot", paste(tte("progression"), "+ idfs + recurrence"), late),
    row("", "", "schedule", "start.early.mbc", tte("early"), early),
    row("", "", "schedule", "idfs", "ifelse(start.early.mbc < idfs, start.early.mbc, idfs)",
        early),
    row("", "", "schedule", "ttot.early",
        "min(ifelse(start.early.mbc < idfs, start.early.mbc, idfs), ttot.early)", early),
    row("", "", "set", "os.mbc", paste(tte("os_mbc"), "+ start.early.mbc"), early),
    row("", "", "schedule", "progression.mbc", paste(tte("progression"), "+ start.early.mbc"),
        early),
    row("", "", "schedule", "ttot", paste(tte("progression"), "+ start.early.mbc"), early),
    row("", "", "schedule", "os", "min(os.mbc, os.early, nat.os.s)"))
  reactions <- rbind(
    start,
    set_qc("ttot", c_mbc), flags("ttot", "fl.mbcs.ontx", "0"),
    set_qc("ttot.beva", c_mbc), flags("ttot.beva", "fl.tx.beva", "0"),
    set_qc("progression.mbc", c_mbc),
    flags("progression.mbc", c("fl.mbcs.progression.mbc", "fl.mbcs_2ndline"), c("0", "1")),
    row("progression.mbc", "", "schedule", "second_line_mbc",
        "time + qexp(draw_n(rnd_stream_mbc), 0.08) / 12"),
    set_qc("idfs", c_idfs), flags("idfs", "fl.idfs", "0"),
    set_qc("ttot.early", c_idfs), flags("ttot.early", c("fl.idfs.ontx", "fl.tx.beva"), "0"),
    ae_count("ttot.early"),
    set_qc("remission", c_rec), flags("remission", "fl.remission", "1"),
    set_qc("recurrence", c_rec),
    flags("recurrence", c("fl.recurrence", "fl.remission", "fl.mbcs", "fl.mbcs.progression.mbc"),
          c("1", "0", "1", "1")),
    set_qc("start.early.mbc", c_rec),
    flags("start.early.mbc", c("fl.mbcs", "fl.mbcs.progression.mbc"), "1"),
    set_qc("second_line_mbc", c_mbc), flags("second_line_mbc", "fl.mbcs_2ndline", "0"),
    ae_count("second_line_mbc"),
    row("ae", "", "schedule", "ae", "time", "n_ae > 0"),
    row("ae", "", "set", "n_ae", "n_ae - 1", "n_ae > 0"),
    set_qc("ae", c_mbc), flags("ae", "c_ae", "cost.ae"),
    row("ae", "", "change_time", "os", "max(get_event(\"os\") - 0.125, time + 0.0001)"),
    set_qc("os", c_mbc),
    flags("os", c("fl.tx.beva", "fl.mbcs.ontx", "fl.idfs", "fl.mbcs"), "0"),
    row("os", "", "end", ""))
  values <- data.frame(
    name = c(names(util), names(cost)),
    description = c(
      "Utility, disease-free on treatment", "Utility, disease-free off treatment",
      "Utility in remission", "Utility after a recurrence",
      "Utility, metastatic before progression", "Utility, metastatic after progression",
      "Cost per year of treatment, disease-free", "Cost per year after a recurrence",
      "Cost per year of treatment, metastatic", "Cost per year of the added treatment",
      "Cost per year of treatment without the intervention",
      "Cost per year, disease-free", "Cost per year, metastatic before progression",
      "Cost per year, metastatic after progression", "Cost per year, second line",
      "Cost of an adverse event"),
    value = unname(c(util, cost)))
  items <- data.frame(
    name = c("sex_pt", "nat.os.s", "fl.remission", "fl.idfs.ontx", "fl.idfs", "fl.mbcs.ontx",
               "fl.mbcs.progression.mbc", "fl.tx.beva", "fl.mbcs", "fl.mbcs_2ndline",
             "fl.recurrence", "q_default", "c_default", "c_ae", "rnd_stream_ae",
             "rnd_stream_mbc", "os.early", "os.mbc", "n_ae"),
    description = c("Sex", "Time to death from other causes, from age 50",
                    "In remission (1) or with an early metastasis (0)",
                    "On treatment, disease-free", "Disease-free",
                    "On treatment, metastatic", "Metastatic before progression",
                    "On the added treatment", "Metastatic", "On the second line",
                    "After a recurrence", "Utility", "Cost per year",
                    "Cost of an adverse event, once",
                    "Random numbers of the adverse events",
                    "Random numbers of the second line",
                    "Time to death, early disease", "Time to death, metastatic disease",
                    "Adverse events still to happen"),
    level = rep(c("patient", "patient_strategy"), c(3L, 16L)),
    expression = c(
      "ifelse(rbinom(1, 1, p = 0.01), \"male\", \"female\")",
      paste("rcond_gompertz(1, shape = if (sex_pt == \"male\") 0.102 else 0.115,",
            "rate = if (sex_pt == \"male\") 0.000016 else 0.0000041, lower_bound = 50)"),
      "rbinom(1, 1, 0.8)", "1", "1", "1", "1", "1", "0", "0", "0", q, c_idfs, "0",
      "random_stream(100)", "random_stream(100)", "Inf", "Inf", "0"),
    output = c(FALSE, TRUE, rep(FALSE, 14L), TRUE, TRUE, FALSE))
  if (uncertainty) {
    numbers <- function(x) paste0("c(", paste(x, collapse = ", "), ")")
    # The article's meanlog of each time, drawn from a normal in a PSA.
    meanlog <- c(coef11_psa = "2, 0.1", coef12_psa = "3, 0.1", coef13_psa = "0.8, 0.05",
                 coef14_psa = "0.5, 0.05", coef15_psa = "2.3, 0.1")
    draws <- data.frame(
      name = c("util_mean", "util_values", "cost_mean", "cost_values", values$name,
               names(meanlog), "coef16_psa", "coef2_psa", "hr_psa"),
      description = c(
        "Means of the six utilities below", paste(
          "The run's utilities: their means, or drawn together in a PSA (multivariate",
          "normal, standard error 0.02)"),
        "Means of the ten costs below", paste(
          "The run's costs: their means, or drawn in a PSA (gamma, standard error a fifth",
          "of the mean)"),
        values$description,
        "Meanlog of the disease-free time, of the treatment and of the time to a recurrence",
        "Meanlog of the time to death, early disease",
        "Meanlog of the time to death, metastatic disease",
        "Meanlog of the times to progression and to the end of treatment, metastatic",
        "Meanlog of the time to an early metastasis",
        "Log of the rate of the second line, drawn but not used (as in the article)",
        "Log sdlog of every time", "Factor that divides the times without the intervention"),
      level = "run",
      expression = c(
        numbers(util), "if (psa) mvrnorm(1, util_mean, diag(rep(0.02, 6)^2)) else util_mean",
        numbers(cost), "if (psa) rgamma_mse(1, cost_mean, cost_mean / 5) else cost_mean",
        paste0("util_values[", seq_along(util), "]"),
        paste0("cost_values[", seq_along(cost), "]"),
        paste0("ifelse(psa, rnorm(1, ", meanlog, "), ", sub(",.*", "", meanlog), ")"),
        "ifelse(psa, log(rnorm(1, 0.08, 0.005)), log(0.08))",
        "ifelse(psa, log(rnorm(1, 0.2, 0.01)), log(0.2))",
        "ifelse(psa, exp(rnorm(1, log(1.2), 0.05)), 1.2)"),
      output = FALSE)
    items <- rbind(draws, items)
  }
  pex_model(
    type = "des",
    name = if (uncertainty) {
      "Early breast cancer: repeated runs and PSA"
    } else {
      "Early breast cancer"
    },
    description = if (uncertainty) {
      paste(
        "The early breast cancer simulation of the example ebc_sim, oddities included,",
        "whose utilities, costs and coefficients of the times to events are items that draw",
        "their own values in a PSA: the six utilities together from a multivariate normal",
        "(standard error 0.02), the ten costs from gammas (standard error a fifth of the",
        "mean) and the coefficients from normals. Repeated runs of the base case show the",
        "Monte Carlo error of 50 to 1,000 patients, which the source calls structural",
        "uncertainty; its PSA has 20 samples. We took this example from the WARDEN",
        "package's article \"Structural and Parametric Uncertainty\", with thanks to its",
        "authors; PExEasy reproduces its runs, PSA, acceptability curves and EVPI exactly.")
    } else {
      paste(
        "Early breast cancer: patients start disease-free on treatment and go into",
        "remission, followed by a possible recurrence, or have an early metastasis;",
        "metastatic disease progresses to a second line of treatment, and each adverse",
        "event brings death forward by 1.5 months. We took this example from the WARDEN",
        "package's article \"Example in Early Breast Cancer\", with thanks to its authors;",
        "PExEasy reproduces its results exactly. As in the article's code, values are",
        "computed from flags before the flags change, the utility off treatment evaluates",
        "to 1, and the times after a recurrence count the disease-free time twice.")
    },
    settings = pex_settings(discount_costs = 0.03, discount_effects = 0.03,
                            comparator = "noint", patients = if (uncertainty) 1000L else 2000L),
    analysis_settings = if (uncertainty) {
      pex_analysis_settings(psa_samples = 20, wtp_max = 150000)
    } else {
      pex_analysis_settings()
    },
    strategies = data.frame(name = c("int", "noint"),
                            description = c("Intervention", "No intervention")),
    parameters = if (!uncertainty) {
      cbind(values, dist = rep(c("normal", "gamma"), c(length(util), length(cost))),
            se = unname(c(rep(0.02, length(util)), cost / 5)))
    },
    items = items,
    events = data.frame(
      name = c("start", "ttot", "ttot.beva", "progression.mbc", "os", "idfs", "ttot.early",
               "remission", "recurrence", "start.early.mbc", "ae", "second_line_mbc"),
      description = c("Start", "End of treatment, metastatic", "End of the added treatment",
                      "Progression, metastatic", "Death", "End of the disease-free time",
                      "End of treatment, disease-free", "Remission", "Recurrence",
                      "Early metastasis", "Adverse event", "Start of the second line")),
    reactions = reactions,
    outcomes = data.frame(variable = c("q_default", "c_default", "c_ae"),
                          kind = c("qaly", "cost", "cost"),
                          accrual = c("ongoing", "ongoing", "instant"),
                          description = c("QALYs", "Costs per year", "Costs of adverse events"))
  )
}

# WARDEN's article "How to Avoid Using Cycles to Speed Up Model"
# (example_avoiding_cycles) as its code writes it: the model with a yearly
# event (`cycles = TRUE`, the event `cycle` named `annual`, a reserved name)
# or the one without it. The article gives each strategy its own `bs_rate`;
# here that is the item `arm_rate`, and its function of time `bs_rate_f()`
# is written out where it is used. Items its reactions assign first start at
# 0.
.pex_example_cycles_sim <- function(cycles) {
  age_utility <- function(t) paste0("u_bs * u_age[min(100, floor(", t, " + bs_age))]")
  row <- function(event, action, target, expression = "", condition = "") {
    data.frame(event = event, strategy = "", action = action, target = target,
               expression = expression, condition = condition)
  }
  if (cycles) {
    working <- c("cost_trt_ins", "arm_rate", "new_rate", "old_rate", "prev_surv", "cur_surv",
                 "ttdeath", "q_default", "cost_trt")
    working_desc <- c("Yearly cost of treatment", "Rate of death of the strategy",
                      "Rate of death this year", "Rate of death last year",
                      "Survival at the start of last year", "Survival now",
                      "Time to death", "Utility", "Cost of treatment, at each event")
    working_expr <- c("ifelse(strategy == \"int\", 1000, 500)",
                      "bs_rate - ifelse(strategy == \"int\", trt_eff, 0)", rep("0", 7L))
    events <- c("start", "annual", "death")
    reactions <- rbind(
      row("", "schedule", "start", "0"),
      row("", "schedule", "annual", "1"),
      row("", "schedule", "death", "qcond_exp(luck, rate = arm_rate)"),
      row("start", "set", "new_rate", "arm_rate"),
      row("start", "set", "q_default", age_utility("time")),
      row("start", "set", "cost_trt", "cost_trt_ins"),
      row("annual", "schedule", "annual", "time + 1"),
      row("annual", "set", "q_default", age_utility("time")),
      row("annual", "set", "cost_trt", "cost_trt_ins", "time < 5"),
      row("annual", "set", "old_rate", "new_rate"),
      row("annual", "set", "new_rate", "arm_rate + time_cov * floor(time)"),
      row("annual", "set", "prev_surv", "1 - pexp(time - 1, old_rate)"),
      row("annual", "set", "cur_surv", "1 - pexp(time, old_rate)"),
      row("annual", "set", "luck",
          "luck_adj(prevsurv = prev_surv, cursurv = cur_surv, luck = luck, condq = TRUE)"),
      row("annual", "set", "ttdeath", "qcond_exp(luck, rate = new_rate) + time"),
      row("annual", "change_time", "death", "max(time, ttdeath)"),
      row("death", "end", ""))
    accrual <- "instant"
    cycle_items <- NULL
  } else {
    working <- c("cost_trt", "arm_rate", "new_rate", "adj_factor", "q_default")
    working_desc <- c("Yearly cost of treatment, for 5 years", "Rate of death of the strategy",
                      "Rate of death at the start",
                      "Utility weight by age, averaged with the discounting's weights",
                      "Utility")
    working_expr <- c("ifelse(strategy == \"int\", 1000, 500)",
                      "bs_rate - ifelse(strategy == \"int\", trt_eff, 0)", rep("0", 3L))
    events <- c("start", "death")
    reactions <- rbind(
      row("", "schedule", "start", "0"),
      row("", "schedule", "death",
          "qtimecov(luck, arm_rate + time_cov * floor(at), dist = \"exp\", dt = 1)"),
      row("start", "set", "new_rate", "arm_rate"),
      row("start", "set", "adj_factor",
          paste("adj_val(time, next_event_time(), 1, u_age[min(100, floor(at + bs_age))],",
                "discount_effects)")),
      row("start", "set", "q_default", "u_bs * adj_factor"),
      row("death", "end", ""))
    accrual <- "cycle"
    cycle_items <- data.frame(
      name = paste0("cost_trt", .pex_cycle_endings),
      description = c("Cycle of the treatment cost, years", "First cycle at",
                      "Number of cycles"),
      level = "run", expression = c("1", "0", "5"), output = FALSE)
  }
  pex_model(
    type = "des",
    name = if (cycles) "Rates that change over time: with yearly cycles" else
      "Rates that change over time: without cycles",
    description = paste(
      "Rates and values that change over time: the risk of death grows each year with a",
      "covariate of the patient, the utility falls with age and the treatment costs a",
      "yearly amount for five years. We took this example from the WARDEN package's",
      "article \"How to Avoid Using Cycles to Speed Up Model\", with thanks to its",
      "authors; PExEasy reproduces the results of both versions exactly.",
      if (cycles) {
        paste("This version has a yearly event that updates the risk of death (a luck",
              "adjustment), the utility and the cost.")
      } else {
        paste("This version has no yearly event: the time to death comes from qtimecov(),",
              "the utility from adj_val(), weighted by the discounting, and the cost is",
              "counted per cycle.")
      }),
    settings = pex_settings(discount_costs = 0.03, discount_effects = 0.03,
                            comparator = "noint", patients = 5000L),
    strategies = data.frame(name = c("int", "noint"),
                            description = c("Intervention", "No intervention")),
    parameters = data.frame(
      name = c("u_bs", "bs_rate", "trt_eff"),
      description = c("Utility before the adjustment by age", "Rate of death per year",
                      "Reduction of the rate of death with the intervention"),
      value = c(0.8, 0.07, 0.02)),
    items = rbind(data.frame(
      name = "u_age", description = "Utility weight by age, from 1 to 0.5", level = "run",
      expression = "1 - seq(from = 0, to = 0.5, by = 0.005)", output = FALSE),
      cycle_items, data.frame(
      name = c("bs_age", "time_cov", "luck", working),
      description = c("Age at the start", "Yearly growth of the rate of death",
                      "Patient's luck", working_desc),
      level = c("patient", "patient", "patient", rep("patient_strategy", length(working))),
      expression = c("rnorm(1, 40, 5)", "runif(1) / 500", "runif(1)", working_expr),
      output = c(FALSE, TRUE, TRUE, rep(FALSE, length(working))))),
    events = data.frame(name = events),
    reactions = reactions,
    outcomes = data.frame(variable = c("q_default", "cost_trt"), kind = c("qaly", "cost"),
                          accrual = c("ongoing", accrual),
                          description = c("QALYs", "Treatment costs"))
  )
}

# WARDEN's article on a model of individual patient data (example_ipd), as
# its code writes it: the coefficients of the article's Weibull fits with
# flexsurv (log scale, shape on the log scale as flexsurv's res.t, the
# effect of arm B on the log scale) and the trial's 500 patients, with a sex
# and age drawn once with a fixed seed (the article draws them unseeded).
# The session's random numbers are left as they were.
.pex_example_ipd_sim <- function() {
  had_seed <- exists(".Random.seed", envir = globalenv(), inherits = FALSE)
  old_seed <- if (had_seed) get(".Random.seed", envir = globalenv(), inherits = FALSE)
  on.exit({
    if (had_seed) {
      assign(".Random.seed", old_seed, envir = globalenv())
    } else if (exists(".Random.seed", envir = globalenv(), inherits = FALSE)) {
      rm(".Random.seed", envir = globalenv())
    }
  })
  set.seed(20240101L, kind = "Mersenne-Twister", normal.kind = "Inversion",
           sample.kind = "Rejection")
  n <- 500L
  sex <- stats::rbinom(n, 1, 0.5)
  age <- round(stats::rnorm(n, 60, 8), 1)
  c_formula <- paste(
    "ifelse(fl.prog == 0, cost.dm.PFS, cost.dm.PPS) + if (strategy == \"int\")",
    "(cost.drug.int + cost.admin.SC * 12 + cost.ae.int) * fl.ontx else",
    "cost.drug.ref + cost.ae.ref")
  q_formula <- "ifelse(fl.prog == 0, util.PFS, util.PPS)"
  row <- function(event, action, target, expression = "", strategy = "", condition = "") {
    data.frame(event = event, strategy = strategy, action = action, target = target,
               expression = expression, condition = condition)
  }
  values <- function(event) {
    rbind(row(event, "set", "q_default", q_formula), row(event, "set", "c_default", c_formula))
  }
  seed <- function(first) paste0("seed = as.numeric(paste0(", first, ", patient, run))")
  reactions <- rbind(
    row("", "schedule", "Start", "0"),
    row("", "schedule", "Progression", paste0(
      "draw_tte(1, \"weibull\", coef1 = TTP.shape, coef2 = TTP.scale + ",
      "ifelse(strategy == \"int\", TTP.coef.int, 0), ", seed(1), ")")),
    row("", "schedule", "TxDisc", "Inf"),
    row("", "schedule", "Death", paste0(
      "min(draw_tte(1, \"weibull\", coef1 = OS.shape, coef2 = OS.scale + ",
      "ifelse(strategy == \"int\", OS.coef.int, 0), ", seed(42), "), nat.death)")),
    row("", "schedule", "PAE",
        "draw_tte(1, \"exp\", coef1 = -log(1 - ifelse(strategy == \"int\", 0.05, 0.15)))"),
    row("Start", "set", "fl.int", "ifelse(strategy == \"int\", 1, 0)"),
    values("Start"),
    row("Start", "set", "c_default_inst", "cost.admin.oral"),
    values("TxDisc"),
    row("TxDisc", "set", "fl.ontx", "0"),
    values("Progression"),
    row("Progression", "set", "pfs.time", "time"),
    row("Progression", "set", "fl.prog", "1"),
    row("Progression", "change_time", "TxDisc", "time", strategy = "int"),
    values("Death"),
    row("Death", "end", ""),
    row("PAE", "set", "fl.PAE", "1"),
    values("PAE")[1L, ],
    row("PAE", "set", "q_default_inst", "disutil.PAE"),
    values("PAE")[2L, ],
    row("PAE", "change_time", "Progression", paste0(
      "max(draw_tte(1, \"weibull\", coef1 = TTP.shape, coef2 = TTP.scale + ",
      "TTP.coef.int * fl.int, beta_tx = 1.2, ", seed(1), "), time)"),
      condition = "fl.prog == 0"))
  rownames(reactions) <- NULL
  pex_model(
    type = "des",
    name = "Patients drawn from trial data",
    description = paste(
      "A model that simulates the patients of a trial, taken from the WARDEN package's",
      "article \"Example with IPD trial data\", with thanks to its authors: each patient's",
      "sex and age come from the patient data, the times to progression and death from",
      "Weibull curves fitted to the trial with flexsurv, and an adverse event redraws",
      "the time to progression. The times are drawn with seeds made from the patient and the",
      "run, so a redrawn time to progression is the same patient's. The trial's 500",
      "patients have a sex and age drawn once with a fixed seed (the article draws them",
      "without one). As in the article's code, values are computed from flags before the",
      "flags change, the rate of adverse events is exp(-log(1 - p)), about 1.05 or 1.18",
      "a year, rather than the probability p of 0.05 or 0.15 that its comment describes,",
      "and the factor of 1.2 on the scale of the redrawn time to progression makes it",
      "longer, so the adverse event delays progression rather than bringing it forward."),
    settings = pex_settings(discount_costs = 0.03, discount_effects = 0.03,
                            comparator = "ref", patients = n),
    strategies = data.frame(name = c("int", "ref"),
                            description = c("Intervention (arm B)", "Reference (arm A)")),
    parameters = data.frame(
      name = c("OS.scale", "OS.shape", "OS.coef.int", "TTP.scale", "TTP.shape",
               "TTP.coef.int", "util.PFS", "util.PPS", "disutil.PAE", "cost.drug.int",
               "cost.drug.ref", "cost.admin.SC", "cost.admin.oral", "cost.dm.PFS",
               "cost.dm.PPS", "cost.ae.int", "cost.ae.ref"),
      description = c(
        "Overall survival: log scale of the Weibull curve (flexsurv)",
        "Overall survival: log shape of the Weibull curve (flexsurv)",
        "Overall survival: effect of the intervention on the log scale",
        "Time to progression: log scale of the Weibull curve (flexsurv)",
        "Time to progression: log shape of the Weibull curve (flexsurv)",
        "Time to progression: effect of the intervention on the log scale",
        "Utility before progression", "Utility after progression",
        "Utility lost at an adverse event", "Yearly drug cost of the intervention",
        "Yearly drug cost of the reference", "Cost of a subcutaneous administration",
        "Cost of oral administration, at the start", "Yearly cost before progression",
        "Yearly cost after progression", "Yearly cost of adverse events, intervention",
        "Yearly cost of adverse events, reference"),
      value = c(1.1481176232097361, 0.12629279044966113, 0.30662035616347083,
                -0.53358395013208437, 0.31898465343024485, 1.0991594952629826,
                0.6, 0.4, -0.02, 85000, 29000, 150, 300, 3000, 5000, 2200, 1400)),
    items = data.frame(
      name = c("Sex", "BLAge", "nat.death", "fl.int", "fl.prog", "fl.ontx", "fl.PAE",
               "pfs.time", "q_default", "q_default_inst", "c_default", "c_default_inst"),
      description = c("Sex (1 = male, 0 = female)", "Age at the start",
                      "Time to death from other causes", "On the intervention",
                      "Progressed", "On treatment", "Had an adverse event",
                      "Time of progression", "Utility", "Utility lost at an event",
                      "Yearly cost", "Cost at an event"),
      level = c(rep("patient", 3L), rep("patient_strategy", 9L)),
      expression = c(
        "patient_value(\"SEX\")", "patient_value(\"AGE\")",
        paste("rcond_gompertz(1, shape = if (Sex == 1) 0.102 else 0.115,",
              "rate = if (Sex == 1) 0.000016 else 0.0000041, lower_bound = BLAge)"),
        "0", "0", "1", "0", "NA", q_formula, "0", c_formula, "0"),
      output = c(TRUE, TRUE, TRUE, rep(FALSE, 4L), TRUE, rep(FALSE, 4L))),
    events = data.frame(
      name = c("Start", "TxDisc", "Progression", "PAE", "Death"),
      description = c("Start of treatment", "Treatment stopped", "Progression",
                      "Progression-accelerating adverse event", "Death")),
    reactions = reactions,
    outcomes = data.frame(
      variable = c("q_default", "q_default_inst", "c_default", "c_default_inst"),
      kind = c("qaly", "qaly", "cost", "cost"),
      accrual = c("ongoing", "instant", "ongoing", "instant"),
      description = c("QALYs", "QALYs lost at events", "Costs", "Costs at events")),
    patient_data = data.frame(patient = rep(seq_len(n), 2L),
                              variable = rep(c("SEX", "AGE"), each = n),
                              value = c(sex, age))
  )
}

# WARDEN's article on the colon cancer model of Degeling et al. (2025)
# (example_colon_degeling), as its code writes it: the "one to one
# conversion" (`reworked = FALSE`), with an event for each treatment cycle
# and monitoring visit, or the reworked model, whose treatment, toxicity and
# monitoring costs are counted per cycle and whose run items draw the
# article's probabilistic case in a PSA. The article's qllogiscure() and
# thetaToProb() are written out where they are used, and the coefficients'
# names lose the characters a name cannot hold (rxLev+5FU is rx_lev5fu).
.pex_example_colon_sim <- function(reworked) {
  row <- function(event, action, target, expression = "", condition = "", strategy = "") {
    data.frame(event = event, strategy = strategy, action = action, target = target,
               expression = expression, condition = condition)
  }
  # The time to recurrence of strategy `s` from the cure model of the
  # patient's risk group: Inf for a cured patient.
  recurrence <- function(s) {
    cure <- function(risk) {
      v <- \(what) paste0("d_TTR_", what, "_", s, "_", risk)
      paste0("ifelse(random_cure1 < ", v("cure"), ", Inf, qllogis(random_cure2, shape = ",
             v("shape"), ", scale = ", v("scale"), "))")
    }
    paste("if (HighRisk == 0)", cure("low"), "else", cure("high"))
  }
  ttd <- function(s) {
    paste0("qllogis(random_adv, shape = d_TTD_shape_", s, ", scale = d_TTD_scale_", s, ")")
  }
  # The values the article's probabilistic case draws, with their base values.
  ttr_coef <- c(theta = -0.0472608287028634, shape = 0.576484788040251,
                scale = 0.324136683094238, rx_lev5fu = 0.694601105199585,
                node4 = -1.24890939590147, scale_rx_lev5fu = 0.136581185984944,
                scale_node4 = -0.560501256173105)
  ttd_coef <- c(shape = 0.395445104521237, scale = 0.00930823299238263,
                rx_lev5fu = -0.218814899889124, shape_rx_lev5fu = -0.0250598251068813)
  ttr <- data.frame(
    name = paste0("d_TTR_", rep(c("cure", "shape", "scale"), each = 4L), "_",
                  rep(c("1_low", "1_high", "2_low", "2_high"), 3L)),
    description = paste0("Time to recurrence, arm ", rep(c("one", "one", "two", "two"), 3L),
                         ", ", rep(c("low", "high"), 6L), " risk: ",
                         rep(c("cure fraction", "log-logistic shape",
                               "log-logistic scale, years"), each = 4L)),
    value = c(0.488186991523229, 0.214810267441731, 0.65641085001312, 0.353984786085761,
              rep(1.77977114896326, 4L), 1.38283630454774, 0.789492793640768,
              1.58521155099032, 0.905033438728147),
    # The article's probabilistic case: from the coefficients drawn together.
    psa = c(paste0("theta", c("", " + node4", " + rx_lev5fu", " + rx_lev5fu + node4")),
            rep("shape", 4L),
            paste0("scale", c("", " + scale_node4", " + scale_rx_lev5fu",
                              " + scale_rx_lev5fu + scale_node4"))))
  ttd_values <- data.frame(
    name = c("d_TTD_shape_1", "d_TTD_shape_2", "d_TTD_scale_1", "d_TTD_scale_2"),
    description = paste0("Time to death after a recurrence, arm ", c("one", "two"),
                         ": log-logistic ", rep(c("shape", "scale, years"), each = 2L)),
    value = c(1.485045044099, 1.44829250447263, 1.00935168932233, 0.810984232666931),
    psa = c("shape", "shape + shape_rx_lev5fu", "scale", "scale + rx_lev5fu"))
  others <- data.frame(
    name = c("u_adjuvant", "p_tox_1", "p_tox_2", "c_tox", "u_dis_tox", "u_diseasefree",
             "c_advanced", "u_advanced"),
    description = c("Utility during adjuvant treatment",
                    "Probability of a toxicity in a treatment cycle, arm one",
                    "Probability of a toxicity in a treatment cycle, arm two",
                    "Cost of a toxicity", "Utility lost with a toxicity",
                    "Utility while free of recurrence", "Cost of advanced disease",
                    "Utility with advanced disease"),
    value = c(0.7, 0.2, 0.4, 2000, 0.1, 0.8, 40000, 0.6),
    psa = c("rlnorm(1, -0.35738872, 0.03778296)", "rbeta(1, 0.1 * 500, (1 - 0.1) * 500)",
            "rbeta(1, 0.2 * 500, (1 - 0.2) * 500)", "rgamma(1, 10000, 5)",
            "rlnorm(1, -2.30756026, 0.09975135)", "rlnorm(1, -0.2237682, 0.0353443)",
            "rgamma(1, 200000, 5)", "rlnorm(1, -0.51165826, 0.04080783)"))
  fixed <- data.frame(
    name = c("p_highrisk", "d_BS_shape", "d_BS_rate", "c_adjuvant_cycle_1",
             "c_adjuvant_cycle_2", "t_adjuvant_cycle", "n_max_adjuvant_cycles", "c_monitor",
             "t_monitor_cycle", "n_max_monitor_cycles"),
    description = c("Probability of a high risk (more than 4 positive lymph nodes)",
                    "Death from other causes: Gompertz shape",
                    "Death from other causes: Gompertz rate",
                    "Cost of a treatment cycle, arm one", "Cost of a treatment cycle, arm two",
                    "Length of a treatment cycle, years (3 weeks)", "Number of treatment cycles",
                    "Cost of a monitoring visit", "Time between monitoring visits, years",
                    "Number of monitoring visits"),
    value = c(0.6, 0.100559042221505, 0.00665743407339234, 5000, 15000, 3 / 52, 10, 1000, 1,
              5))
  drawn <- rbind(ttr[1:3], ttd_values[1:3], others[1:3])
  # The article's order of the common inputs.
  order_one <- c("p_highrisk", "d_BS_shape", "d_BS_rate", ttr$name, "c_adjuvant_cycle_1",
                 "c_adjuvant_cycle_2", "u_adjuvant", "t_adjuvant_cycle",
                 "n_max_adjuvant_cycles", "p_tox_1", "p_tox_2", "c_tox", "u_dis_tox",
                 "c_monitor", "u_diseasefree", "t_monitor_cycle", "n_max_monitor_cycles",
                 ttd_values$name, "c_advanced", "u_advanced")
  parameters <- if (reworked) fixed else {
    all <- rbind(fixed, drawn)
    all[match(order_one, all$name), ]
  }
  rownames(parameters) <- NULL
  item <- function(name, description, level, expression, output = FALSE) {
    data.frame(name = name, description = description, level = level,
               expression = expression, output = output)
  }
  run_items <- NULL
  if (reworked) {
    # The article's numbers have at most 15 significant digits, which "%.15g"
    # writes back exactly.
    number <- \(x) sprintf("%.15g", x)
    draw_coef <- function(nm, what, coef, covariance) {
      item(c(paste0(nm, "_mean"), paste0(nm, "_cov"), nm),
           c(paste("Coefficients of the", what, "(flexsurv's fit)"),
             paste("Covariance matrix of the coefficients of the", what),
             paste("Coefficients of the", what, "in the run: drawn together in a PSA")),
           "run",
           c(paste0("c(", paste0(names(coef), " = ", number(coef), collapse = ", "), ")"),
             paste0("matrix(c(", paste(number(covariance), collapse = ", "), "), ",
                    nrow(covariance), ")"),
             paste0("if (psa) mvrnorm(1, ", nm, "_mean, ", nm, "_cov) else ", nm, "_mean")))
    }
    coef_value <- function(nm, formula, inverse_logit) {
      x <- paste0(nm, "[\"", strsplit(formula, " + ", fixed = TRUE)[[1L]], "\"]",
                  collapse = " + ")
      if (inverse_logit) paste0("exp(", x, ") / (1 + exp(", x, "))") else paste0("exp(", x, ")")
    }
    psa_or_value <- \(psa, value) paste0("if (psa) ", psa, " else ", number(value))
    run_items <- rbind(
      draw_coef("m_TTR", "time to recurrence (cure fraction, shape and scale)", ttr_coef,
                .pex_colon_covariance("m_ttr")),
      item(others$name[1:6], paste0(others$description[1:6], ": drawn in a PSA"), "run",
           psa_or_value(others$psa[1:6], others$value[1:6])),
      draw_coef("m_TTD", "time to death after a recurrence (shape and scale)", ttd_coef,
                .pex_colon_covariance("m_ttd")),
      item(others$name[7:8], paste0(others$description[7:8], ": drawn in a PSA"), "run",
           psa_or_value(others$psa[7:8], others$value[7:8])),
      item(ttr$name, paste0(ttr$description, ": from the drawn coefficients in a PSA"), "run",
           psa_or_value(vapply(seq_len(nrow(ttr)), function(k) {
             coef_value("m_TTR", ttr$psa[k], startsWith(ttr$name[k], "d_TTR_cure"))
           }, ""), ttr$value)),
      item(ttd_values$name, paste0(ttd_values$description,
                                   ": from the drawn coefficients in a PSA"), "run",
           psa_or_value(vapply(ttd_values$psa, \(f) coef_value("m_TTD", f, FALSE), "",
                               USE.NAMES = FALSE), ttd_values$value)))
  }
  # The article draws runif(10) for its 10 treatment cycles. The one to one
  # model draws one number for each cycle, the same numbers, so that more
  # cycles do not stop it; the reworked model counts 10 cycles whatever their
  # number.
  patient_items <- item(
    c("HighRisk", "random_adv", "random_tox", "random_cure1", "random_cure2"),
    c("High risk (1) or low risk (0)", "Random number of the time to death after a recurrence",
      if (reworked) "Random numbers of the toxicities of the 10 treatment cycles counted" else
        "Random numbers of the toxicities, one for each treatment cycle",
      "Random number that decides whether the patient is cured",
      "Random number of the time to recurrence"),
    "patient",
    c("as.integer(runif(1) < p_highrisk)", "runif(1)",
      if (reworked) "runif(10)" else "runif(n_max_adjuvant_cycles)", "runif(1)", "runif(1)"))
  per_arm <- function(what) paste0("if (strategy == \"one\") ", what, "_1 else ", what, "_2")
  if (!reworked) {
    strategy_items <- item(
      c("AdjuvantCycles", "MonitorCycles", "Toxicities", "n_tox", "q_total", "p_toxicity",
        "c_adjuvant_cycle", "cost_adj", "cost_monitor", "cost_advanced", "TTD", "final_TTD"),
      c("Treatment cycles so far", "Monitoring visits so far",
        "A toxicity in this treatment cycle (1) or not (0)", "Number of toxicities", "Utility",
        "Probability of a toxicity in a treatment cycle", "Cost of a treatment cycle",
        "Cost of a treatment cycle, with its toxicity", "Cost of a monitoring visit",
        "Cost of advanced disease", "Time to death after the recurrence",
        "Time of death after the recurrence"),
      "patient_strategy",
      c("0", "0", "0", "0", "u_adjuvant", per_arm("p_tox"), per_arm("c_adjuvant_cycle"),
        "0", "0", "0", "0", "0"),
      c(FALSE, FALSE, FALSE, TRUE, rep(FALSE, 8L)))
    events <- data.frame(
      name = c("trt_cycle", "monitor_cycle", "advanced", "death"),
      description = c("Cycle of adjuvant treatment", "Monitoring visit",
                      "Recurrence (advanced disease)", "Death"))
    reactions <- rbind(
      row("", "schedule", "trt_cycle", "0"),
      row("", "schedule", "monitor_cycle", "t_monitor_cycle"),
      row("", "schedule", "death", "rgompertz(1, shape = d_BS_shape, rate = d_BS_rate)"),
      row("", "schedule", "advanced", recurrence("1"), strategy = "one"),
      row("", "schedule", "advanced", recurrence("2"), strategy = "two"),
      row("trt_cycle", "set", "AdjuvantCycles", "AdjuvantCycles + 1"),
      row("trt_cycle", "set", "Toxicities",
          "if (random_tox[AdjuvantCycles] < p_toxicity) 1 else 0"),
      row("trt_cycle", "set", "n_tox", "n_tox + Toxicities"),
      row("trt_cycle", "set", "cost_adj", "c_adjuvant_cycle + Toxicities * c_tox"),
      row("trt_cycle", "set", "q_total", "u_adjuvant - Toxicities * u_dis_tox"),
      row("trt_cycle", "schedule", "trt_cycle", "t_adjuvant_cycle + time",
          "AdjuvantCycles < n_max_adjuvant_cycles"),
      row("trt_cycle", "change_time", "monitor_cycle", "t_adjuvant_cycle + time",
          "AdjuvantCycles >= n_max_adjuvant_cycles"),
      row("monitor_cycle", "set", "MonitorCycles", "MonitorCycles + 1"),
      row("monitor_cycle", "set", "cost_monitor", "c_monitor"),
      row("monitor_cycle", "set", "q_total", "u_diseasefree"),
      row("monitor_cycle", "schedule", "monitor_cycle", "time + t_monitor_cycle",
          "MonitorCycles < n_max_monitor_cycles"),
      row("advanced", "remove", "trt_cycle"),
      row("advanced", "remove", "monitor_cycle"),
      row("advanced", "set", "TTD", ttd("1"), strategy = "one"),
      row("advanced", "set", "TTD", ttd("2"), strategy = "two"),
      row("advanced", "set", "final_TTD", "TTD + time"),
      row("advanced", "change_time", "death", "final_TTD", "get_event(\"death\") > final_TTD"),
      row("advanced", "set", "q_total", "u_advanced"),
      row("advanced", "set", "cost_advanced", "c_advanced"),
      row("death", "end", ""))
    outcomes <- data.frame(
      variable = c("q_total", "cost_adj", "cost_monitor", "cost_advanced"),
      kind = c("qaly", "cost", "cost", "cost"), accrual = c("ongoing", rep("instant", 3L)),
      description = c("QALYs", "Costs of treatment cycles and their toxicities",
                      "Costs of monitoring visits", "Costs of advanced disease"))
  } else {
    cycles <- function(v, what, start, most) {
      item(paste0(v, .pex_cycle_endings),
           paste(what, c("cycle length, years", "first cycle at, years", "number of cycles")),
           "patient_strategy", c(if (v == "cost_monitor") "t_monitor_cycle" else
             "t_adjuvant_cycle", start, most))
    }
    strategy_items <- rbind(
      item(c("n_tox", "q_total", "p_toxicity", "cost_tox", "cost_monitor", "cost_adj"),
           c("Number of toxicities in the 10 treatment cycles", "Utility",
             "Probability of a toxicity in a treatment cycle",
             "Cost of toxicities per treatment cycle", "Cost of a monitoring cycle",
             "Cost of a treatment cycle"),
           "patient_strategy",
           c("0", "u_adjuvant", per_arm("p_tox"), "0", "0", "0"), c(TRUE, rep(FALSE, 5L))),
      cycles("cost_tox", "Toxicity costs:", "0", "n_max_adjuvant_cycles"),
      cycles("cost_adj", "Treatment costs:", "0", "n_max_adjuvant_cycles"),
      cycles("cost_monitor", "Monitoring costs:", "t_monitor_cycle", "n_max_monitor_cycles"),
      item(c("c_adjuvant_cycle", "n_cycles_tobedone", "prop_tox", "TTD", "final_TTD",
             "cost_advanced"),
           c("Cost of a treatment cycle of the strategy",
             paste("Treatment cycles counted for the toxicities: always 10, as in the",
                   "article, whose min(10, next_event()$event_time %/% t_adjuvant_cycle)",
                   "reads an element that next_event() does not have"),
             "Share of the treatment cycles with a toxicity", "Time to death after the recurrence",
             "Time of death after the recurrence", "Cost of advanced disease"),
           "patient_strategy", c(per_arm("c_adjuvant_cycle"), "0", "0", "0", "0", "0")))
    events <- data.frame(
      name = c("start", "monitoring", "advanced", "death"),
      description = c("Start of adjuvant treatment", "Start of monitoring",
                      "Recurrence (advanced disease)", "Death"))
    end_of_treatment <- "t_adjuvant_cycle * (n_max_adjuvant_cycles + 1)"
    reactions <- rbind(
      row("", "schedule", "start", "0"),
      row("", "schedule", "death", "rgompertz(1, shape = d_BS_shape, rate = d_BS_rate)"),
      row("", "schedule", "advanced", recurrence("1"), strategy = "one"),
      row("", "schedule", "advanced", recurrence("2"), strategy = "two"),
      row("", "schedule", "monitoring", paste0("if (", end_of_treatment,
                                               " > min(death, advanced)) Inf else ",
                                               end_of_treatment)),
      row("start", "set", "n_cycles_tobedone", "10"),
      row("start", "set", "n_tox", paste("ifelse(n_cycles_tobedone == 0, 0,",
                                         "sum(random_tox[1:n_cycles_tobedone] < p_toxicity))")),
      row("start", "set", "prop_tox", "n_tox / n_cycles_tobedone"),
      row("start", "set", "prop_tox", "if (is.na(prop_tox)) 0 else prop_tox"),
      row("start", "set", "cost_tox", "prop_tox * c_tox"),
      row("start", "set", "cost_adj", "c_adjuvant_cycle"),
      row("start", "set", "q_total", "u_adjuvant - prop_tox * u_dis_tox"),
      row("monitoring", "set", c("cost_adj", "cost_tox", "cost_monitor",
                                 "cost_monitor_cycle_starttime", "q_total"),
          c("0", "0", "c_monitor", "time", "u_diseasefree")),
      row("advanced", "set", c("cost_adj", "cost_tox", "cost_monitor"), "0"),
      row("advanced", "set", "TTD", ttd("1"), strategy = "one"),
      row("advanced", "set", "TTD", ttd("2"), strategy = "two"),
      row("advanced", "set", "final_TTD", "TTD + time"),
      row("advanced", "change_time", "death", "final_TTD", "get_event(\"death\") > final_TTD"),
      row("advanced", "set", "cost_advanced", "c_advanced"),
      row("advanced", "set", "q_total", "u_advanced"),
      row("death", "end", ""))
    outcomes <- data.frame(
      variable = c("q_total", "cost_advanced", "cost_tox", "cost_adj", "cost_monitor"),
      kind = c("qaly", rep("cost", 4L)), accrual = c("ongoing", "instant", rep("cycle", 3L)),
      description = c("QALYs", "Costs of advanced disease", "Costs of toxicities",
                      "Costs of treatment cycles", "Costs of monitoring"))
  }
  pex_model(
    type = "des",
    name = if (reworked) {
      "Colon cancer (Degeling et al. 2025): costs per cycle and PSA"
    } else {
      "Colon cancer (Degeling et al. 2025)"
    },
    description = if (reworked) {
      paste(
        "The colon cancer model of the example colon_sim, reworked as in the article it comes",
        "from (below):",
        "the treatment, toxicity and monitoring costs are counted per cycle (10 cycles of 3",
        "weeks from the start, 5 yearly cycles from the start of monitoring), and the toxicity",
        "cost and disutility follow the share of the 10 cycles with a toxicity. Its run items",
        "draw the article's probabilistic case in a PSA: the coefficients of the two survival",
        "models from multivariate normals with the fits' covariance matrices, the utilities",
        "from log-normals, the probabilities of a toxicity from betas and two costs from",
        "gammas. As in the article's code, the number of treatment cycles counted is always",
        "10, and the PSA's probabilities of a toxicity have means of 0.1 and 0.2, half the base",
        "values; the article runs its PSA with 1,000 patients and 5 samples. The model is",
        "Degeling et al.'s (2025); we took this version from the WARDEN package's article",
        "that rebuilds it, with thanks to its authors.")
    } else {
      paste(
        "The colon cancer model of Degeling et al. (2025), written with simmer: after",
        "surgery, up to 10 cycles of adjuvant treatment of 3 weeks, each with",
        "a chance of a toxicity that adds a cost and lowers the utility for that cycle, then up",
        "to 5 yearly monitoring visits. A recurrence, from a log-logistic cure model of the arm",
        "and the risk group, stops treatment and monitoring and can bring death forward. This",
        "is the article's one to one conversion, with an event for each cycle and visit; each",
        "patient's random numbers are the same in both arms. We took it from the WARDEN",
        "package's article that rebuilds the model, with thanks to its authors; PExEasy",
        "reproduces the article's results exactly.")
    },
    settings = pex_settings(discount_costs = 0.04, discount_effects = 0.015,
                            comparator = "one", patients = 5000L),
    analysis_settings = if (reworked) pex_analysis_settings(psa_samples = 5) else
      pex_analysis_settings(),
    strategies = data.frame(name = c("one", "two"),
                            description = c("Arm one of the article (the fits' reference)",
                                            "Arm two of the article (rxLev+5FU in the fits)")),
    parameters = parameters,
    items = rbind(run_items, patient_items, strategy_items),
    events = events,
    reactions = reactions,
    outcomes = outcomes
  )
}

# The covariance matrices of the coefficients of WARDEN's colon cancer article
# (flexsurv's fits): "m_ttr" for the time to recurrence, "m_ttd" for the time
# to death after a recurrence, in the order of the coefficients above.
.pex_colon_covariance <- function(which) {
  if (which == "m_ttr") {
    return(matrix(c(
      0.0196583147504792, 0.00156218752250396, -0.00257474768797604, -0.016302156542927,
      -0.0100195566305646, 0.00134971798565362, 0.00170701620954217, 0.00156218752250396,
      0.00365083117648361, -0.00128500487043069, -0.000244113496363589, 2.02965101911069e-05,
      -0.000143663350415706, 0.000680998903126475, -0.00257474768797604, -0.00128500487043069,
      0.0092867442776243, 0.00151695259640943, 0.00133526552969664, -0.00625680296067579,
      -0.00661478811857714, -0.016302156542927, -0.000244113496363589, 0.00151695259640943,
      0.0338463064763289, -0.0025154671522777, -0.00322763710020272, -9.12647224737586e-05,
      -0.0100195566305646, 2.02965101911069e-05, 0.00133526552969664, -0.0025154671522777,
      0.0454732545912484, 0.00012107663391756, -0.00307943086438432, 0.00134971798565362,
      -0.000143663350415706, -0.00625680296067579, -0.00322763710020272, 0.00012107663391756,
      0.0148872736561986, 0.000478467611046574, 0.00170701620954217, 0.000680998903126475,
      -0.00661478811857714, -9.12647224737586e-05, -0.00307943086438432, 0.000478467611046574,
      0.0149353581264385), 7L))
  }
  matrix(c(
    0.00464605840970939, -0.000117142438483793, 0.000117142438483891, -0.00464605840970939,
    -0.000117142438483793, 0.00796369089713632, -0.00796369089713637, 0.000117142438483782,
    0.000117142438483891, -0.00796369089713637, 0.0198528324519912, 0.000147891836828856,
    -0.00464605840970939, 0.000117142438483782, 0.000147891836828856, 0.0112399289334457), 4L)
}

# WARDEN's article on the Scottish cardiovascular disease (CVD) model of Lin
# and Briggs (2026) (example_ScotCVD_LinBriggs), as its code writes it: the
# coefficients of its workbook (data/CVDparameters.xlsx in WARDEN's sources),
# with the article's calibration written in the formulas, and its restricted
# cubic splines of time (nl_RCS and the article's functions rcs_cost_f() and
# disu_sec_vec()) as matrices of their segments' coefficients, whose rows
# findInterval() picks inside adj_val(). Left out: the article's PSA (only
# its base values are used), its items `status` and `coef_c2`, which it never
# uses, and its second value of `status_2`, which nothing reads.
.pex_example_scotcvd_sim <- function() {
  num <- function(x) sprintf("%.15g", x)
  vec <- function(x) paste0("c(", paste(num(x), collapse = ", "), ")")
  mat <- function(x) paste0("matrix(c(", paste(num(x), collapse = ", "), "), ", nrow(x), ")")
  sexes <- c(m = "Men's", f = "Women's")
  # The workbook, by sex. First events (columns: nonfatal coronary heart
  # disease (CHD), nonfatal cerebrovascular disease (CBVD), CVD death and
  # non-CVD death; rows: age, SIMD, diabetes, family history, cigarettes per
  # day, systolic blood pressure, total and HDL cholesterol, constant and the
  # Gompertz shape).
  first <- list(
    m = matrix(c(
      0.044742, 0.00399, 0.653359, 0.408217, 0.017607, 0.007829, 0.255312, -0.760256, -9.53868,
      0.056994, 0.065784, 0.009411, 1.16814, -0.020986, 0.023883, 0.011723, 0.082813, -0.124689,
      -12.5053, 0.090781, 0.09289, 0.006496, 0.863361, 0.164557, 0.031373, 0.015237, 0.119761,
      -0.142656, -14.1282, 0.079236, 0.093736, 0.009401, 0.335162, -0.014703, 0.030549, -0.001413,
      -0.051293, 0.383977, -11.2172, 0.080958
    ), 10L),
    f = matrix(c(
      0.057795, 0.008739, 0.725301, 0.516025, 0.020681, 0.006176, 0.188186, -0.746083, -10.5161,
      0.082805, 0.079798, 0.013088, 1.10054, 0.355871, 0.026831, 0.013759, -0.051146, -0.346173,
      -13.0099, 0.095782, 0.101529, 0.004272, 1.14408, 0.239017, 0.047972, 0.01752, 0.056701,
      -0.173661, -15.4235, 0.098986, 0.090707, 0.007325, -0.037059, -0.017616, 0.038126, 0.002758,
      -0.07641, -0.045429, -11.2565, 0.088635
    ), 10L))
  # Death after a nonfatal CHD or CBVD event (columns; rows: age, SIMD,
  # family history, constant and the Gompertz shape).
  post <- list(
    m = matrix(c(
      0.0772945, 0.0131197, -0.0354109, -8.597251, 0.0380706, 0.0674115, 0.008953, 0.0611215,
      -7.447388, 0.0235963
    ), 5L),
    f = matrix(c(
      0.074116, 0.0073312, -0.2847609, -8.359882, 0.040757, 0.0704732, 0.0001858, 0.1808279,
      -7.667851, 0.0362838
    ), 5L))
  # Costs (columns: before a first CHD event, before a CBVD event, after a
  # CHD event, after a CBVD event, before a CVD death and before a non-CVD
  # death; rows: time, the spline of time, age, SIMD, family history and
  # constant).
  cost <- list(
    m = matrix(c(
      18.627406, 115.0468, 22.693796, 5.2320951, 93.835955, -1120.6956, 5.5068126, 156.61397,
      17.32356, 6.5976234, -161.86878, -832.7672, -552.64119, 654.93561, 84.629444, 14.198271,
      239.79585, -1024.1191, -679.96711, 787.70715, 112.58168, 6.7996035, -102.17473, -1835.7659,
      26.116219, 114.64262, 27.693136, 3.8250675, 67.394143, -1345.1637, 42.113903, 237.23667,
      24.739604, 4.7231943, 116.93254, -1029.3893
    ), 6L),
    f = matrix(c(
      -7.3, 172.2, 0.5, 10.6, 337.8, -214.2, 14.2, 121.8, 26.3, 8.4, 22.7, -1462, -584.6, 745.4,
      90.7, 13.6, -227.9, -1321, -542.3, 595.6, 97.1, 7.7, -93.9, -1251, 23.9, 144.7, 33.7, 5.5,
      105.5, -1727, 59, 202.6, 16, 11.9, 47.7, -832
    ), 6L))
  # Secondary events after a first CHD (odd rows) or CBVD (even rows) event:
  # CHD, CBVD, heart failure, peripheral arterial disease (PAD) and other
  # heart disease (columns: time, the spline of time, age at the first event,
  # SIMD, family history and constant of a probit model).
  second <- list(
    m = matrix(c(
      -0.01928032, -0.06896297, -0.10121101, -0.03523927, -0.15234665, -0.12892097, -0.04916153,
      0.01974419, -0.05955556, -0.0702725, 0.07121139, 0.06267396, 0.09812906, 0.046435, 0.1604879,
      0.15918962, 0.03377859, -0.10779994, 0.05005847, 0.07740001, 0.01036036, -0.00336661,
      0.00092959, 0.01009622, 0.01362383, 0.03939649, -0.00081472, 0.00143626, 0.00543584,
      0.00401464, 0.0028496, -0.0023064, 0.00331921, 0.00300028, 0.00199, -0.0100198, 0.00182022,
      0.00722266, 0.00330901, 0.00222534, 0.10600277, 0.14388551, -0.01146211, 0.01851453,
      0.04431488, 0.35328144, -0.1362426, 0.02449751, 0.17390395, 0.05288455, -2.012422, -1.505564,
      -2.08513, -2.109103, -2.626415, -4.696649, -2.137007, -2.744199, -2.186771, -1.923382
    ), 10L),
    f = matrix(c(
      -0.00061147, 0.20200927, -0.20246241, -0.04295445, -0.31336599, -0.53918103, -0.21311319,
      0.03323371, -0.1048957, -0.13495518, 0.10014915, -0.22786565, 0.07530524, 0.10490433,
      0.35067831, 0.6511144, 0.28751846, -0.21160069, 0.05621586, 0.09522689, 0.01891882,
      -0.00070906, 0.0193417, 0.04316034, 0.03958846, -0.00590291, 0.04475639, -0.0314409,
      0.02759997, 0.01381237, 0.00287538, 0.00906864, 0.01278973, 0.00202461, 0.00989296,
      0.00212588, 0.00396874, 8.204e-05, 0.00217964, -0.00175809, 0.11246264, 0.16456469,
      -0.01972367, -0.07230394, -0.08957042, 0.10234901, -0.36714253, -0.89908341, -0.32366313,
      0.65435277, -3.900909, -5.143716, -5.485114, -5.181857, -5.994555, -3.170096, -7.263003,
      -2.861787, -4.674373, -4.169328
    ), 10L))
  # Utility lost to each secondary event, the same for men and women.
  utility_lost <- c(0.0403, 0.0938, 0.0336, 0.0199, 0.0336)
  # The article's splines (knots, then the coefficients of the constant, t,
  # t^2 and t^3 between the first two knots and between the last two, then
  # of the constant and t after the last knot), as matrices with a row per
  # segment: 0 before the first knot. The utility's spline is also 0 after
  # the last knot (row 1 again).
  spline <- function(knots, a1, a2, a3) {
    list(knots = vec(knots), coef = mat(rbind(0, a1, a2, c(a3, 0, 0))))
  }
  a1_post <- c(-0.00826453999999968, 0.0247935047619046, -0.0247934285714285, 0.00826446666666666)
  a2_post <- c(1.61511016623365, -0.949231624530986, 0.170011662337658, -0.00472254343434329)
  a3_post <- c(-6.54546038181818, 1.09090950909091)
  splines <- list(
    pre_m = spline(c(2, 7, 17),
                   c(-0.0355554000000008, 0.0533331869047627, -0.0266666285714288,
                     0.00444444166666668),
                   c(2.25111027435915, -0.926666325718771, 0.113333293706297, -0.002222220901321),
                   c(-8.66666405454546, 0.999999754545455)),
    pre_f = spline(c(2, 8, 17),
                   c(-0.0355553999999988, 0.0533331869047611, -0.0266666285714284,
                     0.00444444166666666),
                   c(3.75704726107239, -1.3688915683761, 0.151111334498837, -0.00296296891996898),
                   c(-10.8, 1.2)),
    postCHD_m = spline(c(1, 6, 14),
                       c(-0.00591723333333363, 0.0177515847883601, -0.0177515103174604,
                         0.00591716203703705),
                       c(2.07101078181822, -1.02071181916788, 0.155325643795095,
                         -0.00369823198653204),
                       c(-8.07693209999999, 1.15384662727273)),
    postCHD_f = spline(c(1, 5, 12), a1_post, a2_post, a3_post),
    postCBVD_m = spline(c(1, 5, 12), a1_post, a2_post, a3_post),
    postCBVD_f = spline(c(1, 5, 12), a1_post, a2_post, a3_post))
  first_events <- c("first_event_nonfatal_CHD", "first_event_nonfatal_CBVD",
                    "first_event_CVD_death", "first_event_nonCVD_death")
  first_desc <- c("a nonfatal CHD event", "a nonfatal CBVD event", "a CVD death",
                  "a non-CVD death")
  # The article's calibration: the constants times multi_m or multi_f; no
  # effect of the cholesterol on men's non-CVD deaths (TC and HDL), nor of TC
  # on women's nonfatal CBVD events and non-CVD deaths.
  first_formula <- function(sex, k) {
    x <- num(first[[sex]][, k])
    x[9L] <- paste0(x[9L], " * multi_", sex)
    zero <- if (sex == "m" && k == 4L) 7:8 else if (sex == "f" && k %in% c(2L, 4L)) 7L
    x[zero] <- "0"
    paste0("c(", paste(x, collapse = ", "), ")")
  }
  item <- function(name, level, expression, description) {
    data.frame(name = name, description = description, level = level, expression = expression,
               output = FALSE)
  }
  covariates <- paste("age, SIMD, diabetes, family history, cigarettes per day, systolic blood",
                      "pressure, total and HDL cholesterol, constant (calibrated), Gompertz shape")
  run_items <- rbind(
    item(c("age_v", "SIMD_v", "Diabetes_v", "FH_v", "CPD_v", "SBP_v", "TC_v", "HDL_v", "sex_v"),
         "run",
         c("rnorm(patients, age_mean, age_sd)",
           "rbeta_mse(patients, simd_mean / 100, simd_sd / 100)",
           "rbinom(patients, 1, p_diabetes)", "rbinom(patients, 1, p_fh)",
           "rgamma_mse(patients, cpd_mean, cpd_sd)", "rnorm(patients, sbp_mean, sbp_sd)",
           "rnorm(patients, tc_mean, tc_sd)", "rnorm(patients, hdl_mean, hdl_sd)",
           "rbinom(patients, 1, p_male)"),
         paste("Each patient's",
               c("age at the start", "SIMD, as a share (0 to 1)", "diabetes (1 = yes)",
                 "family history of CVD (1 = yes)", "cigarettes per day",
                 "systolic blood pressure, mmHg", "total cholesterol, mmol/L",
                 "HDL cholesterol, mmol/L", "sex (1 = man)"))),
    do.call(rbind, lapply(names(sexes), function(sex) {
      item(paste0(first_events, "_", sex), "run",
           vapply(1:4, \(k) first_formula(sex, k), ""),
           paste0(sexes[[sex]], " coefficients of the time to ", first_desc, ": ", covariates))
    })),
    do.call(rbind, lapply(names(sexes), function(sex) {
      item(paste0(c("post_CHD_", "post_CBVD_"), sex), "run",
           c(vec(post[[sex]][, 1]), vec(post[[sex]][, 2])),
           paste0(sexes[[sex]], " coefficients of the time to death after a nonfatal ",
                  c("CHD", "CBVD"), " event: age, SIMD, family history, constant, Gompertz shape"))
    })),
    item(c("coef_c1_m", "coef_c1_f"), "run", c(mat(cost$m), mat(cost$f)),
         paste(sexes, "coefficients of the yearly cost (rows: time, spline of time, age, SIMD,",
               "family history, constant; columns: before a first CHD, CBVD, after a CHD, CBVD,",
               "before a CVD death, a non-CVD death)")),
    item(c("second_event_coef_m", "second_event_coef_f"), "run",
         c(mat(second$m), mat(second$f)),
         paste(sexes, "coefficients of the chance of each secondary event (CHD, CBVD, heart",
               "failure, PAD, other heart disease; odd rows after a first CHD, even rows after",
               "a CBVD; columns: time, spline of time, age, SIMD, family history, constant)")),
    item(c("coef_u_m", "coef_u_f"), "run", vec(utility_lost),
         paste(sexes, "utility lost to each secondary event (CHD, CBVD, heart failure, PAD,",
               "other heart disease)")),
    item(c("u_norms_m", "u_norms_f", "u_norms_age_max"), "run",
         c("c(0.831, 0.823, 0.820, 0.806, 0.801, 0.788, 0.774)",
           "c(0.809, 0.811, 0.802, 0.785, 0.787, 0.777, 0.721)",
           "c(25, 35, 45, 55, 65, 75, Inf)"),
         c("Men's utility by age group (under 25, 25 to 34, ..., 75 and over)",
           "Women's utility by age group", "Upper ages of the age groups")),
    do.call(rbind, lapply(names(splines), function(nm) {
      when <- c(pre = "before the first event (costs)",
                postCHD = "after a nonfatal CHD event (costs and utility)",
                postCBVD = "after a nonfatal CBVD event (costs and utility)")[[sub("_.$", "", nm)]]
      sex <- sexes[[sub("^.*_", "", nm)]]
      item(paste0(c("knots_", "rcs_"), nm), "run",
           c(splines[[nm]]$knots, splines[[nm]]$coef),
           paste0(sex, " spline of the time ", when, ": ",
                  c("knots", paste("coefficients of 1, t, t^2 and t^3 in each segment (rows:",
                                   "before the first knot, between knots, after the last)"))))
    })),
    item(c("odd_seq", "even_seq"), "run", c("seq(1, 10, 2)", "seq(2, 10, 2)"),
         paste("Rows of the secondary events after a first", c("CHD", "CBVD"), "event")))
  of_sex <- function(nm) paste0("if (sex == 1) ", nm, "_m else ", nm, "_f")
  patient_items <- item(
    c("sex", "bs_age", "age", "SIMD", "Diabetes", "FH", "CPD", "SBP", "u_norms", "v_du",
      "second_event_du_coef", "coef_c1", "coef_c1_pre", "coef_c1_post", "post_CHD",
      "post_CBVD", "knots_pre", "rcs_pre", "rnd_v_1", "rnd_v_2"), "patient",
    c("sex_v[patient]", "age_v[patient]", "bs_age", "SIMD_v[patient] * 100",
      "Diabetes_v[patient]", "FH_v[patient]", "CPD_v[patient]", "SBP_v[patient]",
      of_sex("u_norms"), "c(if (sex == 1) coef_u_m else coef_u_f, 0)",
      of_sex("second_event_coef"), of_sex("coef_c1"), "coef_c1[1:6, c(1, 2, 5, 6)]",
      "coef_c1[1:6, c(3, 4)]", of_sex("post_CHD"), of_sex("post_CBVD"), of_sex("knots_pre"),
      of_sex("rcs_pre"), "runif(4)", "runif(2)"),
    c("Sex (1 = man)", "Age at the start", "Age, updated at the first event",
      "SIMD (0 to 100)", "Diabetes (1 = yes)", "Family history of CVD (1 = yes)",
      "Cigarettes per day", "Systolic blood pressure", "Utility by age group",
      "Utility lost to each secondary event, then 0 (for the time horizon)",
      "Coefficients of the secondary events", "Coefficients of the yearly cost",
      "Coefficients of the cost before the first event, by first event",
      "Coefficients of the cost after a nonfatal CHD or CBVD event",
      "Coefficients of the time to death after a nonfatal CHD event",
      "Coefficients of the time to death after a nonfatal CBVD event",
      "Knots of the spline of the cost before the first event",
      "Coefficients of the spline of the cost before the first event",
      "Random numbers of the times to the four first events",
      "Random numbers of the times to death after a nonfatal CHD or CBVD event"))
  time_to <- function(k) {
    ev <- first_events[k]
    paste0("qgompertz(rnd_v_1[", k, "], rate = exp(lp_", ev, "), shape = ", ev,
           "[10], lower.tail = FALSE)")
  }
  post_of_sex <- function(nm) {
    paste0("if (status_1 == 1) (", of_sex(paste0(nm, "CHD")), ") else if (status_1 == 2) (",
           of_sex(paste0(nm, "CBVD")), ") else NA")
  }
  working <- c("linpred_cost", "coef_cost_1", "coef_cost_2", "cost_2", "cost", "adj_factor",
               "q_total", "m_pat_ch_2", "lp_post_CHD", "lp_post_CBVD", "t_postSurv_CHD",
               "t_postSurv_CBVD", "t_second", "v_second_times", "status_2", "tte_second",
               "lp_disusecond")
  strategy_items <- rbind(
    item(c("treatment", "TC", "HDL", "m_pat_ch"), "patient_strategy",
         c("as.numeric(strategy == \"int\")",
           "TC_v[patient] - (TC_v[patient] - HDL_v[patient]) * treatment * ldleffect",
           "HDL_v[patient] * hdleffect ^ treatment",
           "matrix(c(age, SIMD, Diabetes, FH, CPD, SBP, TC, HDL, 1), ncol = 9)"),
         c("Treated (1) or not (0)", "Total cholesterol", "HDL cholesterol",
           "Covariates of the first events, with 1 for the constant")),
    item(c(rbind(first_events, paste0("lp_", first_events))), "patient_strategy",
         c(rbind(vapply(first_events, of_sex, ""),
                 paste0("m_pat_ch %*% ", first_events, "[1:9] * f1"))),
         c(rbind(paste("Coefficients of the time to", first_desc),
                 paste("Linear predictor of the time to", first_desc, "(calibrated)")))),
    item(paste0("t_firstE_", sub("first_event_", "", first_events)), "patient_strategy",
         vapply(1:4, time_to, ""), paste("Time to", first_desc, "(Gompertz)")),
    item(c("v_first_times", "status_1", "tte_first", "seq_ch", "b5", "b6", "knots_post",
           "rcs_post"), "patient_strategy",
         c(paste("c(t_firstE_nonfatal_CHD, t_firstE_nonfatal_CBVD, t_firstE_CVD_death,",
                 "t_firstE_nonCVD_death, time_horizon)"),
           "which.min(v_first_times)", "v_first_times[status_1]",
           "if (status_1 == 1) odd_seq else if (status_1 == 2) even_seq else NA",
           "second_event_du_coef[seq_ch, 1]", "second_event_du_coef[seq_ch, 2]",
           post_of_sex("knots_post"), post_of_sex("rcs_post")),
         c("Times to the four first events and to the time horizon",
           paste("First event: 1 nonfatal CHD, 2 nonfatal CBVD, 3 CVD death, 4 non-CVD death,",
                 "5 the time horizon"),
           "Time to the first event", "Rows of the patient's secondary events",
           "Coefficients of time of the secondary events",
           "Coefficients of the spline of time of the secondary events",
           "Knots of the spline of the time after a nonfatal first event",
           "Coefficients of the spline of the time after a nonfatal first event")),
    item(working, "patient_strategy", "0",
         c("Cost from the covariates", "Cost coefficient of time",
           "Cost coefficient of the spline of time",
           "Cost from time, averaged by month with the discounting's weights", "Yearly cost",
           paste("Utility by age (less the chances of secondary events after a first event),",
                 "averaged by month with the discounting's weights"), "Utility",
           "Covariates after the first event, with 1 for the constant",
           paste("Linear predictor of the time to death after a nonfatal", c("CHD", "CBVD"),
                 "event"),
           paste("Time to death after a nonfatal", c("CHD", "CBVD"), "event (Gompertz)"),
           "Time to death after the first event", "Times to death and to the time horizon",
           "Second event: 1 death, 2 the time horizon", "Time to the second event",
           "Linear predictors of the patient's secondary events")))
  # Formulas of the time since the last event, `at - time`. A spline's value
  # in Horner's form, as rcs_cost_f() computes it.
  segment <- function(k, which, utility = FALSE) {
    s <- paste0("findInterval(at - time, knots_", which, ") + 1")
    if (utility) s <- paste0("c(1, 2, 3, 1)[", s, "]")
    paste0("rcs_", which, "[", s, ", ", k, "]")
  }
  spline_cost <- function(which) {
    paste0(segment(1, which), " + (at - time) * (", segment(2, which), " + (at - time) * (",
           segment(3, which), " + (at - time) * ", segment(4, which), "))")
  }
  cost_by_month <- function(which) {
    paste0("adj_val(time, next_event_time(), 1/12, (at - time) * coef_cost_1 + coef_cost_2 * (",
           spline_cost(which), "), discount_costs, vectorized = TRUE)")
  }
  spline_utility <- paste0(segment(4, "post", TRUE), " * (at - time)^3 + ",
                           segment(3, "post", TRUE), " * (at - time)^2 + ",
                           segment(2, "post", TRUE), " * (at - time) + ",
                           segment(1, "post", TRUE))
  utility_by_age <- "u_norms[findInterval(at + bs_age, u_norms_age_max) + 1]"
  row <- function(event, action, target, expression = "", condition = "") {
    data.frame(event = event, strategy = "", action = action, target = target,
               expression = expression, condition = condition)
  }
  alive <- "status_1 <= 2"
  reactions <- rbind(
    row("", "schedule", c("start", "event_1", "event_2"), c("0", "tte_first", "Inf")),
    row("start", "set",
        c("linpred_cost", "linpred_cost", "coef_cost_1", "coef_cost_2", "cost_2", "cost",
          "adj_factor", "q_total"),
        c("c(age, SIMD, FH, 1) %*% coef_c1_pre[3:6, 1:4]",
          "ifelse(status_1 > 4, 0, linpred_cost[status_1])",
          "ifelse(status_1 > 4, 0, coef_c1_pre[1, status_1])",
          "ifelse(status_1 > 4, 0, coef_c1_pre[2, status_1])",
          cost_by_month("pre"), "linpred_cost + cost_2 + cost_tx * treatment",
          paste0("adj_val(time, next_event_time(), 1/12, ", utility_by_age,
                 ", discount_effects, vectorized = TRUE)"),
          "adj_factor - disu * treatment")),
    row("event_1", "end", "", "", "status_1 > 2"),
    row("event_1", "set",
        c("age", "m_pat_ch_2", "lp_post_CHD", "lp_post_CBVD", "t_postSurv_CHD",
          "t_postSurv_CBVD", "t_second", "v_second_times", "status_2", "tte_second"),
        c("age + time", "matrix(c(age, SIMD, FH, 1), ncol = 4)",
          "m_pat_ch_2 %*% post_CHD[1:4]", "m_pat_ch_2 %*% post_CBVD[1:4]",
          paste("qgompertz(rnd_v_2[1], rate = exp(lp_post_CHD), shape = post_CHD[5],",
                "lower.tail = FALSE)"),
          paste("qgompertz(rnd_v_2[2], rate = exp(lp_post_CBVD), shape = post_CBVD[5],",
                "lower.tail = FALSE)"),
          "ifelse(status_1 == 1, t_postSurv_CHD, t_postSurv_CBVD)",
          "c(t_second, time_horizon - time)", "which.min(v_second_times)",
          "v_second_times[status_2]"), alive),
    row("event_1", "change_time", "event_2", "tte_second + time", alive),
    row("event_1", "set",
        c("linpred_cost", "linpred_cost", "coef_cost_1", "coef_cost_2", "cost_2", "cost",
          "lp_disusecond", "lp_disusecond", "adj_factor", "q_total"),
        c("c(age, SIMD, FH, 1) %*% coef_c1_post[3:6, 1:2]",
          "ifelse(status_1 > 4, 0, linpred_cost[status_1])",
          "ifelse(status_1 > 4, 0, coef_c1_post[1, status_1])",
          "ifelse(status_1 > 4, 0, coef_c1_post[2, status_1])",
          cost_by_month("post"), "linpred_cost + cost_2",
          "matrix(c(age, SIMD, FH, 1), ncol = 4) %*% t(second_event_du_coef[1:10, 3:6])",
          "lp_disusecond[seq_ch]",
          paste0("adj_val(time, next_event_time(), 1/12, ", utility_by_age,
                 " - pnorm((at - time) %*% t(b5) + (", spline_utility, ") %*% t(b6) + ",
                 "matrix(lp_disusecond, length(at), length(lp_disusecond), byrow = TRUE)) %*% ",
                 "v_du[-6], discount_effects, vectorized = TRUE)"),
          "adj_factor - v_du[status_1]"), alive),
    row("event_2", "end", ""))
  pex_model(
    type = "des",
    name = "Scottish cardiovascular disease (Lin and Briggs 2026)",
    description = paste(
      "The Scottish cardiovascular disease (CVD) model of Lin and Briggs (2026):",
      "patients aged 60, half of them men, have a first event, a nonfatal coronary heart",
      "disease (CHD) or cerebrovascular disease (CBVD) event, a CVD death or a non-CVD death,",
      "whose times follow Gompertz curves of their risk factors; after a nonfatal event they",
      "die from a second Gompertz curve. The treatment lowers the LDL and raises the HDL",
      "cholesterol at a small cost and loss of utility. Costs change with the time since the",
      "last event and utilities with age and the chances of secondary events, through",
      "restricted cubic splines, which adj_val(vectorized = TRUE) averages month by month",
      "with the discounting's weights. The article's PSA, which it defines but does not run,",
      "is left out. A run of the article's 30,000 patients takes a few minutes. We took",
      "this example from the WARDEN package's article on the model, with thanks to its",
      "authors; PExEasy reproduces the article's results exactly."),
    settings = pex_settings(discount_costs = 0.035, discount_effects = 0.035,
                            comparator = "comp", patients = 30000L),
    strategies = data.frame(name = c("int", "comp"),
                            description = c("Treatment of the cholesterol", "No treatment")),
    parameters = data.frame(
      name = c("age_mean", "age_sd", "simd_mean", "simd_sd", "p_diabetes", "p_fh", "cpd_mean",
               "cpd_sd", "sbp_mean", "sbp_sd", "tc_mean", "tc_sd", "hdl_mean", "hdl_sd",
               "p_male", "ldleffect", "hdleffect", "cost_tx", "disu", "f1", "multi_m",
               "multi_f", "time_horizon"),
      description = c(
        "Mean age at the start", "Standard deviation of the age",
        "Mean Scottish Index of Multiple Deprivation (SIMD, 0 to 100)",
        "Standard deviation of the SIMD", "Share of patients with diabetes",
        "Share of patients with a family history of CVD", "Mean cigarettes per day",
        "Standard deviation of the cigarettes per day", "Mean systolic blood pressure, mmHg",
        "Standard deviation of the systolic blood pressure",
        "Mean total cholesterol (TC), mmol/L", "Standard deviation of the TC",
        "Mean HDL cholesterol, mmol/L", "Standard deviation of the HDL cholesterol",
        "Share of men",
        "Share of the LDL cholesterol (TC minus HDL) that the treatment removes",
        "Multiplier of the HDL cholesterol with the treatment",
        "Yearly cost of the treatment, until the first event",
        "Yearly utility lost with the treatment, until the first event",
        "Calibration: multiplier of the linear predictors of the first events",
        "Calibration: multiplier of the men's constants of the first events",
        "Calibration: multiplier of the women's constants of the first events",
        "Time horizon, years"),
      value = c(60, 0, 60.8, 15, 0, 0, 20, 0, 160, 0, 7, 0, 1, 0, 0.5, 0.26, 1.04, 13, 0.001,
                0.96, 0.99, 1.05, 100)),
    items = rbind(run_items, patient_items, strategy_items),
    events = data.frame(
      name = c("start", "event_1", "event_2"),
      description = c("Start",
                      paste("First event: a nonfatal CHD or CBVD event, a CVD or non-CVD",
                            "death, or the end of the time horizon"),
                      "Death after a nonfatal first event, or the end of the time horizon")),
    reactions = reactions,
    outcomes = data.frame(variable = c("cost", "q_total"), kind = c("cost", "qaly"),
                          accrual = "ongoing", description = c("Costs", "QALYs"))
  )
}

# An illustrative simulation of recurring events with made-up inputs (D131):
# each patient's exacerbations come at the patient's own rate, from a gamma
# distribution, drawn at the start with WARDEN's "poisgamma". Each patient's
# draws are the same in both strategies: the seed of the draw (draw_tte()'s
# seed is set before the rate is drawn), the time of death from other causes
# and the number of the first fatal exacerbation. They are run items, one
# value per patient from the run's stream, as patient items would take
# WARDEN's per-patient seeds (D103); the seeds come without replacement from
# 1 to R's largest integer, so each of any number of patients has its own.
# rnbinom() gives NA for a probability of 0, so then no exacerbation is
# fatal; that probability has no PSA distribution, as a scenario's value of
# 0 must fit it, and a one-way range.
.pex_example_exacerbations <- function() {
  pv <- c(rate_exac = 0.8, theta_exac = 1.5, rr_exac = 0.75, p_fatal = 0.02, mortality = 0.04,
          u_base = 0.75, qaly_exac = 0.02, c_care = 1200, c_drug = 500, c_exac = 1500,
          horizon = 10)
  new <- "strategy == \"new_treatment\""
  pex_model(
    type = "des",
    name = "Exacerbations: recurring events (illustrative)",
    description = paste(
      "An illustrative simulation with made-up inputs: over 10 years, each patient's",
      "exacerbations come at the patient's own rate, drawn from a gamma distribution, so",
      "some patients have many more than others. The new treatment lowers the rate by a",
      "quarter. Each exacerbation costs 1,500, loses 0.02 QALYs and is fatal with",
      "probability 0.02, and patients also die of other causes. Each patient's draws are",
      "the same in both strategies."),
    settings = pex_settings(discount_costs = 0.035, discount_effects = 0.035,
                            comparator = "usual_care", patients = 1000L),
    strategies = data.frame(name = c("usual_care", "new_treatment"),
                            description = c("Usual care", "New treatment")),
    parameters = data.frame(
      name = names(pv),
      description = c("Exacerbations per year with usual care (the mean of the patients' rates)",
                      paste("Shape of the gamma distribution of the patients' rates (the",
                            "smaller, the more they differ)"),
                      "Rate ratio of exacerbations with the new treatment",
                      "Probability that an exacerbation is fatal",
                      "Rate of death from other causes, per year", "Utility",
                      "QALYs lost per exacerbation", "Cost of care per year",
                      "Cost of the new treatment per year", "Cost per exacerbation",
                      "Time horizon, years"),
      value = unname(pv),
      dist = c("gamma", "gamma", "lognormal", "fixed", "fixed", "beta", "gamma", "gamma",
               "fixed", "gamma", "fixed"),
      se = c(0.08, 0.3, 0.1, NA, NA, 0.03, 0.005, 120, NA, 300, NA),
      dsa_low = c(NA, NA, NA, 0.01, rep(NA, 7L)), dsa_high = c(NA, NA, NA, 0.03, rep(NA, 7L))),
    items = data.frame(
      name = c("time_death", "fatal_exac", "seed_exac", "times", "n_exac", "q", "c_year",
               "q_exac", "c_event"),
      description = c("Each patient's time to death from other causes",
                      "Each patient's first fatal exacerbation (1 is the first)",
                      "Seed of each patient's exacerbations",
                      "Times of the patient's exacerbations", "Exacerbations so far", "Utility",
                      "Cost per year", "QALYs lost at an exacerbation",
                      "Cost of an exacerbation"),
      level = c("run", "run", "run", rep("patient_strategy", 6L)),
      expression = c(
        "rexp(patients, mortality)",
        paste("if (p_fatal > 0) rnbinom(patients, size = 1, prob = p_fatal) + 1 else",
              "rep(Inf, patients)"),
        "sample.int(2147483647, patients)",
        paste0("unlist(draw_tte(1, \"poisgamma\", coef1 = rate_exac * (if (", new,
               ") rr_exac else 1), coef2 = theta_exac, obs_time = horizon, ",
               "seed = seed_exac[patient]))"),
        "0", "u_base", paste0("c_care + (if (", new, ") c_drug else 0)"), "0", "0"),
      output = c(rep(FALSE, 4L), TRUE, rep(FALSE, 4L))),
    events = data.frame(name = c("start", "exacerbation", "death", "horizon_end"),
                        description = c("Start", "Exacerbation", "Death",
                                        "End of the time horizon")),
    reactions = data.frame(
      event = c(rep("", 4L), rep("exacerbation", 5L), "death", "horizon_end"),
      action = c(rep("schedule", 4L), rep("set", 3L), "schedule", "schedule", "end", "end"),
      target = c("start", "exacerbation", "death", "horizon_end", "n_exac", "c_event",
                 "q_exac", "death", "exacerbation", "", ""),
      expression = c("0", "c(times, Inf)[1]", "time_death[patient]", "horizon", "n_exac + 1",
                     "c_exac", "-qaly_exac", "time", "c(times, Inf)[n_exac + 1]", "", ""),
      condition = c(rep("", 7L), "n_exac == fatal_exac[patient]", "", "", "")),
    outcomes = data.frame(variable = c("q", "c_year", "q_exac", "c_event"),
                          kind = c("qaly", "cost", "qaly", "cost"),
                          accrual = c("ongoing", "ongoing", "instant", "instant"),
                          description = c("QALYs", "Costs of care and treatment",
                                          "QALYs lost at exacerbations",
                                          "Costs of exacerbations")),
    scenarios = data.frame(
      scenario = c("More exacerbations (1.2 a year)", "Smaller effect (rate ratio 0.85)",
                   "No fatal exacerbations"),
      input = c("rate_exac", "rr_exac", "p_fatal"),
      value = c(1.2, 0.85, 0))
  )
}

# hesim's individual-level hip replacement model (its vignette "Time
# inhomogeneous Markov individual-level models"), as the cross-check runs it.
.pex_example_thr_sim <- function() {
  mort <- "ifelse(time < 5, mr_60, ifelse(time < 15, mr_65, ifelse(time < 25, mr_75, mr_85)))"
  row <- function(event, action, target, expression = "", condition = "") {
    data.frame(event = event, action = action, target = target, expression = expression,
               condition = condition)
  }
  pex_model(
    type = "des",
    name = "Hip replacement: NP1 versus standard, patient by patient",
    description = paste(
      "The hip replacement model of Briggs, Claxton and Sculpher (2006), the standard",
      "prosthesis against NP1, simulated patient by patient in continuous time for women",
      "aged 60, with the parameters at their expected values. A primary operation succeeds",
      "at a rate of 2 a year or kills at the rate of a 2% risk in a year; after it, the",
      "time to revision follows the Weibull regression of the model (NP1 lowers the",
      "hazard) and death the women's mortality, which changes at 65, 75 and 85. A",
      "revision lasts a year, costs 5,294 and adds the operative mortality; a successful",
      "revision is revised again at the rate of a 4% risk in a year. The time of death is",
      "drawn again at each event and at each change of age band, which is exact for rates",
      "that are constant within the bands. We took this version from the hesim package's",
      "vignette \"Time inhomogeneous Markov individual-level models\", with thanks to its",
      "authors; the validation article compares PExEasy's results with hesim's."),
    settings = pex_settings(discount_costs = exp(0.06) - 1, discount_effects = exp(0.015) - 1,
                            comparator = "Standard", patients = 1000L, state_item = "state"),
    strategies = data.frame(name = c("Standard", "NP1"),
                            description = c("Standard prosthesis", "NP1 prosthesis")),
    parameters = data.frame(
      name = c("ttr", "omr", "lngamma", "cons", "age_coef", "np1_coef", "mr_60", "mr_65",
               "mr_75", "mr_85", "rrr"),
      description = c("Rate of success of a primary operation (per year)",
                      "Rate of operative mortality (a 2% risk in a year)",
                      "Log of the shape of the Weibull time to revision",
                      "Constant of the Weibull regression of the time to revision",
                      "Coefficient of age in the Weibull regression",
                      "Coefficient of NP1 in the Weibull regression",
                      "Rate of death of women aged 60 to 64",
                      "Rate of death of women aged 65 to 74",
                      "Rate of death of women aged 75 to 84",
                      "Rate of death of women aged 85 and over",
                      "Rate of revision after a successful revision (a 4% risk in a year)"),
      value = c(2, -log(1 - 0.02), 0.3740968, -5.490935, -0.0367022, -1.344474, 0.0067,
                0.0193, 0.0535, 0.1548, -log(1 - 0.04))),
    items = data.frame(
      name = c("state", "u", "c_med", "c_drug", "rr_scale"),
      description = c(paste("State: 1 primary operation, 2 successful primary, 3 revision,",
                            "4 successful revision"),
                      "Utility", "Medical cost per year", "Cost of the prosthesis",
                      "Scale of the Weibull time to revision of the patient"),
      level = "patient_strategy",
      expression = c("1", "0", "0", "0",
                     "exp(cons + age_coef * 60 + np1_coef * (strategy == \"NP1\"))")),
    events = data.frame(
      name = c("start", "success_p", "revision", "success_r", "death", "age_band", "horizon"),
      description = c("Start", "Successful primary operation", "Revision operation",
                      "Successful revision", "Death", "Next age band of mortality",
                      "End of the 60 years")),
    reactions = rbind(
      row("", "schedule", "start", "0"),
      row("", "schedule", "success_p", "rexp(1, ttr)"),
      row("", "schedule", "death", "rexp(1, omr)"),
      row("", "schedule", "age_band", "5"),
      row("", "schedule", "horizon", "60"),
      row("start", "set", "c_drug", "ifelse(strategy == \"NP1\", 579, 394)"),
      row("success_p", "set", "state", "2"),
      row("success_p", "set", "u", "0.85"),
      row("success_p", "schedule", "revision",
          "time + qcond_weibullPH(runif(1), exp(lngamma), rr_scale, lower_bound = time)"),
      row("success_p", "change_time", "death", paste0("time + rexp(1, ", mort, ")")),
      row("revision", "set", "state", "3"),
      row("revision", "set", "u", "0.3"),
      row("revision", "set", "c_med", "5294"),
      row("revision", "schedule", "success_r", "time + 1"),
      row("revision", "change_time", "death", paste0("time + rexp(1, ", mort, " + omr)")),
      row("success_r", "set", "state", "4"),
      row("success_r", "set", "u", "0.75"),
      row("success_r", "set", "c_med", "0"),
      row("success_r", "schedule", "revision", "time + rexp(1, rrr)"),
      row("success_r", "change_time", "death", paste0("time + rexp(1, ", mort, ")")),
      row("age_band", "change_time", "death", paste0("time + rexp(1, ", mort, ")"),
          "state == 2 | state == 4"),
      row("age_band", "change_time", "death", paste0("time + rexp(1, ", mort, " + omr)"),
          "state == 3"),
      row("age_band", "schedule", "age_band", "ifelse(time < 15, 15, 25)", "time < 25"),
      row("death", "end", ""),
      row("horizon", "end", "")),
    outcomes = data.frame(variable = c("u", "c_med", "c_drug"), kind = c("qaly", "cost", "cost"),
                          accrual = c("ongoing", "ongoing", "instant")))
}

# The oncology example of Incerti and Jansen (2021, section 4.1), the paper on
# hesim: Weibull curves per transition fitted to hesim's data onc3 with the
# paper's code (flexsurv), the clock reset at progression, death at 100.
# Each strategy's effect on the scales is in its own reactions, so that no
# formula names a strategy.
.pex_example_cancer_sim <- function() {
  row <- function(event, strategy, action, target, expression = "") {
    data.frame(event = event, strategy = strategy, action = action, target = target,
               expression = expression, condition = "")
  }
  # The times from stable disease of each strategy: its effect multiplies the
  # patient's scale of SOC.
  from_stable <- function(target, curve) {
    effect <- c(SOC = "", "New 1" = paste0(" * exp(b_new1_", curve, ")"),
                "New 2" = paste0(" * exp(b_new2_", curve, ")"))
    row("", names(effect), "schedule", target,
        paste0("rweibull(1, shape_", curve, ", scale_", curve, "_pt", effect, ")"))
  }
  curve_pars <- function(curve, to, strategies = TRUE) {
    data.frame(
      name = paste0(c("shape_", "scale_", if (strategies) c("b_new1_", "b_new2_"),
                      "b_female_", "b_age_"), curve),
      description = c(paste("Shape of the Weibull time", to),
                      "Scale of that curve before the covariates (flexsurv's)",
                      if (strategies) {
                        paste("Effect of", c("New 1", "New 2"), "on the log of that scale")
                      },
                      "Effect of being a woman on the log of that scale",
                      "Effect of a year of age on the log of that scale"))
  }
  pars <- rbind(
    data.frame(name = c("mean_age", "sd_age", "p_female", "max_age"),
               description = c("Mean age at the start (years)",
                               "Standard deviation of the age at the start (years)",
                               "Share of women", "Age by which every patient has died")),
    curve_pars("sp", "from stable disease to progression"),
    curve_pars("sd", "from stable disease to death"),
    curve_pars("pd", "from progression to death (time since progression)", FALSE),
    data.frame(name = c("u_stable", "u_prog", "c_med_stable", "c_med_prog", "c_soc", "c_new1",
                        "c_new2", "c_2l_first", "c_2l", "t_2l_first"),
               description = c("Utility with stable disease", "Utility after progression",
                               "Medical costs per year with stable disease",
                               "Medical costs per year after progression",
                               "Drug costs per year of SOC", "Drug costs per year of New 1",
                               "Drug costs per year of New 2",
                               "Drug costs per year of the second line at first",
                               "Drug costs per year of the second line after that",
                               "Years of the second line at its first cost")))
  pars$value <- c(45, 7, 0.51, 100,
                  2.018908, 18.42849, 0.1755205, 0.2711593, -0.1690089, -0.01593345,
                  2.462449, 13.30507, 0.1357376, 0.2409748, -0.07900384, -0.004112094,
                  3.426486, 10.32482, -0.08927089, -0.002473319,
                  0.8, 0.6, 2000, 9500, 2000, 12000, 15000, 1500, 1200, 0.25)
  pars$dist <- ifelse(pars$name %in% c("u_stable", "u_prog"), "beta",
                      ifelse(pars$name %in% c("c_med_stable", "c_med_prog"), "gamma", "fixed"))
  pars$se <- unname(c(u_stable = 0.02, u_prog = 0.05, c_med_stable = 2000,
                      c_med_prog = 9500)[pars$name])
  # The PSA draws each curve's log shape, log scale and effects together
  # from the normal distribution of the paper's estimates (D252): the
  # covariance matrices of flexsurv's fits to onc3, by their lower triangles
  # column by column. The shapes and scales are log-normal (their values are
  # medians), so the Gaussian copula of their correlations gives exactly that
  # distribution.
  cov_of <- function(low, k) {
    v <- matrix(0, k, k)
    v[lower.tri(v, diag = TRUE)] <- low
    v + t(v) - diag(diag(v))
  }
  covs <- list(
    sp = cov_of(c(
      3.894484e-04, -1.687644e-04, -8.739964e-06, -1.060091e-05, 2.106038e-05, 2.201867e-06,
      2.049028e-02, -5.500572e-04, -6.140910e-04, -2.724670e-04, -3.277319e-04, 9.791454e-04,
      4.932782e-04, 1.459687e-05, 8.402927e-07, 9.797365e-04, 4.577394e-05, 1.615512e-06,
      6.549582e-04, -1.497522e-06, 5.425771e-06), 6L),
    sd = cov_of(c(
      9.738397e-04, 2.139821e-05, 1.649672e-05, 4.879581e-06, -3.404622e-05, -6.991550e-06,
      3.601257e-02, -1.018262e-03, -1.115903e-03, -3.438991e-04, -5.850157e-04, 1.843637e-03,
      9.724618e-04, 2.821475e-05, 4.532685e-07, 1.854602e-03, 9.137496e-05, 1.641343e-06,
      1.219035e-03, -4.261525e-06, 9.897947e-06), 6L),
    pd = cov_of(c(
      8.324665e-04, -1.667109e-04, 3.037894e-05, 2.055863e-06, 1.545551e-02, -2.546222e-04,
      -2.503924e-04, 5.093209e-04, -5.565359e-07, 4.133847e-06), 4L))
  curve_names <- lapply(c(sp = TRUE, sd = TRUE, pd = FALSE), function(strategies) {
    c("shape_", "scale_", if (strategies) c("b_new1_", "b_new2_"), "b_female_", "b_age_")
  })
  curve_names <- Map(paste0, curve_names, names(curve_names))
  for (curve in names(covs)) {
    i <- match(curve_names[[curve]], pars$name)
    pars$dist[i] <- c("lognormal", "lognormal", rep("normal", length(i) - 2L))
    pars$se[i] <- sqrt(diag(covs[[curve]]))
  }
  model <- pex_model(
    type = "des",
    name = "Cancer: stable disease, progression and death, patient by patient",
    description = paste(
      "A model of cancer with three states (stable disease, progression and death) that",
      "compares two new first-line treatments, New 1 and New 2, with standard of care (SOC),",
      "patient by patient in continuous time: the worked example of Incerti and Jansen",
      "(2021). Each patient's age (mean 45, standard deviation 7) and sex (51% women) are",
      "drawn at the start. From stable disease, the times to progression and to death follow",
      "Weibull curves fitted to hesim's simulated trial data, with the treatment, sex and",
      "age acting on their scales; after progression, death follows a Weibull curve of the",
      "time since progression, without a treatment effect, and nobody lives beyond 100.",
      "Utilities are 0.8 with stable disease and 0.6 after progression, and medical costs",
      "2,000 and 9,500 a year. First-line drugs cost 2,000 (SOC), 12,000 (New 1) and 15,000",
      "(New 2) a year; after progression, every patient takes the same second line, at",
      "1,500 a year for 3 months and 1,200 after. Costs and QALYs are discounted",
      "continuously at 3%. A PSA draws the utilities, the medical costs and, as the",
      "paper's does, each curve's coefficients together from the normal distribution of",
      "the fit's estimates (with flexsurv's covariance matrices). We took this example",
      "from the paper on the",
      "hesim package, with its data and with thanks to its authors; the tests compare",
      "PExEasy's results with hesim's."),
    settings = pex_settings(discount_costs = exp(0.03) - 1, discount_effects = exp(0.03) - 1,
                            wtp = 100000, currency = "USD", comparator = "SOC",
                            patients = 1000L),
    strategies = data.frame(name = c("SOC", "New 1", "New 2"),
                            description = c("Standard of care", "New treatment 1",
                                            "New treatment 2")),
    parameters = pars,
    items = data.frame(
      name = c("age", "female", "scale_sp_pt", "scale_sd_pt", "scale_pd_pt", "u", "c_med",
               "c_drug"),
      description = c("Age at the start", "1 for a woman, 0 for a man",
                      "The patient's scale of the time to progression with SOC",
                      "The patient's scale of the time to death from stable disease with SOC",
                      "The patient's scale of the time from progression to death",
                      "Utility", "Medical costs per year", "Drug costs per year"),
      level = rep(c("patient", "patient_strategy"), c(5L, 3L)),
      expression = c("rnorm(1, mean_age, sd_age)", "rbinom(1, 1, p_female)",
                     "scale_sp * exp(b_female_sp * female + b_age_sp * age)",
                     "scale_sd * exp(b_female_sd * female + b_age_sd * age)",
                     "scale_pd * exp(b_female_pd * female + b_age_pd * age)",
                     "u_stable", "c_med_stable", "0")),
    events = data.frame(
      name = c("start", "progression", "later_2l", "death", "old_age"),
      description = c("Start of the first-line treatment",
                      "Progression: the second-line treatment",
                      "The second line's later cost", "Death", "Death at the maximum age")),
    reactions = rbind(
      row("", "", "schedule", "start", "0"),
      from_stable("progression", "sp"),
      from_stable("death", "sd"),
      row("", "", "schedule", "old_age", "max(0, max_age - age)"),
      row("start", c("SOC", "New 1", "New 2"), "set", "c_drug", c("c_soc", "c_new1", "c_new2")),
      row("progression", "", "set", c("u", "c_med", "c_drug"),
          c("u_prog", "c_med_prog", "c_2l_first")),
      row("progression", "", "schedule", "later_2l", "time + t_2l_first"),
      row("progression", "", "change_time", "death", "time + rweibull(1, shape_pd, scale_pd_pt)"),
      row("later_2l", "", "set", "c_drug", "c_2l"),
      row("death", "", "end", ""),
      row("old_age", "", "end", "")),
    outcomes = data.frame(variable = c("u", "c_drug", "c_med"), kind = c("qaly", "cost", "cost"),
                          accrual = "ongoing"))
  for (curve in names(covs)) {
    model <- pex_set_covariance(model, covs[[curve]], curve_names[[curve]])
  }
  model
}

# Krijkamp et al.'s (2018) simple Sick-Sicker microsimulation: each year's
# state drawn from the row of the transition matrix of the person's state,
# its costs and QALYs counted at the year's start (instant outcomes,
# discounted by 1.03^-t as the tutorial's weights).
.pex_example_sick_sicker_microsim <- function() {
  pv <- c(p_HS1 = 0.15, p_S1H = 0.5, p_S1S2 = 0.105, p_HD = 0.005, rr_S1 = 3, rr_S2 = 10,
          c_H = 2000, c_S1 = 4000, c_S2 = 15000, c_trt = 12000, u_H = 1, u_S1 = 0.75,
          u_S2 = 0.5, u_trt = 0.95, horizon = 30)
  trt <- "strategy == \"treatment\""
  pex_model(
    type = "des",
    name = "Sick-Sicker microsimulation (Krijkamp et al. 2018)",
    description = paste(
      "The simple Sick-Sicker microsimulation of Krijkamp et al.'s (2018) tutorial, for",
      "healthy people aged 25: each year a person's next state (Healthy, Sick, Sicker or",
      "Dead) is drawn from the row of the transition matrix for the person's state, and",
      "the costs and QALYs of the person's state are counted at the start of each year,",
      "from year 0 to year 30, discounted at 3% a year. The treatment costs 12,000 a year",
      "while sick or sicker and raises the utility while sick from 0.75 to 0.95. The",
      "tutorial's cohort model gives the expected results: costs of 75,976 and 141,623,",
      "and 15.84 and 16.40 QALYs. We took this example from the tutorial and the R code",
      "that its authors, of the DARTH workgroup, published with it, with thanks to them."),
    settings = pex_settings(discount_costs = 0.03, discount_effects = 0.03,
                            comparator = "no_treatment", patients = 1000L, state_item = "state"),
    strategies = data.frame(name = c("no_treatment", "treatment"),
                            description = c("No treatment", "Treatment")),
    parameters = data.frame(
      name = names(pv),
      description = c("Yearly probability of becoming sick when healthy",
                      "Yearly probability of recovering when sick",
                      "Yearly probability of becoming sicker when sick",
                      "Yearly probability of death when healthy",
                      "Rate ratio of death when sick, against healthy",
                      "Rate ratio of death when sicker, against healthy",
                      "Yearly cost when healthy", "Yearly cost when sick",
                      "Yearly cost when sicker", "Yearly cost of the treatment",
                      "Utility when healthy", "Utility when sick", "Utility when sicker",
                      "Utility when sick and treated", "Years simulated"),
      value = unname(pv)),
    items = data.frame(
      name = c("transition", "cost_by_state", "utility_by_state", "state", "cost", "qaly"),
      description = c("Yearly transition probabilities, from the row's state to the column's",
                      "Yearly cost of each state in the strategy",
                      "Utility of each state in the strategy",
                      "State: 1 healthy, 2 sick, 3 sicker, 4 dead", "Cost of the year",
                      "QALYs of the year"),
      level = c("run", rep("patient_strategy", 5L)),
      expression = c(
        paste("matrix(c(1 - p_HS1 - p_HD, p_HS1, 0, p_HD,",
              "p_S1H, (1 - p_HD)^rr_S1 - p_S1H - p_S1S2, p_S1S2, 1 - (1 - p_HD)^rr_S1,",
              "0, 0, (1 - p_HD)^rr_S2, 1 - (1 - p_HD)^rr_S2, 0, 0, 0, 1), nrow = 4,",
              "byrow = TRUE)"),
        paste0("c(c_H, c_S1, c_S2, 0) + (if (", trt, ") c(0, c_trt, c_trt, 0) else 0)"),
        paste0("c(u_H, if (", trt, ") u_trt else u_S1, u_S2, 0)"), "1", "0", "0")),
    events = data.frame(name = c("start", "year"),
                        description = c("Start: the costs and QALYs of year 0",
                                        "A year: the next state, then its costs and QALYs")),
    reactions = data.frame(
      event = c("", "start", "start", "start", "year", "year", "year", "year", "year"),
      action = c("schedule", "set", "set", "schedule", "set", "set", "set", "end", "schedule"),
      target = c("start", "cost", "qaly", "year", "state", "cost", "qaly", "", "year"),
      expression = c("0", "cost_by_state[state]", "utility_by_state[state]", "1",
                     "sample.int(4, 1, prob = transition[state, 1:4])", "cost_by_state[state]",
                     "utility_by_state[state]", "", "time + 1"),
      condition = c(rep("", 7L), "state == 4 | time >= horizon", "state != 4 & time < horizon")),
    outcomes = data.frame(variable = c("cost", "qaly"), kind = c("cost", "qaly"),
                          accrual = "instant"))
}

# A clinic's patient flow (item 205), an operations example of the constrained
# engine: patients arrive over a week and wait for one of the doctors, whose
# number is a parameter (a scenario has four); a patient who waits longer than
# their patience leaves unseen (leave_queue(), item 189) and costs a later
# visit. With nurse triage, a nurse sees each patient first and resolves some
# without a doctor. Times are in years, the parameters in minutes.
.pex_example_clinic_sim <- function() {
  per_year <- "525960"
  pv <- c(n_doctors = 3, consult_min = 20, triage_consult_min = 18, patience_min = 60,
          p_resolved = 0.3, c_doctor = 40, c_nurse = 12, c_unseen = 60, q_unseen = 0.002)
  triage <- "strategy == \"Nurse triage\""
  pex_model(
    type = "des",
    name = "Clinic patient flow: doctors, waits and nurse triage",
    description = paste(
      "An operations example: 1,400 patients arrive at a clinic over a week and wait for",
      "one of its doctors, each consultation lasting 20 minutes on average. A patient who",
      "has waited an hour leaves unseen and costs a later visit. With nurse triage, a",
      "nurse sees each patient first and resolves 30% of them, and the others see a",
      "doctor for 18 minutes. The results show the waits, the doctors' use and the",
      "patients who left; the scenario has four doctors."),
    settings = pex_settings(discount_costs = 0, discount_effects = 0, comparator = "Usual care",
                            patients = 1400L, constrained = TRUE,
                            arrival = "runif(1, 0, 7 / 365.25)", wtp = 20000),
    strategies = data.frame(name = c("Usual care", "Nurse triage"),
                            description = c("Every patient waits for a doctor",
                                            "A nurse sees each patient first")),
    parameters = data.frame(
      name = names(pv),
      description = c("Doctors on duty", "Mean consultation (minutes)",
                      "Mean consultation after triage (minutes)",
                      "Longest wait before leaving (minutes)",
                      "Share resolved by the nurse", "Cost of a consultation",
                      "Cost of a nurse's triage", "Cost of a patient leaving unseen",
                      "QALYs lost by a patient leaving unseen"),
      value = unname(pv),
      dist = c("fixed", "gamma", "gamma", "gamma", "beta", "gamma", "gamma", "gamma", "gamma"),
      se = c(NA, 3, 3, 15, 0.05, 8, 3, 15, 0.0005)),
    resources = data.frame(name = "doctors", description = "Doctors on duty", kind = "units",
                           expression = "n_doctors", cost_per_use = NA_real_),
    items = data.frame(
      name = c("u_triage", "resolved", "consult", "got", "waited", "left", "c_visit",
               "q_visit"),
      description = c("A random number for triage", "Resolved by the nurse",
                      "Consultation length (years)", "Has a doctor",
                      "Wait for a doctor (minutes)", "Left unseen (1) or not (0)",
                      "Cost at the event", "QALYs at the event"),
      level = c("patient", rep("patient_strategy", 7L)),
      expression = c("runif(1)", paste(triage, "&& u_triage < p_resolved"),
                     paste0("rexp(1, ", per_year, " / ifelse(", triage,
                            ", triage_consult_min, consult_min))"),
                     "FALSE", "0", "0", "0", "0"),
      output = c(FALSE, FALSE, FALSE, FALSE, TRUE, TRUE, FALSE, FALSE)),
    events = data.frame(name = c("start", "done", "give_up"),
                        description = c("Asks for a doctor", "Consultation ends",
                                        "Stops waiting")),
    reactions = data.frame(
      event = c("", "start", "start", "start", "start", "start", "start", "start",
                "done", "done", "done", "give_up", "give_up", "give_up", "give_up"),
      action = c("schedule", "set", "end", "set", "set", "schedule", "schedule", "remove",
                 "set", "release", "end", "set", "set", "set", "end"),
      target = c("start", "c_visit", "", "got", "waited", "done", "give_up", "give_up",
                 "c_visit", "doctors", "", "left", "c_visit", "q_visit", ""),
      expression = c("0", "c_nurse", "", "seize(doctors)",
                     paste0("ifelse(had_to_queue(doctors) == 1, queue_time(doctors), 0) * ",
                            per_year), "time + consult",
                     paste0("time + patience_min / ", per_year), "", "c_doctor", "start", "",
                     "ifelse(leave_queue(doctors), 1, 0)", "ifelse(left == 1, c_unseen, 0)",
                     "ifelse(left == 1, -q_unseen, 0)", ""),
      condition = c("", triage, "resolved", "!resolved", "got", "got", "!got && !resolved",
                    "got", "", "", "", "", "", "", "left == 1")),
    outcomes = data.frame(variable = c("c_visit", "q_visit"), kind = c("cost", "qaly"),
                          accrual = "instant", description = c("Costs", "QALYs")),
    scenarios = data.frame(scenario = "Four doctors", input = "n_doctors", value = 4)
  )
}
