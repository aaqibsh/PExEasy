# Continuous values between the events of a simulation (item 145, combined
# discrete and continuous simulation): a value, such as a biomarker, that
# changes over time by a linear, exponential or logistic law whose rate events
# can change, its level at a time, its mean over a time, and the time it
# reaches a threshold, which a reaction schedules as an event.

#' Continuous values between events
#'
#' Functions of a value that changes continuously, such as a biomarker,
#' usable in simulation formulas: the value is kept at each event with its
#' rate, and between events follows its law. `level_at()` gives its level `t`
#' years on, `mean_level()` its mean over those years (to count it over the
#' time to the next event) and `time_to_level()` the years it takes to reach
#' `level` (`Inf` if it never does), which a reaction schedules as an event:
#' a treatment that changes the rate then moves the event with
#' `change_time`. A level the patients share, such as a tank or a waiting
#' list, with an inflow and an outflow, is a resource of kind `"stock"`
#' ([pex_model()]). Laws: `"linear"`, x(t) = x0 + rate t; `"exponential"`,
#' x(t) =
#' x0 exp(rate t), x0 above 0; `"logistic"`, rising (rate above 0) or falling
#' towards `top` or 0, x0 between 0 and `top`.
#'
#' @param x0 The value now.
#' @param rate Its rate of change per year (for the exponential and logistic
#'   laws, the relative rate).
#' @param t Years from now.
#' @param level The level to reach.
#' @param law `"linear"`, `"exponential"` or `"logistic"`.
#' @param top The logistic law's upper limit.
#'
#' @return Numbers, as many as the longest argument.
#' @examples
#' # eGFR of 60 falling 3 a year: below 15 in 15 years.
#' time_to_level(60, -3, 15)
#' level_at(60, -3, 5)
#' mean_level(60, -3, 5)
#' @export
level_at <- function(x0, rate, t, law = "linear", top = NA) {
  .pex_law_check(law, "level_at")
  n <- max(length(x0), length(rate), length(t))
  x0 <- rep_len(x0, n)
  rate <- rep_len(rate, n)
  t <- rep_len(t, n)
  switch(law,
    linear = x0 + rate * t,
    exponential = x0 * exp(rate * t),
    logistic = {
      top <- rep_len(top, n)
      top / (1 + (top / x0 - 1) * exp(-rate * t))
    })
}

#' @rdname level_at
#' @export
time_to_level <- function(x0, rate, level, law = "linear", top = NA) {
  .pex_law_check(law, "time_to_level")
  n <- max(length(x0), length(rate), length(level))
  x0 <- rep_len(x0, n)
  rate <- rep_len(rate, n)
  level <- rep_len(level, n)
  t <- switch(law,
    linear = (level - x0) / rate,
    exponential = log(level / x0) / rate,
    logistic = {
      top <- rep_len(top, n)
      -log((top / level - 1) / (top / x0 - 1)) / rate
    })
  t[level == x0] <- 0
  t[!is.finite(t) | t < 0] <- Inf
  t[level == x0] <- 0
  t
}

#' @rdname level_at
#' @export
mean_level <- function(x0, rate, t, law = "linear", top = NA) {
  .pex_law_check(law, "mean_level")
  n <- max(length(x0), length(rate), length(t))
  x0 <- rep_len(x0, n)
  rate <- rep_len(rate, n)
  t <- rep_len(t, n)
  rt <- rate * t
  out <- switch(law,
    linear = x0 + rate * t / 2,
    exponential = ifelse(abs(rt) < 1e-10, x0, x0 * expm1(rt) / rt),
    logistic = {
      top <- rep_len(top, n)
      c0 <- top / x0 - 1
      ifelse(abs(rt) < 1e-10, x0, top * (1 + log((1 + c0 * exp(-rt)) / (1 + c0)) / rt))
    })
  out[t == 0] <- x0[t == 0]
  out
}

.pex_law_check <- function(law, fn) {
  if (!(is.character(law) && length(law) == 1L &&
        law %in% c("linear", "exponential", "logistic"))) {
    stop(fn, "(): law must be \"linear\", \"exponential\" or \"logistic\".", call. = FALSE)
  }
  invisible(NULL)
}

