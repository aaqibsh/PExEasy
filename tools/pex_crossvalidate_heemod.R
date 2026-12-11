# Cross-validation of the PEx Easy engine against heemod.
#
# A development check, not a package test: heemod is not a dependency of
# WARDEN. The same models are built in both packages and the discounted costs
# and QALYs per person are compared. Run from the package root, with heemod
# installed:
#
#   Rscript tools/pex_crossvalidate_heemod.R

suppressMessages({
  devtools::load_all(quiet = TRUE)
  library(heemod)
})

tolerance <- 1e-9

check <- function(label, pex_model, heemod_result) {
  ours <- pex_run(pex_model)$summary
  theirs <- heemod_result$run_model
  theirs <- theirs[match(ours$strategy, theirs$.strategy_names), ]
  cost_diff <- max(abs(ours$cost - theirs$cost / theirs$.n_indiv) / abs(ours$cost))
  qaly_diff <- max(abs(ours$qaly - theirs$qaly / theirs$.n_indiv) / abs(ours$qaly))
  ok <- cost_diff < tolerance && qaly_diff < tolerance
  cat(sprintf("%-50s cost rel. diff %.1e, QALY rel. diff %.1e: %s\n", label,
              cost_diff, qaly_diff, if (ok) "OK" else "DIFFERENT"))
  invisible(ok)
}

# A three-state model with age-dependent mortality, a treatment effect on
# progression and strategy-specific costs, for a given cycle length.
pex_version <- function(cycle_length, n_cycles) {
  pex_model(
    name = "Cross-check",
    settings = pex_settings(cycle_length = cycle_length, n_cycles = n_cycles,
                            discount_costs = 0.035, discount_effects = 0.015,
                            discount_timing = "start", correction = "trapezoid",
                            comparator = "old"),
    states = data.frame(name = c("H", "S", "D"), initial = c(1, 0, 0),
                        dead = c(FALSE, FALSE, TRUE)),
    strategies = c("old", "new"),
    parameters = data.frame(name = c("p_hs", "hr"), value = c(0.05, 0.7)),
    calculations = data.frame(
      name = c("p_hs_cycle", "p_hd", "p_sd", "p_hs_new"),
      expression = c("rescale_prob(p_hs, 1, cycle_length)",
                     "rescale_prob(0.01 + 0.002 * time, 1, cycle_length)",
                     "rescale_prob(0.1 + 0.002 * time, 1, cycle_length)",
                     "apply_hr(p_hs_cycle, hr)")),
    transitions = data.frame(
      strategy = c(NA, "old", "new", NA, NA, NA, NA),
      from = c("H", "H", "H", "H", "S", "S", "D"),
      to = c("H", "S", "S", "D", "S", "D", "D"),
      expression = c("C", "p_hs_cycle", "p_hs_new", "p_hd", "C", "p_sd", "1")),
    state_values = data.frame(
      strategy = c(NA, NA, "old", "new", NA),
      state = c("H", "S", "H", "H", "S"),
      value = c("utility", "utility", "cost", "cost", "cost"),
      expression = c("0.9", "0.6", "500 * cycle_length",
                     "1500 * cycle_length", "3000 * cycle_length"))
  )
}

# heemod discounts with whole periods unless linear = TRUE; linear discounting
# by exact time is what PEx Easy does.
heemod_version <- function(cycle_length, n_cycles) {
  per_year <- 1 / cycle_length
  params <- define_parameters(
    h = cycle_length,
    time = (model_time - 1) * h,
    p_hs_cycle = 1 - (1 - 0.05)^h,
    p_hd = 1 - (1 - (0.01 + 0.002 * time))^h,
    p_sd = 1 - (1 - (0.1 + 0.002 * time))^h,
    p_hs_new = 1 - (1 - p_hs_cycle)^0.7
  )
  tm_old <- define_transition(state_names = c("H", "S", "D"),
                              C, p_hs_cycle, p_hd,
                              0, C, p_sd,
                              0, 0, 1)
  tm_new <- define_transition(state_names = c("H", "S", "D"),
                              C, p_hs_new, p_hd,
                              0, C, p_sd,
                              0, 0, 1)
  H <- define_state(
    cost = discount(dispatch_strategy(old = 500, new = 1500) * h, 0.035,
                    period = per_year, linear = TRUE),
    qaly = discount(0.9 * h, 0.015, period = per_year, linear = TRUE))
  S <- define_state(
    cost = discount(3000 * h, 0.035, period = per_year, linear = TRUE),
    qaly = discount(0.6 * h, 0.015, period = per_year, linear = TRUE))
  D <- define_state(cost = 0, qaly = 0)
  run_model(old = define_strategy(transition = tm_old, H = H, S = S, D = D),
            new = define_strategy(transition = tm_new, H = H, S = S, D = D),
            parameters = params, cycles = n_cycles, cost = cost, effect = qaly,
            method = "life-table", init = c(1000, 0, 0))
}

results <- c(
  check("Annual cycles, 40 years, time-dependent",
        pex_version(1, 40), heemod_version(1, 40)),
  check("Monthly cycles, 20 years, time-dependent",
        pex_version(1 / 12, 240), heemod_version(1 / 12, 240))
)
if (!all(results)) stop("PEx Easy and heemod results differ.")
cat("All cross-checks agree.\n")
