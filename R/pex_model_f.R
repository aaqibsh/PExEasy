# PExEasy model specification ------------------------------------------------

.pex_spec_version <- 1L

.pex_choices <- list(
  type = c("markov", "psm", "des", "decision_tree"),
  side = c("upper", "lower"),
  evsi_method = c("regression", "importance", "gaussian", "moment_matching"),
  correction = c("trapezoid", "start", "end", "simpson", "exact"),
  transitions = c("probabilities", "rates"),
  perspective = c("payer", "societal"),
  discount_timing = c("start", "end", "middle"),
  discount_steps = c("cycle", "year"),
  cycle_unit = c("years", "months", "weeks", "days"),
  time_unit = c("years", "months", "weeks", "days"),
  dist = c("fixed", "normal", "beta", "gamma", "lognormal", "uniform",
           "triangular", "pert", "truncnormal", "truncgamma", "trunclognormal", "shiftedgamma",
           "shiftedlognormal", "dirichlet", "samples"),
  accumulate = c("forward", "backward"),
  patient_rows = c("in_order", "with_replacement", "without_replacement"),
  design = c("binary", "trial_binary", "normal_known", "trial_normal", "poisson",
             "gamma_known", "survival", "trial_survival"),
  sampling = c("random", "latin", "sobol", "antithetic"),
  psa_copula = c("gaussian", "t"),
  psa_rng = c("Mersenne-Twister", "L'Ecuyer-CMRG", "Wichmann-Hill", "Marsaglia-Multicarry",
              "Super-Duper", "Knuth-TAOCP-2002", "Knuth-TAOCP")
)

.pex_unit_per_year <- c(years = 1, months = 12, weeks = 365.25 / 7,
                        days = 365.25)

.pex_max_cycles <- 10000L
.pex_max_name_chars <- 60L

.pex_r_reserved <- c("if", "else", "repeat", "while", "function", "for", "next",
                     "break", "TRUE", "FALSE", "NULL", "Inf", "NaN", "NA",
                     "NA_integer_", "NA_real_", "NA_character_",
                     "NA_complex_", "in", "T", "F")

.pex_reserved_names <- function() {
  unique(c(.pex_time_vars, "C", .pex_math_funs, .pex_stats_funs, .pex_he_funs,
           .pex_r_reserved))
}

.pex_cols <- list(
  states = list(name = "", description = "", initial = NA_real_, dead = FALSE,
                max_cycle_in_state = NA_real_),
  # A strategy kept in the model and left out of every analysis (item 126).
  strategies = list(name = "", description = "", excluded = FALSE),
  cost_categories = list(name = "", description = "", unit = "cycle", perspective = "payer"),
  natural_outcomes = list(name = "", description = "", unit = "cycle", discount = TRUE,
                          better = "fewer"),
  parameters = list(name = "", description = "", value = NA_real_,
                    dist = "fixed", se = NA_real_, min = NA_real_,
                    max = NA_real_, dsa_low = NA_real_, dsa_high = NA_real_, source = "",
                    unit = "", confidential = FALSE),
  calculations = list(name = "", description = "", expression = ""),
  # Functions written once and used in many formulas (item 99).
  functions = list(name = "", arguments = "", expression = "", description = ""),
  tables = list(name = "", x = NA_real_, y = NA_real_, by = NA_real_),
  transitions = list(strategy = "", from = "", to = "", expression = ""),
  curves = list(strategy = "", state = "", expression = ""),
  initial_shares = list(strategy = "", state = "", expression = ""),
  state_values = list(strategy = "", state = "", value = "", expression = ""),
  entry_values = list(strategy = "", state = "", value = "", expression = ""),
  start_values = list(strategy = "", state = "", value = "", expression = ""),
  scenarios = list(scenario = "", input = "", value = ""),
  subgroups = list(name = "", description = "", weight = NA_real_),
  subgroup_values = list(subgroup = "", input = "", value = ""),
  correlations = list(parameter_1 = "", parameter_2 = "", correlation = NA_real_,
                      kind = "normal"),
  # Orders that every PSA sample keeps: `lower` at most `upper` (item 123).
  constraints = list(lower = "", upper = ""),
  # Results the model is expected to give, checked after changes (item 128).
  expected = list(strategy = "", outcome = "", value = NA_real_, tolerance = NA_real_,
                  note = ""),
  samples = list(set = "", sample = NA_real_, parameter = "", value = NA_real_),
  dirichlet = list(group = "", parameter = "", count = NA_real_),
  observed = list(strategy = "", curve = "", time = NA_real_, survival = NA_real_),
  parameter_groups = list(group = "", parameter = ""),
  budget = list(year = NA_real_, strategy = "", current = NA_real_, new = NA_real_),
  price_changes = list(strategy = "", category = "", year = NA_real_, multiplier = NA_real_),
  # Reviewers' notes on rows of the model, with the answers (D325).
  review_notes = list(section = "", row = "", note = "", reply = "", status = "open",
                      author = ""),
  # The Present page as the modeler designs it (items 218, 238, 239): its
  # texts, inputs, buttons and questions, in order.
  present = list(kind = "", name = "", label = "", min = NA_real_, max = NA_real_,
                 step = NA_real_, choices = ""),
  # Seals of rows or parts of the model, with a copy of what each covers
  # (item 236).
  sealed = list(section = "", name = "", content = "", by = "", note = ""),
  budget_scenarios = list(scenario = "", year = NA_real_, strategy = "", current = NA_real_,
                          new = NA_real_),
  budget_prevalent = list(strategy = "", state = "", current = NA_real_, new = NA_real_),
  calibration_targets = list(strategy = "", state = "", time = NA_real_, share = NA_real_,
                             weight = NA_real_, n = NA_real_),
  calibration_parameters = list(parameter = "", lower = NA_real_, upper = NA_real_,
                                start = ""),
  items = list(name = "", description = "", level = "patient_strategy", expression = "",
               output = FALSE),
  events = list(name = "", description = ""),
  # Costs of a resource of units (item 136): per use, per unit in use per
  # year and per unit it has per year.
  resources = list(name = "", description = "", kind = "units", expression = "",
                   schedule = "", cost_per_use = NA_real_, cost_in_use = NA_real_,
                   cost_per_unit = NA_real_, preempt = FALSE),
  reactions = list(event = "", strategy = "", action = "set", target = "", expression = "",
                   condition = ""),
  # Parameters and items changed at set times while a simulation runs (item
  # 258): from `time` on, `input` takes the value of the formula `value`.
  timed_changes = list(time = NA_real_, input = "", value = ""),
  outcomes = list(variable = "", kind = "cost", accrual = "ongoing", description = "",
                  perspective = "payer"),
  patient_data = list(patient = NA_real_, variable = "", value = NA_real_),
  # `link`: the node whose branches this node takes, kept in step (item 106).
  nodes = list(name = "", description = "", parent = "", link = "", kind = ""),
  node_values = list(strategy = "", node = "", value = "", expression = "")
)

# Units of parameters (D262): a time in days, weeks or months, or a rate per
# day, week or month, typed as published and made years or yearly rates by
# these factors where formulas use it.
.pex_param_units <- c(years = 1, months = 1 / 12, weeks = 7 / 365.25, days = 1 / 365.25,
                      "per year" = 1, "per month" = 12, "per week" = 365.25 / 7,
                      "per day" = 365.25)

# The factors of a model's parameters that have a unit other than years or
# per year (D262), named by the parameters: the engines multiply their values
# by them.
.pex_par_scale <- function(model) {
  p <- model$parameters
  u <- p$unit %||% rep("", nrow(p))
  f <- unname(.pex_param_units[u])
  # A simulation whose clock runs in months, weeks or days (item 221): times
  # and rates with a unit are given in the clock's unit instead of years.
  y <- 1 / .pex_unit_per_year[[model$settings$time_unit %||% "years"]]
  if (identical(model$type, "des") && y != 1) {
    f <- ifelse(startsWith(u, "per "), f * y, f / y)
  }
  keep <- !is.na(f) & f != 1
  stats::setNames(f[keep], p$name[keep])
}

# Settings a scenario can change (the time horizon is in years), and the name
# of the results without changes.
.pex_scenario_settings <- c("discount_costs", "discount_effects", "time_horizon",
                            "correction", "discount_timing", "discount_steps")
# The settings among them whose values are words.
.pex_scenario_words <- c("correction", "discount_timing", "discount_steps")
# The parameters that hold a cohort model's discount rates (item 109): their
# value is the setting's, and their DSA range and distribution vary the rate.
.pex_discount_names <- c("discount_costs", "discount_effects")
.pex_base_label <- "Base case"
# The name of the subgroups' results together (D87).
.pex_population_label <- "Population"

# The curve of observed survival that is overall survival in every model.
.pex_os_curve <- "Overall survival"

#' Settings for a PExEasy model
#'
#' Collects the general settings of a model built with [pex_model()]. Cohort
#' models (Markov and partitioned survival) use the cycles, the within-cycle
#' correction and the timing of discounting; patient-level simulations use
#' the number of patients, the seed and how values accumulate. Both use the
#' discount rates, the threshold, the currency and the comparator.
#'
#' @param cycle_length Cycle length in years (e.g. `1/12` for monthly cycles).
#' @param n_cycles Number of cycles (time horizon = `n_cycles * cycle_length`
#'   years).
#' @param discount_costs,discount_effects Annual discount rates for costs and
#'   for effects (QALYs and life years), e.g. `0.035` for 3.5%. In a Markov
#'   or partitioned survival model, a parameter of the same name holds the
#'   rate (item 109): its value is this rate, and its DSA range and
#'   distribution vary the rate in the one-way analyses and the PSA; a
#'   scenario that changes the parameter changes the rate.
#' @param discount_timing When each cycle is discounted: `"start"` uses
#'   \eqn{(1 + r)^{-(t - 1) h}} (the first cycle is undiscounted), `"end"`
#'   uses \eqn{(1 + r)^{-t h}} and `"middle"` uses
#'   \eqn{(1 + r)^{-(t - 1/2) h}}, for cycle \eqn{t} of length \eqn{h} years.
#' @param discount_steps `"cycle"` discounts each cycle at its own time;
#'   `"year"`, for cycles shorter than a year, discounts every cycle that
#'   starts in a year as that year's start, middle or end (by
#'   `discount_timing`): with `"start"`, all the cycles of the first year are
#'   undiscounted. Cycles of a year or longer are discounted as with
#'   `"cycle"`.
#' @param discount_after `NA` (one rate for the whole time horizon), or the
#'   years after which the discount rates change to `discount_costs_after`
#'   and `discount_effects_after` (D249): one number, as France's 2.5% falls
#'   to 1.5% after 30 years, or several in increasing order (D261), as the UK
#'   Green Book's 3% falls to 2.5% after 30 years and to 2.25% after 75. Each
#'   rate holds for the years of its period (forward rates): a cycle
#'   discounted at time \eqn{\tau} years has the factor
#'   \eqn{\prod_k (1 + r_k)^{-y_k}}, where \eqn{y_k} is the part of the
#'   first \eqn{\tau} years in period \eqn{k}; with one change after
#'   \eqn{a} years, \eqn{(1 + r)^{-a} (1 + r')^{-(\tau - a)}} for
#'   \eqn{\tau > a}. For Markov and partitioned survival models: a
#'   simulation discounts at one rate.
#' @param discount_costs_after,discount_effects_after The annual discount
#'   rates after the changes of `discount_after`: one rate after every change,
#'   or one rate for each change; `NA` keeps the rate of the period before.
#' @param cycle_after,cycle_length_after `NA` (cycles of one length), or the
#'   years at which the cycles change length and their lengths from then on
#'   (item 137), as monthly cycles in the first year and yearly cycles after:
#'   `cycle_length = 1/12, cycle_after = 1, cycle_length_after = 1`. Several
#'   changes go in increasing order, with a length for each. Each change falls
#'   on a cycle boundary: it is a whole number of cycles of the length before
#'   it after the change before. `n_cycles` counts all the cycles, so 12
#'   monthly and 20 yearly cycles are `n_cycles = 32` (21 years). Formulas
#'   see each cycle's own `cycle_length`; a transition probability or a cost
#'   per cycle that does not use it is the same in a cycle of any length, which
#'   the checks point out. For Markov and partitioned survival models without
#'   a limit on the time in a state (tunnels), with the trapezoid, start or end
#'   correction.
#' @param correction Within-cycle correction: `"trapezoid"` (life-table method,
#'   the average of the cohort at the start and end of each cycle), `"start"`
#'   (cohort at the start of each cycle), `"end"` (cohort at the end) or
#'   `"simpson"` (Simpson's 1/3 rule: the cohort at the start and end of a cycle
#'   weighted 1/3 and 2/3 in odd cycles and 2/3 and 1/3 in even ones, so that
#'   two cycles weight their three boundaries 1, 4 and 1 times 1/3; with an odd
#'   number of cycles, the last three follow Simpson's 3/8 rule, and a single
#'   cycle the trapezoid), or `"exact"` for a Markov model whose transitions
#'   are yearly rates (item 207): each person's time in each state during the
#'   cycle integrated exactly from the rates, the integral of the matrix
#'   exponential, so that the results are those of continuous time at any
#'   cycle length.
#' @param transitions What the transition formulas of a Markov model give:
#'   `"probabilities"` (the default), the probabilities of moving in a cycle;
#'   or `"rates"`, the yearly rates of moving to each other state, from which
#'   each cycle's probabilities are the matrix exponential
#'   \eqn{\exp(Q h)} of the rates \eqn{Q} times the cycle length \eqn{h}
#'   (years): a person can then move more than once in a cycle, such as from
#'   healthy to sick to dead. With rates, the move from a state to itself is
#'   `C` or absent, and no formula can use the time in a state. Other model
#'   types ignore it.
#' @param wtp Willingness-to-pay threshold per QALY, used for net monetary
#'   benefit and in the app.
#' @param currency Currency label used when displaying results.
#' @param comparator Name of the reference strategy for pairwise comparisons.
#'   `NA` uses the first strategy.
#' @param cycle_unit Unit used to display the cycle length in the app:
#'   `"years"`, `"months"`, `"weeks"` or `"days"`. It does not change any
#'   calculation.
#' @param patients Number of patients a simulation follows in each strategy
#'   (1 to 1,000,000). The same patients go through every strategy.
#' @param simulation_seed Random seed of a simulation (a whole number from 1
#'   to 2,147,483,647, [run_sim()]'s `seed`): the same seed gives the same
#'   patients.
#' @param accumulate How a simulation counts values that accrue over time,
#'   such as a cost per year: `"forward"` (the default) counts the value
#'   an item has after the reactions to an event until the patient's next
#'   event, and nothing before the first event; `"backward"` ([run_sim()]'s
#'   `accum_backwards = TRUE`) counts the value an item has at an event where
#'   a reaction sets it, and at the patient's last event, back to the previous
#'   such event or to time 0.
#' @param patient_rows How a simulation's patients take the values of the
#'   patient data (see [pex_model()]): `"in_order"` (simulated patient i has
#'   the values of patient i), `"with_replacement"` or
#'   `"without_replacement"` (the patients are drawn from those of the
#'   patient data with [replicate_profiles()], at the start of each
#'   run: one-way analyses and scenarios draw the base case's patients, and
#'   each PSA sample and repeated run draws its own). With replacement, a
#'   simulation can have more patients than the patient data.
#' @param patient_weight `NA` (equal weights) or the name of a variable of
#'   the patient data holding each patient's weight in the draw (at least 0;
#'   the weights need not add up to 1). Used only when patients are drawn.
#' @param constrained `TRUE` runs a simulation with the constrained
#'   simulation engine, in which the patients of a strategy share the model's
#'   `resources` (see [pex_model()]): the events of all of them are processed
#'   in time order, so a patient can wait for a unit another patient holds.
#'   `FALSE` (the default) simulates the patients one after another: the
#'   units of a resource carry over from patient to patient, and a shared
#'   value keeps its starting value.
#' @param state_item `NA` (none) or the name of an item of a simulation, of
#'   the level `"patient"` or `"patient_strategy"`, that holds each patient's
#'   health state: one number, one text or `TRUE`/`FALSE` after each event,
#'   at most 50 different values. The base case then gives the life years,
#'   QALYs and costs of each health state ([pex_by_state()]): a time between
#'   two events counts for the state the patient is in during it, and a
#'   value counted at an event for the state after the event.
#' @param group_item `NA` (none) or the name of an item of a simulation, of
#'   the level `"patient"`, that holds each patient's group, such as a
#'   household or a patient and their carer (item 252). In reactions to
#'   events, `group_count()` gives the number of the other patients of the
#'   group still in the simulation (and arrived, where patients arrive over
#'   time), and `group_sum(x)`, `group_mean(x)`,
#'   `group_min(x)` and `group_max(x)` those of their item `x` (one number
#'   each; a sum of none is 0, the others `NA`), and a reaction of the
#'   action `"signal"` gives them an event. The groups need
#'   `constrained = TRUE`, so that the patients of a strategy share one clock.
#'   Draws in reactions are best made from patient items (such as `runif(1)`
#'   at the patient level read with `qexp()`), as an event signalled by
#'   another patient changes the order of a patient's own draws.
#' @param arrival `NA` (every patient starts at time 0) or, in a simulation, a
#'   formula of each patient's arrival time in years, such as
#'   `"5 * (patient - 1) / patients"` (arrivals spread evenly over 5 years) or
#'   `"runif(1, 0, 5)"`, for an open population (D330). It is worked out
#'   once for each patient, before the items of the level `"patient"`
#'   (which, like formulas, can read it as `arrival`), and is the same in
#'   every strategy. Formulas keep each patient's own clock: `time`,
#'   `previous_time`, `get_event()` and the times that formulas schedule or
#'   set as the start of an outcome's cycles are times since the patient
#'   arrived. On the analysis's clock the patient's events happen that much
#'   later: results are discounted from the start of the analysis and given
#'   by its years, and patients who share resources meet on it. Survival and
#'   the share of patients in each state are given by the time since
#'   arrival. Values must accumulate forward from each event (`accumulate`).
#' @param mortality_table `NA` (none) or, in a Markov or partitioned survival
#'   model, the name of a lookup table of the yearly probability of death by
#'   age, such as a country's life table from [pex_add_life_table()]: the
#'   risk of death is then never below the general population's. In each
#'   cycle, the probability of moving from each alive state to the dead state
#'   is raised to at least the table's at the cohort's age, the other moves
#'   keeping their proportions; with transitions as yearly rates, the rate of
#'   death is raised to at least the table's and the other rates are kept.
#'   Each curve of a partitioned survival model falls in each cycle by at
#'   least the table's risk of death. The table's yearly probabilities are
#'   constant hazards within their ages.
#' @param start_age The cohort's age at the start for `mortality_table` and
#'   `utility_norms`: a number or a formula of the parameters, such as
#'   `"age_start"`, so that the analyses can vary it. `NA` without either.
#' @param utility_norms `NA` (none) or, in a Markov or partitioned survival
#'   model, the name of a lookup table of the general population's utility by
#'   age, such as [pex_add_utility_norms()]'s: utilities then fall with age as
#'   the general population's. Each cycle's utilities of the health states
#'   are multiplied by the table's mean over the cohort's ages in the cycle,
#'   divided by its value at the age at the start (`start_age`); the table's
#'   values hold from their ages to the next. Values counted on entering a
#'   state or at the start are not changed.
#' @param perspective `"payer"` (the default) or `"societal"` (D278): the
#'   costs counted in the results and analyses. The payer's perspective
#'   leaves out the cost categories, or a simulation's cost outcomes, whose
#'   `perspective` is `"societal"`, such as lost productivity and informal
#'   care; [pex_perspectives()] shows both.
#'
#' @param warmup For a simulation with resources of units, the years before
#'   the statistics of the resources start (item 136): their use, queues,
#'   waits and costs count from then; 0 counts from the start. The patients'
#'   costs and QALYs are not changed.
#' @param psa_copula The copula of the PSA's correlations of kind `"normal"`
#'   and `"rank"`: `"gaussian"` (the default) or `"t"`, Student's t with
#'   `psa_copula_df` degrees of freedom, whose correlated parameters take
#'   extreme values together more often (tail dependence; item 227). Pairs of
#'   the Archimedean kinds (`"clayton"`, `"gumbel"`, `"frank"`) have their own
#'   copulas whatever this setting.
#' @param psa_copula_df The degrees of freedom of the t copula, above 0 (4 by
#'   default); the larger, the nearer the Gaussian.
#' @param psa_rng R's random number generator for the cohort PSA's draws
#'   (item 232): `"Mersenne-Twister"` (R's default), `"L'Ecuyer-CMRG"`,
#'   `"Wichmann-Hill"`, `"Marsaglia-Multicarry"`, `"Super-Duper"`,
#'   `"Knuth-TAOCP-2002"` or `"Knuth-TAOCP"`. The session's generator is put
#'   back afterwards. Simulations keep theirs, which their patients' streams
#'   need.
#' @param time_unit For a simulation, the unit of its clock (item 221):
#'   `"years"` (the default), `"months"`, `"weeks"` or `"days"`. Event times,
#'   `time` and rates in formulas are in that unit; parameters with a unit
#'   (column `unit`) are converted to it, and those without one are read in
#'   it. The discount rates stay yearly and are converted to the clock, and
#'   the results (life years, QALYs accrued over time, results by year,
#'   survival and the trace of the health states) are given in years. QALYs
#'   counted at events and every cost stay as computed. Not for models with
#'   resources of units, whose statistics are kept in years.
#' @param start_date The date of time 0, as year-month-day, such as
#'   `"2027-01-01"`, or `NA`: results by year then also give the date each
#'   year starts (item 221).
#' @return A list of settings.
#' @seealso [pex_model()]
#' @export
#'
#' @examples
#' pex_settings(cycle_length = 1 / 12, n_cycles = 120, cycle_unit = "months")
pex_settings <- function(cycle_length = 1, n_cycles = 20L,
                         discount_costs = 0.035, discount_effects = 0.035,
                         discount_timing = c("start", "end", "middle"),
                         discount_steps = c("cycle", "year"),
                         discount_after = NA, discount_costs_after = NA,
                         discount_effects_after = NA,
                         cycle_after = NA, cycle_length_after = NA,
                         correction = c("trapezoid", "start", "end", "simpson", "exact"),
                         transitions = c("probabilities", "rates"),
                         wtp = 20000, currency = "GBP", comparator = NA,
                         cycle_unit = c("years", "months", "weeks", "days"),
                         patients = 1000L, simulation_seed = 1L,
                         accumulate = c("forward", "backward"),
                         patient_rows = c("in_order", "with_replacement",
                                          "without_replacement"),
                         patient_weight = NA, constrained = FALSE, state_item = NA,
                         group_item = NA,
                         arrival = NA, mortality_table = NA, start_age = NA,
                         utility_norms = NA,
                         perspective = c("payer", "societal"), warmup = 0,
                         psa_copula = c("gaussian", "t"), psa_copula_df = 4,
                         psa_rng = "Mersenne-Twister",
                         time_unit = c("years", "months", "weeks", "days"),
                         start_date = NA) {
  discount_timing <- .pex_match_arg(discount_timing, "discount_timing")
  discount_steps <- .pex_match_arg(discount_steps, "discount_steps")
  correction <- .pex_match_arg(correction, "correction")
  transitions <- .pex_match_arg(transitions, "transitions")
  cycle_unit <- .pex_match_arg(cycle_unit, "cycle_unit")
  accumulate <- .pex_match_arg(accumulate, "accumulate")
  patient_rows <- .pex_match_arg(patient_rows, "patient_rows")
  perspective <- .pex_match_arg(perspective, "perspective")
  psa_copula <- .pex_match_arg(psa_copula, "psa_copula")
  psa_rng <- .pex_match_arg(psa_rng, "psa_rng")
  time_unit <- .pex_match_arg(time_unit, "time_unit")
  if (length(start_date) != 1L || !(is.na(start_date) || inherits(start_date, "Date") ||
                                    is.character(start_date))) {
    stop("pex_settings(): 'start_date' must be NA or a date, such as \"2027-01-01\".",
         call. = FALSE)
  }
  if (!is.na(start_date)) {
    start_date <- format(start_date)
    if (is.na(as.Date(start_date, format = "%Y-%m-%d", optional = TRUE))) {
      stop("pex_settings(): 'start_date' must be a date written as year-month-day, such as ",
           "\"2027-01-01\".", call. = FALSE)
    }
  } else {
    start_date <- NA_character_
  }
  if (!is.numeric(psa_copula_df) || length(psa_copula_df) != 1L || !is.finite(psa_copula_df) ||
      psa_copula_df <= 0) {
    stop("pex_settings(): 'psa_copula_df' must be a number above 0.", call. = FALSE)
  }
  if (length(patient_weight) != 1L || !is.atomic(patient_weight) ||
      !(is.na(patient_weight) || is.character(patient_weight))) {
    stop("pex_settings(): 'patient_weight' must be NA or the name of a variable of the ",
         "patient data.", call. = FALSE)
  }
  if (is.na(patient_weight) || !nzchar(patient_weight)) patient_weight <- NA_character_
  if (length(state_item) != 1L || !is.atomic(state_item) ||
      !(is.na(state_item) || is.character(state_item))) {
    stop("pex_settings(): 'state_item' must be NA or the name of an item of the simulation.",
         call. = FALSE)
  }
  if (is.na(state_item) || !nzchar(state_item)) state_item <- NA_character_
  if (length(group_item) != 1L || !is.atomic(group_item) ||
      !(is.na(group_item) || is.character(group_item))) {
    stop("pex_settings(): 'group_item' must be NA or the name of an item of the simulation.",
         call. = FALSE)
  }
  if (is.na(group_item) || !nzchar(group_item)) group_item <- NA_character_
  if (length(arrival) != 1L || !is.atomic(arrival) ||
      !(is.na(arrival) || is.character(arrival))) {
    stop("pex_settings(): 'arrival' must be NA or a formula of each patient's arrival time ",
         "in years.", call. = FALSE)
  }
  if (is.na(arrival) || !nzchar(trimws(arrival))) arrival <- NA_character_
  if (!is.logical(constrained) || length(constrained) != 1L || is.na(constrained)) {
    stop("pex_settings(): 'constrained' must be TRUE or FALSE.", call. = FALSE)
  }
  if (length(mortality_table) != 1L || !is.atomic(mortality_table) ||
      !(is.na(mortality_table) || is.character(mortality_table))) {
    stop("pex_settings(): 'mortality_table' must be NA or the name of a lookup table of ",
         "the model.", call. = FALSE)
  }
  if (is.na(mortality_table) || !nzchar(trimws(mortality_table))) {
    mortality_table <- NA_character_
  }
  if (length(utility_norms) != 1L || !is.atomic(utility_norms) ||
      !(is.na(utility_norms) || is.character(utility_norms))) {
    stop("pex_settings(): 'utility_norms' must be NA or the name of a lookup table of ",
         "the model.", call. = FALSE)
  }
  if (is.na(utility_norms) || !nzchar(trimws(utility_norms))) {
    utility_norms <- NA_character_
  }
  if (length(start_age) != 1L || !is.atomic(start_age) ||
      !(is.na(start_age) || is.character(start_age) || is.numeric(start_age))) {
    stop("pex_settings(): 'start_age' must be NA, a number or a formula of the parameters.",
         call. = FALSE)
  }
  start_age <- if (is.na(start_age) || !nzchar(trimws(start_age))) {
    NA_character_
  } else if (is.numeric(start_age)) {
    format(start_age, digits = 15)
  } else {
    trimws(start_age)
  }
  later <- list(discount_after = discount_after, discount_costs_after = discount_costs_after,
                discount_effects_after = discount_effects_after, cycle_after = cycle_after,
                cycle_length_after = cycle_length_after)
  for (nm in names(later)) {
    v <- later[[nm]]
    if (length(v) == 0L || !(is.numeric(v) || (is.logical(v) && all(is.na(v))))) {
      stop("pex_settings(): '", nm, "' must be one or more numbers, or NA.", call. = FALSE)
    }
  }
  num_args <- list(cycle_length = cycle_length, n_cycles = n_cycles,
                   discount_costs = discount_costs,
                   discount_effects = discount_effects, wtp = wtp,
                   patients = patients, simulation_seed = simulation_seed, warmup = warmup)
  for (nm in names(num_args)) {
    v <- num_args[[nm]]
    if (!is.numeric(v) || length(v) != 1L) {
      stop("pex_settings(): '", nm, "' must be a single number.", call. = FALSE)
    }
  }
  if (!is.character(currency) || length(currency) != 1L) {
    stop("pex_settings(): 'currency' must be a single string.", call. = FALSE)
  }
  if (length(comparator) != 1L || !is.atomic(comparator)) {
    stop("pex_settings(): 'comparator' must be a single strategy name or NA.",
         call. = FALSE)
  }
  list(
    cycle_length = as.numeric(cycle_length),
    cycle_unit = cycle_unit,
    n_cycles = .pex_as_count(n_cycles),
    discount_costs = as.numeric(discount_costs),
    discount_effects = as.numeric(discount_effects),
    discount_timing = discount_timing,
    discount_steps = discount_steps,
    discount_after = as.numeric(discount_after),
    discount_costs_after = as.numeric(discount_costs_after),
    discount_effects_after = as.numeric(discount_effects_after),
    cycle_after = as.numeric(cycle_after),
    cycle_length_after = as.numeric(cycle_length_after),
    correction = correction,
    transitions = transitions,
    wtp = as.numeric(wtp),
    currency = .pex_utf8(currency),
    comparator = if (is.na(comparator)) NA_character_ else .pex_utf8(as.character(comparator)),
    patients = .pex_as_count(patients),
    simulation_seed = .pex_as_count(simulation_seed),
    accumulate = accumulate,
    patient_rows = patient_rows,
    patient_weight = .pex_utf8(patient_weight),
    constrained = constrained,
    state_item = .pex_utf8(state_item),
    group_item = .pex_utf8(group_item),
    arrival = .pex_utf8(arrival),
    mortality_table = .pex_utf8(trimws(mortality_table)),
    start_age = .pex_utf8(start_age),
    utility_norms = .pex_utf8(trimws(utility_norms)),
    perspective = perspective,
    # The years before a simulation's statistics of resources start (item 136).
    warmup = as.numeric(warmup),
    # The PSA's copula and random number generator (items 227, 232).
    psa_copula = psa_copula,
    psa_copula_df = as.numeric(psa_copula_df),
    psa_rng = psa_rng,
    # A simulation's clock and the date of time 0 (item 221).
    time_unit = time_unit,
    start_date = start_date
  )
}

# The reference cases of HTA bodies (D190): annual discount rates for costs and
# for effects, the currency, the threshold per QALY where the body names one
# (else NA), the discount rates of the scenarios it asks for, and where each
# value comes from. Checked against the bodies' documents in December 2026
# (SMC, IQWiG and ZIN added by D248; nine more bodies by D328).
.pex_hta_presets <- local({
  presets <- data.frame(
    preset = c("nice", "smc", "cda_amc", "icer", "pbac", "has", "iqwig", "zin", "tlv", "c2h",
               "green_book", "hiqa", "htain", "hitap", "conitec", "hira", "noma", "kce",
               "aotmit", "iets"),
    body = c("NICE (England)", "SMC (Scotland)", "CDA-AMC (Canada)", "ICER (United States)",
             "PBAC (Australia)", "HAS (France)", "IQWiG (Germany)", "ZIN (Netherlands)",
             "TLV (Sweden)", "C2H (Japan)", "HM Treasury Green Book (UK public sector)",
             "HIQA (Ireland)", "HTAIn (India)", "HITAP (Thailand)", "Conitec (Brazil)",
             "HIRA (South Korea)", "NOMA (Norway)", "KCE (Belgium)", "AOTMiT (Poland)",
             "IETS (Colombia)"),
    discount_costs = c(0.035, 0.035, 0.015, 0.03, 0.05, 0.025, 0.03, 0.03, 0.03, 0.02, 0.03,
                       0.04, 0.03, 0.03, 0.05, 0.045, 0.04, 0.03, 0.05, 0.05),
    discount_effects = c(0.035, 0.035, 0.015, 0.03, 0.05, 0.025, 0.03, 0.015, 0.03, 0.02,
                         1.03 / 1.02 - 1, 0.04, 0.03, 0.03, 0.05, 0.045, 0.04, 0.015, 0.035,
                         0.05),
    currency = c("GBP", "GBP", "CAD", "USD", "AUD", "EUR", "EUR", "EUR", "SEK", "JPY", "GBP",
                 "EUR", "INR", "THB", "BRL", "KRW", "NOK", "EUR", "PLN", "COP"),
    wtp = c(25000, 25000, NA, 100000, NA, NA, NA, NA, NA, 5000000, NA,
            20000, NA, 160000, 40000, NA, 275000, NA, 270624, NA))
  # Rates that change after some years (D249, D261): France's falls after 30
  # years; the Green Book's and Norway's in two steps. The Green Book's health
  # effects' value rises 2% a year, which is discounting them at
  # (1 + r) / 1.02 - 1.
  after <- list(
    has = list(years = 30, costs = 0.015, effects = 0.015),
    green_book = list(years = c(30, 75), costs = c(0.025, 0.0225),
                      effects = c(1.025, 1.0225) / 1.02 - 1),
    noma = list(years = c(40, 75), costs = c(0.03, 0.02), effects = c(0.03, 0.02)))
  part <- function(x) {
    I(lapply(presets$preset, function(p) if (is.null(after[[p]])) numeric(0) else after[[p]][[x]]))
  }
  presets$after_years <- part("years")
  presets$after_costs <- part("costs")
  presets$after_effects <- part("effects")
  scenario_rates <- list(
    nice = 0.015, smc = c(0, 0.06), cda_amc = c(0.03, 0), icer = numeric(0),
    pbac = c(0.035, 0), has = c(0.045, 0), iqwig = c(0, 0.05), zin = 0, tlv = c(0, 0.05),
    c2h = numeric(0), green_book = numeric(0), hiqa = c(0, 0.03, 0.05, 0.1),
    htain = c(0, 0.05), hitap = c(0, 0.06), conitec = 0, hira = c(0, 0.03), noma = numeric(0),
    kce = c(0, 0.03, 0.05), aotmit = 0, iets = c(0, 0.035, 0.07, 0.12))
  stopifnot(identical(names(scenario_rates), presets$preset))
  presets$scenario_rates <- I(unname(scenario_rates))
  presets$source <- c(
    paste("NICE health technology evaluations manual (2022, reviewed March 2026): 3.5% a",
          "year; 1.5% only in exceptional cases. Threshold 25,000 to 35,000 GBP per QALY",
          "from 2026 (the lower end is set)."),
    paste("SMC, Guidance to submitting companies for completion of the New Product",
          "Assessment Form (October 2026, for submissions from January 2027), section 6.11:",
          "3.5% a year on costs and benefits; when results are sensitive to it, the rate",
          "varied between 0% and 6%. SMC has no fixed upper threshold and notes NICE's",
          "25,000 to 35,000 GBP per QALY (the lower end is set)."),
    paste("Guidelines for the Economic Evaluation of Health Technologies: Canada, 4th",
          "edition (2017): 1.5% a year, with 0% and 3% as sensitivity analyses. No stated",
          "threshold."),
    paste("ICER reference case: 3% a year. Health-benefit price benchmarks at 100,000 to",
          "150,000 USD per QALY (the lower end is set)."),
    paste("PBAC Guidelines, section 3A.1: 5% a year, with 3.5% and 0% as sensitivity",
          "analyses; a lower rate was under review in 2026. No stated threshold."),
    paste("HAS, Choices in methods for economic evaluation (2020), guideline 7: 2.5% a year",
          "for time horizons under 30 years; beyond, 'the rate gradually decreases to a floor",
          "level set at 1.5%' (set as 1.5% after 30 years, which the average rate approaches",
          "gradually; a simulation keeps 2.5%), with 4.5% and 0% as sensitivity analyses. No",
          "stated threshold."),
    paste("IQWiG General Methods, version 8.0 (19 December 2025), section 4.8: an",
          "identical constant rate of 3% a year after the first year, with 0% and 5% in",
          "sensitivity analyses (and 3% for costs with 1.5% for benefits as another). No",
          "threshold: IQWiG compares interventions on the efficiency frontier."),
    paste("Zorginstituut Nederland, Guideline for economic evaluations in healthcare (2024",
          "version), section 4.2: 3% a year for costs and 1.5% for effects, with a scenario",
          "without discounting (section 4.7.2.3). No single threshold: a reference value",
          "by the burden of disease (report 'Kosteneffectiviteit in de praktijk')."),
    paste("TLV's general guidelines for economic evaluations (TLVAR 2003:2, amended 2017):",
          "3% a year, with 0% and 5% as sensitivity analyses. No stated threshold."),
    paste("C2H guideline for cost-effectiveness evaluations (version 2.0, 2019): 2% a year.",
          "Prices are adjusted above 5 million JPY per QALY (the value set)."),
    paste("HM Treasury, Green Book supplementary guidance: discounting (updated 28 October",
          "2026), paragraphs 3.8 and 3.9: forward rates of 3.00% for years 1 to 30, 2.50% for",
          "years 31 to 75 and 2.25% for years 76 to 125 (kept after year 125, which the Green",
          "Book does not discount). For public sector appraisal, not an HTA body. Its health",
          "discount rate was removed: the value of health effects rises 2% a year, which is",
          "the same as discounting them at about 0.98%, 0.49% and 0.25%. No threshold."),
    paste("HIQA, National Guidelines for the Economic Evaluation of Health Technologies in",
          "Ireland, version 2.0 (March 2025), Table 1.1 and section 2.14: 4% a year on costs",
          "and outcomes, varied between 0% and 10% and by 1% either way. Ireland has no stated",
          "threshold; results give the probability of cost effectiveness at 20,000 and 45,000",
          "EUR per QALY (the lower is set)."),
    paste("Department of Health Research, Health Technology Assessment in India: A Manual",
          "(October 2018), chapter 16, the HTAIn reference case (kept by the 2023 Indian",
          "reference case): 3% a year on costs and outcomes, varied from 0% to 5%. No formal",
          "threshold (1 times GDP per capita is suggested until one is set)."),
    paste("Guideline for Health Technology Assessment in Thailand, updated edition 2019",
          "(published 2021), section 5.6: 3% a year on costs and outcomes, varied from 0% to",
          "6% (for horizons over 30 years, also outcomes discounted 2.5 points below costs);",
          "section 6.3.3: the threshold of 160,000 THB per QALY."),
    paste("Brazilian Ministry of Health, Methodological guideline for economic evaluation in",
          "health, 3rd edition (2026), item 5.1.7: 5% a year on costs and effects, with an",
          "undiscounted scenario; section 2.9: Conitec's reference threshold of 40,000 BRL per",
          "QALY (up to three times that in specified situations)."),
    paste("HIRA, Guidelines for economic evaluation of pharmaceuticals (revised 20 January",
          "2021), section 2-5: 4.5% a year on costs and outcomes, with 0% and 3% as",
          "sensitivity analyses. No stated threshold."),
    paste("Norwegian Medical Products Agency, Submission guideline for single technology",
          "assessments of medical products (updated 8 December 2026), section 11.8: 4% a year",
          "for years 0 to 39, 3% for years 40 to 74 and 2% from year 75 (Ministry of Finance",
          "circular R-109). The thresholds in use run from 275,000 to 825,000 NOK per QALY by",
          "severity (the agency's report of 5 January 2026; the lower end is set)."),
    paste("KCE Reports 183C, Belgian guidelines for economic evaluations and budget impact",
          "analyses, second edition (2012), guideline 12: 3% a year for costs and 1.5% for",
          "health effects, with scenarios at 3%, 0% and 5% for both. Belgium applies no",
          "threshold."),
    paste("AOTMiT, HTA guidelines version 4.0 (24 November 2026), section 6.8: 5% a year on",
          "costs and 3.5% on outcomes, with 0% for both as a sensitivity analysis. The",
          "threshold is set by law at 3 times GDP per capita: 270,624 PLN per QALY from the",
          "statistics office's notice of 29 October 2026 (3 x 90,208, calculated here; it",
          "changes each autumn)."),
    paste("IETS, Manual for economic evaluations in health (2014), section 2.4: 5% a year on",
          "costs and outcomes, with 0%, 3.5%, 7% and 12% as sensitivity analyses. No threshold",
          "in pesos: ICERs are compared with 1 and 3 times GDP per capita."))
  presets
})