# An illustrative simulation with made-up inputs of a value that changes
# continuously (item 145): each patient's eGFR falls along a straight line, at
# a slope of their own that the new drug slows; dialysis starts when it
# reaches 15, at the time time_to_level() gives, and an acute kidney injury
# drops it by 5 and brings dialysis forward. Each patient's starting eGFR,
# slope and death from other causes are run items, one value per patient, so
# they are the same in both strategies.
.pex_example_ckd_sim <- function() {
  pv <- c(egfr_mean = 45, egfr_sd = 8, slope_mean = -3, slope_sd = 1, slope_ratio = 0.6,
          threshold = 15, aki_rate = 0.08, aki_drop = 5, mortality = 0.04, mortality_rrt = 0.15,
          u_ckd = 0.8, u_rrt = 0.6, c_ckd = 2000, c_drug = 1500, c_aki = 4000, c_rrt = 30000,
          horizon = 20)
  new <- "strategy == \"new_drug\""
  pex_model(
    type = "des",
    name = "Kidney disease: eGFR that falls continuously (illustrative)",
    description = paste(
      "An illustrative simulation with made-up inputs of a value that changes between",
      "events: each patient's eGFR falls along a straight line at a slope of their own,",
      "which the new drug slows by 40%. Dialysis starts when eGFR reaches 15, at the time",
      "time_to_level() gives; an acute kidney injury lowers eGFR by 5 and brings dialysis",
      "forward. Patients on dialysis have a higher risk of death."),
    settings = pex_settings(discount_costs = 0.035, discount_effects = 0.035,
                            comparator = "standard_care", patients = 1000L),
    strategies = data.frame(name = c("standard_care", "new_drug"),
                            description = c("Standard care", "New drug")),
    parameters = data.frame(
      name = names(pv),
      description = c("Mean eGFR at the start", "Standard deviation of eGFR at the start",
                      "Mean change of eGFR per year", "Standard deviation of the change",
                      "Ratio of the change with the new drug", "eGFR at which dialysis starts",
                      "Acute kidney injuries per year", "Fall of eGFR at an acute kidney injury",
                      "Rate of death before dialysis, per year",
                      "Rate of death on dialysis, per year", "Utility before dialysis",
                      "Utility on dialysis", "Cost of care per year before dialysis",
                      "Cost of the new drug per year", "Cost of an acute kidney injury",
                      "Cost of dialysis per year", "Time horizon, years"),
      value = unname(pv),
      dist = c("fixed", "fixed", "normal", "fixed", "lognormal", "fixed", "gamma", "gamma",
               "fixed", "gamma", "beta", "beta", "gamma", "fixed", "gamma", "gamma", "fixed"),
      se = c(NA, NA, 0.3, NA, 0.08, NA, 0.01, 1, NA, 0.02, 0.03, 0.04, 200, NA, 400, 3000, NA)),
    items = data.frame(
      name = c("egfr_start", "slope_base", "time_death", "egfr", "slope", "since", "on_rrt",
               "q", "c_year", "c_event", "egfr_at_rrt"),
      description = c("Each patient's eGFR at the start", "Each patient's change per year",
                      "Each patient's time to death before dialysis",
                      "eGFR at the last update", "Change of eGFR per year",
                      "Time of the last update of eGFR", "On dialysis", "Utility",
                      "Cost per year", "Cost at an event", "eGFR when dialysis starts"),
      level = c("run", "run", "run", rep("patient_strategy", 8L)),
      expression = c(
        "pmax(rnorm(patients, egfr_mean, egfr_sd), threshold + 1)",
        "pmin(rnorm(patients, slope_mean, slope_sd), -0.1)",
        "rexp(patients, mortality)",
        "egfr_start[patient]",
        paste0("slope_base[patient] * (if (", new, ") slope_ratio else 1)"),
        "0", "FALSE", "u_ckd", paste0("c_ckd + (if (", new, ") c_drug else 0)"), "0", "NA"),
      output = c(rep(FALSE, 10L), TRUE)),
    events = data.frame(name = c("start", "aki", "dialysis", "death", "horizon_end"),
                        description = c("Start", "Acute kidney injury", "Dialysis starts",
                                        "Death", "End of the time horizon")),
    reactions = data.frame(
      event = c(rep("", 5L), rep("aki", 5L), rep("dialysis", 9L), "death", "horizon_end"),
      action = c(rep("schedule", 5L), "set", "set", "set", "change_time", "schedule",
                 rep("set", 7L), "remove", "change_time", "end", "end"),
      target = c("start", "aki", "dialysis", "death", "horizon_end",
                 "egfr", "since", "c_event", "dialysis", "aki",
                 "egfr_at_rrt", "egfr", "since", "slope", "on_rrt", "q", "c_year", "aki", "death",
                 "", ""),
      expression = c(
        "0", "rexp(1, aki_rate)", "time_to_level(egfr, slope, threshold)", "time_death[patient]",
        "horizon",
        "level_at(egfr, slope, time - since) - aki_drop", "time", "c_aki",
        "time + time_to_level(egfr, slope, threshold)", "time + rexp(1, aki_rate)",
        "level_at(egfr, slope, time - since)", "threshold", "time", "0", "TRUE", "u_rrt",
        "c_rrt", "", "min(get_event(\"death\"), time + rexp(1, mortality_rrt))", "", ""),
      condition = c(rep("", 5L), rep("!on_rrt", 5L), rep("", 11L))),
    outcomes = data.frame(variable = c("q", "c_year", "c_event"),
                          kind = c("qaly", "cost", "cost"),
                          accrual = c("ongoing", "ongoing", "instant"),
                          description = c("QALYs", "Costs of care, the drug and dialysis",
                                          "Costs of acute kidney injuries")),
    scenarios = data.frame(
      scenario = c("Smaller effect (ratio 0.8)", "Dialysis at an eGFR of 10"),
      input = c("slope_ratio", "threshold"), value = c(0.8, 10))
  )
}

