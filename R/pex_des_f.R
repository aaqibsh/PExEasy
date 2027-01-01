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
                      "release", "signal", "join")
.pex_des_kinds <- c("cost", "qaly", "other")
.pex_des_accruals <- c("ongoing", "instant", "cycle")
.pex_des_max_patients <- 1e6
# The most health states that the results of a simulation show (D176).
.pex_des_max_states <- 50L

# Resources the patients of a strategy share (D90): their kinds, the
# functions of formulas that use them with the kind of resource each takes,
# those that only reactions to events can use, and the methods of WARDEN's
# resources that the others call, as r$method().
.pex_des_resource_kinds <- c("units", "shared", "sessions", "batches", "stock")
.pex_des_resource_funs <- c(seize = "units", n_free = "units", n_using = "units",
                            utilization = "units", queue_size = "units",
                            had_to_queue = "units", queue_time = "units",
                            leave_queue = "units",
                            shared_value = "shared", shared_add = "shared",
                            book_session = "sessions", stock_level = "stock",
                            stock_add = "stock", stock_flow = "stock",
                            time_to_stock = "stock")
.pex_des_event_only <- c("seize", "had_to_queue", "queue_time", "shared_add", "leave_queue",
                         "book_session", "stock_add", "stock_flow",
                         # A stock at the current time, which items and the
                         # start do not have yet (D417).
                         "stock_level", "time_to_stock")
# The names of the kinds of resources in messages, and examples of their names.
.pex_des_kind_words <- c(units = "a resource of units", shared = "a shared value",
                         sessions = "a resource of group sessions",
                         batches = "a resource of batches", stock = "a stock")
.pex_des_kind_examples <- c(units = "beds", shared = "counter", sessions = "groups",
                            batches = "batch", stock = "tank")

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

# A stock's flow (survey C41), "inflow; outflow": the level x changes by
# dx/dt = inflow - outflow x, in its units per year; blank: no flow. A list
# of `inflow` and `outflow`, or the reason it cannot be read.
.pex_res_stock <- function(text) {
  text <- trimws(text %||% "")
  if (!nzchar(text)) return(list(inflow = 0, outflow = 0))
  parts <- trimws(strsplit(text, ";", fixed = TRUE)[[1L]])
  v <- suppressWarnings(as.numeric(parts))
  if (length(v) != 2L || anyNA(v) || any(!is.finite(v))) {
    return(paste0("write the stock's inflow per year and its outflow rate per year, two ",
                  "numbers separated by ';', such as '50; 0.1'"))
  }
  list(inflow = v[1L], outflow = v[2L])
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
  # A stock's change, flow and level (survey C41).
  stock_amount = list(
    ok = quote(is.numeric(.value) && length(.value) == 1L && is.finite(.value)),
    words = "stock_add(): the amount added to '%s' must be one finite number, not "),
  stock_rate = list(
    ok = quote(is.numeric(.value) && length(.value) == 1L && is.finite(.value)),
    words = "stock_flow(): the inflow and outflow of '%s' must each be one finite number, not "),
  stock_level = list(
    ok = quote(is.numeric(.value) && length(.value) == 1L && is.finite(.value)),
    words = "time_to_stock(): the level of '%s' must be one finite number, not "),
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
  "total_costs_undisc", "dr_steps_c", "dr_steps_q"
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
# a patient's first event, so at most the arrival then), an event's time
# (get_event()) and the time of the patient's next event (next_event_time(),
# D389), less the arrival.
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
  if (identical(e[[1L]], as.name("get_event")) || identical(e, quote(next_event()$time))) {
    return(call("(", call("-", e, arrival)))
  }
  # A group session is booked on the analysis's clock, which its patients
  # share, and its time given on the patient's (item 222).
  if (identical(e[[1L]], as.name(".pex_book_session"))) {
    return(call("(", call("-", e, arrival)))
  }
  # A stock's level, change and time to a level (survey C41) are on the
  # analysis's clock, which its patients share: its last argument stays
  # curtime, and what it gives is a level or a length of time.
  if (is.name(e[[1L]]) && as.character(e[[1L]]) %in%
      c(".pex_stock_level", ".pex_stock_add", ".pex_stock_flow", ".pex_stock_time")) {
    for (j in seq_along(e)[-c(1L, length(e))]) e[[j]] <- .pex_des_since_arrival(e[[j]])
    return(e)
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
  batches <- model$resources$name[model$resources$kind == "batches"]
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
    } else if (act == "join") {
      if (!target %in% batches) {
        add("'join' needs a resource of batches as its target",
            if (nzchar(target)) paste0("; ", .pex_q(target), " is not one") else "", ".")
      }
    } else if (!target %in% ev) {
      add(.pex_q(act), " needs an event as its target",
          if (nzchar(target)) paste0("; ", .pex_q(target), " is not an event") else "", ".")
    }
    needs_formula <- act %in% c("set", "schedule", "change_time", "set_random_n")
    if (act == "join") {
      # The event each patient of a batch has when the batch starts (C31).
      if (!rx$expression[k] %in% ev) {
        add("the formula of 'join' is the name of the event that each patient of a batch ",
            "has when the batch is full and starts",
            if (nzchar(rx$expression[k])) paste0("; ", .pex_q(rx$expression[k]),
                                                 " is not an event") else "", ".")
      }
    } else if (act == "release") {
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
  # A batch's start event (survey C31) comes from its join.
  scheduled <- c(rx$target[rx$action %in% c("schedule", "signal")],
                 rx$expression[rx$action %in% "join"])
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
    better <- oc$better[k] %||% ""
    if (is.na(better)) better <- ""
    if (!better %in% c("", "fewer", "more")) {
      add("Outcome ", .pex_q(v), ": 'better' must be \"fewer\", \"more\" or empty (not ",
          .pex_q(better), ").")
    } else if (nzchar(better) && oc$kind[k] != "other") {
      log$add("warning", "Outcomes", v, "Outcome ", .pex_q(v), ": only an outcome of kind ",
              "'other' is compared in its own units, so 'better' changes nothing for one of ",
              "kind ", .pex_q(oc$kind[k]), ".")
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