#' Reference cases of HTA bodies
#'
#' `pex_hta_presets()` lists the reference cases PExEasy knows: each body's
#' annual discount rates for costs and for effects, its currency, its
#' threshold per QALY where it names one, the discount rates of the scenarios
#' it asks for, and the document each value comes from. `pex_apply_preset()`
#' gives a model a body's discount rates, currency and threshold.
#'
#' The values were checked against each body's document in December 2026.
#' Guidelines change: check the current one before a submission. A body that
#' names no threshold leaves the model's willingness to pay as it is (in the
#' new currency, so check it). Where a body names a range, its lower end is
#' set; Ireland names no threshold but asks for results at 20,000 and 45,000
#' EUR per QALY (the lower is set), and Poland's threshold, 3 times GDP per
#' capita by law, changes each autumn. France's rate, which falls after 30
#' years, the UK Green Book's, which falls after 30 and 75 years, and Norway's,
#' which falls after 40 and 75 years, give a Markov or partitioned survival
#' model `discount_after` and the later rates (D249, D261); a simulation keeps
#' the first rate. The Green Book (2026) no longer
#' has a discount rate of its own for health: the value of health effects
#' rises 2% a year, which is the same as discounting them at
#' \eqn{(1 + r) / 1.02 - 1} for each rate \eqn{r} of costs. The scenarios'
#' rates can be added with [pex_add_discount_scenarios()].
#'
#' @param model A `pex_model`.
#' @param preset The `preset` of a row of `pex_hta_presets()`, such as
#'   `"nice"`.
#'
#' @return `pex_hta_presets()`: a data frame with columns `preset`, `body`,
#'   `discount_costs`, `discount_effects`, `currency`, `wtp` (`NA` where the
#'   body names no threshold), `after_years`, `after_costs` and
#'   `after_effects` (lists of the years after which the rates change and the
#'   rates after each change, empty where they do not change; D249, D261),
#'   `scenario_rates` (a list of rates) and `source`. `pex_apply_preset()`:
#'   the model with the preset's settings.
#' @seealso [pex_settings()], [pex_add_discount_scenarios()]
#' @export
#'
#' @examples
#' pex_hta_presets()[, c("preset", "body", "discount_costs", "currency", "wtp")]
#' m <- pex_apply_preset(pex_example("hiv"), "cda_amc")
#' m$settings[c("discount_costs", "discount_effects", "currency", "wtp")]
pex_hta_presets <- function() .pex_hta_presets

#' @rdname pex_hta_presets
#' @export
pex_apply_preset <- function(model, preset) {
  model <- .pex_read_model(model, "pex_apply_preset")
  presets <- .pex_hta_presets
  if (!is.character(preset) || length(preset) != 1L || !preset %in% presets$preset) {
    stop("pex_apply_preset(): 'preset' must be one of ",
         paste(.pex_q(presets$preset), collapse = ", "), ".", call. = FALSE)
  }
  row <- presets[presets$preset == preset, ]
  x <- unclass(model)
  x$settings$discount_costs <- row$discount_costs
  x$settings$discount_effects <- row$discount_effects
  # Rates that fall after some years (D249, D261) are for cohort models; a
  # simulation keeps the first rate.
  after <- row$after_years[[1L]]
  if (model$type == "des" || length(after) == 0L) {
    x$settings$discount_after <- NA_real_
    x$settings$discount_costs_after <- NA_real_
    x$settings$discount_effects_after <- NA_real_
  } else {
    x$settings$discount_after <- after
    x$settings$discount_costs_after <- row$after_costs[[1L]]
    x$settings$discount_effects_after <- row$after_effects[[1L]]
  }
  x$settings$currency <- row$currency
  if (!is.na(row$wtp)) x$settings$wtp <- row$wtp
  .pex_as_model(x)
}

# Like match.arg(), with an error message that names the setting.
.pex_match_arg <- function(x, arg, fn = "pex_settings") {
  choices <- .pex_choices[[arg]]
  if (identical(x, choices)) return(choices[1L])
  if (!is.character(x) || length(x) != 1L || !x %in% choices) {
    stop(fn, "(): '", arg, "' must be one of ",
         paste(.pex_q(choices), collapse = ", "), ".", call. = FALSE)
  }
  x
}

.pex_as_count <- function(x) {
  x <- as.numeric(x)
  if (is.finite(x) && x == round(x) && abs(x) <= .Machine$integer.max) {
    as.integer(x)
  } else {
    x
  }
}

#' Analysis settings saved with a PExEasy model
#'
#' Collects the choices made on the analysis pages of the app, which are
#' saved with the model so that opening it again brings them back: the
#' probabilistic analysis and its scenario, the threshold and two-way
#' analyses, the population of the value of information, the cost categories
#' of the budget impact and the repeated runs of a simulation. They change no
#' result of the model. In R they are what the app shows and
#' what [pex_to_r_script()] passes to the analyses; the analysis functions
#' keep their own arguments and defaults.
#'
#' A missing value (`NA`) is a blank box in the app, which means what the
#' app does with it, as described for each argument. Ranges are checked
#' when an analysis is run, as in the app. A saved name that is not in the
#' model (a parameter or strategy removed since) is not shown in the app and
#' is kept until another is chosen.
#'
#' @param psa_samples Number of samples of the probabilistic analysis (the
#'   app runs 10 to 20,000).
#' @param psa_seed Random seed of the probabilistic analysis; `NA` sets no
#'   seed, so each run draws other samples.
#' @param wtp_max Highest willingness to pay per QALY of the acceptability
#'   and expected loss curves (the app uses 100,000 when it is missing or
#'   not above 0).
#' @param threshold_parameter,threshold_strategy The parameter and the
#'   strategy of the threshold analysis ([pex_threshold()]); `NA` uses the
#'   first parameter and the first strategy that is not the comparator.
#' @param threshold_low,threshold_high The range searched; `NA` uses the
#'   parameter's DSA low or high value.
#' @param twoway_x,twoway_y The two parameters of the two-way analysis
#'   ([pex_twoway()]); `NA` uses the first and the second parameter.
#' @param twoway_x_low,twoway_x_high,twoway_y_low,twoway_y_high Their
#'   ranges; `NA` uses the parameter's DSA low or high value.
#' @param twoway_grid Number of values of each parameter of the two-way
#'   analysis (the app offers 21, 31 and 51).
#' @param population_people People who start treatment each year, for the
#'   value of information of a population ([pex_population()]); `NA` gives
#'   values per person.
#' @param population_years Years over which the decision applies.
#' @param population_discount Annual discount rate of the population, e.g.
#'   `0.035` for 3.5%; `NA` uses the model's discount rate for costs (the
#'   scenario's, for the PSA of a scenario in the app).
#' @param budget_categories Names of the cost categories of the budget
#'   impact ([pex_budget_impact()]); `NULL` includes them all.
#' @param replicate_runs Number of runs of the repeated runs of a simulation
#'   ([pex_replicate()]).
#' @param replicate_patients Numbers of patients of the repeated runs;
#'   `NULL` uses the model's number of patients.
#' @param psa_scenario Name of the scenario whose probabilistic analysis the
#'   app runs ([pex_run_psa()]); `NA` runs that of the base case.
#' @param psa_sampling How the probabilistic analysis draws its samples:
#'   `"random"` (simple Monte Carlo), `"latin"` (a Latin hypercube),
#'   `"sobol"` (randomly shifted Sobol points) or `"antithetic"` (mirrored
#'   pairs); see [pex_sample_parameters()].
#' @param psa_target_se A target for the Monte Carlo standard error of the
#'   mean incremental net monetary benefit: with a number, the app's PSA, and
#'   the R script's, takes as many samples as it needs, starting from
#'   `psa_samples` ([pex_run_psa()]'s `target_se`); `NA` runs `psa_samples`.
#' @param decimal_mark The decimal mark of the app's tables, pasted numbers and
#'   imports: `"."` (0.5) or `","` (0,5); numbers are stored the same either way
#'   (item 135).
#' @param general_qalys The expected QALYs of the general population of the
#'   same age and sex over the rest of their lives, discounted as the model's,
#'   for the severity of the condition ([pex_severity()]); `NA` gives no
#'   severity weight.
#'
#' @return A list of analysis settings, for the `analysis_settings` argument
#'   of [pex_model()].
#' @seealso [pex_model()], [pex_to_json()]
#' @export
#'
#' @examples
#' m <- pex_example("hiv")
#' m$analysis_settings <- pex_analysis_settings(psa_samples = 5000,
#'                                              threshold_parameter = "rr_comb")
#' # The R script runs the PSA with 5,000 samples and the threshold analysis
#' cat(grep("psa <-|threshold <-", strsplit(pex_to_r_script(m), "\n")[[1]],
#'          value = TRUE), sep = "\n")
pex_analysis_settings <- function(psa_samples = 1000, psa_seed = 12345, wtp_max = 100000,
                                  threshold_parameter = NA, threshold_strategy = NA,
                                  threshold_low = NA, threshold_high = NA,
                                  twoway_x = NA, twoway_x_low = NA, twoway_x_high = NA,
                                  twoway_y = NA, twoway_y_low = NA, twoway_y_high = NA,
                                  twoway_grid = 31, population_people = NA,
                                  population_years = 10, population_discount = NA,
                                  budget_categories = NULL, replicate_runs = 20,
                                  replicate_patients = NULL, psa_scenario = NA,
                                  psa_sampling = "random", general_qalys = NA,
                                  psa_target_se = NA, decimal_mark = ".") {
  number <- function(v, arg, count = FALSE) {
    if (length(v) != 1L || !(is.numeric(v) || (is.logical(v) && is.na(v)))) {
      stop("pex_analysis_settings(): '", arg, "' must be a single number or NA.",
           call. = FALSE)
    }
    if (count) .pex_as_count(v) else as.numeric(v)
  }
  name <- function(v, arg) {
    if (length(v) != 1L || !(is.character(v) || (is.logical(v) && is.na(v)))) {
      stop("pex_analysis_settings(): '", arg, "' must be a single name or NA.", call. = FALSE)
    }
    if (is.na(v) || !nzchar(v)) NA_character_ else .pex_utf8(as.character(v))
  }
  # A JSON file writes no categories as [], which reads back as list().
  if (is.list(budget_categories) && length(budget_categories) == 0L) {
    budget_categories <- character(0)
  }
  if (!is.null(budget_categories) && (!is.character(budget_categories) ||
                                      anyNA(budget_categories))) {
    stop("pex_analysis_settings(): 'budget_categories' must be the names of cost ",
         "categories, or NULL for all of them.", call. = FALSE)
  }
  # A JSON file's [] reads back as list(), which gives NULL, and a list of
  # single numbers gives their vector. Numbers that are not finite are
  # refused, as a file would write them as null.
  if (is.list(replicate_patients)) {
    replicate_patients <- if (all(lengths(replicate_patients) == 1L)) {
      unlist(replicate_patients)
    } else {
      NA
    }
  }
  if (!is.null(replicate_patients) && (!is.numeric(replicate_patients) ||
                                       length(replicate_patients) == 0L ||
                                       !all(is.finite(replicate_patients)))) {
    stop("pex_analysis_settings(): 'replicate_patients' must be numbers of patients, or ",
         "NULL for the model's number.", call. = FALSE)
  }
  list(
    psa_samples = number(psa_samples, "psa_samples", count = TRUE),
    psa_seed = number(psa_seed, "psa_seed", count = TRUE),
    wtp_max = number(wtp_max, "wtp_max"),
    threshold_parameter = name(threshold_parameter, "threshold_parameter"),
    threshold_strategy = name(threshold_strategy, "threshold_strategy"),
    threshold_low = number(threshold_low, "threshold_low"),
    threshold_high = number(threshold_high, "threshold_high"),
    twoway_x = name(twoway_x, "twoway_x"),
    twoway_x_low = number(twoway_x_low, "twoway_x_low"),
    twoway_x_high = number(twoway_x_high, "twoway_x_high"),
    twoway_y = name(twoway_y, "twoway_y"),
    twoway_y_low = number(twoway_y_low, "twoway_y_low"),
    twoway_y_high = number(twoway_y_high, "twoway_y_high"),
    twoway_grid = number(twoway_grid, "twoway_grid", count = TRUE),
    population_people = number(population_people, "population_people"),
    population_years = number(population_years, "population_years", count = TRUE),
    population_discount = number(population_discount, "population_discount"),
    budget_categories = if (!is.null(budget_categories)) .pex_utf8(unname(budget_categories)),
    replicate_runs = number(replicate_runs, "replicate_runs", count = TRUE),
    replicate_patients = if (!is.null(replicate_patients)) as.numeric(unname(replicate_patients)),
    psa_scenario = name(psa_scenario, "psa_scenario"),
    psa_sampling = if (is.character(psa_sampling) && length(psa_sampling) == 1L &&
                       psa_sampling %in% .pex_choices$sampling) {
      psa_sampling
    } else {
      stop("pex_analysis_settings(): 'psa_sampling' must be \"random\" or \"latin\".",
           call. = FALSE)
    },
    general_qalys = number(general_qalys, "general_qalys"),
    psa_target_se = number(psa_target_se, "psa_target_se"),
    # The decimal mark of the app's tables and pasted numbers (item 135).
    decimal_mark = if (identical(decimal_mark, ".") || identical(decimal_mark, ",")) {
      decimal_mark
    } else {
      stop("pex_analysis_settings(): 'decimal_mark' must be \".\" or \",\".", call. = FALSE)
    }
  )
}

# Text with a decimal comma read as a number (item 135): with the mark ",", a
# comma in text that has no point becomes a point, so "0,5" is 0.5 and "0.5"
# stays 0.5; text with both marks, as "1.234,5", is no number.
.pex_decimal_text <- function(x, mark = ".") {
  if (!identical(mark, ",") || !is.character(x)) return(x)
  both <- grepl(",", x, fixed = TRUE) & grepl(".", x, fixed = TRUE)
  out <- sub(",", ".", x, fixed = TRUE)
  out[both] <- "not a number"
  out
}

# The cost categories of the budget impact, in the model's order: the saved
# ones that exist; all of them when none is saved (NULL), when none of the
# saved ones exists any more, or when there is only one, which has no box to
# tick in the app.
.pex_budget_choice <- function(saved, categories) {
  if (is.null(saved) || length(categories) <= 1L) return(categories)
  chosen <- intersect(categories, saved)
  if (length(chosen) == 0L && length(saved) > 0L) categories else chosen
}

# The units of the costs in the states (D178): a cost per cycle, or a cost per
# year that models with cycles multiply by the cycle length.
# The weight of each cost category in the costs counted (D278): 1, or 0 for
# a category of society's perspective when the model takes the payer's.
.pex_cat_weights <- function(model) {
  persp <- if (model$type == "des") {
    # A simulation's cost outcomes (L38), in the order of .pex_cost_names().
    oc <- model$outcomes
    is_cost <- oc$kind %in% "cost"
    if (is.null(oc$perspective)) rep("payer", sum(is_cost)) else oc$perspective[is_cost]
  } else {
    model$cost_categories$perspective %||% rep("payer", nrow(model$cost_categories))
  }
  if (identical(model$settings$perspective, "societal")) return(rep(1, length(persp)))
  as.numeric(!persp %in% "societal")
}

.pex_cost_unit_names <- c("cycle", "year")

# Each cost category's unit: "year", or "cycle", which a blank or a missing
# column means.
.pex_cost_units <- function(model) {
  unit <- model$cost_categories$unit
  if (is.null(unit)) unit <- character(nrow(model$cost_categories))
  .pex_cost_unit_names[(unit %in% "year") + 1L]
}

# The names of a model's costs, the categories of its budget impact: its cost
# categories, or a simulation's cost outcomes (D168).
.pex_cost_names <- function(model) {
  if (model$type == "des") {
    model$outcomes$variable[model$outcomes$kind %in% "cost"]
  } else {
    model$cost_categories$name
  }
}