# Stocks with a flow (survey C41, D408): a level the patients of a strategy
# share, such as a tank, a waiting list or a budget, fed by an inflow and
# drained by an outflow in proportion to it, dx/dt = a - b x, which
# reactions change by an amount (stock_add()) or give another flow
# (stock_flow()). Its value holds the level at the time `at` of its last
# change and its flow; between changes it follows the flow exactly.

# A stock's level at the start, its formula's value: one finite number.
.pex_stock_start <- function(v, name) {
  if (!(is.numeric(v) && length(v) == 1L && is.finite(v))) {
    stop("Resource '", name, "': the stock's level at the start must be one finite number.",
         call. = FALSE)
  }
  v
}

# The level `dt` years after it was `x0`, under the flow a - b x.
.pex_stock_path <- function(x0, a, b, dt) {
  if (b == 0) return(x0 + a * dt)
  e <- a / b
  e + (x0 - e) * exp(-b * dt)
}

# The years from the level x until the flow a - b x takes it to `level`;
# Inf if it never does.
.pex_stock_time_to <- function(x, a, b, level) {
  if (x == level) return(0)
  t <- if (b == 0) {
    if (a == 0) Inf else (level - x) / a
  } else {
    e <- a / b
    r <- if (x == e) NA_real_ else (level - e) / (x - e)
    if (isTRUE(r > 0)) -log(r) / b else Inf
  }
  if (is.finite(t) && t >= 0) t else Inf
}

.pex_stock_level <- function(stock, now) {
  s <- stock$value()
  .pex_stock_path(s$level, s$inflow, s$outflow, now - s$at)
}

.pex_stock_add <- function(stock, amount, now) {
  if (!(is.numeric(amount) && length(amount) == 1L && is.finite(amount))) {
    stop("stock_add(): the amount must be one finite number.", call. = FALSE)
  }
  s <- stock$value()
  s$level <- .pex_stock_path(s$level, s$inflow, s$outflow, now - s$at) + amount
  s$at <- now
  stock$modify(s)
  s$level
}

.pex_stock_flow <- function(stock, inflow, outflow, now) {
  ok <- function(v) is.numeric(v) && length(v) == 1L && is.finite(v)
  if (!ok(inflow) || !ok(outflow)) {
    stop("stock_flow(): the inflow and the outflow rate must each be one finite number.",
         call. = FALSE)
  }
  s <- stock$value()
  s$level <- .pex_stock_path(s$level, s$inflow, s$outflow, now - s$at)
  s$at <- now
  s$inflow <- inflow
  s$outflow <- outflow
  stock$modify(s)
  s$level
}

.pex_stock_time <- function(stock, level, now) {
  if (!(is.numeric(level) && length(level) == 1L && is.finite(level))) {
    stop("time_to_stock(): the level must be one finite number.", call. = FALSE)
  }
  s <- stock$value()
  x <- .pex_stock_path(s$level, s$inflow, s$outflow, now - s$at)
  .pex_stock_time_to(x, s$inflow, s$outflow, level)
}
