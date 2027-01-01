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
  # The Present page as the modeller designs it (items 218, 238, 239): its
  # texts, inputs, buttons and questions, in order.
  present = list(kind = "", name = "", label = "", min = NA_real_, max = NA_real_,
                 step = NA_real_, choices = ""),
  # The value dossier's parts as the modeller writes them (item 256): a row
  # per part, in order.
  dossier = list(part = "", name = "", text = ""),
  front = list(strategy = "", node = "", parent = "", probability = "", state = "",
               description = ""),
  # Parameters' fields linked to cells of a workbook (survey D19).
  cell_links = list(parameter = "", field = "value", cell = ""),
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
  # `better`: whether fewer or more of an outcome of kind "other" are
  # better, to compare it in its own units (L34); empty for none.
  outcomes = list(variable = "", kind = "cost", accrual = "ongoing", description = "",
                  perspective = "payer", better = ""),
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
#'   \eqn{\tau > a}. A simulation (D413) discounts each value at its time
#'   by the same factors: those counted over time by their integral, those
#'   counted per cycle cycle by cycle.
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
#'   `FALSE` (the default) simulates the patients one after another, so a
#'   model with resources is refused: each patient would find free every unit
#'   the patients before gave back, and a shared value would keep its starting
#'   value (D392).
#' @param event_streams `TRUE` gives each event of a simulation random numbers
#'   of its own for each patient, the same in every strategy (D397): a
#'   patient's reactions to an event draw from that event's stream, so that a
#'   wait for a resource, or a strategy that changes the order of a patient's
#'   events, changes no other event's numbers, and the strategies keep common
#'   random numbers. The first events' draws, and the patients' and
#'   strategies' items, are drawn as without it. `FALSE` (the default) draws a
#'   patient's reactions from one stream, in the order they happen. A
#'   constrained model that draws in its reactions needs it (or the draws in
#'   patient items, or seeded), and warns without it.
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
#'   `previous_time`, `get_event()`, `next_event_time()` and the times that
#'   formulas schedule or set as the start of an outcome's cycles are times
#'   since the patient arrived. On the analysis's clock the patient's events
#'   happen that much later: results are discounted from the start of the
#'   analysis and given by its years, and patients who share resources meet
#'   on it. Survival and the share of patients in each state are given by
#'   the time since arrival. Values must accumulate forward from each event
#'   (`accumulate`).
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
#' @param population_shares `NA` (none) or, where `mortality_table` (and
#'   `utility_norms`) have a second key, such as sex, the cohort's share in
#'   each value of the key at the start, as `"key: share"` pairs separated
#'   by `;`, each share a number or a formula of the parameters, such as
#'   `"1: share_men; 2: 1 - share_men"`, adding up to 1 (D393). The shares
#'   follow those still alive: each group dies by its own table, so the
#'   cohort's risk of death in a cycle is that of the mix of the groups'
#'   survivors, and its utility norm the groups' norms weighted by their
#'   shares of the general population's time alive in the cycle. Utility
#'   norms with a second key need the risk of death by the same key.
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
                         patient_weight = NA, constrained = FALSE, event_streams = FALSE,
                         state_item = NA,
                         group_item = NA,
                         arrival = NA, mortality_table = NA, start_age = NA,
                         utility_norms = NA, population_shares = NA,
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
  if (!is.logical(event_streams) || length(event_streams) != 1L || is.na(event_streams)) {
    stop("pex_settings(): 'event_streams' must be TRUE or FALSE.", call. = FALSE)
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
  if (length(population_shares) != 1L || !is.atomic(population_shares) ||
      !(is.na(population_shares) || is.character(population_shares))) {
    stop("pex_settings(): 'population_shares' must be NA or text such as ",
         "\"1: share_men; 2: 1 - share_men\".", call. = FALSE)
  }
  if (is.na(population_shares) || !nzchar(trimws(population_shares))) {
    population_shares <- NA_character_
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
    event_streams = event_streams,
    state_item = .pex_utf8(state_item),
    group_item = .pex_utf8(group_item),
    arrival = .pex_utf8(arrival),
    mortality_table = .pex_utf8(trimws(mortality_table)),
    start_age = .pex_utf8(start_age),
    utility_norms = .pex_utf8(trimws(utility_norms)),
    population_shares = .pex_utf8(trimws(population_shares)),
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
    c2h = c(0, 0.04), green_book = numeric(0), hiqa = c(0, 0.03, 0.05, 0.1),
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
    paste("TLV, General guidelines for subsidy and pricing of medicines, version 1 (decided",
          "11 June 2026, applied from 1 October 2026, replacing TLVAR 2003:2), point 28: 3% a",
          "year on costs and health effects, which may be varied in sensitivity analyses (0%",
          "and 5% here, as TLVAR 2003:2 named). No stated threshold."),
    paste("C2H, Guideline for cost-effectiveness evaluation for the Central Social Insurance",
          "Medical Council (2026 edition, approved on 16 January 2026), sections 12.2 and 12.3:",
          "2% a year on costs and effects, varied alike from 0% to 4%. Prices are adjusted",
          "above 5 million JPY per QALY (the value set), with steps at 7.5 and 10 million",
          "(7.5, 11.25 and 15 million where special consideration applies)."),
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
#' which falls after 40 and 75 years, give the model `discount_after` and the
#' later rates (D249, D261; a simulation too, D413). The Green Book (2026) no
#' longer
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
  # Rates that fall after some years (D249, D261), in simulations too (D413).
  after <- row$after_years[[1L]]
  if (length(after) == 0L) {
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

# The highest threshold of the acceptability curves that shows the model's
# threshold: `wtp_max` when it reaches the threshold, otherwise a round
# number at least twice the threshold (curves that stopped at the default
# 100,000 hid a threshold of 200,000). Used by the builder's models and when
# the threshold is changed in the app; a model opened keeps its own.
.pex_curves_max <- function(wtp, wtp_max = 100000) {
  if (!is.numeric(wtp) || length(wtp) != 1L || !is.finite(wtp) || wtp <= 0) return(wtp_max)
  if (is.numeric(wtp_max) && length(wtp_max) == 1L && is.finite(wtp_max) && wtp_max >= wtp) {
    return(wtp_max)
  }
  max(pretty(c(0, 2 * wtp)))
}

# Text with a decimal comma read as a number (item 135): with the mark ",", a
# comma in text that has no point becomes a point, so "0,5" is 0.5 and "0.5"
# stays 0.5; text with both marks, as "1.234,5", is no number.
.pex_decimal_text <- function(x, mark = ".") {
  if (!identical(mark, ",") || !is.character(x)) return(x)
  both <- grepl(",", x, fixed = TRUE) & grepl(".", x, fixed = TRUE)
  # A point between groups of three digits, as in 1.500, may be a thousands
  # separator with a decimal comma: no number, rather than 1.5 (D417).
  grouped <- grepl("^[-+]?[1-9][0-9]{0,2}([.][0-9]{3})+$", trimws(x))
  out <- sub(",", ".", x, fixed = TRUE)
  out[both | grouped] <- "not a number"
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
#'   table of their own, read by `lookup(table, x, by)` with an exact `by`. A
#'   simulation's items and reactions read tables too (survey C38), such as
#'   the minutes between places from [pex_travel_table()], for patients who
#'   move during a run.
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
#' @param present The Present page as the modeller designs it (items 218,
#'   238, 239), changing no result: a row per element, in order, with `kind`
#'   `"text"` (a paragraph, `label`), `"input"` (a slider of the parameter
#'   `name`, labelled `label`, from `min` to `max` in steps of `step`, blank
#'   for its DSA range), `"button"` (`name` `"psa"` runs a PSA of `max`
#'   samples, 500 by default; any other `name` applies that scenario) or
#'   `"question"` (a question for stakeholders, `label`, answered in a box or,
#'   with `choices` separated by `;`, by choosing; the answers are saved to a
#'   file). A link to the page alone opens it without the build pages.
#' @param dossier The value dossier's parts as the modeller writes them (item
#'   256), changing no result: a row per part, in order, with `part`, `name`
#'   (a heading of one's own, or an input's parameter) and `text`; see
#'   [pex_dossier()].
#' @param front A Markov model's tree in front as [pex_tree_front()] joined it
#'   (survey L13), drawn by [pex_diagram_svg()] and changing no result: a row
#'   per strategy and node, with `strategy`, `node`, `parent`, `probability`
#'   (as written), `state` (where an end node leads) and `description`.
#' @param cell_links Parameters' fields linked to cells of a workbook (survey
#'   D19), changing no result until [pex_update_from_xlsx()] reads them: a row
#'   per link, with `parameter`, `field` (`"value"`, `"se"`, `"min"`, `"max"`,
#'   `"dsa_low"` or `"dsa_high"`) and `cell` (such as `Inputs!C5`, or a name
#'   defined in the workbook).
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
#'   [pex_settings()]; `"join"` a batch, its `expression` the event each of
#'   its patients has when it is full, see `resources`),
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
#'   total costs under the payer's perspective (see [pex_settings()]). An
#'   outcome of kind `"other"` may have `better`, `"fewer"` or `"more"`, to
#'   compare the strategies in its own units with [pex_outcomes()] (L34).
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
#'   `"stock"` (survey C41) is a level the patients share, such as a tank, a
#'   waiting list or a budget, fed by an inflow and drained by an outflow in
#'   proportion to it (dx/dt = inflow - outflow x, exactly): `expression` gives
#'   its level at the start and `schedule` its flow, "inflow; outflow" per year
#'   (blank: none), on a clock in years; in reactions to events `stock_level(s)`
#'   reads it, `stock_add(s, amount)` adds to it and `stock_flow(s, inflow,
#'   outflow)` changes its flow from then on, each giving the new level, and
#'   `time_to_stock(s, level)` gives the years until the flow alone takes it to
#'   `level` (`Inf` if never), for an event. A resource of kind `"batches"`
#'   (survey C31) gathers patients into batches that start when full:
#'   `expression` gives the patients in each batch, a whole number of at least
#'   1; a reaction's action `"join"`, with the batch as its target and an event
#'   as its `expression`, adds the patient, and when the batch holds its size
#'   each of its patients has that event at once, in the order they joined, and
#'   the batch is empty again (each goes on by itself from there). A resource of
#'   kind `"sessions"` (item 222) holds group sessions at set times:
#'   `expression` gives the places in each session, a whole number of at least
#'   1, and `schedule` the time between sessions and optionally the first
#'   session's time, such as `"0.25"` or `"0.25; 0.1"` (in years, or the
#'   simulation's unit of time); in a reaction, `book_session(g)` books the
#'   patient a place in the first session at or after the current time that has
#'   one free, and returns that session's time, for an event of the session, so
#'   that the patients of a session are seen together. It needs `constrained`.
#'   `seize(r, priority)` gives the patient a priority in the queue, a whole
#'   number, lower numbers first (1 before 2). A resource of units with
#'   `preempt` ticked (item 246) is pre-emptive: a patient who asks for a unit
#'   when none is free takes one from the patient using it with the lowest
#'   priority, if lower than the patient's own; that patient waits at the front
#'   of its priority and, given a unit, goes on for the time it still needed.
#'   The event whose reactions release the resource (one event) is the end of a
#'   use, and it must be set ahead when the unit is taken. It needs
#'   `constrained`.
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
                      expected = NULL, dossier = NULL, cell_links = NULL, front = NULL) {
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
    review_notes = review_notes, functions = functions, present = present, dossier = dossier,
    front = front, cell_links = cell_links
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