#' Create a PExEasy model
#'
#' Builds the specification of a Markov cohort model, a partitioned survival
#' model or a patient-level simulation. All tables are data frames with one
#' row per item, the same structure
#' the PExEasy app edits and saves as JSON. The function only normalizes the
#' inputs; use [pex_validate()] to check the model and [pex_run()] to run it.
#'
#' Formulas (in `calculations`, `transitions`, `curves`, `initial_shares`,
#' `state_values`, `entry_values` and `start_values`) use R syntax restricted
#' to arithmetic,
#' comparisons, `exp()`, `log()`, `sqrt()`, `abs()`, `min()`, `max()`,
#' `round()`, `ifelse()`, the density, distribution and quantile functions of
#' the normal, lognormal, gamma, beta, Weibull, exponential, logistic,
#' uniform, binomial and Poisson distributions as in R (`dnorm()`, `pnorm()`,
#' `qnorm()`, `qgamma()` and so on; their `lower.tail`, `log` and `log.p`
#' only as `TRUE` or `FALSE`), such as `plogis(b0 + b_age * age)` for the
#' probability from a logit, the helpers in [rate_to_prob()],
#' `lookup(table, x)` (the value of the largest key at or below `x`) and
#' `lookup_linear(table, x)` (read between the keys by straight lines, the
#' last value beyond the last key), each with a third argument for a table
#' with a second key, such as `lookup(life, age, sex)`. They can refer to
#' parameters,
#' calculations and the time variables `cycle` (1, 2, ...), `time` (years at
#' the start of the cycle) and `cycle_length` (years).
#'
#' `waning_hr(base_hr, time_on_tx, start, duration, type = "linear")` is a
#' hazard ratio that wanes, as [waning_hr()]: `base_hr` until
#' `start`, then moving to 1, which it reaches at `start + duration`,
#' linearly (`"linear"`), linearly on the log scale (`"exponential"`) or at
#' once at `start` (`"instant"`); the type, in quotes, is the only text
#' formulas take. In a cycle, read it at the middle of the cycle, as in
#' `apply_hr(p, waning_hr(hr, time + cycle_length / 2, 3, 2))`: an effect
#' that stops at year 3 then stops in the cycle that starts at year 3, and a
#' linear waning takes about the cycle's mean hazard ratio. Read at `time`,
#' the start of the cycle, an effect lasts a cycle longer.
#'
#' The transitions from a state and its state values can also depend on the
#' time spent in the state: `cycle_in_state` is 1 in the first cycle in the
#' state, 2 in the second, and so on, and `time_in_state` is
#' `(cycle_in_state - 1) * cycle_length` years. People who arrive in a state
#' are in their first cycle there in the next cycle, the starting cohort is in
#' its first cycle, and leaving the state and coming back starts the count
#' again. A state whose formulas use either variable, directly or through
#' calculations, in any strategy, is split into tunnel states, one per cycle
#' spent in it (up to its `max_cycle_in_state`); results are reported for the
#' state as a whole. Entry values cannot use these variables.
#'
#' A strategy can start with shares of its own in `initial_shares`, such as
#' the outcomes of a test or of surgery before the cohort enters the Markov
#' model: a formula for each state, with `C` (or `#`) in one row for 1 minus
#' the others; a state without a row starts with none. A strategy without
#' rows starts with the `initial` column of `states`. The formulas are
#' evaluated once for each run before the first cycle, so the sensitivity
#' analyses vary them, and cannot use `cycle`, `time`, `cycle_in_state` or
#' `time_in_state`, directly or through calculations. The starting cohort
#' does not count as entering its states, so it has no values on entry, as
#' with `states`. Partitioned survival models and simulations do not use
#' `initial_shares`.
#'
#' One-off costs and QALYs counted at the start, such as an operation that
#' starts a strategy, go in `start_values`: for each strategy and state, the
#' value per person who starts in the state. They are counted once, for the
#' starting shares (at time 0 in a partitioned survival model), without
#' discounting or within-cycle correction, and are included in cycle 1 of the
#' results by cycle. Like the starting shares, they are evaluated once for
#' each run, so the sensitivity analyses vary them, and cannot use `cycle`,
#' `time`, `cycle_in_state` or `time_in_state`. Values on entry count the
#' people who enter a state during the model instead. Simulations do not use
#' `start_values`.
#'
#' With `type = "psm"`, a partitioned survival model, the share of the cohort
#' in each state comes from survival curves instead of transitions. For each
#' strategy and each alive state, `curves` gives a formula of `time` (years
#' since the start) for the share of the cohort in that state or in an alive
#' state listed before it in `states`. With the states progression-free,
#' progressed and dead, the curve of progression-free is the progression-free
#' survival (PFS) and that of progressed the overall survival (OS), so that
#' progressed is OS - PFS and dead is 1 - OS; [surv_weibull()] and the other
#' `surv_*()` functions give such curves. The curves are evaluated at the
#' start (`time` 0) and at the end of each cycle, where `cycle` is the number
#' of cycles completed; a curve above the curve of a later state is lowered
#' to it, with a warning, so that no share is negative.
#'
#' A curve can also be built cycle by cycle with `surv_from_tp(p)`, which is
#' 1 at time 0 and, at the end of cycle t, the product of `1 - p` over the
#' cycles 1 to t. `p`, the probability of leaving the curve in a cycle, is
#' evaluated as transitions are: in each cycle, with `cycle` the cycle and
#' `time` the years at its start. Built from a curve's own probabilities, it
#' is the curve: `surv_from_tp(tp_weibull(time, cycle_length, shape, scale))`
#' is `surv_weibull(time, shape, scale)` at every cycle boundary, and with
#' `apply_hr()` the curve to the power of the hazard ratio. The rest of the
#' formula is evaluated at the cycle boundaries, so
#' `surv_from_tp(max(tp_weibull(time, cycle_length, shape, scale), p_gp))`
#' keeps the hazard at or above that of the general population (`p_gp`, a
#' cycle's probability of death, for example from a life table read with
#' `lookup()` and made a cycle's with [rescale_prob()]),
#' `surv_weibull(time, shape, scale) * surv_from_tp(p_gp)` adds it (relative
#' survival) and `min(surv_weibull(time, shape, scale), surv_from_tp(p_gp))`
#' caps the curve at the population's survival; `waning_hr()` in `p` lets a
#' treatment's effect wane. Only the curves of a partitioned survival model
#' can use `surv_from_tp()`, and a `p` below 0 or above 1 stops the run.
#'
#' Values are evaluated per cycle, as in
#' a Markov model. The model needs exactly one dead state; values on entry
#' are possible only for it (they count the new deaths: the curves do not say
#' who enters the other states), and no formula can use `cycle_in_state` or
#' `time_in_state`. The curves at time 0 give the starting shares, so the
#' `initial` column of `states` is not used. A Markov model ignores `curves`
#' and a partitioned survival model ignores `transitions`, so a model keeps
#' both when its type changes.
#'
#' With `type = "des"`, a patient-level simulation (a discrete event
#' simulation), each of `patients` simulated people goes through each
#' strategy, and PExEasy's simulation engine (adapted from WARDEN) runs the
#' model: see
#' [pex_settings()] for its settings. Time is in years. `items` are values
#' each run, each patient or each patient in each strategy has; `events` can
#' happen to a patient; `reactions` say when events happen and what changes
#' when they do; `outcomes` say which items are costs, utilities (QALYs per
#' year) or other values, counted over time or once at an event. Life years
#' are the time over which values count, up to the patient's last event (see
#' `accumulate` in [pex_settings()]). A formula of an item or
#' a reaction can use parameters, calculations, items defined before it (run
#' items before patient items, those before items of a patient in a
#' strategy) and the built-in names `patients` (the number of patients),
#' `run` (the PSA sample, 1 otherwise), `patient` (1, 2, ...), `strategy`
#' (its name, as text), and in reactions to events `time` (years since the
#' start) and `previous_time` (the time of the patient's previous event). At
#' the start, a formula can use the time of an event that rows above it
#' schedule for every strategy its row is for (`Inf` when none of those rows
#' applied). Besides the functions of other formulas, simulation formulas can
#' use text in quotes, `if (...) a else b`, `&&`, `||`, `x[k]`, `x[[k]]`,
#' `c()`, `rep()`, `seq()`, `sum()`, `length()`, `unlist()`, random numbers
#' such as `rexp()` and `runif()`, quantile and distribution functions such as
#' `qexp()`, [draw_tte()] and, in reactions to events,
#' `get_event("name")` (the time an event is scheduled for),
#' `has_event("name")` and `next_event_time()` (the time of the patient's
#' next event; an error in the reaction to the last one, such as death). A
#' call of `draw_tte()` is checked before the run: its distribution, the
#' coefficients the distribution needs and uses, the arguments after
#' `coef3`, which take their full names (`beta_tx`, `seed`), and the numbers
#' written in the formula. `"poisgamma"` (and [rpoisgamma()]) draws
#' the times of a patient's recurring events up to `obs_time`, 1 unless it
#' is given, as a list, whose times `unlist()` reads (`return_ind_rate` and
#' `return_df`, which make it return more, are refused):
#' `unlist(draw_tte(1, "poisgamma", rate, obs_time = 100))`, as does `[[1]]`
#' for one draw; [pex_validate()] warns of a draw without `obs_time`.
#' `qtimecov(luck, a, b, dist, dt, max_time, start_time)` gives the time to an
#' event whose distribution's parameters `a` and `b` are formulas in which `at`
#' is the time: the rate of `"exp"` (no `b`); the shape and rate of `"gamma"`;
#' the mean and standard deviation of the log of the time for `"lnorm"`; the
#' mean and standard deviation of `"norm"`; the shape and scale of `"weibull"`
#' and `"llogis"`; the shape and scale of `"weibullPH"`, whose cumulative hazard
#' is `b` times the time to the power `a` (flexsurv's), so a hazard ratio
#' multiplies `b`; the shape and rate of `"gompertz"` (the help of
#' [qtimecov()] does not list `"weibullPH"`, which it takes). Each value must be
#' a finite number: the means of `"lnorm"` and `"norm"` can be any finite
#' number; the rates of `"exp"` and `"gompertz"` and the scale of `"weibullPH"`
#' can be 0 (no hazard until the formula changes it); the others must be above
#' 0, a Gompertz shape too (`qtimecov()` gives no time for a shape of 0 or
#' below), and
#' `luck` must be 0 or more and below 1. They are checked before the run, or as
#' it runs. `qtimecov()` evaluates `a` and `b` at `start_time` and every `dt`
#' years after it and keeps them until the next step, so its time is that of
#' the curve whose `a` and `b` change at the steps: exact where they change only
#' there (such as `dt = 1` from a `start_time` of whole years, for changes at
#' whole years) and closer with a smaller `dt` otherwise. `max_time` and
#' `start_time` are times of the simulation, like `time`: a time after
#' `max_time` comes back as `max_time`.
#' `adj_val(from, to, by, value, discount, vectorized)` gives the average of the
#' formula `value` of the time `at`, evaluated every `by` years from `from` to
#' `to` and weighted by the discounting at the rate `discount`, such as the
#' built-in `discount_effects` (or `discount_costs`): `from` and `to` must each
#' be one finite number (`next_event_time()` gives no time at a patient's last
#' event), `by` a number above 0 and `discount` a rate of 0 or more and below 1,
#' checked before the run, or as it runs; with `vectorized = TRUE`, `value` is
#' evaluated once for all the times, which is faster, and must give one value
#' for each time (`ifelse()` rather than `if`, `pmin()` rather than `min()`),
#' without missing values. `patient_value("name")`
#' is the patient's value in `patient_data`, `paste0()` joins values as text
#' (as in seeds made from the patient and the run) and `NA` is a
#' missing value, such as the time of an event that has not happened yet; an
#' outcome or a time of an event that is missing stops the simulation.
#' Calculations are evaluated once per run and cannot use the built-in
#' names. A simulation does not use states, transitions, curves, state values
#' or entry values, which a model keeps when its type changes.
#'
#' @param name,description Model name and description.
#' @param settings A list from [pex_settings()].
#' @param states Character vector of state names, or a data frame with columns
#'   `name`, `description`, `initial` (proportion of the cohort starting in the
#'   state; defaults to everyone in the first state), `dead` (logical; dead
#'   states do not count towards life years) and `max_cycle_in_state` (for a
#'   state whose formulas use `cycle_in_state` or `time_in_state`, the number
#'   of cycles in the state that are told apart: after it, `cycle_in_state`
#'   stays at that number; `NA`, the default, tracks the whole time
#'   horizon).
#' @param strategies Character vector of strategy names, or a data frame with
#'   `name`, `description` and `excluded` (`TRUE` for a strategy kept in the
#'   model but left out of every analysis: the runs, DSA, PSA, scenarios,
#'   one-, two- and multi-way analyses and subgroups drop it and its rows;
#'   item 126).
#' @param cost_categories Character vector or data frame (`name`,
#'   `description`, `unit`) of cost categories. Defaults to a single category
#'   `"cost"`. `unit` says whether the category's costs in `state_values` are
#'   per cycle (`"cycle"`, the default) or per year (`"year"`); models with
#'   cycles multiply a cost per year by the cycle length. One-off costs and
#'   costs at the start are counted once in either unit.
#' @param natural_outcomes Data frame of outcomes counted in their own units
#'   (D255), such as strokes, hospital stays or cases detected: `name`,
#'   `description`, `unit` (`"cycle"`, the default, or `"year"`: how
#'   `state_values` give them, as for cost categories), `discount` (`TRUE`,
#'   the default: discounted at the effects' rate; `FALSE`: counted as they
#'   are) and `better` (`"fewer"`, the default, or `"more"`). Their names go
#'   in the `value` column of `state_values`, `entry_values` and
#'   `start_values`, and of a tree's `node_values`. [pex_outcomes()] gives
#'   each strategy's total and the cost of each one avoided or gained.
#' @param parameters Data frame of input parameters: `name`, `description`,
#'   `value` (base case), `dist` (`"fixed"`, `"normal"`, `"beta"`, `"gamma"`,
#'   `"lognormal"`, `"uniform"`, `"triangular"`, `"pert"` (beta-PERT),
#'   `"truncnormal"`, `"truncgamma"` and `"trunclognormal"` (a normal, gamma
#'   or lognormal distribution cut at `min` and `max`), `"shiftedgamma"` and
#'   `"shiftedlognormal"` (a gamma or lognormal distribution moved to start at
#'   `min`, with `value` its mean or median and `se` that of the distribution
#'   before the move; item 230), `"dirichlet"`, drawn
#'   with its group of the `dirichlet` table, or `"samples"`, drawn from the
#'   `samples`), `se` (standard error for normal, beta and gamma, and for a
#'   truncated normal or gamma before it is cut; standard error on the log
#'   scale for lognormal, whose `value` is the median, truncated or not),
#'   `min` and `max` (uniform, triangular and PERT, the last two with their
#'   mode at `value`; a truncated distribution's bounds, either left blank
#'   for none), `dsa_low` and `dsa_high` (bounds for deterministic sensitivity
#'   analysis), and `source`, where the value comes from (a study, a database,
#'   an assumption), which the report, the methods and the CHEERS checklist
#'   show.
#' @param calculations Data frame of calculated parameters: `name`,
#'   `description`, `expression`. They may be listed in any order.
#' @param functions Data frame of functions written once and used in many
#'   formulas (item 99): `name`, `arguments` (their names, separated by
#'   commas), `expression` (a formula of the arguments, which can also use
#'   the parameters, calculations and other functions) and `description`. A
#'   call such as `f(a, b)` in a formula of a Markov, partitioned survival or
#'   decision tree model stands for the function's formula with `a` and `b`
#'   in place of its arguments, and is checked as that formula is.
#' @param tables Lookup tables used with `lookup(table, x)`, which returns the
#'   value for the largest key at or below `x`. Either a long data frame with
#'   columns `name`, `x` and `y`, or a named list of data frames with columns
#'   `x` and `y`. An optional column `by` gives a table a second key, such as
#'   sex coded 0 and 1 (item 195): its rows with each value of `by` are a
#'   table of their own, read by `lookup(table, x, by)` with an exact `by`.
#' @param transitions Data frame with `strategy`, `from`, `to`, `expression`
#'   (a formula, or `"C"` / `"#"` for one minus the other probabilities in the
#'   row). Missing transitions are 0.
#' @param state_values Data frame with `strategy`, `state`, `value`,
#'   `expression`: the per-cycle value of each state. `value` is `"utility"`
#'   (annual QALY weight, multiplied by the cycle length) or the name of a
#'   cost category (a cost per cycle, or per year if the category's `unit` is
#'   `"year"`). Missing values are 0.
#' @param entry_values Data frame with `strategy`, `state`, `value`,
#'   `expression`: one-off values applied to people entering a state. `value`
#'   is `"qaly"` (QALYs gained or lost per person entering) or a cost
#'   category.
#' @param scenarios Data frame of scenarios for [pex_run_scenarios()], one row
#'   per change: `scenario` (its name), `input` and `value`. `input` is a
#'   parameter (`value` is its value in the scenario), a calculation (`value`
#'   is its formula, which can use the calculation's own name for its
#'   base-case formula, e.g. `p_sick * 1.2`) or one of the settings
#'   `discount_costs` and `discount_effects` (annual rates, e.g. `0.015`),
#'   `time_horizon` (years, rounded to whole cycles), `correction`,
#'   `discount_timing` and `discount_steps`. Values are stored as text.
#' @param correlations Data frame of correlations between parameters for the
#'   probabilistic analysis, one row per pair: `parameter_1`, `parameter_2`,
#'   `correlation` (strictly between -1 and 1) and, optionally, `kind`:
#'   `"normal"` (the default, a correlation between the parameters' normal
#'   scores) or `"rank"` (a rank correlation, Spearman's, such as spreadsheet
#'   tools for simulation take). Both parameters need a PSA distribution;
#'   parameters in no pair are sampled independently. See
#'   [pex_sample_parameters()] for what each kind means for each
#'   distribution.
#' @param samples For the probabilistic analysis, sets of samples of
#'   parameters, such as the posterior samples of a network meta-analysis,
#'   in a long data frame: `set` (the set's name), `sample` (1, 2, ...),
#'   `parameter` and `value`. Each parameter of a set has one value for each
#'   sample from 1 to the set's last, and a parameter is in one set only. A
#'   parameter whose `dist` is `"samples"` is drawn from its set: in each
#'   sample of the PSA, the parameters of a set take one of its samples
#'   together (see [pex_sample_parameters()]), so they keep their joint
#'   distribution and cannot be in `correlations`. Their `value` is the base
#'   case. [pex_set_samples()] puts a table with a column per parameter into
#'   the model.
#' @param dirichlet For the probabilistic analysis, groups of probabilities
#'   that add up to 1, such as those of all the ways out of a state, drawn
#'   together from a Dirichlet distribution: one row per parameter of a
#'   group, `group` (its name), `parameter` (a parameter whose `dist` is
#'   `"dirichlet"`, in one group only) and `count` (a number above 0, such as
#'   the number of people who made that move in a study). A group has two or
#'   more parameters, whose values are strictly between 0 and 1 and add up to
#'   1 (within 0.001). The values are the means of the draws and the total of
#'   the counts their weight of evidence (see [pex_sample_parameters()]). An
#'   analysis, scenario or subgroup that sets some parameters of a group
#'   shares what they leave of its total among the others, in proportion to
#'   their values in the base case.
#' @param type Model type: `"markov"` (Markov cohort model, from
#'   `transitions`), `"psm"` (partitioned survival model, from `curves`),
#'   `"des"` (patient-level simulation, from `items`, `events`, `reactions`
#'   and `outcomes`) or `"decision_tree"` (decision tree, from `nodes` and
#'   `node_values`; see Details).
#' @param curves Data frame with `strategy`, `state`, `expression`: for a
#'   partitioned survival model, the share of the cohort in each alive state
#'   or an alive state listed before it, as a formula of `time` (see
#'   Details).
#' @param initial_shares Data frame with `strategy`, `state`, `expression`:
#'   for a Markov model, the share of the cohort that starts in each state in
#'   a strategy that does not start as `states` says (see Details).
#' @param start_values Data frame with `strategy`, `state`, `value`,
#'   `expression`: one-off values counted once at the start for the people
#'   who start in a state (see Details). `value` is `"qaly"` or a cost
#'   category.
#' @param observed Data frame of observed survival to compare the model with,
#'   such as the Kaplan-Meier estimates of a trial, one row per point:
#'   `strategy`, `curve` (`"Overall survival"`, also when empty or written
#'   `"Alive (overall survival)"` as in the survival tables, or in a
#'   partitioned survival model an alive state, for the curve of that state
#'   or an earlier one), `time` (years since the start) and `survival` (a
#'   share between 0 and 1). The data change no result: [pex_plot_survival()]
#'   draws them and [pex_compare_observed()] compares the model with them.
#'   [pex_validate()] reports rows that cannot be used, which are left out.
#' @param constraints Data frame of orders that every PSA sample keeps, one
#'   row per pair of parameters: `lower` and `upper`, such as the utility of
#'   a worse state and of a better one, for `lower` at most `upper` (item
#'   123). A sample that breaks one is drawn again with all its drawn
#'   parameters, so the samples come from the parameters' joint distribution
#'   restricted to the orders ([pex_sample_parameters()]). The base case must
#'   keep them; parameters drawn from sets of samples cannot be in them.
#' @param expected Data frame of results the model is expected to give, kept
#'   with it as checks to rerun after every change (item 128): `strategy`,
#'   `outcome` (`"cost"`, `"qaly"`, `"ly"`, the same with `_undisc` for the
#'   undiscounted values, a cost category's name for its discounted cost, or
#'   an outcome in its own units), `value`, `tolerance` (the largest
#'   difference allowed; blank for half a unit in the sixth significant digit)
#'   and `note`. [pex_check_expected()] compares them with the model's results;
#'   [pex_set_expected()] fills them in from the current results. They change
#'   no result.
#' @param parameter_groups Data frame of groups of parameters for the
#'   expected value of partial perfect information, one row per parameter of
#'   a group: `group` (its name) and `parameter`. [pex_evppi()] estimates the
#'   EVPPI of each group of two to 100 parameters with a distribution, what
#'   removing their uncertainty together would be worth (a group of five or
#'   more by Gaussian process regression). The groups change no result;
#'   [pex_validate()] reports those that cannot be used, which are left out.
#' @param budget Data frame of the people who start each strategy in each
#'   year, for [pex_budget_impact()]: `year` (whole years from 1),
#'   `strategy`, `current` (the number of people who start it that year
#'   without the new technology) and `new` (with it). It changes no result;
#'   [pex_validate()] reports rows that cannot be used.
#' @param present The Present page as the modeler designs it (items 218,
#'   238, 239), changing no result: a row per element, in order, with `kind`
#'   `"text"` (a paragraph, `label`), `"input"` (a slider of the parameter
#'   `name`, labelled `label`, from `min` to `max` in steps of `step`, blank
#'   for its DSA range), `"button"` (`name` `"psa"` runs a PSA of `max`
#'   samples, 500 by default; any other `name` applies that scenario) or
#'   `"question"` (a question for stakeholders, `label`, answered in a box or,
#'   with `choices` separated by `;`, by choosing; the answers are saved to a
#'   file). A link to the page alone opens it without the build pages.
#' @param review_notes Reviewers' notes on the model, kept in its file: one row
#'   per note, `section` (the part of the model, as [pex_add_note()] names it),
#'   `row` (the row's name or key), `note`, `reply`, `status` (`"open"`, the
#'   default, or `"resolved"`) and `author`. They change no result.
#' @param price_changes Data frame of changes in costs with the calendar year,
#'   for [pex_budget_impact()] only, such as a price that falls when a patent
#'   ends: `strategy`, `category` (a cost category, or a cost outcome of a
#'   patient-level simulation), `year` (from this year of the budget on) and
#'   `multiplier` (0 or more: the category's costs in that strategy are
#'   multiplied by it, until a later year's row for the same strategy and
#'   category). It changes no other result.
#' @param budget_scenarios Data frame of scenarios of the budget table, for
#'   [pex_budget_impact()]: `scenario` (its name), `year`, `strategy`,
#'   `current` and `new`, as in `budget`. A scenario's rows replace the budget
#'   table's rows of the same year and strategy, and its other rows stay, so
#'   a scenario gives only the people it changes, in the years of the budget
#'   table. It changes no result.
#' @param budget_prevalent Data frame of the people already in a state at the
#'   start of the budget, for [pex_budget_impact()] in a Markov model:
#'   `strategy`, `state` (a state other than death), `current` (the number of
#'   people in it at the start of year 1 without the new technology) and
#'   `new` (with it, when some have moved to it). They follow the model from
#'   that state, from its first cycle and without the values counted at the
#'   start, and their costs count in every year of the budget. It changes no
#'   result.
#' @param calibration_targets Data frame of the targets of a calibration, one
#'   row per target: `strategy`, `state`, `time` (years since the start),
#'   `share` (the share of the strategy's cohort in the state at that time,
#'   from 0 to 1) and `weight` (at least 0; 1 when blank). The targets change
#'   no result: [pex_compare_targets()] compares the model with them,
#'   [pex_plot_calibration()] draws them and [pex_calibrate()] uses them by
#'   default. [pex_validate()] reports rows that cannot be used.
#' @param calibration_parameters Data frame of the parameters that
#'   [pex_calibrate()] calibrates by default, one row per parameter:
#'   `parameter`, `lower` and `upper` (its bounds; none when blank) and
#'   `start` (text: blank for the base-case value, or one or more numbers
#'   separated by spaces or semicolons, a search from each; a parameter with
#'   one start keeps it in every search, and the others have the same
#'   number). They change no result; [pex_validate()] reports rows that
#'   cannot be used.
#' @param analysis_settings A list from [pex_analysis_settings()]: the
#'   choices of the app's analysis pages, saved with the model. They change
#'   no result.
#' @param items For a simulation, a data frame of the values patients have:
#'   `name`, `description`, `level` (`"run"`: the same for every patient of a
#'   run; `"patient"`: each patient's own, the same in every strategy;
#'   `"patient_strategy"`, the default: each patient's own in each strategy),
#'   `expression` (a formula; random numbers drawn at the patient levels
#'   differ between patients) and `output` (`TRUE` keeps each patient's last
#'   value in the results; such an item must be one number, `TRUE`, `FALSE`
#'   or `NA`, which the run checks). An item whose formula is
#'   `random_stream(n)` is a stream of n random numbers for each patient,
#'   used in formulas through `draw_n(stream)` (the next number) and
#'   `random_n(stream)` (the last one drawn or set, which must come
#'   first). A stream made for each patient is shared by the strategies,
#'   which draw from it in turn, and one made for each patient in each
#'   strategy holds other numbers in each strategy: numbers the strategies
#'   should share are drawn in items at the patient level, such as
#'   `runif(1)`.
#' @param events For a simulation, the names of the events (two characters
#'   or more), or a data frame with `name` and `description`. When events
#'   happen at the same time, the one listed first happens first.
#' @param reactions For a simulation, a data frame of what happens, one row
#'   per change, in order: `event` (empty for the start of each patient's
#'   simulation), `strategy` (empty for every strategy), `action`
#'   (`"set"` an item to the value of the formula; `"schedule"` an event at
#'   the time of the formula, in years since the start, replacing its time if
#'   it is scheduled; `"change_time"` of a scheduled event; `"remove"` a
#'   scheduled event; `"end"` the patient's simulation, after the other rows
#'   of the event, though its condition is tested where the row is;
#'   `"set_random_n"`: the last number drawn from a random stream, as in a
#'   luck adjustment; `"release"` a unit of a resource, see `resources`;
#'   `"signal"` the event `target` to the other patients of the patient's
#'   group still in the simulation, after the delay of the formula, 0 if it
#'   is empty, replacing any time they had for it: see `group_item` in
#'   [pex_settings()]),
#'   `target` (the item, event, stream or resource), `expression` (the
#'   formula) and `condition` (a formula; the row applies only when it is
#'   `TRUE`). At the start only `"set"`, `"schedule"` and `"set_random_n"` can
#'   be used. An event's time is one number (`Inf` if it does not happen), the
#'   number `"set_random_n"` sets is one from 0 to 1, and the arguments of
#'   `luck_adj()` and conditional quantiles (`qcond_exp()` and the
#'   others) are numbers (those of `luck_adj()`'s `prevsurv` and `cursurv` one
#'   or as many as its `luck`), and `condq` is `TRUE` or `FALSE`: a value that
#'   breaks these rules is refused before the run where it is written in the
#'   formula, and otherwise stops the run with a message (in items too).
#' @param outcomes For a simulation, a data frame of the items that are
#'   results: `variable` (an item at the patient or patient-and-strategy
#'   level), `kind` (`"cost"`, `"qaly"` or `"other"`), `accrual`
#'   (`"ongoing"`: a value per year, counted for the time it holds, see
#'   `accumulate` in [pex_settings()]; `"instant"`: counted once at each
#'   event, the value the reactions to that event give it, as it is reset to
#'   0 before them, so a value set at the start never counts; `"cycle"`:
#'   counted once per cycle, for costs and QALYs, with the cycles in items
#'   named after the outcome, `<name>_cycle_l` (the length in
#'   years), `<name>_cycle_starttime` (when the first starts) and
#'   `<name>_max_cycles` (how many; `Inf` for no limit), which are a year,
#'   from time 0 and no limit when there is no such item) and
#'   `description`. Each outcome must be one number (`TRUE` counts as 1)
#'   after the rows of the start and of each event, or the run stops with a
#'   message. Ongoing values are discounted continuously, \eqn{v
#'   (e^{-\rho t_1} - e^{-\rho t_2}) / \rho}{v (exp(-rho t1) - exp(-rho
#'   t2)) / rho} between times \eqn{t_1}{t1} and \eqn{t_2}{t2} with \eqn{\rho
#'   = \log(1 + r)}{rho = log(1 + r)}, instant values as \eqn{v (1 +
#'   r)^{-t}}{v (1 + r)^(-t)}; QALYs and life years use the discount rate of
#'   effects, `"other"` outcomes too. A cost outcome may have a
#'   `perspective`: `"payer"` (the default) or `"societal"`, left out of the
#'   total costs under the payer's perspective (see [pex_settings()]).
#' @param patient_data For a simulation, a data frame of values for each
#'   simulated patient, such as the baseline characteristics of a trial's
#'   patients: `patient` (1, 2, ...), `variable` (a name) and `value` (a
#'   number). Every variable has one value for each patient from 1 to the
#'   last. A formula of an item at the patient or patient-and-strategy level,
#'   or of a reaction, reads the value of the patient being simulated with
#'   `patient_value("variable")`. Simulated patient i has the values of
#'   patient i, so there must be at least as many patients as the simulation
#'   simulates, unless the setting `patient_rows` of [pex_settings()] draws
#'   the simulated patients from them, with or without replacement and
#'   weights. Other types of model keep it unused.
#' @param subgroups Data frame of the subgroups of patients that
#'   [pex_run_subgroups()] runs one by one and pools: `name`, `description`
#'   and `weight`, the subgroup's share of the population (numbers of at
#'   least 0, scaled to add up to 1; every weight blank for equal weights).
#'   [pex_set_subgroups()] writes this section and the next from a table with
#'   a row per subgroup.
#' @param subgroup_values Data frame of what each subgroup changes:
#'   `subgroup`, `input` and `value`, as text, as in `scenarios`: a number
#'   for a parameter, a formula for a calculation, in which the
#'   calculation's own name stands for its base-case formula. In a model
#'   with cycles, the input `time_horizon` gives the subgroup a time horizon
#'   of its own, in years, rounded to whole cycles, such as a lifetime
#'   horizon that follows its age; the subgroups share the other settings.
#'   The subgroups change no result of the model;
#'   [pex_validate()] reports rows that cannot be used.
#' @param resources For a simulation, a data frame of what the patients of
#'   a strategy share: `name`, `description`, `kind` (`"units"`, the
#'   default: a resource of whole units, such as beds, a
#'   [resource_discrete()], whose queue is first come, first served, with no
#'   limit; `"shared"`: a value the patients share, such as a counter,
#'   a [shared_input()]) and `expression` (a formula of parameters,
#'   calculations and tables, evaluated for each run as calculations are:
#'   the number of units, a whole number of at least 0, or the starting
#'   value), and for a resource of units an optional `schedule` of the
#'   units it has from set times, `"time: units"` pairs separated by `;`
#'   (`"2: 700; 5: 600"`: years from the start of the analysis, increasing;
#'   whole units). At a time of its schedule a resource gains or loses units
#'   before the patients' events at that time: new units go to the patients
#'   in the queue, the first in line first, through the event its releases
#'   name (one event for all of them), and units in use are lost only as
#'   they are released. Each strategy has its own copy. In reactions to events,
#'   `seize(r)` asks for a unit of `r` for the patient (`TRUE` if the patient
#'   gets it, `FALSE` if the patient joins the queue), the action
#'   `"release"` gives it back (its formula is empty, or the name of the
#'   event the next patient in the queue then has, at the same time; a
#'   patient who holds no unit leaves the queue), `had_to_queue(r)` (1 if
#'   the patient queued for it, 0 if not) and `queue_time(r)` (the time the
#'   patient has queued: missing if never, the whole wait once served) read
#'   the patient's use of it, and `shared_add(s, x)` adds `x` (one finite
#'   number, or `TRUE` or `FALSE`) to a shared value and gives the new value.
#'   Any formula of an item or a reaction can read `n_free(r)`, `n_using(r)`,
#'   `utilization(r)` (the share of units in use), `queue_size(r)` and
#'   `shared_value(s)`. The patients share the resources only in a model with
#'   the setting `constrained` of [pex_settings()], whose events of all the
#'   patients of a strategy are processed in time order. A resource of kind
#'   `"sessions"` (item 222) holds group sessions at set times: `expression`
#'   gives the places in each session, a whole number of at least 1, and
#'   `schedule` the time between sessions and optionally the first session's
#'   time, such as `"0.25"` or `"0.25; 0.1"` (in years, or the simulation's
#'   unit of time); in a reaction, `book_session(g)` books the patient a
#'   place in the first session at or after the current time that has one
#'   free, and returns that session's time, for an event of the session, so
#'   that the patients of a session are seen together. It needs
#'   `constrained`. `seize(r, priority)` gives the patient a priority in the
#'   queue, a whole number, lower numbers first (1 before 2). A resource of
#'   units with `preempt` ticked (item 246) is pre-emptive: a patient who
#'   asks for a unit when none is free takes one from the patient using it
#'   with the lowest priority, if lower than the patient's own; that patient
#'   waits at the front of its priority and, given a unit, goes on for the
#'   time it still needed. The event whose reactions release the resource
#'   (one event) is the end of a use, and it must be set ahead when the unit
#'   is taken. It needs `constrained`.
#' @param nodes For a decision tree, a data frame of its nodes, in the order
#'   the tree shows them: `name` (unique, at most 60 characters),
#'   `description` and `parent` (the node it branches from; empty for the
#'   root, the one node without a parent).
#' @param node_values For a decision tree, a data frame with `strategy`,
#'   `node`, `value`, `expression`. `value` is `"probability"` (of the branch
#'   into the node from its parent; `"C"` or `"#"` is one minus the other
#'   branches of the parent, at most once among them), a cost category (a cost
#'   per person who reaches the node), `"qaly"` or `"ly"` (QALYs or life years
#'   per person who reaches it). Missing values are 0.
#'
#' @details In `transitions`, `curves`, `initial_shares`, `state_values`,
#'   `entry_values`, `start_values` and `node_values`, a row with `strategy`
#'   set to `NA` (or `""`) is copied to every strategy that does not have its
#'   own row for the same item. The stored model always lists every strategy
#'   explicitly.
#'
#'   In a decision tree, everyone in a strategy starts at the root and takes
#'   one branch at each chance node (a node with branches), with the
#'   probabilities of the strategy, until an end node (a node without
#'   branches). The probability of reaching a node is the product of the
#'   probabilities on its path, and the costs, QALYs and life years of a
#'   strategy are the sums over the nodes of that probability times the
#'   node's values, without discounting: a tree has no time. Its formulas use
#'   parameters, calculations and tables, but not `cycle`, `time`,
#'   `cycle_length`, `cycle_in_state` or `time_in_state`, and a tree does not
#'   use the cycles, states, transitions, observed survival or calibration of
#'   cohort models. In a tree, `probability` and `ly` cannot name cost
#'   categories.
#'
#'   A model is a list of these tables and can be edited in R, for example
#'   `m$parameters$value[1] <- 0.2` or `m$settings$n_cycles <- 40`. Every
#'   function that takes a model reads it as `pex_model()` reads its
#'   arguments: missing columns get their defaults, numbers given as text
#'   become numbers, and a row added with a blank strategy is copied to the
#'   strategies without their own row. Names that are not part of a model (a
#'   misspelled element, setting or column, such as `m$settings$horizon` or a
#'   column `SE`) are ignored with a warning, by `pex_model()` too.
#'
#'   Each table can also be a list of its columns, such as `list(name = c("a",
#'   "b"), value = c(0.1, 0.2))`, read as the data frame of the same columns.
#'   Each column holds one value per row, or one value for all rows; an
#'   element `NULL` is no column, as in [data.frame()], and two columns of one
#'   name, in a list or a data frame, are refused.
#'
#'   A model's text is kept as UTF-8, so that files, links, reports and the
#'   app's downloads keep its accents in any locale. Text that R marks as
#'   Latin-1 is converted. Text of unknown encoding, such as text typed in a
#'   script or read from a file whose encoding was not given, is read as
#'   UTF-8 when it is valid UTF-8; otherwise in the session's encoding when
#'   that is not UTF-8, as R reads it, or else as Windows-1252, the code page
#'   of spreadsheets saved on Windows. Model files must be UTF-8.
#'
#' @return An object of class `pex_model`.
#' @seealso [pex_settings()], [pex_validate()], [pex_run()], [pex_example()],
#'   [run_pexeasy()]
#' @export
#'
#' @examples
#' m <- pex_model(
#'   name = "Two-state example",
#'   settings = pex_settings(n_cycles = 10),
#'   states = data.frame(name = c("Alive", "Dead"), initial = c(1, 0),
#'                       dead = c(FALSE, TRUE)),
#'   strategies = c("Usual care", "New drug"),
#'   parameters = data.frame(name = c("p_death", "hr"), value = c(0.1, 0.7),
#'                           dist = c("beta", "lognormal"), se = c(0.01, 0.1)),
#'   transitions = data.frame(
#'     strategy = c(NA, "Usual care", "New drug", NA),
#'     from = c("Alive", "Alive", "Alive", "Dead"),
#'     to = c("Alive", "Dead", "Dead", "Dead"),
#'     expression = c("C", "p_death", "apply_hr(p_death, hr)", "1")),
#'   state_values = data.frame(
#'     strategy = c(NA, "Usual care", "New drug"),
#'     state = "Alive", value = c("utility", "cost", "cost"),
#'     expression = c("0.8", "1000", "3000"))
#' )
#' m
#'
#' # A partitioned survival model with Weibull curves and monthly cycles
#' psm <- pex_model(
#'   type = "psm",
#'   settings = pex_settings(cycle_length = 1 / 12, n_cycles = 120),
#'   states = data.frame(name = c("Progression-free", "Progressed", "Dead"),
#'                       dead = c(FALSE, FALSE, TRUE)),
#'   strategies = c("Usual care", "New drug"),
#'   parameters = data.frame(name = "hr", value = 0.7),
#'   curves = data.frame(
#'     strategy = c("Usual care", "New drug", NA),
#'     state = c("Progression-free", "Progression-free", "Progressed"),
#'     expression = c("surv_weibull(time, 1.3, 1.5)",
#'                    "surv_weibull(time, 1.3, 1.5)^hr",
#'                    "surv_weibull(time, 1.1, 4)")),
#'   state_values = data.frame(state = c("Progression-free", "Progressed"),
#'                             value = "utility", expression = c("0.8", "0.6"))
#' )
#' pex_run(psm)$summary
#'
#' # A patient-level simulation: each patient's time to death is drawn from
#' # an exponential distribution, whose rate the new drug lowers
#' des <- pex_model(
#'   type = "des",
#'   settings = pex_settings(patients = 500),
#'   strategies = c("Usual care", "New drug"),
#'   parameters = data.frame(name = c("rate", "hr"), value = c(0.1, 0.7)),
#'   items = data.frame(name = c("u", "c"),
#'                      expression = c("0.8", "if (strategy == \"New drug\") 3000 else 1000")),
#'   events = c("start", "death"),
#'   reactions = data.frame(
#'     event = c("", "", "death"), action = c("schedule", "schedule", "end"),
#'     target = c("start", "death", ""),
#'     expression = c("0", "rexp(1, if (strategy == \"New drug\") rate * hr else rate)", "")),
#'   outcomes = data.frame(variable = c("u", "c"), kind = c("qaly", "cost"))
#' )
#' summary(pex_run(des))
#'
#' # A decision tree: everyone starts at Start and is cured or not
#' tree <- pex_model(
#'   type = "decision_tree",
#'   strategies = c("Usual care", "New drug"),
#'   parameters = data.frame(name = c("p_usual", "p_new"),
#'                           value = c(0.6, 0.75)),
#'   nodes = data.frame(name = c("Start", "Cured", "Not cured"),
#'                      parent = c("", "Start", "Start")),
#'   node_values = data.frame(
#'     strategy = c("Usual care", "New drug", NA, "Usual care", "New drug",
#'                  NA, NA, NA),
#'     node = c("Cured", "Cured", "Not cured", "Start", "Start", "Cured",
#'              "Not cured", "Start"),
#'     value = c("probability", "probability", "probability", "cost", "cost",
#'               "qaly", "qaly", "ly"),
#'     expression = c("p_usual", "p_new", "C", "100", "900", "0.9", "0.5", "1"))
#' )
#' summary(pex_run(tree))
#' pex_run(tree)$paths
pex_model <- function(name = "Untitled model", description = "",
                      settings = pex_settings(), states = NULL,
                      strategies = NULL, cost_categories = "cost",
                      parameters = NULL, calculations = NULL, tables = NULL,
                      transitions = NULL, state_values = NULL,
                      entry_values = NULL, scenarios = NULL,
                      correlations = NULL, type = c("markov", "psm", "des", "decision_tree"),
                      curves = NULL, observed = NULL, parameter_groups = NULL,
                      budget = NULL, analysis_settings = pex_analysis_settings(),
                      items = NULL, events = NULL, reactions = NULL, outcomes = NULL,
                      patient_data = NULL, subgroups = NULL, subgroup_values = NULL,
                      resources = NULL, initial_shares = NULL, start_values = NULL,
                      calibration_targets = NULL, calibration_parameters = NULL,
                      nodes = NULL, node_values = NULL, samples = NULL,
                      dirichlet = NULL, price_changes = NULL, budget_scenarios = NULL,
                      budget_prevalent = NULL, natural_outcomes = NULL,
                      review_notes = NULL, functions = NULL, constraints = NULL, present = NULL,
                      expected = NULL) {
  x <- list(
    spec_version = .pex_spec_version, type = .pex_match_arg(type, "type", "pex_model"),
    name = name, description = description, settings = settings,
    analysis_settings = analysis_settings, states = states,
    strategies = strategies, cost_categories = cost_categories,
    natural_outcomes = natural_outcomes,
    parameters = parameters, correlations = correlations, constraints = constraints,
    expected = expected, samples = samples,
    dirichlet = dirichlet, calculations = calculations, tables = tables, transitions = transitions,
    curves = curves, initial_shares = initial_shares, state_values = state_values,
    entry_values = entry_values, start_values = start_values, scenarios = scenarios,
    observed = observed, parameter_groups = parameter_groups, budget = budget,
    price_changes = price_changes, budget_scenarios = budget_scenarios,
    budget_prevalent = budget_prevalent, items = items,
    events = events,
    reactions = reactions, outcomes = outcomes, patient_data = patient_data,
    subgroups = subgroups, subgroup_values = subgroup_values, resources = resources,
    calibration_targets = calibration_targets,
    calibration_parameters = calibration_parameters, nodes = nodes, node_values = node_values,
    review_notes = review_notes, functions = functions, present = present
  )
  .pex_warn_unknown(x, "pex_model")
  .pex_as_model(x)
}

#' Set standard errors and correlations from a covariance matrix
#'
#' Fills in the standard errors of a group of parameters and the correlations
#' between them from their covariance matrix, such as `vcov()` of a fitted
#' survival curve or the published covariance matrix of a regression, or the
#' correlations alone from a correlation matrix. The probabilistic analysis
#' then draws these parameters together (see [pex_sample_parameters()]).
#'
#' The matrix is used as given, on the scale of each parameter's standard
#' error. A lognormal parameter's standard error is on the log scale, so its
#' row and column must be of the logarithm (flexsurv's `vcov()` of a Weibull
#' curve, for example, is of the log shape and the log scale). A normal
#' parameter's are of its values. Gamma and beta parameters take the standard
#' error of their values, and their correlations act between normal scores.
#' Uniform, triangular and PERT parameters are set by their minimum and
#' maximum, so they can only be in a correlation matrix.
#'
#' The pairs of named parameters replace the ones the model had, except those
#' with a correlation of exactly 0, which are left out; pairs with other
#' parameters stay. [pex_validate()] checks the correlations of the whole
#' model.
#'
#' @param model A `pex_model`.
#' @param matrix A symmetric, positive definite numeric matrix (or a data frame
#'   of numbers) with one row and one column per parameter.
#' @param parameters The names of the parameters of the rows and columns, in
#'   their order. Defaults to the row names of `matrix`.
#' @param type `"covariance"` sets the standard errors (the square roots of the
#'   variances) and the correlations (each covariance divided by the two
#'   standard errors); `"correlation"` sets the correlations only, and the
#'   diagonal must be 1.
#'
#' @return The model with the new standard errors and correlations.
#' @seealso [pex_model()], [pex_se_from_ci()], [pex_sample_parameters()]
#' @export
#'
#' @examples
#' # The covariance matrix of a Weibull curve's log shape and log scale, as
#' # flexsurv's vcov() gives it
#' v <- matrix(c(0.0064, -0.002, -0.002, 0.0025), 2, 2,
#'             dimnames = rep(list(c("pfs_shape", "pfs_scale")), 2))
#' m <- pex_set_covariance(pex_example("cancer_psm"), v)
#' m$parameters[1:2, c("name", "dist", "se")]
#' m$correlations
pex_set_covariance <- function(model, matrix, parameters = rownames(matrix),
                               type = c("covariance", "correlation")) {
  model <- .pex_read_model(model, "pex_set_covariance")
  type <- match.arg(type)
  if (is.data.frame(matrix)) matrix <- as.matrix(matrix)
  if (!is.matrix(matrix) || !is.numeric(matrix) || nrow(matrix) == 0L ||
      nrow(matrix) != ncol(matrix) || !all(is.finite(matrix))) {
    stop("'matrix' must be a square numeric matrix of finite numbers.", call. = FALSE)
  }
  if (is.null(parameters)) {
    stop("Give the parameter names, as the row names of 'matrix' or in 'parameters'.",
         call. = FALSE)
  }
  if (!is.character(parameters) || length(parameters) != nrow(matrix)) {
    stop("'parameters' must name the parameters of 'matrix', one per row.", call. = FALSE)
  }
  if (anyDuplicated(parameters)) {
    stop(.pex_q(parameters[anyDuplicated(parameters)]), " is given more than once.",
         call. = FALSE)
  }
  k <- match(parameters, model$parameters$name)
  if (anyNA(k)) {
    stop(.pex_q(parameters[is.na(k)][1L]), " is not a parameter of the model.", call. = FALSE)
  }
  dist <- model$parameters$dist[k]
  if (any(dist == "fixed")) {
    stop(.pex_q(parameters[dist == "fixed"][1L]), " has no PSA distribution (it is fixed): ",
         "give it one first.", call. = FALSE)
  }
  if (any(dist == "samples")) {
    stop(.pex_q(parameters[dist == "samples"][1L]), " is drawn from its samples, which give ",
         "its spread and correlations: give it another distribution first.", call. = FALSE)
  }
  j <- match(TRUE, dist %in% c("uniform", "triangular", "pert"))
  if (type == "covariance" && !is.na(j)) {
    stop(.pex_q(parameters[j]), " has a ", dist[j], " distribution, which is set by its ",
         "minimum and maximum rather than a standard error, so it can only be in a ",
         "correlation matrix.", call. = FALSE)
  }
  d <- diag(matrix)
  if (type == "covariance") {
    j <- match(TRUE, d <= 0)
    if (!is.na(j)) {
      stop("The variance of ", .pex_q(parameters[j]), " must be above 0, not ",
           format(d[[j]]), ".", call. = FALSE)
    }
    r <- stats::cov2cor(matrix)
  } else {
    j <- match(TRUE, abs(d - 1) > 1e-8)
    if (!is.na(j)) {
      stop("A correlation matrix has 1 on its diagonal, but ", .pex_q(parameters[j]),
           " has ", format(d[[j]]), ".", call. = FALSE)
    }
    r <- matrix
  }
  # Pairs from the upper triangle, by row and then column.
  pairs <- which(upper.tri(r), arr.ind = TRUE)
  pairs <- pairs[order(pairs[, 1L], pairs[, 2L]), , drop = FALSE]
  rho <- r[pairs]
  j <- match(TRUE, abs(rho - r[pairs[, 2:1, drop = FALSE]]) > 1e-8)
  if (!is.na(j)) {
    a <- pairs[j, 1L]
    b <- pairs[j, 2L]
    stop("The matrix is not symmetric: row ", .pex_q(parameters[a]), ", column ",
         .pex_q(parameters[b]), " holds ", format(matrix[a, b]), " but row ",
         .pex_q(parameters[b]), ", column ", .pex_q(parameters[a]), " holds ",
         format(matrix[b, a]), ".", call. = FALSE)
  }
  j <- match(TRUE, abs(rho) >= 1)
  if (!is.na(j)) {
    stop("The correlation of ", .pex_q(parameters[pairs[j, 1L]]), " and ",
         .pex_q(parameters[pairs[j, 2L]]), " in the matrix is ", format(signif(rho[j], 4L)),
         "; it must be between -1 and 1, not -1 or 1 themselves.", call. = FALSE)
  }
  # chol() reads the upper triangle, whose pairs are the ones kept.
  diag(r) <- 1
  if (inherits(tryCatch(chol(r), error = identity), "error")) {
    stop("The matrix is not positive definite: no parameters can have all of these ",
         "correlations at once.", call. = FALSE)
  }
  x <- unclass(model)
  if (type == "covariance") x$parameters$se[k] <- sqrt(d)
  among <- x$correlations$parameter_1 %in% parameters &
    x$correlations$parameter_2 %in% parameters
  kept <- rho != 0
  x$correlations <- rbind(x$correlations[!among, , drop = FALSE],
                          data.frame(parameter_1 = parameters[pairs[kept, 1L]],
                                     parameter_2 = parameters[pairs[kept, 2L]],
                                     correlation = rho[kept], kind = rep("normal", sum(kept))))
  .pex_as_model(x)
}

#' Put a set of samples of parameters into a model
#'
#' Puts a table of samples, with a row per sample and a column per
#' parameter, into the model as a set for the probabilistic analysis: the
#' posterior samples of a network meta-analysis (its CODA output, say), the
#' bootstrap samples of a regression or the samples of a Bayesian model. The
#' parameters of the set are then drawn from it: in each sample of the PSA
#' they take one of its samples together, so they keep their joint
#' distribution, with its skewness and any dependence between them (see
#' [pex_sample_parameters()]).
#'
#' The parameters of the columns get the distribution `"samples"`, and their
#' correlations with other parameters are removed: the samples give them. A
#' set of the same name is replaced where it is among the sets, which are
#' drawn in their order, and its parameters that the new set does not have
#' become fixed. The parameters keep their values, the base case, unless
#' `value` asks for the means or medians of their samples; their standard
#' errors, minimums and maximums are not used. [pex_dsa_fill_ranges()] takes
#' their DSA ranges from the samples.
#'
#' @param model A `pex_model`.
#' @param samples A data frame or matrix of finite numbers with a row per
#'   sample and a column per parameter, named by the parameters of the model
#'   (each once, none of them in another set of the model); or `NULL` to
#'   remove the set and make its parameters fixed.
#' @param set The name of the set.
#' @param value `"keep"` keeps the values of the parameters; `"mean"` and
#'   `"median"` set them to the means or medians of their samples.
#'
#' @return The model with the set.
#' @seealso [pex_model()] (its `samples`), [pex_sample_parameters()]
#' @export
#'
#' @examples
#' # 2,000 samples of the relative risk of the combination therapy, as an
#' # NMA might give them
#' set.seed(1)
#' nma <- data.frame(rr_comb = exp(rnorm(2000, log(0.509), 0.17)))
#' m <- pex_set_samples(pex_example("hiv"), nma, "NMA", value = "median")
#' m$parameters[m$parameters$name == "rr_comb", c("name", "value", "dist")]
#' summary(pex_sample_parameters(m, n_sim = 1000, seed = 1)[, "rr_comb"])
pex_set_samples <- function(model, samples, set = "Samples",
                            value = c("keep", "mean", "median")) {
  model <- .pex_read_model(model, "pex_set_samples")
  value <- match.arg(value)
  if (!is.character(set) || length(set) != 1L || is.na(set) || !nzchar(set)) {
    stop("'set' must be the name of the set: one text value, not empty.", call. = FALSE)
  }
  x <- unclass(model)
  old <- x$samples
  had <- unique(old$parameter[old$set == set])
  if (is.null(samples)) {
    if (!set %in% old$set) {
      stop("The model has no set ", .pex_q(set), " to remove.", call. = FALSE)
    }
    x$samples <- .pex_rows(old, old$set != set)
    p <- x$parameters
    p$dist[p$name %in% had & p$dist == "samples"] <- "fixed"
    x$parameters <- p
    return(.pex_as_model(x))
  }
  empty <- function(x) {
    if (nrow(x) == 0L || ncol(x) == 0L) {
      stop("'samples' has no samples: give at least one row and one column.", call. = FALSE)
    }
  }
  if (is.data.frame(samples)) {
    # as.matrix() turns a data frame without rows or columns into NA.
    empty(samples)
    j <- match(FALSE, vapply(samples, is.numeric, TRUE))
    if (!is.na(j)) {
      stop("Column ", .pex_q(names(samples)[j]), " of 'samples' must hold numbers.",
           call. = FALSE)
    }
    samples <- as.matrix(samples)
  }
  if (!is.matrix(samples) || !is.numeric(samples)) {
    stop("'samples' must be a data frame or matrix of numbers, with a column per parameter, ",
         "or NULL to remove the set.", call. = FALSE)
  }
  empty(samples)
  pars <- colnames(samples)
  if (is.null(pars)) {
    stop("'samples' needs column names: the names of the parameters.", call. = FALSE)
  }
  if (anyDuplicated(pars)) {
    stop(.pex_q(pars[anyDuplicated(pars)]), " is given more than once.", call. = FALSE)
  }
  k <- match(pars, x$parameters$name)
  if (anyNA(k)) {
    stop(.pex_q(pars[is.na(k)][1L]), " is not a parameter of the model.", call. = FALSE)
  }
  bad <- which(!is.finite(samples), arr.ind = TRUE)
  if (nrow(bad) > 0L) {
    bad <- bad[order(bad[, "col"], bad[, "row"]), , drop = FALSE]
    stop("Column ", .pex_q(pars[bad[1L, "col"]]), " of 'samples' has a value that is not a ",
         "finite number (row ", bad[1L, "row"], ").", call. = FALSE)
  }
  others <- old$set != set & old$parameter %in% pars
  if (any(others)) {
    r <- which(others)[1L]
    stop(.pex_q(old$parameter[r]), " is in the set ", .pex_q(old$set[r]), ": remove it from ",
         "that set first.", call. = FALSE)
  }
  n <- nrow(samples)
  rows <- data.frame(set = set, sample = rep(seq_len(n), length(pars)),
                     parameter = rep(pars, each = n), value = as.vector(samples))
  # The set keeps its place among the sets, which are drawn in their order.
  at <- match(set, old$set)
  if (is.na(at)) at <- nrow(old) + 1L
  keep <- old$set != set
  before <- keep & seq_len(nrow(old)) < at
  x$samples <- rbind(.pex_rows(old, before), rows, .pex_rows(old, keep & !before))
  p <- x$parameters
  p$dist[p$name %in% setdiff(had, pars) & p$dist == "samples"] <- "fixed"
  p$dist[k] <- "samples"
  if (value != "keep") {
    p$value[k] <- unname(apply(samples, 2L, if (value == "mean") mean else stats::median))
  }
  x$parameters <- p
  cr <- x$correlations
  x$correlations <- .pex_rows(cr, !(cr$parameter_1 %in% pars | cr$parameter_2 %in% pars))
  .pex_as_model(x)
}

# Normalization -------------------------------------------------------------------

.pex_text <- function(x) {
  if (length(x) == 0L) return(character(0))
  if (is.factor(x)) x <- as.character(x)
  x <- as.character(x)
  if (anyNA(x)) x[is.na(x)] <- ""
  # trimws() of the distinct values only: the long columns of a model, the
  # sets and parameters of its samples, repeat a few names.
  u <- unique(x)
  trimmed <- trimws(.pex_utf8(u))
  # identical() takes the same characters in two encodings as the same text,
  # so the marks are compared too.
  same <- identical(trimmed, u) && identical(Encoding(trimmed), Encoding(u))
  if (same) x else trimmed[match(x, u)]
}

# Text as UTF-8, marked so. R marks text as latin1 or UTF-8 when it knows its
# encoding, and leaves unknown the encoding of text typed in a script, read
# from a file whose encoding was not given or made from bytes. Text marked
# latin1 is converted as R converts it, from Windows-1252. Other text that is
# valid UTF-8 is UTF-8. Text that is not is in the session's encoding when
# that is not UTF-8 and holds it (R's rule for text of unknown encoding),
# else in Windows-1252, the code page of files saved on Windows; with
# guess = FALSE its bytes are left as they are, though marked UTF-8, for the
# JSON reader to refuse.
.pex_utf8 <- function(x, guess = TRUE) {
  latin1 <- Encoding(x) == "latin1"
  bad <- !latin1 & !validUTF8(x)
  if (any(bad) && !l10n_info()[["UTF-8"]]) {
    native <- iconv(x[bad], "", "UTF-8")
    held <- !is.na(native)
    x[bad][held] <- native[held]
    bad[bad] <- !held
  }
  if (guess && any(bad)) {
    Encoding(x[bad]) <- "latin1"
    latin1 <- latin1 | bad
  }
  if (any(latin1)) x[latin1] <- enc2utf8(x[latin1])
  Encoding(x) <- "UTF-8"
  x
}

# A number as written: R's decimal numbers with an optional exponent, and
# nothing else (no hexadecimal, Inf or thousands separators). The grids of the
# app mark their cells by the same pattern (NUMBER in pex-grid.js).
.pex_number_pattern <- "^[-+]?([0-9]+[.]?[0-9]*|[.][0-9]+)([eE][-+]?[0-9]+)?$"

# The same with the spaces, tabs and line ends that trimws() trims around a
# number, a quarter of the time of trimming the text first.
.pex_number_padded <- paste0("^[ \t\r\n]*", gsub("^\\^|\\$$", "", .pex_number_pattern),
                             "[ \t\r\n]*$")

# Text read as a number only when written in decimal notation, as the grids
# show it (D133): R's as.numeric() also reads "0x1A" as 26 and, before R 4.4.1,
# "1e" as 1.
# R's names of infinite and undefined values ("Inf", "-infinity", "NaN") are
# read as as.numeric() reads them, and any other text is NA; values that are
# not text are as.numeric()'s.
.pex_as_number <- function(x) {
  if (is.factor(x)) x <- as.character(x)
  out <- suppressWarnings(as.numeric(x))
  if (!is.character(x)) return(out)
  read <- which(!is.na(out) | is.nan(out))
  # Bytes: text with any other character is not a number, whatever its encoding.
  odd <- read[!grepl(.pex_number_padded, x[read], perl = TRUE, useBytes = TRUE)]
  named <- !is.finite(out[odd]) & grepl("^[ \t\r\n]*[-+]?(nan|inf(inity)?)[ \t\r\n]*$", x[odd],
                                        ignore.case = TRUE, perl = TRUE, useBytes = TRUE)
  out[odd[!named]] <- NA_real_
  out
}

.pex_number <- function(x) {
  out <- .pex_as_number(x)
  # Text such as "Inf" is not a number of the model.
  if (is.character(x) || is.factor(x)) out[!is.finite(out) & !is.na(out)] <- NA_real_
  out
}

.pex_flag <- function(x) {
  if (is.factor(x)) x <- as.character(x)
  out <- as.logical(if (is.character(x)) trimws(x) else x)
  out[is.na(out)] <- FALSE
  out
}

# A blank SE, min, max, DSA low, DSA high or limit on the time in a state
# means "not given", so text that is not a number there would silently
# switch it off, and text in a time or survival of observed survival, in the
# budget table or in a calibration target would leave its row out (or stop
# the budget impact or the calibration) with only a warning: such text is
# refused, by the app's grids (.pex_grid_bad_number()) and in files, links
# and models given in R (.pex_optional_number(), D134), as is text in a
# subgroup's or a target's weight, where a blank means equal weights, and in
# the bounds of a parameter to calibrate, where a blank means none. Other
# number cells of files, links and models given in R keep the text as a
# missing value, which the checks report as an error; the grids refuse text
# in every number cell (D37).
.pex_optional_numbers <- c("se", "min", "max", "dsa_low", "dsa_high", "max_cycle_in_state",
                           "time", "survival", "year", "current", "new", "patient", "weight",
                           "share", "lower", "upper")

# Column `column` of `section` as numbers, where a blank means "not given":
# text that is neither blank, "NA" nor a number is refused, with its row and
# the row's name (`names`, the section's names as given, when there are as
# many). Only the values that read as missing are looked at.
.pex_optional_number <- function(v, column, section, names) {
  out <- .pex_number(v)
  if (!is.character(v) && !is.factor(v)) return(out)
  miss <- which(is.na(out))
  text <- trimws(as.character(v[miss]))
  bad <- miss[!is.na(text) & nzchar(text) & text != "NA"]
  if (length(bad) == 0L) return(out)
  k <- bad[1L]
  name <- if (length(names) == length(v)) .pex_text(names[k]) else ""
  stop("Column '", column, "' of '", section, "', row ", k,
       if (nzchar(name)) paste0(" (", .pex_q(name), ")"), ": ",
       .pex_q(trimws(as.character(v[k]))), " is not a number. Use a point for decimals and no ",
       "thousands separators, for example 1500.5.", call. = FALSE)
}

# A section as a data frame of its columns, each of the type of its default.
# A section given as a list of columns is read as a data frame is, by the
# columns of the section's names: an element NULL is no column, as in
# data.frame(), and the elements of other names, which .pex_warn_unknown()
# names, count no rows. A column of one value is that value in every row,
# where as.data.frame() would repeat any column that fits the rows a whole
# number of times, and count the rows of the columns that are ignored.
.pex_df <- function(x, section) {
  cols <- .pex_cols[[section]]
  if (is.null(x)) x <- list()
  if (!is.list(x)) {
    # A function, environment, formula or symbol is not data.
    if (!is.atomic(x)) {
      stop("'", section, "' must be a table: a data frame or a list of columns.", call. = FALSE)
    }
    x <- as.data.frame(x, stringsAsFactors = FALSE)
  }
  n <- if (is.data.frame(x)) nrow(x)
  from_list <- is.null(n)
  # The columns in a plain list, which [[ reads faster than a data frame.
  x <- unclass(x)
  if (from_list) {
    x <- x[!vapply(x, is.null, TRUE)]
    nms <- names(x)
    if (length(x) > 0L && (is.null(nms) || anyNA(nms) || !all(nzchar(nms)))) {
      stop("'", section, "' given as a list must name its columns.", call. = FALSE)
    }
  }
  given <- names(x)[names(x) %in% names(cols)]
  twice <- given[duplicated(given)]
  if (length(twice) > 0L) {
    stop("'", section, "' has more than one column named '", twice[1L], "'.", call. = FALSE)
  }
  for (nm in given) {
    if (!.pex_is_column(x[[nm]])) {
      stop("Column '", nm, "' of '", section, "' must hold one value per row.", call. = FALSE)
    }
  }
  if (from_list) n <- .pex_list_rows(x[given], section)
  # A subgroup's weight that is not a number is marked for the checks
  # (.pex_norm_subgroups()) rather than refused.
  optional <- if (section != "subgroups") intersect(names(cols), .pex_optional_numbers)
  names_given <- if ("name" %in% given) x[["name"]]
  out <- lapply(names(cols), function(nm) {
    default <- cols[[nm]]
    v <- if (nm %in% given) x[[nm]] else rep(default, n)
    if (from_list && length(v) == 1L) v <- rep(v, n)
    v <- if (is.character(default)) .pex_text(v)
         else if (is.logical(default)) .pex_flag(v)
         else if (nm %in% optional) .pex_optional_number(v, nm, section, names_given)
         else .pex_number(v)
    # A guard: a data frame built by hand can hold a column of another length.
    if (length(v) != n) {
      stop("Column '", nm, "' of '", section, "' must hold one value per row.", call. = FALSE)
    }
    v
  })
  names(out) <- names(cols)
  list2DF(out)
}

# The number of rows of a section given as a list of its columns `x`: the
# most values a column has. Every other column has as many, or one.
.pex_list_rows <- function(x, section) {
  if (length(x) == 0L) return(0L)
  lens <- lengths(x)
  n <- max(lens)
  bad <- which(lens != n & lens != 1L)
  if (length(bad) > 0L) {
    stop("Columns '", names(x)[which.max(lens)], "' and '", names(x)[bad[1L]], "' of '",
         section, "' have ", n, " and ", lens[bad[1L]], " values: give each column one value ",
         "per row, or one value for all rows.", call. = FALSE)
  }
  n
}

# Rows `i` (logical or integer) of a data frame, numbered from 1; much faster
# than df[i, , drop = FALSE] for the small sections of a model.
.pex_rows <- function(df, i) list2DF(lapply(df, \(col) col[i]))

.pex_named_df <- function(x, section) {
  # Text in a vector, or in a matrix of one column, holds names; a matrix of
  # more columns is read by its columns, as a data frame is.
  if ((is.character(x) || is.factor(x)) && .pex_is_column(x)) {
    x <- data.frame(name = as.character(x), stringsAsFactors = FALSE)
  }
  .pex_df(x, section)
}

# Outcomes counted in their own units (D255): rows without a name or a
# description dropped, a blank unit per cycle and a blank direction "fewer".
.pex_norm_natural_outcomes <- function(x) {
  out <- .pex_named_df(x, "natural_outcomes")
  out <- .pex_rows(out, nzchar(out$name) | nzchar(out$description))
  out$unit <- tolower(out$unit)
  out$unit[!nzchar(out$unit)] <- "cycle"
  out$better <- tolower(out$better)
  out$better[!nzchar(out$better)] <- "fewer"
  out
}

# The first state takes the whole cohort when the shares are not given, as
# when the states are given by their names.
.pex_norm_states <- function(x) {
  had_initial <- if (is.list(x)) !is.null(x[["initial"]])
                 else is.matrix(x) && ncol(x) > 1L && "initial" %in% colnames(x)
  out <- .pex_named_df(x, "states")
  if (!had_initial && nrow(out) > 0L) {
    out$initial <- c(1, rep(0, nrow(out) - 1L))
  }
  out
}

.pex_norm_parameters <- function(x) {
  out <- .pex_df(x, "parameters")
  out$dist <- tolower(out$dist)
  out$dist[out$dist == ""] <- "fixed"
  out
}

# The names of the columns of a table given in a list: a data frame, a list
# or a matrix; NULL for anything else, such as a vector.
.pex_table_cols <- function(t) if (is.matrix(t)) colnames(t) else if (is.list(t)) names(t)

# Whether `v` can be a column, as data frames take one: atomic values in a
# vector, in one dimension (as tapply() gives) or in a matrix of one column;
# not a list, a data frame or a matrix of more columns.
.pex_is_column <- function(v) {
  d <- dim(v)
  !is.null(v) && is.atomic(v) && (length(d) <= 1L || (length(d) == 2L && d[2L] == 1L))
}

# Whether `x`, tables given in a list, is the long form given as a list of
# columns, as every section can be: its element `name`, `x` or `y` is a
# column, where a list of tables would hold tables of those names (data
# frames, lists or matrices of columns).
.pex_tables_as_columns <- function(x) {
  any(vapply(c("name", "x", "y"), \(nm) .pex_is_column(x[[nm]]), TRUE))
}

# Tables given as a named list become the long form. Each table is read by
# its columns' exact names: R's `$` would take a column `xx` for `x`.
.pex_norm_tables <- function(x) {
  if (is.list(x) && !is.data.frame(x) && length(x) > 0L && !.pex_tables_as_columns(x)) {
    nms <- names(x)
    if (is.null(nms) || any(is.na(nms) | nms == "")) {
      stop("pex_model(): 'tables' given as a list must be named.", call. = FALSE)
    }
    dup <- unique(nms[duplicated(nms)])
    if (length(dup) > 0L) {
      stop("pex_model(): 'tables' given as a list has more than one table named ",
           .pex_and(.pex_q(dup)), ".", call. = FALSE)
    }
    x <- do.call(rbind, lapply(nms, function(nm) {
      t <- x[[nm]]
      where <- paste0("pex_model(): table ", .pex_q(nm), " of 'tables'")
      cols <- .pex_table_cols(t)
      if (!all(c("x", "y") %in% cols)) {
        stop(where, " must be a data frame with columns 'x' and 'y'",
             if (length(cols) > 0L) paste0("; it has columns ", .pex_and(.pex_q(cols))), ".",
             call. = FALSE)
      }
      twice <- intersect(c("x", "y"), cols[duplicated(cols)])
      if (length(twice) > 0L) {
        stop(where, " has more than one column named ", .pex_q(twice[1L]), ".", call. = FALSE)
      }
      xy <- if (is.matrix(t)) list(x = t[, "x"], y = t[, "y"]) else list(x = t[["x"]], y = t[["y"]])
      bad <- names(xy)[!vapply(xy, .pex_is_column, TRUE)]
      if (length(bad) > 0L) {
        stop("pex_model(): column ", .pex_q(bad[1L]), " of table ", .pex_q(nm),
             " of 'tables' must hold one value per row.", call. = FALSE)
      }
      xy <- lapply(xy, as.vector)
      if (length(xy$x) != length(xy$y)) {
        stop(where, " has ", length(xy$x), " values of 'x' and ", length(xy$y), " of 'y'.",
             call. = FALSE)
      }
      if (length(xy$x) == 0L) stop(where, " has no rows.", call. = FALSE)
      # A second key (item 195).
      by <- if ("by" %in% cols) as.vector(if (is.matrix(t)) t[, "by"] else t[["by"]]) else NA_real_
      data.frame(name = nm, x = xy$x, y = xy$y, by = by, stringsAsFactors = FALSE)
    }))
  }
  .pex_df(x, "tables")
}

# Numbers given in R are kept as text that reads back exactly; empty rows are
# dropped.
.pex_norm_scenarios <- function(x) {
  if (is.list(x) && is.numeric(x[["value"]])) {
    v <- .pex_num_text(x[["value"]])
    v[is.na(x[["value"]])] <- ""
    x[["value"]] <- v
  }
  out <- .pex_df(x, "scenarios")
  .pex_rows(out, nzchar(out$scenario) | nzchar(out$input) | nzchar(out$value))
}

.pex_norm_subgroups <- function(x) {
  out <- .pex_df(x, "subgroups")
  # A weight given as text that is not a number (such as "25%") becomes NaN,
  # which the checks report, rather than a blank weight (equal weights).
  w <- if (is.list(x)) x[["weight"]]
       else if (is.matrix(x) && "weight" %in% colnames(x)) x[, "weight"]
  if (length(w) == 1L) w <- rep(w, nrow(out))
  if ((is.character(w) || is.factor(w)) && length(w) == nrow(out)) {
    w <- trimws(as.character(w))
    out$weight[is.na(out$weight) & !is.na(w) & nzchar(w) & toupper(w) != "NA"] <- NaN
  }
  .pex_rows(out, nzchar(out$name) | nzchar(out$description) | !is.na(out$weight) |
              is.nan(out$weight))
}

# Weights left blank (NA); NaN marks a weight that is not a number.
.pex_blank_weight <- function(w) is.na(w) & !is.nan(w)

# Values are kept as text, as a scenario's.
.pex_norm_subgroup_values <- function(x) {
  if (is.list(x) && is.numeric(x[["value"]])) {
    v <- .pex_num_text(x[["value"]])
    v[is.na(x[["value"]])] <- ""
    x[["value"]] <- v
  }
  out <- .pex_df(x, "subgroup_values")
  .pex_rows(out, nzchar(out$subgroup) | nzchar(out$input) | nzchar(out$value))
}

.pex_norm_correlations <- function(x) {
  out <- .pex_df(x, "correlations")
  out <- .pex_rows(out, nzchar(out$parameter_1) | nzchar(out$parameter_2) |
                     !is.na(out$correlation))
  # A blank kind is a correlation between normal scores (D208).
  out$kind <- tolower(out$kind)
  out$kind[!nzchar(out$kind)] <- "normal"
  out
}

# Blank rows are dropped; a blank curve is overall survival.
.pex_norm_observed <- function(x) {
  out <- .pex_df(x, "observed")
  out <- .pex_rows(out, nzchar(out$strategy) | nzchar(out$curve) | !is.na(out$time) |
                     !is.na(out$survival))
  out$curve[!nzchar(out$curve)] <- .pex_os_curve
  out
}

.pex_norm_samples <- function(x) {
  out <- .pex_df(x, "samples")
  # A set can have a million rows: a blank row has no set, so the other
  # columns are looked at only when a row has none.
  if (all(nzchar(out$set))) return(out)
  .pex_rows(out, nzchar(out$set) | !is.na(out$sample) | nzchar(out$parameter) |
              !is.na(out$value))
}

.pex_norm_dirichlet <- function(x) {
  out <- .pex_df(x, "dirichlet")
  .pex_rows(out, nzchar(out$group) | nzchar(out$parameter) | !is.na(out$count))
}

.pex_norm_parameter_groups <- function(x) {
  out <- .pex_df(x, "parameter_groups")
  .pex_rows(out, nzchar(out$group) | nzchar(out$parameter))
}

.pex_norm_constraints <- function(x) {
  out <- .pex_df(x, "constraints")
  .pex_rows(out, nzchar(out$lower) | nzchar(out$upper))
}

.pex_norm_expected <- function(x) {
  out <- .pex_df(x, "expected")
  .pex_rows(out, nzchar(out$strategy) | nzchar(out$outcome) | !is.na(out$value))
}

.pex_norm_budget <- function(x) {
  out <- .pex_df(x, "budget")
  .pex_rows(out, !is.na(out$year) | nzchar(out$strategy) | !is.na(out$current) |
              !is.na(out$new))
}

# Changes at set times (item 258): rows without an input dropped, the input
# and the formula trimmed.
.pex_norm_timed_changes <- function(x) {
  out <- .pex_df(x, "timed_changes")
  out$input <- trimws(out$input)
  out$value <- trimws(out$value)
  .pex_rows(out, nzchar(out$input) | nzchar(out$value) | !is.na(out$time))
}

# Reviewers' notes (D325): rows without a note dropped; a status that is not
# "resolved" is open.
.pex_norm_sealed <- function(x) {
  out <- .pex_df(x, "sealed")
  .pex_rows(out, nzchar(trimws(out$section)))
}

.pex_norm_present <- function(x) {
  out <- .pex_df(x, "present")
  out$kind <- tolower(trimws(out$kind))
  .pex_rows(out, nzchar(out$kind) | nzchar(trimws(out$name)) | nzchar(trimws(out$label)))
}

.pex_norm_review_notes <- function(x) {
  out <- .pex_df(x, "review_notes")
  out <- .pex_rows(out, nzchar(trimws(out$note)))
  out$status <- ifelse(tolower(trimws(out$status)) == "resolved", "resolved", "open")
  out
}

.pex_norm_functions <- function(x) {
  out <- .pex_df(x, "functions")
  .pex_rows(out, nzchar(trimws(out$name)) | nzchar(trimws(out$expression)))
}

# The model's functions (item 99) that can be read, by name: their argument
# names and parsed formula. Rows with mistakes are left out; the checks
# report them (.pex_check_functions()).
.pex_function_defs <- function(model) {
  f <- model$functions
  if (is.null(f) || nrow(f) == 0L) return(list())
  defs <- list()
  for (k in seq_len(nrow(f))) {
    args <- .pex_function_args(f$arguments[k])
    body <- tryCatch(.pex_parse(f$expression[k], "Function"), error = function(e) NULL)
    if (!is.null(args) && !is.null(body) && grepl("^[A-Za-z][A-Za-z0-9_.]*$", f$name[k])) {
      defs[[f$name[k]]] <- list(args = args, body = body)
    }
  }
  defs
}

# A function's argument names from text such as "p, hr", or NULL when one is
# not a name or a name repeats.
.pex_function_args <- function(text) {
  args <- trimws(strsplit(text, ",", fixed = TRUE)[[1L]])
  args <- args[nzchar(args)]
  if (!all(grepl("^[A-Za-z][A-Za-z0-9_.]*$", args)) || anyDuplicated(args)) return(NULL)
  args
}

# A formula with each call to one of the model's functions (`defs`, from
# .pex_function_defs()) replaced by the function's formula, its arguments
# replaced by the call's, each in brackets; the arguments first, then the
# formula put in, so that a function can use another. A function that calls
# itself, directly or through others, is refused.
.pex_expand_functions <- function(e, defs, where, depth = 0L) {
  if (length(defs) == 0L || !is.call(e)) return(e)
  if (depth > 25L) {
    stop(where, ": a function calls itself, directly or through other functions.",
         call. = FALSE)
  }
  for (i in seq_along(e)[-1L]) {
    if (!is.null(e[[i]])) e[[i]] <- .pex_expand_functions(e[[i]], defs, where, depth)
  }
  fname <- if (is.symbol(e[[1L]])) as.character(e[[1L]]) else ""
  def <- defs[[fname]]
  if (is.null(def)) return(e)
  given <- as.list(e)[-1L]
  if (length(given) != length(def$args) || any(nzchar(names(given) %||% ""))) {
    stop(where, ": ", fname, "() takes ", length(def$args), " argument",
         if (length(def$args) != 1L) "s", " (", paste(def$args, collapse = ", "),
         "), given in that order without names.", call. = FALSE)
  }
  wrapped <- lapply(given, \(a) call("(", a))
  body <- do.call(substitute, list(def$body, stats::setNames(wrapped, def$args)))
  .pex_expand_functions(body, defs, where, depth + 1L)
}

# The checks of the model's functions (item 99): names that are new and
# valid, arguments that are names, and formulas that read when given their
# own arguments, in a model whose formulas can use them.
.pex_check_functions <- function(log, model) {
  f <- model$functions
  if (is.null(f) || nrow(f) == 0L) return(invisible())
  if (model$type == "des") {
    log$add("error", "Functions", paste(f$name, collapse = ", "),
            "Functions are for the formulas of Markov, partitioned survival and decision ",
            "tree models; a simulation's formulas cannot use them.")
    return(invisible())
  }
  builtin <- c(.pex_operators, .pex_math_funs, .pex_special_funs, .pex_stats_funs,
               .pex_he_funs)
  taken <- c(model$parameters$name, model$calculations$name, unique(model$tables$name))
  .pex_check_identifiers(log, "Functions", "Function", f$name)
  defs <- .pex_function_defs(model)
  tree <- model$type == "decision_tree"
  for (k in seq_len(nrow(f))) {
    nm <- f$name[k]
    item <- if (nzchar(nm)) nm else paste("row", k)
    if (!nzchar(nm)) {
      log$add("error", "Functions", item, "Give the function's name.")
      next
    }
    if (nm %in% c(builtin, taken) || sum(f$name == nm) > 1L) {
      log$add("error", "Functions", item, "The name ", .pex_q(nm), " is taken by ",
              if (nm %in% builtin) "a built-in function" else if (nm %in% taken)
                "a parameter, calculation or table" else "another function",
              "; choose another.")
      next
    }
    args <- .pex_function_args(f$arguments[k])
    if (is.null(args) || length(args) == 0L) {
      log$add("error", "Functions", item, "Give the arguments' names, separated by commas, ",
              "such as \"p, hr\".")
      next
    }
    where <- paste0("Function ", .pex_q(nm))
    probe <- as.call(c(as.name(nm), lapply(args, as.name)))
    msg <- tryCatch({
      e <- .pex_expand_functions(probe, defs, where)
      .pex_check_ast(e, c(args, taken, if (!tree) .pex_time_vars), unique(model$tables$name),
                     where)
      NULL
    }, error = conditionMessage)
    if (!is.null(msg)) log$add("error", "Functions", item, msg)
  }
}

.pex_norm_price_changes <- function(x) {
  out <- .pex_df(x, "price_changes")
  .pex_rows(out, nzchar(out$strategy) | nzchar(out$category) | !is.na(out$year) |
              !is.na(out$multiplier))
}

.pex_norm_budget_scenarios <- function(x) {
  out <- .pex_df(x, "budget_scenarios")
  .pex_rows(out, nzchar(out$scenario) | !is.na(out$year) | nzchar(out$strategy) |
              !is.na(out$current) | !is.na(out$new))
}

.pex_norm_budget_prevalent <- function(x) {
  out <- .pex_df(x, "budget_prevalent")
  .pex_rows(out, nzchar(out$strategy) | nzchar(out$state) | !is.na(out$current) |
              !is.na(out$new))
}

# Blank rows are dropped; a blank weight counts as 1 where the targets are
# used (D101).
.pex_norm_calibration_targets <- function(x) {
  out <- .pex_df(x, "calibration_targets")
  .pex_rows(out, nzchar(out$strategy) | nzchar(out$state) | !is.na(out$time) |
              !is.na(out$share) | !is.na(out$weight))
}

.pex_norm_calibration_parameters <- function(x) {
  out <- .pex_df(x, "calibration_parameters")
  .pex_rows(out, nzchar(out$parameter) | !is.na(out$lower) | !is.na(out$upper) |
              nzchar(trimws(out$start)))
}

.pex_norm_patient_data <- function(x) {
  out <- .pex_df(x, "patient_data")
  .pex_rows(out, !is.na(out$patient) | nzchar(out$variable) | !is.na(out$value))
}

# Rows with an empty strategy apply to every strategy without its own row.
.pex_expand <- function(x, section, keys, strategies, order_keys) {
  df <- .pex_df(x, section)
  df <- .pex_rows(df, nzchar(df$expression))
  is_generic <- !nzchar(df$strategy)
  if (any(is_generic)) {
    explicit <- .pex_rows(df, !is_generic)
    generic <- .pex_rows(df, is_generic)
    explicit_key <- do.call(paste, c(explicit[c("strategy", keys)], sep = "\r"))
    copies <- lapply(strategies, function(s) {
      g <- generic
      g$strategy <- rep(s, nrow(g))
      g_key <- do.call(paste, c(g[c("strategy", keys)], sep = "\r"))
      .pex_rows(g, !g_key %in% explicit_key)
    })
    df <- do.call(rbind, c(list(explicit), copies))
  }
  ord_args <- c(list(match(df$strategy, strategies)),
                lapply(names(order_keys), function(k) match(df[[k]], order_keys[[k]])),
                list(seq_len(nrow(df))))
  .pex_rows(df, do.call(order, c(ord_args, list(na.last = TRUE))))
}

.pex_as_model <- function(x) {
  if (!is.list(x)) stop("A PExEasy model must be a list.", call. = FALSE)
  version <- if (is.null(x[["spec_version"]])) .pex_spec_version else x[["spec_version"]]
  if (!is.numeric(version) || length(version) != 1L || is.na(version)) {
    stop("The model's 'spec_version' must be one number, the version of PExEasy's model ",
         "format (", .pex_spec_version, ").", call. = FALSE)
  }
  if (version > .pex_spec_version) {
    stop("This model was saved with a newer PExEasy format (spec_version ",
         format(version), "); update PExEasy to open it.", call. = FALSE)
  }
  type <- if (is.null(x[["type"]])) "markov" else x[["type"]]
  if (!(is.character(type) && length(type) == 1L && type %in% .pex_choices$type)) {
    stop(if (is.character(type)) paste0("Model type '", paste(type, collapse = "', '"),
                                        "' is not supported; use ")
         else "The model's type must be written as text: use ",
         "'markov' (Markov cohort), 'psm' (partitioned survival), 'des' (patient-level ",
         "simulation) or 'decision_tree' (decision tree).", call. = FALSE)
  }
  # The name and description: the first value of a vector, as text; none, or
  # an empty list (JSON's []), is a blank. An environment, which has no
  # length, is not text.
  label <- function(v, what) {
    if (is.null(v) || (length(v) == 0L && (is.atomic(v) || is.list(v)))) return("")
    if (!is.atomic(v)) stop("The model's ", what, " must be text.", call. = FALSE)
    .pex_text(v)[1L]
  }
  # The settings are given to pex_settings() and pex_analysis_settings() as
  # values (quote = TRUE: a symbol is not evaluated), and their messages name
  # the model's settings, which a file, a link or the app's user did not give
  # to these functions.
  settings_of <- function(given, fn, what) {
    if (is.null(given)) given <- list()
    if (!is.list(given)) {
      stop("The model's ", what, " must be a list, such as one made by ", fn, "().",
           call. = FALSE)
    }
    f <- match.fun(fn)
    defaults <- f()
    given <- utils::modifyList(defaults, given[intersect(names(given), names(defaults))])
    tryCatch(do.call(f, given, quote = TRUE), error = function(e) {
      stop(sub(paste0("^", fn, "\\(\\): "), paste0("The model's ", what, ": "),
               conditionMessage(e)), call. = FALSE)
    })
  }
  settings <- settings_of(x[["settings"]], "pex_settings", "settings")
  analysis_settings <- settings_of(x[["analysis_settings"]], "pex_analysis_settings",
                                   "analysis settings")

  states <- .pex_norm_states(x[["states"]])
  strategies <- .pex_named_df(x[["strategies"]], "strategies")
  cats <- if (is.null(x[["cost_categories"]])) "cost" else x[["cost_categories"]]
  cost_categories <- .pex_named_df(cats, "cost_categories")
  # A blank unit is per cycle, as in the files written before units (D178).
  cost_categories$unit <- tolower(cost_categories$unit)
  cost_categories$unit[!nzchar(cost_categories$unit)] <- "cycle"
  # A blank perspective is the payer's, as in files written before (D278).
  cost_categories$perspective <- tolower(cost_categories$perspective)
  cost_categories$perspective[!nzchar(cost_categories$perspective)] <- "payer"
  natural_outcomes <- .pex_norm_natural_outcomes(x[["natural_outcomes"]])
  value_order <- c("utility", "qaly", cost_categories$name, natural_outcomes$name)
  nodes <- .pex_norm_nodes(x[["nodes"]])
  parameters <- .pex_norm_parameters(x[["parameters"]])
  if (type %in% c("markov", "psm")) {
    for (k in intersect(.pex_discount_names, parameters$name)) {
      parameters$value[parameters$name == k] <- settings[[k]]
    }
  }

  model <- list(
    spec_version = .pex_spec_version,
    type = type,
    name = label(x[["name"]], "name"),
    description = label(x[["description"]], "description"),
    settings = settings,
    analysis_settings = analysis_settings,
    states = states,
    strategies = strategies,
    cost_categories = cost_categories,
    natural_outcomes = natural_outcomes,
    parameters = parameters,
    correlations = .pex_norm_correlations(x[["correlations"]]),
    samples = .pex_norm_samples(x[["samples"]]),
    dirichlet = .pex_norm_dirichlet(x[["dirichlet"]]),
    calculations = .pex_df(x[["calculations"]], "calculations"),
    functions = .pex_norm_functions(x[["functions"]]),
    tables = .pex_norm_tables(x[["tables"]]),
    transitions = .pex_expand(x[["transitions"]], "transitions", c("from", "to"),
                              strategies$name,
                              list(from = states$name, to = states$name)),
    curves = .pex_expand(x[["curves"]], "curves", "state", strategies$name,
                         list(state = states$name)),
    initial_shares = .pex_expand(x[["initial_shares"]], "initial_shares", "state",
                                 strategies$name, list(state = states$name)),
    state_values = .pex_expand(x[["state_values"]], "state_values",
                               c("state", "value"), strategies$name,
                               list(state = states$name, value = value_order)),
    entry_values = .pex_expand(x[["entry_values"]], "entry_values",
                               c("state", "value"), strategies$name,
                               list(state = states$name, value = value_order)),
    start_values = .pex_expand(x[["start_values"]], "start_values",
                               c("state", "value"), strategies$name,
                               list(state = states$name, value = value_order)),
    scenarios = .pex_norm_scenarios(x[["scenarios"]]),
    subgroups = .pex_norm_subgroups(x[["subgroups"]]),
    subgroup_values = .pex_norm_subgroup_values(x[["subgroup_values"]]),
    observed = .pex_norm_observed(x[["observed"]]),
    parameter_groups = .pex_norm_parameter_groups(x[["parameter_groups"]]),
    constraints = .pex_norm_constraints(x[["constraints"]]),
    expected = .pex_norm_expected(x[["expected"]]),
    budget = .pex_norm_budget(x[["budget"]]),
    price_changes = .pex_norm_price_changes(x[["price_changes"]]),
    review_notes = .pex_norm_review_notes(x[["review_notes"]]),
    present = .pex_norm_present(x[["present"]]),
    sealed = .pex_norm_sealed(x[["sealed"]]),
    budget_scenarios = .pex_norm_budget_scenarios(x[["budget_scenarios"]]),
    budget_prevalent = .pex_norm_budget_prevalent(x[["budget_prevalent"]]),
    calibration_targets = .pex_norm_calibration_targets(x[["calibration_targets"]]),
    calibration_parameters = .pex_norm_calibration_parameters(x[["calibration_parameters"]]),
    items = .pex_norm_items(x[["items"]]),
    events = .pex_norm_events(x[["events"]]),
    timed_changes = .pex_norm_timed_changes(x[["timed_changes"]]),
    resources = .pex_norm_resources(x[["resources"]]),
    reactions = .pex_norm_reactions(x[["reactions"]]),
    outcomes = .pex_norm_outcomes(x[["outcomes"]]),
    patient_data = .pex_norm_patient_data(x[["patient_data"]]),
    nodes = nodes,
    node_values = .pex_expand(x[["node_values"]], "node_values", c("node", "value"),
                              strategies$name,
                              list(node = nodes$name,
                                   value = .pex_tree_value_names(cost_categories$name,
                                                                 natural_outcomes$name)))
  )
  structure(model, class = "pex_model")
}

# Validation ----------------------------------------------------------------------

.pex_checks_df <- function(severity = character(), section = character(),
                           item = character(), message = character()) {
  structure(data.frame(severity = severity, section = section, item = item,
                       message = message, stringsAsFactors = FALSE),
            class = c("pex_checks", "data.frame"))
}

.pex_new_log <- function() {
  log <- new.env(parent = emptyenv())
  log$rows <- list()
  log$add <- function(severity, section, item, ...) {
    log$rows[[length(log$rows) + 1L]] <- c(severity, section, item,
                                           paste0(...))
  }
  log
}

.pex_log_df <- function(log) {
  if (length(log$rows) == 0L) return(.pex_checks_df())
  m <- do.call(rbind, log$rows)
  .pex_checks_df(m[, 1], m[, 2], m[, 3], m[, 4])
}

.pex_q <- function(x) paste0("'", x, "'")

.pex_check_names <- function(log, section, label, names, max_chars = .pex_max_name_chars) {
  if (any(!nzchar(names))) {
    log$add("error", section, "", label, " names cannot be empty.")
  }
  dup <- unique(names[duplicated(names) & nzchar(names)])
  for (d in dup) log$add("error", section, d, label, " names must be unique: ",
                         .pex_q(d), " is used more than once.")
  long <- names[nchar(names) > max_chars]
  for (l in long) log$add("error", section, l, label, " name ", .pex_q(l),
                          " is longer than ", max_chars, " characters.")
}

# `suffixes` are endings a name cannot have (WARDEN's, in simulations).
.pex_check_identifiers <- function(log, section, label, names,
                                   reserved = .pex_reserved_names(), suffixes = character()) {
  for (nm in names[nzchar(names)]) {
    ending <- suffixes[endsWith(nm, suffixes)]
    if (!grepl("^[A-Za-z][A-Za-z0-9_.]*$", nm)) {
      log$add("error", section, nm, label, " ", .pex_q(nm), " is not a valid ",
              "name: start with a letter and use only letters, numbers, '_' ",
              "and '.'.")
    } else if (nm %in% reserved) {
      log$add("error", section, nm, label, " ", .pex_q(nm), " is a reserved ",
              "name; choose another.")
    } else if (length(ending) > 0L) {
      log$add("error", section, nm, label, " ", .pex_q(nm), " is a reserved name: ",
              "the simulation engine gives names ending in ", .pex_q(ending[1L]),
              " to its own values; choose another.")
    }
  }
}

.pex_check_settings <- function(log, model) {
  s <- model$settings
  ok_num <- function(x) is.numeric(x) && length(x) == 1L && is.finite(x)
  # A simulation (see .pex_check_des_settings()) and a decision tree have no
  # cycles.
  cohort <- !model$type %in% c("des", "decision_tree")
  # A simulation's clock in another unit (item 221).
  unit <- s$time_unit %||% "years"
  if (!identical(unit, "years")) {
    if (!identical(model$type, "des")) {
      log$add("error", "Settings", "time_unit", "The unit of time is for simulations; a ",
              "cohort model's cycles take their length in years (cycle_unit shows it).")
    } else if (any(model$resources$kind == "units")) {
      log$add("error", "Settings", "time_unit", "A clock in ", unit, " is not for models ",
              "with resources of units, whose statistics are kept in years: use years.")
    }
  }
  if (cohort && (!ok_num(s$cycle_length) || s$cycle_length <= 0)) {
    log$add("error", "Settings", "cycle_length",
            "Cycle length must be a positive number of years.")
  }
  if (cohort && (!ok_num(s$n_cycles) || s$n_cycles != round(s$n_cycles) ||
                 s$n_cycles < 1 || s$n_cycles > .pex_max_cycles)) {
    log$add("error", "Settings", "n_cycles", "The number of cycles must be a ",
            "whole number between 1 and ", .pex_max_cycles, ".")
  }
  for (k in c("discount_costs", "discount_effects")) {
    lab <- if (k == "discount_costs") "costs" else "effects"
    v <- s[[k]]
    if (!ok_num(v) || v < 0 || v >= 1) {
      log$add("error", "Settings", k, "The discount rate for ", lab,
              " must be at least 0% and less than 100% per year.")
    } else if (v > 0.15) {
      log$add("warning", "Settings", k, "The discount rate for ", lab, " is ",
              signif(100 * v, 4), "% per year, which is unusually high (guidelines ",
              "use about 1.5% to 5%).")
    }
    # A parameter of the setting's name holds the rate (item 109), per year.
    row <- match(k, model$parameters$name)
    if (is.na(row)) next
    unit <- model$parameters$unit[row] %||% ""
    if (model$type %in% c("markov", "psm") && !(unit %in% c("", "years", "per year"))) {
      log$add("error", "Parameters", k, "The parameter ", .pex_q(k), " holds the discount ",
              "rate for ", lab, " per year: leave its unit blank.")
    } else if (model$type == "des") {
      log$add("warning", "Parameters", k, "A simulation takes its discount rate for ", lab,
              " from the settings: the parameter ", .pex_q(k), " does not change it.")
    }
  }
  .pex_check_cycle_changes(log, model)
  # The exact time in each state needs rates (item 207).
  if (identical(s$correction, "exact") &&
      !(model$type == "markov" && identical(s$transitions, "rates"))) {
    log$add("error", "Settings", "correction", "The exact time in each state integrates the ",
            "yearly rates of a Markov model: choose transitions = \"rates\", or another ",
            "within-cycle correction.")
  }
  # The PSA's copula and random number generator (items 227, 232); files
  # written before have neither.
  if (!is.null(s$psa_copula) && !isTRUE(s$psa_copula %in% .pex_choices$psa_copula)) {
    log$add("error", "Settings", "psa_copula", "The PSA's copula must be \"gaussian\" or ",
            "\"t\".")
  }
  if (!is.null(s$psa_copula_df) && (!ok_num(s$psa_copula_df) || s$psa_copula_df <= 0)) {
    log$add("error", "Settings", "psa_copula_df", "The t copula's degrees of freedom must be ",
            "a number above 0.")
  }
  if (!is.null(s$psa_rng) && !isTRUE(s$psa_rng %in% .pex_choices$psa_rng)) {
    log$add("error", "Settings", "psa_rng", "The PSA's random number generator must be one of ",
            paste(.pex_choices$psa_rng, collapse = ", "), ".")
  }
  # Rates that change after some years (D249), in one or more steps (D261),
  # for cohort models.
  after <- s$discount_after %||% NA_real_
  if (!all(is.na(after))) {
    if (anyNA(after) || any(!is.finite(after)) || any(after <= 0) || is.unsorted(after, TRUE)) {
      log$add("error", "Settings", "discount_after", "The years after which the discount ",
              "rates change must be numbers above 0, each above the one before, or empty ",
              "for one rate.")
    } else if (model$type == "des") {
      log$add("error", "Settings", "discount_after", "A simulation discounts at one rate: ",
              "rates that change after some years are for Markov and partitioned survival ",
              "models.")
    } else if (cohort && ok_num(s$n_cycles) && ok_num(s$cycle_length) &&
               after[1L] >= .pex_horizon_years(s)) {
      log$add("warning", "Settings", "discount_after", "The discount rates change after ",
              .pex_num_label(after[1L], 6), " years, at or after the time horizon, so the ",
              "later rates are not used.")
    }
    for (k in c("discount_costs_after", "discount_effects_after")) {
      v <- s[[k]] %||% NA_real_
      what <- if (k == "discount_costs_after") "costs" else "effects"
      if (!length(v) %in% c(1L, length(after))) {
        log$add("error", "Settings", k, "Give one later discount rate for ", what, ", or one ",
                "for each of the ", length(after), " changes.")
      } else if (any(!is.na(v) & !(is.finite(v) & v >= 0 & v < 1))) {
        log$add("error", "Settings", k, "The discount rate for ", what, " after the change ",
                "must be at least 0% and less than 100% per year.")
      }
    }
  }
  if (!ok_num(s$wtp) || s$wtp < 0) {
    log$add("error", "Settings", "wtp",
            "The willingness-to-pay threshold must be a number of at least 0.")
  }
  if (!is.na(s$comparator) && !s$comparator %in% model$strategies$name) {
    log$add("error", "Settings", "comparator", "Comparator strategy ",
            .pex_q(s$comparator), " does not exist.")
  }
  # The general population's risk of death as the lowest (D225) and its
  # utilities by age (D226); the formula of the age at the start is checked
  # with the others (.pex_compile()).
  mt <- s$mortality_table
  un <- s$utility_norms
  has_mt <- length(mt) == 1L && !is.na(mt)
  has_un <- length(un) == 1L && !is.na(un)
  if (!has_mt && !has_un) return(invisible())
  if (!model$type %in% c("markov", "psm")) {
    tree <- model$type != "des"
    if (has_mt) {
      log$add("error", "Settings", "mortality_table", "The general population's risk of ",
              "death as the lowest is for Markov and partitioned survival models; ",
              if (tree) {
                "a decision tree has no time."
              } else {
                "a simulation draws death from other causes in its formulas."
              })
    }
    if (has_un) {
      log$add("error", "Settings", "utility_norms", "Utilities that fall with age as the ",
              "general population's are for Markov and partitioned survival models; ",
              if (tree) {
                "a decision tree has no time."
              } else {
                "a simulation gives utilities by age in its formulas."
              })
    }
    return(invisible())
  }
  if (has_mt) {
    y <- model$tables$y[model$tables$name == mt]
    if (length(y) == 0L) {
      log$add("error", "Settings", "mortality_table", "There is no lookup table ",
              .pex_q(mt), " for the general population's risk of death: add a country's ",
              "life table (5. Parameters, Lookup tables) or choose another table.")
    } else if (any(!is.finite(y) | y < 0 | y > 1)) {
      log$add("error", "Settings", "mortality_table", "The table ", .pex_q(mt),
              " must hold yearly probabilities of death, from 0 to 1.")
    }
    if (!any(model$states$dead)) {
      log$add("error", "Settings", "mortality_table", "The general population's risk of ",
              "death needs a state marked as dead (3. Health states).")
    }
  }
  if (has_un) {
    y <- model$tables$y[model$tables$name == un]
    if (length(y) == 0L) {
      log$add("error", "Settings", "utility_norms", "There is no lookup table ",
              .pex_q(un), " for the general population's utilities: add utility norms ",
              "(5. Parameters, Lookup tables) or choose another table.")
    } else if (any(!is.finite(y) | y <= 0 | y > 1)) {
      log$add("error", "Settings", "utility_norms", "The table ", .pex_q(un),
              " must hold the general population's utilities, above 0 and at most 1.")
    }
  }
  if (length(s$start_age) != 1L || is.na(s$start_age)) {
    log$add("error", "Settings", "start_age", "Give the cohort's age at the start, a ",
            "number or a parameter, for the general population's ",
            if (has_mt && has_un) {
              "risk of death and utilities."
            } else if (has_mt) {
              "risk of death."
            } else {
              "utilities."
            })
  }
}

.pex_check_states <- function(log, model) {
  st <- model$states
  if (nrow(st) == 0L) {
    log$add("error", "States", "", "Add at least one health state.")
    return(invisible())
  }
  .pex_check_names(log, "States", "State", st$name)
  if (nrow(st) == 1L) {
    log$add("warning", "States", st$name, "The model has a single state.")
  }
  # A partitioned survival model takes its starting shares from the curves and
  # checks its dead state in .pex_check_psm().
  if (model$type != "psm") {
    if (any(!is.finite(st$initial)) || any(st$initial < 0)) {
      log$add("error", "States", "initial", "Initial proportions must be numbers ",
              "of at least 0.")
    } else if (abs(sum(st$initial) - 1) > 1e-6) {
      log$add("error", "States", "initial", "Initial proportions must sum to 1 ",
              "(they sum to ", format(sum(st$initial), digits = 6), ").")
    }
    if (!any(st$dead)) {
      log$add("warning", "States", "", "No state is marked as dead, so life ",
              "years count every state.")
    }
  }
  lim <- st$max_cycle_in_state
  for (k in which(!is.na(lim) & !(is.finite(lim) & lim >= 1 & lim == round(lim)))) {
    log$add("error", "States", st$name[k], "State ", .pex_q(st$name[k]), ": the ",
            "time in the state can be tracked up to a whole number of cycles of ",
            "at least 1; leave it empty to track it over the whole time horizon.")
  }
}

.pex_check_strategies <- function(log, model) {
  sg <- model$strategies
  if (nrow(sg) == 0L) {
    log$add("error", "Strategies", "", "Add at least one strategy.")
    return(invisible())
  }
  .pex_check_names(log, "Strategies", "Strategy", sg$name)
  if (nrow(sg) == 1L) {
    log$add("warning", "Strategies", sg$name, "Add a second strategy to ",
            "compare costs and effects.")
  }
}

# The names a cost category cannot have: the other values of states share
# their column, and a tree's values are also its probabilities and life years
# (D119).
.pex_reserved_categories <- function(type) {
  c("utility", "qaly", if (identical(type, "decision_tree")) c("probability", "ly"))
}

.pex_check_categories <- function(log, model) {
  cc <- model$cost_categories
  if (nrow(cc) == 0L) {
    log$add("warning", "Costs", "", "There are no cost categories, so all ",
            "costs are zero.")
    return(invisible())
  }
  .pex_check_names(log, "Costs", "Cost category", cc$name)
  for (nm in intersect(cc$name, .pex_reserved_categories(model$type))) {
    log$add("error", "Costs", nm, "Cost category ", .pex_q(nm),
            " is a reserved name; choose another.")
  }
  for (k in which(!cc$unit %in% c("", .pex_cost_unit_names))) {
    log$add("error", "Costs", cc$name[k], "Cost category ", .pex_q(cc$name[k]),
            ": the unit must be \"cycle\" or \"year\" (not ", .pex_q(cc$unit[k]), ").")
  }
}

# Outcomes counted in their own units (D255): names as cost categories have,
# none of a cost category or of another value of the states, and known
# units and directions. A simulation counts its outcomes in its own section.
.pex_check_natural_outcomes <- function(log, model) {
  no <- model$natural_outcomes
  if (is.null(no) || nrow(no) == 0L) return(invisible())
  if (model$type == "des") {
    log$add("warning", "Outcomes", "", "A simulation counts its outcomes in its outcomes of ",
            "kind \"other\", so its outcomes counted in their own units are not used.")
    return(invisible())
  }
  .pex_check_names(log, "Outcomes", "Outcome", no$name)
  taken <- c(.pex_reserved_categories(model$type), model$cost_categories$name)
  for (nm in intersect(no$name, taken)) {
    log$add("error", "Outcomes", nm, "Outcome ", .pex_q(nm), " has the name of ",
            if (nm %in% model$cost_categories$name) "a cost category" else "another value",
            "; choose another.")
  }
  for (k in which(!no$unit %in% .pex_cost_unit_names)) {
    log$add("error", "Outcomes", no$name[k], "Outcome ", .pex_q(no$name[k]),
            ": the unit must be \"cycle\" or \"year\" (not ", .pex_q(no$unit[k]), ").")
  }
  for (k in which(!no$better %in% c("fewer", "more"))) {
    log$add("error", "Outcomes", no$name[k], "Outcome ", .pex_q(no$name[k]),
            ": better must be \"fewer\" or \"more\" (not ", .pex_q(no$better[k]), ").")
  }
}

# Parameters used where a negative value is valid, directly or through the
# formulas that give names their values (calculations, and a simulation's
# items and the reactions that set them): inside exp(), as the value or the
# mean or location of pnorm() or plogis(), or in an argument of
# .pex_signed_args (a spline curve's coefficients, a Gompertz shape, a
# lognormal meanlog, a generalized gamma's mu and Q, waning_hr()'s start and
# time on treatment) or, in simulations, of .pex_des_signed_args, and in
# those of draw_tte() and qtimecov() that take any number for the
# distribution. The warning about normal distributions below 0 does not
# apply to them (D67, D70, D74, D110, D129).
.pex_signed_parameters <- function(model) {
  # Calls are matched against the functions the formulas call: the
  # sandbox's (the web version has no WARDEN waning_hr(), for one), then
  # WARDEN's templates, as the checks of simulations match them, then the
  # functions of stats, MASS and flexsurv, by name: only the desktop runs
  # simulations.
  sandbox <- .pex_sandbox()
  templates <- c(.pex_des_compiled, .pex_des_seeded, .pex_des_timed)
  function_of <- function(fn) {
    f <- get0(fn, envir = sandbox, mode = "function", inherits = FALSE)
    if (is.null(f)) f <- templates[[fn]]
    if (is.null(f)) {
      pkg <- if (fn %in% .pex_des_stats_funs) "stats"
             else if (fn == "mvrnorm") "MASS"
             else "flexsurv"
      f <- getExportedValue(pkg, fn)
    }
    f
  }
  signed_args <- c(.pex_signed_args, .pex_des_signed_args)
  matched <- c(names(signed_args), "draw_tte", "qtimecov")
  # The arguments of `m`, a call of `fn` matched to its arguments, that take
  # any number. qtimecov()'s distribution is "exp" unless given.
  args_of <- function(fn, m) {
    if (!fn %in% c("draw_tte", "qtimecov")) return(signed_args[[fn]])
    dist <- m[["dist"]]
    if (fn == "qtimecov" && is.null(dist)) dist <- "exp"
    if (!is.character(dist) || length(dist) != 1L) return(NULL)
    if (fn == "draw_tte") return(.pex_draw_tte_signed[[dist]])
    pars <- .pex_qtimecov_pars[[dist]]
    names(pars)[vapply(pars, \(p) p[[2L]] == "any", TRUE)]
  }
  signed_vars <- function(e) {
    if (!is.call(e)) return(character())
    fn <- if (is.symbol(e[[1L]])) as.character(e[[1L]]) else ""
    found <- if (fn == "exp") {
      all.vars(e)
    } else if (fn %in% matched) {
      m <- tryCatch(match.call(function_of(fn), e), error = \(err) NULL)
      if (!is.null(m)) unlist(lapply(args_of(fn, m), \(arg) all.vars(m[[arg]])))
    }
    c(found, unlist(lapply(as.list(e)[-1L], signed_vars)))
  }
  parse_all <- function(text) {
    lapply(text, \(x) tryCatch(.pex_parse(x, ""), error = \(err) NULL))
  }
  calc <- model$calculations
  calc_expr <- parse_all(calc$expression)
  value_names <- calc$name
  value_expr <- calc_expr
  if (model$type == "des") {
    rx <- model$reactions
    sets <- rx$action == "set"
    item_expr <- parse_all(model$items$expression)
    react_expr <- parse_all(rx$expression)
    formulas <- c(item_expr, parse_all(model$resources$expression), react_expr,
                  parse_all(rx$condition))
    value_names <- c(value_names, model$items$name, rx$target[sets])
    value_expr <- c(value_expr, item_expr, react_expr[sets])
  } else {
    formulas <- parse_all(if (model$type == "decision_tree") {
      model$node_values$expression
    } else {
      c(model$transitions$expression, model$curves$expression,
        if (model$type == "markov") model$initial_shares$expression,
        model$state_values$expression, model$entry_values$expression,
        model$start_values$expression)
    })
  }
  found <- unique(unlist(lapply(c(formulas, calc_expr), signed_vars)))
  repeat {
    more <- setdiff(unlist(lapply(value_expr[value_names %in% found], all.vars)), found)
    if (length(more) == 0L) break
    found <- c(found, more)
  }
  intersect(found, model$parameters$name)
}

.pex_check_parameters <- function(log, model) {
  p <- model$parameters
  signed <- NULL
  for (k in seq_len(nrow(p))) {
    nm <- p$name[k]
    lab <- paste0("Parameter ", .pex_q(nm), ": ")
    v <- p$value[k]
    se <- p$se[k]
    lo <- p$min[k]
    hi <- p$max[k]
    if (!is.finite(v)) {
      log$add("error", "Parameters", nm, lab, "the value is missing or not a number.")
      next
    }
    u <- p$unit[k] %||% ""
    if (nzchar(u) && !u %in% c(names(.pex_param_units), .pex_dimension_units)) {
      log$add("error", "Parameters", nm, lab, "unknown unit ", .pex_q(u), ". Use one of: ",
              paste(c(names(.pex_param_units), .pex_dimension_units), collapse = ", "),
              ", or none.")
    } else if (u %in% names(.pex_param_units) && identical(p$dist[k], "dirichlet")) {
      log$add("error", "Parameters", nm, lab, "a share of a Dirichlet group has no time or ",
              "rate unit.")
    }
    d <- p$dist[k]
    if (!d %in% .pex_choices$dist) {
      log$add("error", "Parameters", nm, lab, "unknown distribution ",
              .pex_q(d), ". Use one of: ",
              paste(.pex_choices$dist, collapse = ", "), ".")
      next
    }
    need_se <- function(dname) {
      if (!is.finite(se) || se <= 0) {
        log$add("error", "Parameters", nm, lab, "a ", dname, " distribution ",
                "needs a standard error greater than 0.")
        return(FALSE)
      }
      TRUE
    }
    switch(d,
      normal = {
        below <- if (need_se("normal") && v > 0) stats::pnorm(0, v, se) else 0
        if (below > 0.001 && is.null(signed)) signed <- .pex_signed_parameters(model)
        if (below > 0.001 && !nm %in% signed) {
          log$add("warning", "Parameters", nm, lab, "its normal distribution gives values ",
                  "below 0 in ", signif(100 * below, 2), "% of PSA samples. If it cannot be ",
                  "negative, as a cost or a probability cannot, a gamma, lognormal or ",
                  "(between 0 and 1) beta distribution keeps it in range.")
        }
      },
      beta = {
        if (v <= 0 || v >= 1) {
          log$add("error", "Parameters", nm, lab, "a beta distribution needs ",
                  "a value strictly between 0 and 1.")
        } else if (need_se("beta") && se^2 >= v * (1 - v)) {
          log$add("error", "Parameters", nm, lab, "the standard error is too ",
                  "large for a beta distribution with mean ", v, " (it must be ",
                  "below ", signif(sqrt(v * (1 - v)), 4), ").")
        }
      },
      gamma = {
        if (v <= 0) {
          log$add("error", "Parameters", nm, lab, "a gamma distribution ",
                  "needs a value greater than 0.")
        } else {
          need_se("gamma")
        }
      },
      lognormal = {
        if (v <= 0) {
          log$add("error", "Parameters", nm, lab, "a lognormal distribution ",
                  "needs a value greater than 0.")
        } else {
          need_se("lognormal")
        }
      },
      uniform = {
        if (!is.finite(lo) || !is.finite(hi) || lo >= hi) {
          log$add("error", "Parameters", nm, lab, "a uniform distribution ",
                  "needs min below max.")
        } else if (v < lo || v > hi) {
          log$add("warning", "Parameters", nm, lab, "the value is outside ",
                  "the uniform range [", lo, ", ", hi, "].")
        }
      },
      triangular = {
        if (!is.finite(lo) || !is.finite(hi) || lo >= hi) {
          log$add("error", "Parameters", nm, lab, "a triangular ",
                  "distribution needs min below max.")
        } else if (v < lo || v > hi) {
          log$add("error", "Parameters", nm, lab, "the value (the mode of the ",
                  "triangular distribution) must be between min and max.")
        }
      },
      pert = {
        if (!is.finite(lo) || !is.finite(hi) || lo >= hi) {
          log$add("error", "Parameters", nm, lab, "a PERT distribution needs min below max.")
        } else if (v < lo || v > hi) {
          log$add("error", "Parameters", nm, lab, "the value (the mode of the PERT ",
                  "distribution) must be between min and max.")
        }
      },
      truncnormal = ,
      truncgamma = ,
      trunclognormal = {
        # A normal, gamma or lognormal distribution cut at min and max (D209,
        # D329): its value is the mean (the lognormal's median) before the cut.
        kind <- c(truncnormal = "normal", truncgamma = "gamma", trunclognormal = "lognormal")[[d]]
        if (kind != "normal" && v <= 0) {
          log$add("error", "Parameters", nm, lab, "a truncated ", kind, " distribution ",
                  "needs a value greater than 0.")
        } else if (!need_se(paste("truncated", kind))) {
          NULL
        } else if (is.finite(lo) && is.finite(hi) && lo >= hi) {
          log$add("error", "Parameters", nm, lab, "a truncated ", kind, " distribution needs ",
                  "min below max.")
        } else if (kind != "normal" && is.finite(hi) && hi <= 0) {
          log$add("error", "Parameters", nm, lab, "a truncated ", kind, " distribution needs ",
                  "a max above 0.")
        } else if ((is.finite(lo) && v < lo) || (is.finite(hi) && v > hi)) {
          log$add("error", "Parameters", nm, lab, "the value (the ",
                  if (kind == "lognormal") "median" else "mean", " of the ", kind,
                  " distribution before it is cut) must be between min and max.")
        } else if (!is.finite(lo) && !is.finite(hi)) {
          log$add("warning", "Parameters", nm, lab, "a truncated ", kind, " distribution ",
                  "without a min or a max is a ", kind, " distribution: give the bounds that ",
                  "cut it.")
        }
      },
      shiftedgamma = ,
      shiftedlognormal = {
        # A gamma or lognormal distribution that starts at min (item 230).
        kind <- sub("^shifted", "", d)
        if (!is.finite(lo)) {
          log$add("error", "Parameters", nm, lab, "a shifted ", kind, " distribution needs ",
                  "min, where it starts.")
        } else if (!(v > lo)) {
          log$add("error", "Parameters", nm, lab, "the value (the ",
                  if (kind == "lognormal") "median" else "mean", " of the shifted ", kind,
                  " distribution) must be above min, where it starts.")
        } else {
          need_se(paste("shifted", kind))
        }
      },
      dirichlet = {
        if (v <= 0 || v >= 1) {
          log$add("error", "Parameters", nm, lab, "a Dirichlet distribution needs a value ",
                  "strictly between 0 and 1 (where an analysis, scenario or subgroup sets ",
                  "other probabilities of its group, it takes what they leave of 1).")
        }
      },
      fixed = ,
      samples = NULL
    )
    has_lo <- is.finite(p$dsa_low[k])
    has_hi <- is.finite(p$dsa_high[k])
    if (xor(has_lo, has_hi)) {
      log$add("warning", "Parameters", nm, lab, "DSA needs both a low and a ",
              "high value; this parameter will not be varied.")
    } else if (has_lo && has_hi && (v < min(p$dsa_low[k], p$dsa_high[k]) ||
                                    v > max(p$dsa_low[k], p$dsa_high[k]))) {
      log$add("warning", "Parameters", nm, lab, "the base value is outside ",
              "the DSA range.")
    }
  }
  .pex_check_samples(log, model)
  .pex_check_dirichlet(log, model)
}

# The groups of probabilities drawn together from a Dirichlet distribution
# (D183). Each parameter whose distribution is "dirichlet" is in one row of
# the table, with a count above 0; a group has two or more such parameters,
# whose values add up to 1. Rows of parameters with another distribution
# are not used. While a row has a problem, the checks of the groups wait. A
# value far from its count's share of the group's total is reported: the
# draws keep the values as their means.
.pex_check_dirichlet <- function(log, model) {
  p <- model$parameters
  dr <- model$dirichlet
  members <- p$name[p$dist == "dirichlet"]
  for (nm in setdiff(members, dr$parameter)) {
    log$add("error", "Parameters", nm, "Parameter ", .pex_q(nm), ": a Dirichlet distribution ",
            "needs the parameter in a group of the Dirichlet table, with its count.")
  }
  if (nrow(dr) == 0L) return(invisible(NULL))
  usable <- TRUE
  repeated <- duplicated(dr$parameter)
  for (k in seq_len(nrow(dr))) {
    nm <- dr$parameter[k]
    problem <- if (!nzchar(dr$group[k])) {
      "give the name of its group."
    } else if (!nzchar(nm)) {
      "choose a parameter."
    } else if (!nm %in% p$name) {
      paste0(.pex_q(nm), " is not a parameter of the model.")
    } else if (repeated[k]) {
      paste0(.pex_q(nm), " is in more than one row: a parameter can be in one group only.")
    } else if (!is.finite(dr$count[k]) || dr$count[k] <= 0) {
      "the count must be a number greater than 0."
    }
    if (!is.null(problem)) {
      log$add("error", "Dirichlet", nm, "Dirichlet row ", k, ": ", problem)
      usable <- FALSE
    } else if (!nm %in% members) {
      log$add("warning", "Dirichlet", nm, "Dirichlet row ", k, ": ", .pex_q(nm),
              " has the distribution ", p$dist[match(nm, p$name)], ", so the PSA does not ",
              "use this row.")
    }
  }
  if (!usable) return(invisible(NULL))
  for (g in .pex_dirichlet_groups(model)) {
    lab <- paste0("Dirichlet group ", .pex_q(g$group), ": ")
    if (length(g$parameter) < 2L) {
      log$add("error", "Dirichlet", g$parameter, lab, "a group needs two or more parameters ",
              "with the distribution dirichlet, such as the probabilities of all the ways ",
              "out of a state.")
      next
    }
    v <- g$value
    if (any(!is.finite(v) | v <= 0 | v >= 1)) next
    if (abs(sum(v) - 1) > 0.001) {
      log$add("error", "Dirichlet", paste(g$parameter, collapse = ", "), lab, "the values of ",
              .pex_and(.pex_q(g$parameter)), " add up to ", .pex_num_label(sum(v), 6),
              ", not 1: a group holds probabilities that add up to 1, such as those of all ",
              "the ways out of a state.")
      next
    }
    share <- g$count / sum(g$count)
    off <- which(abs(v - share) > 5e-4)
    if (length(off) > 0L) {
      k <- off[1L]
      log$add("warning", "Dirichlet", g$parameter[k], lab, "the value of ",
              .pex_q(g$parameter[k]), " (", .pex_num_label(v[k], 6), ") is not its count's ",
              "share of the group's total (", .pex_num_label(g$count[k], 6), " of ",
              .pex_num_label(sum(g$count), 6), ", ", .pex_num_label(share[k], 6), "). The PSA ",
              "draws the group around the values, with the total of the counts as its weight ",
              "of evidence.")
    }
  }
  invisible(NULL)
}

# The groups of the Dirichlet table (D183), in the order of their first
# rows: each with its name, its parameters with the distribution
# "dirichlet" in the order of its rows, their columns in the parameters
# table, values and counts, and the parameters of the Dirichlet
# distribution, alpha: the values' shares of their sum times the total of
# the counts, so that the draws have the values as their means and the
# counts' total as their concentration. Rows whose parameter has another
# distribution, or is repeated, are left out.
.pex_dirichlet_groups <- function(model) {
  dr <- model$dirichlet
  if (is.null(dr) || nrow(dr) == 0L) return(list())
  p <- model$parameters
  col <- match(dr$parameter, p$name)
  keep <- !is.na(col) & !duplicated(dr$parameter) & nzchar(dr$group)
  keep[keep] <- p$dist[col[keep]] == "dirichlet"
  dr <- dr[keep, , drop = FALSE]
  col <- col[keep]
  rows <- split(seq_len(nrow(dr)), factor(dr$group, unique(dr$group)))
  unname(lapply(rows, function(r) {
    value <- p$value[col[r]]
    list(group = dr$group[r[1L]], parameter = dr$parameter[r], col = col[r], value = value,
         count = dr$count[r], alpha = value / sum(value) * sum(dr$count[r]))
  }))
}

# The sets of samples for the PSA (D127) and the parameters drawn from them.
# The problems of rows come first, one message per kind (and per unknown
# parameter) at its first row; while there are any, the checks of the sets
# wait. Each parameter of a set then has one value for each sample from 1 to
# the set's last, is in one set only and, if drawn from it, has its value
# within the range of its samples.
.pex_check_samples <- function(log, model) {
  p <- model$parameters
  sm <- model$samples
  # A set can have a million rows: the checks look at the names of the sets
  # and parameters first, and at each row only to find a problem.
  set_names <- unique(sm$set)
  par_names <- unique(sm$parameter)
  drawn <- p$name[p$dist == "samples"]
  for (nm in setdiff(drawn, par_names)) {
    log$add("error", "Parameters", nm, "Parameter ", .pex_q(nm), ": a samples distribution ",
            "needs its samples in the samples table.")
  }
  if (nrow(sm) == 0L) return(invisible(NULL))
  sec <- "Samples"
  num <- \(x) format(x, scientific = FALSE, trim = TRUE)
  # A (set, parameter) pair is one key, numbered by its first row.
  set_id <- match(sm$set, set_names)
  par_id <- match(sm$parameter, par_names)
  key <- (set_id - 1) * length(par_names) + par_id
  first <- which(!duplicated(key))
  # Samples that the PSA does not use, of the parameters with another
  # distribution.
  k <- match(sm$parameter[first], p$name)
  unused <- first[!is.na(k) & nzchar(sm$set[first]) & p$dist[k] != "samples"]
  for (r in unused) {
    log$add("warning", sec, sm$parameter[r], "Samples: set ", .pex_q(sm$set[r]),
            " has samples of ", .pex_q(sm$parameter[r]), ", whose distribution is ",
            p$dist[match(sm$parameter[r], p$name)], ", so the PSA does not use them.")
  }
  row_error <- function(rows, ...) {
    more <- length(rows) - 1L
    log$add("error", sec, "", "Samples row ", rows[1L],
            if (more > 0L) {
              paste0(" (and ", formatC(more, format = "d", big.mark = ","), " more ",
                     if (more == 1L) "row" else "rows", ")")
            }, ": ", ...)
  }
  s <- sm$sample
  r <- range(s)
  whole <- all(is.finite(r)) && r[1L] >= 1 && all(s == round(s))
  bad <- list(
    if (all(nzchar(set_names))) integer(0) else which(!nzchar(sm$set)),
    if (whole) integer(0) else which(!is.finite(s) | s < 1 | s != round(s)),
    if (all(nzchar(par_names))) integer(0) else which(!nzchar(sm$parameter)))
  rules <- c("give the name of its set.", "the sample must be a whole number of 1 or more.",
             "choose a parameter.")
  for (j in seq_along(bad)) if (length(bad[[j]]) > 0L) row_error(bad[[j]], rules[j])
  unknown <- par_names[nzchar(par_names) & !par_names %in% p$name]
  for (nm in unknown) {
    row_error(which(sm$parameter == nm), .pex_q(nm), " is not a parameter of the model.")
  }
  values <- if (all(is.finite(range(sm$value)))) integer(0) else which(!is.finite(sm$value))
  if (length(values) > 0L) row_error(values, "the value must be a finite number.")
  if (any(lengths(bad) > 0L) || length(unknown) > 0L || length(values) > 0L) {
    return(invisible(NULL))
  }
  sets <- split(sm$set[first], sm$parameter[first])
  several <- names(sets)[lengths(sets) > 1L]
  for (nm in several) {
    log$add("error", sec, nm, "Samples: ", .pex_q(nm), " is in more than one set (",
            .pex_and(.pex_q(sets[[nm]])), "): a parameter can be in one set only.")
  }
  # Each set's last sample, and each key's rows in the order of the keys.
  last <- vapply(split(sm$sample, set_id), max, 0)
  for (g in split(seq_len(nrow(sm)), match(key, key[first]))) {
    s <- sm$sample[g]
    set <- sm$set[g[1L]]
    nm <- sm$parameter[g[1L]]
    d <- anyDuplicated(s)
    if (d > 0L) {
      log$add("error", sec, nm, "Samples: set ", .pex_q(set), " gives sample ", num(s[d]),
              " of ", .pex_q(nm), " more than once (rows ", .pex_and(g[s == s[d]]), ").")
    } else if (length(s) < last[[set_id[g[1L]]]]) {
      u <- sort(s)
      missing <- match(FALSE, u == seq_along(u))
      if (is.na(missing)) missing <- length(u) + 1L
      log$add("error", sec, nm, "Samples: set ", .pex_q(set), " has no value of ", .pex_q(nm),
              " for sample ", num(missing), ".")
    }
  }
  by_parameter <- split(sm$value, par_id)
  lo <- stats::setNames(vapply(by_parameter, min, 0), par_names)
  hi <- stats::setNames(vapply(by_parameter, max, 0), par_names)
  for (k in which(p$dist == "samples" & p$name %in% sm$parameter & !p$name %in% several)) {
    nm <- p$name[k]
    v <- p$value[k]
    if (is.finite(v) && (v < lo[[nm]] || v > hi[[nm]])) {
      log$add("warning", "Parameters", nm, "Parameter ", .pex_q(nm), ": the value (",
              .pex_num_label(v, 6), ") is outside the range of its samples (",
              .pex_num_label(lo[[nm]], 6), " to ", .pex_num_label(hi[[nm]], 6), ").")
    }
  }
  invisible(NULL)
}

# Correlations between parameters for the PSA (D53). The rows are checked
# first; the correlations of each group of parameters linked by them must
# then be consistent, which a Cholesky factorization of their matrix tests.
.pex_check_correlations <- function(log, model) {
  cr <- model$correlations
  if (nrow(cr) == 0L) return(invisible(NULL))
  par <- model$parameters
  uncertain <- par$name[par$dist != "fixed"]
  drawn <- par$name[par$dist == "samples"]
  grouped <- par$name[par$dist == "dirichlet"]
  a <- cr$parameter_1
  b <- cr$parameter_2
  repeated <- duplicated(paste(pmin(a, b), pmax(a, b), sep = "\r"))
  usable <- TRUE
  for (k in seq_len(nrow(cr))) {
    lab <- paste0("Correlation of ", .pex_q(a[k]), " and ", .pex_q(b[k]), ": ")
    problem <- if (!nzchar(a[k]) || !nzchar(b[k])) {
      paste0("Correlations row ", k, ": choose two parameters.")
    } else if (!all(c(a[k], b[k]) %in% par$name)) {
      paste0(lab, .pex_q(setdiff(c(a[k], b[k]), par$name)[1L]),
             " is not a parameter of the model.")
    } else if (a[k] == b[k]) {
      paste0(lab, "choose two different parameters.")
    } else if (!all(c(a[k], b[k]) %in% uncertain)) {
      paste0(lab, .pex_q(setdiff(c(a[k], b[k]), uncertain)[1L]), " has no PSA ",
             "distribution (it is fixed), so it cannot be correlated.")
    } else if (any(c(a[k], b[k]) %in% drawn)) {
      paste0(lab, .pex_q(intersect(c(a[k], b[k]), drawn)[1L]), " is drawn from its samples, ",
             "which give its correlations, so it cannot be correlated here.")
    } else if (any(c(a[k], b[k]) %in% grouped)) {
      paste0(lab, .pex_q(intersect(c(a[k], b[k]), grouped)[1L]), " is drawn with its ",
             "Dirichlet group, which gives its correlations, so it cannot be correlated here.")
    } else if (!is.finite(cr$correlation[k]) || abs(cr$correlation[k]) >= 1) {
      paste0(lab, "the correlation must be a number between -1 and 1, not -1 or 1 ",
             "themselves.")
    } else if (!cr$kind[k] %in% c("normal", "rank", .pex_archimedean)) {
      paste0(lab, "the kind must be \"normal\" (a correlation between normal scores), ",
             "\"rank\" (a rank correlation) or an Archimedean copula, \"clayton\", ",
             "\"gumbel\" or \"frank\" (the value Kendall's tau), not ", .pex_q(cr$kind[k]),
             ".")
    } else if (cr$kind[k] %in% c("clayton", "gumbel") && !(cr$correlation[k] > 0)) {
      paste0(lab, "a ", cr$kind[k], " copula has Kendall's tau above 0: use a \"frank\" ",
             "copula, or a correlation, for a negative one.")
    } else if (repeated[k]) {
      paste0(lab, "this pair is given more than once.")
    }
    if (!is.null(problem)) {
      log$add("error", "Parameters", paste(a[k], b[k], sep = ", "), problem)
      usable <- FALSE
    }
  }
  if (!usable) return(invisible(NULL))
  # The Archimedean copulas' groups (item 227).
  for (problem in .pex_archimedean_problems(model)) {
    log$add("error", "Parameters", problem$where, problem$text)
    usable <- FALSE
  }
  if (!usable) return(invisible(NULL))
  r <- .pex_correlation_matrix(model)
  if (is.null(r)) return(invisible(NULL))
  # Parameters linked directly or through others form a group: repeated
  # products of the links reach every parameter of a group.
  link <- r != 0
  repeat {
    reach <- (link %*% link) > 0
    if (identical(reach, link)) break
    link <- reach
  }
  for (g in unique(lapply(seq_len(nrow(link)), function(k) which(link[k, ])))) {
    if (inherits(tryCatch(chol(r[g, g]), error = identity), "error")) {
      nm <- .pex_q(rownames(r)[g])
      log$add("error", "Parameters", paste(rownames(r)[g], collapse = ", "),
              "The correlations between ", paste(nm[-length(nm)], collapse = ", "),
              " and ", nm[length(nm)], " are not consistent with each other: no ",
              "parameters can have all of them at once (their correlation matrix is not ",
              "positive definite). For example, two parameters that are both strongly ",
              "positively correlated with a third cannot be strongly negatively ",
              "correlated with each other.")
    }
  }
  invisible(NULL)
}

# Orders that every PSA sample keeps (item 123): two different parameters of
# the model, neither drawn from a set of samples, whose base values keep the
# order; a pair of fixed parameters changes nothing.
# The expected results (item 128): a known strategy and outcome, a number and
# a tolerance of at least 0, each pair once; warnings, as they change no
# result.
# The Present page's design (items 218, 238, 239): known kinds, inputs of
# parameters with sensible ranges, buttons of a PSA or a scenario. As the
# page changes no result, its problems are warnings: an element that cannot
# work is left out of the page.
.pex_check_present <- function(log, model) {
  pr <- model$present
  if (is.null(pr) || nrow(pr) == 0L) return(invisible(NULL))
  kinds <- c("text", "input", "button", "question")
  for (k in seq_len(nrow(pr))) {
    where <- paste0("Present page, row ", k)
    if (!pr$kind[k] %in% kinds) {
      log$add("warning", "Present page", paste("row", k), where, ": the kind must be text, ",
              "input, button or question, not ", .pex_q(pr$kind[k]), ".")
      next
    }
    if (pr$kind[k] == "input") {
      if (!pr$name[k] %in% model$parameters$name) {
        log$add("warning", "Present page", paste("row", k), where, ": ", .pex_q(pr$name[k]),
                " is not a parameter of the model.")
      }
      lo <- pr$min[k]
      hi <- pr$max[k]
      if (is.finite(lo) && is.finite(hi) && lo >= hi) {
        log$add("warning", "Present page", paste("row", k), where, ": the lowest value must be ",
                "below the highest.")
      }
      if (is.finite(pr$step[k]) && pr$step[k] <= 0) {
        log$add("warning", "Present page", paste("row", k), where, ": the step must be above 0.")
      }
    }
    if (pr$kind[k] == "button" && !identical(pr$name[k], "psa") &&
        !pr$name[k] %in% (model$scenarios$scenario %||% character(0))) {
      log$add("warning", "Present page", paste("row", k), where, ": a button runs the PSA ",
              "(name psa) or applies a scenario of the model; ", .pex_q(pr$name[k]),
              " is neither.")
    }
    if (pr$kind[k] %in% c("text", "question") && !nzchar(trimws(pr$label[k]))) {
      log$add("warning", "Present page", paste("row", k), where, ": the ", pr$kind[k],
              " has no words (column label).")
    }
  }
  invisible(NULL)
}

.pex_check_expected <- function(log, model) {
  ex <- model$expected
  if (is.null(ex) || nrow(ex) == 0L) return(invisible(NULL))
  outcomes <- .pex_expected_outcomes(model)
  repeated <- duplicated(paste(ex$strategy, ex$outcome, sep = "\r"))
  for (k in seq_len(nrow(ex))) {
    item <- paste(ex$strategy[k], ex$outcome[k], sep = ", ")
    problem <- if (!ex$strategy[k] %in% model$strategies$name) {
      "is not for a strategy of the model."
    } else if (!ex$outcome[k] %in% outcomes) {
      paste0("has an outcome that the model does not give; choose one of ",
             paste(.pex_q(outcomes), collapse = ", "), ".")
    } else if (!is.finite(ex$value[k])) {
      "needs the expected value, a number."
    } else if (!is.na(ex$tolerance[k]) && !(ex$tolerance[k] >= 0)) {
      "has a tolerance below 0; leave it blank or give the largest difference allowed."
    } else if (repeated[k]) {
      "is given more than once."
    }
    if (!is.null(problem)) {
      log$add("warning", "Expected results", item, "Expected results row ", k, " ", problem)
    }
  }
}

.pex_check_constraints <- function(log, model) {
  cs <- model$constraints
  if (is.null(cs) || nrow(cs) == 0L) return(invisible(NULL))
  par <- model$parameters
  value <- stats::setNames(par$value, par$name)
  repeated <- duplicated(paste(cs$lower, cs$upper, sep = "\r"))
  for (k in seq_len(nrow(cs))) {
    a <- cs$lower[k]
    b <- cs$upper[k]
    lab <- paste0("Constraint ", .pex_q(a), " at most ", .pex_q(b), ": ")
    problem <- if (!nzchar(a) || !nzchar(b)) {
      paste0("Constraints row ", k, ": choose two parameters.")
    } else if (!all(c(a, b) %in% par$name)) {
      paste0(lab, .pex_q(setdiff(c(a, b), par$name)[1L]), " is not a parameter of the model.")
    } else if (a == b) {
      paste0(lab, "choose two different parameters.")
    } else if (any(par$dist[match(c(a, b), par$name)] == "samples")) {
      paste0(lab, .pex_q(intersect(c(a, b), par$name[par$dist == "samples"])[1L]),
             " is drawn from its set of samples, which keeps its own values.")
    } else if (is.finite(value[[a]]) && is.finite(value[[b]]) && value[[a]] > value[[b]]) {
      paste0(lab, "the base case breaks it (", format(value[[a]]), " is above ",
             format(value[[b]]), ").")
    } else if (repeated[k]) {
      paste0(lab, "this pair is given more than once.")
    }
    if (!is.null(problem)) {
      log$add("error", "Parameters", paste(a, b, sep = ", "), problem)
    } else if (all(par$dist[match(c(a, b), par$name)] == "fixed")) {
      log$add("warning", "Parameters", paste(a, b, sep = ", "),
              lab, "both parameters are fixed, so it changes nothing.")
    }
  }
  invisible(NULL)
}

# The correlation matrix of the parameters in `correlations`, in the order of
# the parameters table, or NULL without correlations. Only for correlations
# that pass the row checks of .pex_check_correlations().
.pex_correlation_matrix <- function(model) {
  cr <- model$correlations
  # Pairs of an Archimedean copula are drawn by their groups (item 227).
  if (!is.null(cr$kind)) cr <- cr[!cr$kind %in% .pex_archimedean, , drop = FALSE]
  if (nrow(cr) == 0L) return(NULL)
  par <- model$parameters$name
  used <- par[par %in% c(cr$parameter_1, cr$parameter_2)]
  r <- diag(length(used))
  dimnames(r) <- list(used, used)
  ij <- cbind(match(cr$parameter_1, used), match(cr$parameter_2, used))
  # A rank correlation becomes the correlation of normal scores that gives it
  # under the Gaussian copula, whatever the distributions (D208).
  rho <- cr$correlation
  rank <- cr$kind == "rank"
  rho[rank] <- 2 * sin(pi * rho[rank] / 6)
  r[ij] <- rho
  r[ij[, 2:1, drop = FALSE]] <- rho
  r
}

.pex_formula_where <- function(section, ...) paste0(section, " ", ...)

# Parses and checks every formula; returns parsed expressions (or NULL) keyed
# by position, so validation and preparation share one code path. A Markov
# model ignores its curves and a partitioned survival model its transitions:
# their expressions are NULL.
.pex_compile <- function(model, log = NULL) {
  psm <- model$type == "psm"
  par <- model$parameters$name
  calc <- model$calculations$name
  tbl <- unique(model$tables$name)
  symbols <- c(par, calc, .pex_time_vars)
  defs <- .pex_function_defs(model)
  try_formula <- function(text, where, section, item, curve = FALSE) {
    tryCatch({
      e <- .pex_expand_functions(.pex_parse(text, where), defs, where)
      .pex_check_ast(e, symbols, tbl, where, curve = curve)
      e
    }, error = function(err) {
      if (!is.null(log)) log$add("error", section, item, conditionMessage(err))
      NULL
    })
  }
  calc_expr <- lapply(seq_along(calc), function(k) {
    try_formula(model$calculations$expression[k],
                paste0("Calculation ", .pex_q(calc[k])), "Calculations", calc[k])
  })
  tr <- model$transitions
  tr_comp <- tr$expression %in% c("C", "#")
  tr_where <- paste0("Transition ", .pex_q(tr$from), " -> ", .pex_q(tr$to),
                     " (strategy ", .pex_q(tr$strategy), ")")
  tr_expr <- lapply(seq_len(nrow(tr)), function(k) {
    if (tr_comp[k] || psm) return(NULL)
    try_formula(tr$expression[k], tr_where[k], "Transitions", tr_where[k])
  })
  cv <- model$curves
  cv_where <- paste0("Curve of ", .pex_q(cv$state), " (strategy ", .pex_q(cv$strategy), ")")
  cv_expr <- lapply(seq_len(nrow(cv)), function(k) {
    if (!psm) return(NULL)
    try_formula(cv$expression[k], cv_where[k], "Survival curves", cv_where[k], curve = TRUE)
  })
  # The starting shares of strategies (D97), used by Markov models only.
  ini <- model$initial_shares
  is_comp <- ini$expression %in% c("C", "#")
  is_where <- paste0("Starting share of ", .pex_q(ini$state), " (strategy ",
                     .pex_q(ini$strategy), ")")
  is_expr <- lapply(seq_len(nrow(ini)), function(k) {
    if (is_comp[k] || model$type != "markov") return(NULL)
    try_formula(ini$expression[k], is_where[k], "Starting shares", is_where[k])
  })
  value_where <- function(df, kind) {
    label <- ifelse(df$value %in% c("utility", "qaly"),
                    ifelse(df$value == "utility", "Utility", "QALYs on entry"),
                    paste0(if (kind == "entry") "Entry cost " else "Cost ",
                           .pex_q(df$value)))
    paste0(label, " of ", .pex_q(df$state), " (strategy ", .pex_q(df$strategy), ")")
  }
  sv_where <- value_where(model$state_values, "state")
  ev_where <- value_where(model$entry_values, "entry")
  sv_expr <- lapply(seq_len(nrow(model$state_values)), function(k) {
    try_formula(model$state_values$expression[k], sv_where[k],
                "Costs & utilities", sv_where[k])
  })
  ev_expr <- lapply(seq_len(nrow(model$entry_values)), function(k) {
    try_formula(model$entry_values$expression[k], ev_where[k],
                "Costs & utilities", ev_where[k])
  })
  # Values counted once at the start (D98).
  bv <- model$start_values
  start_where <- paste0(ifelse(bv$value == "qaly", "QALYs", paste("Cost", .pex_q(bv$value))),
                        " at the start in ", .pex_q(bv$state), " (strategy ",
                        .pex_q(bv$strategy), ")")
  start_expr <- lapply(seq_len(nrow(bv)), function(k) {
    try_formula(bv$expression[k], start_where[k], "Values at the start", start_where[k])
  })
  # The cohort's age at the start (D225), a formula of the parameters.
  age <- model$settings$start_age
  age_expr <- if (model$type %in% c("markov", "psm") && length(age) == 1L && !is.na(age)) {
    tryCatch({
      e <- .pex_expand_functions(.pex_parse(age, .pex_age_where),
                                 .pex_function_defs(model), .pex_age_where)
      .pex_check_ast(e, par, tbl, .pex_age_where)
      e
    }, error = function(err) {
      if (!is.null(log)) log$add("error", "Settings", "start_age", conditionMessage(err))
      NULL
    })
  }
  list(calc_expr = calc_expr, tr_expr = tr_expr, tr_comp = tr_comp,
       tr_where = tr_where, cv_expr = cv_expr, cv_where = cv_where,
       is_expr = is_expr, is_comp = is_comp, is_where = is_where,
       sv_expr = sv_expr, sv_where = sv_where, ev_expr = ev_expr, ev_where = ev_where,
       start_expr = start_expr, start_where = start_where, age_expr = age_expr)
}

.pex_age_where <- "The age at the start (settings)"

# Which calculations depend on any of `vars`, directly or through other
# calculations; `order` is a topological order of the calculations.
.pex_calc_depends <- function(calc_names, calc_vars, order, vars) {
  dep <- logical(length(calc_names))
  for (k in order) {
    v <- calc_vars[[k]]
    dep[k] <- any(v %in% vars) || any(dep[match(intersect(v, calc_names), calc_names)])
  }
  dep
}

# Which states track the time spent in them (a transition from the state or
# one of its state values uses cycle_in_state or time_in_state, in any
# strategy, directly or through calculations) and which entry values use it.
.pex_state_time_use <- function(model, comp) {
  calc_names <- model$calculations$name
  calc_vars <- lapply(comp$calc_expr, all.vars)
  order <- .pex_calc_order(calc_names, calc_vars)$order
  calc_sd <- .pex_calc_depends(calc_names, calc_vars, order, .pex_state_vars)
  uses <- function(exprs) {
    vapply(exprs, function(e) {
      v <- all.vars(e)
      any(v %in% .pex_state_vars) || any(calc_sd[match(intersect(v, calc_names), calc_names)])
    }, logical(1))
  }
  sv <- uses(comp$sv_expr)
  list(states = model$states$name %in%
         c(model$transitions$from[uses(comp$tr_expr)], model$state_values$state[sv]),
       state_values = sv, entry_values = uses(comp$ev_expr), curves = uses(comp$cv_expr))
}

# Tunnel length of each state, named by state: the number of cycles in the
# state that the engine tells apart (D54). It is 1 for a state that does not
# track the time in it, otherwise the number of cycles or the state's
# max_cycle_in_state, whichever is smaller. A partitioned survival model does
# not track it.
.pex_tracked_states <- function(model, comp = .pex_compile(model)) {
  st <- model$states
  if (model$type == "psm") return(stats::setNames(rep(1L, nrow(st)), st$name))
  tracked <- .pex_state_time_use(model, comp)$states
  len <- ifelse(tracked, pmin(st$max_cycle_in_state, model$settings$n_cycles, na.rm = TRUE), 1)
  stats::setNames(as.integer(len), st$name)
}

# A partitioned survival model: one dead state, values on entry only for it,
# and no formula that uses the time in a state.
.pex_check_psm <- function(log, model, comp) {
  st <- model$states
  if (sum(st$dead) != 1L) {
    log$add("error", "States", "", "A partitioned survival model needs exactly one dead ",
            "state (this one has ", sum(st$dead), "): its share is 1 minus the curve of ",
            "the last alive state.")
  }
  if (!any(!st$dead)) {
    log$add("error", "States", "", "A partitioned survival model needs at least one ",
            "alive state, with a curve.")
  }
  ev <- model$entry_values
  for (k in which(ev$state %in% st$name[!st$dead])) {
    log$add("error", "One-off values", ev$state[k], comp$ev_where[k], ": in a ",
            "partitioned survival model, one-off values are possible only for the dead ",
            "state, because the curves do not say who enters the other states.")
  }
  use <- .pex_state_time_use(model, comp)
  flagged <- c(comp$cv_where[use$curves], comp$sv_where[use$state_values],
               comp$ev_where[use$entry_values])
  for (w in flagged) {
    log$add("error", if (startsWith(w, "Curve")) "Survival curves" else "Costs & utilities",
            w, w, ": a partitioned survival model does not track the time in a state, so ",
            "its formulas cannot use cycle_in_state or time_in_state; use time, the years ",
            "since the start.")
  }
  for (k in which(!is.na(st$max_cycle_in_state))) {
    log$add("warning", "States", st$name[k], "State ", .pex_q(st$name[k]), ": the limit ",
            "on the time in the state has no effect in a partitioned survival model.")
  }
}

.pex_check_state_time <- function(log, model, comp) {
  use <- .pex_state_time_use(model, comp)
  for (k in which(use$entry_values)) {
    log$add("error", "Costs & utilities", comp$ev_where[k], comp$ev_where[k],
            ": a value counted on entering a state cannot use cycle_in_state or ",
            "time_in_state, because it is counted on arrival.")
  }
  st <- model$states
  # A person who may move more than once in a cycle has no time in a state.
  for (s in if (.pex_rates_model(model)) st$name[use$states]) {
    log$add("error", "States", s, "State ", .pex_q(s), ": formulas use the time in the ",
            "state, which transitions given as yearly rates cannot follow, as a person may ",
            "move more than once in a cycle. Give the transitions as probabilities per cycle.")
  }
  # Cycles that change length (item 137) count the time in a state in cycles
  # of one length.
  for (s in if (.pex_varying_cycles(model$settings)) st$name[use$states]) {
    log$add("error", "States", s, "State ", .pex_q(s), ": formulas use the time in the ",
            "state, which cycles that change length cannot count: give the cycles one ",
            "length, or use time, the years since the start.")
  }
  for (k in which(!is.na(st$max_cycle_in_state) & !use$states)) {
    log$add("warning", "States", st$name[k], "State ", .pex_q(st$name[k]), ": the ",
            "limit on the time in the state has no effect, because no transition ",
            "from the state and none of its values use cycle_in_state or ",
            "time_in_state.")
  }
}

# Topological order of calculations (Kahn); returns list(order, cyclic names).
.pex_calc_order <- function(names, deps) {
  n <- length(names)
  dep_idx <- lapply(deps, function(d) unique(match(intersect(d, names), names)))
  indeg <- vapply(dep_idx, length, integer(1))
  order <- integer(0)
  ready <- which(indeg == 0L)
  remaining <- indeg
  while (length(ready) > 0L) {
    k <- ready[1L]
    ready <- ready[-1L]
    order <- c(order, k)
    for (j in seq_len(n)) {
      if (k %in% dep_idx[[j]]) {
        remaining[j] <- remaining[j] - 1L
        if (remaining[j] == 0L) ready <- c(ready, j)
      }
    }
  }
  list(order = order, cyclic = names[setdiff(seq_len(n), order)])
}

.pex_check_tables <- function(log, model) {
  tb <- model$tables
  for (nm in unique(tb$name)) {
    rows <- tb$name == nm
    tryCatch(.pex_table(tb$x[rows], tb$y[rows], nm, by = tb$by[rows]),
             error = function(e) log$add("error", "Tables", nm, conditionMessage(e)))
  }
}

.pex_check_links <- function(log, model) {
  states <- model$states$name
  strategies <- model$strategies$name
  unknown <- function(df, col, choices, section, what) {
    bad <- which(!df[[col]] %in% choices)
    for (k in bad) {
      log$add("error", section, df[[col]][k], section, " row ", k, ": unknown ",
              what, " ", .pex_q(df[[col]][k]), ".")
    }
    length(bad) > 0L
  }
  if (model$type == "psm") {
    .pex_check_curve_links(log, model, unknown)
  } else {
    .pex_check_transition_links(log, model, unknown)
  }
  cats <- model$cost_categories$name
  for (sec in c("state_values", "entry_values", "start_values")) {
    df <- model[[sec]]
    allowed <- c(if (sec == "state_values") "utility" else "qaly", cats,
                 model$natural_outcomes$name)
    lab <- switch(sec, state_values = "Costs & utilities", entry_values = "One-off values",
                  start_values = "Values at the start")
    unknown(df, "strategy", strategies, lab, "strategy")
    unknown(df, "state", states, lab, "state")
    bad <- which(!df$value %in% allowed)
    for (k in bad) {
      log$add("error", lab, df$value[k], lab, " row ", k, ": ", .pex_q(df$value[k]),
              " is not a valid value here; use ", paste(.pex_q(allowed), collapse = ", "),
              ".")
    }
    vkey <- paste(df$strategy, df$state, df$value, sep = "\r")
    for (k in which(duplicated(vkey))) {
      log$add("error", lab, df$state[k], "There is a duplicate value ",
              .pex_q(df$value[k]), " for state ", .pex_q(df$state[k]),
              " in strategy ", .pex_q(df$strategy[k]), ".")
    }
  }
}

# Transitions of a Markov model: known states and strategies, no duplicates,
# one complement per row, and transitions from every state.
.pex_check_transition_links <- function(log, model, unknown) {
  states <- model$states$name
  strategies <- model$strategies$name
  tr <- model$transitions
  bad_tr <- any(c(unknown(tr, "strategy", strategies, "Transitions", "strategy"),
                  unknown(tr, "from", states, "Transitions", "state"),
                  unknown(tr, "to", states, "Transitions", "state")))
  key <- paste(tr$strategy, tr$from, tr$to, sep = "\r")
  for (k in which(duplicated(key))) {
    log$add("error", "Transitions", tr$from[k], "There is a duplicate transition ",
            .pex_q(tr$from[k]), " -> ", .pex_q(tr$to[k]), " in strategy ",
            .pex_q(tr$strategy[k]), ".")
  }
  comp <- tr$expression %in% c("C", "#")
  row_key <- paste(tr$strategy, tr$from, sep = "\r")
  n_comp <- tapply(comp, row_key, sum)
  for (rk in names(n_comp)[n_comp > 1L]) {
    parts <- strsplit(rk, "\r", fixed = TRUE)[[1L]]
    log$add("error", "Transitions", parts[2L], "State ", .pex_q(parts[2L]),
            " has more than one complement ('C') in strategy ",
            .pex_q(parts[1L]), "; use it once per row.")
  }
  rates <- .pex_rates_model(model)
  if (!bad_tr) {
    for (s in strategies) {
      for (st in states) {
        if (!any(tr$strategy == s & tr$from == st)) {
          log$add("error", "Transitions", st, "State ", .pex_q(st), " has no ",
                  "outgoing transitions in strategy ", .pex_q(s), ". If it is ",
                  "absorbing, set its transition to itself to ", if (rates) "C." else "1.")
        }
      }
    }
  }
  if (rates) .pex_check_rates(log, tr, comp)
  .pex_check_competing_ways(log, tr)
}

# A Markov model whose transitions are yearly rates (D186).
.pex_rates_model <- function(model) {
  model$type == "markov" && identical(model$settings$transitions, "rates")
}

# The general population's risk of death as the lowest (D225), for the
# report's settings (NULL without it) and the methods.
.pex_floor_text <- function(model) {
  mt <- model$settings$mortality_table
  if (!model$type %in% c("markov", "psm") || length(mt) != 1L || is.na(mt)) return(NULL)
  paste0("The general population's, from the table ", mt, " at the age at the start ",
         model$settings$start_age, " plus the time since")
}
.pex_floor_sentence <- function(model) {
  if (is.null(.pex_floor_text(model))) return(NULL)
  s <- model$settings
  paste0(if (model$type == "psm") {
    "Each survival curve fell in each cycle by at least the general population's risk of death"
  } else {
    paste0("In each cycle, the ", if (.pex_rates_model(model)) "rate" else "probability",
           " of death from each alive state was at least the general population's")
  }, " at the cohort's age (", s$start_age, " at the start), from the yearly probabilities ",
  "of death of the table ", s$mortality_table, ", taken as constant hazards within each year ",
  "of age", if (model$type == "markov" && !.pex_rates_model(model)) {
    "; the other moves from the state kept their proportions"
  }, ".")
}

# Utilities that fall with age as the general population's (D226), for the
# report's settings (NULL without them) and the methods.
.pex_norms_text <- function(model) {
  un <- model$settings$utility_norms
  if (!model$type %in% c("markov", "psm") || length(un) != 1L || is.na(un)) return(NULL)
  paste0("As the general population's, from the table ", un, " at the age at the start ",
         model$settings$start_age, " plus the time since")
}
.pex_norms_sentence <- function(model) {
  if (is.null(.pex_norms_text(model))) return(NULL)
  s <- model$settings
  paste0("Utilities fell with age as the general population's: each cycle's utilities of the ",
         "health states were multiplied by the mean utility of the general population of ",
         "the table ", s$utility_norms, " over the cohort's ages in the cycle, divided by ",
         "its utility at the age at the start (", s$start_age, "); values counted on ",
         "entering a state were not changed.")
}

# Transitions given as yearly rates (D186): the move from a state to itself
# is the complement (`comp`, what the rates of the moves out leave), and no
# other move is. .pex_check_state_time() refuses the time in a state.
.pex_check_rates <- function(log, tr, comp) {
  for (k in which(tr$from == tr$to & !comp)) {
    log$add("error", "Transitions", tr$from[k], "Strategy ", .pex_q(tr$strategy[k]), ", ",
            .pex_q(tr$from[k]), " -> ", .pex_q(tr$to[k]), ": with transitions given as ",
            "yearly rates, the move from a state to itself must be C (what the rates of ",
            "the moves out leave), or absent.")
  }
  for (k in which(tr$from != tr$to & comp)) {
    log$add("error", "Transitions", tr$from[k], "Strategy ", .pex_q(tr$strategy[k]), ", ",
            .pex_q(tr$from[k]), " -> ", .pex_q(tr$to[k]), ": with transitions given as ",
            "yearly rates, C stands only for staying in a state; give the rate of this move.")
  }
}

# The ways out that each competing_prob() call of a formula names: for each
# call, the text of its arguments, sorted and joined. Formulas that cannot be
# read give none (their own checks report them).
.pex_competing_ways <- function(text) {
  e <- tryCatch(.pex_parse(text, ""), error = \(err) NULL)
  out <- character(0)
  walk <- function(x) {
    if (!is.call(x)) return(invisible())
    if (identical(x[[1L]], as.name("competing_prob"))) {
      args <- vapply(as.list(x)[-1L], \(a) paste(deparse(a, width.cutoff = 500L), collapse = " "),
                     character(1))
      out <<- c(out, paste(sort(args), collapse = ", "))
    }
    for (a in as.list(x)[-1L]) walk(a)
  }
  walk(e)
  out
}

# A strategy's moves out of a state whose competing_prob() calls name
# different ways out (D142, D143): the shares of the moves then do not add up
# as the ways compete. Each move with a call must name every set of ways that
# another move of the row names, such as the first year's and the later ways
# of a state whose moves differ in the first year there.
.pex_check_competing_ways <- function(log, tr) {
  if (!any(grepl("competing_prob", tr$expression, fixed = TRUE))) return(invisible())
  sets <- lapply(tr$expression, .pex_competing_ways)
  row_key <- paste(tr$strategy, tr$from, sep = "\r")
  for (rk in unique(row_key[lengths(sets) > 0L])) {
    k <- which(row_key == rk & lengths(sets) > 0L)
    named <- unique(unlist(sets[k]))
    if (all(vapply(k, \(i) all(named %in% sets[[i]]), logical(1)))) next
    log$add("warning", "Transitions", tr$from[k[1L]], "The moves out of ",
            .pex_q(tr$from[k[1L]]), " in strategy ", .pex_q(tr$strategy[k[1L]]),
            " name different ways out in competing_prob(): (", named[1L], ") and (",
            named[2L], "). Each move should name the same ways, its own first.")
  }
}

# Curves of a partitioned survival model: known states and strategies, one
# curve for every alive state in every strategy and none for the dead state.
.pex_check_curve_links <- function(log, model, unknown) {
  states <- model$states$name
  dead <- model$states$dead
  strategies <- model$strategies$name
  cv <- model$curves
  bad_cv <- any(c(unknown(cv, "strategy", strategies, "Survival curves", "strategy"),
                  unknown(cv, "state", states, "Survival curves", "state")))
  key <- paste(cv$strategy, cv$state, sep = "\r")
  for (k in which(duplicated(key))) {
    log$add("error", "Survival curves", cv$state[k], "State ", .pex_q(cv$state[k]),
            " has more than one curve in strategy ", .pex_q(cv$strategy[k]), ".")
  }
  if (bad_cv) return(invisible())
  for (st in intersect(states[dead], cv$state)) {
    log$add("error", "Survival curves", st, "The dead state ", .pex_q(st), " has no curve ",
            "in a partitioned survival model: its share is 1 minus the curve of the last ",
            "alive state. Delete this curve.")
  }
  for (s in strategies) {
    for (st in states[!dead]) {
      if (!any(cv$strategy == s & cv$state == st)) {
        log$add("error", "Survival curves", st, "State ", .pex_q(st), " has no curve in ",
                "strategy ", .pex_q(s), ": give the share of the cohort in it or an alive ",
                "state above it in the states table.")
      }
    }
  }
}

# Starting shares of strategies (D97): known strategies and states, one row
# per strategy and state, at most one complement in a strategy, and formulas
# that do not change with the time, as they are evaluated once before the
# first cycle. Only Markov models use them; the run checks the shares.
.pex_check_initial_shares <- function(log, model, comp = NULL) {
  ini <- model$initial_shares
  if (nrow(ini) == 0L) return(invisible())
  if (model$type != "markov") {
    log$add("warning", "Starting shares", "", "The starting shares of strategies are not ",
            "used: ", if (model$type == "psm") {
              "a partitioned survival model starts as its curves say at time 0."
            } else {
              "a simulation has no health states to start in."
            })
    return(invisible())
  }
  known <- list(strategy = model$strategies$name, state = model$states$name)
  for (col in names(known)) {
    for (k in which(!ini[[col]] %in% known[[col]])) {
      log$add("error", "Starting shares", ini[[col]][k], "Starting shares row ", k,
              ": unknown ", col, " ", .pex_q(ini[[col]][k]), ".")
    }
  }
  for (k in which(duplicated(paste(ini$strategy, ini$state, sep = "\r")))) {
    log$add("error", "Starting shares", ini$state[k], "State ", .pex_q(ini$state[k]),
            " has more than one starting share in strategy ", .pex_q(ini$strategy[k]), ".")
  }
  n_comp <- tapply(comp$is_comp, ini$strategy, sum)
  for (s in names(n_comp)[n_comp > 1L]) {
    log$add("error", "Starting shares", s, "Strategy ", .pex_q(s), " has more than one ",
            "complement ('C') among its starting shares; use it once.")
  }
  for (k in which(.pex_uses_time(model, comp, comp$is_expr))) {
    log$add("error", "Starting shares", comp$is_where[k], comp$is_where[k], ": the shares ",
            "at the start cannot use cycle, time, cycle_in_state or time_in_state, ",
            "directly or through a calculation, because they are evaluated once, before ",
            "the first cycle.")
  }
}

# Values counted at the start (D98): formulas that do not change with the
# time, as they are evaluated once, before the first cycle. Their
# strategies, states and values are checked with the other values
# (.pex_check_links()). Simulations do not use them.
.pex_check_start_values <- function(log, model, comp = NULL) {
  if (nrow(model$start_values) == 0L) return(invisible())
  if (model$type == "des") {
    log$add("warning", "Values at the start", "", "The values at the start are not used: a ",
            "simulation counts its costs and QALYs from its items and reactions.")
    return(invisible())
  }
  for (k in which(.pex_uses_time(model, comp, comp$start_expr))) {
    log$add("error", "Values at the start", comp$start_where[k], comp$start_where[k],
            ": the values at the start cannot use cycle, time, cycle_in_state or ",
            "time_in_state, directly or through a calculation, because they are evaluated ",
            "once, before the first cycle.")
  }
}

# Which of the formulas `exprs` (parsed, NULL where they could not be read)
# use cycle, time, cycle_in_state or time_in_state, directly or through a
# calculation: those evaluated once before the first cycle cannot.
.pex_uses_time <- function(model, comp, exprs) {
  calc_names <- model$calculations$name
  calc_vars <- lapply(comp$calc_expr, all.vars)
  timed <- c("cycle", "time", .pex_state_vars)
  calc_timed <- .pex_calc_depends(calc_names, calc_vars,
                                  .pex_calc_order(calc_names, calc_vars)$order, timed)
  vapply(exprs, function(e) {
    v <- all.vars(e)
    any(v %in% timed) || any(calc_timed[match(intersect(v, calc_names), calc_names)])
  }, logical(1))
}

.pex_check_structure <- function(model) {
  if (model$type == "des") return(.pex_check_des_structure(model))
  if (model$type == "decision_tree") return(.pex_check_tree_structure(model))
  log <- .pex_new_log()
  .pex_check_settings(log, model)
  .pex_check_functions(log, model)
  .pex_check_states(log, model)
  .pex_check_strategies(log, model)
  .pex_check_categories(log, model)
  .pex_check_natural_outcomes(log, model)
  ids <- c(model$parameters$name, model$calculations$name, unique(model$tables$name))
  .pex_check_names(log, "Parameters", "Parameter, calculation and table", ids)
  .pex_check_identifiers(log, "Parameters", "Parameter", model$parameters$name)
  .pex_check_identifiers(log, "Calculations", "Calculation", model$calculations$name)
  .pex_check_identifiers(log, "Tables", "Table", unique(model$tables$name))
  .pex_check_parameters(log, model)
  .pex_check_correlations(log, model)
  .pex_check_constraints(log, model)
  .pex_check_expected(log, model)
  .pex_check_present(log, model)
  .pex_check_sealed(log, model)
  .pex_check_timed_changes(log, model)
  .pex_check_units(log, model)
  .pex_check_tables(log, model)
  .pex_check_links(log, model)
  comp <- .pex_compile(model, log)
  .pex_check_initial_shares(log, model, comp)
  .pex_check_start_values(log, model, comp)
  deps <- lapply(comp$calc_expr, function(e) if (is.null(e)) character() else all.vars(e))
  ord <- .pex_calc_order(model$calculations$name, deps)
  if (length(ord$cyclic) > 0L) {
    log$add("error", "Calculations", paste(ord$cyclic, collapse = ", "),
            "These calculations depend on each other in a circular way: ",
            paste(.pex_q(ord$cyclic), collapse = ", "), ".")
  } else if (model$type == "psm") {
    .pex_check_psm(log, model, comp)
  } else {
    .pex_check_state_time(log, model, comp)
  }
  if (length(ord$cyclic) == 0L) .pex_check_cycle_values(log, model, comp)
  # A formula with an error would hide what it uses.
  if (!any(vapply(log$rows, `[`, "", 1L) == "error")) {
    .pex_check_unused(log, model, c(if (model$type == "psm") comp$cv_expr else comp$tr_expr,
                                    comp$is_expr, comp$sv_expr, comp$ev_expr,
                                    comp$start_expr), deps)
  }
  .pex_check_scenarios(log, model)
  .pex_check_subgroups(log, model)
  .pex_check_observed(log, model)
  .pex_check_parameter_groups(log, model)
  .pex_check_budget(log, model)
  .pex_check_calibration(log, model)
  .pex_log_df(log)
}

# Parameters, calculations and tables that none of the model's `formulas`
# uses, directly or through calculations (`deps`, what each uses; D67). A
# scenario's or subgroup's formula for a calculation counts as part of that
# calculation.
.pex_check_unused <- function(log, model, formulas, deps) {
  calc <- model$calculations$name
  used <- .pex_used_names(model, formulas, deps)
  report <- function(section, label, names) {
    names <- setdiff(names, used)
    if (length(names) == 0L) return(invisible())
    one <- length(names) == 1L
    log$add("warning", section, paste(names, collapse = ", "),
            label, if (!one) "s", " ", paste(.pex_q(names), collapse = ", "),
            if (one) " does" else " do", " not change the results: no formula that the ",
            "model uses refers to ", if (one) "it" else "them", ", directly or through ",
            "calculations.")
  }
  report("Parameters", "Parameter", model$parameters$name)
  report("Calculations", "Calculation", calc)
  report("Tables", "Table", unique(model$tables$name))
}

# The names that the model's `formulas` use, directly or through
# calculations (`deps`, what each uses), with a scenario's or subgroup's
# formula for a calculation as part of it, the members of a Dirichlet group
# one of whose members is used, and the discount rates' parameters.
.pex_used_names <- function(model, formulas, deps) {
  calc <- model$calculations$name
  changes <- rbind(model$scenarios[c("input", "value")],
                   model$subgroup_values[c("input", "value")])
  for (k in which(changes$input %in% calc)) {
    e <- tryCatch(.pex_parse(changes$value[k], "Scenario"), error = function(err) NULL)
    j <- match(changes$input[k], calc)
    if (!is.null(e)) deps[[j]] <- union(deps[[j]], all.vars(e))
  }
  used <- unique(unlist(lapply(formulas, all.vars)))
  repeat {
    more <- setdiff(unlist(deps[calc %in% used]), used)
    if (length(more) == 0L) break
    used <- c(used, more)
  }
  # A probability of a Dirichlet group (D183) changes the others' draws, so
  # each member of a group that a formula uses is used, such as the rest of a
  # row whose transition is the complement C (D242).
  dg <- model$dirichlet
  if (!is.null(dg) && nrow(dg) > 0L) {
    used <- union(used, dg$parameter[dg$group %in% dg$group[dg$parameter %in% used]])
  }
  # The parameters that hold the discount rates are used by the engine (item 109).
  if (model$type %in% c("markov", "psm")) used <- union(used, .pex_discount_names)
  used
}

# The parameters that can change a cohort model's results (item 125): those
# its formulas use, traced as pex_validate() traces them, every parameter for
# other models. Formulas that fail to compile count as using nothing.
.pex_used_parameters <- function(model) {
  if (!model$type %in% c("markov", "psm")) return(model$parameters$name)
  log <- .pex_new_log()
  comp <- .pex_compile(model, log)
  deps <- lapply(comp$calc_expr, function(e) if (is.null(e)) character() else all.vars(e))
  formulas <- c(if (model$type == "psm") comp$cv_expr else comp$tr_expr, comp$is_expr,
                comp$sv_expr, comp$ev_expr, comp$start_expr)
  intersect(model$parameters$name, .pex_used_names(model, formulas, deps))
}

# Reads every scenario row once: what it changes (`kind`: "parameter",
# "calculation" or "setting"), its value as a number and as text, the cycles
# of a time horizon, why the row cannot be used (`problem`) and a note on a
# rounded time horizon (`note`); both are NA when there is nothing to say.
.pex_scenario_changes <- function(model) {
  sc <- model$scenarios
  par <- model$parameters$name
  calc <- model$calculations$name
  des <- model$type == "des"
  tree <- model$type == "decision_tree"
  # A simulation's calculations are evaluated once per run, and it has no
  # cycles; a decision tree has no time, and none of the settings a scenario
  # can change applies to it (D119).
  symbols <- c(par, calc, if (!des && !tree) .pex_time_vars)
  settings <- if (des) {
    c("discount_costs", "discount_effects")
  } else if (tree) {
    character(0)
  } else {
    .pex_scenario_settings
  }
  tables <- unique(model$tables$name)
  cycle_length <- model$settings$cycle_length
  if (!(is.finite(cycle_length) && cycle_length > 0)) cycle_length <- NA_real_
  kind <- ifelse(sc$input %in% par, "parameter",
                 ifelse(sc$input %in% calc, "calculation",
                        ifelse(sc$input %in% settings, "setting", "")))
  number <- .pex_number(sc$value)
  # With cycles that change length (item 137), the cycles of the schedule
  # that reach the years.
  cycles <- if (.pex_varying_cycles(model$settings) && is.finite(cycle_length)) {
    .pex_cycles_for_years(model$settings, number)
  } else {
    number / cycle_length
  }
  n_cycles <- round(cycles)
  pair <- paste(sc$scenario, sc$input, sep = "\r")
  problem_of <- function(k) {
    name <- sc$scenario[k]
    input <- sc$input[k]
    value <- sc$value[k]
    if (!nzchar(name)) return(paste0("Scenarios row ", k, ": give the scenario a name."))
    lab <- paste0("Scenario ", .pex_q(name), ": ")
    if (tolower(name) == tolower(.pex_base_label)) {
      return(paste0(lab, .pex_q(.pex_base_label), " names the results without ",
                    "changes; choose another name."))
    }
    if (nchar(name) > .pex_max_name_chars) {
      return(paste0(lab, "the name is longer than ", .pex_max_name_chars, " characters."))
    }
    if (!nzchar(input)) return(paste0(lab, "choose what the scenario changes."))
    # A parameter that holds a discount rate is that setting (item 109).
    same <- input %in% .pex_discount_names && input %in% par && !tree &&
      model$type != "des"
    if (input %in% settings && input %in% c(par, calc) && !same) {
      return(paste0(lab, .pex_q(input), " is both a setting and a parameter or ",
                    "calculation; rename the parameter or calculation."))
    }
    if (!nzchar(kind[k]) && tree) {
      return(paste0(lab, .pex_q(input), " is not a parameter or calculation (a scenario ",
                    "cannot change the settings of a decision tree)."))
    }
    if (!nzchar(kind[k])) {
      return(paste0(lab, .pex_q(input), " is not a parameter or calculation, nor a ",
                    "setting a scenario can change (", paste(settings, collapse = ", "),
                    ")."))
    }
    if (pair[k] %in% pair[seq_len(k - 1L)]) {
      return(paste0(lab, "it changes ", .pex_q(input), " more than once."))
    }
    if (kind[k] != "setting") {
      return(.pex_input_value_problem(lab, paste0("Scenario ", .pex_q(name), ", formula of ",
                                                  .pex_q(input)),
                                      input, kind[k], value, number[k], symbols, tables,
                                      .pex_function_defs(model)))
    }
    if (!nzchar(value)) return(paste0(lab, "give the value of ", .pex_q(input), "."))
    if (input %in% .pex_scenario_words) {
      choices <- .pex_choices[[input]]
      if (value %in% choices) return(NA_character_)
      return(paste0(lab, input, " must be one of ", paste(.pex_q(choices), collapse = ", "),
                    " (not ", .pex_q(value), ")."))
    }
    if (!is.finite(number[k])) {
      return(paste0(lab, "the value of ", .pex_q(input), " (", .pex_q(value),
                    ") is not a number."))
    }
    if (input %in% c("discount_costs", "discount_effects") &&
        (number[k] < 0 || number[k] >= 1)) {
      return(paste0(lab, input, " is an annual rate of at least 0 and below 1, for ",
                    "example 0.015 for 1.5% (not ", value, ")."))
    }
    if (input == "time_horizon") return(.pex_horizon_problem(lab, value, cycles[k]))
    NA_character_
  }
  problem <- vapply(seq_len(nrow(sc)), problem_of, character(1))
  note <- .pex_horizon_note(sc$value, cycles, cycle_length,
                            sc$input == "time_horizon" & is.na(problem))
  data.frame(scenario = sc$scenario, input = sc$input, kind = kind, number = number,
             text = sc$value, n_cycles = n_cycles, problem = problem, note = note,
             stringsAsFactors = FALSE)
}

# Scenario rows that cannot be used do not affect the base case, so they are
# warnings here; pex_run_scenarios() refuses to run them.
.pex_check_scenarios <- function(log, model) {
  ch <- .pex_scenario_changes(model)
  for (k in which(!is.na(ch$problem))) {
    log$add("warning", "Scenarios", ch$scenario[k], ch$problem[k])
  }
}

# Why a time horizon of `value` years, `cycles` cycles, that a scenario or a
# subgroup gives cannot be used, or NA; `lab` starts the message.
.pex_horizon_problem <- function(lab, value, cycles) {
  n <- round(cycles)
  if (!is.finite(n)) {
    return(paste0(lab, "the time horizon cannot be set until the cycle length ",
                  "is a positive number of years."))
  }
  if (n < 1 || n > .pex_max_cycles) {
    return(paste0(lab, "the time horizon must be between one cycle and ",
                  .pex_max_cycles, " cycles (", value, " years is ",
                  signif(cycles, 4), " cycles)."))
  }
  NA_character_
}

# The notes that time horizons of `value` years, `cycles` cycles, are
# rounded to whole cycles, for the rows `used`; NA elsewhere.
.pex_horizon_note <- function(value, cycles, cycle_length, used) {
  n <- round(cycles)
  rounded <- which(used & abs(cycles - n) > 1e-6)
  note <- rep(NA_character_, length(value))
  note[rounded] <- paste0("A time horizon of ", value[rounded], " years is ",
                          signif(cycles[rounded], 4), " cycles, rounded to ", n[rounded],
                          " cycles (", signif(n[rounded] * cycle_length, 4), " years).")
  note
}

# Why the value of a row that changes the parameter or calculation `input`
# (`kind`) cannot be used, or NA: a parameter takes a number (`number` is
# the value read as one), a calculation a formula that may use `symbols`
# and `tables`. `lab` starts the messages and `where` names the formula in
# the errors of its checks.
.pex_input_value_problem <- function(lab, where, input, kind, value, number, symbols,
                                     tables, defs = list()) {
  if (!nzchar(value)) return(paste0(lab, "give the value of ", .pex_q(input), "."))
  if (kind == "calculation") {
    return(tryCatch({
      .pex_check_ast(.pex_expand_functions(.pex_parse(value, where), defs, where), symbols,
                     tables, where)
      NA_character_
    }, error = conditionMessage))
  }
  if (!is.finite(number)) {
    return(paste0(lab, "the value of ", .pex_q(input), " (", .pex_q(value),
                  ") is not a number."))
  }
  NA_character_
}

# Reads the subgroups once (D87). `problems` holds why a subgroup, or the
# weights, cannot be used (`item`, `problem`, NA when nothing is wrong);
# `values` has one row per row of subgroup_values with what it changes
# (`kind`, its value as a number and as text, as .pex_scenario_changes()
# gives for .pex_apply_changes(), with a time horizon's number of cycles)
# and its `problem` and `note`; in a model with cycles a subgroup can change
# the time horizon (D220), and no other setting. `unchanged` names the
# subgroups that change nothing; `weights` are the subgroups' shares of the
# population (equal when every weight is blank).
.pex_subgroup_changes <- function(model) {
  sg <- model$subgroups
  sv <- model$subgroup_values
  par <- model$parameters$name
  calc <- model$calculations$name
  # A simulation's calculations are evaluated once per run, and it has no
  # cycles; a decision tree has no time.
  symbols <- c(par, calc, if (!model$type %in% c("des", "decision_tree")) .pex_time_vars)
  tables <- unique(model$tables$name)
  lab <- function(name) paste0("Subgroup ", .pex_q(name), ": ")
  reserved <- c(.pex_base_label, .pex_population_label)
  meaning <- c("the results without changes", "the results of all the subgroups together")
  subgroup_problem <- function(k) {
    name <- sg$name[k]
    if (!nzchar(name)) return(paste0("Subgroups row ", k, ": give the subgroup a name."))
    hit <- match(tolower(name), tolower(reserved))
    if (!is.na(hit)) {
      return(paste0(lab(name), .pex_q(reserved[hit]), " names ", meaning[hit],
                    "; choose another name."))
    }
    if (nchar(name) > .pex_max_name_chars) {
      return(paste0(lab(name), "the name is longer than ", .pex_max_name_chars,
                    " characters."))
    }
    if (dup_name[k]) return(paste0("Subgroup ", .pex_q(name), " is listed more than once."))
    w <- sg$weight[k]
    if (is.nan(w)) return(paste0(lab(name), "the weight must be a number of at least 0."))
    if (!is.na(w) && !(is.finite(w) && w >= 0)) {
      return(paste0(lab(name), "the weight must be a number of at least 0 (not ",
                    format(w), ")."))
    }
    NA_character_
  }
  dup_name <- duplicated(sg$name)
  w <- sg$weight
  blank <- .pex_blank_weight(w)
  weight_problem <- if (any(blank) && !all(blank)) {
    named <- sg$name[blank & nzchar(sg$name)]
    paste0("Subgroups: give every subgroup a weight, or none for equal weights",
           if (length(named) > 0L) paste0(" (", paste(.pex_q(named), collapse = ", "),
                                          if (length(named) == 1L) " has" else " have",
                                          " none)"), ".")
  } else if (!any(blank) && length(w) > 0L && all(is.finite(w) & w >= 0) && !any(w > 0)) {
    "Subgroups: give at least one weight above 0."
  } else {
    NA_character_
  }
  problems <- data.frame(
    item = c(ifelse(nzchar(sg$name), sg$name, paste("Row", seq_len(nrow(sg)))), "Weights"),
    problem = c(vapply(seq_len(nrow(sg)), subgroup_problem, character(1)), weight_problem),
    stringsAsFactors = FALSE)
  horizon <- model$type %in% c("markov", "psm")
  kind <- ifelse(sv$input %in% par, "parameter",
                 ifelse(sv$input %in% calc, "calculation",
                        ifelse(horizon & sv$input == "time_horizon", "setting", "")))
  number <- .pex_number(sv$value)
  cycle_length <- model$settings$cycle_length
  if (!(is.finite(cycle_length) && cycle_length > 0)) cycle_length <- NA_real_
  cycles <- if (.pex_varying_cycles(model$settings) && is.finite(cycle_length)) {
    ifelse(kind == "setting", .pex_cycles_for_years(model$settings, number), NA_real_)
  } else {
    ifelse(kind == "setting", number / cycle_length, NA_real_)
  }
  dup_pair <- duplicated(paste(sv$subgroup, sv$input, sep = "\r"))
  value_problem <- function(k) {
    name <- sv$subgroup[k]
    input <- sv$input[k]
    if (!nzchar(name)) return(paste0("Subgroup values row ", k, ": choose the subgroup."))
    if (!name %in% sg$name) {
      return(paste0("Subgroup values row ", k, ": ", .pex_q(name), " is not one of the ",
                    "subgroups; add it to the subgroups."))
    }
    if (!nzchar(input)) return(paste0(lab(name), "choose what the subgroup changes."))
    if (!nzchar(kind[k])) {
      if (input %in% .pex_scenario_settings) {
        return(paste0(lab(name), .pex_q(input), " is a setting, which every subgroup ",
                      "shares; a subgroup changes parameters and calculations",
                      if (horizon) ", and the time horizon", "."))
      }
      return(paste0(lab(name), .pex_q(input), " is not a parameter or calculation."))
    }
    if (dup_pair[k]) return(paste0(lab(name), "it changes ", .pex_q(input), " more than once."))
    if (kind[k] == "setting") {
      if (!nzchar(sv$value[k])) return(paste0(lab(name), "give the time horizon in years."))
      if (!is.finite(number[k])) {
        return(paste0(lab(name), "the time horizon (", .pex_q(sv$value[k]), ") is not a ",
                      "number of years."))
      }
      return(.pex_horizon_problem(lab(name), sv$value[k], cycles[k]))
    }
    .pex_input_value_problem(lab(name), paste0("Subgroup ", .pex_q(name), ", formula of ",
                                               .pex_q(input)),
                             input, kind[k], sv$value[k], number[k], symbols, tables,
                             .pex_function_defs(model))
  }
  problem <- vapply(seq_len(nrow(sv)), value_problem, character(1))
  values <- data.frame(subgroup = sv$subgroup, input = sv$input, kind = kind,
                       number = number, text = sv$value, n_cycles = round(cycles),
                       problem = problem,
                       note = .pex_horizon_note(sv$value, cycles, cycle_length,
                                                kind == "setting" & is.na(problem)),
                       stringsAsFactors = FALSE)
  named <- unique(sg$name[nzchar(sg$name)])
  weights <- if (all(blank)) rep(1 / length(w), length(w)) else w / sum(w)
  list(problems = problems, values = values,
       unchanged = setdiff(named, sv$subgroup), weights = weights)
}

# Subgroup rows that cannot be used do not affect the base case, so they are
# warnings here; pex_run_subgroups() refuses to run them.
.pex_check_subgroups <- function(log, model) {
  ch <- .pex_subgroup_changes(model)
  p <- ch$problems
  for (k in which(!is.na(p$problem))) log$add("warning", "Subgroups", p$item[k], p$problem[k])
  v <- ch$values
  for (k in which(!is.na(v$problem))) {
    log$add("warning", "Subgroups", if (nzchar(v$subgroup[k])) v$subgroup[k] else paste("Row", k),
            v$problem[k])
  }
  for (s in ch$unchanged) {
    log$add("warning", "Subgroups", s, "Subgroup ", .pex_q(s), " changes no input, so its ",
            "results are the base case's.")
  }
}

# The observed survival rows with the curve each is for (`q`, its column
# among the curves of .pex_survival_curves(): an alive state's position in a
# partitioned survival model, the last curve for overall survival) and why a
# row cannot be used (`problem`, NA when it can; D68). A simulation has one
# curve, overall survival (D168).
.pex_observed <- function(model) {
  ob <- model$observed
  psm <- model$type == "psm"
  des <- model$type == "des"
  alive <- model$states$name[!model$states$dead]
  n_curves <- if (des) 1L else if (psm) length(alive) else as.integer(length(alive) > 0L)
  q <- if (psm) match(ob$curve, alive) else rep(NA_integer_, nrow(ob))
  # Overall survival is named as in this table or as in the survival tables
  # (D168).
  q[ob$curve %in% c(.pex_os_curve, "Alive (overall survival)") & n_curves > 0L] <- n_curves
  s <- ob$survival
  problems <- cbind(
    ifelse(!nzchar(ob$strategy), "the strategy is missing",
           ifelse(ob$strategy %in% model$strategies$name, NA_character_,
                  paste0(.pex_q(ob$strategy), " is not a strategy of the model"))),
    ifelse(!is.na(q), NA_character_,
           if (n_curves == 0L) {
             "the model has no alive state, so no survival curve"
           } else if (psm) {
             paste0(.pex_q(ob$curve), " is not a curve of the model: use ",
                    .pex_q(.pex_os_curve), " or an alive state")
           } else if (des) {
             paste0("a simulation has overall survival only: set the curve to ",
                    .pex_q(.pex_os_curve))
           } else {
             paste0("a Markov model has overall survival only: set the curve to ",
                    .pex_q(.pex_os_curve))
           }),
    ifelse(is.na(ob$time), "the time is missing",
           ifelse(ob$time < 0, "the time cannot be negative", NA_character_)),
    ifelse(is.na(s), "the survival is missing",
           ifelse(s >= 0 & s <= 1, NA_character_,
                  paste0("the survival must be between 0 and 1",
                         ifelse(s > 1 & s <= 100, " (0.85 for 85%)", "")))))
  problem <- vapply(seq_len(nrow(ob)), function(k) {
    p <- problems[k, ]
    if (all(is.na(p))) NA_character_ else paste(p[!is.na(p)], collapse = "; ")
  }, "")
  data.frame(ob, q = q, problem = problem, stringsAsFactors = FALSE)
}

# The rows of each problem, as "row 3" or "rows 1-2, 5" (`item`), with the
# problem and its number of rows: `problem` has one entry per row, NA for a
# usable row.
.pex_row_groups <- function(problem) {
  bad <- which(!is.na(problem))
  lapply(unique(problem[bad]), function(p) {
    rows <- bad[problem[bad] == p]
    runs <- split(rows, cumsum(c(1L, diff(rows) != 1L)))
    ranges <- vapply(runs, function(r) {
      if (length(r) == 1L) format(r) else paste0(r[1L], "-", r[length(r)])
    }, "")
    list(item = paste(if (length(rows) == 1L) "row" else "rows", paste(ranges, collapse = ", ")),
         problem = p, n = length(rows))
  })
}

# One warning per problem, naming its rows, ending with `ending` for one row
# or for several. The rows of observed survival and parameter groups change
# no result, so a row that cannot be used is left out rather than stopping
# the model (D68, D69).
.pex_warn_rows <- function(log, section, problem,
                           ending = c("the row is left out.", "these rows are left out.")) {
  for (g in .pex_row_groups(problem)) {
    log$add("warning", section, g$item, section, " ", g$item, ": ", g$problem, "; ",
            ending[if (g$n == 1L) 1L else 2L])
  }
}

.pex_check_observed <- function(log, model) {
  .pex_warn_rows(log, "Observed survival", .pex_observed(model)$problem)
}

# The groups of parameters for the EVPPI (D69): `groups`, the usable groups by
# name in the order of their first row; `rows`, the problem of each row (NA if
# none); and `problems`, the groups left out and the parameters left out of a
# group, with why. A usable group has two to 100 parameters with a PSA
# distribution, pex_evppi()'s limit (a group of five or more is estimated by
# Gaussian process regression); a parameter repeated in a group counts once.
.pex_parameter_groups <- function(model) {
  pg <- model$parameter_groups
  par <- model$parameters
  uncertain <- par$name[par$dist != "fixed"]
  problems <- cbind(
    ifelse(nzchar(pg$group), NA_character_, "the group has no name"),
    ifelse(!nzchar(pg$parameter), "the parameter is missing",
           ifelse(pg$parameter %in% par$name, NA_character_,
                  paste0(.pex_q(pg$parameter), " is not a parameter of the model"))))
  rows <- vapply(seq_len(nrow(pg)), function(k) {
    p <- problems[k, ]
    if (all(is.na(p))) NA_character_ else paste(p[!is.na(p)], collapse = "; ")
  }, "")
  ok <- is.na(rows)
  groups <- stats::setNames(list(), character(0))
  item <- message <- character(0)
  for (g in unique(pg$group[ok])) {
    lab <- paste0("Parameter group ", .pex_q(g))
    members <- unique(pg$parameter[ok & pg$group == g])
    if (g %in% par$name) {
      item <- c(item, g)
      message <- c(message, paste0(lab, " has the name of a parameter: rename it so the ",
                                   "results are not confused; the group is left out."))
      next
    }
    fixed <- setdiff(members, uncertain)
    if (length(fixed) > 0L) {
      one <- length(fixed) == 1L
      q <- .pex_q(fixed)
      if (!one) q <- paste(paste(q[-length(q)], collapse = ", "), "and", q[length(q)])
      item <- c(item, g)
      message <- c(message, paste0(lab, ": ", q, if (one) " has" else " have",
                                   " no PSA distribution (", if (one) "it is" else "they are",
                                   " fixed), so ", if (one) "it is" else "they are",
                                   " left out of the group."))
    }
    members <- intersect(members, uncertain)
    size <- if (length(members) < 2L) {
      paste(" has fewer than two parameters with a PSA distribution: a single",
            "parameter's EVPPI is shown on its own, so the group is left out.")
    } else if (length(members) > 100L) {
      paste0(" has ", length(members), " parameters with a PSA distribution: the EVPPI ",
             "of a group is estimated for up to 100, so the group is left out.")
    }
    if (is.null(size)) {
      groups[[g]] <- members
    } else {
      item <- c(item, g)
      message <- c(message, paste0(lab, size))
    }
  }
  list(groups = groups, rows = rows,
       problems = data.frame(item = item, message = message, stringsAsFactors = FALSE))
}

.pex_check_parameter_groups <- function(log, model) {
  pg <- .pex_parameter_groups(model)
  .pex_warn_rows(log, "Parameter groups", pg$rows)
  for (k in seq_len(nrow(pg$problems))) {
    log$add("warning", "Parameter groups", pg$problems$item[k], pg$problems$message[k])
  }
}

# The rows of the budget table with why each cannot be used (`problem`, NA
# when it can; D72).
.pex_budget <- function(model) {
  b <- model$budget
  problems <- .pex_budget_row_problems(b, model$strategies$name, rep("", nrow(b)))
  data.frame(b, problem = .pex_join_problems(problems), stringsAsFactors = FALSE)
}

# The problems of rows of people starting each strategy in each year (a
# matrix with a column for each check): those of the budget table, and those
# of its scenarios, whose rows are repeated only within a scenario (`group`).
.pex_budget_row_problems <- function(b, strategies, group) {
  year_ok <- is.finite(b$year) & b$year >= 1 & b$year == round(b$year)
  key <- ifelse(year_ok & nzchar(b$strategy), paste(group, b$year, b$strategy, sep = "\r"),
                NA)
  repeated <- !is.na(key) & (duplicated(key) | duplicated(key, fromLast = TRUE))
  cbind(
    ifelse(is.na(b$year), "the year is missing",
           ifelse(year_ok, NA_character_, "the year must be a whole number of at least 1")),
    ifelse(!nzchar(b$strategy), "the strategy is missing",
           ifelse(b$strategy %in% strategies, NA_character_,
                  paste0(.pex_q(b$strategy), " is not a strategy of the model"))),
    .pex_budget_people_problem(b$current, "current", "no one starts the strategy"),
    .pex_budget_people_problem(b$new, "new", "no one starts the strategy"),
    ifelse(repeated, "there is another row for the same year and strategy", NA_character_))
}

# Why each number of people with one mix (`mix`, "current" or "new") cannot be
# used, NA where it can; `none` says when 0 is the number to enter.
.pex_budget_people_problem <- function(v, mix, none) {
  what <- paste0("the number of people with the ", mix, " mix ")
  ifelse(is.na(v), paste0(what, "is missing (enter 0 if ", none, ")"),
         ifelse(v < 0, paste0(what, "cannot be negative"),
                ifelse(is.finite(v), NA_character_, paste0(what, "is not a finite number"))))
}

# The rows of the scenarios of the budget table with why each cannot be used
# (D214): a scenario changes the people of the years of the budget table, so
# its years go no further than the table's last usable year.
.pex_budget_scenario_rows <- function(model) {
  bs <- model$budget_scenarios
  b <- .pex_budget(model)
  last <- max(0, b$year[is.na(b$problem)])
  problems <- cbind(
    ifelse(!nzchar(bs$scenario), "the scenario has no name",
           ifelse(bs$scenario == "Base case",
                  "the name \"Base case\" is kept for the budget table itself", NA_character_)),
    .pex_budget_row_problems(bs, model$strategies$name, bs$scenario),
    ifelse(is.finite(bs$year) & bs$year > last,
           if (last == 0) "the budget table has no rows for the scenario to change" else
             paste0("the year is after the last year of the budget table (", last, ")"),
           NA_character_))
  data.frame(bs, problem = .pex_join_problems(problems), stringsAsFactors = FALSE)
}

# The rows of the people already in a state at the start of the budget with
# why each cannot be used (D222): only a Markov model can start its cohort in
# any state, and no one is already in a state of death.
.pex_budget_prevalent_rows <- function(model) {
  bp <- model$budget_prevalent
  st <- model$states
  key <- ifelse(nzchar(bp$strategy) & nzchar(bp$state),
                paste(bp$strategy, bp$state, sep = "\r"), NA)
  repeated <- !is.na(key) & (duplicated(key) | duplicated(key, fromLast = TRUE))
  type <- if (model$type != "markov") {
    paste0("people already in a state are counted only in Markov models",
           if (model$type == "psm") {
             ", as the curves of a partitioned survival model start at the start of treatment"
           })
  } else NA_character_
  problems <- cbind(
    rep(type, nrow(bp)),
    ifelse(!nzchar(bp$strategy), "the strategy is missing",
           ifelse(bp$strategy %in% model$strategies$name, NA_character_,
                  paste0(.pex_q(bp$strategy), " is not a strategy of the model"))),
    ifelse(!nzchar(bp$state), "the state is missing",
           ifelse(!bp$state %in% st$name,
                  paste0(.pex_q(bp$state), " is not a health state of the model"),
                  ifelse(bp$state %in% st$name[st$dead],
                         paste0("no one is already in ", .pex_q(bp$state),
                                ", a state of death"), NA_character_))),
    .pex_budget_people_problem(bp$current, "current", "no one is in the state"),
    .pex_budget_people_problem(bp$new, "new", "no one is in the state"),
    ifelse(repeated, "there is another row for the same strategy and state", NA_character_))
  data.frame(bp, problem = .pex_join_problems(problems), stringsAsFactors = FALSE)
}

# The rows of the price changes with why each cannot be used (D214).
.pex_price_change_rows <- function(model) {
  pc <- model$price_changes
  categories <- .pex_cost_names(model)
  what <- if (model$type == "des") "a cost outcome of the simulation" else
    "a cost category of the model"
  year_ok <- is.finite(pc$year) & pc$year >= 1 & pc$year == round(pc$year)
  key <- ifelse(year_ok & nzchar(pc$strategy) & nzchar(pc$category),
                paste(pc$strategy, pc$category, pc$year, sep = "\r"), NA)
  repeated <- !is.na(key) & (duplicated(key) | duplicated(key, fromLast = TRUE))
  problems <- cbind(
    ifelse(!nzchar(pc$strategy), "the strategy is missing",
           ifelse(pc$strategy %in% model$strategies$name, NA_character_,
                  paste0(.pex_q(pc$strategy), " is not a strategy of the model"))),
    ifelse(!nzchar(pc$category), "the cost category is missing",
           ifelse(pc$category %in% categories, NA_character_,
                  paste0(.pex_q(pc$category), " is not ", what))),
    ifelse(is.na(pc$year), "the year is missing",
           ifelse(year_ok, NA_character_, "the year must be a whole number of at least 1")),
    ifelse(is.na(pc$multiplier), "the multiplier is missing",
           ifelse(!is.finite(pc$multiplier), "the multiplier is not a finite number",
                  ifelse(pc$multiplier < 0, "the multiplier cannot be negative",
                         NA_character_))),
    ifelse(repeated, "there is another row for the same strategy, category and year",
           NA_character_))
  data.frame(pc, problem = .pex_join_problems(problems), stringsAsFactors = FALSE)
}

# "runs for 12 years, longer than the time horizon of 10 years" when the
# rows with a usable year go beyond the time horizon, NULL otherwise (also
# when the horizon is missing, which the checks of the settings report). A
# decision tree counts its costs in the year people start, and a simulation's
# costs are 0 after its last event, so no budget is too long for them (D119,
# D168).
.pex_budget_too_long <- function(model, budget) {
  if (model$type %in% c("decision_tree", "des")) return(NULL)
  year <- budget$year[is.finite(budget$year) & budget$year >= 1 &
                        budget$year == round(budget$year)]
  s <- model$settings
  horizon <- .pex_horizon_years(s)
  if (length(year) == 0L || !is.finite(horizon) || max(year) - horizon <= 1e-9) return(NULL)
  paste0("runs for ", max(year), " years, longer than the time horizon of ",
         .pex_num_label(horizon, 3), " years")
}

.pex_check_budget <- function(log, model) {
  b <- .pex_budget(model)
  .pex_warn_rows(log, "Budget table", b$problem,
                 ending = c("the budget impact cannot be computed until the row is fixed.",
                            "the budget impact cannot be computed until these rows are fixed."))
  too_long <- .pex_budget_too_long(model, b)
  if (!is.null(too_long)) {
    log$add("warning", "Budget table", "Time horizon", "The budget ", too_long,
            ": lengthen the time horizon to compute the budget impact.")
  }
  .pex_warn_rows(log, "People already in a state", .pex_budget_prevalent_rows(model)$problem,
                 ending = c("the budget impact cannot be computed until the row is fixed.",
                            "the budget impact cannot be computed until these rows are fixed."))
  .pex_warn_rows(log, "Price changes", .pex_price_change_rows(model)$problem,
                 ending = c("the budget impact cannot be computed until the row is fixed.",
                            "the budget impact cannot be computed until these rows are fixed."))
  .pex_warn_rows(log, "Budget scenarios", .pex_budget_scenario_rows(model)$problem,
                 ending = c("its scenario is not computed until the row is fixed.",
                            "their scenarios are not computed until these rows are fixed."))
}

.pex_run_diagnostics <- function(log, model, out) {
  st <- model$states
  for (s in names(out$diag)) {
    d <- out$diag[[s]]
    for (j in which(d$util_max > 1 + 1e-12)) {
      log$add("warning", "Costs & utilities", st$name[j], "State ", .pex_q(st$name[j]),
              " has a utility above 1 (", signif(d$util_max[j], 4),
              ") in strategy ", .pex_q(s), ".")
    }
    for (j in which(d$cost_min < 0)) {
      log$add("warning", "Costs & utilities", st$name[j], "State ", .pex_q(st$name[j]),
              " has a negative cost (", signif(d$cost_min[j], 4),
              ") in strategy ", .pex_q(s), ".")
    }
    for (j in which(d$dead_out > 1e-12)) {
      log$add("warning", "Transitions", st$name[j], "State ", .pex_q(st$name[j]),
              " is marked as dead but people leave it in strategy ", .pex_q(s), ".")
    }
    # Curves of a partitioned survival model lowered to the curve of a later
    # state: by how much at most, and from which time.
    for (q in seq_len(NROW(d$limited))) {
      lim <- d$limited[q, ]
      log$add("warning", "Survival curves", st$name[lim$state], "In strategy ", .pex_q(s),
              ", the curve of ", .pex_q(st$name[lim$state]), " is above the curve of ",
              .pex_q(st$name[lim$by]), " (by up to ", signif(lim$excess, 3),
              ", first at year ", signif(lim$time, 4), "): it is lowered to that curve, ",
              "so that no share of the cohort is negative.")
    }
    alive_end <- sum(out$trace[[s]][nrow(out$trace[[s]]), !st$dead])
    if (any(st$dead) && alive_end > 0.01) {
      log$add("warning", "Settings", "n_cycles", format(100 * alive_end, digits = 3),
              "% of the cohort is still alive at the end of the time horizon in ",
              "strategy ", .pex_q(s), ". Use a longer horizon for a lifetime analysis.")
    }
  }

  # Mistakes that leave the model valid (D67), named once for all the
  # strategies they occur in.
  strategies <- names(out$diag)
  in_strategies <- function(x) {
    if (length(x) > 1L && length(x) == length(strategies)) return("in every strategy")
    paste0("in ", if (length(x) == 1L) "strategy " else "strategies ",
           paste(.pex_q(x), collapse = ", "))
  }
  # Without cost categories the cost range stays infinite.
  nonzero <- function(lo, hi) is.finite(lo) && is.finite(hi) && (lo != 0 || hi != 0)
  for (j in seq_len(nrow(st))) {
    q <- .pex_q(st$name[j])
    dead_utility <- dead_cost <- no_qaly <- character()
    ever <- FALSE
    for (s in strategies) {
      d <- out$diag[[s]]
      share <- out$trace[[s]][, j]
      ever <- ever || any(share > 0)
      if (st$dead[j] && any(share > 0)) {
        if (nonzero(d$util_min[j], d$util_max[j])) dead_utility <- c(dead_utility, s)
        if (nonzero(d$cost_min[j], d$cost_max[j])) dead_cost <- c(dead_cost, s)
      }
      # People in the state at the end of a cycle: a starting state that
      # everyone leaves in the first cycle gives them no time there to value.
      if (!st$dead[j] && any(share[-1L] > 0) && !nonzero(d$util_min[j], d$util_max[j])) {
        no_qaly <- c(no_qaly, s)
      }
    }
    if (length(dead_utility) > 0L) {
      log$add("warning", "Costs & utilities", st$name[j], "State ", q, " is marked as dead ",
              "but has a utility per cycle ", in_strategies(dead_utility), ", which everyone ",
              "who has died keeps until the end of the time horizon.")
    }
    if (length(dead_cost) > 0L) {
      log$add("warning", "Costs & utilities", st$name[j], "State ", q, " is marked as dead ",
              "but has a cost per cycle ", in_strategies(dead_cost), ", which everyone who ",
              "has died keeps until the end of the time horizon. Use the one-off values for ",
              "a cost of dying, counted once.")
    }
    if (length(no_qaly) > 0L) {
      log$add("warning", "Costs & utilities", st$name[j], "State ", q, " counts towards ",
              "life years but has a utility of 0 ", in_strategies(no_qaly), ": people in it ",
              "gain no QALYs. If it is a dead state, mark it as dead.")
    }
    if (!ever) {
      log$add("warning", "States", st$name[j], "No one is ever in state ", q,
              if (length(strategies) > 1L) ", in any strategy", ": check ",
              if (model$type == "psm") "the survival curves." else "the transitions into it.")
    }
  }

  .pex_warn_same_strategies(log, strategies, out)
}

# Strategies whose discounted and undiscounted costs, QALYs and life years in
# the base case (`out`, the engine's output) all agree, in groups.
.pex_warn_same_strategies <- function(log, strategies, out) {
  tot <- rbind(out$cost[1L, ], out$qaly[1L, ], out$ly[1L, ], out$cost_undisc[1L, ],
               out$qaly_undisc[1L, ], out$ly_undisc[1L, ])
  grouped <- logical(length(strategies))
  for (a in seq_along(strategies)) {
    if (grouped[a]) next
    same <- vapply(seq_along(strategies), function(b) {
      b > a && !grouped[b] && all(abs(tot[, b] - tot[, a]) <= 1e-12 * pmax(1, abs(tot[, a])))
    }, TRUE)
    if (!any(same)) next
    grouped[same] <- TRUE
    group <- strategies[c(a, which(same))]
    log$add("warning", "Strategies", paste(group, collapse = ", "), "Strategies ",
            paste(.pex_q(group), collapse = ", "), " give the same costs, QALYs and life ",
            "years: check that the inputs where they differ, such as a treatment effect or a ",
            "drug cost, are entered.")
  }
}

# Validates and, if the structure is sound, runs the base case. Returns the
# checks and (when successful) the raw engine output.
.pex_check_and_run <- function(model) {
  checks <- .pex_check_structure(model)
  if (any(checks$severity == "error")) {
    return(list(checks = checks, out = NULL, run_checks = .pex_checks_df()))
  }
  log <- .pex_new_log()
  des <- model$type == "des"
  out <- tryCatch({
    prep <- .pex_prepare(model)
    if (des) {
      .pex_des_engine(prep, rbind(.pex_base_values(model)), "base case", keep_patients = TRUE)
    } else {
      .pex_engine(prep, rbind(.pex_base_values(model)), run_labels = "base case",
                  keep_cycles = TRUE)
    }
  }, error = function(e) {
    log$add("error", "Run", "", conditionMessage(e))
    NULL
  })
  if (!is.null(out)) {
    switch(model$type, des = .pex_des_diagnostics(log, model, out),
           decision_tree = .pex_tree_diagnostics(log, model, out),
           .pex_run_diagnostics(log, model, out))
  }
  extra <- .pex_log_df(log)
  list(checks = .pex_join_checks(checks, extra), out = out, run_checks = extra)
}

# Two sets of checks as one.
.pex_join_checks <- function(a, b) {
  .pex_checks_df(c(a$severity, b$severity), c(a$section, b$section), c(a$item, b$item),
                 c(a$message, b$message))
}

#' Check a PExEasy model
#'
#' Checks the structure of the model (names, links between tables, formulas,
#' distributions) and, if it is sound, runs the base case to check every
#' transition matrix and value numerically.
#'
#' Warnings point to values that are unusual but may be intended, and to
#' mistakes that leave a model valid but change its results: parameters,
#' calculations or tables that no formula of the model uses (a scenario's
#' formula for a calculation counts as a use), a dead state with a utility
#' or a cost per cycle, a state not marked as dead that people stay in with
#' a utility of 0, a state no one is ever in, strategies that give the same
#' costs, QALYs and life years, and a parameter above 0 whose normal
#' distribution gives values below 0 in more than 0.1% of PSA samples (except
#' parameters used where a negative value is valid, directly or through
#' calculations: inside `exp()`, as the value of a density or distribution
#' function or the mean or location of a normal, lognormal, logistic or
#' uniform distribution, in the coefficients of a spline curve, as a
#' Gompertz shape, a lognormal's `meanlog`, a generalized gamma's `mu` or `Q`,
#' or `waning_hr()`'s `start` or `time_on_tx`; in simulations, also through
#' items and the reactions that set them, as the mean or location of a
#' normal, lognormal or logistic distribution, flexsurv's Gompertz shape or
#' generalized gamma `mu` or `Q`, `mvrnorm()`'s `mu`, a coefficient of
#' `draw_tte()` that can be negative for its distribution, or `qtimecov()`'s
#' mean or `meanlog`; not as the shape of the conditional Gompertz
#' functions, which do not handle a shape of 0 or below). Rows of observed
#' survival that cannot be used (an unknown strategy or curve, a missing or
#' negative time, a survival outside 0 to 1) are warnings too, as the data
#' change no result; they are left out.
#'
#' @param model A `pex_model` from [pex_model()].
#'
#' @return A data frame of class `pex_checks` with columns `severity`
#'   (`"error"` or `"warning"`), `section`, `item` and `message`. A model with
#'   no errors can be run with [pex_run()].
#' @export
#'
#' @examples
#' pex_validate(pex_example("hiv"))
pex_validate <- function(model) {
  model <- .pex_read_model(model, "pex_validate")
  .pex_check_and_run(model)$checks
}

#' List what a model needs before its results are used
#'
#' Goes through the tasks a sound model needs done: a name, two or more
#' strategies, the source and the uncertainty of each parameter, a utility in
#' each alive state, costs, no errors, the warnings reviewed and, for a model
#' with survival curves, observed survival to compare them with. The app
#' shows the tasks left as *Next steps* and all of them at step 8 *Check*,
#' and [pex_report()] lists them.
#'
#' A task is `"to do"` when what was found changes the results or their use:
#' the model has no name of its own (it is called "Untitled model"), one
#' strategy, parameters without a source (their column `source`), an alive state
#' without a utility in a strategy (a missing utility counts as 0), no costs,
#' or errors. It is `"check"` when what was found may be intended: warnings,
#' parameters fixed in the PSA (a list price is certain), or survival curves
#' with no observed survival that can be used. The two tasks on parameters
#' are left out of a model without parameters, and the task on observed
#' survival out of a model without survival curves: neither a partitioned
#' survival model nor one whose calculations or transitions use a survival
#' helper such as `tp_weibull()`. In a patient-level simulation, the tasks on
#' utilities and costs are to add an outcome of kind `"qaly"` and one of kind
#' `"cost"`, and there is no task on observed survival. In a decision tree,
#' they are to give every strategy QALYs at its nodes and to add a cost at a
#' node, and there is no task on observed survival either.
#'
#' @param model A `pex_model` from [pex_model()].
#' @param checks The checks of the same model, from [pex_validate()] or the
#'   `checks` of the results of [pex_run()]; by default they are computed.
#'
#' @return A data frame of class `pex_checklist` with a row per task and
#'   columns `item` (the task), `status` (`"done"`, `"to do"` or `"check"`),
#'   `message` (what was found) and `step` (where the app does the task).
#' @seealso [pex_validate()] for the errors and warnings.
#' @export
#'
#' @examples
#' pex_checklist(pex_example("cancer_psm"))
pex_checklist <- function(model, checks = NULL) {
  model <- .pex_read_model(model, "pex_checklist")
  if (is.null(checks)) {
    checks <- .pex_check_and_run(model)$checks
  } else if (!inherits(checks, "pex_checks")) {
    stop("pex_checklist(): 'checks' must be the result of pex_validate() for the model.",
         call. = FALSE)
  }
  # 'a', 'b' and 'c'; past five, the first five and "and 2 more".
  listing <- function(x) {
    n <- length(x)
    if (n > 5L) return(paste0(paste(x[1:5], collapse = ", "), " and ", n - 5L, " more"))
    if (n == 1L) x else paste0(paste(x[-n], collapse = ", "), " and ", x[n])
  }
  count <- function(n, one, more) paste(n, if (n == 1L) one else more)
  given <- function(x) !is.na(x) & nzchar(trimws(x))
  task <- function(item, step, done, message, open = "to do") {
    c(item = item, status = if (done) "done" else open, message = message, step = step)
  }

  named <- given(model$name) && model$name != "Untitled model"
  n_strategies <- nrow(model$strategies)
  des <- model$type == "des"
  tree <- model$type == "decision_tree"
  outcome_kinds <- model$outcomes$kind[nzchar(model$outcomes$variable)]

  p <- model$parameters
  no_source <- p$name[!given(p$source)]
  fixed <- p$name[p$dist == "fixed"]

  strategies <- model$strategies$name
  alive <- model$states$name[!model$states$dead]
  sv <- model$state_values
  with_utility <- sv$value == "utility" & given(sv$expression)
  lacking <- lapply(alive, \(s) setdiff(strategies, sv$strategy[with_utility & sv$state == s]))
  no_utility <- vapply(which(lengths(lacking) > 0L), function(i) {
    if (length(lacking[[i]]) == length(strategies)) return(.pex_q(alive[i]))
    paste0(.pex_q(alive[i]), " (in ", listing(.pex_q(lacking[[i]])), ")")
  }, "")

  costs <- rbind(model$state_values, model$entry_values,
                 if (!des) model$start_values)
  costed <- unique(costs$state[costs$value %in% model$cost_categories$name &
                                 given(costs$expression)])
  # A decision tree's QALYs and costs are values of its nodes (D119).
  nv <- model$node_values
  no_qaly <- setdiff(strategies, nv$strategy[nv$value == "qaly" & given(nv$expression)])
  costed_nodes <- unique(nv$node[nv$value %in% model$cost_categories$name &
                                   given(nv$expression)])

  n_err <- sum(checks$severity == "error")
  n_warn <- sum(checks$severity == "warning")

  helpers <- c(.pex_survival_funs, .pex_curve_funs)
  uses_helper <- function(text) {
    e <- tryCatch(.pex_parse(text, "Checklist"), error = function(err) NULL)
    any(all.names(e) %in% helpers)
  }
  has_curves <- !des && !tree && (model$type == "psm" ||
    any(vapply(c(model$calculations$expression, model$transitions$expression), uses_helper,
               logical(1))))
  n_observed <- if (has_curves) sum(is.na(.pex_observed(model)$problem)) else 0L

  rows <- rbind(
    task("Name the model", "Build > 1. Start", named,
         if (named) paste0("The model is called ", .pex_q(model$name), ".") else
           "The model has no name of its own: reports and saved files show the name."),
    task("Compare two or more strategies", "Build > 4. Strategies", n_strategies > 1L,
         if (n_strategies > 1L) paste0("The model compares ", n_strategies, " strategies.") else
           paste("The model has one strategy: add the strategies to compare it with, such as",
                 "current care.")),
    if (nrow(p) > 0L) {
      task("Give the source of each parameter", "Build > 5. Parameters",
           length(no_source) == 0L,
           if (length(no_source) == 0L) "Every parameter has a source." else
             paste0(count(length(no_source), "parameter has", "parameters have"),
                    " no source: ", listing(.pex_q(no_source)),
                    ". Say in the Source column where each value comes from: a study, a ",
                    "database or an assumption."))
    },
    if (nrow(p) > 0L) {
      task("Give uncertain parameters a distribution", "Build > 5. Parameters",
           length(fixed) == 0L, open = "check",
           if (length(fixed) == 0L) "Every parameter has a distribution for the PSA." else
             paste0(count(length(fixed), "parameter is", "parameters are"),
                    " fixed in the PSA: ", listing(.pex_q(fixed)), ". Give ",
                    if (length(fixed) == 1L) "it" else "each",
                    " a distribution unless its value is certain, such as a list price."))
    },
    if (des) {
      task("Add a QALY outcome", "Build > 7. Reactions and outcomes",
           "qaly" %in% outcome_kinds,
           if ("qaly" %in% outcome_kinds) "An outcome of kind 'qaly' counts the QALYs." else
             paste("No outcome is of kind 'qaly', so every strategy gives 0 QALYs: add the",
                   "item that holds the utility as an outcome."))
    } else if (tree) {
      task("Add QALYs", "Build > 7. Costs and effects", length(no_qaly) == 0L,
           if (length(no_qaly) == 0L) "Every strategy has QALYs at its nodes." else
             paste0("Strategies without QALYs at any node, which gives them 0 QALYs: ",
                    listing(.pex_q(no_qaly)), "."))
    } else {
      task("Give each alive state a utility", "Build > 7. Costs and utilities",
           length(no_utility) == 0L,
           if (length(no_utility) == 0L) "Every alive state has a utility in every strategy." else
             paste0("Alive states without a utility, which counts as 0: ", listing(no_utility),
                    "."))
    },
    if (des) {
      n_cost <- sum(outcome_kinds == "cost")
      task("Add a cost outcome", "Build > 7. Reactions and outcomes", n_cost > 0L,
           if (n_cost > 0L) paste(count(n_cost, "outcome counts", "outcomes count"),
                                  "costs.") else
             paste("No outcome is of kind 'cost', so every strategy costs 0: add the items",
                   "that hold the costs as outcomes."))
    } else if (tree) {
      task("Add costs", "Build > 7. Costs and effects", length(costed_nodes) > 0L,
           if (length(costed_nodes) > 0L) paste0(count(length(costed_nodes), "node has",
                                                       "nodes have"), " costs.") else
             paste("No node has a cost: add the costs of the nodes, such as the cost of each",
                   "strategy's drug at the first node."))
    } else {
      task("Add costs", "Build > 7. Costs and utilities", length(costed) > 0L,
           if (length(costed) > 0L) paste0(count(length(costed), "state has", "states have"),
                                           " costs.") else
             paste("No state has a cost: add the costs per cycle in each state, or one-off",
                   "costs on entering one."))
    },
    task("Fix the errors", "Build > 8. Check", n_err == 0L,
         if (n_err == 0L) "The model has no errors." else
           paste(count(n_err, "error stops", "errors stop"), "the model from running.")),
    task("Review the warnings", "Build > 8. Check", n_warn == 0L, open = "check",
         if (n_warn == 0L) "The model has no warnings." else
           paste(count(n_warn, "warning points", "warnings point"),
                 "to values that may be intended or to likely mistakes.")),
    if (has_curves) {
      task("Compare the survival with observed data", "Results > Survival", n_observed > 0L,
           open = "check",
           if (n_observed > 0L) paste(count(n_observed, "point", "points"),
                                      "of observed data to compare the curves with.") else
             paste("No observed data to compare the model's curves with: enter",
                   "Kaplan-Meier estimates from the trial at a few times."))
    })
  structure(data.frame(rows, row.names = NULL, stringsAsFactors = FALSE),
            class = c("pex_checklist", "data.frame"))
}

.pex_assert_model <- function(model) {
  if (!inherits(model, "pex_model")) {
    stop("'model' must be a pex_model created with pex_model().", call. = FALSE)
  }
}

# A model given to an exported function, read as pex_model() reads its
# inputs, so that a model edited in R works like one built with pex_model()
# (D71). A model that is already normalized comes back identical.
.pex_read_model <- function(model, fn, analysis = FALSE) {
  .pex_assert_model(model)
  .pex_warn_unknown(model, fn)
  model <- .pex_as_model(model)
  if (analysis) model <- .pex_without_excluded(model, fn)
  model
}

# The model an analysis runs (item 126): without the strategies left out of
# the analyses, and their rows in every table with a strategy column. The
# comparator cannot be left out, nor every strategy.
.pex_without_excluded <- function(model, fn) {
  st <- model$strategies
  out <- st$name[st$excluded %in% TRUE]
  if (length(out) == 0L) return(model)
  if (length(out) == nrow(st)) {
    stop(fn, "(): every strategy is left out of the analyses: keep at least one.",
         call. = FALSE)
  }
  comp <- model$settings$comparator
  if (!is.null(comp) && !is.na(comp) && comp %in% out) {
    stop(fn, "(): the comparator ", .pex_q(comp), " is left out of the analyses: choose ",
         "another comparator in the settings, or keep it.", call. = FALSE)
  }
  x <- unclass(model)
  x$strategies <- st[!st$name %in% out, , drop = FALSE]
  for (sec in .pex_sections) {
    df <- x[[sec]]
    if (is.data.frame(df) && "strategy" %in% names(df)) {
      x[[sec]] <- df[!df$strategy %in% out, , drop = FALSE]
    }
  }
  .pex_as_model(x)
}

# Warns about the elements, settings and columns of a model (or of a model
# file) that PExEasy does not use: normalizing drops them, so a misspelled
# name would otherwise be lost without a word.
.pex_warn_unknown <- function(x, fn) {
  name_list <- function(prefix, names, known, suffix = "") {
    names <- setdiff(names, known)
    if (length(names) == 0L) return(character(0))
    paste0(prefix, .pex_q(names), suffix)
  }
  unknown <- name_list("element ", names(x), c("spec_version", "type", "name", "description",
                                               "settings", "analysis_settings", .pex_sections))
  if (is.list(x[["settings"]])) {
    unknown <- c(unknown, name_list("setting ", names(x[["settings"]]), names(pex_settings())))
  }
  if (is.list(x[["analysis_settings"]])) {
    unknown <- c(unknown, name_list("analysis setting ", names(x[["analysis_settings"]]),
                                    names(pex_analysis_settings())))
  }
  # A section can be a data frame or a list of columns; tables can also be a
  # list of tables, whose names are their own: then the columns other than x
  # and y of each table, when .pex_norm_tables() can read the list (a list it
  # refuses gets its error alone). A matrix is read by its columns, as a data
  # frame is, except text in one column, which holds the names of the
  # sections read by their names (.pex_named_df()).
  for (sec in .pex_sections) {
    v <- x[[sec]]
    if (is.matrix(v)) {
      if (ncol(v) == 0L || (ncol(v) == 1L && is.character(v) &&
                            sec %in% c("states", "strategies", "cost_categories", "events",
                                       "nodes"))) {
        next
      }
      cn <- colnames(v)
      named <- !is.na(cn) & nzchar(cn)
      unknown <- c(unknown,
                   name_list("column ", cn[named], names(.pex_cols[[sec]]),
                             paste0(" of ", .pex_q(sec))),
                   if (is.null(cn) || !all(named)) {
                     paste0("columns without names of ", .pex_q(sec))
                   })
    } else if (is.data.frame(v) ||
               (is.list(v) && (sec != "tables" || .pex_tables_as_columns(v)))) {
      unknown <- c(unknown, name_list("column ", names(v), names(.pex_cols[[sec]]),
                                      paste0(" of ", .pex_q(sec))))
    } else if (is.list(v) && !is.null(tryCatch(.pex_norm_tables(v), error = \(err) NULL))) {
      for (k in seq_along(v)) {
        unknown <- c(unknown, name_list("column ", .pex_table_cols(v[[k]]), c("x", "y"),
                                        paste0(" of table ", .pex_q(names(v)[k]))))
      }
    }
  }
  if (length(unknown) > 0L) {
    msg <- paste0(fn, "(): these names are not part of a PExEasy model and are ignored: ",
                  paste(unknown, collapse = "; "), ". Check their spelling (see ?pex_model).")
    # The class and the names let the app say the same in its own words.
    warning(structure(class = c("pex_unknown_names", "warning", "condition"),
                      list(message = msg, call = NULL, names = unknown)))
  }
}

# Two models give the same results when they differ at most in their observed
# survival, groups of parameters, budget table, price changes, budget
# scenarios and people already in a state at the start, calibration targets
# and parameters to calibrate, analysis settings and the parameters' sources,
# which no result of the model uses.
.pex_same_results <- function(a, b) {
  neutral <- c("observed", "parameter_groups", "budget", "price_changes", "budget_scenarios",
               "budget_prevalent", "calibration_targets", "calibration_parameters",
               "analysis_settings", "review_notes", "expected", "present", "sealed")
  # A parameter's source changes no result (D234).
  strip <- function(m) {
    m <- m[!names(m) %in% neutral]
    if (is.data.frame(m$parameters)) m$parameters$source <- NULL
    m
  }
  identical(strip(a), strip(b))
}

.pex_stop_on_errors <- function(checks) {
  err <- checks$message[checks$severity == "error"]
  .pex_stop_on_problems(err, paste0("The model has ", length(err), " error",
                                    if (length(err) > 1L) "s"))
}

.pex_stop_on_problems <- function(problems, what) {
  if (length(problems) > 0L) {
    stop(what, ":\n", paste0("  - ", utils::head(problems, 10L), collapse = "\n"),
         if (length(problems) > 10L) "\n  ...", call. = FALSE)
  }
}

# Print methods -------------------------------------------------------------------

#' @export
print.pex_model <- function(x, ...) {
  m <- .pex_read_model(x, "print")
  s <- m$settings
  des <- m$type == "des"
  tree <- m$type == "decision_tree"
  cat("PExEasy", switch(m$type, psm = "partitioned survival model:",
                         des = "patient-level simulation:", decision_tree = "decision tree:",
                         "Markov model:"),
      if (nzchar(m$name)) m$name else "(untitled)", "\n")
  if (nzchar(m$description)) cat(strwrap(m$description, prefix = "  "), sep = "\n")
  if (des) {
    cat("  Events:     ", paste(m$events$name, collapse = ", "), "\n")
  } else if (tree) {
    n_end <- sum(!m$nodes$name %in% m$nodes$parent)
    cat("  Nodes:       ", nrow(m$nodes), " (", n_end, if (n_end == 1L) " end node)" else
          " end nodes)", "\n", sep = "")
  } else {
    cat("  States:     ", paste(m$states$name, collapse = ", "), "\n")
  }
  cat("  Strategies: ", paste(m$strategies$name, collapse = ", "), "\n")
  cat("  Parameters: ", nrow(m$parameters), " (", sum(m$parameters$dist != "fixed"),
      " with a PSA distribution), calculations: ", nrow(m$calculations), "\n", sep = "")
  n_cor <- nrow(m$correlations)
  if (n_cor > 0L) {
    cat("  Correlations: ", n_cor, if (n_cor == 1L) " pair" else " pairs",
        " of parameters (PSA)\n", sep = "")
  }
  if (des) {
    cat("  Items:      ", nrow(m$items), ", reactions: ", nrow(m$reactions), ", outcomes: ",
        nrow(m$outcomes), "\n", sep = "")
    cat("  Patients:   ", format(s$patients, big.mark = ","), " (seed ", s$simulation_seed,
        "); values accumulate ", s$accumulate, "\n", sep = "")
    rs <- m$resources
    if (nrow(rs) > 0L) {
      cat("  Resources:  ", paste0(rs$name, ifelse(rs$kind == "shared", " (shared value)", ""),
                                  collapse = ", "),
          if (s$constrained) "; shared by the patients of each strategy" else
            "; not constrained", "\n", sep = "")
    } else if (s$constrained) {
      cat("  Resources:  none; constrained (the events of all the patients of a strategy in ",
          "time order)\n", sep = "")
    }
    cat("  Discount:   costs ", 100 * s$discount_costs, "%, effects ",
        100 * s$discount_effects, "% (continuous)\n", sep = "")
  } else if (!tree) {
    cat("  Cycles:     ", s$n_cycles, " of ", format(s$cycle_length, digits = 4),
        if (identical(s$cycle_length, 1)) " year" else " years",
        " (horizon ", format(.pex_horizon_years(s), digits = 4), " years)\n",
        sep = "")
    cat("  Discount:   costs ", 100 * s$discount_costs, "%, effects ",
        100 * s$discount_effects, "% (", s$discount_timing,
        if (.pex_discount_by_year(s)) " of each year" else " of cycle", "); correction: ",
        s$correction, "\n", sep = "")
  }
  len <- if (des || tree) integer() else .pex_tracked_states(m)
  tracked <- which(len > 1L)
  if (length(tracked) > 0L) {
    cat("  Time in state: tracked for ",
        paste0(.pex_q(names(len)[tracked]), " (", len[tracked], " cycles)", collapse = ", "),
        "\n", sep = "")
  }
  if (nrow(m$scenarios) > 0L) {
    cat("  Scenarios:  ", paste(unique(m$scenarios$scenario), collapse = ", "), "\n")
  }
  n_sub <- nrow(m$subgroups)
  if (n_sub > 0L) {
    cat("  Subgroups:  ", n_sub,
        if (all(.pex_blank_weight(m$subgroups$weight))) "(equal weights)" else "(weighted)", "\n")
  }
  n_obs <- if (tree) 0L else nrow(m$observed)
  if (n_obs > 0L) {
    cat("  Observed survival: ", n_obs, if (n_obs == 1L) " point" else " points",
        " to compare with the model\n", sep = "")
  }
  n_groups <- length(unique(m$parameter_groups$group))
  if (n_groups > 0L) cat("  Parameter groups: ", n_groups, " for the EVPPI\n", sep = "")
  n_years <- length(unique(m$budget$year[!is.na(m$budget$year)]))
  if (n_years > 0L) {
    cat("  Budget table: ", n_years, if (n_years == 1L) " year" else " years",
        " of people starting the strategies\n", sep = "")
  }
  n_targets <- nrow(m$calibration_targets)
  n_calibrated <- nrow(m$calibration_parameters)
  if (!tree && n_targets + n_calibrated > 0L) {
    cat("  Calibration: ", n_targets, if (n_targets == 1L) " target, " else " targets, ",
        n_calibrated, if (n_calibrated == 1L) " parameter" else " parameters",
        " to calibrate\n", sep = "")
  }
  invisible(x)
}

# The line that comes with the warnings wherever they show (D67, D143): only
# the model can tell whether a warning is a mistake.
.pex_warnings_note <- paste("Read each warning in the light of the model: it may point to a",
                            "mistake or to something intended, and may or may not be harmless.")

#' @export
print.pex_checks <- function(x, ...) {
  # Checks with some of their columns, such as ch[, c("section", "message")],
  # print as the data frame they are.
  if (!all(c("severity", "section", "message") %in% names(x))) return(NextMethod())
  if (nrow(x) == 0L) {
    cat("No problems found.\n")
    return(invisible(x))
  }
  n_err <- sum(x$severity == "error")
  n_warn <- sum(x$severity == "warning")
  cat(n_err, " error", if (n_err != 1L) "s", " and ", n_warn, " warning",
      if (n_warn != 1L) "s", ":\n", sep = "")
  for (k in seq_len(nrow(x))) {
    cat(sprintf("  [%s] %s: %s\n", toupper(x$severity[k]), x$section[k],
                x$message[k]))
  }
  if (n_warn > 0L) cat(strwrap(.pex_warnings_note), sep = "\n")
  invisible(x)
}

#' @export
print.pex_checklist <- function(x, ...) {
  heading <- c("to do" = "To do", check = "To check", done = "Done")
  n <- vapply(names(heading), \(s) sum(x$status == s), 1L)
  cat("Checklist: ", n[["to do"]], " to do, ", n[["check"]], " to check, ", n[["done"]],
      " done\n", sep = "")
  for (s in names(heading)) {
    k <- which(x$status == s)
    if (length(k) == 0L) next
    cat("\n", heading[[s]], ":\n", sep = "")
    for (i in k) {
      cat(strwrap(paste0(x$item[i], " (", x$step[i], "): ", x$message[i]),
                  width = getOption("width") - 2L, indent = 2L, exdent = 4L), sep = "\n")
    }
  }
  invisible(x)
}

# Cost-effectiveness thresholds by country (D273): the values HTA bodies and
# governments state or use, checked in December 2026, with their sources.
.pex_thresholds <- data.frame(
  country = c("England", "Scotland", "Netherlands", "Netherlands", "Netherlands", "Ireland",
              "United States", "Japan", "Thailand", "Brazil", "Poland"),
  body = c("NICE", "SMC", "Zorginstituut Nederland", "Zorginstituut Nederland",
           "Zorginstituut Nederland", "HSE and NCPE", "ICER", "C2H", "HITAP and NHSO",
           "CONITEC", "AOTMiT"),
  case = c("Standard", "Standard (NICE's range)", "Burden of disease 0.1 to 0.4",
           "Burden of disease 0.41 to 0.7", "Burden of disease 0.71 to 1", "Medicines",
           "Health-benefit price benchmarks", "Standard", "Standard", "Reference value",
           "Statutory"),
  currency = c("GBP", "GBP", "EUR", "EUR", "EUR", "EUR", "USD", "JPY", "THB", "BRL", "PLN"),
  threshold = c(25000, 25000, 20000, 50000, 80000, 45000, 100000, 5000000, 160000, 40000, NA),
  upper = c(35000, 35000, NA, NA, NA, NA, 150000, NA, NA, 120000, NA),
  note = c(
    "From 2026; the upper end where other benefits or uncertainty justify it.",
    "SMC has no fixed threshold and refers to NICE's range.",
    "Reference values by proportional shortfall (burden of disease), not hard limits.",
    "Reference values by proportional shortfall (burden of disease), not hard limits.",
    "Reference values by proportional shortfall (burden of disease), not hard limits.",
    paste("Used in agreements with industry before 2021 (with 20,000 for some technologies);",
          "the 2021 agreement names no threshold."),
    "A range of prices per QALY, from the lower to the upper benchmark.",
    "Prices are adjusted above it; higher values apply to some products (see the guideline).",
    "Unchanged since 2013.",
    paste("One GDP per capita in 2022, updated with it; up to three times for rare or severe",
          "diseases and children."),
    paste("Three times GDP per capita, its value set by each announcement of Statistics",
          "Poland: set the current value.")),
  source = c(
    "NICE health technology evaluations manual (2022, reviewed March 2026).",
    "SMC, Guidance to submitting companies (October 2026), section 6.11.",
    "Zorginstituut Nederland, Cost-effectiveness in practice (2015).",
    "Zorginstituut Nederland, Cost-effectiveness in practice (2015).",
    "Zorginstituut Nederland, Cost-effectiveness in practice (2015).",
    paste("McCullagh et al., PharmacoEconomics Open (2021); Expanding health technology",
          "assessment towards broader value: Ireland as a case study, IJTAHC."),
    "ICER, 2023-2026 Value Assessment Framework.",
    "C2H, Guideline for cost-effectiveness evaluations (version 2.0, 2019).",
    "HITAP; Thai National List of Essential Medicines decisions (2013 onwards).",
    "CONITEC, final recommendations on cost-effectiveness thresholds (2022).",
    "Refund Act of 12 May 2011, article 12; AOTMiT announcements."),
  stringsAsFactors = FALSE)

#' Cost-effectiveness thresholds by country
#'
#' The thresholds per QALY that HTA bodies and governments state or use
#' (D273), checked in December 2026 with their sources: a value, an upper
#' value where they give a range, and notes on how each is used. Thresholds
#' change and are rarely hard limits: check the current document before a
#' submission. Poland's is a rule, three times GDP per capita, whose current
#' value is set by announcements of Statistics Poland, so it has none here.
#'
#' @param country Countries to list; by default all.
#'
#' @return A data frame with `country`, `body`, `case`, `currency`,
#'   `threshold`, `upper` (`NA` without a range), `note` and `source`.
#' @seealso [pex_hta_presets()], [pex_apply_preset()]
#' @export
#'
#' @examples
#' pex_thresholds()[, c("country", "case", "currency", "threshold", "upper")]
pex_thresholds <- function(country = NULL) {
  out <- .pex_thresholds
  if (!is.null(country)) {
    if (!is.character(country) || !all(country %in% out$country)) {
      stop("pex_thresholds(): 'country' must be among ",
           paste(.pex_q(unique(out$country)), collapse = ", "), ".", call. = FALSE)
    }
    out <- out[out$country %in% country, , drop = FALSE]
  }
  rownames(out) <- NULL
  out
}

# The edits of the model drawn with the mouse (D312). A state is added
# through the states grid's own path, so it gets what a state added there
# gets; a transition's formula is set in some strategies, adding its row where
# there is none.
.pex_add_state <- function(model, name, dead = FALSE) {
  st <- model$states
  rows <- data.frame(.id = c(paste0("r", seq_len(nrow(st))), ""), name = c(st$name, name),
                     description = c(st$description, ""), initial = c(st$initial, 0),
                     dead = c(st$dead, isTRUE(dead)),
                     max_cycle_in_state = c(st$max_cycle_in_state, NA),
                     stringsAsFactors = FALSE)
  out <- .pex_grid_set(model, "states", rows)
  if (!is.null(out$error)) stop(out$error, call. = FALSE)
  out$model
}

.pex_set_transition <- function(model, from, to, strategies, expression) {
  x <- unclass(model)
  tr <- x$transitions
  for (s in strategies) {
    k <- which(tr$strategy == s & tr$from == from & tr$to == to)
    if (length(k) > 0L) {
      tr$expression[k] <- expression
    } else {
      tr <- rbind(tr, data.frame(strategy = s, from = from, to = to, expression = expression,
                                 stringsAsFactors = FALSE))
    }
  }
  x$transitions <- tr
  .pex_as_model(x)
}
