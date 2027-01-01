# Cross-validation of PExEasy against published results, WARDEN's DES engine
# and other HEOR R packages.
#
# A development check, not a package test: heemod, hesim, dampack, BCEA, mgcv,
# voi, flexsurvcure, numDeriv, IPDfromKM and rdecision are not dependencies of
# PExEasy, and Guyot's code is read from survHE's source package on CRAN. Each
# section runs only when its packages are installed. The comparisons are
# written to vignettes/articles/pexeasy-validation.csv, which the validation
# article shows; the key reference numbers are also in the package tests. Run
# from the root of the package:
#
#   Rscript tools/pex_crossvalidate.R

suppressMessages(devtools::load_all(quiet = TRUE))

# One row per compared number. `allowed` is the largest difference that still
# counts as agreement: half the last published digit for published numbers,
# floating-point error for exact comparisons, n_se standard errors of the
# difference for every number that depends on chance (see n_se), for curves
# fitted to data what two optimisers stopping near the same maximum can differ by
# (1e-5 for estimates, 0.01% for standard errors, 1e-6 for log-likelihoods;
# 0.001 for a cure fraction that falls towards 0), and for patient data
# rebuilt from published curves the reconstruction errors that Guyot et al.
# (2012) report. A threshold that rdecision finds by bisection is allowed the
# tolerance of its search, Evans et al.'s (1997) ICERs 5%, and the published
# numbers that rdecision's Markov vignettes test with wider tolerances than
# their digits those tolerances (see rdecision).
compare <- function(check, source, model, quantity, strategy, pex, reference,
                    allowed) {
  data.frame(check = check, source = source, model = model,
             quantity = quantity, strategy = strategy, pex = pex,
             reference = reference, difference = pex - reference,
             allowed = allowed, agree = abs(pex - reference) <= allowed)
}
exact <- function(x) 1e-9 * pmax(1, abs(x))
# Numbers that depend on chance (a simulation's averages, a PSA's summaries,
# Monte Carlo estimates of the EVPI, EVPPI and EVSI, each compared with an
# exact value or another package's estimate) agree within n_se standard errors
# of their difference. The article judges about 280 of them together: with 3,
# about one of them would differ by more by chance in most runs; with 4, the
# chance that any does is at most about 2% (Bonferroni), however they depend
# on one another. The estimates of two regressions of the same samples differ
# by method, not by chance, and keep their tolerance of two of PExEasy's
# standard errors (dampack's and voi's EVPPI).
n_se <- 4
has <- function(...) {
  all(vapply(c(...), requireNamespace, logical(1), quietly = TRUE))
}
version_of <- function(pkg) paste(pkg, utils::packageVersion(pkg))
icer_of <- function(s, effect) {
  (s$cost[2] - s$cost[1]) / (s[[effect]][2] - s[[effect]][1])
}

checks <- list()

# Published results ---------------------------------------------------------------

hiv_res <- pex_run(pex_example("hiv"))
thr_res <- pex_run(pex_example("thr"))
hiv <- hiv_res$summary
thr <- thr_res$summary
checks$published <- rbind(
  compare("published", "Briggs et al. (2006)", "HIV", "ICER per life year",
          "Combination", icer_of(hiv, "ly"), 6276, 0.5),
  compare("published", "Briggs et al. (2006)", "THR", "ICER per QALY",
          "NP1", icer_of(thr, "qaly"), 2199, 0.5)
)

# The DARTH tutorial (Alarid-Escudero et al. 2023a, Tables 4 and 5) adds up
# the cohort at the 76 cycle boundaries 0 to 75, each discounted at its own
# time and weighted as in the tutorial's code: 1/3 at both ends, 2/3 at odd
# and 4/3 at even boundaries. In PExEasy: 76 cycles counted at their start,
# and a calculation `w` with the weight that multiplies every state value.
darth <- pex_example("sick_sicker")
darth$settings$n_cycles <- 76
darth$settings$correction <- "start"
darth$settings$discount_timing <- "start"
weight <- "ifelse(cycle == 1 | cycle == 76, 1/3, ifelse(cycle %% 2 == 0, 2/3, 4/3))"
darth$calculations <- rbind(darth$calculations, data.frame(
  name = "w", description = "Weight of the cycle boundary in the tutorial",
  expression = weight))
darth$state_values$expression <- paste0("(", darth$state_values$expression, ") * w")
darth <- pex_run(darth)$summary
darth_icers <- pex_icer(darth$cost, darth$qaly, darth$strategy)
darth_icers <- darth_icers[match(c("B", "AB"), darth_icers$strategy), ]
checks$darth <- rbind(
  compare("published", "Alarid-Escudero et al. (2023a)", "Sick-Sicker", "cost",
          darth$strategy, darth$cost, c(151580, 284805, 259100, 378875), 0.5),
  compare("published", "Alarid-Escudero et al. (2023a)", "Sick-Sicker", "QALYs",
          darth$strategy, darth$qaly, c(20.711, 21.499, 22.184, 23.137), 5e-4),
  compare("published", "Alarid-Escudero et al. (2023a)", "Sick-Sicker",
          "ICER per QALY", darth_icers$strategy, darth_icers$icer,
          c(72988, 125764), 0.5)
)

# WARDEN -------------------------------------------------------------------------

# The model of WARDEN's article "Example for a Markov Model": four states, two
# arms, 30 annual cycles, 3% discounting. WARDEN runs the cohort through its
# DES engine, one event per cycle; PExEasy counts each cycle at its start.
states <- c("S1", "S2", "S3", "Dead")
P <- list(noint = c(0.4, 0.3, 0.2, 0.1,  0.1, 0.4, 0.3, 0.2,
                    0.1, 0.1, 0.5, 0.3,  0, 0, 0, 1),
          int   = c(0.5, 0.3, 0.1, 0.1,  0.2, 0.4, 0.3, 0.1,
                    0.1, 0.2, 0.5, 0.2,  0, 0, 0, 1))
markov <- pex_model(
  name = "WARDEN Markov article",
  settings = pex_settings(n_cycles = 30, discount_costs = 0.03,
                          discount_effects = 0.03, correction = "start",
                          discount_timing = "start", comparator = "noint"),
  states = data.frame(name = states, initial = c(1, 0, 0, 0),
                      dead = states == "Dead"),
  strategies = names(P),
  transitions = data.frame(strategy = rep(names(P), each = 16),
                           from = rep(states, each = 4), to = states,
                           expression = as.character(unlist(P))),
  state_values = data.frame(
    strategy = rep(names(P), each = 8), state = states,
    value = rep(c("utility", "cost"), each = 4),
    expression = c("0.9", "0.75", "0.6", "0", "2000", "4000", "7000", "0",
                   "0.9", "0.75", "0.6", "0", "1000", "3000", "6000", "0"))
)
warden_pex <- pex_run(markov)$summary

# WARDEN adds up rewards continuously between events and discounts them
# continuously, so each cycle is discounted by its start-of-cycle factor times
# the integral of 1.03^-s over the cycle, (1 - 1/1.03) / log(1.03).
kappa <- (1 - 1 / 1.03) / log(1.03)

# WARDEN reads its inputs as expressions, evaluated for each arm and patient.
markov_inputs <- add_item(
  transition = matrix(if (arm == "noint") {
    c(0.4, 0.3, 0.2, 0.1, 0.1, 0.4, 0.3, 0.2, 0.1, 0.1, 0.5, 0.3, 0, 0, 0, 1)
  } else {
    c(0.5, 0.3, 0.1, 0.1, 0.2, 0.4, 0.3, 0.1, 0.1, 0.2, 0.5, 0.2, 0, 0, 0, 1)
  }, 4, byrow = TRUE),
  utility = c(0.9, 0.75, 0.6, 0),
  cost = if (arm == "noint") c(2000, 4000, 7000, 0) else c(1000, 3000, 6000, 0)
)
markov_events <- add_tte(arm = c("noint", "int"), evts = c("start", "cycle"),
                         input = { start <- 0; cycle <- 1 })

# Cohort in the DES engine, as in the article: one patient carries the trace,
# and each cycle event sets the rewards of the trace, then moves the trace on.
# Those rewards belong to the cycle that just ended, so WARDEN must add them up
# backwards (accum_backwards = TRUE).
cohort_inputs <- markov_inputs |>
  add_item(trace = c(1, 0, 0, 0), cycle_time = 0,
           q_default = trace %*% utility, c_default = trace %*% cost)
cohort_reactions <- add_reactevt(name_evt = "start", input = {
    new_event(list(cycle = curtime + 1))
  }) |>
  add_reactevt(name_evt = "cycle", input = {
    q_default <- trace %*% utility
    c_default <- trace %*% cost
    cycle_time <- cycle_time + 1
    trace <- trace %*% transition
    if (cycle_time == 30) {
      curtime <- Inf
    } else {
      new_event(list(cycle = curtime + 1))
    }
  })
cohort <- run_sim(
  npats = 1, n_sim = 1, psa_bool = FALSE, arm_list = c("noint", "int"),
  common_all_inputs = add_item(drc = 0.03, drq = 0.03),
  unique_pt_inputs = cohort_inputs, init_event_list = markov_events,
  evt_react_list = cohort_reactions, util_ongoing_list = "q_default",
  cost_ongoing_list = "c_default", accum_backwards = TRUE
)[[1]][[1]]
# WARDEN's engine is included in PExEasy, with a random number stream for each
# patient (inst/COPYRIGHTS gives its version and changes).
warden_source <- "WARDEN 2.0.6 run_sim(), included in PExEasy (a stream per patient)"
checks$warden_cohort <- rbind(
  compare("WARDEN cohort", warden_source, "WARDEN Markov article",
          "cost, undiscounted", warden_pex$strategy, warden_pex$cost_undisc,
          cohort$total_costs_undisc[warden_pex$strategy],
          exact(warden_pex$cost_undisc)),
  compare("WARDEN cohort", warden_source, "WARDEN Markov article",
          "QALYs, undiscounted", warden_pex$strategy, warden_pex$qaly_undisc,
          cohort$total_qalys_undisc[warden_pex$strategy],
          exact(warden_pex$qaly_undisc)),
  compare("WARDEN cohort", warden_source, "WARDEN Markov article",
          "cost, discounted continuously", warden_pex$strategy,
          warden_pex$cost * kappa, cohort$total_costs[warden_pex$strategy],
          exact(warden_pex$cost)),
  compare("WARDEN cohort", warden_source, "WARDEN Markov article",
          "QALYs, discounted continuously", warden_pex$strategy,
          warden_pex$qaly * kappa, cohort$total_qalys[warden_pex$strategy],
          exact(warden_pex$qaly))
)

# The same model as a microsimulation: each simulated person moves between
# states at random once a year until death or year 30. The means converge to
# the cohort results.
micro_inputs <- markov_inputs |>
  add_item(state = 1, cycle_time = 0, q_default = utility[1], c_default = cost[1])
micro_reactions <- add_reactevt(name_evt = "start", input = { NULL }) |>
  add_reactevt(name_evt = "cycle", input = {
    state <- draw_categorical(runif(1), transition[state, ])
    q_default <- utility[state]
    c_default <- cost[state]
    cycle_time <- cycle_time + 1
    if (state == 4 || cycle_time == 30) {
      curtime <- Inf
    } else {
      new_event(list(cycle = curtime + 1))
    }
  })
n_people <- 20000
micro <- run_sim(
  npats = n_people, n_sim = 1, psa_bool = FALSE, arm_list = c("noint", "int"),
  common_all_inputs = add_item(drc = 0.03, drq = 0.03),
  unique_pt_inputs = micro_inputs, init_event_list = markov_events,
  evt_react_list = micro_reactions, util_ongoing_list = "q_default",
  cost_ongoing_list = "c_default", seed = 1
)[[1]][[1]]
micro_totals <- stats::aggregate(
  cbind(costs, qalys, lys_undisc) ~ arm + pat_id,
  data = as.data.frame(micro$merged_df), FUN = sum)
micro_check <- function(column, quantity, pex) {
  x <- micro_totals[[column]]
  m <- tapply(x, micro_totals$arm, mean)[warden_pex$strategy]
  se <- tapply(x, micro_totals$arm, stats::sd)[warden_pex$strategy] / sqrt(n_people)
  compare("WARDEN microsimulation",
          paste0(warden_source, ", ", format(n_people, big.mark = ","), " people"),
          "WARDEN Markov article", quantity, warden_pex$strategy, pex,
          unname(m), unname(n_se * se))
}
checks$warden_micro <- rbind(
  micro_check("costs", "cost, discounted continuously", warden_pex$cost * kappa),
  micro_check("qalys", "QALYs, discounted continuously", warden_pex$qaly * kappa),
  micro_check("lys_undisc", "life years, undiscounted", warden_pex$ly_undisc)
)

# WARDEN: time spent in a state -----------------------------------------------------

# The Sick-Sicker model whose progression depends on the time spent Sick, as a
# microsimulation in which each person carries their own number of cycles in
# their state. As in the microsimulation above, each person moves once a year
# and is counted in the state they start the year in (correction "start");
# becoming Sick or dying adds a one-off cost or QALY loss at that time.
sst <- pex_example("sick_sicker_time")
sst$settings$correction <- "start"
sst_v <- .pex_base_values(sst)
sst_pex <- pex_run(sst)$summary
sst_no_entry <- sst
sst_no_entry$entry_values <- sst_no_entry$entry_values[0, ]
sst_ongoing <- pex_run(sst_no_entry)$summary
sst_probs <- function(state, k, arm) {
  v <- sst_v
  r2p <- function(r) 1 - exp(-r)
  p_HD <- r2p(v[["r_HD"]])
  p_S1D <- r2p(v[["r_HD"]] * v[["hr_S1"]])
  p_S2D <- r2p(v[["r_HD"]] * v[["hr_S2"]])
  p_HS1 <- r2p(v[["r_HS1"]])
  p_S1H <- r2p(v[["r_S1H"]])
  hr <- if (arm %in% c("B", "AB")) v[["hr_S1S2_trtB"]] else 1
  p_S1S2 <- r2p(hr * ((v[["r_S1S2_scale"]] * k)^v[["r_S1S2_shape"]] -
                        (v[["r_S1S2_scale"]] * (k - 1))^v[["r_S1S2_shape"]]))
  switch(state,
         c((1 - p_HD) * (1 - p_HS1), (1 - p_HD) * p_HS1, 0, p_HD),
         c((1 - p_S1D) * p_S1H, (1 - p_S1D) * (1 - p_S1H - p_S1S2), (1 - p_S1D) * p_S1S2,
           p_S1D),
         c(0, 0, 1 - p_S2D, p_S2D))
}
sst_utility <- function(state, arm) {
  v <- sst_v
  c(v[["u_H"]], if (arm %in% c("A", "AB")) v[["u_trtA"]] else v[["u_S1"]], v[["u_S2"]], 0)[state]
}
sst_cost <- function(state, arm) {
  v <- sst_v
  trt <- switch(arm, SoC = 0, A = v[["c_trtA"]], B = v[["c_trtB"]],
                AB = v[["c_trtA"]] + v[["c_trtB"]])
  c(v[["c_H"]], v[["c_S1"]] + trt, v[["c_S2"]] + trt, 0)[state]
}
sst_inputs <- add_item(state = 1, k = 1, cycle_time = 0, q_on = sst_utility(1, arm),
                       c_on = sst_cost(1, arm), q_inst = 0, c_inst = 0)
sst_events <- add_tte(arm = c("SoC", "A", "B", "AB"), evts = c("start", "cycle"),
                      input = { start <- 0; cycle <- 1 })
sst_reactions <- add_reactevt(name_evt = "start", input = { NULL }) |>
  add_reactevt(name_evt = "cycle", input = {
    new_state <- draw_categorical(runif(1), sst_probs(state, k, arm))
    becomes_sick <- new_state == 2 && state != 2
    q_inst <- -becomes_sick * sst_v[["du_HS1"]]
    c_inst <- becomes_sick * sst_v[["ic_HS1"]] + (new_state == 4) * sst_v[["ic_D"]]
    k <- if (new_state == state) k + 1 else 1
    state <- new_state
    cycle_time <- cycle_time + 1
    if (state == 4 || cycle_time == 75) {
      q_on <- 0
      c_on <- 0
      curtime <- Inf
    } else {
      q_on <- sst_utility(state, arm)
      c_on <- sst_cost(state, arm)
      new_event(list(cycle = curtime + 1))
    }
  })
sst_people <- 10000
sst_micro <- run_sim(
  npats = sst_people, n_sim = 1, psa_bool = FALSE, arm_list = c("SoC", "A", "B", "AB"),
  common_all_inputs = add_item(drc = 0.03, drq = 0.03),
  unique_pt_inputs = sst_inputs, init_event_list = sst_events,
  evt_react_list = sst_reactions, util_ongoing_list = "q_on", cost_ongoing_list = "c_on",
  util_instant_list = "q_inst", cost_instant_list = "c_inst", seed = 2
)[[1]][[1]]
sst_totals <- stats::aggregate(
  cbind(costs, qalys, costs_undisc, qalys_undisc, lys_undisc) ~ arm + pat_id,
  data = as.data.frame(sst_micro$merged_df), FUN = sum)
# Continuous discounting: a year of ongoing rewards gets kappa times the
# factor of its start, and a one-off reward at the end of a year (when people
# move) 1 / 1.03 times it.
sst_check <- function(column, quantity, pex) {
  x <- sst_totals[[column]]
  m <- tapply(x, sst_totals$arm, mean)[sst_pex$strategy]
  se <- tapply(x, sst_totals$arm, stats::sd)[sst_pex$strategy] / sqrt(sst_people)
  compare("WARDEN microsimulation, time in state",
          paste0(warden_source, ", ", format(sst_people, big.mark = ","), " people"),
          "Sick-Sicker, progression by time spent Sick", quantity, sst_pex$strategy, pex,
          unname(m), unname(n_se * se))
}
checks$warden_time_in_state <- rbind(
  sst_check("costs_undisc", "cost, undiscounted", sst_pex$cost_undisc),
  sst_check("qalys_undisc", "QALYs, undiscounted", sst_pex$qaly_undisc),
  sst_check("lys_undisc", "life years, undiscounted", sst_pex$ly_undisc),
  sst_check("costs", "cost, discounted continuously",
            kappa * sst_ongoing$cost + (sst_pex$cost - sst_ongoing$cost) / 1.03),
  sst_check("qalys", "QALYs, discounted continuously",
            kappa * sst_ongoing$qaly + (sst_pex$qaly - sst_ongoing$qaly) / 1.03)
)

# The partitioned survival example without its one-off cost of dying: heemod
# and hesim have no values on entering a state.
psm_model <- pex_example("cancer_psm")
psm_model$entry_values <- psm_model$entry_values[0, ]
psm_v <- stats::setNames(psm_model$parameters$value, psm_model$parameters$name)
psm_res <- pex_run(psm_model)
psm_label <- "Advanced cancer, partitioned survival (no one-off cost of dying)"

# WARDEN: patient-level simulations ------------------------------------------------

# WARDEN's vignette example_ssd as the vignette writes it, run by WARDEN, and
# the same model as PExEasy's example ssd_sim (D86): the same seeds give
# the same patients, so every number agrees exactly. `values` changes inputs
# by name, as a one-way run or a scenario does. run_sim() refuses to run when
# its caller holds a variable with one of its reserved names, so this
# function keeps its own names apart from WARDEN's.
ssd_vignette <- function(n_patients, values = list()) {
  p <- list(util.sick = 0.8, util.sicker = 0.5, cost.sick = 3000, cost.sicker = 7000,
            cost.int = 1000, coef_noint = log(0.2), coef_death = log(0.05),
            HR_int = 0.7, drc = 0.035, drq = 0.035)
  p[names(values)] <- values
  ca <- do.call(add_item, c(p, list(
    random_seed_sicker_i = quote(sample.int(100000, npats, replace = FALSE)),
    random_seed_death_i = quote(runif(npats)))))
  cp <- add_item(death = qexp(random_seed_death_i[i], exp(coef_death)))
  up <- add_item(fl.sick = 1, q_default = util.sick,
                 c_default = cost.sick + if (arm == "int") {cost.int} else {0})
  init <- add_tte(arm = c("noint", "int"), evts = c("sick", "sicker", "death"), input = {
    sick <- 0
    sicker <- draw_tte(1, dist = "exp", coef1 = coef_noint,
                       beta_tx = ifelse(arm == "int", HR_int, 1),
                       seed = random_seed_sicker_i[i])
  })
  react <- add_reactevt(name_evt = "sick", input = {}) |>
    add_reactevt(name_evt = "sicker", input = {
      q_default <- util.sicker
      c_default <- cost.sicker + if (arm == "int") {cost.int} else {0}
      fl.sick <- 0
      modify_event(c("death" = max(curtime + (get_event("death") - curtime) * 0.8,
                                   curtime)))
    }) |>
    add_reactevt(name_evt = "death", input = {
      q_default <- 0
      c_default <- 0
      curtime <- Inf
    })
  res <- NULL
  utils::capture.output(res <- suppressMessages(run_sim(
    npats = n_patients, n_sim = 1, psa_bool = FALSE, arm_list = c("int", "noint"),
    common_all_inputs = ca, common_pt_inputs = cp, unique_pt_inputs = up,
    init_event_list = init, evt_react_list = react, util_ongoing_list = "q_default",
    cost_ongoing_list = "c_default", ipd = 1)), type = "message")
  res[[1]][[1]]
}
ssd <- pex_example("ssd_sim")
ssd_n <- ssd$settings$patients
ssd_source <- paste0("WARDEN's vignette example_ssd, its own code, ",
                     format(ssd_n, big.mark = ","), " patients")
ssd_rows <- function(label, strategy, pex, ref, measures, source = ssd_source) {
  do.call(rbind, lapply(names(measures), function(q) {
    w <- measures[[q]]
    compare("WARDEN simulation", source, label, q, strategy, pex[[w[1]]],
            unname(ref[[w[2]]][strategy]), exact(pex[[w[1]]]))
  }))
}
ssd_base <- pex_run(ssd)$summary
ssd_all <- list(
  "cost, discounted" = c("cost", "total_costs"), "QALYs, discounted" = c("qaly", "total_qalys"),
  "life years, discounted" = c("ly", "total_lys"),
  "cost, undiscounted" = c("cost_undisc", "total_costs_undisc"),
  "QALYs, undiscounted" = c("qaly_undisc", "total_qalys_undisc"),
  "life years, undiscounted" = c("ly_undisc", "total_lys_undisc"))
ssd_two <- ssd_all[1:2]
checks$warden_ssd <- ssd_rows("example_ssd, base case", ssd_base$strategy, ssd_base,
                              ssd_vignette(ssd_n), ssd_all)
# One-way runs: each parameter at its low and high value, the others at their
# base values; scenarios: the vignette's two sets of changes.
dsa <- pex_run_dsa(ssd)$runs
checks$warden_ssd_dsa <- do.call(rbind, lapply(split(dsa, list(dsa$parameter, dsa$bound),
                                                     drop = TRUE), function(r) {
  ssd_rows(paste0("example_ssd, one-way: ", r$parameter[1], " ", r$bound[1], " (",
                  format(r$value[1], digits = 6), ")"),
           r$strategy, r, ssd_vignette(ssd_n, stats::setNames(list(r$value[1]), r$parameter[1])),
           ssd_two)
}))
scen <- pex_run_scenarios(ssd)$runs
checks$warden_ssd_scenarios <- do.call(rbind, lapply(setdiff(unique(scen$scenario), "Base case"),
                                                     function(s) {
  r <- scen[scen$scenario == s, ]
  ch <- ssd$scenarios[ssd$scenarios$scenario == s, ]
  values <- stats::setNames(as.list(as.numeric(ch$value)), ch$input)
  ssd_rows(paste0("example_ssd, ", s), r$strategy, r, ssd_vignette(ssd_n, values), ssd_two)
}))

# WARDEN's articles example_markov and inputs_selector, their own code, and
# PExEasy's examples markov_sim and ranges_sim: exact.
# WARDEN's article "Example for a Markov Model" with each cycle counted
# backward, as PExEasy corrected it (the base case; D45), run by WARDEN.
markov_vignette <- function() {
  ca <- add_item(max_n_cycles = 30, util1 = 0.9, util2 = 0.75, util3 = 0.6, util4 = 0,
                 cost1 = 1000, cost2 = 3000, cost3 = 6000, cost4 = 0, cost_int = 1000)
  up <- add_item(
    trace = c(1, 0, 0, 0),
    transition = if (arm == "noint") {
      matrix(c(0.4, 0.3, 0.2, 0.1, 0.1, 0.4, 0.3, 0.2, 0.1, 0.1, 0.5, 0.3, 0, 0, 0, 1),
             nrow = 4, byrow = TRUE)
    } else {
      matrix(c(0.5, 0.3, 0.1, 0.1, 0.2, 0.4, 0.3, 0.1, 0.1, 0.2, 0.5, 0.2, 0, 0, 0, 1),
             nrow = 4, byrow = TRUE)
    },
    cycle_time = 0,
    q_default = trace %*% c(util1, util2, util3, util4),
    c_default = if (arm == "noint") {
      trace %*% c(cost1 + cost_int, cost2 + cost_int, cost3 + cost_int, cost4)
    } else {
      trace %*% c(cost1, cost2, cost3, cost4)
    })
  init <- add_tte(arm = c("noint", "int"), evts = c("start", "cycle"), input = {
    start <- 0
    cycle <- 1
  })
  react <- add_reactevt(name_evt = "start", input = {
    new_event(list("cycle" = curtime + 1))
  }) |>
    add_reactevt(name_evt = "cycle", input = {
      q_default <- trace %*% c(util1, util2, util3, util4)
      c_default <- if (arm == "noint") {
        trace %*% c(cost1 + cost_int, cost2 + cost_int, cost3 + cost_int, cost4)
      } else {
        trace %*% c(cost1, cost2, cost3, cost4)
      }
      cycle_time <- cycle_time + 1
      trace <- trace %*% transition
      if (max_n_cycles == cycle_time) {
        curtime <- Inf
      } else {
        new_event(list("cycle" = curtime + 1))
      }
    })
  res <- NULL
  utils::capture.output(res <- suppressMessages(run_sim(
    npats = 1, n_sim = 1, psa_bool = FALSE, arm_list = c("int", "noint"),
    common_all_inputs = ca, unique_pt_inputs = up, init_event_list = init,
    evt_react_list = react, util_ongoing_list = "q_default",
    cost_ongoing_list = "c_default", accum_backwards = TRUE)), type = "message")
  res[[1]][[1]]
}

# The model of WARDEN's article "Selecting inputs" (inputs_selector) as its
# code writes it, run by WARDEN: the base case, or with `sensitivity_names`
# WARDEN's own one-way runs (each parameter at DSA_min, then each at
# DSA_max) or scenarios. A list with one run per element.
inputs_vignette <- function(sensitivity_names = NULL) {
  l_inputs <- list(
    parameter_name = list("util.sick", "util.sicker", "cost.sick", "cost.sicker", "cost.int",
                          "coef_noint", "HR_int"),
    base_value = list(0.8, 0.5, 3000, 7000, 1000, log(0.2), 0.8),
    PSA_dist = list("rnorm", "rbeta_mse", "rgamma_mse", "rgamma_mse", "rgamma_mse", "rnorm",
                    "rlnorm"),
    a = list(0.8, 0.5, 3000, 7000, 1000, log(0.2), log(0.8)),
    b = lapply(list(0.8, 0.5, 3000, 7000, 1000, log(0.2), log(0.8)), function(x) abs(x / 5)),
    n = as.list(rep(1, 7)),
    DSA_min = list(0.6, 0.3, 1000, 5000, 800, log(0.1), 0.5),
    DSA_max = list(0.9, 0.7, 5000, 9000, 2000, log(0.4), 0.9),
    scenario_1 = list(0.6, 0.3, 1000, 5000, 800, log(0.1), 0.5),
    scenario_2 = list(0.9, 0.7, 5000, 9000, 2000, log(0.4), 0.9),
    psa_indicators = as.list(c(rep(1, 4), rep(0, 3))))
  # input_block() keeps some arguments as expressions, which run_sim()
  # evaluates where it cannot see this function's variables: the values are
  # written into the call.
  i_simple <- eval(bquote(input_block(
    base = .(l_inputs[["base_value"]]),
    psa = pick_psa(.(l_inputs[["PSA_dist"]]), .(l_inputs[["n"]]), .(l_inputs[["a"]]),
                   .(l_inputs[["b"]])),
    sens = .(l_inputs), names_out = .(l_inputs[["parameter_name"]]),
    psa_indicators = .(l_inputs[["psa_indicators"]]), dsa_names = c("DSA_min", "DSA_max"))))
  i_arm <- add_item(q_default = util.sick,
                    c_default = cost.sick + if (arm == "int") {cost.int} else {0})
  init <- add_tte(arm = c("noint", "int"), evts = c("a1", "b1"), input = {
    a1 <- 0
    b1 <- 2
  })
  react <- add_reactevt(name_evt = "a1", input = {}) |>
    add_reactevt(name_evt = "b1", input = {
      q_default <- 0
      c_default <- 0
      curtime <- Inf
    })
  # Called directly: do.call() would evaluate the input block.
  one_way <- !is.null(sensitivity_names)
  res <- NULL
  utils::capture.output(res <- suppressMessages(run_sim(
    npats = 5, n_sim = 1, psa_bool = FALSE, arm_list = c("int", "noint"),
    common_all_inputs = i_simple, unique_pt_inputs = i_arm, init_event_list = init,
    evt_react_list = react, util_ongoing_list = "q_default",
    cost_ongoing_list = "c_default", ipd = 1, sensitivity_bool = one_way,
    sensitivity_names = sensitivity_names)), type = "message")
  lapply(res, `[[`, 1L)
}
markov_source <- "WARDEN's article example_markov, counted backward (D45), 1 patient"
markov_ref <- markov_vignette()
markov_base <- pex_run(pex_example("markov_sim"))$summary
checks$warden_markov <- ssd_rows("example_markov, base case", markov_base$strategy,
                                 markov_base, markov_ref, ssd_all[c(1, 2, 4, 5)],
                                 markov_source)
inp <- pex_example("ranges_sim")
inp_source <- paste0("WARDEN's article inputs_selector, its own code, ",
                     inp$settings$patients, " patients")
inp_base <- pex_run(inp)$summary
inp_rows <- ssd_rows("inputs_selector, base case", inp_base$strategy, inp_base,
                     inputs_vignette()[[1]], ssd_two, inp_source)
# WARDEN's one-way runs: each parameter at DSA_min, then each at DSA_max.
inp_dsa <- pex_run_dsa(inp)$runs
inp_ref_dsa <- inputs_vignette(c("DSA_min", "DSA_max"))
n_inp <- nrow(inp$parameters)
for (k in seq_along(inp_ref_dsa)) {
  par <- inp$parameters$name[(k - 1L) %% n_inp + 1L]
  bound <- if (k <= n_inp) "low" else "high"
  r <- inp_dsa[inp_dsa$parameter == par & inp_dsa$bound == bound, ]
  inp_rows <- rbind(inp_rows, ssd_rows(
    paste0("inputs_selector, one-way: ", par, " ", bound, " (",
           format(r$value[1], digits = 6), ")"),
    r$strategy, r, inp_ref_dsa[[k]], ssd_two, inp_source))
}
inp_sc <- pex_run_scenarios(inp)$runs
inp_ref_sc <- inputs_vignette(c("scenario_1", "scenario_2"))
for (k in 1:2) {
  r <- inp_sc[inp_sc$scenario == paste0("scenario_", k), ]
  inp_rows <- rbind(inp_rows, ssd_rows(paste0("inputs_selector, scenario_", k),
                                       r$strategy, r, inp_ref_sc[[k]], ssd_two, inp_source))
}
checks$warden_inputs <- inp_rows

# WARDEN's article "Example for a Sick-Sicker-Dead model with random streams"
# (example_ssd_stream) as its code writes it (the base case), run by WARDEN;
# `values` changes inputs by name, as a one-way run or a scenario does.
stream_vignette <- function(n_patients = 1000L, values = list()) {
  p <- list(util.sick = 0.8, util.sicker = 0.5, cost.sick = 3000, cost.sicker = 7000,
            cost.int = 1000, coef_noint = log(0.2), HR_int = 0.8, drc = 0.035, drq = 0.035)
  p[names(values)] <- values
  ca <- do.call(add_item, p)
  cp <- add_item(input = {
    rnd_stream_a <- random_stream(100)
    rnd_stream_b <- random_stream(100)
    common_luck <- runif(1)
    fl.sick <- 1
    q_default <- util.sick
  })
  up <- add_item(c_default = cost.sick + if (arm == "int") {cost.int} else {0})
  init <- add_tte(arm = c("noint", "int"), evts = c("sick", "sicker", "death"), input = {
    sick <- 0
    sicker <- qexp(rnd_stream_a$draw_n(), exp(coef_noint + ifelse(arm == "int", log(HR_int), 0)))
    death <- max(0.0000001, qnorm(rnd_stream_b$draw_n(), mean = 12, sd = 3))
  })
  react <- add_reactevt(name_evt = "sick", input = {}) |>
    add_reactevt(name_evt = "sicker", input = {
      q_default <- util.sicker
      c_default <- cost.sicker + if (arm == "int") {cost.int} else {0}
      fl.sick <- 0
      if ((common_luck + ifelse(arm == "noint", 0.1, 0)) > 0.7) {
        rnd_stream_b$random_n <- luck_adj(prevsurv = 1 - pnorm(q = curtime, 12, 3),
                                          cursurv = 1 - pnorm(q = curtime, 8, 2),
                                          luck = rnd_stream_b$random_n, condq = FALSE)
        modify_event(c(death = max(curtime, qnorm(rnd_stream_b$random_n, mean = 8, sd = 2))))
      }
    }) |>
    add_reactevt(name_evt = "death", input = {
      q_default <- 0
      c_default <- 0
      curtime <- Inf
    })
  res <- NULL
  utils::capture.output(res <- suppressMessages(run_sim(
    npats = n_patients, n_sim = 1, psa_bool = FALSE, arm_list = c("int", "noint"),
    common_all_inputs = ca, common_pt_inputs = cp, unique_pt_inputs = up,
    init_event_list = init, evt_react_list = react, util_ongoing_list = "q_default",
    cost_ongoing_list = "c_default", ipd = 1)), type = "message")
  res[[1]][[1]]
}
stream <- pex_example("ssd_streams_sim")
stream_source <- paste0("WARDEN's article example_ssd_stream, its own code, ",
                        format(stream$settings$patients, big.mark = ","), " patients")
stream_n <- stream$settings$patients
stream_base <- pex_run(stream)$summary
stream_rows <- ssd_rows("example_ssd_stream, base case", stream_base$strategy, stream_base,
                        stream_vignette(stream_n), ssd_all, stream_source)
stream_dsa <- pex_run_dsa(stream)$runs
for (r in split(stream_dsa, list(stream_dsa$parameter, stream_dsa$bound), drop = TRUE)) {
  stream_rows <- rbind(stream_rows, ssd_rows(
    paste0("example_ssd_stream, one-way: ", r$parameter[1], " ", r$bound[1], " (",
           format(r$value[1], digits = 6), ")"),
    r$strategy, r, stream_vignette(stream_n, stats::setNames(list(r$value[1]), r$parameter[1])),
    ssd_two, stream_source))
}
stream_sc <- pex_run_scenarios(stream)$runs
for (s in setdiff(unique(stream_sc$scenario), "Base case")) {
  r <- stream_sc[stream_sc$scenario == s, ]
  ch <- stream$scenarios[stream$scenarios$scenario == s, ]
  values <- stats::setNames(as.list(as.numeric(ch$value)), ch$input)
  stream_rows <- rbind(stream_rows, ssd_rows(paste0("example_ssd_stream, ", s), r$strategy, r,
                                             stream_vignette(stream_n, values), ssd_two,
                                             stream_source))
}
checks$warden_ssd_stream <- stream_rows

# WARDEN's article "Example in Early Breast Cancer" (example_eBC) as its code
# writes it, run by WARDEN.
ebc_vignette <- function(n_patients = 2000L) {
  df_util <- data.frame(name = c("util.idfs.ontx", "util.idfs.offtx", "util.remission",
                                 "util.recurrence", "util.mbc.progression.mbc", "util.mbc.pps"),
                        value = c(0.75, 0.8, 0.9, 0.7, 0.6, 0.5), se = rep(0.02, 6))
  df_cost <- data.frame(name = c("cost.idfs.tx", "cost.recurrence", "cost.mbc.tx",
                                 "cost.tx.beva", "cost.idfs.txnoint", "cost.idfs",
                                 "cost.mbc.progression.mbc", "cost.mbc.pps", "cost.2ndline",
                                 "cost.ae"),
                        value = c(40000, 5000, 3000, 10000, 30000, 10000, 20000, 30000, 20000,
                                  1000))
  df_cost$se <- df_cost$value / 5
  # input_block() keeps its arguments as expressions, which run_sim()
  # evaluates where it cannot see this function's variables.
  common_all_inputs <- eval(bquote(
    input_block(base = .(df_util$value),
                psa = MASS::mvrnorm(1, .(df_util$value), diag(.(df_util$se)^2)),
                sens = NULL, names_out = .(df_util$name),
                sens_indicators = rep(0L, .(nrow(df_util))), indicator_sens_binary = TRUE) |>
      input_block(base = .(df_cost$value), psa = rgamma_mse(1, .(df_cost$value), .(df_cost$se)),
                  sens = NULL, names_out = .(df_cost$name),
                  sens_indicators = rep(0L, .(nrow(df_cost))), indicator_sens_binary = TRUE)))
  common_pt_inputs <- add_item(input = {
    sex_pt <- ifelse(rbinom(1, 1, p = 0.01), "male", "female")
    nat.os.s <- rcond_gompertz(1, shape = if (sex_pt == "male") {0.102} else {0.115},
                               rate = if (sex_pt == "male") {0.000016} else {0.0000041},
                               lower_bound = 50)
    fl.remission <- rbinom(1, 1, 0.8)
  })
  unique_pt_inputs <- add_item(input = {
    fl.idfs.ontx <- 1
    fl.idfs <- 1
    fl.mbcs.ontx <- 1
    fl.mbcs.progression.mbc <- 1
    fl.tx.beva <- 1
    fl.mbcs <- 0
    fl.mbcs_2ndline <- 0
    fl.recurrence <- 0
    q_default <- if (fl.idfs == 1) {
      util.idfs.ontx * fl.idfs.ontx + (1 - fl.idfs.ontx) * (1 - fl.idfs.ontx)
    } else if (fl.idfs == 0 & fl.mbcs == 0) {
      util.remission * fl.remission + fl.recurrence * util.recurrence
    } else if (fl.mbcs == 1) {
      util.mbc.progression.mbc * fl.mbcs.progression.mbc +
        (1 - fl.mbcs.progression.mbc) * util.mbc.pps
    }
    c_default <- if (arm == "noint") {
      cost.idfs.txnoint * fl.idfs.ontx + cost.idfs
    } else {
      (cost.idfs.tx) * fl.idfs.ontx + cost.tx.beva * fl.tx.beva + cost.idfs
    }
    c_ae <- 0
    rnd_stream_ae <- random_stream(100)
    rnd_stream_mbc <- random_stream(100)
  })
  init_event_list <- add_tte(
    arm = "int", evts = c("start", "ttot", "ttot.beva", "progression.mbc", "os", "idfs",
                          "ttot.early", "remission", "recurrence", "start.early.mbc", "ae",
                          "2ndline_mbc"),
    other_inp = c("os.early", "os.mbc"), input = {
      start <- 0
      idfs <- draw_tte(1, 'lnorm', coef1 = 2, coef2 = log(0.2))
      ttot.early <- min(draw_tte(1, 'lnorm', coef1 = 2, coef2 = log(0.2)), idfs)
      ttot.beva <- draw_tte(1, 'lnorm', coef1 = 2, coef2 = log(0.2))
      os.early <- draw_tte(1, 'lnorm', coef1 = 3, coef2 = log(0.2))
      if (fl.remission) {
        recurrence <- idfs + draw_tte(1, 'lnorm', coef1 = 2, coef2 = log(0.2))
        remission <- idfs
        if (min(os.early, nat.os.s) > recurrence) {
          os.mbc <- draw_tte(1, 'lnorm', coef1 = 0.8, coef2 = log(0.2)) + idfs + recurrence
          progression.mbc <- draw_tte(1, 'lnorm', coef1 = 0.5, coef2 = log(0.2)) + idfs +
            recurrence
          ttot <- draw_tte(1, 'lnorm', coef1 = 0.5, coef2 = log(0.2)) + idfs + recurrence
        }
      } else {
        start.early.mbc <- draw_tte(1, 'lnorm', coef1 = 2.3, coef2 = log(0.2))
        idfs <- ifelse(start.early.mbc < idfs, start.early.mbc, idfs)
        ttot.early <- min(ifelse(start.early.mbc < idfs, start.early.mbc, idfs), ttot.early)
        os.mbc <- draw_tte(1, 'lnorm', coef1 = 0.8, coef2 = log(0.2)) + start.early.mbc
        progression.mbc <- draw_tte(1, 'lnorm', coef1 = 0.5, coef2 = log(0.2)) + start.early.mbc
        ttot <- draw_tte(1, 'lnorm', coef1 = 0.5, coef2 = log(0.2)) + start.early.mbc
      }
      os <- min(os.mbc, os.early, nat.os.s)
    }) |>
    add_tte(arm = "noint", evts = c("start", "ttot", "ttot.beva", "progression.mbc", "os",
                                    "idfs", "ttot.early", "remission", "recurrence",
                                    "start.early.mbc"),
            other_inp = c("os.early", "os.mbc"), input = {
      start <- 0
      idfs <- draw_tte(1, 'lnorm', coef1 = 2, coef2 = log(0.2), beta_tx = 1.2)
      ttot.early <- min(draw_tte(1, 'lnorm', coef1 = 2, coef2 = log(0.2), beta_tx = 1.2), idfs)
      os.early <- draw_tte(1, 'lnorm', coef1 = 3, coef2 = log(0.2), beta_tx = 1.2)
      if (fl.remission) {
        recurrence <- idfs + draw_tte(1, 'lnorm', coef1 = 2, coef2 = log(0.2))
        remission <- idfs
        if (min(os.early, nat.os.s) > recurrence) {
          os.mbc <- draw_tte(1, 'lnorm', coef1 = 0.8, coef2 = log(0.2)) + idfs + recurrence
          progression.mbc <- draw_tte(1, 'lnorm', coef1 = 0.5, coef2 = log(0.2)) + idfs +
            recurrence
          ttot <- draw_tte(1, 'lnorm', coef1 = 0.5, coef2 = log(0.2)) + idfs + recurrence
        }
      } else {
        start.early.mbc <- draw_tte(1, 'lnorm', coef1 = 2.3, coef2 = log(0.2))
        idfs <- ifelse(start.early.mbc < idfs, start.early.mbc, idfs)
        ttot.early <- min(ifelse(start.early.mbc < idfs, start.early.mbc, idfs), ttot.early)
        os.mbc <- draw_tte(1, 'lnorm', coef1 = 0.8, coef2 = log(0.2)) + start.early.mbc
        progression.mbc <- draw_tte(1, 'lnorm', coef1 = 0.5, coef2 = log(0.2)) + start.early.mbc
        ttot <- draw_tte(1, 'lnorm', coef1 = 0.5, coef2 = log(0.2)) + start.early.mbc
      }
      os <- min(os.mbc, os.early, nat.os.s)
    })
  q_formula <- quote(if (fl.idfs == 1) {
    util.idfs.ontx * fl.idfs.ontx + (1 - fl.idfs.ontx) * (1 - fl.idfs.ontx)
  } else if (fl.idfs == 0 & fl.mbcs == 0) {
    util.remission * fl.remission + fl.recurrence * util.recurrence
  } else if (fl.mbcs == 1) {
    util.mbc.progression.mbc * fl.mbcs.progression.mbc +
      (1 - fl.mbcs.progression.mbc) * util.mbc.pps
  })
  c_mbc <- quote(cost.mbc.tx * fl.mbcs.ontx + cost.mbc.progression.mbc * fl.mbcs.progression.mbc +
                   cost.mbc.pps * (1 - fl.mbcs.progression.mbc) + cost.2ndline * fl.mbcs_2ndline)
  c_idfs <- quote(if (arm == "noint") {
    cost.idfs.txnoint * fl.idfs.ontx + cost.idfs
  } else {
    (cost.idfs.tx) * fl.idfs.ontx + cost.tx.beva * fl.tx.beva + cost.idfs
  })
  # The reactions as the article writes them, with its repeated formulas
  # written into each reaction.
  evt_react_list <- eval(bquote(
    add_reactevt(name_evt = "start", input = {}) |>
      add_reactevt(name_evt = "ttot", input = {
        q_default <- .(q_formula)
        c_default <- .(c_mbc)
        fl.mbcs.ontx <- 0
      }) |>
      add_reactevt(name_evt = "ttot.beva", input = {
        q_default <- .(q_formula)
        c_default <- .(c_mbc)
        fl.tx.beva <- 0
      }) |>
      add_reactevt(name_evt = "progression.mbc", input = {
        q_default <- .(q_formula)
        c_default <- .(c_mbc)
        fl.mbcs.progression.mbc <- 0
        fl.mbcs_2ndline <- 1
        new_event(c("2ndline_mbc" = curtime + qexp(rnd_stream_mbc$draw_n(), 0.08) / 12))
      }) |>
      add_reactevt(name_evt = "idfs", input = {
        q_default = .(q_formula)
        c_default <- .(c_idfs)
        fl.idfs <- 0
      }) |>
      add_reactevt(name_evt = "ttot.early", input = {
        q_default <- .(q_formula)
        c_default <- .(c_idfs)
        fl.idfs.ontx <- 0
        fl.tx.beva <- 0
        n_ae <- qpois(rnd_stream_ae$draw_n(), lambda = 0.25 * (curtime - prevtime))
        if (n_ae > 0) {
          new_event(c("ae" = curtime + 0.0001))
          n_ae <- n_ae - 1
        }
      }) |>
      add_reactevt(name_evt = "remission", input = {
        q_default <- .(q_formula)
        c_default <- cost.recurrence * fl.recurrence
        fl.remission <- 1
      }) |>
      add_reactevt(name_evt = "recurrence", input = {
        q_default <- .(q_formula)
        c_default <- cost.recurrence * fl.recurrence
        fl.recurrence <- 1
        fl.remission <- 0
        fl.mbcs <- 1
        fl.mbcs.progression.mbc <- 1
      }) |>
      add_reactevt(name_evt = "start.early.mbc", input = {
        q_default <- .(q_formula)
        c_default <- cost.recurrence * fl.recurrence
        fl.mbcs <- 1
        fl.mbcs.progression.mbc <- 1
      }) |>
      add_reactevt(name_evt = "2ndline_mbc", input = {
        q_default <- .(q_formula)
        c_default <- .(c_mbc)
        fl.mbcs_2ndline <- 0
        n_ae <- qpois(rnd_stream_ae$draw_n(), lambda = 0.25 * (curtime - prevtime))
        if (n_ae > 0) {
          new_event(c("ae" = curtime + 0.0001))
          n_ae <- n_ae - 1
        }
      }) |>
      add_reactevt(name_evt = "ae", input = {
        if (n_ae > 0) {
          new_event(c("ae" = curtime))
          n_ae <- n_ae - 1
        }
        q_default = .(q_formula)
        c_default <- .(c_mbc)
        c_ae <- cost.ae
        modify_event(c("os" = max(get_event("os") - 0.125, curtime + 0.0001)))
      }) |>
      add_reactevt(name_evt = "os", input = {
        q_default <- .(q_formula)
        c_default <- .(c_mbc)
        fl.tx.beva <- 0
        fl.mbcs.ontx <- 0
        fl.idfs <- 0
        fl.mbcs <- 0
        curtime <- Inf
      })))
  res <- NULL
  utils::capture.output(res <- suppressMessages(run_sim(
    npats = n_patients, n_sim = 1, psa_bool = FALSE, arm_list = c("int", "noint"),
    common_all_inputs = common_all_inputs, common_pt_inputs = common_pt_inputs,
    unique_pt_inputs = unique_pt_inputs, init_event_list = init_event_list,
    evt_react_list = evt_react_list, util_ongoing_list = "q_default",
    cost_ongoing_list = "c_default", cost_instant_list = "c_ae",
    input_out = c("os.early", "os.mbc", "nat.os.s", "sex_pt"))), type = "message")
  res[[1]][[1]]
}
ebc <- pex_example("ebc_sim")
ebc_source <- paste0("WARDEN's article example_eBC, its own code, ",
                     format(ebc$settings$patients, big.mark = ","), " patients")
ebc_base <- pex_run(ebc)$summary
checks$warden_ebc <- ssd_rows("example_eBC, base case", ebc_base$strategy, ebc_base,
                              ebc_vignette(ebc$settings$patients), ssd_all, ebc_source)

# WARDEN's article "Structural and Parametric Uncertainty"
# (example_uncertainty) as its code writes it, run by WARDEN: the early breast
# cancer model above, whose utilities, costs and coefficients of the times to
# events are drawn in each run when `draw_inputs` (the article's psa_bool).
# `n_runs` runs of `n_patients` patients; returns run_sim()'s results.
uncertainty_vignette <- function(n_patients = 1000L, n_runs = 1L, draw_inputs = FALSE) {
  df_util <- data.frame(name = c("util.idfs.ontx", "util.idfs.offtx", "util.remission",
                                 "util.recurrence", "util.mbc.progression.mbc", "util.mbc.pps"),
                        value = c(0.75, 0.8, 0.9, 0.7, 0.6, 0.5), se = rep(0.02, 6))
  df_cost <- data.frame(name = c("cost.idfs.tx", "cost.recurrence", "cost.mbc.tx",
                                 "cost.tx.beva", "cost.idfs.txnoint", "cost.idfs",
                                 "cost.mbc.progression.mbc", "cost.mbc.pps", "cost.2ndline",
                                 "cost.ae"),
                        value = c(40000, 5000, 3000, 10000, 30000, 10000, 20000, 30000, 20000,
                                  1000))
  df_cost$se <- df_cost$value / 5
  # input_block() keeps its arguments as expressions, which run_sim()
  # evaluates where it cannot see this function's variables.
  common_all_inputs <- eval(bquote(
    input_block(base = .(df_util$value),
                psa = MASS::mvrnorm(1, .(df_util$value), diag(.(df_util$se)^2)),
                sens = NULL, names_out = .(df_util$name),
                sens_indicators = rep(0L, .(nrow(df_util))), indicator_sens_binary = TRUE) |>
      input_block(base = .(df_cost$value), psa = rgamma_mse(1, .(df_cost$value), .(df_cost$se)),
                  sens = NULL, names_out = .(df_cost$name),
                  sens_indicators = rep(0L, .(nrow(df_cost))), indicator_sens_binary = TRUE) |>
      add_item(
        coef11_psa = ifelse(psa_bool, rnorm(1, 2, 0.1), 2),
        coef12_psa = ifelse(psa_bool, rnorm(1, 3, 0.1), 3),
        coef13_psa = ifelse(psa_bool, rnorm(1, 0.8, 0.05), 0.8),
        coef14_psa = ifelse(psa_bool, rnorm(1, 0.5, 0.05), 0.5),
        coef15_psa = ifelse(psa_bool, rnorm(1, 2.3, 0.1), 2.3),
        coef16_psa = ifelse(psa_bool, log(rnorm(1, 0.08, 0.005)), log(0.08)),
        coef2_psa = ifelse(psa_bool, log(rnorm(1, 0.2, 0.01)), log(0.2)),
        hr_psa = ifelse(psa_bool, exp(rnorm(1, log(1.2), 0.05)), 1.2))))
  common_pt_inputs <- add_item(input = {
    sex_pt <- ifelse(rbinom(1, 1, p = 0.01), "male", "female")
    nat.os.s <- rcond_gompertz(1, shape = if (sex_pt == "male") {0.102} else {0.115},
                               rate = if (sex_pt == "male") {0.000016} else {0.0000041},
                               lower_bound = 50)
    fl.remission <- rbinom(1, 1, 0.8)
  })
  unique_pt_inputs <- add_item(input = {
    fl.idfs.ontx <- 1
    fl.idfs <- 1
    fl.mbcs.ontx <- 1
    fl.mbcs.progression.mbc <- 1
    fl.tx.beva <- 1
    fl.mbcs <- 0
    fl.mbcs_2ndline <- 0
    fl.recurrence <- 0
    q_default <- if (fl.idfs == 1) {
      util.idfs.ontx * fl.idfs.ontx + (1 - fl.idfs.ontx) * (1 - fl.idfs.ontx)
    } else if (fl.idfs == 0 & fl.mbcs == 0) {
      util.remission * fl.remission + fl.recurrence * util.recurrence
    } else if (fl.mbcs == 1) {
      util.mbc.progression.mbc * fl.mbcs.progression.mbc +
        (1 - fl.mbcs.progression.mbc) * util.mbc.pps
    }
    c_default <- if (arm == "noint") {
      cost.idfs.txnoint * fl.idfs.ontx + cost.idfs
    } else {
      (cost.idfs.tx) * fl.idfs.ontx + cost.tx.beva * fl.tx.beva + cost.idfs
    }
    c_ae <- 0
    rnd_stream_ae <- random_stream(100)
    rnd_stream_mbc <- random_stream(100)
  })
  init_event_list <- add_tte(
    arm = "int", evts = c("start", "ttot", "ttot.beva", "progression.mbc", "os", "idfs",
                          "ttot.early", "remission", "recurrence", "start.early.mbc", "ae",
                          "2ndline_mbc"),
    other_inp = c("os.early", "os.mbc"), input = {
      start <- 0
      idfs <- draw_tte(1, 'lnorm', coef1 = coef11_psa, coef2 = coef2_psa)
      ttot.early <- min(draw_tte(1, 'lnorm', coef1 = coef11_psa, coef2 = coef2_psa), idfs)
      ttot.beva <- draw_tte(1, 'lnorm', coef1 = coef11_psa, coef2 = coef2_psa)
      os.early <- draw_tte(1, 'lnorm', coef1 = coef12_psa, coef2 = coef2_psa)
      if (fl.remission) {
        recurrence <- idfs + draw_tte(1, 'lnorm', coef1 = coef11_psa, coef2 = coef2_psa)
        remission <- idfs
        if (min(os.early, nat.os.s) > recurrence) {
          os.mbc <- draw_tte(1, 'lnorm', coef1 = coef13_psa, coef2 = coef2_psa) + idfs + recurrence
          progression.mbc <- draw_tte(1, 'lnorm', coef1 = coef14_psa, coef2 = coef2_psa) + idfs +
            recurrence
          ttot <- draw_tte(1, 'lnorm', coef1 = coef14_psa, coef2 = coef2_psa) + idfs + recurrence
        }
      } else {
        start.early.mbc <- draw_tte(1, 'lnorm', coef1 = coef15_psa, coef2 = coef2_psa)
        idfs <- ifelse(start.early.mbc < idfs, start.early.mbc, idfs)
        ttot.early <- min(ifelse(start.early.mbc < idfs, start.early.mbc, idfs), ttot.early)
        os.mbc <- draw_tte(1, 'lnorm', coef1 = coef13_psa, coef2 = coef2_psa) + start.early.mbc
        progression.mbc <- draw_tte(1, 'lnorm', coef1 = coef14_psa, coef2 = coef2_psa) +
          start.early.mbc
        ttot <- draw_tte(1, 'lnorm', coef1 = coef14_psa, coef2 = coef2_psa) + start.early.mbc
      }
      os <- min(os.mbc, os.early, nat.os.s)
    }) |>
    add_tte(arm = "noint", evts = c("start", "ttot", "ttot.beva", "progression.mbc", "os",
                                    "idfs", "ttot.early", "remission", "recurrence",
                                    "start.early.mbc"),
            other_inp = c("os.early", "os.mbc"), input = {
      start <- 0
      idfs <- draw_tte(1, 'lnorm', coef1 = coef11_psa, coef2 = coef2_psa, beta_tx = hr_psa)
      ttot.early <- min(draw_tte(1, 'lnorm', coef1 = coef11_psa, coef2 = coef2_psa,
                                 beta_tx = hr_psa), idfs)
      os.early <- draw_tte(1, 'lnorm', coef1 = coef12_psa, coef2 = coef2_psa, beta_tx = hr_psa)
      if (fl.remission) {
        recurrence <- idfs + draw_tte(1, 'lnorm', coef1 = coef11_psa, coef2 = coef2_psa)
        remission <- idfs
        if (min(os.early, nat.os.s) > recurrence) {
          os.mbc <- draw_tte(1, 'lnorm', coef1 = coef13_psa, coef2 = coef2_psa) + idfs + recurrence
          progression.mbc <- draw_tte(1, 'lnorm', coef1 = coef14_psa, coef2 = coef2_psa) + idfs +
            recurrence
          ttot <- draw_tte(1, 'lnorm', coef1 = coef14_psa, coef2 = coef2_psa) + idfs + recurrence
        }
      } else {
        start.early.mbc <- draw_tte(1, 'lnorm', coef1 = coef15_psa, coef2 = coef2_psa)
        idfs <- ifelse(start.early.mbc < idfs, start.early.mbc, idfs)
        ttot.early <- min(ifelse(start.early.mbc < idfs, start.early.mbc, idfs), ttot.early)
        os.mbc <- draw_tte(1, 'lnorm', coef1 = coef13_psa, coef2 = coef2_psa) + start.early.mbc
        progression.mbc <- draw_tte(1, 'lnorm', coef1 = coef14_psa, coef2 = coef2_psa) +
          start.early.mbc
        ttot <- draw_tte(1, 'lnorm', coef1 = coef14_psa, coef2 = coef2_psa) + start.early.mbc
      }
      os <- min(os.mbc, os.early, nat.os.s)
    })
  q_formula <- quote(if (fl.idfs == 1) {
    util.idfs.ontx * fl.idfs.ontx + (1 - fl.idfs.ontx) * (1 - fl.idfs.ontx)
  } else if (fl.idfs == 0 & fl.mbcs == 0) {
    util.remission * fl.remission + fl.recurrence * util.recurrence
  } else if (fl.mbcs == 1) {
    util.mbc.progression.mbc * fl.mbcs.progression.mbc +
      (1 - fl.mbcs.progression.mbc) * util.mbc.pps
  })
  c_mbc <- quote(cost.mbc.tx * fl.mbcs.ontx + cost.mbc.progression.mbc * fl.mbcs.progression.mbc +
                   cost.mbc.pps * (1 - fl.mbcs.progression.mbc) + cost.2ndline * fl.mbcs_2ndline)
  c_idfs <- quote(if (arm == "noint") {
    cost.idfs.txnoint * fl.idfs.ontx + cost.idfs
  } else {
    (cost.idfs.tx) * fl.idfs.ontx + cost.tx.beva * fl.tx.beva + cost.idfs
  })
  # The reactions as the article writes them, with its repeated formulas
  # written into each reaction.
  evt_react_list <- eval(bquote(
    add_reactevt(name_evt = "start", input = {}) |>
      add_reactevt(name_evt = "ttot", input = {
        q_default <- .(q_formula)
        c_default <- .(c_mbc)
        fl.mbcs.ontx <- 0
      }) |>
      add_reactevt(name_evt = "ttot.beva", input = {
        q_default <- .(q_formula)
        c_default <- .(c_mbc)
        fl.tx.beva <- 0
      }) |>
      add_reactevt(name_evt = "progression.mbc", input = {
        q_default <- .(q_formula)
        c_default <- .(c_mbc)
        fl.mbcs.progression.mbc <- 0
        fl.mbcs_2ndline <- 1
        new_event(c("2ndline_mbc" = curtime + qexp(rnd_stream_mbc$draw_n(), 0.08) / 12))
      }) |>
      add_reactevt(name_evt = "idfs", input = {
        q_default = .(q_formula)
        c_default <- .(c_idfs)
        fl.idfs <- 0
      }) |>
      add_reactevt(name_evt = "ttot.early", input = {
        q_default <- .(q_formula)
        c_default <- .(c_idfs)
        fl.idfs.ontx <- 0
        fl.tx.beva <- 0
        n_ae <- qpois(rnd_stream_ae$draw_n(), lambda = 0.25 * (curtime - prevtime))
        if (n_ae > 0) {
          new_event(c("ae" = curtime + 0.0001))
          n_ae <- n_ae - 1
        }
      }) |>
      add_reactevt(name_evt = "remission", input = {
        q_default <- .(q_formula)
        c_default <- cost.recurrence * fl.recurrence
        fl.remission <- 1
      }) |>
      add_reactevt(name_evt = "recurrence", input = {
        q_default <- .(q_formula)
        c_default <- cost.recurrence * fl.recurrence
        fl.recurrence <- 1
        fl.remission <- 0
        fl.mbcs <- 1
        fl.mbcs.progression.mbc <- 1
      }) |>
      add_reactevt(name_evt = "start.early.mbc", input = {
        q_default <- .(q_formula)
        c_default <- cost.recurrence * fl.recurrence
        fl.mbcs <- 1
        fl.mbcs.progression.mbc <- 1
      }) |>
      add_reactevt(name_evt = "2ndline_mbc", input = {
        q_default <- .(q_formula)
        c_default <- .(c_mbc)
        fl.mbcs_2ndline <- 0
        n_ae <- qpois(rnd_stream_ae$draw_n(), lambda = 0.25 * (curtime - prevtime))
        if (n_ae > 0) {
          new_event(c("ae" = curtime + 0.0001))
          n_ae <- n_ae - 1
        }
      }) |>
      add_reactevt(name_evt = "ae", input = {
        if (n_ae > 0) {
          new_event(c("ae" = curtime))
          n_ae <- n_ae - 1
        }
        q_default = .(q_formula)
        c_default <- .(c_mbc)
        c_ae <- cost.ae
        modify_event(c("os" = max(get_event("os") - 0.125, curtime + 0.0001)))
      }) |>
      add_reactevt(name_evt = "os", input = {
        q_default <- .(q_formula)
        c_default <- .(c_mbc)
        fl.tx.beva <- 0
        fl.mbcs.ontx <- 0
        fl.idfs <- 0
        fl.mbcs <- 0
        curtime <- Inf
      })))
  res <- NULL
  utils::capture.output(res <- suppressMessages(run_sim(
    npats = n_patients, n_sim = n_runs, psa_bool = draw_inputs, arm_list = c("int", "noint"),
    common_all_inputs = common_all_inputs, common_pt_inputs = common_pt_inputs,
    unique_pt_inputs = unique_pt_inputs, init_event_list = init_event_list,
    evt_react_list = evt_react_list, util_ongoing_list = "q_default",
    cost_ongoing_list = "c_default", cost_instant_list = "c_ae", ipd = FALSE)),
    type = "message")
  res
}
unc <- pex_example("ebc_psa_sim")
unc_n <- unc$settings$patients
unc_source <- "WARDEN's article example_uncertainty, its own code"
unc_label <- function(what) paste0("example_uncertainty, ", what)
# The article's summary of a set of runs: the mean, standard deviation and
# coefficient of variation of each strategy's cost, QALYs and life years and
# of the ICER of int against noint (its ICUR), given `of(strategy, measure)`,
# a result's values over the runs. A matrix of results x statistics whose row
# names are "strategy measure".
unc_describe <- function(of) {
  values <- c(unlist(lapply(c("int", "noint"), function(s) {
    lapply(stats::setNames(c("cost", "qaly", "ly"), paste(s, c("cost", "qaly", "ly"))),
           \(m) of(s, m))
  }), recursive = FALSE),
  list("int icer" = (of("int", "cost") - of("noint", "cost")) /
         (of("int", "qaly") - of("noint", "qaly"))))
  t(vapply(values, function(v) {
    c(mean = mean(v), sd = stats::sd(v), cv = 100 * stats::sd(v) / abs(mean(v)))
  }, numeric(3)))
}
# The article's runs, read with extract_psa_result() as the article does.
unc_summary <- function(sims) {
  totals <- lapply(c(cost = "total_costs", qaly = "total_qalys", ly = "total_lys"),
                   \(e) extract_psa_result(sims, e))
  unc_describe(\(s, m) totals[[m]][[s]])
}
unc_measures <- c(cost = "cost", qaly = "QALYs", ly = "life years", icer = "ICER")
unc_stats <- c(mean = "mean", sd = "standard deviation", cv = "coefficient of variation (%)")
# Rows comparing two such summaries.
unc_rows <- function(label, pex, ref, source = unc_source) {
  do.call(rbind, lapply(rownames(ref), function(r) {
    key <- strsplit(r, " ", fixed = TRUE)[[1]]
    do.call(rbind, lapply(names(unc_stats), function(st) {
      compare("WARDEN simulation", source, label,
              paste0(unc_measures[[key[2]]], ", ", unc_stats[[st]]), key[1],
              pex[r, st], ref[r, st], exact(pex[r, st]))
    }))
  }))
}
# The base case, then the article's 20 runs of the base case with 50, 100, 500
# and 1,000 patients, each run with other patients (pex_replicate()).
unc_base <- pex_run(unc)$summary
unc_sizes <- c(50L, 100L, 500L, unc_n)
unc_rep <- summary(pex_replicate(unc, n = 20L, patients = unc_sizes))
unc_pex_summary <- function(s) {
  s <- s[s$measure %in% names(unc_measures), ]
  out <- as.matrix(s[, c("mean", "sd", "cv")])
  rownames(out) <- paste(s$strategy, s$measure)
  out
}
unc_rep_rows <- lapply(unc_sizes, function(N) {
  sims <- uncertainty_vignette(N, 20L)[[1]]
  rows <- unc_rows(unc_label(paste0("20 runs of ", format(N, big.mark = ","), " patients")),
                   unc_pex_summary(unc_rep[unc_rep$patients == N, ]), unc_summary(sims))
  if (N == unc_n) {
    rows <- rbind(ssd_rows(unc_label("base case"), unc_base$strategy, unc_base, sims[[1]],
                           ssd_all, paste0(unc_source, ", ", format(unc_n, big.mark = ","),
                                           " patients")), rows)
  }
  rows
})
# The article's PSA: 20 samples of 1,000 patients, each drawing the inputs,
# summarised alike, and its acceptability curves and EVPI by WARDEN's
# ceac_des() and evpi_des(). WARDEN's ceac_des() gave every strategy a
# probability of 0 at a threshold where a sample's largest net benefit was not
# positive; PExEasy's ceac_des() counts every sample (D116), so the curves are
# compared at every threshold (D172; PLAN.md 7.3 item 16a).
unc_psa <- pex_run_psa(unc, n_sim = unc$analysis_settings$psa_samples)
unc_psa_ref <- uncertainty_vignette(unc_n, unc_psa$n_sim, TRUE)
unc_psa_pex <- unc_describe(\(s, m) unc_psa[[m]][, unc_psa$strategies == s])
unc_wtp <- seq(0, 150000, by = 25000)
unc_ceac <- merge(pex_ceac(unc_psa, unc_wtp), as.data.frame(ceac_des(unc_wtp, unc_psa_ref)),
                  by.x = c("wtp", "strategy"), by.y = c("wtp", "comparator"))
unc_ceac <- unc_ceac[order(unc_ceac$wtp, unc_ceac$strategy), ]
unc_evpi <- unique(as.data.frame(evpi_des(unc_wtp, unc_psa_ref))[, c("wtp", "evpi")])
unc_evpi_pex <- pex_evpi(unc_psa, unc_wtp)
psa_label <- unc_label(paste0("PSA, ", unc_psa$n_sim, " samples of ",
                              format(unc_n, big.mark = ","), " patients"))
unc_rep_rows <- do.call(rbind, unc_rep_rows)
checks$warden_uncertainty <- rbind(
  unc_rep_rows[order(unc_rep_rows$model != unc_label("base case")), ],
  unc_rows(psa_label, unc_psa_pex, unc_summary(unc_psa_ref[[1]])),
  compare("WARDEN simulation", unc_source, psa_label,
          paste0("probability of being cost-effective at ",
                 format(unc_ceac$wtp, big.mark = ",", scientific = FALSE, trim = TRUE)),
          unc_ceac$strategy, unc_ceac$prob, unc_ceac$prob_best, 1e-12),
  compare("WARDEN simulation", unc_source, psa_label,
          paste0("EVPI at ", format(unc_evpi_pex$wtp, big.mark = ",", scientific = FALSE,
                                    trim = TRUE)), "",
          unc_evpi_pex$evpi, unc_evpi$evpi[match(unc_evpi_pex$wtp, unc_evpi$wtp)],
          exact(unc_evpi_pex$evpi)))

# The same PSA on two cores: pex_run_psa(cores = 2) runs the samples with
# WARDEN's run_sim_parallel() in two R sessions, each of which loads the
# installed PExEasy, so it runs in a new R session that loads the installed
# copy with library() (this script loads the source, on which several cores
# are refused). Its summaries are compared with those of the PSA above, run on
# one core from the source, so an installed copy whose results differ from the
# source's would disagree too. Skipped when PExEasy is not installed or the
# computer has a single core.
if (length(find.package("PExEasy", lib.loc = .libPaths(), quiet = TRUE)) > 0L &&
    future::nbrOfWorkers(future::multisession) >= 2L) {
  cores_script <- tempfile(fileext = ".R")
  cores_out <- tempfile(fileext = ".rds")
  writeLines(c(paste0(".libPaths(", paste(deparse(.libPaths()), collapse = ""), ")"),
               "suppressMessages(library(PExEasy))",
               "m <- pex_example(\"ebc_psa_sim\")",
               sprintf("saveRDS(pex_run_psa(m, n_sim = %dL, cores = 2), %s)",
                       unc_psa$n_sim, deparse(cores_out))),
             cores_script)
  cores_status <- system2(file.path(R.home("bin"), "Rscript"), shQuote(cores_script),
                          stdout = FALSE, stderr = FALSE)
  if (cores_status != 0L || !file.exists(cores_out)) {
    stop("The PSA of example_uncertainty on two cores did not finish.")
  }
  unc_psa_cores <- readRDS(cores_out)
  checks$several_cores <- unc_rows(
    paste0(psa_label, ", on two cores"),
    unc_describe(\(s, m) unc_psa_cores[[m]][, unc_psa_cores$strategies == s]),
    unc_psa_pex, source = "PExEasy on one core")
  checks$several_cores$check <- "several cores"
} else {
  message("The PSA on two cores is skipped: PExEasy is not installed in a library, ",
          "or the computer has a single core.")
}

# WARDEN's article "How to Avoid Using Cycles to Speed Up Model"
# (example_avoiding_cycles) as its code writes it, with and without cycles,
# run by WARDEN.
cycles_vignette <- function(n_patients = 5000L, cycles = TRUE) {
  common_pt_inputs <- add_item(input = {
    bs_age <- rnorm(1, 40, 5)
    time_cov <- runif(1) / 500
    luck <- runif(1)
  })
  if (cycles) {
    common_all_inputs <- add_item(input = {
      u_bs <- 0.8
      u_age <- 1 - seq(from = 0, to = 0.5, by = 0.005)
      bs_rate <- 0.07
      trt_eff <- 0.02
    })
    unique_pt_inputs <- add_item(input = {
      cost_trt_ins <- ifelse(arm == "int", 1000, 500)
      bs_rate <- bs_rate - ifelse(arm == "int", trt_eff, 0)
      bs_rate_f <- function(.time) {bs_rate + (time_cov * floor(.time))}
    })
    init_event_list <- add_tte(arm = c("int", "noint"), evts = c("start", "cycle", "death"),
                               input = {
      start <- 0
      cycle <- 1
      death <- qcond_exp(luck, rate = bs_rate)
    })
    evt_react_list <- add_reactevt(name_evt = "start", input = {
      new_rate <- bs_rate
      q_default <- u_bs * u_age[min(100, floor(curtime + bs_age))]
      cost_trt <- cost_trt_ins
    }) |>
      add_reactevt(name_evt = "cycle", input = {
        new_event(c(cycle = curtime + 1))
        q_default <- u_bs * u_age[min(100, floor(curtime + bs_age))]
        if (curtime < 5) {
          cost_trt <- cost_trt_ins
        }
        old_rate <- new_rate
        new_rate <- bs_rate_f(curtime)
        prev_surv <- 1 - pexp(curtime - 1, old_rate)
        cur_surv <- 1 - pexp(curtime, old_rate)
        luck <- luck_adj(prevsurv = prev_surv, cursurv = cur_surv, luck = luck, condq = TRUE)
        ttdeath <- qcond_exp(luck, rate = new_rate) + curtime
        modify_event(c(death = max(curtime, ttdeath)))
      }) |>
      add_reactevt(name_evt = "death", input = {
        curtime <- Inf
      })
  } else {
    common_all_inputs <- add_item(input = {
      u_bs <- 0.8
      u_age <- 1 - seq(from = 0, to = 0.5, by = 0.005)
      bs_rate <- 0.07
      trt_eff <- 0.02
      cost_trt_cycle_l <- 1
      cost_trt_cycle_starttime <- 0
      cost_trt_max_cycles <- 5
    })
    unique_pt_inputs <- add_item(input = {
      cost_trt <- ifelse(arm == "int", 1000, 500)
      bs_rate <- bs_rate - ifelse(arm == "int", trt_eff, 0)
      bs_rate_f <- function(.time) {bs_rate + (time_cov * floor(.time))}
    })
    init_event_list <- add_tte(arm = c("int", "noint"), evts = c("start", "death"), input = {
      start <- 0
      death <- qtimecov(luck = luck, a_fun = bs_rate_f, dist = "exp", dt = 1)$tte
    })
    evt_react_list <- add_reactevt(name_evt = "start", input = {
      new_rate <- bs_rate
      adj_factor <- adj_val(curtime, next_event()$time, by = 1,
                            u_age[min(100, floor(.time + bs_age))], discount = drq)
      q_default <- u_bs * adj_factor
    }) |>
      add_reactevt(name_evt = "death", input = {
        curtime <- Inf
      })
  }
  res <- NULL
  utils::capture.output(res <- suppressMessages(run_sim(
    npats = n_patients, n_sim = 1, psa_bool = FALSE, arm_list = c("int", "noint"),
    common_all_inputs = common_all_inputs, common_pt_inputs = common_pt_inputs,
    unique_pt_inputs = unique_pt_inputs, init_event_list = init_event_list,
    evt_react_list = evt_react_list, util_ongoing_list = "q_default",
    cost_instant_list = if (cycles) "cost_trt", cost_cycle_list = if (!cycles) "cost_trt",
    ipd = 2, input_out = c("luck", "time_cov"))), type = "message")
  res[[1]][[1]]
}
for (cycles in c(TRUE, FALSE)) {
  cyc <- pex_example(if (cycles) "cycles_sim" else "no_cycles_sim")
  cyc_label <- paste0("example_avoiding_cycles, ", if (cycles) "with" else "without",
                      " cycles")
  cyc_source <- paste0("WARDEN's article example_avoiding_cycles, its own code, ",
                       format(cyc$settings$patients, big.mark = ","), " patients")
  cyc_base <- pex_run(cyc)$summary
  checks[[paste0("warden_", if (cycles) "cycles" else "no_cycles")]] <- ssd_rows(
    cyc_label, cyc_base$strategy, cyc_base, cycles_vignette(cyc$settings$patients, cycles),
    ssd_all, cyc_source)
}

# WARDEN's article "Example with IPD trial data" (example_ipd) as its code
# writes it, run by WARDEN, with the patients' sex and age and the
# coefficients of the fitted curves of PExEasy's example (the article draws
# the former unseeded and fits the latter with flexsurv).
ipd_vignette <- function(sex, age, coef_os, coef_ttp) {
  common_all_inputs <- eval(bquote(add_item(
    OS.scale = .(coef_os[[2]]), OS.shape = .(coef_os[[1]]), OS.coef.int = .(coef_os[[3]]),
    TTP.scale = .(coef_ttp[[2]]), TTP.shape = .(coef_ttp[[1]]),
    TTP.coef.int = .(coef_ttp[[3]]),
    util.PFS = 0.6, util.PPS = 0.4, disutil.PAE = -0.02,
    cost.drug.int = 85000, cost.drug.ref = 29000, cost.admin.SC = 150, cost.admin.oral = 300,
    cost.dm.PFS = 3000, cost.dm.PPS = 5000, cost.ae.int = 2200, cost.ae.ref = 1400)))
  common_pt_inputs <- eval(bquote(add_item(
    Sex = as.numeric(.(sex)[i]),
    BLAge = as.numeric(.(age)[i]),
    nat.death = rcond_gompertz(1, shape = if (Sex == 1) {0.102} else {0.115},
                               rate = if (Sex == 1) {0.000016} else {0.0000041},
                               lower_bound = BLAge))))
  unique_pt_inputs <- add_item(
    fl.int = 0, fl.prog = 0, fl.ontx = 1, fl.PAE = 0, pfs.time = NA,
    q_default = ifelse(fl.prog == 0, util.PFS, util.PPS),
    q_default_inst = 0,
    c_default = ifelse(fl.prog == 0, cost.dm.PFS, cost.dm.PPS) +
      if (arm == "int") {(cost.drug.int + cost.admin.SC * 12 + cost.ae.int) * fl.ontx} else
      {cost.drug.ref + cost.ae.ref},
    c_default_inst = 0)
  init_event_list <- add_tte(arm = c("int", "ref"),
                             evts = c("Start", "TxDisc", "Progression", "PAE", "Death"),
                             input = {
    Start <- 0
    Progression <- draw_tte(1, 'weibull', coef1 = TTP.shape,
                            coef2 = TTP.scale + ifelse(arm == "int", TTP.coef.int, 0),
                            seed = as.numeric(paste0(1, i, simulation)))
    TxDisc <- Inf
    Death <- min(draw_tte(1, 'weibull', coef1 = OS.shape,
                          coef2 = OS.scale + ifelse(arm == "int", OS.coef.int, 0),
                          seed = as.numeric(paste0(42, i, simulation))), nat.death)
    PAE <- draw_tte(1, 'exp', coef1 = -log(1 - ifelse(arm == "int", 0.05, 0.15)))
  })
  c_formula <- quote(ifelse(fl.prog == 0, cost.dm.PFS, cost.dm.PPS) +
    if (arm == "int") {(cost.drug.int + cost.admin.SC * 12 + cost.ae.int) * fl.ontx} else
    {cost.drug.ref + cost.ae.ref})
  evt_react_list <- eval(bquote(
    add_reactevt(name_evt = "Start", input = {
      fl.int = ifelse(arm == "int", 1, 0)
      q_default = ifelse(fl.prog == 0, util.PFS, util.PPS)
      c_default = .(c_formula)
      c_default_inst = cost.admin.oral
    }) |>
      add_reactevt(name_evt = "TxDisc", input = {
        q_default = ifelse(fl.prog == 0, util.PFS, util.PPS)
        c_default = .(c_formula)
        fl.ontx = 0
      }) |>
      add_reactevt(name_evt = "Progression", input = {
        q_default = ifelse(fl.prog == 0, util.PFS, util.PPS)
        c_default = .(c_formula)
        pfs.time = curtime
        fl.prog = 1
        if (arm == "int") {modify_event(c("TxDisc" = curtime))}
      }) |>
      add_reactevt(name_evt = "Death", input = {
        q_default = ifelse(fl.prog == 0, util.PFS, util.PPS)
        c_default = .(c_formula)
        curtime = Inf
      }) |>
      add_reactevt(name_evt = "PAE", input = {
        fl.PAE = 1
        q_default = ifelse(fl.prog == 0, util.PFS, util.PPS)
        q_default_inst = disutil.PAE
        c_default = .(c_formula)
        if (fl.prog == 0) {
          modify_event(c("Progression" = max(draw_tte(1, 'weibull', coef1 = TTP.shape,
            coef2 = TTP.scale + TTP.coef.int * fl.int, beta_tx = 1.2,
            seed = as.numeric(paste0(1, i, simulation))), curtime)))
        }
      })))
  res <- NULL
  utils::capture.output(res <- suppressMessages(run_sim(
    npats = length(sex), n_sim = 1, psa_bool = FALSE, arm_list = c("int", "ref"),
    common_all_inputs = common_all_inputs, common_pt_inputs = common_pt_inputs,
    unique_pt_inputs = unique_pt_inputs, init_event_list = init_event_list,
    evt_react_list = evt_react_list, util_ongoing_list = "q_default",
    util_instant_list = "q_default_inst", cost_ongoing_list = "c_default",
    cost_instant_list = "c_default_inst",
    input_out = c("BLAge", "Sex", "nat.death", "pfs.time"))), type = "message")
  res[[1]][[1]]
}
ipd <- pex_example("ipd_sim")
ipd_pd <- ipd$patient_data
ipd_par <- stats::setNames(ipd$parameters$value, ipd$parameters$name)
ipd_base <- pex_run(ipd)$summary
checks$warden_ipd <- ssd_rows(
  "example_ipd, base case", ipd_base$strategy, ipd_base,
  ipd_vignette(ipd_pd$value[ipd_pd$variable == "SEX"], ipd_pd$value[ipd_pd$variable == "AGE"],
               ipd_par[c("OS.shape", "OS.scale", "OS.coef.int")],
               ipd_par[c("TTP.shape", "TTP.scale", "TTP.coef.int")]),
  ssd_all, paste0("WARDEN's article example_ipd, its own code, ",
                  format(ipd$settings$patients, big.mark = ","), " patients"))
# The same model with 1,000 simulated patients drawn from the trial's 500
# with WARDEN's replicate_profiles(), with replacement, each woman weighted
# twice. The article's code is given the rows that WARDEN's run draws: the
# first run's own numbers start at the first substream of the state that
# set.seed(seed) gives under L'Ecuyer-CMRG, and the model draws no other
# number before them.
ipd_sex <- ipd_pd$value[ipd_pd$variable == "SEX"]
ipd_age <- ipd_pd$value[ipd_pd$variable == "AGE"]
ipd_weight <- ifelse(ipd_sex == 0, 2, 1)
ipd_drawn <- ipd
ipd_drawn$patient_data <- rbind(ipd_pd, data.frame(patient = seq_along(ipd_sex),
                                                   variable = "weight", value = ipd_weight))
ipd_drawn$settings[c("patients", "patient_rows", "patient_weight")] <-
  list(1000L, "with_replacement", "weight")
ipd_rows <- local({
  kind <- RNGkind()
  had_seed <- exists(".Random.seed", envir = globalenv(), inherits = FALSE)
  old_seed <- if (had_seed) get(".Random.seed", envir = globalenv())
  on.exit({
    do.call(RNGkind, as.list(kind))
    if (had_seed) assign(".Random.seed", old_seed, envir = globalenv())
    else rm(".Random.seed", envir = globalenv())
  })
  RNGkind("L'Ecuyer-CMRG")
  set.seed(ipd$settings$simulation_seed)
  assign(".Random.seed", parallel::nextRNGSubStream(get(".Random.seed", envir = globalenv())),
         envir = globalenv())
  replicate_profiles(data.frame(row = seq_along(ipd_sex)), 1000L,
                     probabilities = ipd_weight, replacement = TRUE)
})
ipd_drawn_base <- pex_run(ipd_drawn)$summary
checks$warden_ipd_drawn <- ssd_rows(
  "example_ipd, 1,000 patients drawn from the trial's 500 (women weighted twice)",
  ipd_drawn_base$strategy, ipd_drawn_base,
  ipd_vignette(ipd_sex[ipd_rows], ipd_age[ipd_rows],
               ipd_par[c("OS.shape", "OS.scale", "OS.coef.int")],
               ipd_par[c("TTP.shape", "TTP.scale", "TTP.coef.int")]),
  ssd_all, paste0("WARDEN's article example_ipd, its own code, on the patients ",
                  "replicate_profiles() draws in WARDEN's run"))

# WARDEN's article on the colon cancer model of Degeling et al. (2025)
# (example_colon_degeling) as its code writes it, run by WARDEN: the "one to
# one conversion", the reworked model with costs counted per cycle, and the
# reworked model's probabilistic case with the article's 1,000 patients and 5
# samples. The article's code is the tests' helper pex_colon_vignette(), read
# from tests/testthat/helper-pex.R so that both check the same code.
read_helper <- function(name) {
  for (e in parse(file.path("tests", "testthat", "helper-pex.R"), keep.source = FALSE)) {
    if (is.call(e) && identical(e[[1L]], as.name("<-")) && identical(e[[2L]], as.name(name))) {
      return(eval(e[[3L]], globalenv()))
    }
  }
  stop("tests/testthat/helper-pex.R has no ", name, "().")
}
pex_colon_vignette <- read_helper("pex_colon_vignette")
colon_source <- function(n) {
  paste0("WARDEN's article example_colon_degeling, its own code, ",
         format(n, big.mark = ","), " patients")
}
colon <- pex_example("colon_sim")
colon_cycles <- pex_example("colon_cycles_sim")
colon_n <- colon$settings$patients
colon_base <- pex_run(colon)$summary
colon_cycles_base <- pex_run(colon_cycles)$summary
colon_psa_model <- colon_cycles
colon_psa_model$settings$patients <- 1000L
colon_psa <- pex_run_psa(colon_psa_model, n_sim = colon_cycles$analysis_settings$psa_samples)
colon_psa_ref <- pex_colon_vignette(1000L, TRUE, colon_psa$n_sim, TRUE)[[1]]
checks$warden_colon <- rbind(
  ssd_rows("example_colon_degeling, one to one conversion, base case", colon_base$strategy,
           colon_base, pex_colon_vignette(colon_n)[[1]][[1]], ssd_all, colon_source(colon_n)),
  ssd_rows("example_colon_degeling, costs per cycle, base case", colon_cycles_base$strategy,
           colon_cycles_base, pex_colon_vignette(colon_n, TRUE)[[1]][[1]], ssd_all,
           colon_source(colon_n)),
  do.call(rbind, lapply(seq_len(colon_psa$n_sim), function(k) {
    ssd_rows(paste0("example_colon_degeling, costs per cycle, PSA sample ", k, " of ",
                    colon_psa$n_sim),
             colon_psa$strategies,
             list(cost = unname(colon_psa$cost[k, ]), qaly = unname(colon_psa$qaly[k, ])),
             colon_psa_ref[[k]], ssd_two, colon_source(1000L))
  })))

# WARDEN's article example_ssd_constrained as its code writes it, run by
# WARDEN, and PExEasy's example beds_sim (D90): the 1,000
# patients of each strategy share 650 beds, and those who fall sicker when no
# bed is free queue for one and die sooner. The article also runs the model
# not constrained and with 1,000 beds, which never run out, and its one-way
# analysis with 100 patients, 1,000 beds and run_sim()'s discount rates of
# 3%, and its "simple PSA": 10 runs of 100 patients with 65 beds and the
# inputs fixed, which pex_replicate() repeats. The article's code is the
# tests' helper pex_constrained_vignette(). A model that is not constrained
# refuses resources (D392), so the article's run not constrained is compared
# with the constrained model given a bed for each patient, for which no one
# waits: the same runs, the same numbers.
pex_constrained_vignette <- read_helper("pex_constrained_vignette")
cons_source <- function(n) {
  paste0("WARDEN's article example_ssd_constrained, its own code, ",
         format(n, big.mark = ","), " patients")
}
cons <- pex_example("beds_sim")
cons_n <- cons$settings$patients
cons_beds <- cons$resources$name == "beds"
cons_beds_n <- as.integer(cons$resources$expression[cons_beds])
# The share of each strategy's patients who queued for a bed, and the mean
# time in the queue of those who did, as the article works them out from
# WARDEN's patient data and as PExEasy's table of patients gives them.
queue_rows <- function(label, res, ref) {
  md <- as.data.frame(ref$merged_df)
  queued <- tapply(md$had_to_queue, list(md$arm, md$pat_id), max)
  waited <- tapply(md$time_in_queue, list(md$arm, md$pat_id), mean, na.rm = TRUE)
  p <- res$patients
  st <- res$summary$strategy
  ours_q <- vapply(st, \(s) mean(p$queued[p$strategy == s]), numeric(1))
  ours_w <- vapply(st, \(s) mean(p$time_in_queue[p$strategy == s], na.rm = TRUE), numeric(1))
  theirs_q <- rowMeans(queued)[st]
  theirs_w <- vapply(st, \(s) mean(waited[s, ], na.rm = TRUE), numeric(1))
  keep <- !is.nan(theirs_w) | !is.nan(ours_w)
  rbind(
    compare("WARDEN simulation", cons_source(nrow(p) / length(st)), label,
            "share of patients who queued for a bed", st, unname(ours_q), unname(theirs_q),
            exact(ours_q)),
    compare("WARDEN simulation", cons_source(nrow(p) / length(st)), label,
            "mean years in the queue of those who queued", st[keep], unname(ours_w[keep]),
            unname(theirs_w[keep]), exact(ours_w[keep])))
}
cons_base <- pex_run(cons)
cons_base_ref <- pex_constrained_vignette(cons_n, cons_beds_n)[[1]][[1]]
cons_open <- cons
cons_open$resources$expression[cons_beds] <- as.character(cons_n)
cons_open_res <- pex_run(cons_open)$summary
cons_open_ref <- pex_constrained_vignette(cons_n, cons_beds_n, constrained = FALSE)[[1]][[1]]
cons_roomy <- cons
cons_roomy$resources$expression[cons_beds] <- "1000"
cons_roomy_res <- pex_run(cons_roomy)$summary
cons_roomy_ref <- pex_constrained_vignette(cons_n, 1000L)[[1]][[1]]
cons_dsa_model <- cons
cons_dsa_model$settings$patients <- 100L
cons_dsa_model$settings$discount_costs <- 0.03
cons_dsa_model$settings$discount_effects <- 0.03
cons_dsa_model$resources$expression[cons_beds] <- "1000"
cons_dsa_model$items$expression[cons_dsa_model$items$name == "random_seed_sicker_i"] <-
  "sample(1:1000, 1000, replace = FALSE)"
cons_dsa <- pex_run_dsa(cons_dsa_model)$runs
cons_dsa_ref <- pex_constrained_vignette(100L, 1000L, one_way = TRUE)
cons_few <- cons
cons_few$resources$expression[cons_beds] <- "65"
cons_rep <- pex_replicate(cons_few, n = 10L, patients = 100L)$runs
cons_rep_ref <- pex_constrained_vignette(100L, 65L, n_runs = 10L)[[1]]
cons_par <- cons$parameters$name
checks$warden_constrained <- rbind(
  ssd_rows("example_ssd_constrained, base case", cons_base$summary$strategy, cons_base$summary,
           cons_base_ref, ssd_all, cons_source(cons_n)),
  queue_rows("example_ssd_constrained, base case", cons_base, cons_base_ref),
  ssd_rows("example_ssd_constrained, a bed for each patient, against not constrained",
           cons_open_res$strategy, cons_open_res, cons_open_ref, ssd_all, cons_source(cons_n)),
  ssd_rows("example_ssd_constrained, 1,000 beds", cons_roomy_res$strategy, cons_roomy_res,
           cons_roomy_ref, ssd_all, cons_source(cons_n)),
  do.call(rbind, lapply(seq_along(cons_dsa_ref), function(k) {
    par <- cons_par[(k - 1L) %% length(cons_par) + 1L]
    bound <- if (k <= length(cons_par)) "low" else "high"
    r <- cons_dsa[cons_dsa$parameter == par & cons_dsa$bound == bound, ]
    ssd_rows(paste0("example_ssd_constrained, one-way: ", par, " ", bound, " (",
                    format(r$value[1], digits = 6), ")"),
             r$strategy, r, cons_dsa_ref[[k]][[1]], ssd_two, cons_source(100L))
  })),
  do.call(rbind, lapply(seq_along(cons_rep_ref), function(k) {
    r <- cons_rep[cons_rep$run == k, ]
    ssd_rows(paste0("example_ssd_constrained, simple PSA with 65 beds, run ", k, " of ",
                    length(cons_rep_ref)),
             r$strategy, r, cons_rep_ref[[k]], ssd_two, cons_source(100L))
  })))

# WARDEN's article on the Scottish cardiovascular disease model of Lin and
# Briggs (2026) (example_ScotCVD_LinBriggs) as its code writes it, run by
# WARDEN with the article's 30,000 patients, and PExEasy's example
# scotcvd_sim (D91), whose costs and utilities use adj_val() with
# vectorized = TRUE. The article reads its coefficients from the workbook
# data/CVDparameters.xlsx of WARDEN's sources with readxl, which PExEasy does
# not use; the tests' helper pex_scotcvd_vignette() holds the workbook's
# values, which are compared with the workbook itself when readxl is
# installed and the workbook is present.
pex_scotcvd_vignette <- read_helper("pex_scotcvd_vignette")
scot <- pex_example("scotcvd_sim")
scot_n <- scot$settings$patients
scot_base <- pex_run(scot)$summary
scot_source <- paste0("WARDEN's article example_ScotCVD_LinBriggs, its own code, ",
                      format(scot_n, big.mark = ","), " patients")
scot_workbook <- file.path("data", "CVDparameters.xlsx")
scot_sheets <- if (has("readxl") && file.exists(scot_workbook)) {
  for (e in as.list(body(pex_scotcvd_vignette))) {
    if (is.call(e) && identical(e[[1L]], as.name("<-")) &&
        identical(e[[2L]], as.name("list_coef"))) {
      copy <- eval(e[[3L]], baseenv())
      break
    }
  }
  vapply(names(copy), function(s) {
    identical(copy[[s]], as.data.frame(readxl::read_excel(scot_workbook, sheet = s)))
  }, logical(1))
}
checks$warden_scotcvd <- rbind(
  ssd_rows("example_ScotCVD_LinBriggs, base case", scot_base$strategy, scot_base,
           pex_scotcvd_vignette(scot_n)[[1]][[1]], ssd_all, scot_source),
  if (length(scot_sheets)) {
    compare("WARDEN simulation", paste0("the workbook ", scot_workbook, ", read by ",
                                        version_of("readxl")),
            "example_ScotCVD_LinBriggs, the tests' copy of the workbook",
            paste0("sheets identical, of ", length(scot_sheets), " (",
                   paste(names(scot_sheets), collapse = ", "), ")"),
            "All", sum(scot_sheets), length(scot_sheets), 0)
  })

# Closed forms. Simulated means agree with expected values within three
# Monte Carlo standard errors (from the patients' own totals). One strategy;
# costs and effects discounted continuously at the same rate, rho = log(1.035).
mc_rows <- function(label, res, quantity, column, reference, outcome = NULL) {
  p <- res$patients
  x <- if (is.null(outcome)) p[[column]] else p[[outcome]]
  n <- length(x)
  compare("Simulation, closed forms",
          paste0("Expected value of the model's distribution, ",
                 format(n, big.mark = ","), " patients"),
          label, quantity, p$strategy[1], mean(x), reference, n_se * stats::sd(x) / sqrt(n))
}
rho <- log(1.035)
one_death <- function(time_formula, parameters, patients = 20000L) {
  pex_model(
    type = "des",
    settings = pex_settings(discount_costs = 0.035, discount_effects = 0.035,
                            patients = patients),
    strategies = "All",
    parameters = parameters,
    items = data.frame(name = c("q", "c", "c_death"), level = "patient_strategy",
                       expression = c("u", "c_year", "0")),
    events = data.frame(name = c("start", "death")),
    reactions = data.frame(event = c("", "", "death"), action = c("schedule", "schedule", "set"),
                           target = c("start", "death", "c_death"),
                           expression = c("0", time_formula, "c_once")) |>
      rbind(data.frame(event = "death", action = "end", target = "", expression = "")),
    outcomes = data.frame(variable = c("q", "c", "c_death"), kind = c("qaly", "cost", "cost"),
                          accrual = c("ongoing", "ongoing", "instant")))
}
death_par <- function(...) {
  x <- c(..., u = 0.8, c_year = 1500, c_once = 10000)
  data.frame(name = names(x), value = unname(x))
}
# Exponential: life expectancy 1/lambda; discounted, 1/(lambda + rho); a cost
# at death, c E[exp(-rho T)] = c lambda / (lambda + rho).
lambda <- 0.08
expo <- pex_run(one_death("rexp(1, lambda)", death_par(lambda = lambda)))
# Weibull (R's shape and scale): life expectancy scale * gamma(1 + 1/shape);
# the discounted values by numerical integration of S(t) exp(-rho t).
wsh <- 1.4
wsc <- 14
weib <- pex_run(one_death("rweibull(1, shape, scale)", death_par(shape = wsh, scale = wsc)))
w_disc <- stats::integrate(\(t) stats::pweibull(t, wsh, wsc, lower.tail = FALSE) * exp(-rho * t),
                           0, Inf, rel.tol = 1e-12)$value
w_death <- stats::integrate(\(t) stats::dweibull(t, wsh, wsc) * exp(-rho * t), 0, Inf,
                            rel.tol = 1e-12)$value
checks$des_closed <- rbind(
  mc_rows("Exponential death (rate 0.08)", expo, "life years, undiscounted", "ly_undisc",
          1 / lambda),
  mc_rows("Exponential death (rate 0.08)", expo, "life years, discounted", "ly",
          1 / (lambda + rho)),
  mc_rows("Exponential death (rate 0.08)", expo, "QALYs, discounted (utility 0.8)", "qaly",
          0.8 / (lambda + rho)),
  mc_rows("Exponential death (rate 0.08)", expo,
          "cost, discounted (1,500 a year and 10,000 at death)", "cost",
          1500 / (lambda + rho) + 10000 * lambda / (lambda + rho)),
  mc_rows("Weibull death (shape 1.4, scale 14)", weib, "life years, undiscounted", "ly_undisc",
          wsc * gamma(1 + 1 / wsh)),
  mc_rows("Weibull death (shape 1.4, scale 14)", weib, "life years, discounted", "ly", w_disc),
  mc_rows("Weibull death (shape 1.4, scale 14)", weib, "QALYs, discounted (utility 0.8)",
          "qaly", 0.8 * w_disc),
  mc_rows("Weibull death (shape 1.4, scale 14)", weib,
          "cost, discounted (1,500 a year and 10,000 at death)", "cost",
          1500 * w_disc + 10000 * w_death)
)

# Each year of the exponential model. In year k (from time k - 1 up to k), a
# patient who dies at T lives min(max(T - (k - 1), 0), 1) years, discounted
# (exp(-rho (k - 1)) - exp(-rho min(max(T, k - 1), k))) / rho, and the cost
# at death is 10,000 exp(-rho T) if k - 1 <= T < k; the share alive at time
# t is exp(-lambda t). The expected values, and the standard errors of the
# means, come from the distribution of T by numerical integration.
expo_n <- nrow(expo$patients)
expo_source <- paste0("Expected value of the model's distribution, ",
                      format(expo_n, big.mark = ","), " patients")
expo_year <- function(quantity, pex, h, k) {
  moment <- function(p) {
    stats::integrate(\(t) h(t)^p * lambda * exp(-lambda * t), k - 1, k,
                     rel.tol = 1e-12)$value + h(k)^p * exp(-lambda * k)
  }
  m1 <- moment(1)
  compare("Simulation, closed forms", expo_source, "Exponential death (rate 0.08)",
          quantity, "All", pex, m1, n_se * sqrt((moment(2) - m1^2) / expo_n))
}
expo_death <- expo$cycles_by_category[expo$cycles_by_category$category == "c_death", ]
expo_alive <- function(t) expo$survival$alive[findInterval(t, expo$survival$time)]
checks$des_closed_years <- do.call(rbind, lapply(c(1, 5, 10, 20), function(k) {
  rbind(
    expo_year(paste0("life years in year ", k, ", undiscounted"), expo$cycles$All$ly[k],
              \(t) pmin(pmax(t - (k - 1), 0), 1), k),
    expo_year(paste0("life years in year ", k, ", discounted"), expo$cycles$All$ly_disc[k],
              \(t) (exp(-rho * (k - 1)) - exp(-rho * pmin(pmax(t, k - 1), k))) / rho, k),
    expo_year(paste0("cost at death in year ", k, ", discounted"), expo_death$cost_disc[k],
              \(t) ifelse(t >= k - 1 & t < k, 10000 * exp(-rho * t), 0), k),
    compare("Simulation, closed forms", expo_source, "Exponential death (rate 0.08)",
            paste0("share alive at time ", k), "All", expo_alive(k), exp(-lambda * k),
            n_se * sqrt(exp(-lambda * k) * (1 - exp(-lambda * k)) / expo_n))
  )
}))

# pex_example("exacerbations") with 20,000 patients (D131): exacerbations
# come at each patient's own rate l, drawn from a gamma distribution
# (WARDEN's "poisgamma"), each is fatal with probability p, and patients die
# of other causes at rate mu, over H = 10 years. Given l, the hazard of death
# is h = mu + l p, so the expected time alive is A(h) = (1 - exp(-h H)) / h,
# discounted A(h + rho). Exacerbations come at rate l while the patient is
# alive, the fatal one counted, so their expected number is l A(h),
# discounted l A(h + rho); pairs of them at s < t come at rate
# l^2 (1 - p) exp(-h t), so the count's expected square is
# l A(h) + 2 l^2 (1 - p) B(h), with B(h) = (1 - exp(-h H) (1 + h H)) / h^2.
# The expected values average these over the gamma distribution of l by
# numerical integration. The strategies share each patient's draws, so the
# standard errors of the differences come from the patients' paired
# results. WARDEN draws at most the 99.99% quantile of the count without
# deaths (61 times with usual care, 47 with the new treatment), which leaves
# out fewer than 0.001 exacerbations a patient.
exac <- pex_example("exacerbations")
exac_n <- 20000L
exac$settings$patients <- exac_n
exac_p <- pex_run(exac)$patients
exac_v <- stats::setNames(exac$parameters$value, exac$parameters$name)
exac_source <- paste0("Expected value of the model's distribution, ",
                      format(exac_n, big.mark = ","), " patients")
exac_label <- "Recurring exacerbations, pex_example(\"exacerbations\")"
exac_exact <- function(strategy) {
  new <- strategy == "new_treatment"
  rate <- exac_v[["rate_exac"]] * if (new) exac_v[["rr_exac"]] else 1
  c_year <- exac_v[["c_care"]] + if (new) exac_v[["c_drug"]] else 0
  theta <- exac_v[["theta_exac"]]
  p <- exac_v[["p_fatal"]]
  H <- exac_v[["horizon"]]
  A <- function(h) -expm1(-h * H) / h
  B <- function(h) (1 - exp(-h * H) * (1 + h * H)) / h^2
  h <- function(l) exac_v[["mortality"]] + l * p
  over <- function(f) {
    stats::integrate(\(l) f(l) * stats::dgamma(l, shape = theta, rate = theta / rate), 0, Inf,
                     rel.tol = 1e-12)$value
  }
  n1 <- over(\(l) l * A(h(l)))
  c(ly_undisc = over(\(l) A(h(l))), ly = over(\(l) A(h(l) + rho)),
    qaly = over(\(l) (exac_v[["u_base"]] - exac_v[["qaly_exac"]] * l) * A(h(l) + rho)),
    cost = over(\(l) (c_year + exac_v[["c_exac"]] * l) * A(h(l) + rho)),
    n_exac = n1,
    n_exac_var = over(\(l) l * A(h(l)) + 2 * l^2 * (1 - p) * B(h(l))) - n1^2)
}
exac_quantities <- c(ly_undisc = "life years, undiscounted", ly = "life years, discounted",
                     qaly = "QALYs, discounted", cost = "cost, discounted",
                     n_exac = "exacerbations per patient")
# Each strategy's means and the variance of its counts, whose standard error
# is sqrt((m4 - s^4) / n), with the fourth central moment m4.
exac_rows <- function(strategy) {
  x <- exac_p[exac_p$strategy == strategy, ]
  ex <- exac_exact(strategy)
  y <- x$n_exac
  m4 <- mean((y - mean(y))^4)
  rbind(
    compare("Simulation, closed forms", exac_source, exac_label,
            unname(exac_quantities), strategy,
            vapply(names(exac_quantities), \(k) mean(x[[k]]), numeric(1)),
            ex[names(exac_quantities)],
            vapply(names(exac_quantities), \(k) n_se * stats::sd(x[[k]]) / sqrt(exac_n),
                   numeric(1))),
    compare("Simulation, closed forms", exac_source, exac_label,
            "variance of the exacerbations per patient", strategy, stats::var(y),
            ex[["n_exac_var"]], n_se * sqrt((m4 - stats::var(y)^2) / exac_n))
  )
}
exac_usual <- exac_p[exac_p$strategy == "usual_care", ]
exac_new <- exac_p[exac_p$strategy == "new_treatment", ]
stopifnot(identical(exac_usual$patient, exac_new$patient))
exac_diff <- exac_exact("new_treatment") - exac_exact("usual_care")
exac_inc <- c("cost", "qaly", "n_exac")
exac_d <- lapply(exac_inc, \(k) exac_new[[k]] - exac_usual[[k]])
checks$des_closed_recurrent <- rbind(
  exac_rows("usual_care"), exac_rows("new_treatment"),
  compare("Simulation, closed forms", exac_source, exac_label,
          paste("incremental", exac_quantities[exac_inc]), "new_treatment vs usual_care",
          vapply(exac_d, mean, numeric(1)), exac_diff[exac_inc],
          vapply(exac_d, \(d) n_se * stats::sd(d) / sqrt(exac_n), numeric(1)))
)

# An illness-death model in continuous time: from Healthy to Sick and to Dead,
# and from Sick to Dead, with Weibull hazards in the time since the start
# (clock forward; R's shape and scale), the competing times drawn at the
# start. At Sick, the time of death is drawn again from the Sick-to-Dead
# curve, given survival to now, with WARDEN's qcond_weibull(). The time in
# each state is counted over time by an item that is 1 while the patient is
# in it: the time Healthy as the QALYs and the time Sick as the cost, so the
# patient data hold each patient's times.
ms_par <- c(a_hs = 1.3, b_hs = 8, a_hd = 1.1, b_hd = 25, a_sd = 1.6, b_sd = 12)
ms_n <- 20000L
ms <- pex_model(
  name = "Illness-death, Weibull hazards",
  type = "des",
  settings = pex_settings(discount_costs = 0.035, discount_effects = 0.035, patients = ms_n),
  strategies = "All",
  parameters = data.frame(name = names(ms_par), value = unname(ms_par)),
  items = data.frame(name = c("in_healthy", "in_sick"), level = "patient_strategy",
                     expression = c("1", "0")),
  events = data.frame(name = c("start", "sick", "death")),
  reactions = data.frame(
    event = c("", "", "", "sick", "sick", "sick", "death"),
    action = c("schedule", "schedule", "schedule", "set", "set", "change_time", "end"),
    target = c("start", "sick", "death", "in_healthy", "in_sick", "death", ""),
    expression = c("0", "rweibull(1, a_hs, b_hs)", "rweibull(1, a_hd, b_hd)", "0", "1",
                   "time + qcond_weibull(runif(1), a_sd, b_sd, time)", "")),
  outcomes = data.frame(variable = c("in_healthy", "in_sick"), kind = c("qaly", "cost")))
ms_patients <- pex_run(ms)$patients
ms_times <- list(
  "time Healthy, undiscounted" = ms_patients$qaly_undisc,
  "time Healthy, discounted" = ms_patients$qaly,
  "time Sick, undiscounted" = ms_patients$cost_undisc,
  "time Sick, discounted" = ms_patients$cost)
ms_mean <- vapply(ms_times, mean, numeric(1))
ms_se <- vapply(ms_times, \(x) stats::sd(x) / sqrt(ms_n), numeric(1))
ms_label <- "Illness-death, Weibull hazards (clock forward)"

if (has("flexsurv", "survival")) {
  # flexsurv: the same three hazards as fitted models whose parameters are
  # fixed (fixedpars = TRUE, on any data), joined as a multi-state model.
  # totlos.fs() integrates the transition probabilities (Kolmogorov's forward
  # equations) to give the expected time in each state up to a time; by 100
  # years nobody is alive. The discounted times integrate pmatrix.fs()'s
  # probabilities times exp(-rho t) by Simpson's rule (steps of 0.05 years).
  dummy <- data.frame(time = c(1, 2, 3, 4), status = c(1, 0, 1, 1))
  fixed_fit <- function(shape, scale) {
    flexsurv::flexsurvreg(survival::Surv(time, status) ~ 1, data = dummy, dist = "weibull",
                          inits = c(shape, scale), fixedpars = TRUE)
  }
  ms_tmat <- rbind(c(NA, 1, 2), c(NA, NA, 3), c(NA, NA, NA))
  ms_fits <- list(fixed_fit(ms_par[["a_hs"]], ms_par[["b_hs"]]),
                  fixed_fit(ms_par[["a_hd"]], ms_par[["b_hd"]]),
                  fixed_fit(ms_par[["a_sd"]], ms_par[["b_sd"]]))
  fmsm <- do.call(flexsurv::fmsm, c(ms_fits, list(trans = ms_tmat)))
  totlos <- flexsurv::totlos.fs(fmsm, trans = ms_tmat, t = 100)
  grid <- seq(0, 100, by = 0.05)
  pm <- flexsurv::pmatrix.fs(fmsm, trans = ms_tmat, t = grid)
  simpson <- vapply(1:2, function(j) {
    f <- vapply(pm, \(p) p[1L, j], numeric(1)) * exp(-rho * grid)
    w <- c(1, rep(c(4, 2), length.out = length(grid) - 2L), 1)
    sum(w * f) * 0.05 / 3
  }, numeric(1))
  checks$des_flexsurv <- compare(
    "Simulation, other packages",
    paste0(version_of("flexsurv"), " totlos.fs() and pmatrix.fs(); PExEasy ",
           format(ms_n, big.mark = ","), " patients"),
    ms_label, names(ms_times), "All", ms_mean,
    c(totlos[1L, 1L], simpson[1L], totlos[1L, 2L], simpson[2L]), n_se * ms_se)
}

if (has("hesim", "data.table", "flexsurv", "survival")) {
  # hesim's individual-level continuous-time state transition model from the
  # same fixed fits: its own simulation of 20,000 patients up to 100 years.
  # Each patient's time in a state, discounted continuously, comes from the
  # disease paths hesim simulates; the two means agree within n_se standard
  # errors of their difference.
  suppressMessages(library(hesim))
  hesim_patients <- hesim_data(strategies = data.table::data.table(strategy_id = 1L),
                               patients = data.table::data.table(patient_id = seq_len(ms_n)))
  set.seed(2026)
  ms_trans <- create_IndivCtstmTrans(flexsurvreg_list(ms_fits),
                                     input_data = expand(hesim_patients,
                                                         by = c("strategies", "patients")),
                                     trans_mat = ms_tmat, clock = "forward",
                                     uncertainty = "none")
  ms_hesim <- IndivCtstm$new(trans_model = ms_trans)
  ms_hesim$sim_disease(max_t = 100)
  paths <- as.data.frame(ms_hesim$disprog_)
  hesim_time <- function(state, r) {
    d <- paths[paths$from == state, ]
    v <- if (r == 0) {
      d$time_stop - d$time_start
    } else {
      (exp(-r * d$time_start) - exp(-r * d$time_stop)) / r
    }
    x <- numeric(ms_n)
    x[d$patient_id] <- v
    x
  }
  hesim_times <- list(hesim_time(1, 0), hesim_time(1, rho), hesim_time(2, 0),
                      hesim_time(2, rho))
  hesim_se <- vapply(hesim_times, \(x) stats::sd(x) / sqrt(ms_n), numeric(1))
  checks$des_hesim <- compare(
    "Simulation, other packages",
    paste0(version_of("hesim"), " IndivCtstm, ", format(ms_n, big.mark = ","),
           " patients each"),
    ms_label, names(ms_times), "All", ms_mean, vapply(hesim_times, mean, numeric(1)),
    n_se * sqrt(ms_se^2 + hesim_se^2))
}

if (has("hesim", "data.table")) {
  # hesim's vignette "Time inhomogeneous Markov individual-level models": the
  # hip replacement model in continuous time, every hazard in the time since
  # the start ("clock forward"), for women aged 60 with the parameters at
  # their expected values (the vignette draws them for a PSA). A primary
  # operation succeeds at rate 2 a year or kills at the rate of a 2% risk in a
  # year; after it, revision follows the Weibull regression and death the
  # women's mortality, which changes at 65, 75 and 85; a revision lasts a year,
  # with that operative mortality added, and a successful one is revised at the
  # rate of a 4% risk. PExEasy draws the time of death again at each event
  # and at each change of age band, exact for rates constant within bands.
  # With 200,000 patients in PExEasy and 1,000,000 in hesim, the bias of
  # WARDEN 2.0.6's seeds (D103) is 4.6 to 5.3 standard errors of the
  # difference, well beyond the limit.
  suppressMessages(library(hesim))
  ithr_n <- 200000L
  ithr_n_hesim <- 1000000L
  ithr_mr <- c(0.0067, 0.0193, 0.0535, 0.1548)
  ithr_omr <- -log(1 - 0.02)
  ithr_rrr <- -log(1 - 0.04)
  ithr_coef <- c(lngamma = 0.3740968, cons = -5.490935, age = -0.0367022, np1 = -1.344474)
  ithr_mort <- paste("ifelse(time < 5, mr_60, ifelse(time < 15, mr_65,",
                     "ifelse(time < 25, mr_75, mr_85)))")
  ithr_row <- function(event, action, target, expression = "", condition = "") {
    data.frame(event = event, action = action, target = target, expression = expression,
               condition = condition)
  }
  ithr_model <- pex_model(
    type = "des",
    name = "Hip replacement, hesim's individual-level model",
    settings = pex_settings(discount_costs = exp(0.06) - 1,
                            discount_effects = exp(0.015) - 1, patients = ithr_n),
    strategies = c("Standard", "NP1"),
    parameters = data.frame(
      name = c("ttr", "omr", "lngamma", "cons", "age_coef", "np1_coef", "mr_60", "mr_65",
               "mr_75", "mr_85", "rrr"),
      value = c(2, ithr_omr, ithr_coef, ithr_mr, ithr_rrr)),
    items = data.frame(
      name = c("state", "u", "c_med", "c_drug", "rr_scale"), level = "patient_strategy",
      expression = c("1", "0", "0", "0",
                     "exp(cons + age_coef * 60 + np1_coef * (strategy == \"NP1\"))")),
    events = data.frame(name = c("start", "success_p", "revision", "success_r", "death",
                                 "age_band", "horizon")),
    reactions = rbind(
      ithr_row("", "schedule", "start", "0"),
      ithr_row("", "schedule", "success_p", "rexp(1, ttr)"),
      ithr_row("", "schedule", "death", "rexp(1, omr)"),
      ithr_row("", "schedule", "age_band", "5"),
      ithr_row("", "schedule", "horizon", "60"),
      ithr_row("start", "set", "c_drug", "ifelse(strategy == \"NP1\", 579, 394)"),
      ithr_row("success_p", "set", "state", "2"),
      ithr_row("success_p", "set", "u", "0.85"),
      ithr_row("success_p", "schedule", "revision",
               "time + qcond_weibullPH(runif(1), exp(lngamma), rr_scale, lower_bound = time)"),
      ithr_row("success_p", "change_time", "death", paste0("time + rexp(1, ", ithr_mort, ")")),
      ithr_row("revision", "set", "state", "3"),
      ithr_row("revision", "set", "u", "0.3"),
      ithr_row("revision", "set", "c_med", "5294"),
      ithr_row("revision", "schedule", "success_r", "time + 1"),
      ithr_row("revision", "change_time", "death",
               paste0("time + rexp(1, ", ithr_mort, " + omr)")),
      ithr_row("success_r", "set", "state", "4"),
      ithr_row("success_r", "set", "u", "0.75"),
      ithr_row("success_r", "set", "c_med", "0"),
      ithr_row("success_r", "schedule", "revision", "time + rexp(1, rrr)"),
      ithr_row("success_r", "change_time", "death", paste0("time + rexp(1, ", ithr_mort, ")")),
      ithr_row("age_band", "change_time", "death", paste0("time + rexp(1, ", ithr_mort, ")"),
               "state == 2 | state == 4"),
      ithr_row("age_band", "change_time", "death",
               paste0("time + rexp(1, ", ithr_mort, " + omr)"), "state == 3"),
      ithr_row("age_band", "schedule", "age_band", "ifelse(time < 15, 15, 25)", "time < 25"),
      ithr_row("death", "end", ""),
      ithr_row("horizon", "end", "")),
    outcomes = data.frame(variable = c("u", "c_med", "c_drug"), kind = c("qaly", "cost", "cost"),
                          accrual = c("ongoing", "ongoing", "instant")))
  ithr_res <- pex_run(ithr_model)
  ithr_se <- ithr_res$mc_se
  ithr_events <- ithr_res$events[ithr_res$events$event == "revision", ]

  # hesim: the vignette's model with fixed parameters.
  ithr_dat <- hesim_data(
    strategies = data.table::data.table(strategy_id = 1:2,
                                        strategy_name = c("Standard", "NP1")),
    patients = data.table::data.table(patient_id = seq_len(ithr_n_hesim), age = 60),
    states = data.table::data.table(state_id = 1:4,
                                    state_name = c("Primary THR", "Successful primary",
                                                   "Revision THR", "Successful revision")))
  ithr_tmat <- rbind(c(NA, 1, NA, NA, 2), c(NA, NA, 3, NA, 4), c(NA, NA, NA, 5, 6),
                     c(NA, NA, 7, NA, 8), c(NA, NA, NA, NA, NA))
  colnames(ithr_tmat) <- rownames(ithr_tmat) <- c(ithr_dat$states$state_name, "Death")
  ithr_cons <- function(v) data.table::data.table(cons = v)
  ithr_pwexp <- function(rates) {
    params_surv(coefs = stats::setNames(lapply(log(rates), ithr_cons),
                                        paste0("time_", c(0, 5, 15, 25))),
                aux = list(time = c(0, 5, 15, 25)), dist = "pwexp")
  }
  ithr_params <- params_surv_list(
    params_surv(coefs = list(rate = ithr_cons(log(2))), dist = "exp"),
    params_surv(coefs = list(rate = ithr_cons(log(ithr_omr))), dist = "exp"),
    params_surv(coefs = list(shape = ithr_cons(ithr_coef[["lngamma"]]),
                             scale = data.table::data.table(cons = ithr_coef[["cons"]],
                                                            age = ithr_coef[["age"]],
                                                            np1 = ithr_coef[["np1"]])),
                dist = "weibullPH"),
    ithr_pwexp(ithr_mr),
    params_surv(coefs = list(est = ithr_cons(1)), dist = "fixed"),
    ithr_pwexp(ithr_mr + ithr_omr),
    params_surv(coefs = list(rate = ithr_cons(log(ithr_rrr))), dist = "exp"),
    ithr_pwexp(ithr_mr))
  ithr_input <- expand(ithr_dat, by = c("strategies", "patients"))
  ithr_input[, cons := 1]
  ithr_input[, np1 := as.numeric(strategy_id == 2L)]
  ithr_fixed <- function(x) {
    create_StateVals(stateval_tbl(x, dist = "fixed"), n = 1, hesim_data = ithr_dat,
                     method = if ("strategy_id" %in% names(x)) "starting" else "wlos")
  }
  set.seed(2026)
  ithr_hesim <- IndivCtstm$new(
    trans_model = create_IndivCtstmTrans(ithr_params, input_data = ithr_input,
                                         trans_mat = ithr_tmat, clock = "forward",
                                         start_age = 60),
    utility_model = ithr_fixed(data.table::data.table(state_id = 1:4,
                                                      est = c(0, 0.85, 0.3, 0.75))),
    cost_models = list(
      Drug = ithr_fixed(data.table::data.table(strategy_id = rep(1:2, each = 4),
                                               state_id = rep(1:4, 2),
                                               est = c(394, 0, 0, 0, 579, 0, 0, 0))),
      Medical = ithr_fixed(data.table::data.table(state_id = 1:4,
                                                  est = c(0, 0, 5294, 0)))))
  ithr_hesim$sim_disease(max_t = 60, max_age = 120)
  ithr_hesim$sim_qalys(dr = 0.015, by_patient = TRUE, lys = TRUE)
  ithr_hesim$sim_costs(dr = 0.06, by_patient = TRUE)
  # Each patient's total of each measure, in the order of the comparison.
  ithr_by_patient <- function(d, value, strategy) {
    rowsum(d[[value]][d$strategy_id == strategy],
           d$patient_id[d$strategy_id == strategy], reorder = TRUE)[, 1L]
  }
  ithr_paths <- as.data.frame(ithr_hesim$disprog_)
  ithr_q <- as.data.frame(ithr_hesim$qalys_)
  ithr_c <- as.data.frame(ithr_hesim$costs_)
  ithr_ref <- lapply(1:2, function(s) {
    # A patient still in revision at the horizon ends with a row from 3 to 3.
    revised <- ithr_paths$to == 3 & ithr_paths$from != 3 & ithr_paths$strategy_id == s
    list(cost = ithr_by_patient(ithr_c, "costs", s),
         qaly = ithr_by_patient(ithr_q, "qalys", s),
         ly = ithr_by_patient(ithr_q, "lys", s),
         revisions = tabulate(ithr_paths$patient_id[revised], nbins = ithr_n_hesim))
  })
  ithr_strategies <- c("Standard", "NP1")
  ithr_what <- c("cost, discounted", "QALYs, discounted", "life years, discounted",
                 "revisions per patient")
  ithr_pex <- unlist(lapply(ithr_strategies, function(s) {
    se <- ithr_se[ithr_se$strategy == s, ]
    c(se$mean[match(c("cost", "qaly", "ly"), se$measure)],
      ithr_events$per_patient[ithr_events$strategy == s])
  }))
  ithr_theirs <- unlist(lapply(ithr_ref, \(r) vapply(r, mean, numeric(1))))
  # PExEasy's standard errors come from its patients' results; that of its
  # revisions per patient, which it counts over all patients, from the spread
  # of hesim's patients' counts, as both simulate the same model.
  ithr_se_pex <- unlist(lapply(seq_along(ithr_strategies), function(k) {
    se <- ithr_se[ithr_se$strategy == ithr_strategies[k], ]
    c(se$se[match(c("cost", "qaly", "ly"), se$measure)],
      stats::sd(ithr_ref[[k]]$revisions) / sqrt(ithr_n))
  }))
  ithr_se_theirs <- unlist(lapply(ithr_ref, \(r) vapply(r, stats::sd, numeric(1)))) /
    sqrt(ithr_n_hesim)
  checks$des_hesim_thr <- compare(
    "Simulation, other packages",
    paste0(version_of("hesim"), " IndivCtstm, ", format(ithr_n_hesim, big.mark = ","),
           " patients; PExEasy ", format(ithr_n, big.mark = ","), " patients"),
    "Hip replacement, hesim's individual-level model (women aged 60)",
    rep(ithr_what, 2), rep(ithr_strategies, each = 4), ithr_pex, ithr_theirs,
    n_se * sqrt(ithr_se_pex^2 + ithr_se_theirs^2))
  # A million patients' paths and totals: the rest of the script needs none.
  rm(list = ls(pattern = "^ithr_"))
}

if (has("hesim", "data.table", "flexsurv", "survival")) {
  # The oncology example of Incerti and Jansen (2021, section 4.1), the paper
  # on hesim, as pex_example("cancer_sim"): the paper's Weibull curves per
  # transition, fitted to hesim's data onc3 with its code (without the
  # strategy from progression to death), the clock reset at progression,
  # death at 100, and the values at their means. The script stops if the
  # example's curves are not these fits within a tenth of each coefficient's
  # standard error: the likelihood of the curve from progression is flat in
  # its scale and age (age is not centred), so runs of the same fit differ by
  # a few hundredths of a standard error. hesim
  # simulates 1,000,000 patients of the paper's population and PExEasy
  # 200,000; the means agree within n_se standard errors of their difference.
  suppressMessages(library(hesim))
  onc_n <- 200000L
  onc_n_hesim <- 1000000L
  onc_f <- survival::Surv(time, status) ~ factor(strategy_name) + female + age
  onc_fits <- vector("list", 3L)
  for (onc_i in 1:3) {
    onc_fi <- if (onc_i == 3) stats::update(onc_f, . ~ . - factor(strategy_name)) else onc_f
    onc_fits[[onc_i]] <- flexsurv::flexsurvreg(onc_fi, data = hesim::onc3,
                                               subset = (transition_id == onc_i),
                                               dist = "weibull")
  }
  onc_model <- pex_example("cancer_sim")
  onc_par <- stats::setNames(onc_model$parameters$value, onc_model$parameters$name)
  onc_names <- c(paste0(c("shape_", "scale_", "b_new1_", "b_new2_", "b_female_", "b_age_"),
                        rep(c("sp", "sd"), each = 6)),
                 paste0(c("shape_", "scale_", "b_female_", "b_age_"), "pd"))
  onc_est <- unlist(lapply(onc_fits, \(f) unname(f$res[, "est"])))
  onc_est_se <- unlist(lapply(onc_fits, \(f) unname(f$res[, "se"])))
  stopifnot(all(abs(onc_par[onc_names] - onc_est) <= 0.1 * onc_est_se))
  onc_model$settings$patients <- onc_n
  onc_se <- pex_run(onc_model)$mc_se
  onc_strategies <- c("SOC", "New 1", "New 2")
  set.seed(2026)
  onc_patients <- data.table::data.table(patient_id = seq_len(onc_n_hesim),
                                         age = stats::rnorm(onc_n_hesim, 45, 7),
                                         female = stats::rbinom(onc_n_hesim, 1, 0.51))
  onc_dat <- hesim_data(
    strategies = data.table::data.table(strategy_id = 1:3, strategy_name = onc_strategies),
    patients = onc_patients,
    states = data.table::data.table(state_id = 1:2, state_name = c("Stable", "Progression")))
  onc_tmat <- rbind(c(NA, 1, 2), c(NA, NA, 3), c(NA, NA, NA))
  colnames(onc_tmat) <- rownames(onc_tmat) <- c("Stable", "Progression", "Dead")
  onc_fixed <- function(x, ...) {
    create_StateVals(stateval_tbl(x, dist = "fixed"), n = 1, hesim_data = onc_dat, ...)
  }
  onc_hesim <- IndivCtstm$new(
    trans_model = create_IndivCtstmTrans(flexsurvreg_list(onc_fits),
                                         expand(onc_dat, by = c("strategies", "patients")),
                                         trans_mat = onc_tmat, clock = "reset",
                                         start_age = onc_patients$age, uncertainty = "none"),
    utility_model = onc_fixed(data.table::data.table(state_id = 1:2, est = c(0.8, 0.6))),
    cost_models = list(
      Drug = onc_fixed(data.table::data.table(
        strategy_id = rep(1:3, each = 4), state_id = rep(rep(1:2, each = 2), 3),
        time_start = rep(c(0, 0.25), 6),
        est = c(2000, 2000, 1500, 1200, 12000, 12000, 1500, 1200, 15000, 15000, 1500, 1200)),
        time_reset = TRUE),
      Medical = onc_fixed(data.table::data.table(state_id = 1:2, est = c(2000, 9500)))))
  onc_hesim$sim_disease(max_age = 100)
  onc_hesim$sim_qalys(dr = 0.03, by_patient = TRUE, lys = TRUE)
  onc_hesim$sim_costs(dr = 0.03, by_patient = TRUE)
  onc_q <- as.data.frame(onc_hesim$qalys_)
  onc_c <- as.data.frame(onc_hesim$costs_)
  # Each patient's total of a measure over states (and cost categories).
  onc_by_patient <- function(d, value, strategy) {
    rowsum(d[[value]][d$strategy_id == strategy],
           d$patient_id[d$strategy_id == strategy], reorder = TRUE)[, 1L]
  }
  onc_ref <- lapply(1:3, \(s) list(cost = onc_by_patient(onc_c, "costs", s),
                                    qaly = onc_by_patient(onc_q, "qalys", s),
                                    ly = onc_by_patient(onc_q, "lys", s)))
  onc_pex <- unlist(lapply(onc_strategies, function(s) {
    se <- onc_se[onc_se$strategy == s, ]
    se$mean[match(c("cost", "qaly", "ly"), se$measure)]
  }))
  onc_se_pex <- unlist(lapply(onc_strategies, function(s) {
    se <- onc_se[onc_se$strategy == s, ]
    se$se[match(c("cost", "qaly", "ly"), se$measure)]
  }))
  onc_theirs <- unlist(lapply(onc_ref, \(r) vapply(r, mean, numeric(1))))
  onc_se_theirs <- unlist(lapply(onc_ref, \(r) vapply(r, stats::sd, numeric(1)))) /
    sqrt(onc_n_hesim)
  checks$des_hesim_onc <- compare(
    "Simulation, other packages",
    paste0(version_of("hesim"), " IndivCtstm, ", format(onc_n_hesim, big.mark = ","),
           " patients; PExEasy ", format(onc_n, big.mark = ","), " patients"),
    "Cancer, three states: the oncology example of the paper on hesim",
    rep(c("cost, discounted", "QALYs, discounted", "life years, discounted"), 3),
    rep(onc_strategies, each = 3), onc_pex, onc_theirs,
    n_se * sqrt(onc_se_pex^2 + onc_se_theirs^2))
  rm(list = ls(pattern = "^onc_"))
}

# WARDEN: what each event changes ---------------------------------------------------

# WARDEN's extract_from_reactions() reads the code PExEasy writes for the
# reactions to each event, and extract_elements_from_list() the code it
# writes for the start of each strategy. A row is an item or event that a
# statement changes, its type and whether the statement is inside a
# condition. In WARDEN's terms, an end is `curtime <- Inf`, a random number
# set is `stream$random_n`, a row for one strategy is inside a condition at
# events, scheduling at the start is an assignment, and removals and the
# release of a resource are not read. WARDEN stops on a statement holding a
# function, such as the qtimecov() call that schedules death at the start of
# no_cycles_sim: such statements are read on their own and left out, with
# their rows. The two lists of each example agree when every row is in both.
effects_view <- function(fx, at_start) {
  fx <- fx[!fx$action %in% c("remove", "release"), , drop = FALSE]
  data.frame(event = fx$event,
             name = ifelse(fx$action == "end", "curtime",
                           ifelse(fx$action == "set_random_n", paste0(fx$name, "$random_n"),
                                  fx$name)),
             type = ifelse(fx$type == "event" & !at_start, "event", "item"),
             conditional = nzchar(fx$condition) | (!at_start & nzchar(fx$strategy)))
}
warden_reading <- function(block, event) {
  rows <- list(data.frame(event = character(), name = character(), type = character(),
                          conditional = logical()))
  unread <- character()
  for (k in seq_along(block)[-1L]) {
    r <- tryCatch(extract_elements_from_list(ast_as_list(block[[k]])),
                  error = function(e) NULL)
    if (is.null(r)) {
      unread <- c(unread, deparse1(block[[k]][[2L]]))
    } else if (nrow(r) > 0L) {
      rows[[length(rows) + 1L]] <- data.frame(event = event, name = r$name, type = r$type,
                                              conditional = r$conditional_flag)
    }
  }
  rows <- do.call(rbind, rows)
  # The flag of an end with a condition, and the values of adj_val() with
  # vectorized = TRUE, which the translation checks, are the translation's own.
  list(rows = rows[!rows$name %in% c(".pex_end", ".pex_value"), , drop = FALSE],
       unread = unread)
}
in_common <- function(a, b) {
  ka <- do.call(paste, c(a, sep = "\r"))
  kb <- do.call(paste, c(b, sep = "\r"))
  keys <- union(ka, kb)
  sum(pmin(table(factor(ka, keys)), table(factor(kb, keys))))
}
effects_examples <- c(example_ssd = "ssd_sim", example_markov = "markov_sim",
                      inputs_selector = "ranges_sim",
                      example_ssd_stream = "ssd_streams_sim", example_eBC = "ebc_sim",
                      example_uncertainty = "ebc_psa_sim",
                      `example_avoiding_cycles, with cycles` = "cycles_sim",
                      `example_avoiding_cycles, without cycles` = "no_cycles_sim",
                      example_ipd = "ipd_sim",
                      `example_colon_degeling, one to one conversion` = "colon_sim",
                      `example_colon_degeling, costs per cycle` = "colon_cycles_sim",
                      example_ssd_constrained = "beds_sim",
                      example_ScotCVD_LinBriggs = "scotcvd_sim")
effects_rows <- lapply(names(effects_examples), function(article) {
  m <- pex_example(effects_examples[[article]])
  fx <- pex_event_effects(m)
  prep <- .pex_des_prepare(m)
  ours <- list(effects_view(fx[nzchar(fx$event), ], FALSE))
  theirs <- lapply(names(prep$react), \(e) warden_reading(prep$react[[e]]$react, e)$rows)
  unread <- character()
  for (s in m$strategies$name) {
    start <- warden_reading(prep$init[[s]]$expr, "")
    unread <- c(unread, start$unread)
    rows <- fx[!nzchar(fx$event) & fx$strategy %in% c("", s) & !fx$name %in% start$unread, ]
    ours[[length(ours) + 1L]] <- effects_view(rows, TRUE)
    theirs[[length(theirs) + 1L]] <- start$rows
  }
  ours <- do.call(rbind, ours)
  theirs <- do.call(rbind, theirs)
  both <- in_common(ours, theirs)
  compare("WARDEN function", "WARDEN 2.0.6 extract_from_reactions()",
          "What each event changes, in both lists and in either",
          paste0(article, if (length(unread)) {
            paste0(" (without the statement WARDEN cannot read: ",
                   paste(unique(unread), collapse = ", "), " at the start)")
          }), "All", both, nrow(ours) + nrow(theirs) - both, 0)
})
checks$warden_effects <- do.call(rbind, effects_rows)

# WARDEN's timed outputs (run_sim(timed_freq = 1)) give running totals by
# each whole year. WARDEN adds the patients' values up by time point in the
# order the time points first appear in its patient data and fills them in by
# position: when no patient has an event at time 0, every running total moves
# one time point earlier, and when only some patients start late, the totals
# before the end are wrong; only the final total is right. PExEasy therefore
# shares each patient's values between the years itself, from WARDEN's
# patient data. In WARDEN's examples every patient has an event at time 0, so
# the two can be compared: PExEasy's running total by time k, plus the values
# counted at events at exactly time k (which WARDEN counts by time k and
# PExEasy in year k + 1), is WARDEN's at every whole time point, in total and
# for each cost outcome. Each row is the time point where the two differ
# most.
#
# To give running totals, WARDEN cuts each time between events at the time
# points and discounts the cycles of each piece as if they started at the
# piece's start. A cycle that starts between two time points is therefore
# discounted from the time point before it, and the running totals of a value
# counted per cycle, even the last one, differ from WARDEN's own results.
# Among WARDEN's examples only the reworked colon cancer model has such
# cycles: its yearly monitoring cycles start at 0.63 years (11 treatment
# cycles of 3 weeks). Its discounted costs, the monitoring costs and their
# total, are left out; its undiscounted costs, which count the same cycles,
# are compared.
timed_skip <- list(`example_colon_degeling, costs per cycle` =
                     c("costs, discounted", "cost cost_monitor, discounted"))
timed_totals <- list(
  total_costs_undisc = c("costs, undiscounted", "cost", "cost", "_undisc"),
  total_costs = c("costs, discounted", "cost_disc", "cost", ""),
  total_qalys_undisc = c("QALYs, undiscounted", "qaly", "qaly", "_undisc"),
  total_qalys = c("QALYs, discounted", "qaly_disc", "qaly", ""),
  total_lys_undisc = c("life years, undiscounted", "ly", "", ""),
  total_lys = c("life years, discounted", "ly_disc", "", ""))
timed_rows <- lapply(names(effects_examples), function(article) {
  m <- pex_example(effects_examples[[article]])
  m$settings$patients <- 500L
  res <- pex_run(m)
  args <- .pex_des_args(.pex_prepare(m), rbind(.pex_base_values(m)), ipd = 1L)
  args$timed_freq <- 1
  sim <- .pex_des_call(args)$result[[1L]][[1L]]
  md <- as.data.frame(sim$merged_df)
  timed <- sim$timed_outputs
  whole <- timed$timepoints[timed$timepoints >= 1 & timed$timepoints == round(timed$timepoints)]
  oc <- m$outcomes
  instant <- oc$variable[oc$accrual == "instant"]
  rows <- list()
  for (s in m$strategies$name) {
    here <- md[md$arm == s, ]
    one <- function(quantity, ours, columns, theirs) {
      at_k <- vapply(whole, \(k) sum(as.matrix(here[here$evttime == k, columns, drop = FALSE])),
                     0) / m$settings$patients
      pex <- cumsum(ours)[whole] + at_k
      ref <- theirs[match(whole, timed$timepoints)]
      worst <- which.max(abs(pex - ref))
      compare("WARDEN timed outputs", "WARDEN 2.0.6 run_sim(timed_freq = 1)",
              "Running totals by each whole year",
              paste0(article, ": ", quantity, ", by time k = 1 to ", max(whole),
                     " (largest difference at k = ", whole[worst], ")"),
              s, pex[worst], ref[worst], exact(ref[worst]))
    }
    for (nm in names(timed_totals)) {
      q <- timed_totals[[nm]]
      if (q[1] %in% timed_skip[[article]]) next
      columns <- paste0(intersect(instant, oc$variable[oc$kind == q[3]]), q[4], recycle0 = TRUE)
      rows[[length(rows) + 1L]] <- one(q[1], res$cycles[[s]][[q[2]]], columns, timed[[nm]][[s]])
    }
    by_cat <- res$cycles_by_category[res$cycles_by_category$strategy == s, ]
    for (v in oc$variable[oc$kind == "cost"]) {
      for (undisc in c(TRUE, FALSE)) {
        suffix <- if (undisc) "_undisc" else ""
        quantity <- paste0("cost ", v, if (undisc) ", undiscounted" else ", discounted")
        if (quantity %in% timed_skip[[article]]) next
        rows[[length(rows) + 1L]] <- one(
          quantity, by_cat[by_cat$category == v, if (undisc) "cost" else "cost_disc"],
          if (v %in% instant) paste0(v, suffix) else character(), timed[[paste0(v, suffix)]][[s]])
      }
    }
  }
  do.call(rbind, rows)
})
checks$warden_timed <- do.call(rbind, timed_rows)

# heemod -----------------------------------------------------------------------

if (has("heemod")) {
  suppressMessages(library(heemod))
  heemod_source <- version_of("heemod")

  # A heemod vignette's code runs without its plots (plot() calls, alone or
  # followed by "+" and ggplot2 layers) and without printing. Plots drawn on
  # the way (BCEA's) go to a null device, which cannot draw a bullet; that
  # warning alone is dropped. knitr's chunk options, which the set-up of a
  # vignette's code can change, are restored.
  is_plot <- function(e) {
    is.call(e) && (identical(e[[1L]], as.name("plot")) ||
                     (identical(e[[1L]], as.name("+")) && is_plot(e[[2L]])))
  }
  run_code <- function(path) {
    env <- new.env()
    grDevices::pdf(NULL)
    on.exit(grDevices::dev.off())
    if (requireNamespace("knitr", quietly = TRUE)) {
      chunk_options <- knitr::opts_chunk$get()
      on.exit(knitr::opts_chunk$restore(chunk_options), add = TRUE)
    }
    no_bullet <- function(w) {
      if (grepl("conversion failure", conditionMessage(w), fixed = TRUE)) {
        invokeRestart("muffleWarning")
      }
    }
    utils::capture.output(withCallingHandlers({
      for (e in parse(path)) {
        if (!is_plot(e)) suppressMessages(eval(e, env))
      }
    }, warning = no_bullet))
    env
  }
  run_vignette <- function(file) run_code(system.file("doc", file, package = "heemod"))

  # heemod's own reproduction of the HIV and THR models (its vignette
  # "Reproducing published models"), run unchanged.
  vignette_runs <- local({
    env <- new.env()
    runs <- list()
    for (e in parse(system.file("doc", "i_reproduction.R", package = "heemod"))) {
      suppressMessages(eval(e, env))
      if (is.call(e) && identical(e[[1L]], as.name("<-")) &&
          identical(e[[2L]], as.name("res_mod"))) {
        runs[[length(runs) + 1L]] <- env$res_mod
      }
    }
    stats::setNames(runs, c("hiv", "thr"))
  })
  per_person <- function(run, column) {
    r <- run$run_model
    r[[column]] / r$.n_indiv
  }
  checks$heemod_vignette <- rbind(
    compare("heemod", heemod_source, "HIV", "cost", hiv$strategy, hiv$cost,
            per_person(vignette_runs$hiv, ".cost"), exact(hiv$cost)),
    compare("heemod", heemod_source, "HIV", "life years", hiv$strategy,
            hiv$ly, per_person(vignette_runs$hiv, ".effect"), exact(hiv$ly)),
    compare("heemod", heemod_source, "THR", "cost", thr$strategy, thr$cost,
            per_person(vignette_runs$thr, ".cost"), exact(thr$cost)),
    compare("heemod", heemod_source, "THR", "QALYs", thr$strategy, thr$qaly,
            per_person(vignette_runs$thr, ".effect"), exact(thr$qaly))
  )

  # heemod's vignette "Deterministic Sensitivity Analysis" (f_sensitivity),
  # run unchanged: a simpler HIV model than its reproduction of the
  # published one (the probabilities given, the relative risk and
  # lamivudine in every cycle, costs discounted at 6% by discount() from the
  # start of the model, life years not discounted, method = "life-table"),
  # with one-way ranges for the relative risk, the two drug costs and the
  # discount rate. The same model in PExEasy, whose discount rate is a
  # setting: its two values are scenarios.
  dsa_env <- run_vignette("f_sensitivity.R")
  hiv_dsa_states <- c("A", "B", "C", "D")
  hiv_dsa_transitions <- function(strategy) {
    rr <- if (strategy == "mono") "" else " * rr"
    data.frame(strategy = strategy,
               from = c("A", "A", "A", "A", "B", "B", "B", "C", "C", "D"),
               to = c("A", "B", "C", "D", "B", "C", "D", "C", "D", "D"),
               expression = c("C", paste0(c("p_AB", "p_AC", "p_AD"), rr), "C",
                              paste0(c("p_BC", "p_BD"), rr), "C", paste0("p_CD", rr), "1"))
  }
  hiv_dsa_values <- function(strategy) {
    drugs <- if (strategy == "mono") "cost_zido" else "cost_zido + cost_lami"
    data.frame(strategy = strategy, state = rep(c("A", "B", "C"), each = 2),
               value = rep(c("health", "drugs"), 3),
               expression = c("cost_A", drugs, "cost_B", drugs, "cost_C", drugs))
  }
  hiv_dsa <- pex_model(
    name = "HIV, heemod's one-way analysis vignette",
    settings = pex_settings(cycle_length = 1, n_cycles = 20, discount_costs = 0.06,
                            discount_effects = 0, discount_timing = "start",
                            correction = "trapezoid", comparator = "mono"),
    states = data.frame(name = hiv_dsa_states, initial = c(1, 0, 0, 0),
                        dead = c(FALSE, FALSE, FALSE, TRUE)),
    strategies = c("mono", "comb"),
    cost_categories = c("health", "drugs"),
    parameters = data.frame(
      name = c("rr", "p_AB", "p_AC", "p_AD", "p_BC", "p_BD", "p_CD", "cost_zido",
               "cost_lami", "cost_A", "cost_B", "cost_C"),
      value = c(0.509, 0.202, 0.067, 0.010, 0.407, 0.012, 0.250, 2278, 2086, 2756, 3052, 9007),
      dsa_low = c(0.4, rep(NA, 6), 1500, 1500, NA, NA, NA),
      dsa_high = c(0.6, rep(NA, 6), 3000, 3000, NA, NA, NA)),
    transitions = rbind(hiv_dsa_transitions("mono"), hiv_dsa_transitions("comb")),
    state_values = rbind(hiv_dsa_values("mono"), hiv_dsa_values("comb")),
    scenarios = data.frame(scenario = c("dr = 0.04", "dr = 0.08"), input = "discount_costs",
                           value = c("0.04", "0.08")))
  hiv_dsa_label <- "HIV, heemod's one-way analysis vignette"
  hiv_dsa_rows <- function(run, ours, theirs) {
    theirs <- theirs[match(ours$strategy, theirs$.strategy_names), ]
    pex_icer <- icer_of(ours, "ly")
    heemod_icer <- (theirs$.cost[2] - theirs$.cost[1]) / (theirs$.effect[2] - theirs$.effect[1])
    rbind(
      compare("heemod", heemod_source, hiv_dsa_label, paste0("cost, ", run), ours$strategy,
              ours$cost, theirs$.cost / theirs$.n_indiv, exact(ours$cost)),
      compare("heemod", heemod_source, hiv_dsa_label, paste0("life years, ", run),
              ours$strategy, ours$ly, theirs$.effect / theirs$.n_indiv, exact(ours$ly)),
      compare("heemod", heemod_source, hiv_dsa_label, paste0("ICER, ", run), "comb vs mono",
              pex_icer, heemod_icer, exact(pex_icer)))
  }
  hiv_dsa_theirs <- as.data.frame(dsa_env$res_dsa$dsa)
  hiv_dsa_runs <- pex_run_dsa(hiv_dsa)$runs
  hiv_dsa_scen <- pex_run_scenarios(hiv_dsa)$runs
  checks$heemod_dsa <- do.call(rbind, c(
    list(hiv_dsa_rows("base case", pex_run(hiv_dsa)$summary,
                      as.data.frame(dsa_env$res_mod$run_model))),
    lapply(split(hiv_dsa_runs, factor(paste(hiv_dsa_runs$parameter, hiv_dsa_runs$bound),
                                      unique(paste(hiv_dsa_runs$parameter, hiv_dsa_runs$bound)))),
           function(r) {
      theirs <- hiv_dsa_theirs[hiv_dsa_theirs$.par_names == r$parameter[1] &
                                 hiv_dsa_theirs$.par_value == r$value[1], ]
      hiv_dsa_rows(paste(r$parameter[1], "=", format(r$value[1])), r, theirs)
    }),
    lapply(c(0.04, 0.08), function(rate) {
      r <- hiv_dsa_scen[hiv_dsa_scen$scenario == paste("dr =", rate), ]
      theirs <- hiv_dsa_theirs[hiv_dsa_theirs$.par_names == "dr" &
                                 hiv_dsa_theirs$.par_value == rate, ]
      hiv_dsa_rows(paste("dr =", rate, "(a scenario)"), r, theirs)
    })))

  # heemod's vignette "Heterogeneity and Demographic Analysis"
  # (g_heterogeneity), run unchanged after set.seed(2026): the hip
  # replacement model with WHO mortality rates by age group and sex (heemod's
  # cached copy) is run for the 100 profiles the vignette draws, each with
  # its own age and sex, and combined with equal and with random weights.
  # The vignette's profiles replace the parameter age, so a profile's age
  # stays the same over the 60 years, whereas the revision hazard keeps the
  # base case's age at the start. In PExEasy each profile is a subgroup that
  # changes the calculation age to a number and the parameter sex.
  set.seed(2026)
  het_env <- run_vignette("g_heterogeneity.R")
  het_thr <- pex_example("thr")
  het_thr$parameters$value[match(c("cons", "ageC"), het_thr$parameters$name)] <-
    c(-5.49094, -.0367)
  het_thr$calculations$expression[match(c("gamma_shape", "rrNP1"),
                                        het_thr$calculations$name)] <- c("1.45367786", ".260677")
  who_age <- c(0, 1, seq(5, 85, 5))
  who_mr <- function(sex) {
    suppressMessages(heemod:::get_who_mr(who_age, rep(sex, length(who_age))))
  }
  het_thr$tables <- data.frame(name = rep(c("mr_female", "mr_male"), each = length(who_age)),
                               x = who_age, y = c(who_mr("FMLE"), who_mr("MLE")))
  het_label <- "THR, heemod's heterogeneity vignette"
  het_names <- c(standard = "Standard", np1 = "NP1")
  het_base <- pex_run(het_thr)$summary
  het_rows <- function(quantity, ours, theirs) {
    rbind(compare("heemod", heemod_source, het_label, paste0("cost, ", quantity), ours$strategy,
                  ours$cost, theirs$.cost / theirs$.n_indiv, exact(ours$cost)),
          compare("heemod", heemod_source, het_label, paste0("QALYs, ", quantity),
                  ours$strategy, ours$qaly, theirs$.effect / theirs$.n_indiv, exact(ours$qaly)))
  }
  # The combined results: each strategy's cost and QALYs, and the differences
  # heemod's summary prints.
  het_combined <- function(quantity, newdata, weights) {
    run <- pex_run_subgroups(pex_set_subgroups(het_thr, data.frame(age = newdata$age,
                                                                   sex = newdata$sex),
                                               weights = weights))
    ours <- run$runs[run$runs$subgroup == "Population", ]
    theirs <- if (is.null(weights)) het_env$res_h else het_env$res_w
    combined <- as.data.frame(theirs$combined_model$run_model)
    diffs <- summary(theirs$combined_model)$res_comp
    inc <- pex_compare_subgroups(run)
    inc <- inc[inc$subgroup == "Population", ]
    list(run = run, rows = rbind(
      het_rows(quantity, ours, combined[match(names(het_names), combined$.strategy_names), ]),
      compare("heemod", heemod_source, het_label, paste0("incremental cost, ", quantity),
              inc$strategy, inc$inc_cost, diffs$.dcost[diffs$.strategy_names == "np1"],
              exact(inc$inc_cost)),
      compare("heemod", heemod_source, het_label, paste0("incremental QALYs, ", quantity),
              inc$strategy, inc$inc_qaly, diffs$.deffect[diffs$.strategy_names == "np1"],
              exact(inc$inc_qaly))))
  }
  het_all <- het_combined("all profiles", het_env$tab_indiv, NULL)
  het_weighted <- het_combined("profiles weighted", het_env$tab_indiv_w,
                               het_env$tab_indiv_w$.weights)
  # Each profile of the unweighted run: its cost and QALYs in both strategies.
  het_profiles <- as.data.frame(het_env$res_h$updated_model)
  het_runs <- het_all$run$runs
  het_ours <- het_runs[match(paste(het_profiles$.index, het_names[het_profiles$.strategy_names]),
                             paste(het_runs$subgroup, het_runs$strategy)), ]
  het_quantity <- paste0("profile ", het_profiles$.index, " (age ", het_profiles$age, ", sex ",
                         het_profiles$sex, ")")
  checks$heemod_heterogeneity <- rbind(
    het_rows("base case", het_base,
             as.data.frame(het_env$res_mod$run_model)[match(names(het_names),
                                                            het_env$res_mod$run_model$.strategy_names), ]),
    het_all$rows, het_weighted$rows,
    compare("heemod", heemod_source, het_label, paste0("cost, ", het_quantity),
            het_ours$strategy, het_ours$cost, het_profiles$.cost / het_profiles$.n_indiv,
            exact(het_ours$cost)),
    compare("heemod", heemod_source, het_label, paste0("QALYs, ", het_quantity),
            het_ours$strategy, het_ours$qaly, het_profiles$.effect / het_profiles$.n_indiv,
            exact(het_ours$qaly)))

  # heemod's first three vignettes, run unchanged. "An Introduction to
  # heemod" (a_introduction): a model of two states and one strategy over 10
  # cycles, its values in three of the cycles, and its rate_to_prob() example.
  # "Simple Markov Models (Homogeneous)" (c_homogeneous): the HIV model of the
  # one-way analysis vignette over 50 cycles, with the net monetary benefit at
  # four thresholds; in PExEasy a utility of 1 in the alive states makes the
  # QALYs the life years. "Time-varying Markov Models (Non-Homogeneous)"
  # (d_non_homogeneous): the hip replacement model of the heterogeneity
  # vignette with the life-table method and the cost of the operation as each
  # strategy's starting value, counted once for everyone at the start: in
  # PExEasy, a value at the start of the state where everyone starts (D98).
  intro_env <- run_vignette("a_introduction.R")
  intro <- pex_model(
    name = "Two states, heemod's introduction vignette",
    settings = pex_settings(cycle_length = 1, n_cycles = 10, discount_costs = 0,
                            discount_effects = 0, correction = "trapezoid"),
    states = data.frame(name = c("A", "B"), initial = c(1, 0)),
    strategies = "I",
    transitions = data.frame(from = c("A", "A", "B", "B"), to = c("A", "B", "A", "B"),
                             expression = c(".9", ".1", ".2", ".8")),
    state_values = data.frame(state = c("A", "A", "B", "B"), value = c("cost", "utility"),
                              expression = c("1234", "0.85", "4321", "0.50")))
  intro_res <- pex_run(intro)
  intro_theirs <- intro_env$res_mod$run_model
  intro_values <- heemod::get_values(intro_env$res_mod)
  intro_cycles <- c(1, 2, 10)
  intro_at <- function(value) {
    v <- intro_values[intro_values$value_names == value, ]
    v$value[match(intro_cycles, v$model_time)] / intro_theirs$.n_indiv
  }
  intro_label <- intro$name
  intro_ours <- intro_res$cycles$I[intro_cycles, ]
  intro_prob <- PExEasy::rate_to_prob(162 / 1000, 5)
  checks$heemod_intro <- rbind(
    compare("heemod", heemod_source, intro_label, "cost", "I", intro_res$summary$cost,
            intro_theirs$.cost / intro_theirs$.n_indiv, exact(intro_res$summary$cost)),
    compare("heemod", heemod_source, intro_label, "QALYs", "I", intro_res$summary$qaly,
            intro_theirs$.effect / intro_theirs$.n_indiv, exact(intro_res$summary$qaly)),
    compare("heemod", heemod_source, intro_label, paste("cost, cycle", intro_cycles), "I",
            intro_ours$cost, intro_at("cost"), exact(intro_ours$cost)),
    compare("heemod", heemod_source, intro_label, paste("QALYs, cycle", intro_cycles), "I",
            intro_ours$qaly, intro_at("utility"), exact(intro_ours$qaly)),
    compare("heemod", heemod_source, intro_label, "rate_to_prob(162 / 1000, 5)", "",
            intro_prob, heemod::rate_to_prob(r = 162, per = 1000, to = 5), exact(intro_prob)))

  homog_env <- run_vignette("c_homogeneous.R")
  homog <- hiv_dsa
  homog$name <- "HIV, heemod's homogeneous model vignette"
  homog$settings$n_cycles <- 50
  homog$state_values <- rbind(homog$state_values,
                              data.frame(strategy = rep(c("mono", "comb"), each = 3),
                                         state = c("A", "B", "C"), value = "utility",
                                         expression = "1"))
  homog_res <- pex_run(homog)$summary
  homog_theirs <- as.data.frame(homog_env$res_mod$run_model)
  homog_theirs <- homog_theirs[match(homog_res$strategy, homog_theirs$.strategy_names), ]
  homog_thresholds <- c(1000, 5000, 6000, 1e4)
  homog_nmb <- summary(homog_env$res_mod, threshold = homog_thresholds)$res_nmb
  homog_inmb <- vapply(homog_thresholds, function(w) {
    pex_compare(homog_res$cost, homog_res$qaly, homog_res$strategy, "mono", w)$inmb
  }, numeric(1))
  homog_nmb_of <- function(s) unlist(homog_nmb[homog_nmb$.strategy_names == s, -(1:3)])
  homog_icer <- icer_of(homog_res, "qaly")
  homog_label <- homog$name
  checks$heemod_homogeneous <- rbind(
    compare("heemod", heemod_source, homog_label, "cost", homog_res$strategy, homog_res$cost,
            homog_theirs$.cost / homog_theirs$.n_indiv, exact(homog_res$cost)),
    compare("heemod", heemod_source, homog_label, "life years", homog_res$strategy,
            homog_res$qaly, homog_theirs$.effect / homog_theirs$.n_indiv,
            exact(homog_res$qaly)),
    compare("heemod", heemod_source, homog_label, "ICER", "comb vs mono", homog_icer,
            summary(homog_env$res_mod)$res_comp$.icer[2], exact(homog_icer)),
    compare("heemod", heemod_source, homog_label,
            paste("incremental net monetary benefit at",
                  format(homog_thresholds, big.mark = ",", trim = TRUE)),
            "comb vs mono", homog_inmb, unname(homog_nmb_of("comb") - homog_nmb_of("mono")),
            exact(homog_inmb)))

  nonhom_env <- run_vignette("d_non_homogeneous.R")
  nonhom <- het_thr
  nonhom$name <- "THR, heemod's time-varying model vignette"
  nonhom$settings$correction <- "trapezoid"
  sv <- nonhom$state_values
  nonhom$state_values <- sv[!(sv$state == "PrimaryTHR" & sv$value == "cost"), ]
  nonhom$start_values <- data.frame(strategy = c("Standard", "NP1"), state = "PrimaryTHR",
                                    value = "cost", expression = c("c_standard", "c_np1"))
  nonhom_res <- pex_run(nonhom)$summary
  nonhom_theirs <- as.data.frame(nonhom_env$res_mod$run_model)
  nonhom_theirs <- nonhom_theirs[match(names(het_names), nonhom_theirs$.strategy_names), ]
  nonhom_icer <- icer_of(nonhom_res, "qaly")
  nonhom_label <- nonhom$name
  checks$heemod_time_varying <- rbind(
    compare("heemod", heemod_source, nonhom_label, "cost", nonhom_res$strategy,
            nonhom_res$cost, nonhom_theirs$.cost / nonhom_theirs$.n_indiv,
            exact(nonhom_res$cost)),
    compare("heemod", heemod_source, nonhom_label, "QALYs", nonhom_res$strategy,
            nonhom_res$qaly, nonhom_theirs$.effect / nonhom_theirs$.n_indiv,
            exact(nonhom_res$qaly)),
    compare("heemod", heemod_source, nonhom_label, "ICER", "NP1 vs Standard", nonhom_icer,
            summary(nonhom_env$res_mod)$res_comp$.icer[2], exact(nonhom_icer)))

  # heemod's vignettes on the PSA and on models read from files. The helpers:
  # a table that draws heemod's binomial share from a uniform parameter
  # (D99), and the statistics of two PSAs with their standard errors.
  binomial_table <- function(name, prob, size) {
    key <- stats::pbinom(seq(-1, size - 1), size, prob)
    .pex_df(data.frame(name = name, x = key[key < 1], y = (0:size)[key < 1] / size), "tables")
  }
  # Each statistic of two PSAs with its standard error: the strategies' mean
  # costs and effects, the standard deviations of the differences (by the
  # delta method, from the fourth central moment), the mean incremental net
  # monetary benefit at each threshold and the probability that the second
  # strategy is cost-effective at each threshold of `ce_at`.
  psa_stats <- function(cost, effect, thresholds, ce_at) {
    mean_se <- function(x) c(mean(x), stats::sd(x) / sqrt(length(x)))
    sd_se <- function(x) {
      s <- stats::sd(x)
      c(s, sqrt((mean((x - mean(x))^4) - s^4) / length(x)) / (2 * s))
    }
    prob_se <- function(p) c(p, sqrt(p * (1 - p) / nrow(cost)))
    ic <- cost[, 2] - cost[, 1]
    ie <- effect[, 2] - effect[, 1]
    rbind(mean_se(cost[, 1]), mean_se(cost[, 2]), mean_se(effect[, 1]),
          mean_se(effect[, 2]), sd_se(ic), sd_se(ie),
          t(vapply(thresholds, \(w) mean_se(w * ie - ic), numeric(2))),
          t(vapply(ce_at, \(w) prob_se(mean(w * ie - ic > 0)), numeric(2))))
  }
  psa_quantities <- function(effect, thresholds, ce_at) {
    c("mean cost", "mean cost", paste("mean", effect), paste("mean", effect),
      "SD of the incremental cost", paste("SD of the incremental", effect),
      paste("mean incremental net monetary benefit at",
            format(thresholds, big.mark = ",", trim = TRUE), recycle0 = TRUE),
      paste("probability cost-effective at", format(ce_at, big.mark = ",", trim = TRUE),
            recycle0 = TRUE))
  }
  # heemod's PSA results per person, a column per strategy.
  heemod_draws <- function(psa, value, strategies) {
    d <- as.data.frame(psa$psa)
    vapply(strategies, function(s) {
      r <- d[d$.strategy_names == s, ]
      r[[value]][order(r$.index)] / r$.n_indiv[order(r$.index)]
    }, numeric(psa$N))
  }

  # heemod's vignette "Probabilistic Uncertainty Analysis" (e_probabilistic),
  # whose code knitr::purl() takes from the vignette (the installed copy of
  # its code holds only the set-up), run unchanged after set.seed(2026) with
  # its 100 samples, and its PSA again with 2,000 samples for smaller
  # standard errors. The model is that of (c), with the probabilities from A
  # as a multinomial group, the relative risk lognormal and the probability
  # from C to D binomial. In PExEasy the multinomial group is four gamma
  # counts divided by their total, which is how heemod draws it (D17).
  # heemod's lognormal is given by its mean and the standard deviation of its
  # log, PExEasy's by its median (D17), so the PSA's relative risk has the
  # median 0.509 exp(-0.173^2 / 2). PExEasy has no binomial distribution
  # (D99), so the binomial share is drawn as heemod draws it, by the inverse
  # of its distribution function: a uniform parameter looked up in a table
  # whose key for k successes is the probability of fewer than k (keys that
  # round to 1 are never reached by a uniform draw below 1). The vignette
  # also resamples cost_A, cost_B and cost_C, which its states do not use
  # (they hold the numbers 2756, 3052 and 9007), so they change nothing and
  # stay fixed in PExEasy.
  if (has("knitr", "BCEA")) {
    prob_file <- knitr::purl(system.file("doc", "e_probabilistic.Rmd", package = "heemod"),
                             output = tempfile(fileext = ".R"), documentation = 0, quiet = TRUE)
    set.seed(2026)
    prob_env <- run_code(prob_file)
    set.seed(2026)
    prob_theirs <- suppressMessages(heemod::run_psa(prob_env$res_mod, prob_env$rsp, N = 2000))
    prob_counts <- c(n_AA = 721, n_AB = 202, n_AC = 67, n_AD = 10)
    prob <- homog
    prob$name <- "HIV, heemod's probabilistic analysis vignette"
    prob$parameters <- rbind(
      prob$parameters[!prob$parameters$name %in% c("p_AB", "p_AC", "p_AD", "p_CD"), ],
      .pex_df(data.frame(name = c(names(prob_counts), "u_CD"), description = "",
                         value = c(prob_counts, 0.5), dist = c(rep("gamma", 4), "uniform"),
                         se = c(sqrt(prob_counts), NA), min = c(rep(NA, 4), 0),
                         max = c(rep(NA, 4), 1), dsa_low = NA, dsa_high = NA),
              "parameters"))
    prob_total <- " / (n_AA + n_AB + n_AC + n_AD)"
    prob$calculations <- data.frame(
      name = c("p_AB", "p_AC", "p_AD", "p_CD"), description = "",
      expression = c(paste0(c("n_AB", "n_AC", "n_AD"), prob_total), "lookup(binom_CD, u_CD)"))
    prob$tables <- binomial_table("binom_CD", 0.25, 40)
    prob_res <- pex_run(prob)$summary
    prob_base <- as.data.frame(prob_env$res_mod$run_model)
    prob_base <- prob_base[match(prob_res$strategy, prob_base$.strategy_names), ]
    prob_psa <- prob
    prob_psa$parameters[prob_psa$parameters$name == "rr", c("value", "dist", "se")] <-
      list(0.509 * exp(-0.173^2 / 2), "lognormal", 0.173)
    prob_ours <- pex_run_psa(prob_psa, n_sim = 5000, seed = 12345)
    prob_strategies <- c("mono", "comb")
    prob_thresholds <- c(1000, 5000, 6000, 1e4)
    prob_a <- psa_stats(prob_ours$cost, prob_ours$qaly, prob_thresholds, c(5000, 6000))
    prob_b <- psa_stats(heemod_draws(prob_theirs, ".cost", prob_strategies),
                        heemod_draws(prob_theirs, ".effect", prob_strategies),
                        prob_thresholds, c(5000, 6000))
    prob_icer <- icer_of(prob_res, "qaly")
    checks$heemod_probabilistic <- rbind(
      compare("heemod", heemod_source, prob$name, "cost", prob_res$strategy, prob_res$cost,
              prob_base$.cost / prob_base$.n_indiv, exact(prob_res$cost)),
      compare("heemod", heemod_source, prob$name, "life years", prob_res$strategy,
              prob_res$qaly, prob_base$.effect / prob_base$.n_indiv, exact(prob_res$qaly)),
      compare("heemod", heemod_source, prob$name, "ICER", "comb vs mono", prob_icer,
              summary(prob_env$res_mod)$res_comp$.icer[2], exact(prob_icer)),
      compare("heemod PSA", heemod_source,
              paste0(prob$name, ", PSA (PExEasy 5,000 samples, heemod 2,000)"),
              psa_quantities("life years", prob_thresholds, c(5000, 6000)),
              c("mono", "comb", "mono", "comb", rep("comb vs mono", 8)),
              prob_a[, 1], prob_b[, 1], n_se * sqrt(prob_a[, 2]^2 + prob_b[, 2]^2)))
  }

  # heemod's vignette "Tabular Input" (h_tabular), run unchanged after
  # set.seed(2026): the hip replacement model read from heemod's files
  # (states, transition probabilities, parameters, options, a demographic
  # table and an Excel table of mortality rates by age group and sex), with
  # its one-way analysis, its PSA of 10 samples and its demographic analysis
  # of eight weighted profiles; and its PSA again, from a copy of the files
  # with 2,000 samples. In PExEasy the files are the model's sections: the
  # states, the transitions of each strategy, the parameters with their
  # one-way ranges, calculations for the parameters that are formulas, the
  # mortality rates as two tables for lookup(), which takes the rate of the
  # largest age at or below the age as heemod's look_up(bin = TRUE) does, and
  # a subgroup for each profile. The options count people at the start of
  # each cycle (method "beginning"); QALYs are discounted at 1.5% from the
  # start of the model and costs are not. Every parameter of heemod is a
  # formula that its one-way analysis and PSA can replace by a number;
  # PExEasy varies parameters, so the one-way analysis of rr, a formula, is two
  # scenarios that replace it, and the PSA, whose means differ from the base
  # case (lngamma 0.27, agecoef -0.04 and rr binomial with 0.12 and 500), is
  # that of a copy of the model with these values, rr drawn as in (e). The
  # profiles code women as 2, which the mortality look-up reads as women and
  # the revision hazard as twice a man; PExEasy keeps it.
  if (has("readxl", "dplyr", "knitr")) {
    set.seed(2026)
    tab_env <- run_vignette("h_tabular.R")
    tab_dir <- system.file("tabular/thr", package = "heemod")
    tab_mr <- as.data.frame(readxl::read_excel(file.path(tab_dir, "input_dataframes",
                                                         "mr_table.xlsx")))
    tab_states <- c("PrimaryTHR", "SuccessfulPrimary", "RevisionTHR", "SuccessfulRevision",
                    "Death")
    tab <- pex_model(
      name = "THR, heemod's tabular input vignette",
      settings = pex_settings(cycle_length = 1, n_cycles = 50, discount_costs = 0,
                              discount_effects = 0.015, discount_timing = "start",
                              correction = "start", comparator = "standard"),
      states = data.frame(name = tab_states, initial = c(1, 0, 0, 0, 0),
                          dead = c(FALSE, FALSE, FALSE, FALSE, TRUE)),
      strategies = c("standard", "new"),
      parameters = data.frame(
        name = c("lngamma", "constant", "agecoef", "malecoef", "np1", "age_init", "sex"),
        value = c(0.3740968, -5.490935, -0.0367022, 0.768536, -1.344474, 60, 0),
        dsa_low = c(0.2791966, -5.906719, -0.0471246, 0.550404, -2.109637, NA, NA),
        dsa_high = c(0.468997, -5.075151, -0.0262798, 0.986668, -0.579311, NA, NA)),
      calculations = data.frame(
        name = c("gamma", "rr", "age", "mr", "lambdaStandard", "lambdaNew", "pHRFailStandard",
                 "pHRFailNew"),
        expression = c("exp(lngamma)", "exp(np1)", "age_init + cycle",
                       "ifelse(sex == 1, lookup(mr_males, age), lookup(mr_females, age))",
                       "exp(constant + agecoef * age_init + malecoef * sex)",
                       "exp(constant + agecoef * age_init + malecoef * sex) * rr",
                       "1 - exp(lambdaStandard * ((cycle - 1)^gamma - cycle^gamma))",
                       "1 - exp(lambdaNew * ((cycle - 1)^gamma - cycle^gamma))")),
      tables = data.frame(name = ifelse(tab_mr$sex == "Males", "mr_males", "mr_females"),
                          x = tab_mr$age, y = tab_mr$value),
      transitions = data.frame(
        strategy = c(rep("standard", 11), rep("new", 11)),
        from = rep(c("PrimaryTHR", "PrimaryTHR", "SuccessfulPrimary", "SuccessfulPrimary",
                     "SuccessfulPrimary", "RevisionTHR", "RevisionTHR", "SuccessfulRevision",
                     "SuccessfulRevision", "SuccessfulRevision", "Death"), 2),
        to = rep(c("SuccessfulPrimary", "Death", "SuccessfulPrimary", "RevisionTHR", "Death",
                   "SuccessfulRevision", "Death", "SuccessfulRevision", "RevisionTHR", "Death",
                   "Death"), 2),
        expression = c("C", "0.02", "C", "pHRFailStandard", "mr", "C", "0.02 + mr", "C",
                       "0.04", "mr", "1",
                       "C", "0.02", "C", "pHRFailNew", "mr", "C", "0.02 + mr", "C",
                       "0.04", "mr", "1")),
      state_values = data.frame(state = c("RevisionTHR", "SuccessfulPrimary", "RevisionTHR",
                                          "SuccessfulRevision"),
                                value = c("cost", "utility", "utility", "utility"),
                                expression = c("5294", "0.85", "0.3", "0.75")),
      scenarios = data.frame(scenario = c("rr = 0.121282", "rr = 0.5602843"), input = "rr",
                             value = c("0.121282", "0.5602843")))
    tab_names <- c("standard", "new")
    # heemod's rows in the order of PExEasy's strategies, and the cost and
    # QALYs of rows in the same order.
    tab_match <- function(theirs, ours) theirs[match(ours$strategy, theirs$.strategy_names), ]
    tab_rows <- function(quantity, ours, theirs) {
      rbind(compare("heemod", heemod_source, tab$name, paste0("cost, ", quantity), ours$strategy,
                    ours$cost, theirs$.cost / theirs$.n_indiv, exact(ours$cost)),
            compare("heemod", heemod_source, tab$name, paste0("QALYs, ", quantity),
                    ours$strategy, ours$qaly, theirs$.effect / theirs$.n_indiv,
                    exact(ours$qaly)))
    }
    tab_res <- pex_run(tab)$summary
    tab_icer <- icer_of(tab_res, "qaly")
    # The one-way analysis: PExEasy's parameters, then the scenarios of rr.
    tab_dsa_theirs <- as.data.frame(tab_env$result$dsa$dsa)
    tab_dsa <- pex_run_dsa(tab)$runs
    tab_dsa_rows <- lapply(split(tab_dsa, factor(paste(tab_dsa$parameter, tab_dsa$bound),
                                                 unique(paste(tab_dsa$parameter, tab_dsa$bound)))),
                           function(r) {
      theirs <- tab_dsa_theirs[tab_dsa_theirs$.par_names == r$parameter[1] &
                                 abs(tab_dsa_theirs$.par_value_eval - r$value[1]) < 1e-12, ]
      tab_rows(paste(r$parameter[1], "=", format(r$value[1])), r, tab_match(theirs, r))
    })
    tab_scen <- pex_run_scenarios(tab)$runs
    tab_scen_rows <- lapply(c(0.121282, 0.5602843), function(v) {
      ours <- tab_scen[tab_scen$scenario == paste("rr =", format(v)), ]
      theirs <- tab_dsa_theirs[tab_dsa_theirs$.par_names == "rr" &
                                 abs(tab_dsa_theirs$.par_value_eval - v) < 1e-12, ]
      tab_rows(paste("rr =", format(v)), ours, tab_match(theirs, ours))
    })
    # The demographic analysis: each profile and the weighted combination.
    tab_demo <- utils::read.csv(file.path(tab_dir, "THR_demographic_table.csv"))
    tab_sub <- pex_run_subgroups(pex_set_subgroups(tab, tab_demo[c("age_init", "sex")],
                                                   weights = tab_demo$.weights))
    tab_pop <- tab_sub$runs[tab_sub$runs$subgroup == "Population", ]
    tab_combined <- as.data.frame(tab_env$result$demographics$combined_model$run_model)
    tab_diffs <- summary(tab_env$result$demographics$combined_model)$res_comp
    tab_inc <- pex_compare_subgroups(tab_sub)
    tab_inc <- tab_inc[tab_inc$subgroup == "Population", ]
    tab_profiles <- as.data.frame(tab_env$result$demographics$updated_model)
    tab_profile_runs <- tab_sub$runs[match(paste(tab_profiles$.index, tab_profiles$.strategy_names),
                                           paste(tab_sub$runs$subgroup, tab_sub$runs$strategy)), ]
    # The PSA: heemod's again with 2,000 samples, from a copy of its files.
    tab_copy <- file.path(tempfile("thr"), "thr")
    dir.create(dirname(tab_copy))
    stopifnot(file.copy(tab_dir, dirname(tab_copy), recursive = TRUE))
    tab_options <- readLines(file.path(tab_copy, "THR_options.csv"))
    stopifnot(sum(tab_options == "n,10") == 1L)
    writeLines(sub("^n,10$", "n,2000", tab_options), file.path(tab_copy, "THR_options.csv"))
    set.seed(2026)
    tab_theirs_psa <- suppressMessages(run_model_tabular(tab_copy, run_dsa = FALSE,
                                                         run_demo = FALSE))$psa
    tab_psa <- tab
    tab_psa$parameters <- rbind(
      tab_psa$parameters,
      .pex_df(data.frame(name = "u_rr", description = "", value = 0.5, dist = "uniform",
                         se = NA, min = 0, max = 1, dsa_low = NA, dsa_high = NA),
              "parameters"))
    tab_psa$parameters[match(c("lngamma", "agecoef"), tab_psa$parameters$name),
                       c("value", "dist", "se")] <- list(c(0.27, -0.04), "normal", 0.001)
    tab_psa$calculations$expression[tab_psa$calculations$name == "rr"] <- "lookup(binom_rr, u_rr)"
    tab_psa$tables <- rbind(tab_psa$tables, binomial_table("binom_rr", 0.12, 500))
    tab_ours_psa <- pex_run_psa(tab_psa, n_sim = 5000, seed = 12345)
    tab_a <- psa_stats(tab_ours_psa$cost, tab_ours_psa$qaly, numeric(0), numeric(0))
    tab_b <- psa_stats(heemod_draws(tab_theirs_psa, ".cost", tab_names),
                       heemod_draws(tab_theirs_psa, ".effect", tab_names), numeric(0), numeric(0))
    checks$heemod_tabular <- do.call(rbind, c(
      list(tab_rows("base case", tab_res,
                    tab_match(as.data.frame(tab_env$result$model_runs$run_model), tab_res)),
           compare("heemod", heemod_source, tab$name, "ICER, base case", "new vs standard",
                   tab_icer, summary(tab_env$result$model_runs)$res_comp$.icer[2],
                   exact(tab_icer))),
      tab_dsa_rows, tab_scen_rows,
      list(tab_rows("profiles weighted", tab_pop, tab_match(tab_combined, tab_pop)),
           compare("heemod", heemod_source, tab$name, "incremental cost, profiles weighted",
                   tab_inc$strategy, tab_inc$inc_cost,
                   tab_diffs$.dcost[tab_diffs$.strategy_names == "new"], exact(tab_inc$inc_cost)),
           compare("heemod", heemod_source, tab$name, "incremental QALYs, profiles weighted",
                   tab_inc$strategy, tab_inc$inc_qaly,
                   tab_diffs$.deffect[tab_diffs$.strategy_names == "new"],
                   exact(tab_inc$inc_qaly)),
           tab_rows(paste0("profile ", tab_profiles$.index, " (age ", tab_profiles$age_init,
                           ", sex ", tab_profiles$sex, ")"), tab_profile_runs, tab_profiles),
           compare("heemod PSA", heemod_source,
                   paste0(tab$name, ", PSA (PExEasy 5,000 samples, heemod 2,000)"),
                   psa_quantities("QALYs", numeric(0), numeric(0)),
                   c("standard", "new", "standard", "new", "new vs standard",
                     "new vs standard"),
                   tab_a[, 1], tab_b[, 1], n_se * sqrt(tab_a[, 2]^2 + tab_b[, 2]^2)))))
  }

  # heemod's vignette "Survival models" (j_survival), run unchanged. It
  # defines curves in three ways (define_surv_dist() and
  # define_surv_spline(); flexsurv fits, one with a covariate whose groups
  # set_covariates() picks; Kaplan-Meier curves from survfit()), combines
  # them (apply_hr(), apply_af(), join(), mix(), add_hazards()), prints the
  # probabilities of two curves over five days, and runs a transition matrix
  # and a partitioned survival model of one strategy. PExEasy writes a
  # Kaplan-Meier curve as a lookup table, the key 0 (value 1) and each time
  # of survfit() with its survival, since lookup() takes the value of the
  # largest key at or below the time, as heemod's stepfun() does; the fits
  # are pex_survival_fit()'s parameters and formulas, whose unit "days"
  # counts 365.25 days in a year, so the formulas take their time in days
  # here; and the operations are formulas: S^hr, S(t / af), ifelse(t < at,
  # S1(t), S1(at) * S2(t) / S2(at)), a weighted mean and a product of
  # curves. heemod's vignette "Survival Models Part 2 - PSA" refits curves
  # to draws or to bootstrap samples, which PExEasy does not do, and shows
  # plots only, so it is not compared.
  if (has("flexsurv", "survival")) {
    checks$heemod_survival_vignette <- local({
      surv_env <- run_vignette("j_survival.R")
      # heemod looks the curves up by name, so they are computed where the
      # vignette's code ran. Its printed numbers are its two compute_surv()
      # calls; the second's first argument is its chain of operations.
      in_vignette <- \(e) suppressMessages(eval(e, surv_env))
      printed_calls <- Filter(\(e) is.call(e) && identical(e[[1L]], as.name("compute_surv")),
                              as.list(parse(system.file("doc", "j_survival.R",
                                                        package = "heemod"))))
      stopifnot(length(printed_calls) == 2L)
      surv_printed <- lapply(printed_calls, in_vignette)
      chain_call <- printed_calls[[2L]][[2L]]

      km_table <- function(name, time, event) {
        km <- survival::survfit(survival::Surv(time, event) ~ 1)
        data.frame(name = name, x = c(0, km$time), y = c(1, km$surv))
      }
      ovarian <- survival::ovarian
      bc <- flexsurv::bc
      stopifnot(identical(levels(bc$group), c("Good", "Medium", "Poor")))
      surv_tables <- rbind(
        km_table("km_ovarian", ovarian$futime, ovarian$fustat),
        do.call(rbind, lapply(levels(bc$group), function(g) {
          km_table(paste0("km_", tolower(g)), bc$rectime[bc$group == g],
                   bc$censrec[bc$group == g])
        })))
      fit_w <- pex_survival_fit(
        flexsurv::flexsurvreg(survival::Surv(futime, fustat) ~ 1, data = ovarian,
                              dist = "weibull"), "w", unit = "days")
      fit_spl <- pex_survival_fit(
        flexsurv::flexsurvspline(survival::Surv(futime, fustat) ~ 1, data = ovarian,
                                 scale = "odds", k = 1), "spl", unit = "days")
      fit_cov <- pex_survival_fit(
        flexsurv::flexsurvreg(survival::Surv(rectime, censrec) ~ group, dist = "weibull",
                              data = bc), "cov", unit = "days")
      stopifnot(identical(fit_cov$formulas$group, levels(bc$group)))

      # A curve is a function of the text of the time in days; the operations
      # build their formulas from those of their curves.
      paren <- function(x) paste0("(", x, ")")
      from_fit <- function(x, row = 1L) {
        \(t) sub("time * 365.25", t, x$formulas$survival[row], fixed = TRUE)
      }
      from_table <- function(name) \(t) paste0("lookup(", name, ", ", t, ")")
      hazard_ratio <- function(s, hr) \(t) paste0(paren(s(t)), "^", hr)
      acceleration <- function(s, af) \(t) s(paste0(paren(t), " / ", af))
      joined <- function(s1, s2, at) {
        function(t) {
          paste0("ifelse(", t, " < ", at, ", ", s1(t), ", ", paren(s1(at)), " * ",
                 paren(s2(t)), " / ", paren(s2(at)), ")")
        }
      }
      mixed <- function(curves, weights) {
        function(t) {
          terms <- paste0(weights / sum(weights), " * ", vapply(curves, \(s) paren(s(t)), ""))
          paren(paste(terms, collapse = " + "))
        }
      }
      both_risks <- function(curves) {
        \(t) paste(vapply(curves, \(s) paren(s(t)), ""), collapse = " * ")
      }
      curve <- list(
        surv_dist_1 = \(t) paste0("surv_exponential(", t, ", 0.5)"),
        surv_dist_2 = function(t) {
          paste0("surv_spline_odds(", t, ", c(-11.643, 1.843, 0.208), ",
                 "c(4.077537, 5.883183, 6.458338))")
        },
        fit_w = from_fit(fit_w), fit_spl = from_fit(fit_spl),
        fitcov_good = from_fit(fit_cov, 1L), fitcov_medium = from_fit(fit_cov, 2L),
        fitcov_poor = from_fit(fit_cov, 3L),
        km_1 = from_table("km_ovarian"), km_good = from_table("km_good"),
        km_medium = from_table("km_medium"), km_poor = from_table("km_poor"))
      curve <- c(curve, list(
        km_poor_ph = hazard_ratio(curve$km_poor, 0.5),
        km_medium_af = acceleration(curve$km_medium, 1.2),
        km_poor_join = joined(curve$km_poor, curve$fitcov_poor, 365),
        models_all = mixed(curve[c("fitcov_good", "fitcov_medium", "fitcov_poor")],
                           c(0.25, 0.25, 0.5)),
        combined_risks = both_risks(curve[c("fit_w", "fitcov_good")])))
      curve$chain <- both_risks(list(
        mixed(list(joined(hazard_ratio(curve$fitcov_good, 2), curve$fitcov_poor, 3),
                   curve$fitcov_medium), c(0.25, 0.75)),
        curve$fit_w))
      surv_parameters <- rbind(fit_w$parameters, fit_spl$parameters, fit_cov$parameters)

      # Each curve as the only curve of a partitioned survival model, at 10
      # times: every year for surv_dist_1, whose rate is per year, every 120
      # days for the others.
      step <- ifelse(names(curve) == "surv_dist_1", 1, 120)
      names(step) <- names(curve)
      time_text <- function(nm) if (step[[nm]] == 1) "time" else paste("time *", step[[nm]])
      each_curve <- pex_model(
        name = "Survival models, heemod's survival vignette, each curve",
        type = "psm",
        settings = pex_settings(cycle_length = 1, n_cycles = 10, discount_costs = 0,
                                discount_effects = 0, comparator = "surv_dist_1"),
        states = data.frame(name = c("Alive", "Dead"), initial = c(1, 0),
                            dead = c(FALSE, TRUE)),
        strategies = names(curve), parameters = surv_parameters, tables = surv_tables,
        curves = data.frame(strategy = names(curve), state = "Alive",
                            expression = vapply(names(curve),
                                                \(nm) curve[[nm]](time_text(nm)), "")),
        state_values = data.frame(strategy = NA, state = "Alive", value = "utility",
                                  expression = "1"))
      each_res <- pex_run(each_curve)
      curve_rows <- do.call(rbind, lapply(names(curve), function(nm) {
        ours <- each_res$trace[[nm]][-1L, "Alive"]
        obj <- if (nm == "chain") chain_call else as.name(nm)
        theirs <- in_vignette(bquote(compute_surv(.(obj), time = seq_len(.(length(ours))),
                                                  cycle_length = .(step[[nm]]),
                                                  type = "survival")))
        when <- if (step[[nm]] == 1) "year" else "day"
        compare("heemod", heemod_source, each_curve$name,
                paste("survival at", when, seq_along(ours) * step[[nm]]), nm, ours, theirs,
                exact(ours))
      }))

      # The printed probabilities of the first five days, in a Markov model of
      # daily cycles (the formulas take the time as days): surv_dist_2
      # through tp_spline_odds(), the chain through the survival at the start
      # and at the end of each cycle.
      printed <- pex_run(pex_model(
        name = "Survival models, heemod's survival vignette, printed probabilities",
        settings = pex_settings(cycle_length = 1, n_cycles = 5, discount_costs = 0,
                                discount_effects = 0, comparator = "surv_dist_2"),
        states = data.frame(name = c("Alive", "Dead"), initial = c(1, 0),
                            dead = c(FALSE, TRUE)),
        strategies = c("surv_dist_2", "chain"), parameters = surv_parameters,
        calculations = data.frame(name = c("chain_start", "chain_end"),
                                  expression = c(curve$chain("time"),
                                                 curve$chain("(time + cycle_length)"))),
        transitions = data.frame(
          strategy = c("surv_dist_2", "chain", NA, NA),
          from = c("Alive", "Alive", "Alive", "Dead"), to = c("Dead", "Dead", "Alive", "Dead"),
          expression = c(paste0("tp_spline_odds(time, cycle_length, c(-11.643, 1.843, ",
                                "0.208), c(4.077537, 5.883183, 6.458338))"),
                         "1 - chain_end / chain_start", "C", "1")),
        state_values = data.frame(strategy = NA, state = "Alive", value = "utility",
                                  expression = "1")))
      daily <- function(strategy) {
        alive <- printed$trace[[strategy]][, "Alive"]
        1 - alive[-1L] / alive[-length(alive)]
      }
      printed_rows <- do.call(rbind, Map(function(strategy, theirs) {
        ours <- daily(strategy)
        compare("heemod", heemod_source, printed$model$name,
                paste("probability on day", seq_along(ours)), strategy, ours, theirs,
                exact(ours))
      }, c("surv_dist_2", "chain"), surv_printed))

      # The two models: progression from surv_dist_1, death from the
      # Kaplan-Meier curve of the ovarian data joined at 730 days to the
      # Weibull curve fitted to the same data, with heemod's cycle_length =
      # 365 (365 days in a year).
      os <- joined(curve$km_1, curve$fit_w, 730)
      surv_states <- data.frame(name = c("A", "B", "C"), initial = c(1, 0, 0),
                                dead = c(FALSE, FALSE, TRUE))
      surv_values <- data.frame(strategy = NA, state = c("A", "A", "B", "B"),
                                value = c("utility", "cost", "utility", "cost"),
                                expression = c("1", "10", "0.5", "20"))
      surv_settings <- function(strategy) {
        pex_settings(cycle_length = 1, n_cycles = 15, discount_costs = 0,
                     discount_effects = 0, correction = "trapezoid", comparator = strategy)
      }
      km_ovarian <- surv_tables[surv_tables$name == "km_ovarian", ]
      surv_tm <- pex_add_survival_fit(pex_model(
        name = "Survival models, heemod's survival vignette, transition matrix",
        settings = surv_settings("stratTM"), states = surv_states, strategies = "stratTM",
        cost_categories = "cost", tables = km_ovarian,
        calculations = data.frame(
          name = c("p1", "os_start", "os_end", "p2"),
          expression = c("tp_exponential(time, cycle_length, 0.5)", os("time * 365"),
                         os("(time + cycle_length) * 365"), "1 - os_end / os_start")),
        transitions = data.frame(strategy = NA, from = c("A", "A", "A", "B", "B", "C"),
                                 to = c("A", "B", "C", "B", "C", "C"),
                                 expression = c("C", "p1 - p2", "p2", "C", "p2", "1")),
        state_values = surv_values), fit_w)
      surv_ps <- pex_add_survival_fit(pex_model(
        name = "Survival models, heemod's survival vignette, partitioned survival",
        type = "psm", settings = surv_settings("stratPS"), states = surv_states,
        strategies = "stratPS", cost_categories = "cost", tables = km_ovarian,
        curves = data.frame(strategy = "stratPS", state = c("A", "B"),
                            expression = c(curve$surv_dist_1("time"), os("time * 365"))),
        state_values = surv_values), fit_w)
      model_rows <- function(m, theirs) {
        res <- pex_run(m)
        s <- res$summary
        cyc <- res$cycles[[s$strategy]]
        v <- theirs$eval_strategy_list[[1L]]$values
        n <- theirs$run_model$.n_indiv
        rbind(
          compare("heemod", heemod_source, m$name, "cost", s$strategy, s$cost,
                  per_person(theirs, ".cost"), exact(s$cost)),
          compare("heemod", heemod_source, m$name, "QALYs", s$strategy, s$qaly,
                  per_person(theirs, ".effect"), exact(s$qaly)),
          compare("heemod", heemod_source, m$name, paste("cost in cycle", cyc$cycle),
                  s$strategy, cyc$cost, v$cost / n, exact(cyc$cost)),
          compare("heemod", heemod_source, m$name, paste("QALYs in cycle", cyc$cycle),
                  s$strategy, cyc$qaly, v$ut / n, exact(cyc$qaly)))
      }
      rbind(curve_rows, printed_rows, model_rows(surv_tm, surv_env$resTM),
            model_rows(surv_ps, surv_env$resPS))
    })
  }

  # heemod's vignette "Calibrating heemod models" (k_calibration), run
  # unchanged: calibrate_model() looks for the Weibull shape of the revision
  # hazard (gamma) and the relative risk of the new prosthesis (rrNP1) of the
  # hip replacement model of the heterogeneity vignette at which 2.5 and 0.8
  # of the 1,000 patients are in RevisionTHR at model_time 20, by optimx's
  # Nelder-Mead (stats::optim()'s). With method = "beginning", the count at
  # model_time 20 is the count at the start of cycle 20, after 19 cycles: the
  # share at 19 years times 1,000. In PExEasy the two become parameters of
  # the model of the heterogeneity block, and pex_calibrate() searches from
  # the same start with the same method and settings. The vignette's second
  # call, with three starts, is not run by the vignette (eval = FALSE).
  if (has("optimx")) {
    checks$heemod_calibration_vignette <- local({
      cal_env <- run_vignette("k_calibration.R")
      cal_label <- "THR, heemod's calibration vignette"
      cal_thr <- het_thr
      cal_thr$name <- cal_label
      calc <- cal_thr$calculations
      cal_thr$calculations <- calc[!calc$name %in% c("gamma_shape", "rrNP1"), ]
      pars <- cal_thr$parameters
      added <- pars[match(c("age_init", "age_init"), pars$name), ]
      added$name <- c("gamma_shape", "rrNP1")
      added$value <- c(1.45367786, .260677)
      added$description <- c("Weibull shape of the revision hazard",
                             "Relative risk of revision with NP1")
      cal_thr$parameters <- rbind(pars, added)
      targets <- data.frame(strategy = c("Standard", "NP1"), state = "RevisionTHR", time = 19,
                            share = c(2.5, 0.8) / 1000)
      cal <- pex_calibrate(cal_thr, c("gamma_shape", "rrNP1"), targets)
      # PExEasy's counts at model_time 20 (row 20 of the trace: after 19
      # cycles) with the values `at`, for every state or for RevisionTHR.
      counts_at <- function(at, states = NULL) {
        m <- cal_thr
        m$parameters$value[match(c("gamma_shape", "rrNP1"), m$parameters$name)] <- at
        tr <- pex_run(m)$trace
        do.call(rbind, lapply(names(het_names), function(s) {
          row <- tr[[het_names[[s]]]][20L, ] * 1000
          states <- states %||% names(row)
          data.frame(strategy = s, state = states, count = unname(row[states]))
        }))
      }
      theirs <- heemod::get_counts(cal_env$res_mod)
      theirs <- theirs[theirs$model_time == 20, ]
      ours <- counts_at(c(1.45367786, .260677))
      ours$reference <- theirs$count[match(paste(ours$strategy, ours$state),
                                           paste(theirs$.strategy_names, theirs$state_names))]
      heemod_values <- unlist(cal_env$res_cal[1L, c("gamma", "rrNP1")])
      theirs_calibrated <- local({
        param <- heemod::modify(param, gamma = res_cal$gamma[1L], rrNP1 = res_cal$rrNP1[1L])
        extract_values(heemod::run_model(standard = mod_standard, np1 = mod_np1,
                                         parameters = param, cycles = 60, cost = cost,
                                         effect = utility, method = "beginning"))
      }, envir = new.env(parent = cal_env))
      ours_calibrated <- counts_at(heemod_values, "RevisionTHR")
      revision <- ours$state == "RevisionTHR"
      rbind(
        compare("heemod", heemod_source, cal_label,
                paste("count in", ours$state, "at model_time 20 (start of cycle 20)"),
                het_names[ours$strategy], ours$count, ours$reference, exact(ours$count)),
        compare("heemod", heemod_source, cal_label,
                "define_calibration_fn(), count in RevisionTHR at model_time 20",
                unname(het_names), ours$count[revision], cal_env$calib_fn(cal_env$res_mod),
                exact(ours$count[revision])),
        compare("heemod", heemod_source, cal_label,
                paste("calibrated", c("gamma", "rrNP1")), "", cal$parameters$calibrated,
                unname(heemod_values), exact(cal$parameters$calibrated)),
        compare("heemod", heemod_source, cal_label,
                "count in RevisionTHR at model_time 20 with heemod's calibrated values",
                unname(het_names), ours_calibrated$count, theirs_calibrated,
                exact(ours_calibrated$count)))
    })
  }

  # A three-state model with age-dependent mortality, a hazard ratio on
  # progression and strategy-specific costs, with annual or monthly cycles.
  three_state_pex <- function(cycle_length, n_cycles) {
    pex_model(
      name = "Three states, time-dependent",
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
  # heemod discounts by whole periods unless linear = TRUE; PExEasy discounts
  # by exact time, which linear discounting matches.
  three_state_heemod <- function(cycle_length, n_cycles) {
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
  three_state <- function(label, cycle_length, n_cycles) {
    ours <- pex_run(three_state_pex(cycle_length, n_cycles))$summary
    theirs <- suppressMessages(three_state_heemod(cycle_length, n_cycles))
    rbind(
      compare("heemod", heemod_source, label, "cost", ours$strategy, ours$cost,
              per_person(theirs, ".cost"), exact(ours$cost)),
      compare("heemod", heemod_source, label, "QALYs", ours$strategy, ours$qaly,
              per_person(theirs, ".effect"), exact(ours$qaly))
    )
  }
  checks$heemod_three_state <- rbind(
    three_state("Three states, annual cycles, 40 years", 1, 40),
    three_state("Three states, monthly cycles, 20 years", 1 / 12, 240)
  )

  # The Sick-Sicker model whose progression depends on the time spent Sick:
  # heemod's state_time counts the cycles in a state as cycle_in_state does.
  # heemod has no values on entering a state, so they are left out.
  sst_heemod_from <- function(init) {
    v <- sst_v
    params <- define_parameters(
      p_HD = 1 - exp(-v[["r_HD"]]), p_S1D = 1 - exp(-v[["r_HD"]] * v[["hr_S1"]]),
      p_S2D = 1 - exp(-v[["r_HD"]] * v[["hr_S2"]]), p_HS1 = 1 - exp(-v[["r_HS1"]]),
      p_S1H = 1 - exp(-v[["r_S1H"]]),
      rate = (v[["r_S1S2_scale"]] * state_time)^v[["r_S1S2_shape"]] -
        (v[["r_S1S2_scale"]] * (state_time - 1))^v[["r_S1S2_shape"]],
      p_S1S2 = 1 - exp(-rate * dispatch_strategy(SoC = 1, A = 1, B = v[["hr_S1S2_trtB"]],
                                                 AB = v[["hr_S1S2_trtB"]])),
      c_trt = dispatch_strategy(SoC = 0, A = v[["c_trtA"]], B = v[["c_trtB"]],
                                AB = v[["c_trtA"]] + v[["c_trtB"]]),
      u_S1 = dispatch_strategy(SoC = v[["u_S1"]], A = v[["u_trtA"]], B = v[["u_S1"]],
                               AB = v[["u_trtA"]]))
    tm <- define_transition(state_names = c("H", "S1", "S2", "D"),
                            C, (1 - p_HD) * p_HS1, 0, p_HD,
                            (1 - p_S1D) * p_S1H, C, (1 - p_S1D) * p_S1S2, p_S1D,
                            0, 0, C, p_S2D,
                            0, 0, 0, 1)
    H <- define_state(cost = discount(v[["c_H"]], 0.03), qaly = discount(v[["u_H"]], 0.03))
    S1 <- define_state(cost = discount(v[["c_S1"]] + c_trt, 0.03), qaly = discount(u_S1, 0.03))
    S2 <- define_state(cost = discount(v[["c_S2"]] + c_trt, 0.03),
                       qaly = discount(v[["u_S2"]], 0.03))
    D <- define_state(cost = 0, qaly = 0)
    strategy <- function() define_strategy(transition = tm, H = H, S1 = S1, S2 = S2, D = D)
    suppressMessages(run_model(SoC = strategy(), A = strategy(), B = strategy(),
                               AB = strategy(), parameters = params, cycles = 75,
                               cost = cost, effect = qaly, method = "life-table",
                               init = init))
  }
  sst_heemod <- sst_heemod_from(c(1, 0, 0, 0))
  sst_trapezoid <- pex_example("sick_sicker_time")
  sst_trapezoid$entry_values <- sst_trapezoid$entry_values[0, ]
  ours <- pex_run(sst_trapezoid)$summary
  label <- "Sick-Sicker, progression by time spent Sick (no one-off values)"
  checks$heemod_time_in_state <- rbind(
    compare("heemod", heemod_source, label, "cost", ours$strategy, ours$cost,
            per_person(sst_heemod, ".cost"), exact(ours$cost)),
    compare("heemod", heemod_source, label, "QALYs", ours$strategy, ours$qaly,
            per_person(sst_heemod, ".effect"), exact(ours$qaly))
  )

  # Starting shares that differ by strategy (D97). heemod's run_model() starts
  # every strategy from the same init, so heemod is run again from the shares
  # of the strategy that has its own, and that strategy is compared with this
  # second run and the others with the first. In the HIV model (heemod's
  # reproduction, run unchanged up to its run_model() call) combination
  # therapy starts in the three living states; in the Sick-Sicker model above,
  # AB starts with 30% Sick, whose first cycle there is the model's first.
  hiv_heemod_from <- function(init) {
    env <- new.env()
    for (e in parse(system.file("doc", "i_reproduction.R", package = "heemod"))) {
      if (is.call(e) && identical(e[[1L]], as.name("<-")) &&
          identical(e[[2L]], as.name("res_mod"))) break
      suppressMessages(eval(e, env))
    }
    suppressMessages(eval(bquote(run_model(
      mono = mod_mono, comb = mod_comb, parameters = par_mod, cycles = 20,
      cost = cost_total, effect = life_year, method = "end", init = .(init))), env))
  }
  from_runs <- function(first, second, column, own) {
    ifelse(first$run_model$.strategy_names %in% own, per_person(second, column),
           per_person(first, column))
  }
  hiv_shares <- pex_example("hiv")
  hiv_shares$initial_shares <- data.frame(strategy = "Combination",
                                          state = hiv_shares$states$name[1:3],
                                          expression = c("C", "0.25", "0.15"))
  hiv_own <- hiv_heemod_from(c(0.6, 0.25, 0.15, 0))
  ours <- pex_run(hiv_shares)$summary
  label <- "HIV, Combination with starting shares of its own"
  sst_shares <- sst_trapezoid
  sst_shares$initial_shares <- data.frame(strategy = "AB", state = c("Healthy", "Sick"),
                                          expression = c("C", "0.3"))
  sst_own <- sst_heemod_from(c(0.7, 0.3, 0, 0))
  ours_sst <- pex_run(sst_shares)$summary
  label_sst <- "Sick-Sicker with time in Sick, AB with starting shares of its own (no one-off values)"
  checks$heemod_initial_shares <- rbind(
    compare("heemod", heemod_source, label, "cost", ours$strategy, ours$cost,
            from_runs(vignette_runs$hiv, hiv_own, ".cost", "comb"), exact(ours$cost)),
    compare("heemod", heemod_source, label, "life years", ours$strategy, ours$ly,
            from_runs(vignette_runs$hiv, hiv_own, ".effect", "comb"), exact(ours$ly)),
    compare("heemod", heemod_source, label_sst, "cost", ours_sst$strategy, ours_sst$cost,
            from_runs(sst_heemod, sst_own, ".cost", "AB"), exact(ours_sst$cost)),
    compare("heemod", heemod_source, label_sst, "QALYs", ours_sst$strategy, ours_sst$qaly,
            from_runs(sst_heemod, sst_own, ".effect", "AB"), exact(ours_sst$qaly))
  )

  # Survival curves: a two-state model whose risk of death comes from a
  # parametric curve, as it is and with a hazard ratio of 0.7: heemod's
  # define_surv_dist() (define_surv_spline() for spline curves), apply_hr()
  # and compute_surv() against PExEasy's tp_ functions. The parameters have
  # flexsurv's names in both, and the PExEasy formula is written from the
  # same list. The spline curves are flexsurvspline() fits to endpoint 3 of
  # hesim's example data psm4_exdata, rounded; their second element is the
  # scale.
  surv_dists <- list(
    exponential = list("Exponential", "exp", rate = 0.15),
    weibull = list("Weibull", "weibull", shape = 1.4, scale = 12),
    weibull_ph = list("Weibull (PH)", "weibullPH", shape = 1.3, scale = 0.03),
    gompertz = list("Gompertz", "gompertz", shape = 0.08, rate = 0.02),
    loglogistic = list("Log-logistic", "llogis", shape = 1.8, scale = 9),
    lognormal = list("Lognormal", "lnorm", meanlog = 2, sdlog = 0.9),
    gamma = list("Gamma", "gamma", shape = 2.2, rate = 0.25),
    gengamma = list("Generalized gamma", "gengamma", mu = 2.2, sigma = 0.7, Q = 0.6),
    spline = list("Spline, hazard scale", "hazard", gamma = c(-1.829, 1.184, -0.009945),
                  knots = c(-4.143, 0.761, 2.616)),
    spline_odds = list("Spline, odds scale", "odds",
                       gamma = c(-2.13, 1.06, 0.008254, 0.8804, -1.293),
                       knots = c(-4.143, 0.122, 0.761, 1.293, 2.616)),
    spline_normal = list("Spline, normal scale", "normal",
                         gamma = c(-1.932, 0.2088, -0.04993), knots = c(-4.143, 0.761, 2.616))
  )
  surv_check <- function(name, cycle_length, n_cycles, label) {
    pars <- surv_dists[[name]][-(1:2)]
    value_text <- function(v) {
      if (length(v) > 1L) paste0("c(", paste(v, collapse = ", "), ")") else paste(v)
    }
    par_text <- paste(names(pars), "=", vapply(pars, value_text, ""), collapse = ", ")
    tp <- paste0("tp_", name, "(time, cycle_length, ", par_text, ")")
    ours <- pex_run(pex_model(
      name = label,
      settings = pex_settings(cycle_length = cycle_length, n_cycles = n_cycles,
                              discount_costs = 0, discount_effects = 0,
                              comparator = "Reference"),
      states = data.frame(name = c("Alive", "Dead"), initial = c(1, 0),
                          dead = c(FALSE, TRUE)),
      strategies = c("Reference", "Hazard ratio 0.7"),
      transitions = data.frame(
        strategy = c("Reference", "Hazard ratio 0.7", NA, NA),
        from = c("Alive", "Alive", "Alive", "Dead"),
        to = c("Dead", "Dead", "Alive", "Dead"),
        expression = c(tp, paste0("apply_hr(", tp, ", 0.7)"), "C", "1")),
      state_values = data.frame(strategy = NA, state = "Alive", value = "utility",
                                expression = "1")
    ))$summary
    dist <- if (startsWith(name, "spline")) {
      define_surv_spline(scale = surv_dists[[name]][[2L]], gamma = pars$gamma, knots = pars$knots)
    } else {
      do.call(define_surv_dist, c(list(distribution = surv_dists[[name]][[2L]]), pars))
    }
    h <- cycle_length
    strategy <- function(d) {
      define_strategy(
        transition = define_transition(
          state_names = c("Alive", "Dead"),
          C, compute_surv(d, time = model_time, cycle_length = h),
          0, 1),
        Alive = define_state(ly = h), Dead = define_state(ly = 0))
    }
    # apply_hr() keeps the name of the curve and looks it up later in the global
    # environment; do.call() hands it the curve itself.
    theirs <- suppressMessages(run_model(
      reference = strategy(dist), hr = strategy(do.call(apply_hr, list(dist, 0.7))),
      cycles = n_cycles, cost = ly, effect = ly, method = "life-table", init = c(1, 0)))
    compare("heemod", heemod_source, paste("Survival curves,", label),
            paste0("life years, ", surv_dists[[name]][[1L]], " (", par_text, ")"),
            ours$strategy, ours$ly_undisc,
            per_person(theirs, ".effect"), exact(ours$ly_undisc))
  }
  checks$heemod_survival <- do.call(rbind, c(
    lapply(names(surv_dists), surv_check, cycle_length = 1, n_cycles = 40,
           label = "annual cycles, 40 years"),
    lapply(names(surv_dists), surv_check, cycle_length = 1 / 12, n_cycles = 240,
           label = "monthly cycles, 20 years")))

  # Partitioned survival: define_part_surv() with the same Weibull curves and
  # hazard ratios (apply_hr()), evaluated every 1/12 year. The values are
  # parameters, so that heemod discounts them cycle by cycle.
  psm_heemod <- local({
    v <- psm_v
    pfs <- define_surv_dist("weibull", shape = v[["pfs_shape"]], scale = v[["pfs_scale"]])
    os <- define_surv_dist("weibull", shape = v[["os_shape"]], scale = v[["os_scale"]])
    pfs_new <- do.call(apply_hr, list(pfs, v[["hr_pfs"]]))
    os_new <- do.call(apply_hr, list(os, v[["hr_os"]]))
    nm <- c(progression_free = "PF", progression = "PD", death = "Death")
    params <- define_parameters(
      drug_pf = dispatch_strategy(soc = v[["c_soc"]], new = v[["c_new"]]),
      c_soc = v[["c_soc"]], c_pf = v[["c_pf"]], c_pd = v[["c_pd"]],
      u_pf = v[["u_pf"]], u_pd = v[["u_pd"]])
    PF <- define_state(cost = discount(drug_pf + c_pf, 0.035, period = 12, linear = TRUE),
                       qaly = discount(u_pf / 12, 0.035, period = 12, linear = TRUE))
    PD <- define_state(cost = discount(c_soc + c_pd, 0.035, period = 12, linear = TRUE),
                       qaly = discount(u_pd / 12, 0.035, period = 12, linear = TRUE))
    Death <- define_state(cost = 0, qaly = 0)
    suppressMessages(run_model(
      soc = define_strategy(
        transition = define_part_surv(pfs = pfs, os = os, state_names = nm,
                                      cycle_length = 1 / 12),
        PF = PF, PD = PD, Death = Death),
      new = define_strategy(
        transition = define_part_surv(pfs = pfs_new, os = os_new, state_names = nm,
                                      cycle_length = 1 / 12),
        PF = PF, PD = PD, Death = Death),
      parameters = params, cycles = 240, cost = cost, effect = qaly,
      method = "life-table", init = c(1, 0, 0)))
  })
  ours <- psm_res$summary
  checks$heemod_psm <- rbind(
    compare("heemod", heemod_source, psm_label, "cost", ours$strategy, ours$cost,
            per_person(psm_heemod, ".cost"), exact(ours$cost)),
    compare("heemod", heemod_source, psm_label, "QALYs", ours$strategy, ours$qaly,
            per_person(psm_heemod, ".effect"), exact(ours$qaly))
  )

  # Budget impact. PExEasy follows the people who start a strategy in a year
  # from the model's start and adds up these cohorts. heemod runs an open
  # cohort for each strategy and mix: those starting in year 1 are its initial
  # cohort, and those starting later join at the start of their year
  # (define_inflow()). heemod's model_time is the time since the first cohort
  # started, so the model has no time-dependent values. Its "beginning" method
  # counts each cycle at its start, as correction "start" does, and counts
  # people in the cycle they join. Neither tool discounts these costs.
  budget_people <- data.frame(
    year = rep(1:5, each = 2), strategy = c("Standard", "New"),
    current = c(1000, 0, 200, 0, 200, 0, 200, 0, 200, 0),
    new = c(800, 200, 120, 80, 100, 100, 80, 120, 60, 140))
  budget_pex <- function(cycle_length, n_cycles) {
    pex_model(
      name = "Budget impact",
      settings = pex_settings(cycle_length = cycle_length, n_cycles = n_cycles,
                              correction = "start", comparator = "Standard"),
      states = data.frame(name = c("Healthy", "Sick", "Dead"), initial = c(1, 0, 0),
                          dead = c(FALSE, FALSE, TRUE)),
      strategies = c("Standard", "New"),
      cost_categories = c("drug", "care"),
      parameters = data.frame(name = c("p_hs", "hr_new"), value = c(0.1, 0.6)),
      calculations = data.frame(
        name = c("p_hs_cycle", "p_hd", "p_sd"),
        expression = c("rescale_prob(p_hs, 1, cycle_length)",
                       "rescale_prob(0.02, 1, cycle_length)",
                       "rescale_prob(0.15, 1, cycle_length)")),
      transitions = data.frame(
        strategy = c(NA, "Standard", "New", NA, NA, NA, NA),
        from = c("Healthy", "Healthy", "Healthy", "Healthy", "Sick", "Sick", "Dead"),
        to = c("Healthy", "Sick", "Sick", "Dead", "Sick", "Dead", "Dead"),
        expression = c("C", "p_hs_cycle", "apply_hr(p_hs_cycle, hr_new)", "p_hd", "C",
                       "p_sd", "1")),
      state_values = data.frame(
        strategy = c(NA, NA, "Standard", "New", NA, NA),
        state = c("Healthy", "Sick", "Healthy", "Healthy", "Healthy", "Sick"),
        value = c("utility", "utility", "drug", "drug", "care", "care"),
        expression = c("0.85", "0.5", "1000 * cycle_length", "4000 * cycle_length",
                       "200 * cycle_length", "5000 * cycle_length")),
      budget = budget_people)
  }
  # The drug and care costs of each budget year (rows) for the people who
  # start `strategy` in each year, with the yearly probability of becoming
  # sick `p_year` and the new strategy's hazard ratio `hr_new`.
  budget_heemod <- function(cycle_length, strategy, people, p_year = 0.1, hr_new = 0.6) {
    per_year <- round(1 / cycle_length)
    joining <- numeric(length(people) * per_year)
    joining[(seq_along(people)[-1] - 1) * per_year + 1] <- people[-1]
    h <- cycle_length
    hr <- if (strategy == "New") hr_new else 1
    drug_cost <- if (strategy == "New") 4000 else 1000
    params <- define_parameters(p_hs = 1 - (1 - p_year)^h, p_hs_hr = 1 - (1 - p_hs)^hr,
                                p_hd = 1 - (1 - 0.02)^h, p_sd = 1 - (1 - 0.15)^h)
    run <- suppressMessages(run_model(
      cohort = define_strategy(
        transition = define_transition(state_names = c("Healthy", "Sick", "Dead"),
                                       C, p_hs_hr, p_hd,
                                       0, C, p_sd,
                                       0, 0, 1),
        Healthy = define_state(drug = drug_cost * h, care = 200 * h, cost = drug + care),
        Sick = define_state(drug = 0, care = 5000 * h, cost = drug + care),
        Dead = define_state(drug = 0, care = 0, cost = 0)),
      parameters = params, cycles = length(joining), cost = cost, effect = cost,
      method = "beginning", init = c(people[1], 0, 0),
      inflow = define_inflow(Healthy = joining[model_time], Sick = 0, Dead = 0)))
    v <- run$eval_strategy_list$cohort$values
    year <- ceiling(v$model_time / per_year)
    cbind(drug = rowsum(v$drug, year)[, 1], care = rowsum(v$care, year)[, 1])
  }
  # The costs of each budget year with each mix. heemod needs someone in the
  # initial cohort; no one starts the new strategy in the current mix, which
  # costs nothing.
  budget_heemod_mixes <- function(cycle_length, p_year = 0.1, hr_new = 0.6) {
    lapply(c(current = "current", new = "new"), function(mix) {
      Reduce(`+`, lapply(c("Standard", "New"), function(s) {
        people <- budget_people[[mix]][budget_people$strategy == s]
        if (any(people > 0)) budget_heemod(cycle_length, s, people, p_year, hr_new) else 0
      }))
    })
  }
  budget_check <- function(label, cycle_length, n_cycles) {
    ours <- pex_budget_impact(pex_run(budget_pex(cycle_length, n_cycles)))
    theirs <- budget_heemod_mixes(cycle_length)
    year <- ours$years$year
    rows <- function(what, mix, pex, reference) {
      compare("heemod", heemod_source, label, paste0(what, " in year ", year, mix),
              "all strategies", pex, reference, exact(pex))
    }
    by_cat <- ours$by_category
    out <- list(rows("budget impact", "", ours$years$impact,
                     rowSums(theirs$new) - rowSums(theirs$current)))
    for (mix in names(theirs)) {
      col <- paste0("cost_", mix)
      label_mix <- paste0(", ", mix, " mix")
      out <- c(out, list(rows("cost", label_mix, ours$years[[col]], rowSums(theirs[[mix]]))),
               lapply(c("drug", "care"), function(ct) {
                 rows(paste(ct, "cost"), label_mix, by_cat[[col]][by_cat$category == ct],
                      theirs[[mix]][, ct])
               }))
    }
    do.call(rbind, out)
  }
  # The budget impact of each sample of a PSA (D94) is heemod's at the
  # sample's values of the two parameters.
  budget_psa_check <- function() {
    m <- budget_pex(1, 10)
    m$parameters$dist <- c("beta", "lognormal")
    m$parameters$se <- c(0.02, 0.1)
    psa <- pex_run_psa(m, n_sim = 3, seed = 12345)
    ours <- pex_budget_impact(psa)
    do.call(rbind, lapply(seq_len(psa$n_sim), function(k) {
      theirs <- budget_heemod_mixes(1, psa$params[k, "p_hs"], psa$params[k, "hr_new"])
      x <- ours$samples[ours$samples$sample == k, ]
      compare("heemod", heemod_source, "Budget impact of PSA samples, annual cycles",
              paste0("budget impact in year ", x$year, ", sample ", k), "all strategies",
              x$impact, rowSums(theirs$new) - rowSums(theirs$current), exact(x$impact))
    }))
  }
  # The budget impact of each scenario (D95) is heemod's at the scenario's
  # values of the two parameters.
  budget_scenarios_check <- function() {
    m <- budget_pex(1, 10)
    m$scenarios <- data.frame(scenario = c("Slower progression", "Smaller effect"),
                              input = c("p_hs", "hr_new"), value = c("0.05", "0.8"))
    ours <- pex_budget_impact(pex_run_scenarios(m))
    values <- list("Base case" = c(0.1, 0.6), "Slower progression" = c(0.05, 0.6),
                   "Smaller effect" = c(0.1, 0.8))
    do.call(rbind, lapply(names(values), function(s) {
      theirs <- budget_heemod_mixes(1, values[[s]][1], values[[s]][2])
      x <- ours$years[ours$years$scenario == s, ]
      compare("heemod", heemod_source, "Budget impact of scenarios, annual cycles",
              paste0("budget impact in year ", x$year, ", ", s), "all strategies",
              x$impact, rowSums(theirs$new) - rowSums(theirs$current), exact(x$impact))
    }))
  }
  checks$heemod_budget <- rbind(
    budget_check("Budget impact, annual cycles", 1, 10),
    budget_check("Budget impact, monthly cycles", 1 / 12, 120),
    budget_psa_check(),
    budget_scenarios_check()
  )
}

# Waning effects and curves built cycle by cycle ---------------------------------

# The formulas' waning_hr() takes the values of all runs and cycles at once;
# WARDEN's takes one time. Each value over a grid of times that has the start
# (year 2) and the end (year 5) of the waning on it, for the three types and
# hazard ratios below and above 1, is WARDEN's to the last bit.
checks$warden_waning <- local({
  grid <- expand.grid(time = c(-1, 0, 1, 2, 2.5, 3.2, 4.999, 5, 5.001, 7, 40),
                      base_hr = c(0.4, 0.8, 1.25, 2))
  env <- new.env(parent = .pex_sandbox())
  env$time <- grid$time
  env$hr <- grid$base_hr
  do.call(rbind, lapply(c("linear", "exponential", "instant"), function(type) {
    formula <- paste0('waning_hr(hr, time, 2, 3, "', type, '")')
    ours <- .pex_eval(.pex_parse(formula, "Waning"), env, nrow(grid), "Waning")
    theirs <- mapply(waning_hr, grid$base_hr, grid$time,
                     MoreArgs = list(start = 2, duration = 3, type = type))
    compare("WARDEN function", "WARDEN 2.0.6 waning_hr()",
            "A hazard ratio that wanes from year 2 to year 5",
            paste0("hazard ratio ", grid$base_hr, " at year ", grid$time), type,
            ours, theirs, 0)
  }))
})

# A curve built cycle by cycle with surv_from_tp(), as the curve of the alive
# state of a two-state partitioned survival model with quarterly cycles: its
# value at each cycle boundary, read off the model's trace.
built_curve <- function(expression, n_cycles, tables = list(), calculations = NULL) {
  m <- pex_model(
    name = "Curve built cycle by cycle", type = "psm",
    settings = pex_settings(cycle_length = 0.25, n_cycles = n_cycles,
                            discount_costs = 0, discount_effects = 0),
    states = data.frame(name = c("Alive", "Dead"), dead = c(FALSE, TRUE)),
    strategies = "All", tables = tables, calculations = calculations,
    curves = data.frame(strategy = NA, state = "Alive", expression = expression),
    state_values = data.frame(state = "Alive", value = "utility", expression = "1"))
  pex_run(m)$trace[["All"]][, "Alive"]
}

# A hazard kept at or above that of the general population: a Weibull curve
# whose hazard falls (shape 0.7, scale 6), for people aged 70 whose yearly
# probability of death at age 70 + k is 0.025 * 1.1^k (a lookup table), over
# 30 years. The population's hazard is the higher from year 14 on. The
# reference multiplies the survival cycle by cycle in R.
checks$curve_floor <- local({
  life_table <- data.frame(x = 70:100, y = 0.025 * 1.1^(0:30))
  ours <- built_curve(
    "surv_from_tp(max(tp_weibull(time, cycle_length, 0.7, 6), p_gp))", 120,
    tables = list(life_table = life_table),
    calculations = data.frame(
      name = "p_gp", description = "",
      expression = "rescale_prob(lookup(life_table, 70 + floor(time)), 1, cycle_length)"))
  S <- function(t) stats::pweibull(t, 0.7, 6, lower.tail = FALSE)
  theirs <- numeric(120)
  surv <- 1
  for (u in 1:120) {
    t <- (u - 1) * 0.25
    p_curve <- 1 - S(t + 0.25) / S(t)
    p_population <- 1 - (1 - life_table$y[floor(t) + 1])^0.25
    surv <- surv * (1 - max(p_curve, p_population))
    theirs[u] <- surv
  }
  years <- 1:30
  compare("R loop", "The survival multiplied cycle by cycle in R",
          "Curves built cycle by cycle, quarterly cycles",
          paste0("survival at year ", years, ", Weibull (0.7, 6) with the hazard of a ",
                 "population aged 70 as a floor"), "All",
          ours[4 * years + 1], theirs[4 * years], exact(theirs[4 * years]))
})

# heemod's join() of a Weibull curve with a hazard ratio of 0.6 and the curve
# without it, at year 3, is a curve whose effect stops at year 3: in PExEasy,
# surv_from_tp() of the probabilities with waning_hr(0.6, ..., 3, 0,
# "instant") as the hazard ratio, read at the middle of each cycle. heemod's
# add_hazards() of a Weibull and a Gompertz curve is surv_from_tp() of the
# probability of leaving the curve by either. Survival every half year over
# 10 years.
if (has("heemod")) {
  checks$heemod_built <- local({
    w <- heemod::define_surv_dist("weibull", shape = 1.3, scale = 4)
    g <- heemod::define_surv_dist("gompertz", shape = 0.1, rate = 0.05)
    # apply_hr(), join() and add_hazards() keep the names of the curves and look
    # them up later in the global environment; do.call() hands them the curves.
    joined <- do.call(heemod::join, list(do.call(heemod::apply_hr, list(w, 0.6)), w, at = 3))
    added <- do.call(heemod::add_hazards, list(w, g))
    # compute_surv() takes every cycle from the first one given.
    at <- seq(2, 40, by = 2)
    theirs <- function(d) {
      heemod::compute_surv(d, time = 0:40, cycle_length = 0.25, type = "survival")[at + 1]
    }
    ours_joined <- built_curve(paste0(
      "surv_from_tp(apply_hr(tp_weibull(time, cycle_length, 1.3, 4), ",
      "waning_hr(0.6, time + cycle_length / 2, 3, 0, \"instant\")))"), 40)
    ours_added <- built_curve(paste0(
      "surv_from_tp(1 - (1 - tp_weibull(time, cycle_length, 1.3, 4)) * ",
      "(1 - tp_gompertz(time, cycle_length, 0.1, 0.05)))"), 40)
    rbind(
      compare("heemod", version_of("heemod"), "Curves built cycle by cycle, quarterly cycles",
              paste0("survival at year ", at / 4, ", Weibull (1.3, 4) with a hazard ratio ",
                     "of 0.6 until year 3 (join())"), "All",
              ours_joined[at + 1], theirs(joined), exact(theirs(joined))),
      compare("heemod", version_of("heemod"), "Curves built cycle by cycle, quarterly cycles",
              paste0("survival at year ", at / 4, ", Weibull (1.3, 4) and Gompertz (0.1, ",
                     "0.05) hazards added (add_hazards())"), "All",
              ours_added[at + 1], theirs(added), exact(theirs(added))))
  })
}

# hesim --------------------------------------------------------------------------

# Values of the first sample by state (rows) and strategy (columns), in the
# order of PExEasy's `by_state`.
hesim_by_state <- function(x, value) {
  x <- x[x$sample == 1, ]
  as.vector(tapply(x[[value]], list(x$state_id, x$strategy_id), sum))
}

if (has("hesim", "data.table")) {
  suppressMessages(library(hesim))
  # The HIV model of hesim's vignette "Markov cohort models", with the
  # expected values of its distributions instead of random draws.
  counts <- matrix(c(1251, 350, 116, 17, 0, 731, 512, 15,
                     0, 0, 1312, 437, 0, 0, 0, 469), 4, byrow = TRUE,
                   dimnames = list(LETTERS[1:4], LETTERS[1:4]))
  p <- counts / rowSums(counts)
  params <- list(
    p_mono = c(A_B = p["A", "B"], A_C = p["A", "C"], A_D = p["A", "D"],
               B_C = p["B", "C"], B_D = p["B", "D"], C_D = p["C", "D"]),
    rr_comb = 0.509, c_dmed = c(A = 1701, B = 1774, C = 6948),
    c_cmed = c(A = 1055, B = 1278, C = 2059), c_zido = 2278, c_lam = 2086.5,
    u = 1)
  rng_def <- define_rng({
    list(p_mono = fixed(p_mono), rr_comb = fixed(rr_comb), c_zido = c_zido,
         c_lam = c_lam, c_dmed = fixed(c_dmed), c_cmed = fixed(c_cmed), u = u)
  }, n = 1)
  tparams_def <- define_tparams({
    rr <- ifelse(strategy_name == "Monotherapy" | time > 2, 1, rr_comb)
    list(
      tpmatrix = tpmatrix(
        C, p_mono$A_B * rr, p_mono$A_C * rr, p_mono$A_D * rr,
        0, C,               p_mono$B_C * rr, p_mono$B_D * rr,
        0, 0,               C,               p_mono$C_D * rr,
        0, 0,               0,               1),
      utility = u,
      costs = list(
        drug = ifelse(strategy_name == "Monotherapy" | time > 2,
                      c_zido, c_zido + c_lam),
        community_medical = c_cmed,
        direct_medical = c_dmed))
  }, times = c(2, Inf))
  hesim_dat <- hesim_data(
    strategies = data.table::data.table(
      strategy_id = 1:2, strategy_name = c("Monotherapy", "Combination therapy")),
    patients = data.table::data.table(patient_id = 1),
    states = data.table::data.table(state_id = 1:3,
                                    state_name = c("A", "B", "C")))
  econmod <- create_CohortDtstm(
    define_model(tparams_def = tparams_def, rng_def = rng_def, params = params),
    expand(hesim_dat, by = c("strategies", "patients")))
  econmod$sim_stateprobs(n_cycles = 20)
  # hesim discounts continuously, so an annual rate of 6% is log(1.06).
  econmod$sim_costs(dr = log(1.06), integrate_method = "riemann_right")
  econmod$sim_qalys(dr = 0, integrate_method = "riemann_right")
  hesim_cost <- tapply(econmod$costs_$costs, econmod$costs_$strategy_id, sum)
  hesim_ly <- tapply(econmod$qalys_$qalys, econmod$qalys_$strategy_id, sum)
  # hesim also gives costs and QALYs by state, without the death state.
  hiv_alive <- hiv_res$by_state[hiv_res$by_state$state != "Death", ]
  checks$hesim <- rbind(
    compare("hesim", version_of("hesim"), "HIV", "cost", hiv$strategy,
            hiv$cost, unname(hesim_cost), exact(hiv$cost)),
    compare("hesim", version_of("hesim"), "HIV", "life years", hiv$strategy,
            hiv$ly, unname(hesim_ly), exact(hiv$ly)),
    compare("hesim", version_of("hesim"), "HIV, by health state",
            paste("cost,", hiv_alive$state), hiv_alive$strategy, hiv_alive$cost,
            hesim_by_state(econmod$costs_, "costs"), exact(hiv_alive$cost)),
    compare("hesim", version_of("hesim"), "HIV, by health state",
            paste("life years,", hiv_alive$state), hiv_alive$strategy, hiv_alive$ly,
            hesim_by_state(econmod$qalys_, "qalys"), exact(hiv_alive$ly))
  )
}

# hesim: hip replacement with correlated coefficients ------------------------------

if (has("hesim", "data.table")) {
  suppressMessages(library(hesim))
  # The hip replacement model of hesim's vignette "Time inhomogeneous Markov
  # cohort models", for women aged 60 as in PExEasy's example. hesim draws
  # the five coefficients of the revision regression from their multivariate
  # normal distribution (Briggs et al. 2006); PExEasy's example has the same
  # standard errors and correlations, and the same other distributions.
  thr_coef <- c(lngamma = 0.3740968, cons = -5.490935, age = -0.0367022,
                male = 0.768536, np1 = -1.344474)
  thr_vcov <- matrix(c(0.0474501^2, -0.005691, 0.000000028, 0.0000051, 0.000259,
                       -0.005691, 0.207892^2, -0.000783, -0.007247, -0.000642,
                       0.000000028, -0.000783, 0.0052112^2, 0.000033, -0.000111,
                       0.0000051, -0.007247, 0.000033, 0.109066^2, 0.000184,
                       0.000259, -0.000642, -0.000111, 0.000184, 0.3825815^2),
                     5, 5, byrow = TRUE, dimnames = list(names(thr_coef), names(thr_coef)))
  thr_params <- list(
    omrPTHR_shape1 = 2, omrPTHR_shape2 = 98, rr_coef = thr_coef, rr_vcov = thr_vcov,
    mr_female = c("35" = .00099, "45" = .0026, "55" = .0067, "65" = .0193,
                  "75" = .0535, "85" = .1548),
    omrRTHR_shape1 = 2, omrRTHR_shape2 = 98, rrr_shape1 = 4, rrr_shape2 = 96,
    u_mean = c(PrimaryTHR = 0, SuccessP = .85, Revision = .30, SuccessR = .75),
    u_se = c(PrimaryTHR = 0, SuccessP = .03, Revision = .03, SuccessR = .04),
    c_med_mean = c(PrimaryTHR = 0, SuccessP = 0, Revision = 5294, SuccessR = 0),
    c_med_se = c(PrimaryTHR = 0, SuccessP = 0, Revision = 1487, SuccessR = 0),
    c_Standard = 394, c_NP1 = 579)
  thr_tparams <- define_tparams({
    scale <- exp(rr_coef$cons + rr_coef$age * age + rr_coef$male * (sex == "Male") +
                   rr_coef$np1 * (strategy_name == "NP1"))
    shape <- exp(rr_coef$lngamma)
    rr <- 1 - exp(scale * ((time - 1)^shape - time^shape))
    age_new <- age + time
    mr <- mr_female[["35"]] * (age_new >= 35 & age_new < 45) +
      mr_female[["45"]] * (age_new >= 45 & age_new < 55) +
      mr_female[["55"]] * (age_new >= 55 & age_new < 65) +
      mr_female[["65"]] * (age_new >= 65 & age_new < 75) +
      mr_female[["75"]] * (age_new >= 75 & age_new < 85) +
      mr_female[["85"]] * (age_new >= 85)
    list(tpmatrix = tpmatrix(
      0, C, 0,   0, omrPTHR,
      0, C, rr,  0, mr,
      0, 0, 0,   C, omrRTHR + mr,
      0, 0, rrr, C, mr,
      0, 0, 0,   0, 1))
  }, times = 1:60)
  thr_statevals <- define_tparams({
    list(utility = u,
         costs = list(prosthesis = ifelse(strategy_name == "Standard", c_Standard, c_NP1),
                      medical = c_med))
  })
  thr_data <- expand(hesim_data(
    strategies = data.table::data.table(strategy_id = 1:2,
                                        strategy_name = c("Standard", "NP1")),
    patients = data.table::data.table(patient_id = 1, sex = "Female", age = 60),
    states = data.table::data.table(
      state_id = 1:4, state_name = c("PrimaryTHR", "SuccessP", "Revision", "SuccessR"))),
    by = c("strategies", "patients"))
  # Total discounted costs and QALYs: samples x strategies.
  thr_run <- function(rng_def) {
    econmod <- create_CohortDtstm(
      define_model(tparams_def = list(thr_tparams, thr_statevals), rng_def = rng_def,
                   params = thr_params),
      thr_data, cost_args = list(prosthesis = list(method = "starting"),
                                 medical = list(method = "wlos")))
    econmod$sim_stateprobs(n_cycles = 60)
    # Annual rates of 1.5% and 6% are continuous rates of log(1.015) and
    # log(1.06); "riemann_left" counts the cohort at the start of each cycle.
    econmod$sim_qalys(dr = log(1.015), integrate_method = "riemann_left")
    econmod$sim_costs(dr = log(1.06), integrate_method = "riemann_left")
    total <- function(x, value) {
      s <- stats::aggregate(x[[value]], list(sample = x$sample, strategy = x$strategy_id), sum)
      matrix(s$x[order(s$strategy, s$sample)], ncol = 2)
    }
    list(cost = total(econmod$costs_, "costs"), qaly = total(econmod$qalys_, "qalys"),
         cost_by_state = hesim_by_state(econmod$costs_, "costs"),
         qaly_by_state = hesim_by_state(econmod$qalys_, "qalys"))
  }
  det <- thr_run(define_rng({
    list(omrPTHR = omrPTHR_shape1 / (omrPTHR_shape1 + omrPTHR_shape2),
         rr_coef = fixed(rr_coef), mr_female = fixed(mr_female),
         omrRTHR = omrRTHR_shape1 / (omrRTHR_shape1 + omrRTHR_shape2),
         rrr = rrr_shape1 / (rrr_shape1 + rrr_shape2),
         u = fixed(u_mean), c_med = fixed(c_med_mean),
         c_Standard = c_Standard, c_NP1 = c_NP1)
  }, n = 1))
  # The vignette's distributions, for n samples.
  thr_rng <- function(n) {
    define_rng({
      list(omrPTHR = beta_rng(shape1 = omrPTHR_shape1, shape2 = omrPTHR_shape2),
           rr_coef = multi_normal_rng(mu = rr_coef, Sigma = rr_vcov),
           mr_female = fixed(mr_female),
           omrRTHR = beta_rng(shape1 = omrRTHR_shape1, shape2 = omrRTHR_shape2),
           rrr = beta_rng(shape1 = rrr_shape1, shape2 = rrr_shape2),
           u = beta_rng(mean = u_mean, sd = u_se),
           c_med = gamma_rng(mean = c_med_mean, sd = c_med_se),
           c_Standard = c_Standard, c_NP1 = c_NP1)
    }, n = n)
  }
  n_psa <- 5000
  set.seed(12345)
  ref <- thr_run(thr_rng(n_psa))
  ours <- pex_run_psa(pex_example("thr"), n_sim = n_psa, seed = 12345)
  # Each statistic with its standard error: means, standard deviations (by
  # the delta method, from the fourth central moment) and a probability.
  thr_stats <- function(cost, qaly) {
    mean_se <- function(x) c(mean(x), stats::sd(x) / sqrt(length(x)))
    sd_se <- function(x) {
      s <- stats::sd(x)
      c(s, sqrt((mean((x - mean(x))^4) - s^4) / length(x)) / (2 * s))
    }
    ic <- cost[, 2] - cost[, 1]
    iq <- qaly[, 2] - qaly[, 1]
    p <- mean(2200 * iq - ic > 0)
    rbind(mean_se(cost[, 1]), mean_se(cost[, 2]), mean_se(qaly[, 1]), mean_se(qaly[, 2]),
          sd_se(ic), sd_se(iq), c(p, sqrt(p * (1 - p) / length(ic))))
  }
  a <- thr_stats(ours$cost, ours$qaly)
  b <- thr_stats(ref$cost, ref$qaly)
  thr_alive <- thr_res$by_state[thr_res$by_state$state != "Death", ]
  checks$hesim_thr <- rbind(
    compare("hesim", version_of("hesim"), "THR", "cost", thr$strategy,
            thr$cost, det$cost[1, ], exact(thr$cost)),
    compare("hesim", version_of("hesim"), "THR", "QALYs", thr$strategy,
            thr$qaly, det$qaly[1, ], exact(thr$qaly)),
    compare("hesim", version_of("hesim"), "THR, by health state",
            paste("cost,", thr_alive$state), thr_alive$strategy, thr_alive$cost,
            det$cost_by_state, exact(thr_alive$cost)),
    compare("hesim", version_of("hesim"), "THR, by health state",
            paste("QALYs,", thr_alive$state), thr_alive$strategy, thr_alive$qaly,
            det$qaly_by_state, exact(thr_alive$qaly)),
    compare("hesim PSA", version_of("hesim"),
            "THR, PSA with correlated coefficients (5,000 samples each)",
            c("mean cost", "mean cost", "mean QALYs", "mean QALYs",
              "SD of the incremental cost", "SD of the incremental QALYs",
              "probability cost-effective, WTP 2,200"),
            c("Standard", "NP1", "Standard", "NP1", "NP1", "NP1", "NP1"),
            a[, 1], b[, 1], n_se * sqrt(a[, 2]^2 + b[, 2]^2))
  )

  # A set of samples (D127): 2,000 samples of the uncertain parameters drawn
  # by hesim from the vignette's distributions, which hesim takes with
  # custom() and PExEasy as a set of samples of its example. With as many PSA
  # samples as the set has, both take the samples in order, so each sample's
  # costs and QALYs agree.
  n_set <- 2000
  set.seed(2027)
  set_draws <- eval_rng(thr_rng(n_set), params = thr_params)
  set_table <- data.frame(
    omrPTHR = set_draws$omrPTHR, omrRTHR = set_draws$omrRTHR, rrr = set_draws$rrr,
    cons = set_draws$rr_coef$cons, ageC = set_draws$rr_coef$age,
    maleC = set_draws$rr_coef$male, lngamma = set_draws$rr_coef$lngamma,
    lnrrNP1 = set_draws$rr_coef$np1, u_successP = set_draws$u$SuccessP,
    u_revisionTHR = set_draws$u$Revision, u_successR = set_draws$u$SuccessR,
    c_revisionTHR = set_draws$c_med$Revision)
  set_ref <- thr_run(define_rng({
    list(omrPTHR = custom(draws$omrPTHR), rr_coef = custom(as.matrix(draws$rr_coef)),
         mr_female = fixed(mr_female), omrRTHR = custom(draws$omrRTHR),
         rrr = custom(draws$rrr), u = custom(as.matrix(draws$u)),
         c_med = custom(as.matrix(draws$c_med)), c_Standard = c_Standard, c_NP1 = c_NP1)
  }, n = n_set, draws = set_draws))
  set_ours <- pex_run_psa(pex_set_samples(pex_example("thr"), set_table, "hesim"),
                          n_sim = n_set, seed = 1)
  # The sample of each strategy whose costs (or QALYs) differ most, and the
  # share of the samples in which NP1 is cost-effective.
  set_worst <- function(ours, theirs) {
    k <- cbind(apply(abs(ours - theirs), 2, which.max), 1:2)
    list(ours = ours[k], theirs = theirs[k])
  }
  set_ce <- function(psa) {
    mean(2200 * (psa$qaly[, 2] - psa$qaly[, 1]) - (psa$cost[, 2] - psa$cost[, 1]) > 0)
  }
  worst_cost <- set_worst(set_ours$cost, set_ref$cost)
  worst_qaly <- set_worst(set_ours$qaly, set_ref$qaly)
  set_hesim <- c(colMeans(set_ref$cost), colMeans(set_ref$qaly), worst_cost$theirs,
                 worst_qaly$theirs, set_ce(set_ref))
  checks$hesim_thr_set <- compare(
    "hesim set of samples", version_of("hesim"),
    "THR, PSA of one set of 2,000 samples (custom())",
    c("mean cost", "mean cost", "mean QALYs", "mean QALYs",
      rep(c("cost of the sample that differs most", "QALYs of the sample that differs most"),
          each = 2), "probability cost-effective, WTP 2,200"),
    c(rep(c("Standard", "NP1"), 4), "NP1"),
    c(colMeans(set_ours$cost), colMeans(set_ours$qaly), worst_cost$ours, worst_qaly$ours,
      set_ce(set_ours)),
    set_hesim, exact(set_hesim))
}

# hesim: multinomial logistic regressions -------------------------------------------

if (has("hesim", "data.table", "nnet")) {
  suppressMessages(library(hesim))
  # hesim's vignette "Multinomial logistic regression": two regressions
  # fitted with nnet::multinom() to multinom3_exdata give the yearly
  # transitions of 100 patients drawn from the data, by strategy, sex, a
  # natural spline of age and the period (years 1-2, 3-6 and 7 on). Its code,
  # with a seed before the patients are drawn.
  set.seed(1)
  ml_tmat <- rbind(c(0, 1, 2), c(NA, 0, 1), c(NA, NA, NA))
  colnames(ml_tmat) <- rownames(ml_tmat) <- c("Healthy", "Sick", "Death")
  ml_transitions <- data.table::data.table(multinom3_exdata$transitions)
  ml_first_year <- ml_transitions[ml_transitions$year == 1, c("patient_id", "age", "female")]
  ml_patients <- ml_first_year[sample.int(nrow(ml_first_year), 100)]
  ml_patients$grp_id <- seq_len(100)
  ml_strategies <- data.table::data.table(strategy_id = 1:2,
                                          strategy_name = c("Reference", "Intervention"))
  ml_states <- data.table::data.table(state_id = 1:2, state_name = c("Healthy", "Sick"))
  ml_formula <- state_to ~ strategy_name + female + splines::ns(age, df = 5) + year_cat
  ml_fit_healthy <- nnet::multinom(
    ml_formula, data = ml_transitions[ml_transitions$state_from == "Healthy"], trace = FALSE)
  ml_fit_sick <- nnet::multinom(
    ml_formula, data = droplevels(ml_transitions[ml_transitions$state_from == "Sick"]),
    trace = FALSE)
  ml_times <- time_intervals(data.table::data.table(
    year_cat = levels(ml_transitions$year_cat), time_start = c(0, 2, 6)))
  ml_econmod <- function(patients, n, uncertainty, utility, medical) {
    dat <- hesim_data(patients = patients, strategies = ml_strategies, states = ml_states)
    econmod <- CohortDtstm$new(
      trans_model = create_CohortDtstmTrans(
        multinom_list(healthy = ml_fit_healthy, sick = ml_fit_sick),
        input_data = expand(dat, times = ml_times), trans_mat = ml_tmat, n = n,
        uncertainty = uncertainty),
      utility_model = create_StateVals(utility, n = n, hesim_data = dat),
      cost_models = list(
        Drug = create_StateVals(stateval_tbl(multinom3_exdata$costs$drugs, dist = "fixed"),
                                n = n, hesim_data = dat),
        Medical = create_StateVals(medical, n = n, hesim_data = dat)))
    econmod$sim_stateprobs(n_cycles = 20)
    econmod$sim_qalys(dr = 0.03)
    econmod$sim_costs(dr = 0.03)
    econmod
  }
  # The coefficients fixed and the state values at their means.
  ml_means <- function(x) {
    stateval_tbl(data.frame(x[setdiff(names(x), c("mean", "se"))], est = x$mean),
                 dist = "fixed")
  }
  ml_hesim <- ml_econmod(ml_patients, 1, "none", ml_means(multinom3_exdata$utility),
                         ml_means(multinom3_exdata$costs$medical))

  # PExEasy: a linear predictor per regression equation, of the
  # coefficients, the patient's sex and the values of the spline basis at the
  # patient's age (each regression has its own knots); the strategy's
  # coefficient joins it in the Intervention's transitions and the period's
  # from `time`, the time at the start of the cycle. The patients are
  # subgroups that change the sex and the basis values.
  ml_basis <- function(fit, age) {
    predvars <- as.list(attr(stats::terms(fit), "predvars"))
    call <- predvars[[grep("ns(", vapply(predvars, \(x) deparse(x)[1L], ""), fixed = TRUE)]]
    call[[2L]] <- age
    as.numeric(eval(call))
  }
  ml_terms <- c("cons", "int", "female", paste0("ns", 1:5), "y2", "y3")
  ml_coef <- stats::setNames(
    c(stats::coef(ml_fit_healthy)["Sick", ], stats::coef(ml_fit_healthy)["Dead", ],
      stats::coef(ml_fit_sick)),
    paste0(rep(c("hs", "hd", "sd"), each = 10), "_", ml_terms))
  ml_linear <- function(eq, basis) {
    paste0(eq, "_cons + ", eq, "_female * female + ",
           paste0(eq, "_ns", 1:5, " * ", basis, 1:5, collapse = " + "), " + ", eq,
           "_y2 * (time >= 2 & time < 6) + ", eq, "_y3 * (time >= 6)")
  }
  ml_transitions_of <- function(strategy, int) {
    xb <- function(eq) paste0("xb_", eq, if (int) paste0(" + ", eq, "_int"))
    total <- paste0("(1 + exp(", xb("hs"), ") + exp(", xb("hd"), "))")
    data.frame(strategy = strategy, from = c("Healthy", "Healthy", "Healthy", "Sick", "Sick"),
               to = c("Healthy", "Sick", "Dead", "Sick", "Dead"),
               expression = c("C", paste0("exp(", xb("hs"), ") / ", total),
                              paste0("exp(", xb("hd"), ") / ", total), "C",
                              paste0("1 / (1 + exp(-(", xb("sd"), ")))")))
  }
  ml_basis_names <- c(paste0("bh", 1:5), paste0("bs", 1:5))
  ml_values <- vapply(seq_len(100), function(k) {
    c(ml_patients$female[k], ml_basis(ml_fit_healthy, ml_patients$age[k]),
      ml_basis(ml_fit_sick, ml_patients$age[k]))
  }, numeric(11))
  # For the PSA, the coefficients are normal, with the standard errors and
  # correlations of each regression's vcov(); the utilities are beta and the
  # medical costs gamma, by their means and standard errors, as hesim's
  # stateval_tbl().
  ml_utility <- multinom3_exdata$utility
  ml_medical <- multinom3_exdata$costs$medical
  ml_parameters <- data.frame(
    name = c(names(ml_coef), "female", ml_basis_names, "u_healthy", "u_sick", "c_healthy",
             "c_sick"),
    value = c(unname(ml_coef), ml_values[, 1L], ml_utility$mean, ml_medical$mean),
    dist = c(rep("normal", 30), rep("fixed", 11), "beta", "beta", "gamma", "gamma"),
    se = c(rep(NA, 41), ml_utility$se, ml_medical$se))
  ml_vcov <- function(fit, eq) {
    v <- stats::vcov(fit)
    dimnames(v) <- rep(list(paste0(rep(eq, each = 10), "_", ml_terms)), 2)
    v
  }
  # hesim discounts each point in time continuously and integrates by the
  # trapezoid rule: the mean of the sums over the cycles' starts and over
  # their ends, PExEasy's runs with the correction and the discount at the
  # start or at the end.
  ml_model <- function(correction, patients = TRUE) {
    m <- pex_model(
      name = "hesim multinomial logistic model",
      settings = pex_settings(n_cycles = 20, discount_costs = exp(0.03) - 1,
                              discount_effects = exp(0.03) - 1, correction = correction,
                              discount_timing = correction, comparator = "Reference"),
      states = data.frame(name = c("Healthy", "Sick", "Dead"), initial = c(1, 0, 0),
                          dead = c(FALSE, FALSE, TRUE)),
      strategies = c("Reference", "Intervention"),
      cost_categories = c("drug", "medical"),
      parameters = ml_parameters,
      calculations = data.frame(name = c("xb_hs", "xb_hd", "xb_sd"),
                                expression = c(ml_linear("hs", "bh"), ml_linear("hd", "bh"),
                                               ml_linear("sd", "bs"))),
      transitions = rbind(ml_transitions_of("Reference", FALSE),
                          ml_transitions_of("Intervention", TRUE),
                          data.frame(strategy = NA, from = "Dead", to = "Dead",
                                     expression = "1")),
      state_values = data.frame(
        strategy = c(NA, NA, NA, NA, "Reference", "Reference", "Intervention",
                     "Intervention"),
        state = rep(c("Healthy", "Sick"), 4),
        value = c("utility", "utility", "medical", "medical", rep("drug", 4)),
        expression = c("u_healthy", "u_sick", "c_healthy", "c_sick", "2000", "2000", "5000",
                       "5000")),
      subgroups = if (patients) data.frame(name = paste("Patient", 1:100), weight = 1),
      subgroup_values = if (patients) data.frame(
        subgroup = rep(paste("Patient", 1:100), each = 11),
        input = rep(c("female", ml_basis_names), 100), value = as.character(c(ml_values))))
    m <- pex_set_covariance(m, ml_vcov(ml_fit_healthy, c("hs", "hd")))
    pex_set_covariance(m, ml_vcov(ml_fit_sick, "sd"))
  }
  ml_runs <- lapply(c("start", "end"), \(x) pex_run_subgroups(ml_model(x))$runs)
  ml_both <- merge(ml_runs[[1]], ml_runs[[2]], by = c("subgroup", "strategy"), sort = FALSE)
  ml_both$cost <- (ml_both$cost.x + ml_both$cost.y) / 2
  ml_both$qaly <- (ml_both$qaly.x + ml_both$qaly.y) / 2
  ml_pex <- ml_both[startsWith(ml_both$subgroup, "Patient "), ]
  ml_pex$grp_id <- as.integer(sub("Patient ", "", ml_pex$subgroup))
  ml_pex <- ml_pex[order(match(ml_pex$strategy, ml_strategies$strategy_name), ml_pex$grp_id), ]
  ml_sum <- function(x, value) {
    s <- stats::aggregate(x[[value]], list(grp = x$grp_id, strategy = x$strategy_id), sum)
    s$x[order(s$strategy, s$grp)]
  }
  ml_cost <- ml_sum(ml_hesim$costs_, "costs")
  ml_qaly <- ml_sum(ml_hesim$qalys_, "qalys")
  ml_population <- ml_both[ml_both$subgroup == "Population", ]
  ml_population <- ml_population[match(ml_strategies$strategy_name, ml_population$strategy), ]
  ml_shares <- as.data.frame(ml_hesim$stateprobs_)
  ml_shares <- ml_shares[ml_shares$grp_id == 1, ]
  ml_shares <- ml_shares[order(ml_shares$strategy_id, ml_shares$state_id, ml_shares$t), ]
  ml_trace <- pex_run(ml_model("start"))$trace
  ml_trace <- c(ml_trace$Reference, ml_trace$Intervention)
  ml_label <- "Healthy-Sick-Dead, hesim's multinomial logistic regression vignette"
  checks$hesim_mlogit <- rbind(
    compare("hesim", version_of("hesim"), paste0(ml_label, ", patient 1"),
            paste("share at year", rep(0:20, 6), "in",
                  rep(rep(c("Healthy", "Sick", "Dead"), each = 21), 2)),
            rep(ml_strategies$strategy_name, each = 63), ml_trace, ml_shares$prob,
            exact(ml_trace)),
    compare("hesim", version_of("hesim"), paste0(ml_label, ", each of 100 patients"),
            paste("cost of patient", ml_pex$grp_id), ml_pex$strategy, ml_pex$cost, ml_cost,
            exact(ml_pex$cost)),
    compare("hesim", version_of("hesim"), paste0(ml_label, ", each of 100 patients"),
            paste("QALYs of patient", ml_pex$grp_id), ml_pex$strategy, ml_pex$qaly, ml_qaly,
            exact(ml_pex$qaly)),
    compare("hesim", version_of("hesim"), paste0(ml_label, ", mean of 100 patients"),
            rep(c("cost", "QALYs"), each = 2), rep(ml_population$strategy, 2),
            c(ml_population$cost, ml_population$qaly),
            c(tapply(ml_cost, rep(1:2, each = 100), mean),
              tapply(ml_qaly, rep(1:2, each = 100), mean)),
            exact(c(ml_population$cost, ml_population$qaly))))

  # The PSA of patient 1: hesim draws each regression's coefficients from
  # their multivariate normal distribution, PExEasy from normal margins
  # joined by a Gaussian copula with the same correlations, which is the same
  # distribution; 5,000 samples each, and PExEasy's start and end runs with
  # one seed, so that each sample is the mean of the same draws.
  ml_psa_hesim <- ml_econmod(ml_patients[1L], 5000, "normal",
                             stateval_tbl(ml_utility, dist = "beta"),
                             stateval_tbl(ml_medical, dist = "gamma"))
  ml_by_sample <- function(x, value) {
    s <- stats::aggregate(x[[value]], list(sample = x$sample, strategy = x$strategy_id), sum)
    matrix(s$x[order(s$strategy, s$sample)], ncol = 2)
  }
  ml_psa_runs <- lapply(c("start", "end"), \(x) {
    pex_run_psa(ml_model(x, patients = FALSE), n_sim = 5000, seed = 2024)
  })
  ml_mean_se <- function(x) {
    rbind(colMeans(x), apply(x, 2L, \(v) stats::sd(v) / sqrt(length(v))))
  }
  ml_psa_rows <- lapply(c("cost", "qaly"), function(v) {
    a <- ml_mean_se((ml_psa_runs[[1]][[v]] + ml_psa_runs[[2]][[v]]) / 2)
    b <- ml_mean_se(ml_by_sample(if (v == "cost") ml_psa_hesim$costs_ else ml_psa_hesim$qalys_,
                                 if (v == "cost") "costs" else "qalys"))
    compare("hesim PSA", version_of("hesim"),
            paste0(ml_label, ", PSA of patient 1 (5,000 samples each)"),
            if (v == "cost") "mean cost" else "mean QALYs", ml_strategies$strategy_name,
            a[1L, ], b[1L, ], n_se * sqrt(a[2L, ]^2 + b[2L, ]^2))
  })
  checks$hesim_mlogit <- rbind(checks$hesim_mlogit, do.call(rbind, ml_psa_rows))
}

# hesim: cost-effectiveness analysis of a PSA ---------------------------------------

if (has("hesim", "data.table")) {
  suppressMessages(library(hesim))
  # hesim's vignette "Cost-effectiveness analysis" summarises PSA samples
  # with cea() and cea_pw(). Here they are given PExEasy's own samples of the
  # Sick-Sicker model, with the strategies as a factor in PExEasy's order
  # (hesim sorts by strategy), at thresholds from 0 to 200,000.
  ss_psa <- pex_run_psa(pex_example("sick_sicker"), n_sim = 1000, seed = 42)
  ss_k <- seq(0, 200000, 10000)
  ss_strategies <- ss_psa$strategies
  ss_comparator <- ss_psa$model$settings$comparator
  ss_others <- ss_strategies[ss_strategies != ss_comparator]
  ss_samples <- data.frame(sample = rep(seq_len(ss_psa$n_sim), length(ss_strategies)),
                           strategy = factor(rep(ss_strategies, each = ss_psa$n_sim),
                                             levels = ss_strategies),
                           qalys = c(ss_psa$qaly), costs = c(ss_psa$cost))
  ss_cea <- cea(ss_samples, k = ss_k, sample = "sample", strategy = "strategy",
                e = "qalys", c = "costs")
  ss_pw <- cea_pw(ss_samples, k = ss_k, comparator = ss_comparator, sample = "sample",
                  strategy = "strategy", e = "qalys", c = "costs")
  ss_summary <- summary(ss_psa)
  ss_ceac <- pex_ceac(ss_psa, ss_k)
  # The pairwise results at each threshold, the thresholds first, then the
  # strategies, as hesim's.
  ss_by_k <- do.call(rbind, lapply(ss_k, \(k) summary(ss_psa, wtp = k)$pairwise))
  ss_by_k$k <- rep(ss_k, each = length(ss_others))
  ss_cea_summary <- as.data.frame(ss_cea$summary)
  ss_cea_summary <- ss_cea_summary[match(ss_strategies, ss_cea_summary$strategy), ]
  ss_pw_summary <- as.data.frame(ss_pw$summary)
  ss_pw_summary <- ss_pw_summary[match(ss_others, ss_pw_summary$strategy), ]
  stopifnot(identical(as.character(ss_cea$mce$strategy), ss_ceac$strategy),
            identical(ss_cea$mce$k, ss_ceac$wtp), identical(ss_cea$evpi$k, ss_k),
            identical(as.character(ss_pw$ceac$strategy), ss_by_k$strategy),
            identical(as.character(ss_pw$inmb$strategy), ss_by_k$strategy),
            identical(ss_pw$ceac$k, ss_by_k$k), identical(ss_pw$inmb$k, ss_by_k$k))
  ss_row <- function(quantity, strategy, pex, reference) {
    compare("hesim", version_of("hesim"),
            "Sick-Sicker, hesim's cost-effectiveness analysis vignette, PSA of 1,000 samples",
            quantity, strategy, pex, reference, exact(pex))
  }
  ss_ranges <- c("mean", "2.5% quantile of", "97.5% quantile of")
  ss_at <- function(k) paste("at", formatC(k, format = "d", big.mark = ","))
  checks$hesim_cea <- rbind(
    do.call(rbind, Map(ss_row, paste(ss_ranges, rep(c("cost", "QALYs"), each = 3)),
                       list(ss_strategies),
                       ss_summary$results[c("cost_mean", "cost_lower", "cost_upper",
                                            "qaly_mean", "qaly_lower", "qaly_upper")],
                       ss_cea_summary[c("c_mean", "c_lower", "c_upper", "e_mean", "e_lower",
                                        "e_upper")])),
    ss_row(paste("probability of the highest net benefit", ss_at(ss_ceac$wtp)),
           ss_ceac$strategy, ss_ceac$prob, ss_cea$mce$prob),
    ss_row(paste("highest expected net benefit", ss_at(ss_ceac$wtp)), ss_ceac$strategy,
           as.numeric(ss_ceac$optimal), ss_cea$mce$best),
    ss_row(paste("EVPI", ss_at(ss_k)), "All", pex_evpi(ss_psa, ss_k)$evpi, ss_cea$evpi$evpi),
    do.call(rbind, Map(ss_row,
                       c(paste(ss_ranges, rep(c("incremental cost", "incremental QALYs"),
                                              each = 3)), "ICER"),
                       list(ss_others),
                       ss_summary$pairwise[c("inc_cost_mean", "inc_cost_lower",
                                             "inc_cost_upper", "inc_qaly_mean",
                                             "inc_qaly_lower", "inc_qaly_upper", "icer")],
                       ss_pw_summary[c("ic_mean", "ic_lower", "ic_upper", "ie_mean",
                                       "ie_lower", "ie_upper", "icer")])),
    ss_row(paste("probability of a positive incremental net benefit", ss_at(ss_by_k$k)),
           ss_by_k$strategy, ss_by_k$prob_cost_effective, ss_pw$ceac$prob),
    ss_row(paste("mean incremental net benefit", ss_at(ss_by_k$k)), ss_by_k$strategy,
           ss_by_k$inmb_mean, ss_pw$inmb$einmb))
}

# hesim: partitioned survival -------------------------------------------------------

if (has("hesim", "data.table")) {
  suppressMessages(library(hesim))
  # The partitioned survival example in hesim's Psm. hesim's Weibull curves
  # have flexsurv's parameters, with coefficients on the log scale; a hazard
  # ratio hr on a Weibull curve of shape a divides its scale by hr^(1 / a),
  # so the new drug adds -log(hr) / a to the log scale. Costs are per year.
  v <- psm_v
  psm_data <- hesim_data(
    strategies = data.table::data.table(strategy_id = 1:2,
                                        strategy_name = c("Standard care", "New drug")),
    patients = data.table::data.table(patient_id = 1),
    states = data.table::data.table(state_id = 1:2,
                                    state_name = c("Progression-free", "Progressed")))
  psm_input <- expand(psm_data, by = c("strategies", "patients"))
  psm_input$intercept <- 1
  psm_input$new_drug <- as.numeric(psm_input$strategy_id == 2)
  weibull <- function(shape, scale, hr) {
    params_surv(coefs = list(
      shape = matrix(log(shape), 1, 1, dimnames = list(NULL, "intercept")),
      scale = matrix(c(log(scale), -log(hr) / shape), 1, 2,
                     dimnames = list(NULL, c("intercept", "new_drug")))),
      dist = "weibull")
  }
  fixed_values <- function(tbl) {
    create_StateVals(stateval_tbl(tbl, dist = "fixed"), n = 1, hesim_data = psm_data)
  }
  hesim_psm <- Psm$new(
    survival_models = create_PsmCurves(
      params_surv_list(pfs = weibull(v[["pfs_shape"]], v[["pfs_scale"]], v[["hr_pfs"]]),
                       os = weibull(v[["os_shape"]], v[["os_scale"]], v[["hr_os"]])),
      input_data = psm_input),
    utility_model = fixed_values(data.table::data.table(state_id = 1:2,
                                                        est = c(v[["u_pf"]], v[["u_pd"]]))),
    cost_models = list(
      drug = fixed_values(data.table::data.table(
        strategy_id = rep(1:2, each = 2), state_id = rep(1:2, 2),
        est = 12 * c(v[["c_soc"]], v[["c_soc"]], v[["c_new"]], v[["c_soc"]]))),
      care = fixed_values(data.table::data.table(state_id = 1:2,
                                                 est = 12 * c(v[["c_pf"]], v[["c_pd"]])))))
  # PExEasy's cycle boundaries, k / 12 years, computed the same way.
  hesim_psm$sim_survival(t = seq(0, 20, by = 1 / 12))
  hesim_psm$sim_stateprobs()
  psm_totals <- function(dr, method) {
    hesim_psm$sim_qalys(dr = dr, integrate_method = method)
    hesim_psm$sim_costs(dr = dr, integrate_method = method)
    list(cost = unname(tapply(hesim_psm$costs_$costs, hesim_psm$costs_$strategy_id, sum)),
         qaly = unname(tapply(hesim_psm$qalys_$qalys, hesim_psm$qalys_$strategy_id, sum)),
         cost_by_state = hesim_by_state(hesim_psm$costs_, "costs"),
         qaly_by_state = hesim_by_state(hesim_psm$qalys_, "qalys"))
  }
  # Without discounting, "trapz" is the trapezoidal rule. hesim discounts
  # continuously, at log(1.035) for 3.5% a year, and "riemann_left" counts
  # each cycle at its start, discounted from its start: PExEasy's correction
  # "start".
  trapz <- psm_totals(0, "trapz")
  left <- psm_totals(log(1.035), "riemann_left")
  # Life years: QALYs with a utility of 1 in both states.
  hesim_psm$utility_model <- fixed_values(data.table::data.table(state_id = 1:2, est = 1))
  hesim_psm$sim_qalys(dr = 0, integrate_method = "trapz")
  ly_by_state <- hesim_by_state(hesim_psm$qalys_, "qalys")
  # Shares of the cohort in each state at years 5 and 10 (cycle boundaries 60
  # and 120); hesim lists them by state, then time.
  sp <- hesim_psm$stateprobs_
  at <- expand.grid(state = seq_len(nrow(psm_model$states)), year = c(5, 10), strategy = 1:2)
  share_pex <- mapply(function(j, y, k) psm_res$trace[[k]][12 * y + 1, j],
                      at$state, at$year, at$strategy)
  share_hesim <- mapply(function(j, y, k) {
    sp$prob[sp$strategy_id == k & sp$state_id == j][12 * y + 1]
  }, at$state, at$year, at$strategy)
  start_model <- psm_model
  start_model$settings$correction <- "start"
  ours <- psm_res$summary
  ours_start <- pex_run(start_model)$summary
  alive <- psm_res$by_state[psm_res$by_state$state != "Death", ]
  hesim_source <- version_of("hesim")
  checks$hesim_psm <- rbind(
    compare("hesim", hesim_source, psm_label, "cost without discounting", ours$strategy,
            ours$cost_undisc, trapz$cost, exact(ours$cost_undisc)),
    compare("hesim", hesim_source, psm_label, "QALYs without discounting", ours$strategy,
            ours$qaly_undisc, trapz$qaly, exact(ours$qaly_undisc)),
    compare("hesim", hesim_source, paste0(psm_label, ", counted at the start of each cycle"),
            "cost", ours_start$strategy, ours_start$cost, left$cost, exact(ours_start$cost)),
    compare("hesim", hesim_source, paste0(psm_label, ", counted at the start of each cycle"),
            "QALYs", ours_start$strategy, ours_start$qaly, left$qaly, exact(ours_start$qaly)),
    compare("hesim", hesim_source, paste0(psm_label, ", by health state"),
            paste("cost without discounting,", alive$state), alive$strategy,
            alive$cost_undisc, trapz$cost_by_state, exact(alive$cost_undisc)),
    compare("hesim", hesim_source, paste0(psm_label, ", by health state"),
            paste("QALYs without discounting,", alive$state), alive$strategy,
            alive$qaly_undisc, trapz$qaly_by_state, exact(alive$qaly_undisc)),
    compare("hesim", hesim_source, paste0(psm_label, ", by health state"),
            paste("life years without discounting,", alive$state), alive$strategy,
            alive$ly_undisc, ly_by_state, exact(alive$ly_undisc)),
    compare("hesim", hesim_source, paste0(psm_label, ", shares of the cohort"),
            paste0("share in ", psm_model$states$name[at$state], ", year ", at$year),
            psm_model$strategies$name[at$strategy], share_pex, share_hesim,
            exact(share_pex))
  )
}

if (has("hesim", "data.table", "flexsurv", "survival")) {
  suppressMessages(library(hesim))
  # hesim's vignette "Partitioned survival models", PExEasy's example
  # lines_psm (D333): the vignette's Weibull fits and costs without
  # uncertainty, run by hesim for its three patients. hesim discounts each
  # point in time continuously and integrates by the trapezoid rule: the mean
  # of PExEasy's runs that count each cycle at its start and at its end, at
  # the yearly rate exp(0.03) - 1. hesim matches its cost regression's states
  # (state1 to state3) to its own state names in alphabetical order, so that
  # its first state takes the cost of the second: here PExEasy is given that
  # order too, and the example its intended order. The example's
  # coefficients have 10 significant digits.
  lp_label <- "Two lines of treatment, hesim's partitioned survival vignette"
  lp_data <- hesim_data(
    strategies = data.table::data.table(strategy_id = 1:3,
                                        strategy_name = paste("Strategy", 1:3)),
    patients = data.table::data.table(patient_id = 1:3, age = c(45, 50, 60),
                                      female = c(0, 0, 1)),
    states = data.table::data.table(state_id = 1:3, state_name = c(
      "Progression free (1st line)", "Progression free (2nd line)", "Progressed (2nd line)")))
  lp_fits <- lapply(1:3, function(k) {
    flexsurv::flexsurvreg(stats::as.formula(sprintf(paste(
      "survival::Surv(endpoint%d_time, endpoint%d_status) ~ age + female +",
      "factor(strategy_id)"), k, k)), data = psm4_exdata$survival, dist = "weibull")
  })
  lp_fixed <- function(tbl) {
    create_StateVals(stateval_tbl(tbl, dist = "fixed"), n = 1, hesim_data = lp_data)
  }
  lp_hesim <- Psm$new(
    survival_models = create_PsmCurves(
      do.call(flexsurvreg_list, lp_fits),
      input_data = expand(lp_data, by = c("strategies", "patients")), uncertainty = "none"),
    utility_model = lp_fixed(data.frame(state_id = 1:3, est = c(0.85, 0.75, 0.65))),
    cost_models = list(
      drug = lp_fixed(data.frame(strategy_id = 1:3, est = psm4_exdata$costs$drugs$costs)),
      medical = create_StateVals(
        stats::lm(costs ~ female + state_name, data = psm4_exdata$costs$medical),
        input_data = expand(lp_data, by = c("strategies", "patients", "states")),
        uncertainty = "none")))
  suppressWarnings(lp_hesim$sim_survival(t = seq(0, 12, by = 0.1)))
  lp_hesim$sim_stateprobs()
  lp_hesim$sim_costs(dr = 0.03)
  lp_hesim$sim_qalys(dr = 0.03, lys = TRUE)
  lp_theirs <- merge(
    lp_hesim$qalys_[, list(qaly = sum(qalys), ly = sum(lys)), by = c("strategy_id", "patient_id")],
    lp_hesim$costs_[, list(cost = sum(costs)), by = c("strategy_id", "patient_id")])
  lp_theirs <- lp_theirs[order(lp_theirs$strategy_id, lp_theirs$patient_id), ]
  lp_runs <- lapply(c("start", "end"), function(x) {
    m <- pex_example("lines_psm")
    m$settings$discount_costs <- m$settings$discount_effects <- exp(0.03) - 1
    m$settings$correction <- x
    m$settings$discount_timing <- x
    i <- m$state_values$value == "medical"
    m$state_values$expression[i] <- c("mc_cons + mc_female * female + mc_pf2",
                                      "mc_cons + mc_female * female + mc_pd",
                                      "mc_cons + mc_female * female")
    r <- pex_run_subgroups(m)$runs
    r <- r[startsWith(r$subgroup, "Patient"), ]
    r[order(r$strategy, r$subgroup), ]
  })
  lp_ours <- lp_runs[[1L]]
  for (f in c("cost", "qaly", "ly")) lp_ours[[f]] <- (lp_runs[[1L]][[f]] + lp_runs[[2L]][[f]]) / 2
  lp_close <- function(x) 1e-6 * pmax(1, abs(x))
  lp_what <- paste0(", ", lp_ours$subgroup)
  checks$hesim_lines_psm <- rbind(
    compare("hesim", version_of("hesim"), lp_label, paste0("cost", lp_what), lp_ours$strategy,
            lp_ours$cost, lp_theirs$cost, lp_close(lp_ours$cost)),
    compare("hesim", version_of("hesim"), lp_label, paste0("QALYs", lp_what), lp_ours$strategy,
            lp_ours$qaly, lp_theirs$qaly, lp_close(lp_ours$qaly)),
    compare("hesim", version_of("hesim"), lp_label, paste0("life years", lp_what),
            lp_ours$strategy, lp_ours$ly, lp_theirs$ly, lp_close(lp_ours$ly)))
}

# Spline curves in a partitioned survival model -------------------------------------

if (has("heemod", "hesim", "data.table")) {
  # Progression-free survival (endpoint 1) and overall survival (endpoint 3) in
  # hesim's example data psm4_exdata, fitted with flexsurvspline(): on the
  # hazard scale with one internal knot and on the odds scale with two, the
  # strategy shifting gamma0. PExEasy has the coefficients and the knots as
  # parameters, heemod the same numbers in define_surv_spline(), and hesim
  # takes the fits themselves. The curves do not cross. Costs are per year in
  # hesim and per month in the other two.
  sp_data <- hesim::psm4_exdata$survival
  sp_data$new1 <- as.numeric(sp_data$strategy_id == 2)
  sp_data$new2 <- as.numeric(sp_data$strategy_id == 3)
  sp_pfs <- survival::Surv(sp_data$endpoint1_time, sp_data$endpoint1_status)
  sp_os <- survival::Surv(sp_data$endpoint3_time, sp_data$endpoint3_status)
  fit_pfs <- flexsurv::flexsurvspline(sp_pfs ~ new1 + new2, data = sp_data, k = 1)
  fit_os <- flexsurv::flexsurvspline(sp_os ~ new1 + new2, data = sp_data, k = 2,
                                     scale = "odds")
  b_pfs <- coef(fit_pfs)
  b_os <- coef(fit_os)
  sp_strategies <- c("SOC", "New 1", "New 2")
  sp_drug <- c(2000, 12000, 15000)
  # The formula of a curve: coefficients named prefix_gamma0, ..., with the
  # strategy's shift of gamma0, and knots prefix_k0, ...
  spline_formula <- function(fn, prefix, n, shift) {
    g <- paste0(prefix, "_gamma", seq_len(n) - 1L)
    if (!is.na(shift)) g[1L] <- paste0(g[1L], " + ", prefix, "_", shift)
    k <- paste0(prefix, "_k", seq_len(n) - 1L)
    sprintf("%s(time, c(%s), c(%s))", fn, paste(g, collapse = ", "), paste(k, collapse = ", "))
  }
  shifts <- c(NA, "new1", "new2")
  sp_model <- pex_model(
    name = "Spline curves", type = "psm",
    settings = pex_settings(cycle_length = 1 / 12, n_cycles = 240, comparator = "SOC"),
    states = data.frame(name = c("Progression-free", "Progressed", "Death"),
                        dead = c(FALSE, FALSE, TRUE)),
    strategies = sp_strategies, cost_categories = c("drug", "care"),
    parameters = data.frame(
      name = c(paste0("pfs_", names(b_pfs)), paste0("os_", names(b_os)),
               paste0("pfs_k", 0:2), paste0("os_k", 0:3)),
      value = unname(c(b_pfs, b_os, fit_pfs$knots, fit_os$knots)),
      dist = rep(c("normal", "fixed"), c(length(b_pfs) + length(b_os), 7))),
    curves = data.frame(
      strategy = rep(sp_strategies, each = 2),
      state = rep(c("Progression-free", "Progressed"), 3),
      expression = c(rbind(vapply(shifts, \(x) spline_formula("surv_spline", "pfs", 3, x), ""),
                           vapply(shifts, \(x) spline_formula("surv_spline_odds", "os", 4, x),
                                  "")))),
    state_values = data.frame(
      strategy = c(sp_strategies, NA, NA, NA, NA),
      state = c(rep("Progression-free", 4), "Progressed", "Progression-free", "Progressed"),
      value = c("drug", "drug", "drug", "care", "care", "utility", "utility"),
      expression = c(paste(sp_drug, "/ 12"), "1500 / 12", "4000 / 12", "0.8", "0.65")))
  sp_model <- pex_set_covariance(sp_model, vcov(fit_pfs), paste0("pfs_", names(b_pfs)))
  sp_model <- pex_set_covariance(sp_model, vcov(fit_os), paste0("os_", names(b_os)))
  sp_start <- sp_model
  sp_start$settings$correction <- "start"
  sp_ours <- pex_run(sp_model)$summary
  sp_ours_start <- pex_run(sp_start)$summary
  sp_label <- "Spline curves fitted to hesim's psm4_exdata, partitioned survival"

  # heemod, with the same conventions as for the "cancer_psm" example above.
  sp_heemod <- local({
    strategy <- function(j) {
      gamma_of <- function(b, n) {
        g <- unname(b[seq_len(n)])
        g[1L] <- g[1L] + if (j > 1L) unname(b[[c("new1", "new2")[j - 1L]]]) else 0
        g
      }
      define_strategy(
        transition = define_part_surv(
          pfs = define_surv_spline(scale = "hazard", gamma = gamma_of(b_pfs, 3),
                                   knots = fit_pfs$knots),
          os = define_surv_spline(scale = "odds", gamma = gamma_of(b_os, 4),
                                  knots = fit_os$knots),
          state_names = c(progression_free = "PF", progression = "PD", death = "Death"),
          cycle_length = 1 / 12),
        PF = define_state(cost = discount(drug_pf / 12 + c_pf / 12, 0.035, period = 12,
                                          linear = TRUE),
                          qaly = discount(u_pf / 12, 0.035, period = 12, linear = TRUE)),
        PD = define_state(cost = discount(c_pd / 12, 0.035, period = 12, linear = TRUE),
                          qaly = discount(u_pd / 12, 0.035, period = 12, linear = TRUE)),
        Death = define_state(cost = 0, qaly = 0))
    }
    params <- define_parameters(
      drug_pf = dispatch_strategy(soc = 2000, new1 = 12000, new2 = 15000),
      c_pf = 1500, c_pd = 4000, u_pf = 0.8, u_pd = 0.65)
    suppressMessages(run_model(soc = strategy(1L), new1 = strategy(2L), new2 = strategy(3L),
                               parameters = params, cycles = 240, cost = cost, effect = qaly,
                               method = "life-table", init = c(1, 0, 0)))
  })

  # hesim: deterministic with the fits' estimates, then the PSA with its own
  # draws from the fits' multivariate normal distributions.
  sp_hesim_data <- hesim_data(
    strategies = data.table::data.table(strategy_id = 1:3, strategy_name = sp_strategies),
    patients = data.table::data.table(patient_id = 1),
    states = data.table::data.table(state_id = 1:2,
                                    state_name = c("Progression-free", "Progressed")))
  sp_input <- expand(sp_hesim_data, by = c("strategies", "patients"))
  sp_input$new1 <- as.numeric(sp_input$strategy_id == 2)
  sp_input$new2 <- as.numeric(sp_input$strategy_id == 3)
  sp_psm <- function(n, uncertainty) {
    fixed <- function(tbl) {
      create_StateVals(stateval_tbl(tbl, dist = "fixed"), n = n, hesim_data = sp_hesim_data)
    }
    m <- Psm$new(
      survival_models = create_PsmCurves(flexsurvreg_list(pfs = fit_pfs, os = fit_os),
                                         input_data = sp_input, n = n,
                                         uncertainty = uncertainty),
      utility_model = fixed(data.table::data.table(state_id = 1:2, est = c(0.8, 0.65))),
      cost_models = list(
        drug = fixed(data.table::data.table(strategy_id = rep(1:3, each = 2),
                                            state_id = rep(1:2, 3),
                                            est = c(rbind(sp_drug, 0)))),
        care = fixed(data.table::data.table(state_id = 1:2, est = c(1500, 4000)))))
    m$sim_survival(t = seq(0, 20, by = 1 / 12))
    m$sim_stateprobs()
    m
  }
  # Totals by sample (rows) and strategy (columns).
  sp_totals <- function(m, dr, method) {
    m$sim_qalys(dr = dr, integrate_method = method)
    m$sim_costs(dr = dr, integrate_method = method)
    total <- function(x, value) {
      s <- stats::aggregate(x[[value]], list(sample = x$sample, strategy = x$strategy_id), sum)
      matrix(s$x[order(s$strategy, s$sample)], ncol = 3)
    }
    list(cost = total(m$costs_, "costs"), qaly = total(m$qalys_, "qalys"))
  }
  sp_det <- sp_psm(1, "none")
  sp_trapz <- sp_totals(sp_det, 0, "trapz")
  sp_left <- sp_totals(sp_det, log(1.035), "riemann_left")
  sp_n <- 2000
  set.seed(12345)
  sp_ref <- sp_totals(sp_psm(sp_n, "normal"), log(1.035), "riemann_left")
  sp_psa <- pex_run_psa(sp_start, n_sim = sp_n, seed = 12345)
  # Means and SDs with their standard errors, as for the hip replacement PSA.
  sp_stats <- function(cost, qaly) {
    mean_se <- function(x) c(mean(x), stats::sd(x) / sqrt(length(x)))
    sd_se <- function(x) {
      s <- stats::sd(x)
      c(s, sqrt((mean((x - mean(x))^4) - s^4) / length(x)) / (2 * s))
    }
    rbind(t(apply(cost, 2, mean_se)), t(apply(qaly, 2, mean_se)),
          sd_se(cost[, 2] - cost[, 1]), sd_se(cost[, 3] - cost[, 1]),
          sd_se(qaly[, 2] - qaly[, 1]), sd_se(qaly[, 3] - qaly[, 1]))
  }
  a <- sp_stats(unname(sp_psa$cost), unname(sp_psa$qaly))
  b <- sp_stats(sp_ref$cost, sp_ref$qaly)
  checks$spline_psm <- rbind(
    compare("heemod", heemod_source, sp_label, "cost", sp_ours$strategy, sp_ours$cost,
            per_person(sp_heemod, ".cost"), exact(sp_ours$cost)),
    compare("heemod", heemod_source, sp_label, "QALYs", sp_ours$strategy, sp_ours$qaly,
            per_person(sp_heemod, ".effect"), exact(sp_ours$qaly)),
    compare("hesim", version_of("hesim"), sp_label, "cost without discounting",
            sp_ours$strategy, sp_ours$cost_undisc, sp_trapz$cost[1, ],
            exact(sp_ours$cost_undisc)),
    compare("hesim", version_of("hesim"), sp_label, "QALYs without discounting",
            sp_ours$strategy, sp_ours$qaly_undisc, sp_trapz$qaly[1, ],
            exact(sp_ours$qaly_undisc)),
    compare("hesim", version_of("hesim"), paste0(sp_label, ", counted at the start of each cycle"),
            "cost", sp_ours_start$strategy, sp_ours_start$cost, sp_left$cost[1, ],
            exact(sp_ours_start$cost)),
    compare("hesim", version_of("hesim"), paste0(sp_label, ", counted at the start of each cycle"),
            "QALYs", sp_ours_start$strategy, sp_ours_start$qaly, sp_left$qaly[1, ],
            exact(sp_ours_start$qaly)),
    compare("hesim PSA", version_of("hesim"),
            paste0("Spline curves fitted to hesim's psm4_exdata, PSA with the fits' ",
                   "covariance matrices (2,000 samples each)"),
            c(rep("mean cost", 3), rep("mean QALYs", 3), rep("SD of the incremental cost", 2),
              rep("SD of the incremental QALYs", 2)),
            c(sp_strategies, sp_strategies, "New 1", "New 2", "New 1", "New 2"),
            a[, 1], b[, 1], n_se * sqrt(a[, 2]^2 + b[, 2]^2))
  )
}

# flexsurv: curves from fitted models --------------------------------------------------

if (has("flexsurv", "survival")) {
  # Curves fitted with flexsurv to its bc data (recurrence-free survival of 686
  # women with breast cancer) with the prognostic group (Good, Medium, Poor) as
  # a covariate: the eight distributions of flexsurvreg() and flexsurvspline()
  # on its three scales. pex_survival_fit() writes each group's curve,
  # pex_add_survival_fit() adds the parameters to a partitioned survival model
  # with a strategy per group, and the model's survival at the ends of years
  # 1, 2, 5 and 10 is compared with flexsurv's summary().
  fs_groups <- c("Good", "Medium", "Poor")
  fs_times <- c(1, 2, 5, 10)
  fs_fit <- function(dist, ...) {
    f <- survival::Surv(recyrs, censrec) ~ group
    if (dist == "spline") {
      flexsurv::flexsurvspline(f, data = flexsurv::bc, ...)
    } else {
      flexsurv::flexsurvreg(f, data = flexsurv::bc, dist = dist, ...)
    }
  }
  fs_fits <- list(
    "exponential" = fs_fit("exp"), "Weibull" = fs_fit("weibull"),
    "Weibull (proportional hazards)" = fs_fit("weibullPH"), "Gompertz" = fs_fit("gompertz"),
    "log-logistic" = fs_fit("llogis"), "lognormal" = fs_fit("lnorm"), "gamma" = fs_fit("gamma"),
    "generalized gamma" = fs_fit("gengamma"),
    "spline, hazard scale, 1 internal knot" = fs_fit("spline", k = 1),
    "spline, odds scale, 2 internal knots" = fs_fit("spline", k = 2, scale = "odds"),
    "spline, normal scale, 1 internal knot" = fs_fit("spline", k = 1, scale = "normal"))
  # A partitioned survival model with a strategy per curve of x.
  fs_model <- function(x) {
    m <- pex_model(
      name = "Fitted curves", type = "psm",
      settings = pex_settings(cycle_length = 1, n_cycles = max(fs_times)),
      states = data.frame(name = c("Alive", "Dead"), dead = c(FALSE, TRUE)),
      strategies = x$formulas$group,
      curves = data.frame(strategy = x$formulas$group, state = "Alive",
                          expression = x$formulas$survival),
      state_values = data.frame(state = "Alive", value = "utility", expression = "1"))
    pex_add_survival_fit(m, x)
  }
  fs_label <- "Curves fitted to flexsurv's bc data by prognostic group"
  fs_rows <- lapply(names(fs_fits), function(curve) {
    fit <- fs_fits[[curve]]
    curves <- .pex_survival_curves(pex_run(fs_model(pex_survival_fit(fit, "rfs"))), "check")
    ours <- unlist(lapply(curves, \(cv) cv[match(fs_times, cv$time), "Alive (overall survival)"]))
    reference <- summary(fit, newdata = data.frame(group = fs_groups), t = fs_times,
                         type = "survival", ci = FALSE, tidy = TRUE)$est
    compare("flexsurv", version_of("flexsurv"), fs_label,
            rep(paste0(curve, ": survival at ", fs_times, ifelse(fs_times == 1, " year", " years")),
                length(fs_groups)),
            rep(fs_groups, each = length(fs_times)), ours, reference, exact(reference))
  })

  # The PSA: 10,000 draws of a fit's parameters by pex_sample_parameters() and
  # by flexsurv's normboot.flexsurvreg(), each from the multivariate normal
  # distribution of the estimates on the scale flexsurv estimated them on. The
  # mean and SD of each group's survival at 1, 3 and 5 years agree within three
  # standard errors of the difference.
  fs_psa_times <- c(1, 3, 5)
  fs_n <- 10000
  mean_se <- function(x) c(mean(x), stats::sd(x) / sqrt(length(x)))
  sd_se <- function(x) {
    s <- stats::sd(x)
    c(s, sqrt((mean((x - mean(x))^4) - s^4) / length(x)) / (2 * s))
  }
  # A formula at `time` for each row of sampled parameter values, evaluated as
  # the engine evaluates formulas.
  formula_values <- function(formula, values, time) {
    env <- new.env(parent = .pex_sandbox())
    for (nm in colnames(values)) assign(nm, values[, nm], envir = env)
    env$time <- time
    .pex_eval(.pex_parse(formula, "check"), env, nrow(values), "check")
  }
  fs_psa_fits <- list(
    "Weibull with the group on the shape too" = fs_fit("weibull", anc = list(shape = ~ group)),
    "generalized gamma" = fs_fits[["generalized gamma"]])
  fs_psa_rows <- lapply(names(fs_psa_fits), function(curve) {
    fit <- fs_psa_fits[[curve]]
    x <- pex_survival_fit(fit, "rfs")
    draws <- pex_sample_parameters(fs_model(x), n_sim = fs_n, seed = 1)
    set.seed(1)
    boot <- flexsurv::normboot.flexsurvreg(fit, B = fs_n, newdata = data.frame(group = fs_groups))
    rows <- lapply(seq_along(fs_groups), function(g) {
      do.call(rbind, lapply(fs_psa_times, function(t) {
        a <- formula_values(x$formulas$survival[g], draws, t)
        b <- do.call(fit$dfns$p, c(list(q = t, lower.tail = FALSE),
                                   as.list(as.data.frame(boot[[g]]))))
        sa <- rbind(mean_se(a), sd_se(a))
        sb <- rbind(mean_se(b), sd_se(b))
        compare("flexsurv PSA", version_of("flexsurv"),
                paste0(fs_label, ", PSA (", format(fs_n, big.mark = ","), " samples each)"),
                paste0(curve, ": ", c("mean", "SD"), " of the survival at ", t,
                       if (t == 1) " year" else " years"),
                fs_groups[g], sa[, 1], sb[, 1], n_se * sqrt(sa[, 2]^2 + sb[, 2]^2))
      }))
    })
    do.call(rbind, rows)
  })
  checks$flexsurv <- do.call(rbind, c(fs_rows, fs_psa_rows))
}

# flexsurvcure: cure models ------------------------------------------------------------

if (has("flexsurvcure", "flexsurv", "survival")) {
  # Cure models fitted with flexsurvcure (Amdahl 2025) to flexsurv's bc data,
  # with the cure fraction depending on the prognostic group: mixture and
  # non-mixture models, flexsurvcure's four links and eight distributions, one
  # with the group on the lognormal's sdlog too and one without covariates. As
  # for flexsurv's curves above, each group's curve runs in a partitioned
  # survival model with a strategy per group; its survival at the ends of
  # years 1, 2, 5, 10 and 25, where the cured dominate, is compared with
  # summary(), and its cure fraction with summary(type = "link"), which gives
  # it as a share. mean_se(), sd_se() and formula_values() are those of the
  # flexsurv section, which runs whenever this one does.
  cure_times <- c(1, 2, 5, 10, 25)
  cure_fit <- function(dist, link, mixture, covariates = TRUE, ...) {
    f <- if (covariates) {
      survival::Surv(recyrs, censrec) ~ group
    } else {
      survival::Surv(recyrs, censrec) ~ 1
    }
    # flexsurv's warnings of the optimiser's trial steps (NaNs produced).
    suppressWarnings(flexsurvcure::flexsurvcure(f, data = flexsurv::bc, dist = dist, link = link,
                                                mixture = mixture, ...))
  }
  cure_fits <- list(
    "mixture, Weibull, logistic link" = cure_fit("weibull", "logistic", TRUE),
    "non-mixture, Weibull, logistic link" = cure_fit("weibull", "logistic", FALSE),
    "mixture, exponential, logistic link" = cure_fit("exp", "logistic", TRUE),
    "mixture, generalized gamma, logistic link" = cure_fit("gengamma", "logistic", TRUE),
    "mixture, lognormal with sdlog by group, log(-log) link" =
      cure_fit("lnorm", "loglog", TRUE, anc = list(sdlog = ~ group)),
    "non-mixture, Weibull (proportional hazards), log(-log) link" =
      cure_fit("weibullPH", "loglog", FALSE),
    "mixture, log-logistic, probit link" = cure_fit("llogis", "probit", TRUE),
    "non-mixture, Gompertz, probit link" = cure_fit("gompertz", "probit", FALSE),
    "mixture, gamma, identity link, without covariates" =
      cure_fit("gamma", "identity", TRUE, covariates = FALSE))
  # A partitioned survival model with a strategy per curve of x (one,
  # "Everyone", for a fit without covariates).
  cure_model <- function(x) {
    groups <- if (is.null(x$formulas$group)) "Everyone" else x$formulas$group
    m <- pex_model(
      name = "Cure models", type = "psm",
      settings = pex_settings(cycle_length = 1, n_cycles = max(cure_times)),
      states = data.frame(name = c("Alive", "Dead"), dead = c(FALSE, TRUE)),
      strategies = groups,
      curves = data.frame(strategy = groups, state = "Alive", expression = x$formulas$survival),
      state_values = data.frame(state = "Alive", value = "utility", expression = "1"))
    pex_add_survival_fit(m, x)
  }
  cure_label <- "Cure models fitted to flexsurv's bc data by prognostic group"
  cure_rows <- lapply(names(cure_fits), function(curve) {
    fit <- cure_fits[[curve]]
    x <- pex_survival_fit(fit, "rfs")
    model <- cure_model(x)
    nd <- if (is.null(x$formulas$group)) NULL else data.frame(group = x$formulas$group)
    curves <- .pex_survival_curves(pex_run(model), "check")
    ours <- unlist(lapply(curves, \(cv) cv[match(cure_times, cv$time), "Alive (overall survival)"]))
    reference <- summary(fit, newdata = nd, t = cure_times, type = "survival", ci = FALSE,
                         tidy = TRUE)$est
    values <- matrix(model$parameters$value, nrow = 1, dimnames = list(NULL, model$parameters$name))
    cure_ours <- vapply(x$formulas$cure_fraction, \(f) formula_values(f, values, 0), numeric(1))
    cure_reference <- summary(fit, newdata = nd, type = "link", ci = FALSE, tidy = TRUE)$est
    groups <- model$strategies$name
    rbind(
      compare("flexsurvcure", version_of("flexsurvcure"), cure_label,
              rep(paste0(curve, ": survival at ", cure_times,
                         ifelse(cure_times == 1, " year", " years")), length(groups)),
              rep(groups, each = length(cure_times)), ours, reference, exact(reference)),
      compare("flexsurvcure", version_of("flexsurvcure"), cure_label,
              paste0(curve, ": cure fraction"), groups, unname(cure_ours), cure_reference,
              exact(cure_reference)))
  })

  # The PSA: 10,000 draws of a fit's parameters by pex_sample_parameters() and
  # by flexsurv's normboot.flexsurvreg(), as for flexsurv's curves above; the
  # mean and SD of each group's survival at 1, 3 and 5 years and of its cure
  # fraction agree within n_se standard errors of the difference.
  cure_psa_fits <- cure_fits[c("mixture, Weibull, logistic link",
                               "mixture, lognormal with sdlog by group, log(-log) link")]
  cure_psa_rows <- lapply(names(cure_psa_fits), function(curve) {
    fit <- cure_psa_fits[[curve]]
    x <- pex_survival_fit(fit, "rfs")
    draws <- pex_sample_parameters(cure_model(x), n_sim = fs_n, seed = 1)
    set.seed(1)
    boot <- flexsurv::normboot.flexsurvreg(fit, B = fs_n, newdata = data.frame(group = fs_groups))
    rows <- lapply(seq_along(fs_groups), function(g) {
      pars <- as.list(as.data.frame(boot[[g]]))
      a <- c(lapply(fs_psa_times, \(t) formula_values(x$formulas$survival[g], draws, t)),
             list(formula_values(x$formulas$cure_fraction[g], draws, 0)))
      b <- c(lapply(fs_psa_times,
                    \(t) do.call(fit$dfns$p, c(list(q = t, lower.tail = FALSE), pars))),
             list(pars$theta))
      what <- c(paste0("the survival at ", fs_psa_times,
                       ifelse(fs_psa_times == 1, " year", " years")),
                "the cure fraction")
      do.call(rbind, lapply(seq_along(a), function(k) {
        sa <- rbind(mean_se(a[[k]]), sd_se(a[[k]]))
        sb <- rbind(mean_se(b[[k]]), sd_se(b[[k]]))
        compare("flexsurvcure PSA", version_of("flexsurvcure"),
                paste0(cure_label, ", PSA (", format(fs_n, big.mark = ","), " samples each)"),
                paste0(curve, ": ", c("mean", "SD"), " of ", what[k]), fs_groups[g],
                sa[, 1], sb[, 1], n_se * sqrt(sa[, 2]^2 + sb[, 2]^2))
      }))
    })
    do.call(rbind, rows)
  })
  checks$flexsurvcure <- do.call(rbind, c(cure_rows, cure_psa_rows))
}

# flexsurv and flexsurvcure: curves from published parameters --------------------------

if (has("flexsurv", "survival")) {
  # Curves made by pex_survival_curve() (D121) from the parameters of curves
  # fitted with flexsurv to its bc data in months, without covariates, as a
  # publication gives them: each parameter on its own scale (the fit's res),
  # the covariance matrix of the estimates on flexsurv's scale (vcov()) and a
  # spline's knots. The eight distributions of flexsurvreg(), the three scales
  # of flexsurvspline() and, with flexsurvcure, mixture and non-mixture cure
  # models. Each curve's survival at the ends of years 1, 2, 5 and 10 (and 25
  # for the cure models, where the cured dominate), in a partitioned survival
  # model in years, is compared with summary() at those times in months; each
  # parameter's estimate on flexsurv's scale (the log of a lognormal
  # parameter's value, a cure fraction on its link's scale), standard error
  # and correlations with those of the fit; and a cure model's cure fraction
  # with summary(type = "link").
  pub_formula <- survival::Surv(recyrs * 12, censrec) ~ 1
  pub_reg <- function(dist) flexsurv::flexsurvreg(pub_formula, data = flexsurv::bc, dist = dist)
  pub_spline <- function(...) flexsurv::flexsurvspline(pub_formula, data = flexsurv::bc, ...)
  pub_fits <- list(
    list(curve = "exponential", fit = pub_reg("exp"), distribution = "exp"),
    list(curve = "Weibull", fit = pub_reg("weibull"), distribution = "weibull"),
    list(curve = "Weibull (proportional hazards)", fit = pub_reg("weibullPH"),
         distribution = "weibullPH"),
    list(curve = "Gompertz", fit = pub_reg("gompertz"), distribution = "gompertz"),
    list(curve = "log-logistic", fit = pub_reg("llogis"), distribution = "llogis"),
    list(curve = "lognormal", fit = pub_reg("lnorm"), distribution = "lnorm"),
    list(curve = "gamma", fit = pub_reg("gamma"), distribution = "gamma"),
    list(curve = "generalized gamma", fit = pub_reg("gengamma"), distribution = "gengamma"),
    list(curve = "spline, hazard scale, 1 internal knot", fit = pub_spline(k = 1),
         distribution = "spline"),
    list(curve = "spline, odds scale, 2 internal knots", fit = pub_spline(k = 2, scale = "odds"),
         distribution = "spline_odds"),
    list(curve = "spline, normal scale, 1 internal knot",
         fit = pub_spline(k = 1, scale = "normal"), distribution = "spline_normal"))
  if (has("flexsurvcure")) {
    pub_cure <- function(dist, link, mixture) {
      # flexsurv's warnings of the optimiser's trial steps (NaNs produced).
      suppressWarnings(flexsurvcure::flexsurvcure(pub_formula, data = flexsurv::bc, dist = dist,
                                                  link = link, mixture = mixture))
    }
    pub_fits <- c(pub_fits, list(
      list(curve = "mixture cure, Weibull, logistic link",
           fit = pub_cure("weibull", "logistic", TRUE), distribution = "weibull",
           cure = "mixture", link = "logistic"),
      list(curve = "non-mixture cure, lognormal, log(-log) link",
           fit = pub_cure("lnorm", "loglog", FALSE), distribution = "lnorm",
           cure = "non_mixture", link = "loglog"),
      list(curve = "mixture cure, gamma, identity link",
           fit = pub_cure("gamma", "identity", TRUE), distribution = "gamma", cure = "mixture",
           link = "identity")))
  }
  pub_label <- "Curves from the parameters of fits to flexsurv's bc data, in months"
  pub_rows <- lapply(pub_fits, function(spec) {
    fit <- spec$fit
    pars <- fit$dlist$pars
    cure <- if (is.null(spec$cure)) "none" else spec$cure
    args <- c(list("pub", spec$distribution), as.list(stats::setNames(fit$res[pars, "est"], pars)),
              list(cure = cure, link = if (is.null(spec$link)) "logistic" else spec$link,
                   unit = "months", cov = stats::vcov(fit)))
    if (!is.null(fit$knots)) args$knots <- unname(fit$knots)
    x <- do.call(pex_survival_curve, args)
    years <- if (cure == "none") c(1, 2, 5, 10) else c(1, 2, 5, 10, 25)
    model <- pex_add_survival_fit(pex_model(
      name = "Curve from published parameters", type = "psm",
      settings = pex_settings(cycle_length = 1, n_cycles = max(years)),
      states = data.frame(name = c("Alive", "Dead"), dead = c(FALSE, TRUE)),
      strategies = "Everyone",
      curves = data.frame(strategy = "Everyone", state = "Alive", expression = x$formulas$survival),
      state_values = data.frame(state = "Alive", value = "utility", expression = "1")), x)
    cv <- .pex_survival_curves(pex_run(model), "check")[[1L]]
    ours <- cv[match(years, cv$time), "Alive (overall survival)"]
    reference <- summary(fit, t = 12 * years, type = "survival", ci = FALSE, tidy = TRUE)$est
    p <- x$parameters
    # flexsurv names the rows and columns of vcov() after the parameters,
    # except for a single parameter.
    v <- stats::vcov(fit)
    if (!is.null(rownames(v))) v <- v[pars, pars, drop = FALSE]
    se_ref <- sqrt(diag(v))
    r <- stats::cov2cor(v)
    pairs <- which(upper.tri(r), arr.ind = TRUE)
    pairs <- pairs[order(pairs[, 1L], pairs[, 2L]), , drop = FALSE]
    key <- paste(x$correlations$parameter_1, x$correlations$parameter_2)
    rho <- x$correlations$correlation[match(paste(p$name[pairs[, 1L]], p$name[pairs[, 2L]]), key)]
    rho[is.na(rho)] <- 0
    what <- paste0(spec$curve, ": ", pars)
    on_scale <- p$value
    on_scale[p$dist == "lognormal"] <- log(p$value[p$dist == "lognormal"])
    source <- version_of(if (cure == "none") "flexsurv" else "flexsurvcure")
    rows <- rbind(
      compare("flexsurv published", source, pub_label,
              paste0(spec$curve, ": survival at ", years, ifelse(years == 1, " year", " years")),
              "", ours, reference, exact(reference)),
      compare("flexsurv published", source, pub_label,
              paste(what, "estimate on flexsurv's scale"), "", on_scale,
              unname(fit$res.t[pars, "est"]), exact(fit$res.t[pars, "est"])),
      compare("flexsurv published", source, pub_label,
              paste(what, "standard error"), "", p$se, unname(se_ref), exact(se_ref)),
      if (nrow(pairs) > 0L) {
        compare("flexsurv published", source, pub_label,
                paste0(spec$curve, ": correlation of ", pars[pairs[, 1L]], " and ",
                       pars[pairs[, 2L]]), "", rho, r[pairs], exact(r[pairs]))
      })
    if (cure != "none") {
      values <- matrix(p$value, nrow = 1, dimnames = list(NULL, p$name))
      cure_ref <- summary(fit, type = "link", ci = FALSE, tidy = TRUE)$est
      rows <- rbind(rows, compare("flexsurv published", source, pub_label,
                                  paste0(spec$curve, ": cure fraction"), "",
                                  formula_values(x$formulas$cure_fraction, values, 0), cure_ref,
                                  exact(cure_ref)))
    }
    rows
  })
  checks$published_curves <- do.call(rbind, pub_rows)
}

# flexsurv: curves fitted to data ------------------------------------------------------

if (has("flexsurv", "survival")) {
  # pex_fit_survival() fits seven distributions by maximum likelihood in base R
  # (D75). Its estimates (on the scale they are estimated on), standard errors
  # and log-likelihoods are compared with flexsurv's flexsurvreg() run with a
  # tight tolerance (reltol 1e-15: at its default, flexsurv stops the Gompertz
  # and generalised gamma up to 4e-4 from the maximum), on bc by prognostic
  # group and on survival's veteran data as one curve, in days. Its
  # Kaplan-Meier curve is compared with survival's survfit().
  mle_dists <- c(exponential = "exp", weibull = "weibull", gompertz = "gompertz",
                 loglogistic = "llogis", lognormal = "lnorm", gamma = "gamma",
                 gengamma = "gengamma")
  mle_sets <- list(
    list(label = "Curves fitted by PExEasy to flexsurv's bc data by prognostic group",
         data = flexsurv::bc, time = "recyrs", event = "censrec", group = "group",
         unit = "years", formula = survival::Surv(recyrs, censrec) ~ group),
    list(label = "Curves fitted by PExEasy to survival's veteran data, in days",
         data = survival::veteran, time = "time", event = "status", group = NULL,
         unit = "days", formula = survival::Surv(time, status) ~ 1))
  mle_rows <- lapply(mle_sets, function(set) {
    fits <- pex_fit_survival(set$data, set$time, set$event, "s", group = set$group,
                             unit = set$unit)
    do.call(rbind, lapply(names(mle_dists), function(dist) {
      ref <- flexsurv::flexsurvreg(set$formula, data = set$data, dist = mle_dists[[dist]],
                                   control = list(reltol = 1e-15, maxit = 10000))
      x <- fits[[dist]]
      p <- x$parameters
      what <- paste0(x$curve$label, ": ", sub("^s_", "", p$name))
      se_ref <- unname(sqrt(diag(ref$cov)))
      rbind(
        compare("flexsurv fit", version_of("flexsurv"), set$label, paste(what, "estimate"), "",
                ifelse(p$dist == "lognormal", log(p$value), p$value),
                unname(ref$res.t[, "est"]), 1e-5),
        compare("flexsurv fit", version_of("flexsurv"), set$label,
                paste(what, "standard error"), "", p$se, se_ref, 1e-4 * se_ref),
        compare("flexsurv fit", version_of("flexsurv"), set$label,
                paste0(x$curve$label, ": log-likelihood"), "", x$statistics$log_likelihood,
                ref$loglik, 1e-6))
    }))
  })
  vet <- survival::veteran
  km <- .pex_kaplan_meier(vet$time, vet$status)
  sf <- survival::survfit(survival::Surv(time, status) ~ 1, data = vet)
  at <- sf$n.event > 0
  km_rows <- compare("survfit", version_of("survival"),
                     "Kaplan-Meier curve of survival's veteran data",
                     paste0("Survival at ", km$time, " days"), "", km$survival, sf$surv[at],
                     exact(sf$surv[at]))

  # The hazard plot (D78): each curve's hazard at five times, for each group,
  # against flexsurv's hazard functions at the same parameters (a group's
  # location parameter worked out by hand from its coefficient), and the
  # data's hazard (events and time at risk in each interval) against
  # survival's pyears() over the same intervals.
  fs_hazards <- list(
    exponential = list(h = flexsurv::hexp, pars = "rate", location = "rate"),
    weibull = list(h = flexsurv::hweibull, pars = c("shape", "scale"), location = "scale"),
    gompertz = list(h = flexsurv::hgompertz, pars = c("shape", "rate"), location = "rate"),
    loglogistic = list(h = flexsurv::hllogis, pars = c("shape", "scale"), location = "scale"),
    lognormal = list(h = flexsurv::hlnorm, pars = c("meanlog", "sdlog"), location = "meanlog"),
    gamma = list(h = flexsurv::hgamma, pars = c("shape", "rate"), location = "rate"),
    gengamma = list(h = flexsurv::hgengamma, pars = c("mu", "sigma", "Q"), location = "mu"))
  hazard_times <- list(years = c(0.5, 1, 2, 5, 10), days = c(30, 90, 180, 365, 730))
  hazard_rows <- lapply(mle_sets, function(set) {
    fits <- pex_fit_survival(set$data, set$time, set$event, "s", group = set$group,
                             unit = set$unit)
    levels <- attr(fits, "data")$levels
    t <- hazard_times[[set$unit]]
    label <- sub("Curves fitted by PExEasy", "Hazards of the curves fitted", set$label)
    do.call(rbind, lapply(names(fs_hazards), function(dist) {
      x <- fits[[dist]]
      v <- stats::setNames(x$parameters$value, sub("^s_", "", x$parameters$name))
      do.call(rbind, lapply(seq_len(max(1L, length(levels))), function(g) {
        q <- v[fs_hazards[[dist]]$pars]
        if (g > 1L) {
          loc <- fs_hazards[[dist]]$location
          effect <- v[[paste0(set$group, levels[g])]]
          q[[loc]] <- if (loc %in% c("meanlog", "mu")) q[[loc]] + effect else q[[loc]] * exp(effect)
        }
        reference <- do.call(fs_hazards[[dist]]$h, c(list(t), unname(as.list(q))))
        compare("flexsurv hazard", version_of("flexsurv"), label,
                paste0(x$curve$label, " hazard at ", t, " ", set$unit,
                       if (length(levels) > 0L) paste0(", ", levels[g])), "",
                .pex_fit_hazard_values(x, g, t / .pex_unit_per_year[[set$unit]]), reference,
                exact(reference))
      }))
    }))
  })
  pyears_rows <- lapply(mle_sets, function(set) {
    d <- set$data
    groups <- if (is.null(set$group)) list(seq_len(nrow(d))) else
      split(seq_len(nrow(d)), d[[set$group]])
    label <- sub("Curves fitted by PExEasy to", "The data's hazard in the hazard plot of",
                 set$label)
    do.call(rbind, lapply(seq_along(groups), function(g) {
      dd <- data.frame(tt = d[[set$time]][groups[[g]]], ee = d[[set$event]][groups[[g]]])
      h <- .pex_data_hazard(dd$tt, dd$ee)
      breaks <- c(0, h$end)
      py <- survival::pyears(survival::Surv(tt, ee) ~ survival::tcut(rep(0, nrow(dd)), breaks),
                             data = dd, scale = 1)
      what <- paste0(if (!is.null(names(groups))) paste0(names(groups)[g], ", "), "interval ",
                     seq_len(nrow(h)))
      rbind(compare("pyears", version_of("survival"), label, paste0(what, ": events"), "",
                    h$events, as.vector(py$event), exact(as.vector(py$event))),
            compare("pyears", version_of("survival"), label, paste0(what, ": time at risk"), "",
                    h$time_at_risk, as.vector(py$pyears), exact(as.vector(py$pyears))))
    }))
  })
  checks$fitted <- do.call(rbind, c(mle_rows, list(km_rows), hazard_rows, pyears_rows))
}

# flexsurvcure: cure curves fitted to data ---------------------------------------------

if (has("flexsurvcure", "flexsurv", "survival", "numDeriv")) {
  # pex_fit_survival(cure = ) fits mixture and non-mixture cure models with a
  # logistic link by maximum likelihood in base R (D111). Its estimates (on the
  # scale they are estimated on), standard errors and log-likelihoods are
  # compared with flexsurvcure's at a tight tolerance (reltol 1e-14), fitted
  # from flexsurvcure's own start and from PExEasy's estimates, the fit with
  # the higher log-likelihood the reference: on bc by prognostic group,
  # survival's colon data (deaths, in years) by treatment, 400 people
  # simulated in days with 30% cured, and veteran as one curve, in days. A
  # group changes the cure fraction and, through anc, the location parameter.
  # flexsurvcure's own standard errors come from optim's Hessian by finite
  # differences with steps of 0.001, too coarse where a parameter is about that
  # size, such as a Gompertz shape per day; the reference standard errors are
  # those of the Hessian of flexsurvcure's log-likelihood (its own density and
  # survival functions) by numDeriv's Richardson extrapolation, at
  # flexsurvcure's estimates. Where PExEasy stops a fit because the likelihood
  # keeps rising as a cure fraction falls towards 0, flexsurvcure's fit from
  # its own start (at its default tolerance where reltol 1e-14 stops with an
  # error) is compared with that limit: its smallest cure fraction is within
  # 0.001 of 0. A flexsurvcure fit that stops with an error even so is left
  # out.
  cure_location <- c(exponential = "rate", weibull = "scale", gompertz = "rate",
                     loglogistic = "scale", lognormal = "meanlog", gamma = "rate",
                     gengamma = "mu")
  # flexsurvcure's log-likelihood at b, its estimation scale, from its density
  # and survival functions and the fit's model matrices.
  flexsurvcure_loglik <- function(fit, b, time, event) {
    dl <- fit$dlist
    k <- length(dl$pars)
    pars <- lapply(seq_len(k), function(j) {
      covs <- fit$mx[[dl$pars[j]]]
      lp <- b[j]
      if (length(covs) > 0L) {
        lp <- lp + drop(fit$data$mml[[dl$pars[j]]][, -1L, drop = FALSE] %*% b[k + covs])
      }
      dl$inv.transforms[[j]](lp)
    })
    names(pars) <- dl$pars
    rows <- function(keep) lapply(pars, \(v) if (length(v) > 1L) v[keep] else v)
    e <- event == 1
    sum(do.call(fit$dfns$d, c(list(time[e], log = TRUE), rows(e)))) +
      sum(do.call(fit$dfns$p, c(list(time[!e], lower.tail = FALSE, log.p = TRUE), rows(!e))))
  }
  colon_deaths <- subset(survival::colon, etype == 2)
  colon_deaths$years <- colon_deaths$time / 365.25
  set.seed(11)
  is_cured <- stats::runif(400) < 0.3
  cure_t <- ifelse(is_cured, Inf, stats::rweibull(400, 1.3, 500))
  cure_c <- stats::runif(400, 0, 3000)
  cure_sim <- data.frame(days = pmin(cure_t, cure_c), ev = as.numeric(cure_t <= cure_c))
  cure_sets <- list(
    list(label = "Cure curves fitted by PExEasy to flexsurv's bc data by prognostic group",
         data = flexsurv::bc, time = "recyrs", event = "censrec", group = "group",
         unit = "years"),
    list(label = paste("Cure curves fitted by PExEasy to survival's colon data (deaths)",
                       "by treatment, in years"),
         data = colon_deaths, time = "years", event = "status", group = "rx", unit = "years"),
    list(label = "Cure curves fitted by PExEasy to 400 simulated people, 30% cured, in days",
         data = cure_sim, time = "days", event = "ev", group = NULL, unit = "days"),
    list(label = "Cure curves fitted by PExEasy to survival's veteran data, in days",
         data = survival::veteran, time = "time", event = "status", group = NULL,
         unit = "days"))
  cure_left_out <- character(0)
  cure_fit_rows <- lapply(cure_sets, function(set) {
    f <- stats::as.formula(paste0("survival::Surv(", set$time, ", ", set$event, ") ~ ",
                                  if (is.null(set$group)) "1" else set$group))
    groups <- if (!is.null(set$group)) levels(factor(set$data[[set$group]]))
    time <- set$data[[set$time]]
    event <- set$data[[set$event]]
    do.call(rbind, lapply(c("mixture", "non_mixture"), function(cure) {
      fits <- pex_fit_survival(set$data, set$time, set$event, "s", group = set$group,
                               unit = set$unit, cure = cure)
      table <- attr(fits, "table")
      do.call(rbind, lapply(names(mle_dists), function(dist) {
        reference_fit <- function(control = list(reltol = 1e-14, maxit = 10000), ...) {
          anc <- if (!is.null(set$group)) stats::setNames(list(f[-2L]), cure_location[[dist]])
          # flexsurv's warnings of the optimiser's trial steps (NaNs produced).
          tryCatch(suppressWarnings(flexsurvcure::flexsurvcure(
            f, data = set$data, dist = mle_dists[[dist]], link = "logistic",
            mixture = cure == "mixture", anc = anc, control = control, ...)),
            error = function(e) NULL)
        }
        row <- table[table$distribution == dist, ]
        own <- reference_fit()
        if (!row$converged) {
          # A fit that does not converge for any other reason disagrees.
          floor_note <- "did not converge: the likelihood keeps rising as the cure fraction"
          if (!startsWith(row$note, floor_note)) {
            return(compare("flexsurvcure stop", version_of("flexsurvcure"), set$label,
                           paste0(row$label, ": converged"), "", 0, 1, 0))
          }
          if (is.null(own)) own <- reference_fit(control = list())
          if (is.null(own)) {
            cure_left_out <<- c(cure_left_out, paste0(set$label, ": ", row$label))
            return(NULL)
          }
          nd <- if (!is.null(groups)) stats::setNames(data.frame(groups), set$group)
          theta <- summary(own, newdata = nd, type = "link", ci = FALSE, tidy = TRUE)$est
          return(compare("flexsurvcure stop", version_of("flexsurvcure"), set$label,
                         paste0(row$label, ": smallest cure fraction"),
                         if (is.null(groups)) "" else groups[which.min(theta)], 0, min(theta),
                         1e-3))
        }
        x <- fits[[dist]]
        p <- x$parameters
        ours <- reference_fit(inits = c(stats::plogis(p$value[1L]), p$value[-1L]))
        candidates <- Filter(Negate(is.null), list(own, ours))
        if (length(candidates) == 0L) {
          cure_left_out <<- c(cure_left_out, paste0(set$label, ": ", row$label))
          return(NULL)
        }
        ref <- candidates[[which.max(vapply(candidates, `[[`, numeric(1), "loglik"))]]
        b <- unname(ref$res.t[, "est"])
        stopifnot(abs(flexsurvcure_loglik(ref, b, time, event) - ref$loglik) < 1e-8)
        # The steps in units of flexsurvcure's own standard errors.
        s <- unname(sqrt(diag(ref$cov)))
        hessian <- numDeriv::hessian(\(u) flexsurvcure_loglik(ref, b + u * s, time, event),
                                     rep(0, length(b)), method.args = list(eps = 0.1, r = 6))
        se_ref <- s * sqrt(diag(solve(-hessian)))
        estimate <- p$value
        estimate[p$dist == "lognormal"] <- log(estimate[p$dist == "lognormal"])
        name <- paste0(row$label, ": ", sub("^s_", "", p$name))
        rbind(
          compare("flexsurvcure fit", version_of("flexsurvcure"), set$label,
                  paste(name, "estimate"), "", estimate, b, 1e-5),
          compare("flexsurvcure fit", version_of("flexsurvcure"), set$label,
                  paste(name, "standard error"), "", p$se, se_ref, 1e-4 * se_ref),
          compare("flexsurvcure fit", version_of("flexsurvcure"), set$label,
                  paste0(row$label, ": log-likelihood"), "", x$statistics$log_likelihood,
                  ref$loglik, 1e-6))
      }))
    }))
  })
  checks$cure_fitted <- do.call(rbind, cure_fit_rows)
  if (length(cure_left_out) > 0L) {
    message("Left out, flexsurvcure stopped with an error: ",
            paste(cure_left_out, collapse = "; "))
  }
}

# flexsurv: spline curves fitted to data -----------------------------------------------

if (has("flexsurv", "survival", "numDeriv")) {
  # pex_fit_survival() fits Royston-Parmar spline curves with 1 to 5 internal
  # knots on the hazard, odds and normal scales in base R (D112). With 1 to 3
  # knots on each scale, its knots, estimates, standard errors and
  # log-likelihoods are compared with flexsurv's flexsurvspline() at a tight
  # tolerance (reltol 1e-14), fitted from its own start and from PExEasy's
  # estimates, the fit with the higher log-likelihood the reference
  # (flexsurvspline stops short of the maximum on the normal scale from its
  # own start): on bc by prognostic group, survival's veteran data as one
  # curve, in days, colon (deaths, in years) by treatment and lung by sex, in
  # days. A group has a coefficient on gamma0. On the hazard and odds scales,
  # the reference standard errors are those of flexsurv's analytic Hessian,
  # inverted as it is: flexsurv's own pass through Matrix's nearPD(), which
  # raises the eigenvalues of the covariance below 1e-6 of the largest, and
  # so moves those of veteran's fit with 3 knots on the hazard scale by 1.1e-5
  # relative. On the normal scale it has no analytic Hessian, and optim's by
  # finite differences is up to 0.4% off, so the reference standard errors
  # are those of the Hessian of
  # flexsurv's log-likelihood (dsurvspline() and psurvspline()) by numDeriv's
  # Richardson extrapolation, in coordinates scaled by flexsurv's own
  # numerical covariance (times 1.2), in which every direction has a
  # curvature near 1: so taken, they agree within 3.2e-9 with flexsurv's
  # analytic ones on eight hazard and odds fits, where steps relative to each
  # estimate are up to 2e-3 off. Each curve's hazard at five times, for each
  # group, is compared with flexsurv's hsurvspline() at PExEasy's parameters.
  spline_loglik <- function(b, time, event, gi, knots, scale) {
    k <- length(knots)
    gamma <- matrix(b[seq_len(k)], length(time), k, byrow = TRUE)
    if (length(b) > k) gamma[, 1L] <- gamma[, 1L] + c(0, b[-seq_len(k)])[gi]
    e <- event == 1
    sum(flexsurv::dsurvspline(time[e], gamma[e, , drop = FALSE], knots = knots, scale = scale,
                              log = TRUE)) +
      sum(flexsurv::psurvspline(time[!e], gamma[!e, , drop = FALSE], knots = knots,
                                scale = scale, lower.tail = FALSE, log.p = TRUE))
  }
  # The Hessian of f at b by numDeriv in the coordinates z with
  # b + L (z - 1), where V = L L'.
  scaled_hessian <- function(f, b, V, ...) {
    L <- t(chol(V))
    hz <- numDeriv::hessian(\(z) f(b + drop(L %*% (z - 1)), ...), rep(1, length(b)))
    Li <- solve(L)
    t(Li) %*% hz %*% Li
  }
  colon_deaths <- subset(survival::colon, etype == 2)
  colon_deaths$years <- colon_deaths$time / 365.25
  lung_sex <- transform(survival::lung, status = status - 1,
                        sex = factor(sex, 1:2, c("Male", "Female")))
  spline_sets <- list(
    list(label = "Spline curves fitted by PExEasy to flexsurv's bc data by prognostic group",
         data = flexsurv::bc, time = "recyrs", event = "censrec", group = "group",
         unit = "years"),
    list(label = "Spline curves fitted by PExEasy to survival's veteran data, in days",
         data = survival::veteran, time = "time", event = "status", group = NULL,
         unit = "days"),
    list(label = paste("Spline curves fitted by PExEasy to survival's colon data (deaths)",
                       "by treatment, in years"),
         data = colon_deaths, time = "years", event = "status", group = "rx", unit = "years"),
    list(label = "Spline curves fitted by PExEasy to survival's lung data by sex, in days",
         data = lung_sex, time = "time", event = "status", group = "sex", unit = "days"))
  spline_scales <- c(spline = "hazard", spline_odds = "odds", spline_normal = "normal")
  spline_names <- paste0(rep(names(spline_scales), each = 3L), "_", 1:3)
  spline_fit_rows <- lapply(spline_sets, function(set) {
    f <- stats::as.formula(paste0("survival::Surv(", set$time, ", ", set$event, ") ~ ",
                                  if (is.null(set$group)) "1" else set$group))
    time <- set$data[[set$time]]
    event <- set$data[[set$event]]
    gi <- if (is.null(set$group)) rep(1L, length(time)) else
      as.integer(factor(set$data[[set$group]]))
    fits <- pex_fit_survival(set$data, set$time, set$event, "s", group = set$group,
                             unit = set$unit, distributions = spline_names)
    table <- attr(fits, "table")
    t_at <- hazard_times[[set$unit]]
    levels <- attr(fits, "data")$levels
    do.call(rbind, lapply(spline_names, function(dist) {
      k <- as.integer(sub("^.*_", "", dist))
      scale <- spline_scales[[sub("_[0-9]$", "", dist)]]
      row <- table[table$distribution == dist, ]
      if (!row$converged) {
        return(compare("flexsurvspline fit", version_of("flexsurv"), set$label,
                       paste0(row$label, ": converged"), "", 0, 1, 0))
      }
      x <- fits[[dist]]
      p <- x$parameters
      reference_fit <- function(...) {
        tryCatch(suppressWarnings(flexsurv::flexsurvspline(
          f, data = set$data, k = k, scale = scale,
          control = list(reltol = 1e-14, maxit = 10000), ...)), error = function(e) NULL)
      }
      candidates <- Filter(Negate(is.null), list(reference_fit(), reference_fit(inits = p$value)))
      if (length(candidates) == 0L) {
        # Without a reference, a row that disagrees, so that the gap shows.
        return(compare("flexsurvspline fit", version_of("flexsurv"), set$label,
                       paste0(row$label, ": refitted by flexsurvspline"), "", 0, 1, 0))
      }
      ref <- candidates[[which.max(vapply(candidates, `[[`, numeric(1), "loglik"))]]
      b <- unname(ref$res.t[, "est"])
      knots <- unname(ref$knots)
      stopifnot(abs(spline_loglik(b, time, event, gi, knots, scale) - ref$loglik) < 1e-8)
      se_ref <- sqrt(diag(solve(ref$opt$hessian)))
      if (scale == "normal") {
        hessian <- scaled_hessian(spline_loglik, b, ref$cov * 1.2, time = time, event = event,
                                  gi = gi, knots = knots, scale = scale)
        se_ref <- sqrt(diag(solve(-hessian)))
      }
      name <- paste0(row$label, ": ", sub("^s_", "", p$name))
      fit_rows <- rbind(
        compare("flexsurvspline fit", version_of("flexsurv"), set$label,
                paste0(row$label, ": knot ", seq_along(knots)), "", x$curve$knots, knots,
                1e-12),
        compare("flexsurvspline fit", version_of("flexsurv"), set$label,
                paste(name, "estimate"), "", p$value, b, 1e-5),
        compare("flexsurvspline fit", version_of("flexsurv"), set$label,
                paste(name, "standard error"), "", p$se, se_ref, 1e-4 * se_ref),
        compare("flexsurvspline fit", version_of("flexsurv"), set$label,
                paste0(row$label, ": log-likelihood"), "", x$statistics$log_likelihood,
                ref$loglik, 1e-6))
      gamma <- p$value[seq_len(k + 2L)]
      hazard <- do.call(rbind, lapply(seq_len(max(1L, length(levels))), function(g) {
        gamma_g <- gamma
        if (g > 1L) gamma_g[1L] <- gamma_g[1L] + p$value[k + 1L + g]
        reference <- flexsurv::hsurvspline(t_at, gamma_g, knots = x$curve$knots, scale = scale)
        compare("flexsurv hazard", version_of("flexsurv"),
                sub("Spline curves fitted by PExEasy", "Hazards of the spline curves fitted",
                    set$label),
                paste0(row$label, " hazard at ", t_at, " ", set$unit,
                       if (length(levels) > 0L) paste0(", ", levels[g])), "",
                .pex_fit_hazard_values(x, g, t_at / .pex_unit_per_year[[set$unit]]),
                reference, exact(reference))
      }))
      rbind(fit_rows, hazard)
    }))
  })
  checks$spline_fitted <- do.call(rbind, spline_fit_rows)
}

# flexsurv: its vignettes ----------------------------------------------------------

if (has("flexsurv", "survival")) {
  # The vignettes of flexsurv 2.4.0: the user guide (Jackson 2016), the
  # supplementary examples, multi-state modelling and standardised survival
  # measures. A number that depends on the cycles (a median, a mean, a share
  # in a state) is PExEasy's with cycles of length h / 2, allowed twice its
  # change from cycles of length h: for an error of order p >= 1 in the
  # cycle length, that change is 2^p - 1 times the finer run's error, so at
  # least that error. A median by straight lines between cycle boundaries
  # has the error u (1 - u) h^2 c / 2, with u its place in its cycle and c
  # the curve's curvature over its slope there; halving the cycle moves it
  # to 2u or 2u - 1, and the change, u h^2 c / 4 or (1 - u) h^2 c / 4, is
  # again at least the finer run's error. The reference's own error is added
  # where it has one.
  checks$flexsurv_vignettes <- local({
    source <- version_of("flexsurv")
    years_text <- \(t) paste(t, ifelse(t == 1, "year", "years"))
    # A partitioned survival model with a strategy per curve of x, named by
    # the column `by` of its formulas, undiscounted and with a utility of 1,
    # so that its life years are the time under each curve.
    curves_model <- function(x, by, h, years) {
      m <- pex_model(
        name = "Fitted curves", type = "psm",
        settings = pex_settings(cycle_length = h, n_cycles = round(years / h),
                                discount_costs = 0, discount_effects = 0),
        states = data.frame(name = c("Alive", "Dead"), dead = c(FALSE, TRUE)),
        strategies = x$formulas[[by]],
        curves = data.frame(strategy = x$formulas[[by]], state = "Alive",
                            expression = x$formulas$survival),
        state_values = data.frame(state = "Alive", value = "utility", expression = "1"))
      pex_add_survival_fit(m, x)
    }
    # f(h) gives the results with cycles of length h: the results with
    # cycles of h / 2, and twice their change from cycles of h.
    halving <- function(f, h) {
      fine <- f(h / 2)
      list(value = fine, allowed = 2 * abs(f(h) - fine))
    }

    # The user guide: seven models of the recurrence-free survival in bc by
    # prognostic group. fs3, sp2 and sp4 have the group's coefficients on an
    # ancillary parameter too (sigma; gamma1; gamma1 and gamma2).
    bc <- flexsurv::bc
    groups <- c("Good", "Medium", "Poor")
    by_group <- data.frame(group = groups)
    f <- survival::Surv(recyrs, censrec) ~ group
    guide <- list(
      fs1 = flexsurv::flexsurvreg(f, data = bc, dist = "weibull"),
      fs2 = flexsurv::flexsurvreg(f, data = bc, dist = "gengamma"),
      fs3 = flexsurv::flexsurvreg(survival::Surv(recyrs, censrec) ~ group + sigma(group),
                                  data = bc, dist = "gengamma"),
      sp1 = flexsurv::flexsurvspline(f, data = bc, k = 1, scale = "odds"),
      sp2 = flexsurv::flexsurvspline(survival::Surv(recyrs, censrec) ~ group + gamma1(group),
                                     data = bc, k = 1, scale = "odds"),
      sp3 = flexsurv::flexsurvspline(f, data = bc, k = 1, scale = "hazard"),
      sp4 = flexsurv::flexsurvspline(
        survival::Surv(recyrs, censrec) ~ group + gamma1(group) + gamma2(group), data = bc,
        k = 1, scale = "hazard"))
    guide_labels <- c(fs1 = "Weibull (fs1)", fs2 = "Generalized gamma (fs2)",
                      fs3 = "Generalized gamma (fs3)", sp1 = "Spline (sp1)",
                      sp2 = "Spline (sp2)", sp3 = "Spline (sp3)", sp4 = "Spline (sp4)")

    # The guide's table of -2 log-likelihoods, numbers of parameters and
    # AICs, for the four models that pex_fit_survival() fits (a group on the
    # location only), within 1e-4: flexsurv's fs2 stops 1.6e-5 short of the
    # maximum at optim's default tolerance.
    own <- c(fs1 = "weibull", fs2 = "gengamma", sp1 = "spline_odds_1", sp3 = "spline_1")
    fitted <- pex_fit_survival(bc, "recyrs", "censrec", "rfs", group = "group",
                               distributions = unname(own))
    fit_table <- attr(fitted, "table")
    table_label <- "The user guide's table of fits to bc, fitted by PExEasy"
    table_rows <- lapply(names(own), function(nm) {
      row <- fit_table[fit_table$distribution == own[[nm]], ]
      if (!isTRUE(row$converged)) {
        return(compare("flexsurv user guide fit", source, table_label,
                       paste0(guide_labels[[nm]], ": converged"), "", 0, 1, 0))
      }
      fit <- guide[[nm]]
      compare("flexsurv user guide fit", source, table_label,
              paste0(guide_labels[[nm]], ": ", c("-2 log-likelihood", "parameters", "AIC")), "",
              c(-2 * row$log_likelihood, row$parameters, row$aic),
              c(-2 * fit$loglik, fit$npars, fit$AIC), c(1e-4, 0, 1e-4))
    })

    # The curves read by pex_survival_fit(): each group's survival at the
    # ends of years 1, 2, 5 and 10 in a partitioned survival model, and the
    # guide's 5-year survival of the baseline group under sp1, which its code
    # computes without sp1's scale (psurvspline()'s default is the hazard
    # scale, which gives 0.690 for 0.729): here with scale = "odds".
    read_times <- c(1, 2, 5, 10)
    read_label <- "The user guide's curves of bc, read from flexsurv"
    read_survival <- function(x) {
      curves <- .pex_survival_curves(pex_run(curves_model(x, "group", 1, max(read_times))),
                                     "check")
      vapply(curves, \(cv) cv[match(read_times, cv$time), "Alive (overall survival)"],
             numeric(length(read_times)))
    }
    read_rows <- lapply(c("fs3", "sp1", "sp2", "sp4"), function(nm) {
      fit <- guide[[nm]]
      x <- pex_survival_fit(fit, "rfs")
      ours <- read_survival(x)
      reference <- summary(fit, newdata = by_group, t = read_times, type = "survival",
                           ci = FALSE, tidy = TRUE)$est
      rows <- rbind(
        compare("flexsurv vignette", source, read_label,
                paste0(guide_labels[[nm]], ": parameters"), "",
                sum(x$parameters$dist != "fixed"), fit$npars, 0),
        compare("flexsurv vignette", source, read_label,
                rep(paste0(guide_labels[[nm]], ": survival at ", years_text(read_times)),
                    length(groups)),
                rep(groups, each = length(read_times)), c(ours), reference, exact(reference)))
      if (nm == "sp1") {
        gamma <- fit$res[c("gamma0", "gamma1", "gamma2"), "est"]
        baseline <- 1 - flexsurv::psurvspline(5, gamma = gamma, knots = fit$knots, scale = "odds")
        rows <- rbind(rows, compare(
          "flexsurv vignette", source, read_label,
          paste("Spline (sp1): 5-year survival of the baseline group,",
                "1 - psurvspline(5, ..., scale = \"odds\")"),
          "Good", ours[match(5, read_times), "Good"], baseline, exact(baseline)))
      }
      rows
    })

    # fs1's medians by group, from a partitioned survival model over 20
    # years with weekly and half-weekly cycles.
    median_weibull <- \(shape, scale) stats::qweibull(0.5, shape = shape, scale = scale)
    x <- pex_survival_fit(guide$fs1, "rfs")
    medians <- function(h) {
      s <- pex_survival_summary(pex_run(curves_model(x, "group", h, 20)))
      s$median[match(groups, s$strategy)]
    }
    run <- halving(medians, 1 / 52)
    reference <- summary(guide$fs1, fn = median_weibull, t = 1, newdata = by_group,
                         ci = FALSE, tidy = TRUE)$est
    median_rows <- compare("flexsurv cycles", source, "The user guide's medians of fs1",
                           "Weibull (fs1): median (years)", groups, run$value, reference,
                           run$allowed + exact(reference))

    # The supplementary examples' fs2, the guide's fs3: its medians and its
    # restricted means to 100 years, from a partitioned survival model over
    # 100 years with monthly and half-monthly cycles. flexsurv integrates the
    # curve with R's integrate() at its default tolerance, whose own estimate
    # of its error, from the same call with the same parameters, is allowed
    # too.
    fit <- guide$fs3
    x <- pex_survival_fit(fit, "rfs")
    summaries <- function(h) {
      s <- pex_survival_summary(pex_run(curves_model(x, "group", h, 100)))
      s <- s[match(groups, s$strategy), ]
      c(s$median, s$mean)
    }
    run <- halving(summaries, 1 / 12)
    reference <- c(
      summary(fit, type = "median", newdata = by_group, ci = FALSE, tidy = TRUE)$est,
      summary(fit, type = "rmst", t = 100, newdata = by_group, ci = FALSE, tidy = TRUE)$est)
    integral <- function(what) {
      function(mu, sigma, Q) {
        mapply(function(mu, sigma, Q) {
          stats::integrate(function(end) {
            (1 - flexsurv::pgengamma(end, mu, sigma, Q)) /
              (1 - flexsurv::pgengamma(0, mu, sigma, Q))
          }, 0, 100)[[what]]
        }, mu, sigma, Q)
      }
    }
    of_groups <- function(fn) {
      summary(fit, fn = fn, t = 100, newdata = by_group, ci = FALSE, tidy = TRUE)$est
    }
    stopifnot(max(abs(of_groups(integral("value")) - reference[4:6])) < 1e-12)
    examples_rows <- compare(
      "flexsurv cycles", source,
      "The supplementary examples' fs2: medians and restricted means",
      rep(c("Generalized gamma (fs2): median (years)",
            "Generalized gamma (fs2): restricted mean to 100 years"), each = 3),
      rep(groups, 2), run$value, reference,
      run$allowed + c(exact(reference[1:3]), of_groups(integral("abs.error"))))

    # The multi-state vignette: bronchiolitis obliterans syndrome (BOS) after
    # lung transplants, bosms3, with the states No BOS, BOS and Death, in a
    # Markov cohort. A cycle's probability of leaving No BOS, 1 - (1 - p1)
    # (1 - p2) from the probabilities p1 (of BOS) and p2 (of death) of each
    # transition alone, goes to each by its share of their cumulative
    # hazards in the cycle, Hk = -log(1 - pk): exact when the hazards are
    # constant within the cycle. `p` holds the probability formulas of the
    # transitions No BOS to BOS, No BOS to Death and, unless BOS is
    # absorbing, BOS to Death, of the curves `fits`.
    bosms3 <- flexsurv::bosms3
    bos_states <- c("No BOS", "BOS", "Death")
    tmat <- rbind(c(NA, 1, 2), c(NA, NA, 3), c(NA, NA, NA))
    bos_trace <- function(p, fits, h, years, start = "No BOS") {
      m <- pex_model(
        name = "Bronchiolitis obliterans syndrome", type = "markov",
        settings = pex_settings(cycle_length = h, n_cycles = round(years / h),
                                discount_costs = 0, discount_effects = 0),
        states = data.frame(name = bos_states, dead = c(FALSE, FALSE, TRUE)),
        strategies = "Fitted",
        calculations = data.frame(name = c("p1", "p2", "H1", "H2"), description = "",
                                  expression = c(p[1:2], "-log(1 - p1)", "-log(1 - p2)")),
        transitions = data.frame(
          strategy = "Fitted",
          from = c("No BOS", "No BOS", "No BOS", "BOS", "BOS", "Death"),
          to = c("No BOS", "BOS", "Death", "BOS", "Death", "Death"),
          expression = c("C", "(1 - (1 - p1) * (1 - p2)) * H1 / (H1 + H2)",
                         "(1 - (1 - p1) * (1 - p2)) * H2 / (H1 + H2)", "C",
                         if (length(p) == 2L) "0" else p[3], "1")),
        state_values = data.frame(strategy = "Fitted", state = "No BOS", value = "utility",
                                  expression = "1"),
        initial_shares = if (start != "No BOS") {
          data.frame(strategy = "Fitted", state = bos_states,
                     expression = ifelse(bos_states == start, "1", "0"))
        })
      for (x in fits) m <- pex_add_survival_fit(m, x)
      pex_run(m)$trace[[1L]]
    }
    # The shares of the three states at 5 and 10 years, from each start: a
    # matrix with a row per time and a column per state.
    at_5_10 <- \(tr, h) tr[round(c(5, 10) / h) + 1L, , drop = FALSE]
    share_text <- function(start) {
      paste0("Starting in ", start, ": share in ", rep(bos_states, each = 2), " at ",
             c(5, 10), " years")
    }

    # The clock-forward Weibull model, one fit with the transition as a
    # covariate of the scale and the shape, against pmatrix.fs(), whose ODE
    # solver (deSolve's lsoda at its default tolerances of 1e-6) is allowed
    # 1e-5. A cohort moves each person once a cycle at most, so those who
    # reach BOS and die within a cycle stay in BOS until the next: the error
    # is first order in the cycle length.
    cfwei <- flexsurv::flexsurvreg(
      survival::Surv(Tstart, Tstop, status) ~ trans + shape(trans), data = bosms3,
      dist = "weibull")
    x <- pex_survival_fit(cfwei, "bos")
    pm <- flexsurv::pmatrix.fs(cfwei, t = c(5, 10), trans = tmat)
    forward_rows <- lapply(bos_states[1:2], function(start) {
      run <- halving(\(h) at_5_10(bos_trace(x$formulas$probability, list(x), h, 10, start), h),
                     1 / 52)
      i <- match(start, bos_states)
      reference <- rbind(pm[["5"]][i, ], pm[["10"]][i, ])
      compare("flexsurv cycles", source,
              "The multi-state vignette's clock-forward Weibull model (cfwei)",
              share_text(start), "", c(run$value), c(reference), c(run$allowed) + 1e-5)
    })

    # The competing risks from No BOS, BOS absorbing: the shares that ever
    # reach BOS and Death, from two Weibull or two exponential fits, against
    # pmatrix.fs() at 100,000 years (plus 1e-5) and, for the exponential,
    # rate12 / (rate12 + rate13). The cohort runs for 200 years, and the
    # share still in No BOS then is allowed too.
    tmat_nobos <- rbind("No BOS" = c(NA, 1, 2), "BOS" = c(NA, NA, NA), "Death" = c(NA, NA, NA))
    nobos_fit <- function(k, dist) {
      flexsurv::flexsurvreg(survival::Surv(years, status) ~ 1, data = bosms3[bosms3$trans == k, ],
                            dist = dist)
    }
    competing_rows <- lapply(c("weibull", "exponential"), function(dist) {
      to_bos <- nobos_fit(1, dist)
      to_death <- nobos_fit(2, dist)
      both <- flexsurv::fmsm(to_bos, to_death, trans = tmat_nobos)
      reference <- flexsurv::pmatrix.fs(both, from = 1, t = 100000)["No BOS", c("BOS", "Death")]
      fits <- list(pex_survival_fit(to_bos, "bos"), pex_survival_fit(to_death, "death"))
      p <- c(fits[[1L]]$formulas$probability, fits[[2L]]$formulas$probability)
      run <- halving(\(h) bos_trace(p, fits, h, 200)[round(200 / h) + 1L, ], 1 / 12)
      left <- run$value[["No BOS"]]
      label <- if (dist == "weibull") "Weibull" else "Exponential"
      rows <- compare("flexsurv cycles", source,
                      "The multi-state vignette's competing risks from No BOS",
                      paste0(label, ": share that ever reaches ", c("BOS", "Death")), "",
                      run$value[c("BOS", "Death")], unname(reference),
                      run$allowed[c("BOS", "Death")] + 1e-5 + left)
      if (dist == "exponential") {
        rate <- c(to_bos$res["rate", "est"], to_death$res["rate", "est"])
        closed <- rate[1L] / sum(rate)
        rows <- rbind(rows, compare(
          "flexsurv cycles", source, "The multi-state vignette's competing risks from No BOS",
          "Exponential: share that ever reaches BOS, rate12 / (rate12 + rate13)", "",
          run$value[["BOS"]], closed, run$allowed[["BOS"]] + exact(closed) + left))
      }
      rows
    })

    # The clock-reset Weibull model, whose risk of death after BOS counts the
    # time since BOS (time in state), and which flexsurv simulates
    # (pmatrix.simfs()). Its exact probabilities, from flexsurv's hazards and
    # survival of each transition at the fit's estimates (pars.fmsm()): from
    # No BOS, S1 S2 in No BOS and, in BOS, the integral over the time u of BOS
    # of h1(u) S1(u) S2(u) S3(t - u), by integrate(), whose reported error is
    # allowed too; from BOS, S3 in BOS.
    crwei <- flexsurv::flexsurvreg(survival::Surv(years, status) ~ trans + shape(trans),
                                   data = bosms3, dist = "weibull")
    x <- pex_survival_fit(crwei, "bos", clock = "time_in_state")
    pars <- flexsurv::pars.fmsm(crwei, trans = tmat)
    surv <- function(k, t) {
      crwei$dfns$p(t, pars[[k]][1, "shape"], pars[[k]][1, "scale"], lower.tail = FALSE)
    }
    hazard <- \(k, t) crwei$dfns$h(t, pars[[k]][1, "shape"], pars[[k]][1, "scale"])
    exact_shares <- function(start, t) {
      if (start == "BOS") {
        return(list(share = c(0, surv(3, t), 1 - surv(3, t)), error = c(0, 0, 0)))
      }
      stay <- surv(1, t) * surv(2, t)
      bos <- stats::integrate(\(u) hazard(1, u) * surv(1, u) * surv(2, u) * surv(3, t - u), 0, t,
                              rel.tol = 1e-10)
      list(share = c(stay, bos$value, 1 - stay - bos$value),
           error = c(0, bos$abs.error, bos$abs.error))
    }
    reset_rows <- lapply(bos_states[1:2], function(start) {
      run <- halving(\(h) at_5_10(bos_trace(x$formulas$probability, list(x), h, 10, start), h),
                     1 / 52)
      ref <- lapply(c(5, 10), \(t) exact_shares(start, t))
      reference <- rbind(ref[[1L]]$share, ref[[2L]]$share)
      error <- rbind(ref[[1L]]$error, ref[[2L]]$error)
      compare("flexsurv cycles", paste0(source, "'s hazards, integrated"),
              "The multi-state vignette's clock-reset Weibull model (crwei)",
              share_text(start), "", c(run$value), c(reference),
              c(run$allowed) + c(error) + exact(c(reference)))
    })

    # The standardised survival vignette: model.weibull.sep, a Weibull with
    # proportional hazards by group2 (Good against Medium or Poor), the group
    # on the shape too. With group2 its only covariate, standsurv()'s curve
    # standardised at a group is that group's curve: survival and restricted
    # means at 1 to 7 years, from a partitioned survival model over 7 years
    # (the restricted means are pex_horizon()'s life years).
    bc2 <- transform(bc, group2 = ifelse(group == "Good", "Good", "Medium/Poor"))
    sep <- flexsurv::flexsurvreg(survival::Surv(recyrs, censrec) ~ group2,
                                 anc = list(shape = ~ group2), data = bc2, dist = "weibullPH")
    at <- list(list(group2 = "Good"), list(group2 = "Medium/Poor"))
    x <- pex_survival_fit(sep, "rfs")
    sep_runs <- function(h) {
      res <- pex_run(curves_model(x, "group2", h, 7))
      k <- round((1:7) / h)
      horizon <- pex_horizon(res)
      list(survival = vapply(.pex_survival_curves(res, "check"),
                             \(cv) cv[k + 1L, "Alive (overall survival)"], numeric(7)),
           life_years = vapply(x$formulas$group2, \(s) horizon$ly[horizon$strategy == s][k],
                               numeric(7)))
    }
    coarse <- sep_runs(1 / 52)
    fine <- sep_runs(1 / 104)
    std <- function(type) {
      s <- flexsurv::standsurv(sep, type = type, at = at, t = 1:7)
      c(s$at1, s$at2)
    }
    sep_label <- "The standardized survival vignette's model.weibull.sep"
    sep_rows <- rbind(
      compare("flexsurv vignette", source, paste0(sep_label, ": survival"),
              rep(paste("survival at", years_text(1:7)), 2), rep(x$formulas$group2, each = 7),
              c(fine$survival), std("survival"), exact(std("survival"))),
      compare("flexsurv cycles", source, paste0(sep_label, ": restricted means"),
              rep(paste("restricted mean to", years_text(1:7)), 2),
              rep(x$formulas$group2, each = 7), c(fine$life_years), std("rmst"),
              2 * abs(c(coarse$life_years) - c(fine$life_years)) + exact(std("rmst"))))

    do.call(rbind, c(table_rows, read_rows, list(median_rows, examples_rows), forward_rows,
                     competing_rows, reset_rows, list(sep_rows)))
  })
}

# Two or more ways out of a state ------------------------------------------------------

checks$competing_ways <- local({
  # A state with two or more ways out (D142). Gidwani and Russell's
  # tutorial (2020, Table 3) follows 124 good candidates for a heart
  # transplant: 3 years later, 92 had had one, 23 had died and 9 were still
  # candidates. Its panel C makes each 3-year share a year's probability
  # on its own, by the two-state formula (rescale_prob()), and projects
  # 23.0 candidates at 3 years, not 9: PExEasy reproduces its 15 numbers
  # from the counts within 0.001 person (the tutorial does not give its
  # rounding of each step). rescale_competing() gives back the study's 9,
  # 92 and 23 with cycles of a year and of a month.
  gidwani <- "Gidwani and Russell (2020)"
  states <- c("Candidate", "Transplant", "Dead")
  # The candidates in each state at the start of each cycle (a row per
  # cycle), Transplant absorbing, so that it holds the cumulative
  # transplants; `transplant` and `death` are the formulas of the moves.
  candidates <- function(transplant, death, h) {
    m <- pex_model(
      name = "Heart transplant candidates", type = "markov",
      settings = pex_settings(cycle_length = h, n_cycles = round(3 / h),
                              discount_costs = 0, discount_effects = 0),
      states = data.frame(name = states, dead = c(FALSE, FALSE, TRUE)),
      strategies = "Candidates",
      calculations = data.frame(name = c("q_transplant", "q_death"), description = "",
                                expression = c("92 / 124", "23 / 124")),
      transitions = data.frame(
        strategy = "Candidates",
        from = c("Candidate", "Candidate", "Candidate", "Transplant", "Dead"),
        to = c("Candidate", "Transplant", "Dead", "Transplant", "Dead"),
        expression = c("C", transplant, death, "1", "1")),
      state_values = data.frame(strategy = "Candidates", state = "Candidate",
                                value = "utility", expression = "1"))
    124 * pex_run(m)$trace[[1L]]
  }

  alone <- candidates("rescale_prob(q_transplant, from = 3, to = 1)",
                      "rescale_prob(q_death, from = 3, to = 1)", 1)
  now <- alone[2:4, , drop = FALSE]
  before <- alone[1:3, , drop = FALSE]
  panel <- cbind(now[, "Candidate"], now[, "Transplant"] - before[, "Transplant"],
                 now[, "Transplant"], now[, "Dead"] - before[, "Dead"], now[, "Dead"])
  published <- rbind(c(70.7494, 45.0543, 45.0543, 8.1963, 8.1963),
                     c(40.3667, 25.7061, 70.7604, 4.6765, 12.8728),
                     c(23.0316, 14.6669, 85.4273, 2.6682, 15.5411))
  columns <- c("good candidates (A)", "transplants in the year (B)",
               "cumulative transplants (C)", "deaths in the year (D)",
               "cumulative deaths (E)")
  panel_rows <- compare(
    "Gidwani and Russell panel C", gidwani,
    "Heart transplant candidates, Table 3 panel C: each 3-year share alone, by rescale_prob()",
    paste0("Year ", rep(1:3, each = 5), ": ", columns), "", c(t(panel)), c(t(published)),
    0.001)

  study <- c(9, 92, 23)
  study_rows <- lapply(c(1, 1 / 12), function(h) {
    competing <- candidates(
      "rescale_competing(q_transplant, q_death, from = 3, to = cycle_length)",
      "rescale_competing(q_death, q_transplant, from = 3, to = cycle_length)", h)
    compare("competing ways out", gidwani,
            "Heart transplant candidates, Table 3: the study's counts by rescale_competing()",
            paste0(c("Still candidates", "Transplanted", "Dead"), " at 3 years, cycles of ",
                   if (h == 1) "a year" else "a month"), "",
            unname(competing[round(3 / h) + 1L, states]), study, exact(study))
  })

  # hesim's expmat() (msm's MatrixExp()) of a state with three ways out at
  # 0.3, 0.1 and 0.05 a year to absorbing states: in one cycle,
  # competing_prob() of the ways' rate_to_prob(), and a model with monthly
  # cycles at 1, 5 and 10 years. Constant hazards make both exact.
  hesim_rows <- if (has("hesim")) {
    rates <- c(Progressed = 0.3, Transplant = 0.1, Dead = 0.05)
    ways <- c("Stable", names(rates))
    q <- matrix(0, 4, 4, dimnames = list(ways, ways))
    q["Stable", ] <- c(-sum(rates), rates)
    three <- "A state with three ways out at 0.3, 0.1 and 0.05 a year"
    one_cycle <- lapply(c(1, 1 / 12), function(h) {
      p <- unname(rate_to_prob(rates, h))
      pex <- vapply(1:3, \(k) do.call(competing_prob, as.list(c(p[k], p[-k]))), numeric(1))
      reference <- hesim::expmat(q, t = h)[1, -1, 1]
      compare("competing ways out", version_of("hesim"),
              paste0(three, ": one cycle, competing_prob() of each way's rate_to_prob()"),
              paste0("Probability of moving from Stable to ", names(rates), " in a cycle of ",
                     if (h == 1) "a year" else "a month"), "",
              pex, reference, exact(reference))
    })
    m <- pex_model(
      name = "Three ways out", type = "markov",
      settings = pex_settings(cycle_length = 1 / 12, n_cycles = 120,
                              discount_costs = 0, discount_effects = 0),
      states = data.frame(name = ways, dead = c(FALSE, FALSE, FALSE, TRUE)),
      strategies = "Rates",
      calculations = data.frame(name = c("p_progress", "p_transplant", "p_death"),
                                description = "",
                                expression = sprintf("rate_to_prob(%s, cycle_length)", rates)),
      transitions = data.frame(
        strategy = "Rates",
        from = c(rep("Stable", 4), names(rates)),
        to = c(ways, names(rates)),
        expression = c("C", "competing_prob(p_progress, p_transplant, p_death)",
                       "competing_prob(p_transplant, p_progress, p_death)",
                       "competing_prob(p_death, p_progress, p_transplant)", "1", "1", "1")),
      state_values = data.frame(strategy = "Rates", state = "Stable", value = "utility",
                                expression = "1"))
    years <- c(1, 5, 10)
    trace <- pex_run(m)$trace[[1L]][round(12 * years) + 1L, ways, drop = FALSE]
    reference <- c(hesim::expmat(q, t = years)[1, , ])
    rbind(do.call(rbind, one_cycle),
          compare("competing ways out", version_of("hesim"),
                  paste0(three, ": a model with monthly cycles"),
                  paste0("Share in ", ways, " at ", rep(years, each = 4),
                         ifelse(rep(years, each = 4) == 1, " year", " years")), "",
                  c(t(trace)), reference, exact(reference)))
  }

  do.call(rbind, c(list(panel_rows), study_rows, list(hesim_rows)))
})

# Guyot's algorithm: patient data from published curves --------------------------------

if (has("IPDfromKM", "survival")) {
  # pex_reconstruct_ipd() rebuilds patient data from the points read off a
  # published Kaplan-Meier curve with the algorithm of Guyot et al. (2012; D76).
  # Its counts at each point (people at risk, events and people censored) and
  # its patient data are compared with those of the authors' R code as survHE
  # distributes it (digitise(), read from survHE's source package because
  # survHE needs Java to install), run in memory on the same cleaned points:
  # on IPDfromKM's digitisation of the paper's example (locoregional control
  # in the Bonner trial), on curves digitised from bc and on random curves.
  # The rebuilt Bonner data are compared with the trial's published results
  # (Guyot et al., Table 3) and bc's rebuilt data with bc's own curves, within
  # the reconstruction errors Guyot et al. report with numbers at risk and a
  # total of events (Table 4: 97.5% of survival probabilities within 1.544
  # percentage points, of medians within 0.036 and of hazard ratios within
  # 0.122 on the log scale).
  survhe_digitise <- function() {
    dir <- tempfile("survHE")
    dir.create(dir)
    got <- utils::download.packages("survHE", dir, repos = "https://cloud.r-project.org",
                                    type = "source", quiet = TRUE)
    utils::untar(got[1, 2], files = "survHE/R/digitise.R", exdir = dir)
    src <- readLines(file.path(dir, "survHE", "R", "digitise.R"))
    src <- src[!grepl("^#'", src)]
    swap <- function(old, new) {
      i <- which(trimws(src) == old)
      stopifnot(length(i) == 1L)
      src[i] <<- new
    }
    # The two files become data frames, the total of events an argument
    # (survHE fixes it at "NA"), and the results are returned, not written.
    swap("working.dir <- dirname(surv_inp)", "")
    swap(paste('tot.events<-"NA"  #tot.events = total no. of events reported.',
               'If not reported, then tot.events="NA"'), "tot.events <- tot_events")
    swap("digizeit <- read.table(surv_inp,header=TRUE,row.names=NULL)", "digizeit <- surv_inp")
    swap("pub.risk<-read.table(nrisk_inp,header=TRUE,row.names=NULL)", "pub.risk <- nrisk_inp")
    swap('write.table(KMdata,km_output,sep="\\t",row.names=FALSE,col.names=TRUE)', "")
    swap('write.table(IPD,ipd_output,sep="\\t",row.names=FALSE,col.names=TRUE)',
         "return(list(km = KMdata, ipd = IPD))")
    env <- new.env()
    eval(parse(text = src), envir = env)
    formals(env$digitise) <- c(formals(env$digitise), alist(tot_events = "NA"))
    list(digitise = env$digitise,
         version = sub("^survHE_(.*)[.]tar[.]gz$", "survHE \\1", basename(got[1, 2])))
  }
  survhe <- tryCatch(survhe_digitise(), error = function(e) {
    message("Guyot's algorithm not checked: survHE's source package could not be read (",
            conditionMessage(e), ").")
    NULL
  })
}

if (has("IPDfromKM", "survival") && !is.null(survhe)) {
  # Guyot's code on the points and numbers at risk that pex_reconstruct_ipd()
  # used, stopped after 3 seconds: it can raise the censoring for ever.
  guyot_code <- function(x, events) {
    p <- attr(x, "points")
    used <- attr(x, "at_risk")
    lower <- match(used$time, p$time)
    setTimeLimit(elapsed = 3, transient = TRUE)
    on.exit(setTimeLimit(elapsed = Inf))
    survhe$digitise(data.frame(ID = seq_len(nrow(p)), time = p$time, survival = p$survival),
                    data.frame(Interval = seq_along(lower), Time = used$time, Lower = lower,
                               Upper = c(lower[-1L] - 1L, nrow(p)), nrisk = used$published),
                    tot_events = if (is.null(events)) "NA" else events)
  }
  # The points whose people at risk, events or censored differ, and the
  # people whose time or event differs.
  guyot_differences <- function(x, ref) {
    p <- attr(x, "points")
    ref_counts <- as.matrix(ref$km[, c("n.risk", "n.event", "n.censored")])
    ipd <- ref$ipd[order(ref$ipd$time, -ref$ipd$event), ]
    c(points = sum(rowSums(cbind(p$at_risk, p$events, p$censored) != ref_counts) > 0),
      people = if (nrow(ipd) == nrow(x)) sum(ipd$time != x$time | ipd$event != x$event)
               else max(nrow(ipd), nrow(x)))
  }
  # Each curve is put in one class: Guyot's code stops with an error, runs for
  # more than 3 seconds, finishes with counts below 0 or missing or with people
  # missing, finishes on a last interval of one point or with no point between
  # 0 and the last time at risk (where it writes 0 over the censoring before
  # the last point, or divides by 0), or finishes with valid counts, where
  # PExEasy's must be the same. In every class, PExEasy must rebuild every
  # person, with no count below 0.
  guyot_check <- function(curve, at_risk, events) {
    x <- suppressWarnings(pex_reconstruct_ipd(curve, at_risk, events))
    p <- attr(x, "points")
    used <- attr(x, "at_risk")
    complete <- nrow(x) == used$published[1] &&
      all(p$at_risk >= 0, p$events >= 0, p$censored >= 0)
    ref <- tryCatch(guyot_code(x, events), error = function(e) conditionMessage(e))
    setTimeLimit(elapsed = Inf)
    lower <- match(used$time, p$time)
    n_int <- length(lower)
    class <- if (is.character(ref)) {
      if (grepl("time limit", ref)) "runs for more than 3 seconds"
      else paste0("stops with an error (", ref, ")")
    } else if (anyNA(ref$km) || any(ref$km[, -1] < 0) || nrow(ref$ipd) != used$published[1]) {
      "finishes with counts below 0 or missing, or people missing"
    } else if (n_int > 1L && lower[n_int] == nrow(p)) {
      "finishes on a last interval of one point"
    } else if (n_int > 1L && p$time[lower[n_int] - 1L] == 0) {
      "finishes with no point between 0 and the last time at risk"
    } else {
      "finishes with valid counts"
    }
    valid <- class == "finishes with valid counts"
    found <- if (valid) guyot_differences(x, ref) else c(points = 0, people = 0)
    list(x = x, class = class, valid = valid, found = found,
         ok = complete && all(found == 0))
  }
  guyot_rows <- function(model, strategy, variant, curve, at_risk, events) {
    r <- guyot_check(curve, at_risk, events)
    if (!r$valid) {
      return(compare("Guyot", survhe$version, model,
                     paste0(variant, ": Guyot's code ", r$class, "; PExEasy's data miss ",
                            "people or have counts below 0"), strategy, as.numeric(!r$ok), 0, 0))
    }
    rbind(
      compare("Guyot", survhe$version, model,
              paste0(variant, ": points whose counts differ, of ", nrow(attr(r$x, "points"))),
              strategy, r$found[["points"]], 0, 0),
      compare("Guyot", survhe$version, model,
              paste0(variant, ": people whose time or event differs, of ", nrow(r$x)),
              strategy, r$found[["people"]], 0, 0))
  }

  bonner <- IPDfromKM::Radiationdata
  bonner_arms <- c(radio = "Radiotherapy", radioplus = "Radiotherapy and cetuximab")
  bonner_curve <- function(arm) {
    points <- bonner[[arm]][bonner[[arm]]$V1 >= 0, ]  # one reading before time 0
    data.frame(time = points$V1, survival = points$V2 / 100)
  }
  bonner_risk <- function(arm) {
    data.frame(time = seq(0, 50, 10), n = bonner[[paste0("nrisk.", arm)]])
  }
  bonner_model <- paste("Bonner trial, locoregional control, as digitized in",
                        version_of("IPDfromKM"))
  code_rows <- list()
  for (arm in names(bonner_arms)) {
    for (events in list(NULL, 120, 150)) {
      code_rows[[length(code_rows) + 1L]] <- guyot_rows(
        bonner_model, bonner_arms[[arm]],
        if (is.null(events)) "no total of events" else paste("a total of", events, "events"),
        bonner_curve(arm), bonner_risk(arm), events)
    }
  }

  # bc's Kaplan-Meier curves by prognostic group, read at both ends of each
  # drop to 3 decimals and at the curve's end, with numbers at risk each year
  # or at the start only, with and without the total of events.
  bc <- flexsurv::bc
  bc_digitized <- lapply(split(bc, bc$group), function(d) {
    km <- .pex_kaplan_meier(d$recyrs, d$censrec)
    list(data = d,
         curve = data.frame(time = c(rep(km$time, each = 2), max(d$recyrs)),
                            survival = round(c(rbind(c(1, head(km$survival, -1)), km$survival),
                                               min(km$survival)), 3)),
         at_risk = data.frame(time = 0:7, n = vapply(0:7, \(u) sum(d$recyrs >= u), 1)))
  })
  for (g in names(bc_digitized)) {
    b <- bc_digitized[[g]]
    for (yearly in c(TRUE, FALSE)) {
      for (total in c(FALSE, TRUE)) {
        code_rows[[length(code_rows) + 1L]] <- guyot_rows(
          "bc data, digitized", g,
          paste0(if (yearly) "numbers at risk each year" else "the number at the start only",
                 if (total) " and the total of events"),
          b$curve, if (yearly) b$at_risk else b$at_risk$n[1], if (total) sum(b$data$censrec))
      }
    }
  }

  # Random curves: Weibull times with uniform censoring for 20 to 600 people;
  # a share of the drops' ends, read with noise, to 3 decimals; numbers at
  # risk every 0.5 to 5 time units or at the start only; a total of events up
  # to 3 from the true one in 40% of curves.
  random_curve <- function(seed) {
    set.seed(seed)
    n <- sample(c(20, 50, 100, 300, 600), 1)
    t <- stats::rweibull(n, stats::runif(1, 0.5, 2), stats::runif(1, 2, 10))
    censor <- stats::runif(n, 0, stats::runif(1, 5, 30))
    event <- as.numeric(t <= censor)
    t <- pmin(t, censor)
    km <- .pex_kaplan_meier(t, event)
    time <- rep(km$time, each = 2)
    survival <- c(rbind(c(1, head(km$survival, -1)), km$survival))
    keep <- stats::runif(length(time)) < stats::runif(1, 0.3, 1)
    noise <- stats::runif(1, 0, 0.01)
    time <- round(time[keep] + stats::rnorm(sum(keep), 0, noise), 3)
    survival <- pmin(1, pmax(0, round(survival[keep] + stats::rnorm(sum(keep), 0, noise), 3)))
    if (stats::runif(1) < 0.3) {
      time <- c(time, max(t))
      survival <- c(survival, min(survival, 1))
    }
    survival <- survival[time > 0]
    time <- time[time > 0]
    if (length(time) == 0L) return(NULL)
    step <- sample(c(0.5, 1, 2, 5), 1)
    risk_time <- if (stats::runif(1) < 0.2) 0 else seq(0, max(time), by = step)
    list(curve = data.frame(time = time, survival = survival),
         at_risk = data.frame(time = risk_time, n = vapply(risk_time, \(u) sum(t >= u), 1)),
         events = if (stats::runif(1) < 0.4) min(n, max(0, sum(event) + sample(-3:3, 1))))
  }
  random_class <- character(0)
  random_ok <- logical(0)
  for (seed in 1:1000) {
    r <- random_curve(seed)
    if (is.null(r)) next
    r <- guyot_check(r$curve, r$at_risk, r$events)
    random_class <- c(random_class, r$class)
    random_ok <- c(random_ok, r$ok)
  }
  random_rows <- do.call(rbind, lapply(unique(random_class), function(class) {
    in_class <- random_class == class
    compare("Guyot", survhe$version, "Random curves",
            paste0("Guyot's code ", class, ": ",
                   if (class == "finishes with valid counts") "curves that differ"
                   else "curves PExEasy rebuilds with people missing or counts below 0",
                   ", of ", sum(in_class)), "",
            sum(in_class & !random_ok), 0, 0)
  }))

  # The Bonner trial's published results (Guyot et al., Table 3).
  bonner_ipd <- lapply(names(bonner_arms), function(arm) {
    cbind(suppressWarnings(pex_reconstruct_ipd(bonner_curve(arm), bonner_risk(arm))), arm = arm)
  })
  published <- list(radio = c(0.55, 0.41, 0.34, 14.9), radioplus = c(0.63, 0.50, 0.47, 24.4))
  published_rows <- lapply(bonner_ipd, function(x) {
    arm <- x$arm[1]
    fit <- survival::survfit(survival::Surv(time, event) ~ 1, data = x)
    rbind(
      compare("Guyot published", "Guyot et al. (2012)", "Bonner trial, locoregional control",
              paste("survival at", 1:3, c("year", "years", "years")), bonner_arms[[arm]],
              summary(fit, times = c(12, 24, 36))$surv, published[[arm]][1:3], 0.01544),
      compare("Guyot published", "Guyot et al. (2012)", "Bonner trial, locoregional control",
              "log of the median, in months", bonner_arms[[arm]],
              log(unname(summary(fit)$table["median"])), log(published[[arm]][4]), 0.036))
  })
  both <- do.call(rbind, bonner_ipd)
  both$arm <- factor(both$arm, names(bonner_arms))
  cox <- survival::coxph(survival::Surv(time, event) ~ arm, data = both)
  published_rows[[3]] <- compare("Guyot published", "Guyot et al. (2012)",
                                 "Bonner trial, locoregional control", "log of the hazard ratio",
                                 "Radiotherapy and cetuximab vs radiotherapy",
                                 unname(stats::coef(cox)), log(0.68), 0.122)

  # bc's rebuilt data (numbers at risk each year and the total of events)
  # against bc's own Kaplan-Meier curves, medians and hazard ratios.
  surv_at <- function(km, t) c(1, km$survival)[findInterval(t, km$time) + 1L]
  trip_source <- paste0(version_of("flexsurv"), ", bc data")
  bc_rebuilt <- lapply(names(bc_digitized), function(g) {
    b <- bc_digitized[[g]]
    # Medium's events before year 7 already pass its total, with a warning.
    cbind(suppressWarnings(pex_reconstruct_ipd(b$curve, b$at_risk, sum(b$data$censrec))),
          group = g)
  })
  trip_rows <- lapply(seq_along(bc_rebuilt), function(i) {
    x <- bc_rebuilt[[i]]
    d <- bc_digitized[[i]]$data
    g <- x$group[1]
    median_of <- function(time, event) {
      unname(summary(survival::survfit(survival::Surv(time, event) ~ 1))$table["median"])
    }
    m <- c(median_of(x$time, x$event), median_of(d$recyrs, d$censrec))
    rbind(
      compare("Guyot round trip", trip_source, "Data rebuilt from bc's digitized curves",
              paste("survival at", 1:6, c("year", rep("years", 5))), g,
              surv_at(.pex_kaplan_meier(x$time, x$event), 1:6),
              surv_at(.pex_kaplan_meier(d$recyrs, d$censrec), 1:6), 0.01544),
      if (all(is.finite(m))) {
        compare("Guyot round trip", trip_source, "Data rebuilt from bc's digitized curves",
                "log of the median, in years", g, log(m[1]), log(m[2]), 0.036)
      })
  })
  rebuilt <- do.call(rbind, bc_rebuilt)
  rebuilt$group <- factor(rebuilt$group, levels(bc$group))
  hr_rebuilt <- stats::coef(survival::coxph(survival::Surv(time, event) ~ group, data = rebuilt))
  hr_bc <- stats::coef(survival::coxph(survival::Surv(recyrs, censrec) ~ group, data = bc))
  trip_rows[[length(trip_rows) + 1L]] <- compare(
    "Guyot round trip", trip_source, "Data rebuilt from bc's digitized curves",
    "log of the hazard ratio", paste(levels(bc$group)[-1], "vs Good"),
    unname(hr_rebuilt), unname(hr_bc), 0.122)

  checks$guyot <- do.call(rbind, c(code_rows, list(random_rows), published_rows, trip_rows))
}

# PSA samples from other models are made into PSAs by pex_psa() (D137), the
# columns in the order of `strategies`.
ceac_rows <- function(source, model, ours, probability, allowed = 1e-12) {
  compare("CEAC and EVPI", source, model,
          paste0("probability most cost-effective, WTP ",
                 format(ours$wtp, big.mark = ",", scientific = FALSE)),
          ours$strategy, ours$prob, probability, allowed)
}
evpi_rows <- function(source, model, ours, evpi, allowed = exact(evpi)) {
  compare("CEAC and EVPI", source, model,
          paste0("EVPI per person, WTP ",
                 format(ours$wtp, big.mark = ",", scientific = FALSE)),
          "", ours$evpi, evpi, allowed)
}
# Which strategy has the highest expected net benefit at each WTP, as an index.
optimal_index <- function(ours) {
  vapply(split(ours$optimal, ours$wtp), which, integer(1), USE.NAMES = FALSE)
}
frontier_quantity <- "acceptability frontier: WTP values with the same optimal strategy"

# dampack ------------------------------------------------------------------------

if (has("dampack")) {
  dampack_source <- version_of("dampack")
  env <- new.env()
  utils::data("hund_strat", "example_psa", "example_psa_obj", package = "dampack",
              envir = env)

  # dampack's example of 100 strategies with strong and extended dominance.
  hund <- env$hund_strat
  theirs <- dampack::calculate_icers(hund$Cost, hund$QALYs, as.character(hund$Strategy))
  ours <- pex_icer(hund$Cost, hund$QALYs, as.character(hund$Strategy))
  ours <- ours[match(as.character(theirs$Strategy), ours$strategy), ]
  as_dampack <- c(reference = "ND", frontier = "ND", dominated = "D",
                  "extendedly dominated" = "ED")
  with_icer <- !is.na(theirs$ICER)
  checks$dampack_icers <- rbind(
    compare("incremental analysis", dampack_source, "hund_strat, 100 strategies",
            "strategies with the same status", "all",
            sum(as_dampack[ours$status] == theirs$Status), nrow(theirs), 0),
    compare("incremental analysis", dampack_source, "hund_strat, 100 strategies",
            "ICER", ours$strategy[with_icer], ours$icer[with_icer],
            theirs$ICER[with_icer], exact(theirs$ICER[with_icer]))
  )

  # dampack's vignette "Basic Cost Effectiveness Analysis" runs
  # calculate_icers() on an example of HIV screening strategies, whose
  # numbers are read from the vignette's code, and on the mean costs and
  # effects of a PSA of C. difficile strategies (psa_cdiff); the vignette
  # "Probabilistic Sensitivity Analysis: Analysis" does the same with the
  # means of example_psa.
  cea_env <- new.env(parent = asNamespace("dampack"))
  for (e in parse(system.file("doc", "basic_cea.R", package = "dampack"))) {
    if (is.call(e) && identical(e[[1L]], as.name("<-")) &&
        startsWith(deparse(e[[2L]]), "v_hiv_")) eval(e, cea_env)
  }
  utils::data("psa_cdiff", package = "dampack", envir = env)
  icer_rows <- function(model, cost, effect, strategies) {
    theirs <- dampack::calculate_icers(cost, effect, strategies)
    ours <- pex_icer(cost, effect, strategies)
    ours <- ours[match(as.character(theirs$Strategy), ours$strategy), ]
    on <- !is.na(theirs$ICER)
    rbind(
      compare("incremental analysis", dampack_source, model,
              "strategies with the same status", "all",
              sum(as_dampack[ours$status] == theirs$Status), nrow(theirs), 0),
      compare("incremental analysis", dampack_source, model, "incremental cost",
              ours$strategy[on], ours$inc_cost[on], theirs$Inc_Cost[on],
              exact(theirs$Inc_Cost[on])),
      compare("incremental analysis", dampack_source, model, "incremental effect",
              ours$strategy[on], ours$inc_effect[on], theirs$Inc_Effect[on],
              exact(theirs$Inc_Effect[on])),
      compare("incremental analysis", dampack_source, model, "ICER", ours$strategy[on],
              ours$icer[on], theirs$ICER[on], exact(theirs$ICER[on])))
  }
  cdiff <- summary(env$psa_cdiff)
  psa_means <- summary(env$example_psa_obj)
  checks$dampack_basic_cea <- rbind(
    icer_rows("HIV screening, dampack's basic cost-effectiveness analysis vignette",
              cea_env$v_hiv_costs, cea_env$v_hiv_qalys, cea_env$v_hiv_strat_names),
    icer_rows("psa_cdiff means, dampack's basic cost-effectiveness analysis vignette",
              cdiff$meanCost, cdiff$meanEffect, cdiff$Strategy),
    icer_rows("example_psa means, dampack's PSA analysis vignette",
              psa_means$meanCost, psa_means$meanEffect, psa_means$Strategy))

  # dampack's ceac() and calc_evpi() pick each sample's best strategy with
  # max.col(), which treats net benefits within 1e-5 of the largest absolute
  # one as tied and breaks such ties at random. PExEasy (and BCEA) take the
  # exact maximum, so the results can differ in those samples only, by at
  # most their share of the samples (CEAC) and 1e-5 of the net benefit
  # (EVPI). The allowed differences count them.
  near_ties <- function(psa, w) {
    nmb <- w * psa$qaly - psa$cost
    top <- t(apply(nmb, 1, sort, decreasing = TRUE))[, 1:2]
    scale <- apply(abs(nmb), 1, max)
    c(share = mean(top[, 1] - top[, 2] <= 1e-5 * scale),
      evpi = sum(scale[top[, 1] - top[, 2] <= 1e-5 * scale]) * 1e-5 / nrow(nmb))
  }

  # dampack's example PSA (3 strategies, 10,000 samples) and a PExEasy PSA
  # of the Sick-Sicker model, through dampack's ceac() and calc_evpi().
  dampack_psa_rows <- function(model, psa_obj, wtp) {
    psa <- pex_psa(psa_obj$cost, psa_obj$effectiveness, strategies = psa_obj$strategies)
    ours <- pex_ceac(psa, wtp)
    theirs <- dampack::ceac(wtp, psa_obj)
    theirs <- theirs[order(theirs$WTP, match(theirs$Strategy, psa_obj$strategies)), ]
    theirs_best <- vapply(split(theirs$On_Frontier, theirs$WTP), which, integer(1),
                          USE.NAMES = FALSE)
    ties <- vapply(wtp, near_ties, numeric(2), psa = psa)
    evpi <- dampack::calc_evpi(psa_obj, wtp)$EVPI
    rbind(
      ceac_rows(dampack_source, model, ours, theirs$Proportion,
                1e-12 + rep(ties["share", ], each = length(psa$strategies))),
      compare("CEAC and EVPI", dampack_source, model, frontier_quantity, "all",
              sum(optimal_index(ours) == theirs_best), length(wtp), 0),
      evpi_rows(dampack_source, model, pex_evpi(psa, wtp), evpi,
                exact(evpi) + ties["evpi", ])
    )
  }
  ss_psa <- pex_run_psa(pex_example("sick_sicker"), n_sim = 1000, seed = 12345)
  ss_obj <- dampack::make_psa_obj(cost = as.data.frame(ss_psa$cost),
                                  effectiveness = as.data.frame(ss_psa$qaly),
                                  parameters = as.data.frame(ss_psa$params),
                                  strategies = ss_psa$strategies)
  ss_wtp <- seq(0, 200000, by = 25000)
  checks$dampack_psa <- rbind(
    dampack_psa_rows("example_psa_obj, 3 strategies", env$example_psa_obj,
                     env$example_psa$wtp),
    dampack_psa_rows("Sick-Sicker, PExEasy PSA (1,000)", ss_obj, ss_wtp)
  )

  # Expected loss curves through dampack's calc_exp_loss(), which also takes
  # each sample's best strategy with max.col(): the losses can differ in the
  # near-tie samples only, by at most what the EVPI can.
  dampack_loss_rows <- function(model, psa_obj, wtp) {
    psa <- pex_psa(psa_obj$cost, psa_obj$effectiveness, strategies = psa_obj$strategies)
    ours <- pex_expected_loss(psa, wtp)
    theirs <- dampack::calc_exp_loss(psa_obj, wtp)
    theirs <- theirs[order(theirs$WTP, match(theirs$Strategy, psa_obj$strategies)), ]
    theirs_best <- vapply(split(theirs$On_Frontier, theirs$WTP), which, integer(1),
                          USE.NAMES = FALSE)
    ties <- vapply(wtp, near_ties, numeric(2), psa = psa)["evpi", ]
    rbind(
      compare("expected loss", dampack_source, model,
              paste0("expected loss per person, WTP ",
                     format(ours$wtp, big.mark = ",", scientific = FALSE)),
              ours$strategy, ours$loss, theirs$Expected_Loss,
              exact(theirs$Expected_Loss) + rep(ties, each = length(psa$strategies))),
      compare("expected loss", dampack_source, model,
              "WTP values with the same strategy of lowest expected loss", "all",
              sum(optimal_index(ours) == theirs_best), length(wtp), 0)
    )
  }
  checks$dampack_loss <- rbind(
    dampack_loss_rows("example_psa_obj, 3 strategies", env$example_psa_obj,
                      env$example_psa$wtp),
    dampack_loss_rows("Sick-Sicker, PExEasy PSA (1,000)", ss_obj, ss_wtp)
  )

  # dampack's vignette "Deterministic Sensitivity Analysis: Generation": its
  # Sick-Sicker model, run unchanged through run_owsa_det() (four parameters,
  # 100 values each) and run_twsa_det() (a 50 x 50 grid), against the same
  # model in PExEasy through pex_run_dsa(), pex_threshold() and
  # pex_twoway(). The vignette's simulate_strategies() passes c_S2 and u_S2
  # as the Sick state's values and c_S1 and u_S1 as the Sicker state's,
  # except where a strategy sets them (Treatment_A: the Sick utility and both
  # costs; Treatment_B: both costs); the PExEasy model does the same.
  # dampack's life years also count the cohort at time 0, undiscounted: one
  # more than PExEasy's. The code runs in a child of dampack's namespace, so
  # that its library() call, skipped, attaches nothing.
  dsa_env <- new.env(parent = asNamespace("dampack"))
  for (e in parse(system.file("doc", "dsa_generation.R", package = "dampack"))) {
    skip <- is.call(e) && as.character(e[[1L]])[1L] %in% c("library", "plot", "owsa_opt_strat")
    if (!skip) eval(e, dsa_env)
  }
  dsa_strategies <- c("No_Treatment", "Treatment_A", "Treatment_B")
  dsa_range <- dsa_env$my_owsa_params_range
  dsa_base <- dsa_env$my_params_basecase
  dsa_names <- c("p_HS1", "p_S1H", "p_S1S2", "r_HD", "hr_S1D", "hr_S2D", "hr_S1S2_trtB",
                 "c_H", "c_S1", "c_S2", "c_D", "c_trtA", "c_trtB", "u_H", "u_S1", "u_S2",
                 "u_D", "u_trtA")
  dsa_tr <- function(strategy, s1s2) {
    data.frame(strategy = strategy,
               from = c("H", "H", "H", "S1", "S1", "S1", "S1", "S2", "S2", "D"),
               to = c("H", "S1", "D", "H", "S1", "S2", "D", "S2", "D", "D"),
               expression = c("C", "(1 - p_HD) * p_HS1", "p_HD", "(1 - p_S1D) * p_S1H", "C",
                              paste0("(1 - p_S1D) * ", s1s2), "p_S1D", "C", "p_S2D", "1"))
  }
  dsa_sv <- function(strategy, cost, utility) {
    data.frame(strategy = strategy, state = rep(c("H", "S1", "S2", "D"), 2),
               value = rep(c("cost", "utility"), each = 4), expression = c(cost, utility))
  }
  dsa_label <- "Sick-Sicker, dampack's deterministic sensitivity analysis vignette"
  dsa_model <- pex_model(
    name = dsa_label,
    settings = pex_settings(cycle_length = 1, n_cycles = dsa_base$n_cycles,
                            discount_costs = dsa_base$r_disc, discount_effects = dsa_base$r_disc,
                            correction = "end", discount_timing = "end", wtp = 100000,
                            comparator = "No_Treatment"),
    states = data.frame(name = c("H", "S1", "S2", "D"), initial = dsa_base$v_s_init,
                        dead = c(FALSE, FALSE, FALSE, TRUE)),
    strategies = dsa_strategies,
    parameters = data.frame(name = dsa_names, value = unlist(dsa_base[dsa_names]),
                            dsa_low = dsa_range$min[match(dsa_names, dsa_range$pars)],
                            dsa_high = dsa_range$max[match(dsa_names, dsa_range$pars)]),
    calculations = data.frame(
      name = c("p_HD", "p_S1D", "p_S2D", "p_S1S2_trtB"),
      expression = c("1 - exp(-r_HD)", "1 - exp(-hr_S1D * r_HD)", "1 - exp(-hr_S2D * r_HD)",
                     "1 - exp(log(1 - p_S1S2) * hr_S1S2_trtB)")),
    transitions = rbind(dsa_tr("No_Treatment", "p_S1S2"), dsa_tr("Treatment_A", "p_S1S2"),
                        dsa_tr("Treatment_B", "p_S1S2_trtB")),
    state_values = rbind(
      dsa_sv("No_Treatment", c("c_H", "c_S2", "c_S1", "c_D"), c("u_H", "u_S2", "u_S1", "u_D")),
      dsa_sv("Treatment_A", c("c_H", "c_S1 + c_trtA", "c_S2 + c_trtA", "c_D"),
             c("u_H", "u_trtA", "u_S1", "u_D")),
      dsa_sv("Treatment_B", c("c_H", "c_S1 + c_trtB", "c_S2 + c_trtB", "c_D"),
             c("u_H", "u_S2", "u_S1", "u_D"))))

  # The base case.
  dsa_res <- pex_run(dsa_model)$summary
  dsa_theirs <- dsa_env$df_ce[match(dsa_res$strategy, dsa_env$df_ce$Strategy), ]
  dsa_nmb <- 100000 * dsa_res$qaly - dsa_res$cost
  dsa_ly <- dsa_res$ly + 1
  checks$dampack_dsa_base <- rbind(
    compare("sensitivity analysis", dampack_source, dsa_label, "cost", dsa_res$strategy,
            dsa_res$cost, dsa_theirs$Cost, exact(dsa_theirs$Cost)),
    compare("sensitivity analysis", dampack_source, dsa_label, "QALYs", dsa_res$strategy,
            dsa_res$qaly, dsa_theirs$QALY, exact(dsa_theirs$QALY)),
    compare("sensitivity analysis", dampack_source, dsa_label, "life years, plus 1 for time 0",
            dsa_res$strategy, dsa_ly, dsa_theirs$LY, exact(dsa_theirs$LY)),
    compare("sensitivity analysis", dampack_source, dsa_label,
            "net monetary benefit at 100,000", dsa_res$strategy, dsa_nmb, dsa_theirs$NMB,
            exact(dsa_theirs$NMB)))

  # One-way: both ends of each range (pex_run_dsa()), the INMB at the 100
  # values (pex_threshold(), whose values are dampack's), the optimal
  # strategy at each value and the value where it changes, which dampack
  # places between two of its values (owsa_opt_strat()).
  dsa_oneway <- paste0(dsa_label, ", one-way analyses")
  owsa <- dsa_env$l_owsa_det
  dsa_runs <- pex_run_dsa(dsa_model)$runs
  owsa_end <- function(outcome, parameter, bound, strategy) {
    o <- owsa[[paste0("owsa_", outcome)]]
    o <- o[o$parameter == parameter & o$strategy == strategy, ]
    o$outcome_val[if (bound == "low") which.min(o$param_val) else which.max(o$param_val)]
  }
  owsa_ends <- function(outcome) {
    unname(mapply(owsa_end, outcome, dsa_runs$parameter, dsa_runs$bound, dsa_runs$strategy))
  }
  end_label <- function(what) {
    paste0(what, ", ", dsa_runs$parameter, " = ", vapply(dsa_runs$value, format, ""),
           " (", dsa_runs$bound, ")")
  }
  end_rows <- function(what, ours, outcome) {
    theirs <- owsa_ends(outcome)
    compare("sensitivity analysis", dampack_source, dsa_oneway, end_label(what),
            dsa_runs$strategy, ours, theirs, exact(theirs))
  }
  opt <- as.data.frame(dampack::owsa_opt_strat(owsa$owsa_NMB, return = "data"))
  curve_rows <- lapply(dsa_range$pars, function(p) {
    o <- owsa$owsa_NMB[owsa$owsa_NMB$parameter == p, ]
    values <- sort(unique(o$param_val))
    nmb <- sapply(dsa_strategies, function(s) {
      os <- o[o$strategy == s, ]
      os$outcome_val[match(values, os$param_val)]
    })
    th <- lapply(dsa_strategies[-1], function(s) pex_threshold(dsa_model, p, s, n = 100))
    stopifnot(isTRUE(all.equal(th[[1L]]$curve$value, values, tolerance = 0)))
    inmb <- vapply(th, function(t) t$curve$inmb, numeric(100))
    largest <- vapply(seq_along(th), function(k) {
      max(abs(inmb[, k] - (nmb[, k + 1L] - nmb[, 1L]))) / max(abs(nmb))
    }, numeric(1))
    ours <- dsa_strategies[max.col(cbind(0, inmb), ties.method = "first")]
    theirs <- dsa_strategies[max.col(nmb, ties.method = "first")]
    op <- opt[opt$parameter == p, ]
    op <- op[order(op$pmin), ]
    stopifnot(nrow(op) == 2L)
    switch_at <- pex_threshold(dsa_model, p, as.character(op$strategy[2L]),
                               comparator = as.character(op$strategy[1L]))$thresholds
    stopifnot(length(switch_at) == 1L)
    between <- c(op$pmax[1L], op$pmin[2L])
    rbind(
      compare("sensitivity analysis", dampack_source, dsa_oneway,
              paste0("largest INMB difference at the 100 values of ", p,
                     ", relative to the largest net benefit"),
              paste(dsa_strategies[-1], "vs No_Treatment"), largest, 0, 1e-9),
      compare("sensitivity analysis", dampack_source, dsa_oneway,
              paste0("values of ", p, " (of 100) with the same optimal strategy"), "all",
              sum(ours == theirs), 100, 0),
      compare("sensitivity analysis grid", dampack_source,
              paste0(dsa_label, ", where the optimal strategy changes"),
              paste0("value of ", p, " (dampack: between two of its 100 values)"),
              paste(op$strategy[1L], "to", op$strategy[2L]), switch_at, mean(between),
              diff(between) / 2)
    )
  })
  checks$dampack_dsa_oneway <- rbind(
    end_rows("cost", dsa_runs$cost, "Cost"),
    end_rows("QALYs", dsa_runs$qaly, "QALY"),
    end_rows("life years, plus 1 for time 0", dsa_runs$ly + 1, "LY"),
    end_rows("net monetary benefit at 100,000", 100000 * dsa_runs$qaly - dsa_runs$cost, "NMB"),
    do.call(rbind, curve_rows))

  # Two-way: pex_twoway() on the vignette's 50 x 50 grid.
  dsa_twoway <- paste0(dsa_label, ", two-way analysis")
  twr <- dsa_env$my_twsa_params_range
  tw <- pex_twoway(dsa_model, twr$pars[1L], twr$pars[2L],
                   x_range = c(twr$min[1L], twr$max[1L]),
                   y_range = c(twr$min[2L], twr$max[2L]), n = 50)
  tw_key <- function(x, y) paste(sprintf("%.17g", x), sprintf("%.17g", y))
  tw_theirs <- function(outcome) {
    o <- dsa_env$l_twsa_det[[paste0("twsa_", outcome)]]
    sapply(dsa_strategies, function(s) {
      os <- o[o$strategy == s, ]
      os$outcome_val[match(tw_key(tw$grid$x, tw$grid$y),
                           tw_key(os[[twr$pars[1L]]], os[[twr$pars[2L]]]))]
    })
  }
  tw_ours <- list(Cost = tw$cost[, dsa_strategies], QALY = tw$qaly[, dsa_strategies])
  tw_ours$NMB <- 100000 * tw_ours$QALY - tw_ours$Cost
  tw_ref <- lapply(c(Cost = "Cost", QALY = "QALY", NMB = "NMB"), tw_theirs)
  stopifnot(!anyNA(tw_ref$Cost))
  points <- as.vector(outer(c(1, 25, 50), (c(1, 25, 50) - 1) * 50, `+`))
  point_label <- function(what) {
    paste0(what, " at ", twr$pars[1L], " = ", vapply(tw$grid$x[points], format, ""), ", ",
           twr$pars[2L], " = ", vapply(tw$grid$y[points], format, ""))
  }
  point_rows <- function(what, outcome) {
    compare("sensitivity analysis", dampack_source, dsa_twoway,
            rep(point_label(what), each = 3), dsa_strategies,
            as.vector(t(tw_ours[[outcome]][points, ])), as.vector(t(tw_ref[[outcome]][points, ])),
            exact(as.vector(t(tw_ref[[outcome]][points, ]))))
  }
  largest_rows <- function(what, outcome) {
    rel <- apply(abs(tw_ours[[outcome]] - tw_ref[[outcome]]) /
                   pmax(1, abs(tw_ref[[outcome]])), 2, max)
    compare("sensitivity analysis", dampack_source, dsa_twoway,
            paste("largest relative difference of", what, "over the 2,500 values"),
            dsa_strategies, unname(rel), 0, 1e-9)
  }
  tw_best <- dsa_strategies[max.col(tw_ref$NMB, ties.method = "first")]
  checks$dampack_dsa_twoway <- rbind(
    point_rows("cost", "Cost"),
    point_rows("QALYs", "QALY"),
    largest_rows("cost", "Cost"),
    largest_rows("QALYs", "QALY"),
    largest_rows("net monetary benefit", "NMB"),
    compare("sensitivity analysis", dampack_source, dsa_twoway,
            "values (of 2,500) with the same optimal strategy", "all",
            sum(tw$grid$optimal == tw_best), 2500, 0))

  # dampack's vignette "Probabilistic Sensitivity Analysis: Generation" draws
  # 100 samples of 15 parameters with gen_psa_samp() and runs the model of the
  # vignette above on each with run_psa(), which replaces only the parameters
  # its base case names: its draws of hr_S1, hr_S2 and u_TrtA, which the model
  # reads as hr_S1D, hr_S2D and u_trtA, change nothing. PExEasy's PSA runs on
  # the same draws, the base case's columns as a set of samples, which a PSA
  # of as many samples takes in order, so each sample's results agree. The
  # vignette's beta, gamma and log-normal distributions, given to PExEasy by
  # a value (the mean; the median of the log-normal) and a standard error,
  # have the same quantiles as dampack's; its truncated normal, the
  # utilities', has no counterpart in PExEasy. The vignette's code runs
  # after set.seed(2026); dampack's ceac() breaks near-ties at random. The
  # session's random numbers are restored after both, and after PExEasy's
  # PSA, which sets its seed.
  gen_label <- "Sick-Sicker, dampack's PSA generation vignette"
  gen <- local({
    had_seed <- exists(".Random.seed", envir = globalenv(), inherits = FALSE)
    old_seed <- if (had_seed) get(".Random.seed", envir = globalenv())
    on.exit({
      if (had_seed) assign(".Random.seed", old_seed, envir = globalenv())
      else rm(".Random.seed", envir = globalenv())
    })
    env <- new.env(parent = asNamespace("dampack"))
    set.seed(2026)
    for (e in parse(system.file("doc", "psa_generation.R", package = "dampack"))) {
      if (!(is.call(e) && identical(e[[1L]], as.name("library")))) eval(e, env)
    }
    same_code <- function(f) identical(deparse(env[[f]]), deparse(dsa_env[[f]]))
    if (!identical(env$my_params_basecase, dsa_base) ||
        !all(vapply(c("run_sick_sicker_model", "simulate_strategies"), same_code, TRUE))) {
      stop("dampack's PSA generation vignette no longer runs the model of its deterministic ",
           "sensitivity analysis vignette.", call. = FALSE)
    }
    samples <- env$my_psa_params
    read <- intersect(names(samples), names(dsa_base))
    list(env = env,
         psa = pex_run_psa(pex_set_samples(dsa_model, samples[read], "dampack"),
                           n_sim = nrow(samples), seed = 1),
         ceac = dampack::ceac(100000, env$cea_psa))
  })
  gen_env <- gen$env
  gen_psa <- gen$psa
  gen_out <- gen_env$psa_output
  gen_theirs <- lapply(list(cost = gen_out$Cost, qaly = gen_out$QALY, ly = gen_out$LY,
                            nmb = gen_out$NMB),
                       \(o) as.matrix(o$other_outcome)[, dsa_strategies])
  gen_ours <- list(cost = gen_psa$cost[, dsa_strategies], qaly = gen_psa$qaly[, dsa_strategies],
                   ly = gen_psa$ly[, dsa_strategies] + 1)
  gen_ours$nmb <- 100000 * gen_ours$qaly - gen_ours$cost
  gen_mean_rows <- function(what, outcome) {
    theirs <- colMeans(gen_theirs[[outcome]])
    compare("dampack PSA generation", dampack_source, gen_label, paste("mean", what),
            dsa_strategies, unname(colMeans(gen_ours[[outcome]])), unname(theirs),
            exact(unname(theirs)))
  }
  # Each strategy's sample with the largest relative difference: if it agrees,
  # every sample does.
  gen_worst_rows <- function(what, outcome) {
    theirs <- gen_theirs[[outcome]]
    relative <- abs(gen_ours[[outcome]] - theirs) / pmax(1, abs(theirs))
    k <- cbind(apply(relative, 2, which.max), seq_along(dsa_strategies))
    compare("dampack PSA generation", dampack_source, gen_label,
            paste(what, "of the sample that differs most"), dsa_strategies,
            gen_ours[[outcome]][k], gen_theirs[[outcome]][k], exact(gen_theirs[[outcome]][k]))
  }
  gen_ceac <- gen$ceac
  gen_ceac_ours <- pex_ceac(gen_psa, wtp = 100000)

  # The distributions: beta "a, b" has the mean a / (a + b), gamma "shape,
  # scale" the mean shape * scale, each with its standard deviation as the
  # standard error; log-normal "mean, sd" has the median
  # mean / sqrt(1 + cv^2) and the standard error of its log
  # sqrt(log(1 + cv^2)), cv = sd / mean, which are the exp(meanlog) and
  # sdlog of dampack's lnorm_params().
  # pex_dsa_fill_ranges() gives their 2.5% and 97.5% quantiles, on a copy of
  # the model that also has hr_S1 and hr_S2, as the vignette names them.
  gen_types <- c(beta = "a, b", gamma = "shape, scale", "log-normal" = "mean, sd")
  gen_i <- which(gen_env$my_dists %in% names(gen_types))
  if (!identical(unname(gen_types[gen_env$my_dists[gen_i]]),
                 gen_env$my_parameterization_types[gen_i])) {
    stop("dampack's PSA generation vignette gives its beta, gamma or log-normal ",
         "distributions by other parameters.", call. = FALSE)
  }
  gen_q <- c(0.025, 0.975)
  gen_dists <- lapply(gen_i, function(i) {
    p <- gen_env$my_dists_params[[i]]
    cv <- p[2] / p[1]
    switch(gen_env$my_dists[i],
           beta = list(dist = "beta", value = p[1] / sum(p),
                       se = sqrt(prod(p) / (sum(p)^2 * (sum(p) + 1))),
                       q = stats::qbeta(gen_q, p[1], p[2])),
           gamma = list(dist = "gamma", value = prod(p), se = sqrt(p[1]) * p[2],
                        q = stats::qgamma(gen_q, shape = p[1], scale = p[2])),
           "log-normal" = list(dist = "lognormal", value = p[1] / sqrt(1 + cv^2),
                               se = sqrt(log(1 + cv^2)),
                               q = do.call(stats::qlnorm,
                                           c(list(gen_q), unname(dampack::lnorm_params(
                                             p[1], p[2]^2))))))
  })
  gen_names <- gen_env$my_params[gen_i]
  gen_dist_model <- dsa_model
  gen_dist_model$parameters <- rbind(
    dsa_model$parameters[!dsa_model$parameters$name %in% gen_names, ],
    .pex_df(data.frame(name = gen_names, description = "",
                       value = vapply(gen_dists, `[[`, 0, "value"),
                       dist = vapply(gen_dists, `[[`, "", "dist"),
                       se = vapply(gen_dists, `[[`, 0, "se"), min = NA, max = NA,
                       dsa_low = NA, dsa_high = NA), "parameters"))
  gen_filled <- pex_dsa_fill_ranges(gen_dist_model, overwrite = TRUE)$parameters
  gen_filled <- gen_filled[match(gen_names, gen_filled$name), ]
  gen_dist_text <- paste0(gen_env$my_dists[gen_i], " (",
                          gen_env$my_parameterization_types[gen_i], " = ",
                          vapply(gen_env$my_dists_params[gen_i], paste, "", collapse = ", "),
                          ")")
  gen_q_theirs <- as.vector(vapply(gen_dists, `[[`, numeric(2), "q"))
  checks$dampack_psa_generation <- rbind(
    gen_mean_rows("cost", "cost"),
    gen_mean_rows("QALYs", "qaly"),
    gen_mean_rows("life years, plus 1 for time 0", "ly"),
    gen_mean_rows("net monetary benefit at 100,000", "nmb"),
    gen_worst_rows("cost", "cost"),
    gen_worst_rows("QALYs", "qaly"),
    gen_worst_rows("life years (plus 1)", "ly"),
    gen_worst_rows("net monetary benefit", "nmb"),
    compare("dampack PSA generation", dampack_source, gen_label,
            "probability of being optimal at 100,000", dsa_strategies,
            gen_ceac_ours$prob[match(dsa_strategies, gen_ceac_ours$strategy)],
            gen_ceac$Proportion[match(dsa_strategies, as.character(gen_ceac$Strategy))],
            1e-12),
    compare("dampack PSA generation", dampack_source, paste0(gen_label, ", distributions"),
            paste0(c("2.5%", "97.5%"), " quantile of ", rep(gen_dist_text, each = 2)),
            rep(gen_names, each = 2), as.vector(rbind(gen_filled$dsa_low, gen_filled$dsa_high)),
            gen_q_theirs, exact(gen_q_theirs)))

  # dampack's vignette "Value of Information" on the same example PSA: the
  # EVPPI of the probabilities that surgery and chemotherapy fail, which
  # calc_evppi() fits for each strategy by mgcv's s() of each parameter with
  # k = 3 and their ti() interaction, and pex_evppi() by the tensor product
  # of their cubic regression splines (D69); and the EVSI of a study of n
  # people for each, which calc_evsi() approximates by shrinking that
  # regression towards its mean by sqrt(n / (n + n0)) (Jalal and
  # Alarid-Escudero 2018) and pex_evsi() estimates from the study's
  # simulated data ("trial_binary"). For a beta prior and binomial data the
  # shrinking is exact for the variance of the posterior mean when n0 is the
  # prior's a + b, here about 100 by the samples' moments; the vignette's n0
  # of 50, the EVSI of parameters with about twice the variance, is not
  # compared, but it must lie beyond the allowed difference. The regressions
  # differ, so each estimate is allowed two of PExEasy's standard errors
  # (D108).
  voi_label <- "example_psa, dampack's value of information vignette"
  psa_big <- dampack::make_psa_obj(env$example_psa$cost, env$example_psa$effectiveness,
                                   env$example_psa$parameters, env$example_psa$strategies)
  ours_psa <- pex_psa(env$example_psa$cost, env$example_psa$effectiveness,
                      env$example_psa$parameters, strategies = env$example_psa$strategies,
                      seed = 1)
  voi_pars <- c("pFailSurg", "pFailChemo")
  voi_wtp <- c(5e4, 1e5, 2e5, 3e5)
  theirs <- dampack::calc_evppi(psa = psa_big, wtp = voi_wtp, params = voi_pars,
                                outcome = "nmb", type = "gam", k = 3, pop = 1,
                                progress = FALSE)$df_evppi
  ours <- do.call(rbind, lapply(voi_wtp, function(w) {
    pex_evppi(ours_psa, wtp = w, parameters = list(voi_pars), se = TRUE)
  }))
  prior_n <- vapply(voi_pars, function(p) {
    x <- env$example_psa$parameters[[p]]
    mean(x) * (1 - mean(x)) / stats::var(x) - 1
  }, numeric(1))
  voi_n <- seq(10, 200, by = 10)
  ga <- dampack::calc_evsi(psa = psa_big, wtp = 5e4, params = voi_pars, outcome = "nmb",
                           k = 3, n = voi_n, n0 = prior_n, pop = 1, progress = FALSE)$df_evsi
  study <- pex_evsi(ours_psa, voi_pars, "trial_binary", n = voi_n, wtp = 5e4, se = TRUE)
  vignette_ga <- dampack::calc_evsi(psa = psa_big, wtp = 5e4, params = voi_pars,
                                    outcome = "nmb", k = 3, n = voi_n, n0 = 50, pop = 1,
                                    progress = FALSE)$df_evsi
  if (any(abs(vignette_ga$EVSI[match(study$n, vignette_ga$n)] - study$evsi) <=
          2 * study$se)) {
    stop("dampack's EVSI with the vignette's n0 of 50 is within two standard errors of ",
         "PExEasy's, so the check cannot tell n0 from a + b.", call. = FALSE)
  }
  checks$dampack_voi <- rbind(
    compare("dampack value of information", dampack_source, voi_label,
            paste0("EVPPI per person, WTP ",
                   format(voi_wtp, big.mark = ",", scientific = FALSE, trim = TRUE),
                   ": pFailSurg, pFailChemo"),
            ours$parameter, ours$evppi, theirs$EVPPI[match(voi_wtp, theirs$WTP)], 2 * ours$se),
    compare("dampack value of information", dampack_source, voi_label,
            paste0("EVSI per person, WTP 50,000: trial_binary (pFailSurg, pFailChemo); ",
                   "Gaussian approximation, n0 = a + b (",
                   paste(sprintf("%.1f", prior_n), collapse = ", "), ")"),
            format(study$n, trim = TRUE), study$evsi, ga$EVSI[match(study$n, ga$n)],
            2 * study$se)
  )
}

# BCEA ---------------------------------------------------------------------------

if (has("BCEA")) {
  bcea_source <- version_of("BCEA")
  bcea_rows <- function(model, cost, effect, strategies, wtp) {
    he <- BCEA::bcea(effect, cost, ref = 1, interventions = strategies, k = wtp)
    he <- BCEA::multi.ce(he)
    psa <- pex_psa(cost, effect, strategies = strategies)
    ours <- pex_ceac(psa, wtp)
    rbind(
      # p_best_overall: probability that each strategy has the highest net
      # benefit, one row per WTP (ours: one row per WTP and strategy).
      ceac_rows(bcea_source, model, ours, as.vector(t(he$p_best_overall))),
      compare("CEAC and EVPI", bcea_source, model, frontier_quantity, "all",
              sum(optimal_index(ours) == he$best), length(wtp), 0),
      evpi_rows(bcea_source, model, pex_evpi(psa, wtp), he$evi)
    )
  }
  env <- new.env()
  utils::data("Smoking", package = "BCEA", envir = env)
  hiv_psa <- pex_run_psa(pex_example("hiv"), n_sim = 1000, seed = 12345)
  checks$bcea <- rbind(
    bcea_rows("Smoking cessation, 4 strategies", env$cost, env$eff, env$treats,
              seq(0, 500, by = 50)),
    bcea_rows("HIV, PExEasy PSA (1,000)", hiv_psa$cost, hiv_psa$ly,
              hiv_psa$strategies, seq(0, 20000, by = 2000))
  )
}

# mgcv: EVPPI -----------------------------------------------------------------------

# pex_evppi() fits, in base R, the regression that voi, BCEA and dampack fit
# with mgcv. The same regression with mgcv: for each strategy against the
# comparator, mgcv's cubic regression spline with PExEasy's knots and GCV
# with gamma = 1.4, or the straight line when its GCV score is lower. Where
# the score is flat near the straight line, mgcv penalises the line slightly
# (rounding in its penalty), so its search can stop at a slightly different
# fit; an EVPPI that rests on a few samples in a tail then moves by up to
# about 1%, which is the allowed difference.
if (has("mgcv")) {
  mgcv_source <- version_of("mgcv")
  mgcv_evppi <- function(psa, wtp, par) {
    nmb <- wtp * psa$qaly - psa$cost
    ic <- match(.pex_comparator(psa$model), psa$strategies)
    inb <- nmb[, -ic, drop = FALSE] - nmb[, ic]
    x <- psa$params[, par]
    n <- length(x)
    ux <- sort(unique(x))
    if (length(ux) < 4) return(0)
    knots <- ux[unique(round(seq(1, length(ux), length.out = min(10, length(ux)))))]
    fits <- vapply(seq_len(ncol(inb)), function(d) {
      y <- inb[, d]
      spline <- mgcv::gam(y ~ s(x, bs = "cr", k = length(knots)), knots = list(x = knots),
                          method = "GCV.Cp", gamma = 1.4)
      line <- stats::lm.fit(cbind(1, x), y)
      gcv_line <- n * sum(line$residuals^2) / (n - 1.4 * 2)^2
      if (gcv_line <= spline$gcv.ubre) line$fitted.values else as.vector(stats::fitted(spline))
    }, numeric(n))
    g <- cbind(0, fits)
    max(mean(apply(g, 1, max)) - max(colMeans(g)), 0)
  }
  evppi_rows <- function(example, label, n_sim, wtp = NULL) {
    m <- pex_example(example)
    psa <- pex_run_psa(m, n_sim = n_sim, seed = 12345)
    ours <- pex_evppi(psa, wtp = wtp)
    reference <- vapply(ours$parameter, function(p) mgcv_evppi(psa, attr(ours, "wtp"), p),
                        numeric(1))
    compare("EVPPI", mgcv_source, label,
            paste0("EVPPI per person, WTP ",
                   format(attr(ours, "wtp"), big.mark = ",", scientific = FALSE)),
            ours$parameter, ours$evppi, reference,
            0.01 * reference + exact(attr(ours, "evpi")))
  }
  checks$evppi <- rbind(
    evppi_rows("hiv", "HIV, PExEasy PSA (5,000)", 5000),
    # Near its ICER of 2,199 per QALY, where the decision is uncertain; at the
    # model's threshold of 20,000 only one parameter has an EVPPI above 0.
    evppi_rows("thr", "Total hip replacement, PExEasy PSA (5,000)", 5000, wtp = 2200),
    evppi_rows("sick_sicker", "Sick-Sicker, PExEasy PSA (5,000)", 5000)
  )

  # Groups of parameters: mgcv's tensor product of the parameters' cubic
  # regression splines, te(..., bs = "cr"), with PExEasy's knots (five per
  # parameter, four for four parameters, as in voi) and GCV with gamma = 1.4.
  # Each model is checked near its ICER, where the decision is uncertain and
  # the EVPPI comes from many samples. At the same penalties the GCV scores
  # agree to about 1e-7, but with a penalty per parameter the score can have
  # several local minima, and the two searches can stop at different ones; the
  # allowed difference is 1% of the EVPPI, as for one parameter.
  mgcv_group_evppi <- function(psa, wtp, pars) {
    nmb <- wtp * psa$qaly - psa$cost
    ic <- match(.pex_comparator(psa$model), psa$strategies)
    inb <- nmb[, -ic, drop = FALSE] - nmb[, ic]
    k <- .pex_group_knots(length(pars))
    data <- as.data.frame(psa$params[, pars])
    knots <- lapply(data, function(x) {
      ux <- sort(unique(x))
      ux[unique(round(seq(1, length(ux), length.out = k)))]
    })
    smooth <- stats::as.formula(paste0("y ~ te(", paste(pars, collapse = ", "),
                                       ", bs = \"cr\", k = ", k, ")"))
    fits <- vapply(seq_len(ncol(inb)), function(d) {
      data$y <- inb[, d]
      as.vector(stats::fitted(mgcv::gam(smooth, data = data, knots = knots,
                                        method = "GCV.Cp", gamma = 1.4)))
    }, numeric(nrow(inb)))
    g <- cbind(0, fits)
    max(mean(apply(g, 1, max)) - max(colMeans(g)), 0)
  }
  group_rows <- function(example, label, groups, wtp = NULL) {
    psa <- pex_run_psa(pex_example(example), n_sim = 5000, seed = 12345)
    ours <- pex_evppi(psa, wtp = wtp, parameters = groups)
    reference <- vapply(groups[ours$parameter], function(pars) {
      mgcv_group_evppi(psa, attr(ours, "wtp"), pars)
    }, numeric(1))
    compare("EVPPI of groups", mgcv_source, paste0(label, ", groups of parameters"),
            paste0("EVPPI per person, WTP ",
                   format(attr(ours, "wtp"), big.mark = ",", scientific = FALSE),
                   ": ", ours$description),
            ours$parameter, ours$evppi, reference,
            0.01 * reference + exact(attr(ours, "evpi")))
  }
  checks$evppi_groups <- rbind(
    # HIV near its ICER of 6,276 per life year (its QALYs are life years).
    group_rows("hiv", "HIV, PExEasy PSA (5,000)",
               list(`Effect and cost in A` = c("rr_comb", "c_med_A"),
                    `Costs in A, B and C` = c("c_med_A", "c_med_B", "c_med_C"),
                    `Effect and costs` = c("rr_comb", "c_med_A", "c_med_B", "c_med_C")),
               wtp = 6300),
    group_rows("thr", "Total hip replacement, PExEasy PSA (5,000)",
               list(`Revision risk` = c("lngamma", "cons", "lnrrNP1"),
                    Utilities = c("u_successP", "u_revisionTHR", "u_successR"),
                    `Risk and cost of revision` = c("lnrrNP1", "c_revisionTHR")),
               wtp = 2200),
    group_rows("sick_sicker", "Sick-Sicker, PExEasy PSA (5,000)",
               list(Utilities = c("u_S1", "u_S2", "u_trtA"),
                    Costs = c("c_H", "c_S1", "c_S2", "c_trtA"),
                    Treatments = c("c_trtA", "c_trtB")))
  )
}

# voi: EVPPI of groups of five or more ---------------------------------------------

# pex_evppi() estimates a group of five or more parameters by voi's Gaussian
# process regression (its model, priors, optimiser and samples), written with
# Cholesky factors instead of inverses, so the two agree to rounding. voi's
# evppi() fits every sample (it passes no maxSample to gp()), PExEasy the
# first 5,000 at most: 1,000 samples here. Nine parameters take the
# hyperparameters from 250 samples rather than 30 per parameter.
if (has("voi")) {
  voi_source <- version_of("voi")
  gp_rows <- function(example, label, groups, wtp = NULL) {
    psa <- pex_run_psa(pex_example(example), n_sim = 1000, seed = 12345)
    ours <- pex_evppi(psa, wtp = wtp, parameters = groups)
    nmb <- attr(ours, "wtp") * psa$qaly - psa$cost
    ic <- match(.pex_comparator(psa$model), psa$strategies)
    nb <- cbind(nmb[, ic], nmb[, -ic, drop = FALSE])
    reference <- vapply(groups[ours$parameter], function(pars) {
      voi::evppi(nb, as.data.frame(psa$params), pars = list(pars), method = "gp")$evppi
    }, numeric(1))
    compare("EVPPI of groups of five or more", voi_source,
            paste0(label, ", groups of parameters"),
            paste0("EVPPI per person, WTP ",
                   format(attr(ours, "wtp"), big.mark = ",", scientific = FALSE),
                   ": ", ours$description),
            ours$parameter, ours$evppi, reference, exact(reference))
  }
  checks$evppi_gp <- rbind(
    gp_rows("hiv", "HIV, PExEasy PSA (1,000)",
            list(`Effect, costs and transitions from A` =
                   c("rr_comb", "c_med_A", "c_med_B", "c_med_C", "n_AA")),
            wtp = 6300),
    gp_rows("thr", "Total hip replacement, PExEasy PSA (1,000)",
            list(`Revision risk` = c("lngamma", "cons", "ageC", "maleC", "lnrrNP1"),
                 `Revision risk, utilities and cost` =
                   c("lngamma", "cons", "ageC", "maleC", "lnrrNP1", "u_successP",
                     "u_revisionTHR", "u_successR", "c_revisionTHR")),
            wtp = 2200),
    gp_rows("sick_sicker", "Sick-Sicker, PExEasy PSA (1,000)",
            list(`Utilities and treatment costs` =
                   c("u_S1", "u_S2", "u_trtA", "c_trtA", "c_trtB")))
  )
}

# mgcv, voi and closed forms: EVSI and ENBS -----------------------------------------

# pex_evsi() simulates each study's statistic from the PSA's parameter values,
# with uniforms that follow the PSA's own in its seeded stream, and fits the
# EVPPI's regressions to it. Two checks: mgcv's regressions with PExEasy's
# specification, on statistics made by the documented rule (allowed 1%, as
# for the EVPPI), check the fit; and the closed forms of a model whose net
# benefit is linear in independent parameters check the method, the mean of
# 12 PSAs within n_se standard errors.
evsi_inb <- function(psa, wtp) {
  nmb <- wtp * psa$qaly - psa$cost
  ic <- match(.pex_comparator(psa$model), psa$strategies)
  nmb[, -ic, drop = FALSE] - nmb[, ic]
}
evsi_of <- function(fit) {
  g <- cbind(0, fit)
  max(mean(apply(g, 1, max)) - max(colMeans(g)), 0)
}
if (has("mgcv")) {
  # The statistics of pex_evsi()'s help: after set.seed(seed), as many
  # uniforms are skipped as the PSA has samples times parameters.
  evsi_statistics <- function(psa, pars, design, n, sd) {
    set.seed(psa$seed)
    stats::runif(psa$n_sim * ncol(psa$params))
    u <- matrix(stats::runif(psa$n_sim * length(pars)), psa$n_sim, length(pars))
    x <- psa$params[, pars, drop = FALSE]
    if (design == "normal_known") {
      return(cbind(x[, 1] + sd / sqrt(n) * stats::qnorm(u[, 1])))
    }
    vapply(seq_along(pars), \(j) stats::qbinom(u[, j], n, x[, j]), numeric(psa$n_sim))
  }
  # mgcv's cubic regression spline with PExEasy's knots and GCV with
  # gamma = 1.4, or the straight line when its score is lower; the mean at
  # each value for fewer than four distinct values. The GCV score can have
  # two minima, one near the straight line: mgcv's search can stop there
  # above a lower one, which PExEasy's search over all penalties finds. So
  # mgcv's fits at fixed penalties over a grid from 1e-4 to 1e14 are scored
  # too, the best refined by optimize(), and the lowest score is kept.
  mgcv_lowest <- function(x, y, knots) {
    smooth <- y ~ s(x, bs = "cr", k = length(knots))
    score_at <- function(l) {
      mgcv::gam(smooth, knots = list(x = knots), sp = 10^l, method = "GCV.Cp",
                gamma = 1.4)$gcv.ubre
    }
    searched <- mgcv::gam(smooth, knots = list(x = knots), method = "GCV.Cp", gamma = 1.4)
    grid <- seq(-4, 14, by = 0.25)
    start <- grid[which.min(vapply(grid, score_at, numeric(1)))]
    l <- stats::optimize(score_at, start + c(-0.25, 0.25))$minimum
    refined <- mgcv::gam(smooth, knots = list(x = knots), sp = 10^l, method = "GCV.Cp",
                         gamma = 1.4)
    if (refined$gcv.ubre < searched$gcv.ubre) refined else searched
  }
  mgcv_smooth <- function(x, inb) {
    n <- length(x)
    ux <- sort(unique(x))
    if (length(ux) < 4) return(apply(inb, 2, \(y) stats::ave(y, x)))
    knots <- ux[unique(round(seq(1, length(ux), length.out = min(10, length(ux)))))]
    vapply(seq_len(ncol(inb)), function(d) {
      y <- inb[, d]
      spline <- mgcv_lowest(x, y, knots)
      line <- stats::lm.fit(cbind(1, x), y)
      gcv_line <- n * sum(line$residuals^2) / (n - 1.4 * 2)^2
      if (gcv_line <= spline$gcv.ubre) line$fitted.values else as.vector(stats::fitted(spline))
    }, numeric(n))
  }
  # Two counts: mgcv's te(bs = "cr") with five knots each, or, when one
  # count has fewer than five values, mgcv_smooth() on the other for each of
  # its values.
  mgcv_counts <- function(counts, inb) {
    distinct <- apply(counts, 2, \(v) length(unique(v)))
    if (min(distinct) < 5) {
      level <- which.min(distinct)
      fit <- inb
      for (rows in split(seq_len(nrow(counts)), counts[, level])) {
        fit[rows, ] <- mgcv_smooth(counts[rows, 3 - level], inb[rows, , drop = FALSE])
      }
      return(fit)
    }
    data <- data.frame(X1 = counts[, 1], X2 = counts[, 2])
    knots <- lapply(data, function(x) {
      ux <- sort(unique(x))
      ux[unique(round(seq(1, length(ux), length.out = 5)))]
    })
    vapply(seq_len(ncol(inb)), function(d) {
      data$y <- inb[, d]
      as.vector(stats::fitted(mgcv::gam(y ~ te(X1, X2, bs = "cr", k = 5), data = data,
                                        knots = knots, method = "GCV.Cp", gamma = 1.4)))
    }, numeric(nrow(inb)))
  }
  evsi_rows <- function(psa, label, pars, design, wtp = NULL, sd = NULL,
                        ours = pex_evsi(psa, pars, design, sd = sd, wtp = wtp)) {
    inb <- evsi_inb(psa, attr(ours, "wtp"))
    reference <- vapply(ours$n, function(n) {
      stat <- evsi_statistics(psa, pars, design, n, sd)
      evsi_of(if (ncol(stat) == 1) mgcv_smooth(stat[, 1], inb) else mgcv_counts(stat, inb))
    }, numeric(1))
    compare("EVSI", mgcv_source, paste0(label, ", studies"),
            paste0("EVSI per person, WTP ",
                   format(attr(ours, "wtp"), big.mark = ",", scientific = FALSE), ": ",
                   design, " (", paste(pars, collapse = ", "),
                   if (!is.null(sd)) paste0("; sd ", sd), ")"),
            format(ours$n, big.mark = ",", trim = TRUE), ours$evsi, reference,
            0.01 * reference + exact(attr(ours, "evpi")))
  }
  thr_psa <- pex_run_psa(pex_example("thr"), n_sim = 5000, seed = 12345)
  ss_psa <- pex_run_psa(pex_example("sick_sicker"), n_sim = 5000, seed = 12345)
  # Two of the studies, estimated once, also have their net benefit of
  # sampling checked against voi below.
  thr_trial <- pex_evsi(thr_psa, c("omrPTHR", "omrRTHR"), "trial_binary", wtp = 2200)
  ss_cost <- pex_evsi(ss_psa, "c_trtA", "normal_known", sd = 5000)
  checks$evsi <- rbind(
    # Near its ICER of 2,199 per QALY, where the decision is uncertain.
    evsi_rows(thr_psa, "Total hip replacement, PExEasy PSA (5,000)", "omrPTHR", "binary",
              wtp = 2200),
    evsi_rows(thr_psa, "Total hip replacement, PExEasy PSA (5,000)",
              c("omrPTHR", "omrRTHR"), "trial_binary", wtp = 2200, ours = thr_trial),
    evsi_rows(thr_psa, "Total hip replacement, PExEasy PSA (5,000)", "u_successP",
              "normal_known", wtp = 2200, sd = 0.2),
    # The cost of treatment A has the largest EVPPI of the Sick-Sicker model;
    # that of the utility of Sick is small and rests on few samples.
    evsi_rows(ss_psa, "Sick-Sicker, PExEasy PSA (5,000)", "c_trtA", "normal_known",
              sd = 5000, ours = ss_cost),
    evsi_rows(ss_psa, "Sick-Sicker, PExEasy PSA (5,000)", "u_S1", "normal_known", sd = 0.2)
  )
  # The expected net benefit of sampling: voi's enbs() with no discounting
  # (dis = 0, time = 1) multiplies the EVSI by the population, as
  # pex_enbs() does, and subtracts the study's cost. voi's n is the size of
  # one group of a trial, which its cost per participant multiplies, so voi
  # is given twice the cost per person of a trial. Each ENBS, the highest,
  # its size and the smallest and largest sizes within 5% of it, exact; the
  # second set of costs is above the value of every size.
  if (has("voi")) {
    enbs_rows <- function(ev, label, setup, per_person, population) {
      ours <- pex_enbs(ev, setup, per_person, population)
      design <- attr(ev, "design")
      reference <- voi::enbs(data.frame(k = attr(ev, "wtp"), n = ev$n, evsi = ev$evsi),
                             costs_setup = setup,
                             costs_pp = if (design == "trial_binary") 2 * per_person else
                               per_person,
                             pop = population, time = 1, dis = 0)
      best <- attr(reference, "enbsmax")
      money <- \(x) format(x, big.mark = ",", scientific = FALSE)
      ref <- c(reference$enbs, best$enbsmax, best$nmax, best$nlower, best$nupper)
      compare("ENBS", voi_source, paste0(label, ", studies"),
              paste0("ENBS, WTP ", money(attr(ev, "wtp")), ": ", design, " (",
                     paste(attr(ev, "parameters"), collapse = ", "), "); setup cost ",
                     money(setup), ", cost per person ", money(per_person), ", population ",
                     money(round(population))),
              c(format(ours$n, big.mark = ",", trim = TRUE), "Highest ENBS", "Best size",
                "Smallest size near the best", "Largest size near the best"),
              c(ours$enbs, attr(ours, "best_enbs"), attr(ours, "best_n"), attr(ours, "near")),
              ref, exact(ref))
    }
    # 10,000 and 40,000 people a year for 10 years, discounted at 3.5%.
    ss_population <- pex_population(10000, years = 10)
    thr_population <- pex_population(40000, years = 10)
    checks$enbs <- rbind(
      enbs_rows(ss_cost, "Sick-Sicker, PExEasy PSA (5,000)", setup = 500000,
                per_person = 5000, population = ss_population),
      enbs_rows(ss_cost, "Sick-Sicker, PExEasy PSA (5,000)", setup = 20000000,
                per_person = 5000, population = ss_population),
      enbs_rows(thr_trial, "Total hip replacement, PExEasy PSA (5,000)", setup = 50000,
                per_person = 200, population = thr_population)
    )
  }
}

# The closed forms: one cycle in which B's incremental net benefit against A,
# w u (p_A - p_B) - c_B (1 - p_B), is linear in each of three independent
# parameters (p_A and p_B beta, u normal), so that its expectation given a
# study's data depends on their posterior means only: beta-binomial for a
# binary study of p_B and for a trial of p_A and p_B, normal for a study of
# u. The mean of 12 PSAs of 20,000 samples (seeds 1 to 12) agrees with each
# exact EVSI within n_se standard errors of the mean. The regression's estimate
# is slightly too high when the study adds little information (Strong et al.
# 2015), most for the study of 10 people with a normal outcome.
linear_model <- pex_model(
  name = "Linear",
  settings = pex_settings(cycle_length = 1, n_cycles = 1, discount_costs = 0,
                          discount_effects = 0, correction = "end", wtp = 20000,
                          comparator = "A"),
  states = data.frame(name = c("Alive", "Dead"), initial = c(1, 0), dead = c(FALSE, TRUE)),
  strategies = c("A", "B"),
  parameters = data.frame(name = c("p_A", "p_B", "u", "c_B"), value = c(0.3, 0.2, 0.7, 1300),
                          dist = c("beta", "beta", "normal", "fixed"),
                          se = c(0.05, 0.06, 0.3, NA)),
  transitions = data.frame(strategy = rep(c("A", "B"), each = 3),
                           from = rep(c("Alive", "Alive", "Dead"), 2),
                           to = rep(c("Alive", "Dead", "Dead"), 2),
                           expression = c("C", "p_A", "1", "C", "p_B", "1")),
  state_values = data.frame(strategy = rep(c("A", "B"), each = 2), state = "Alive",
                            value = rep(c("utility", "cost"), 2),
                            expression = c("u", "0", "u", "c_B")))
evsi_closed_rows <- function() {
  w <- 20000
  beta_ab <- function(mean, se) {
    k <- mean * (1 - mean) / se^2 - 1
    c(mean * k, (1 - mean) * k)
  }
  inb <- function(pa, pb, u = 0.7) w * u * (pa - pb) - 1300 * (1 - pb)
  posterior <- function(x, n, ab) {
    list(prob = exp(lchoose(n, x) + lbeta(x + ab[1], n - x + ab[2]) - lbeta(ab[1], ab[2])),
         mean = (ab[1] + x) / (sum(ab) + n))
  }
  n <- c(10, 100, 1000)
  exact_evsi <- rbind(
    binary = vapply(n, function(k) {
      post <- posterior(0:k, k, beta_ab(0.2, 0.06))
      sum(post$prob * pmax(inb(0.3, post$mean), 0)) - inb(0.3, 0.2)
    }, numeric(1)),
    normal_known = vapply(n, function(k) {
      m0 <- inb(0.3, 0.2)
      v <- (w * 0.1)^2 * 0.3^4 / (0.3^2 + 1 / k)
      m0 * stats::pnorm(m0 / sqrt(v)) + sqrt(v) * stats::dnorm(m0 / sqrt(v)) - m0
    }, numeric(1)),
    trial_binary = vapply(n, function(k) {
      a <- posterior(0:k, k, beta_ab(0.3, 0.05))
      b <- posterior(0:k, k, beta_ab(0.2, 0.06))
      sum(outer(a$prob, b$prob) * pmax(outer(a$mean, b$mean, inb), 0)) - inb(0.3, 0.2)
    }, numeric(1)))
  runs <- simplify2array(lapply(1:12, function(seed) {
    psa <- pex_run_psa(linear_model, n_sim = 20000, seed = seed)
    rbind(binary = pex_evsi(psa, "p_B", "binary", n)$evsi,
          normal_known = pex_evsi(psa, "u", "normal_known", n, sd = 1)$evsi,
          trial_binary = pex_evsi(psa, c("p_A", "p_B"), "trial_binary", n)$evsi)
  }))
  studies <- c(binary = "binary (p_B)", normal_known = "normal_known (u; sd 1)",
               trial_binary = "trial_binary (p_A, p_B)")
  do.call(rbind, lapply(rownames(exact_evsi), function(d) {
    values <- runs[d, , ]
    compare("EVSI, closed forms", "Exact EVSI (closed form)",
            "One cycle, net benefit linear in its parameters, 12 PSAs (20,000)",
            paste0("EVSI per person, WTP 20,000: ", studies[[d]]),
            format(n, big.mark = ",", trim = TRUE),
            rowMeans(values), exact_evsi[d, ], n_se * apply(values, 1, stats::sd) / sqrt(12))
  }))
}
checks$evsi_closed <- evsi_closed_rows()

# mgcv and voi: standard errors of the EVPPI and the EVSI ---------------------------

# pex_evppi(se = TRUE) and pex_evsi(se = TRUE) give the standard error of an
# estimate as voi's evppi(se = TRUE) does: the standard deviation of the
# values given by draws of the regressions' fitted values from their
# posterior. Two checks, on the 5,000 samples of the checks above. The
# posterior standard deviation of each fitted incremental net benefit, as a
# root mean square over the samples, agrees with mgcv's
# predict(se.fit = TRUE) for the same regression: exact for the straight
# line and for the means at each value, within 0.1% for the splines, whose
# penalties the two searches find to a tolerance. And each standard error
# agrees with the one from voi's own draws (its internal fitted_rep_gam() on
# mgcv's fits, 20,000 draws) within 3 Monte Carlo standard errors,
# PExEasy's from 20,000 draws and its default from 1,000: the standard
# deviation s of B draws varies by s^2 (kurtosis - 1) / (4 B), with the
# kurtosis of voi's values. The groups are pairs whose two searches stop at
# the same penalties (see the EVPPI of groups above).
if (has("mgcv", "voi")) {
  # mgcv's models of the strategies' incremental net benefits on one
  # statistic, as PExEasy chooses them: the means at each value for fewer
  # than four values, else the spline of mgcv_lowest() or the straight line,
  # whichever has the lower GCV score.
  smooth_models <- function(x, inb) {
    n <- length(x)
    ux <- sort(unique(x))
    lapply(seq_len(ncol(inb)), function(d) {
      y <- inb[, d]
      if (length(ux) == 1) return(mgcv::gam(y ~ 1))
      if (length(ux) < 4) return(mgcv::gam(y ~ factor(x)))
      knots <- ux[unique(round(seq(1, length(ux), length.out = min(10, length(ux)))))]
      spline <- mgcv_lowest(x, y, knots)
      line <- stats::lm.fit(cbind(1, x), y)
      if (n * sum(line$residuals^2) / (n - 1.4 * 2)^2 <= spline$gcv.ubre) {
        mgcv::gam(y ~ x)
      } else {
        spline
      }
    })
  }
  # The models in pieces of rows: all rows, or for two counts of which one
  # takes fewer than five values, the rows of each of its values, fitted on
  # the other count, with one residual variance for all the values, as in
  # pex_evsi(): each model's posterior covariance Vp, which predict() and
  # vcov() use, is rescaled from its own residual variance to the pooled
  # one, the sum of the residual sums of squares over that of the residual
  # degrees of freedom. Two parameters or counts otherwise have
  # te(bs = "cr") with five knots each.
  se_models <- function(xs, inb) {
    if (ncol(xs) == 1) return(list(list(rows = NULL, models = smooth_models(xs[, 1], inb))))
    distinct <- apply(xs, 2, \(v) length(unique(v)))
    if (min(distinct) < 5) {
      level <- which.min(distinct)
      pieces <- lapply(split(seq_len(nrow(xs)), xs[, level]), function(rows) {
        list(rows = rows,
             models = smooth_models(xs[rows, 3 - level], inb[rows, , drop = FALSE]))
      })
      sums <- Reduce(`+`, lapply(pieces, function(p) {
        vapply(p$models, \(m) c(sum(stats::residuals(m)^2), length(m$y) - sum(m$edf)),
               numeric(2))
      }))
      pooled <- sums[1, ] / sums[2, ]
      return(lapply(pieces, function(p) {
        p$models <- Map(function(m, s2) {
          m$Vp <- m$Vp * s2 / m$sig2
          m
        }, p$models, pooled)
        p
      }))
    }
    data <- data.frame(X1 = xs[, 1], X2 = xs[, 2])
    knots <- lapply(data, function(x) {
      ux <- sort(unique(x))
      ux[unique(round(seq(1, length(ux), length.out = 5)))]
    })
    list(list(rows = NULL, models = lapply(seq_len(ncol(inb)), function(d) {
      data$y <- inb[, d]
      mgcv::gam(y ~ te(X1, X2, bs = "cr", k = 5), data = data, knots = knots,
                method = "GCV.Cp", gamma = 1.4)
    })))
  }
  # PExEasy's fit with its posterior, as pex_evppi() and pex_evsi() make it:
  # for a count with fewer than five values, the fit on the other count for
  # each of its values, with the rows of each block and the residual
  # variance pooled over the values.
  pex_se_fit <- function(xs, inb) {
    if (ncol(xs) == 1) return(.pex_smooth_fit(xs[, 1], inb, posterior = TRUE))
    distinct <- apply(xs, 2, \(v) length(unique(v)))
    if (min(distinct) >= 5) return(.pex_tensor_fit(xs, inb, posterior = TRUE))
    level <- which.min(distinct)
    fit <- inb
    blocks <- rep(list(list()), ncol(inb))
    residual <- 0
    for (rows in split(seq_len(nrow(xs)), xs[, level])) {
      f <- .pex_smooth_fit(xs[rows, 3 - level], inb[rows, , drop = FALSE], posterior = TRUE,
                           sigma2 = rep(1, ncol(inb)))
      fit[rows, ] <- f
      residual <- residual + attr(f, "residual")
      for (j in seq_along(blocks)) {
        blocks[[j]] <- c(blocks[[j]], lapply(attr(f, "posterior")[[j]], function(b) {
          b$rows <- if (is.null(b$rows)) rows else rows[b$rows]
          b
        }))
      }
    }
    scale <- sqrt(residual["rss", ] / residual["df", ])
    attr(fit, "posterior") <- lapply(seq_along(blocks), function(j) {
      lapply(blocks[[j]], function(b) {
        b$L <- b$L * scale[[j]]
        b
      })
    })
    fit
  }
  # The root mean square over the samples of the posterior standard deviation
  # of each strategy's fitted value: PExEasy's from the blocks X L of its
  # fit, mgcv's from predict(se.fit = TRUE).
  pex_post_rms <- function(fit) {
    vapply(attr(fit, "posterior"), function(blocks) {
      v <- numeric(nrow(fit))
      for (b in blocks) {
        rows <- if (is.null(b$rows)) seq_len(nrow(fit)) else b$rows
        v[rows] <- v[rows] + rowSums((b$X %*% b$L)^2)
      }
      sqrt(mean(v))
    }, numeric(1))
  }
  mgcv_post_rms <- function(pieces, n) {
    v <- matrix(0, n, length(pieces[[1]]$models))
    for (p in pieces) {
      rows <- if (is.null(p$rows)) seq_len(n) else p$rows
      for (d in seq_len(ncol(v))) {
        v[rows, d] <- stats::predict(p$models[[d]], se.fit = TRUE)$se.fit^2
      }
    }
    sqrt(colMeans(v))
  }
  # voi's draws: fitted_rep_gam() draws each model's fitted values (draws x
  # rows), the comparator's being 0, and each draw's value is that of voi's
  # calc_evppi(), the mean of the largest minus the largest mean.
  voi_values <- function(pieces, n, draws = 20000, chunk = 2000) {
    k <- length(pieces[[1]]$models)
    unlist(lapply(seq(1, draws, by = chunk), function(first) {
      b <- min(chunk, draws - first + 1)
      reps <- lapply(seq_len(k), function(d) {
        g <- matrix(0, b, n)
        for (p in pieces) {
          rows <- if (is.null(p$rows)) seq_len(n) else p$rows
          g[, rows] <- voi:::fitted_rep_gam(p$models[[d]], b)
        }
        g
      })
      best <- Reduce(pmax, reps[-1], pmax(reps[[1]], 0))
      means <- vapply(reps, rowMeans, numeric(b))
      rowMeans(best) - apply(cbind(0, means), 1, max)
    }))
  }
  mc_variance <- function(v, draws) {
    s2 <- stats::var(v)
    s2 * (mean((v - mean(v))^4) / s2^2 - 1) / (4 * draws)
  }
  # One estimate: an EVPPI of one or two parameters, or with a design an
  # EVSI of one size, whose regression is on the study's statistics.
  se_rows <- function(psa, label, pars, wtp = NULL, design = NULL, n = NULL, sd = NULL) {
    if (is.null(design)) {
      ours <- pex_evppi(psa, wtp = wtp, parameters = list(Estimate = pars), se = TRUE)
      xs <- psa$params[, pars, drop = FALSE]
      what <- paste("EVPPI of", paste(pars, collapse = " and "))
    } else {
      ours <- pex_evsi(psa, pars, design, n = n, sd = sd, wtp = wtp, se = TRUE)
      xs <- evsi_statistics(psa, pars, design, n, sd)
      what <- paste0("EVSI of ", design, " (", paste(pars, collapse = ", "),
                     if (!is.null(sd)) paste0("; sd ", sd), "), ", n, " people")
    }
    wtp <- attr(ours, "wtp")
    inb <- evsi_inb(psa, wtp)
    fit <- pex_se_fit(xs, inb)
    pieces <- se_models(xs, inb)
    set.seed(1)
    pex_draws <- .pex_voi_se(fit, attr(fit, "posterior"), draws = 20000)
    set.seed(2)
    v <- voi_values(pieces, nrow(inb))
    at <- paste0("WTP ", format(wtp, big.mark = ",", scientific = FALSE), ": ", what)
    ic <- match(.pex_comparator(psa$model), psa$strategies)
    reference <- mgcv_post_rms(pieces, nrow(inb))
    parametric <- vapply(seq_len(ncol(inb)), function(d) {
      all(vapply(pieces, \(p) length(p$models[[d]]$smooth) == 0, logical(1)))
    }, logical(1))
    rbind(
      compare("EVPPI and EVSI posterior", mgcv_source,
              paste0(label, ", posterior of the regressions"),
              paste0("posterior SD of the fitted incremental net benefit (root mean ",
                     "square over the samples), ", at),
              paste(psa$strategies[-ic], "vs", psa$strategies[ic]), pex_post_rms(fit),
              reference, ifelse(parametric, exact(reference), 1e-3 * reference)),
      compare("EVPPI and EVSI standard errors", voi_source, paste0(label, ", standard errors"),
              paste0("standard error per person, ", at),
              c("PExEasy, 20,000 draws", "PExEasy, 1,000 draws (se = TRUE)"),
              c(pex_draws, ours$se), stats::sd(v),
              n_se * sqrt(c(2, 21) * mc_variance(v, 20000))))
  }
  hiv_label <- "HIV, PExEasy PSA (5,000)"
  thr_label <- "Total hip replacement, PExEasy PSA (5,000)"
  ss_label <- "Sick-Sicker, PExEasy PSA (5,000)"
  hiv_se_psa <- pex_run_psa(pex_example("hiv"), n_sim = 5000, seed = 12345)
  checks$voi_se <- rbind(
    se_rows(hiv_se_psa, hiv_label, "rr_comb", wtp = 6300),
    se_rows(hiv_se_psa, hiv_label, c("rr_comb", "c_med_A"), wtp = 6300),
    se_rows(thr_psa, thr_label, "omrPTHR", wtp = 2200),
    se_rows(thr_psa, thr_label, "cons", wtp = 2200),
    se_rows(thr_psa, thr_label, "u_successP", wtp = 2200),
    se_rows(thr_psa, thr_label, c("cons", "lnrrNP1"), wtp = 2200),
    # With 2 people the count takes three values, whose means are fitted.
    se_rows(thr_psa, thr_label, "omrPTHR", wtp = 2200, design = "binary", n = 2),
    se_rows(thr_psa, thr_label, "omrPTHR", wtp = 2200, design = "binary", n = 25),
    se_rows(thr_psa, thr_label, "u_successP", wtp = 2200, design = "normal_known", n = 100,
            sd = 0.2),
    # With 10 people a group's count takes four values, for each of which the
    # other count is fitted.
    se_rows(thr_psa, thr_label, c("omrPTHR", "omrRTHR"), wtp = 2200,
            design = "trial_binary", n = 10),
    se_rows(thr_psa, thr_label, c("omrPTHR", "omrRTHR"), wtp = 2200,
            design = "trial_binary", n = 250),
    se_rows(ss_psa, ss_label, "c_trtA"),
    se_rows(ss_psa, ss_label, "u_S1"),
    se_rows(ss_psa, ss_label, c("c_trtA", "u_S1")),
    se_rows(ss_psa, ss_label, "c_trtA", design = "normal_known", n = 100, sd = 5000)
  )
}

# voi: a study's uncertain costs ---------------------------------------------------

# pex_enbs() with the 95% interval of each cost (D109) gives the standard
# deviation of the ENBS and the probability that a study is worth its cost
# as voi's enbs() does. Given three numbers for a cost, voi takes the middle
# one as the cost and their range over 4 as its standard deviation, where
# PExEasy divides an interval's width by 2 x 1.96: voi is given each interval
# widened about its midpoint by 4 / (2 x 1.96), with the cost as the middle
# number, and a trial's cost per person doubled, as above. Each ENBS, its
# standard deviation and the probability that the study is worth its cost,
# exact: the studies above for their populations, and the Sick-Sicker study
# with its EVSI's standard errors for a population of 1. voi reads those from
# a column sd, where its own evsi(se = TRUE) names them se, so that
# enbs(evsi(..., se = TRUE), ...) leaves them out; and it multiplies them by
# the square of the population multiplier, which makes its standard
# deviation of the ENBS too large for any other population.
if (has("mgcv", "voi")) {
  uncertain_rows <- function(ev, label, setup, per_person, population) {
    ours <- pex_enbs(ev, setup[2], per_person[2], population,
                     setup_cost_range = setup[-2], cost_per_person_range = per_person[-2])
    widen <- function(x) {
      half <- 2 * (x[3] - x[1]) / (2 * stats::qnorm(0.975))
      c((x[1] + x[3]) / 2 - half, x[2], (x[1] + x[3]) / 2 + half)
    }
    trial <- attr(ev, "design") == "trial_binary"
    data <- data.frame(k = attr(ev, "wtp"), n = ev$n, evsi = ev$evsi)
    if (!is.null(ev[["se"]])) data$sd <- ev$se
    reference <- voi::enbs(data, costs_setup = widen(setup),
                           costs_pp = widen(per_person) * if (trial) 2 else 1,
                           pop = population, time = 1, dis = 0)
    money <- \(x) format(x, big.mark = ",", scientific = FALSE)
    interval <- \(x) paste0(money(x[2]), " (", money(x[1]), " to ", money(x[3]), ")")
    sizes <- format(ours$n, big.mark = ",", trim = TRUE)
    ref <- c(reference$enbs, reference$sd, reference$pce)
    compare("ENBS of uncertain costs", voi_source, paste0(label, ", studies with uncertain costs"),
            paste0("ENBS, WTP ", money(attr(ev, "wtp")), ": ", attr(ev, "design"), " (",
                   paste(attr(ev, "parameters"), collapse = ", "), "); setup cost ",
                   interval(setup), ", cost per person ", interval(per_person),
                   ", population ", money(round(population)),
                   if (!is.null(ev[["se"]])) ", with the EVSI's standard errors"),
            c(paste("ENBS,", sizes), paste("SD of the ENBS,", sizes),
              paste("Probability worth its cost,", sizes)),
            c(ours$enbs, ours$enbs_sd, ours$p_worth), ref, exact(ref))
  }
  ss_cost_se <- pex_evsi(ss_psa, "c_trtA", "normal_known", sd = 5000, se = TRUE)
  checks$enbs_uncertain <- rbind(
    uncertain_rows(ss_cost, "Sick-Sicker, PExEasy PSA (5,000)",
                   setup = c(2000000, 12000000, 25000000), per_person = c(3000, 5000, 6000),
                   population = pex_population(10000, years = 10)),
    uncertain_rows(thr_trial, "Total hip replacement, PExEasy PSA (5,000)",
                   setup = c(100000, 600000, 1500000), per_person = c(150, 200, 300),
                   population = pex_population(40000, years = 10)),
    uncertain_rows(ss_cost_se, "Sick-Sicker, PExEasy PSA (5,000)",
                   setup = c(20, 50, 100), per_person = c(0.5, 1, 2), population = 1)
  )
}

# voi: its overview vignette -------------------------------------------------------

# voi's vignette "voi for Value of Information calculation: package overview"
# draws 10,000 samples of two independent parameters after set.seed(1): p1,
# normal with mean 1 and standard deviation 1, and p2, normal with mean 0 and
# standard deviation 2. The second of two strategies has the net benefit
# p1 - p2 against the first (outputs_nb), or k p1 - p2 for its effects p1
# and costs p2 at a willingness to pay k of 1, 2 and 3 (outputs_cea).
# pex_psa() makes the samples a PSA, the first strategy its comparator. The
# EVPI is voi's exactly, as is that of voi's chemotherapy example, whose net
# benefits are its costs and effects at 20,000. The second strategy is
# optimal on average, so the EVPI's estimate is the samples' mean
# opportunity loss, within 3 of its standard errors of the exact EVPI (the
# vignette works it out at k = 1). voi's default regression for one
# parameter is a cubic regression spline with five knots rather than
# PExEasy's 10, its penalty chosen by GCV without the factor of 1.4, so the
# regressions differ slightly; each EVPPI of the vignette's calls is
# allowed 1% of voi's (plus 1e-9 of the EVPI), as for mgcv above. voi
# draws each study's data at random, so for the EVSI it is given
# PExEasy's statistics through a data-generating function, as the vignette
# gives it datagen_normal(), and the same allowance applies. The model's
# closed forms of the EVPPI and the EVSI agree with the means of 100 PSAs of
# the vignette's design (seeds 1 to 100) within n_se standard errors. The
# session's random numbers are restored.
if (has("mgcv", "voi")) {
  checks$voi_overview <- local({
    had_seed <- exists(".Random.seed", envir = globalenv(), inherits = FALSE)
    old_seed <- if (had_seed) get(".Random.seed", envir = globalenv())
    on.exit({
      if (had_seed) assign(".Random.seed", old_seed, envir = globalenv())
      else rm(".Random.seed", envir = globalenv())
    })
    # The vignette's samples, drawn by its code after set.seed(seed), and
    # PExEasy's PSA of them. The PSA's seed, that of the study's data in
    # the EVSI, is 1,000 more: after set.seed() pex_evsi() skips one uniform
    # per sample and parameter, as PExEasy's own PSAs draw them, but rnorm()
    # takes two, so with the samples' seed the study's data would reuse the
    # random numbers that drew p2.
    vignette_design <- function(seed) {
      set.seed(seed)
      nsam <- 10000
      inputs <- data.frame(p1 = stats::rnorm(nsam, 1, 1), p2 = stats::rnorm(nsam, 0, 2))
      list(inputs = inputs,
           psa = pex_psa(cost = data.frame(t1 = 0, t2 = inputs$p2),
                         effect = data.frame(t1 = 0, t2 = inputs$p1), parameters = inputs,
                         strategies = c("t1", "t2"), wtp = 1, comparator = "t1",
                         seed = 1000 + seed))
    }
    vignette <- vignette_design(1)
    inputs <- vignette$inputs
    psa <- vignette$psa
    outputs_nb <- data.frame(t1 = 0, t2 = inputs$p1 - inputs$p2)
    outputs_cea <- list(e = data.frame(t1 = 0, t2 = inputs$p1),
                        c = data.frame(t1 = 0, t2 = inputs$p2), k = c(1, 2, 3))
    k <- outputs_cea$k
    label <- "Two parameters, voi's overview vignette (10,000)"
    nb_form <- "net benefit p1 - p2"
    cea_form <- paste0("WTP ", k, ": effects p1, costs p2")

    # The EVPI, and the vignette's exact EVPI: the net benefit k p1 - p2 is
    # normal with mean k and standard deviation s = sqrt(k^2 + 4).
    ours_evpi <- pex_evpi(psa, wtp = k)$evpi
    chemo <- pex_psa(cost = voi::chemo_cea$c, effect = voi::chemo_cea$e,
                     parameters = voi::chemo_pars, strategies = colnames(voi::chemo_nb),
                     wtp = 20000, comparator = colnames(voi::chemo_nb)[1])
    chemo_ref <- voi::evpi(voi::chemo_nb)
    s <- sqrt(k^2 + 4)
    exact_evpi <- k * stats::pnorm(k / s) + s * stats::dnorm(k / s) - k
    loss_se <- vapply(k, function(w) {
      nb <- w * inputs$p1 - inputs$p2
      if (mean(nb) <= 0) {
        stop("In voi's overview vignette the second strategy is not optimal on average.",
             call. = FALSE)
      }
      stats::sd(pmax(-nb, 0)) / sqrt(length(nb))
    }, numeric(1))
    evpi_ref <- c(voi::evpi(outputs_nb), voi::evpi(outputs_cea)$evpi)
    evpi_rows <- rbind(
      compare("voi EVPI", voi_source, label, paste("EVPI per person,", c(nb_form, cea_form)),
              "All", c(ours_evpi[1], ours_evpi), evpi_ref, exact(evpi_ref)),
      compare("voi EVPI", voi_source, "Chemotherapy, voi's samples (10,000)",
              "EVPI per person, WTP 20,000", "All", pex_evpi(chemo, wtp = 20000)$evpi,
              chemo_ref, exact(chemo_ref)),
      compare("EVPI, closed form", "Exact EVPI (closed form)", label,
              paste("EVPI per person,", cea_form), "All", ours_evpi, exact_evpi, n_se * loss_se))

    # The EVPPI of the vignette's calls: p1, p2 and both for outputs_nb, and
    # p1 and both for outputs_cea at each k. voi labels each row with the
    # parameters joined by commas.
    groups <- list(p1 = "p1", p2 = "p2", `p1 and p2` = c("p1", "p2"))
    voi_label <- vapply(groups, paste, "", collapse = ",")
    evppi_compare <- function(form, chosen, ours, ref) {
      compare("voi EVPPI", voi_source, paste0(label, ", EVPPI"),
              paste("EVPPI per person,", form), chosen,
              ours$evppi[match(chosen, ours$parameter)], ref,
              0.01 * ref + exact(attr(ours, "evpi")))
    }
    voi_nb <- voi::evppi(outputs_nb, inputs, pars = unname(groups))
    voi_cea <- voi::evppi(outputs_cea, inputs, pars = unname(groups[c(1, 3)]))
    evppi_rows <- rbind(
      evppi_compare(nb_form, names(groups), pex_evppi(psa, wtp = 1, parameters = groups),
                    voi_nb$evppi[match(voi_label, voi_nb$pars)]),
      do.call(rbind, lapply(seq_along(k), function(i) {
        chosen <- c("p1", "p1 and p2")
        evppi_compare(cea_form[i], chosen,
                      pex_evppi(psa, wtp = k[i], parameters = groups[chosen]),
                      voi_cea$evppi[match(paste(voi_label[chosen], k[i]),
                                          paste(voi_cea$pars, voi_cea$k))])
      })))

    # The EVSI of a study of p1 whose outcome is normal with standard
    # deviation 1: voi is given PExEasy's statistic, the mean of n outcomes.
    datagen <- function(inputs, n = 100) {
      xbar <- evsi_statistics(psa, "p1", "normal_known", n, 1)[, 1]
      data.frame(xbar = xbar[seq_len(nrow(inputs))])
    }
    sizes <- c(10, 100, 1000)
    evsi_compare <- function(form, n, ours, ref) {
      compare("voi EVSI", voi_source, paste0(label, ", studies"),
              paste0("EVSI per person, ", form, ": normal_known (p1; sd 1)"),
              format(n, big.mark = ",", trim = TRUE), ours$evsi, ref,
              0.01 * ref + exact(attr(ours, "evpi")))
    }
    voi_evsi_nb <- voi::evsi(outputs_nb, inputs, datagen_fn = datagen, n = sizes)
    voi_evsi_cea <- voi::evsi(outputs_cea, inputs, datagen_fn = datagen, n = sizes[-1])
    evsi_rows <- rbind(
      evsi_compare(nb_form, sizes,
                   pex_evsi(psa, "p1", "normal_known", n = sizes, sd = 1, wtp = 1),
                   voi_evsi_nb$evsi[match(sizes, voi_evsi_nb$n)]),
      do.call(rbind, lapply(seq_along(k), function(i) {
        ref <- voi_evsi_cea$evsi[match(paste(sizes[-1], k[i]),
                                       paste(voi_evsi_cea$n, voi_evsi_cea$k))]
        evsi_compare(cea_form[i], sizes[-1],
                     pex_evsi(psa, "p1", "normal_known", n = sizes[-1], sd = 1, wtp = k[i]),
                     ref)
      })))

    # The closed forms: the EVPPI of p1 is k (Phi(1) + phi(1) - 1), that of
    # p2 is k Phi(k / 2) + 2 phi(k / 2) - k, and the EVSI of a study of n
    # people is k (Phi(1 / v) + v phi(1 / v) - 1), where v = sqrt(n / (n + 1))
    # is the standard deviation of p1's posterior mean (post_sd).
    post_sd <- sqrt(sizes / (sizes + 1))
    exact_forms <- unlist(lapply(k, function(w) {
      c(w * (stats::pnorm(1) + stats::dnorm(1) - 1),
        w * stats::pnorm(w / 2) + 2 * stats::dnorm(w / 2) - w,
        w * (stats::pnorm(1 / post_sd) + post_sd * stats::dnorm(1 / post_sd) - 1))
    }))
    n_psa <- 100
    runs <- vapply(seq_len(n_psa), function(seed) {
      run <- vignette_design(seed)$psa
      unlist(lapply(k, function(w) {
        ev <- pex_evppi(run, wtp = w, parameters = c("p1", "p2"))
        c(ev$evppi[match(c("p1", "p2"), ev$parameter)],
          pex_evsi(run, "p1", "normal_known", n = sizes, sd = 1, wtp = w)$evsi)
      }))
    }, numeric(length(exact_forms)))
    what <- rep(c("EVPPI", "EVPPI", "EVSI", "EVSI", "EVSI"), length(k))
    at <- rep(cea_form, each = 5)
    closed_rows <- compare(
      "EVPPI and EVSI, closed forms", "Exact EVPPI and EVSI (closed forms)",
      "Two parameters, voi's overview vignette, 100 PSAs (10,000)",
      paste0(what, " per person, ", at, ifelse(what == "EVSI", ": normal_known (p1; sd 1)", "")),
      rep(c("p1", "p2", format(sizes, big.mark = ",", trim = TRUE)), length(k)),
      rowMeans(runs), exact_forms, n_se * apply(runs, 1, stats::sd) / sqrt(n_psa))
    rbind(evpi_rows, evppi_rows, evsi_rows, closed_rows[order(what == "EVSI"), ])
  })
}

# voi: its plots vignette ---------------------------------------------------------

# voi's vignette "Plots of Value of Information measures" draws the EVPI of
# voi's chemotherapy example by willingness to pay (chemo_cea_501: 5,000
# samples, thresholds of 0 to 50,000 by 100), with the EVPPI of the log odds
# ratio of side effects and the EVSI of a trial of each size that
# chemo_evsi_or holds, and the trial's ENBS from enbs(). voi's data do not
# hold the samples' parameters: the code of the book whose example it is
# (Heath, Kunst and Jackson 2024), which voi installs, draws them after
# set.seed(123), and the block stops unless the book's model gives
# chemo_cea_501's costs and effects from them. pex_psa() makes them a PSA
# with its default seed, 12345, from which the EVPPI's standard errors are
# drawn: not the samples' 123 (see pex_psa()'s seed). At the 51 thresholds
# of the book's model run (0 to 50,000 by 1,000) the EVPI is voi's exactly.
# For the EVPPI voi regresses the incremental costs and effects once each,
# by a spline with five knots whose penalty GCV chooses without PExEasy's
# factor of 1.4, where PExEasy regresses the net benefit at each threshold;
# below 15,000, where the EVPPI is a small share of the EVPI, the two differ
# by a large share of a small value, so each estimate is allowed two of
# PExEasy's standard errors, as for dampack's above (plus 1e-9, where both are
# 0). PExEasy cannot estimate chemo_evsi_or's EVSI, made by moment matching
# for a trial whose analysis updates the log odds ratio alone, so pex_enbs()
# is given voi's EVSI as it is, an EVSI estimated elsewhere (D221), of a trial
# of two groups of n people (its thresholds rounded, as above). voi's cost per
# participant is the cost of each n, two people, so PExEasy's cost per
# person is half; PExEasy's intervals are narrowed about their midpoints so
# that their standard deviations, the width over 2 x 1.96, are voi's, the
# range over 4; and the population is voi's: 46,000 people a year for 10
# years, discounted continuously at 3.5%, 46,000 (1 - exp(-0.35)) / 0.035.
# The ENBS, its standard deviation and the probability that the study is
# worth its cost at 20,000 for each size, and the highest ENBS, its size and
# the smallest and largest sizes within 5% of it at the 51 thresholds,
# exact. The session's random numbers and working folder are restored.
if (has("mgcv", "voi") && nzchar(system.file("Chemotherapy_Book", package = "voi"))) {
  checks$voi_plots <- local({
    had_seed <- exists(".Random.seed", envir = globalenv(), inherits = FALSE)
    old_seed <- if (had_seed) get(".Random.seed", envir = globalenv())
    old_folder <- getwd()
    on.exit({
      setwd(old_folder)
      if (had_seed) {
        assign(".Random.seed", old_seed, envir = globalenv())
      } else if (exists(".Random.seed", envir = globalenv(), inherits = FALSE)) {
        rm(".Random.seed", envir = globalenv())
      }
    })
    # The book's inputs and model, and its model run's samples. Its data are
    # read from the book's folder; its model run sources the first file
    # under a name in lower case, so the files are sourced one by one.
    book <- new.env()
    setwd(system.file("Chemotherapy_Book", package = "voi"))
    for (file in c("02_data/01_Data_Inputs.R", "02_data/02_Assumption_Inputs.R",
                   "03_R/01_misc_functions.R", "03_R/02_model_functions.R")) {
      sys.source(file, envir = book)
    }
    setwd(old_folder)
    set.seed(123)
    samples <- book$generate_psa_parameters(5000)
    model_args <- names(formals(book$calculate_costs_effects))
    outputs <- vapply(seq_len(nrow(samples)), function(s) {
      do.call(book$calculate_costs_effects, as.list(samples[s, model_args]))
    }, matrix(0, 2, 2))
    cea <- voi::chemo_cea_501
    same <- function(x, y) all(abs(x - as.matrix(y)) <= exact(as.matrix(y)))
    if (!same(t(outputs[1, , ]), cea$e) || !same(t(outputs[2, , ]), cea$c)) {
      stop("The book's chemotherapy model does not give voi's chemo_cea_501 from the ",
           "samples drawn after set.seed(123).", call. = FALSE)
    }
    psa <- pex_psa(cost = cea$c, effect = cea$e, parameters = samples,
                   strategies = colnames(cea$e), comparator = colnames(cea$e)[1])
    money <- \(x) format(x, big.mark = ",", scientific = FALSE, trim = TRUE)
    wtp <- seq(0, 50000, by = 1000)
    label <- "Chemotherapy, voi's plots vignette (5,000)"

    # The EVPI and the EVPPI of the log odds ratio at each threshold.
    voi_evpi <- voi::evpi(cea)
    ref <- voi_evpi$evpi[match(wtp, round(voi_evpi$k))]
    evpi_rows <- compare("voi EVPI curve", voi_source, label,
                         paste("EVPI per person, WTP", money(wtp)), "All",
                         pex_evpi(psa, wtp = wtp)$evpi, ref, exact(ref))
    ours <- do.call(rbind, lapply(wtp, function(w) {
      pex_evppi(psa, wtp = w, parameters = "logor_side_effects", se = TRUE)
    }))
    voi_evppi <- attr(voi::chemo_evsi_or, "evppi")
    ref <- voi_evppi$evppi[match(wtp, round(voi_evppi$k))]
    evppi_rows <- compare("voi EVPPI curve", voi_source, paste0(label, ", EVPPI"),
                          paste("EVPPI per person, WTP", money(wtp)), "logor_side_effects",
                          ours$evppi, ref, 2 * ours$se + exact(ref))

    # The vignette's call of enbs(), and pex_enbs() of voi's EVSI.
    costs_setup <- c(5000000, 10000000)
    costs_pp <- c(28000, 42000)
    nbs <- voi::enbs(voi::chemo_evsi_or, costs_setup = costs_setup, costs_pp = costs_pp,
                     pop = 46000, time = 10)
    narrow <- \(x) mean(x) + c(-1, 1) * diff(x) / 4 * stats::qnorm(0.975)
    population <- 46000 * (1 - exp(-0.035 * 10)) / 0.035
    given <- voi::chemo_evsi_or
    given$k <- round(given$k)
    enbs_at <- function(w) {
      pex_enbs(given, setup_cost = mean(costs_setup), cost_per_person = mean(costs_pp) / 2,
               population = population, setup_cost_range = narrow(costs_setup),
               cost_per_person_range = narrow(costs_pp) / 2, wtp = w, groups = 2)
    }
    study <- paste0("trial_binary (p_side_effects_t1, p_side_effects_t2); setup cost ",
                    money(mean(costs_setup)), " (range ", money(costs_setup[1]), " to ",
                    money(costs_setup[2]), "), cost per person ", money(mean(costs_pp) / 2),
                    " (range ", money(costs_pp[1] / 2), " to ", money(costs_pp[2] / 2),
                    "), population ", money(round(population)))
    enbs_label <- "Chemotherapy, voi's plots vignette, studies with uncertain costs"
    ours <- enbs_at(20000)
    theirs <- nbs[round(nbs$k) == 20000, ]
    theirs <- theirs[match(ours$n, theirs$n), ]
    sizes <- money(ours$n)
    ref <- c(theirs$enbs, theirs$sd, theirs$pce)
    enbs_rows <- compare("voi ENBS", voi_source, enbs_label,
                         paste0("ENBS, WTP 20,000: ", study),
                         c(paste("ENBS,", sizes), paste("SD of the ENBS,", sizes),
                           paste("Probability worth its cost,", sizes)),
                         c(ours$enbs, ours$enbs_sd, ours$p_worth), ref, exact(ref))
    best <- attr(nbs, "enbsmax")
    best_rows <- do.call(rbind, lapply(wtp, function(w) {
      ours <- enbs_at(w)
      theirs <- best[round(best$k) == w, ]
      ref <- c(theirs$enbsmax, theirs$nmax, theirs$nlower, theirs$nupper)
      compare("voi ENBS", voi_source, enbs_label, paste0("ENBS, WTP ", money(w), ": ", study),
              c("Highest ENBS", "Best size", "Smallest size near the best",
                "Largest size near the best"),
              c(attr(ours, "best_enbs"), attr(ours, "best_n"), attr(ours, "near")), ref,
              exact(ref))
    }))
    rbind(evpi_rows, evppi_rows, enbs_rows, best_rows)
  })
}

# rdecision -----------------------------------------------------------------------

# rdecision's vignettes DT00, DT01 and DT02 build decision trees, which
# PExEasy builds as trees of its own (D119). Each vignette's code runs unchanged,
# from rdecision's doc folder, in a child of rdecision's namespace, so that
# its library() call, skipped, attaches nothing; its drawings go to a null
# device, and its diagrams, drawn with DiagrammeR, are skipped. rdecision puts
# a cost on the branch into a node and PExEasy on the node itself, which is
# the same. Its results by path are weighted by the probability of the path.
# Its thresholds are found by bisection to the tolerance each call gives,
# which is the allowed difference from PExEasy's.
if (has("rdecision")) {
  rdecision_source <- version_of("rdecision")
  # `replace` names lines of a vignette's code (as deparse() gives them) and
  # the code that runs in their place; each must be in the vignette. The
  # first value the code gives each variable in `first` is kept in the list
  # `.first`, for code that later uses the same name for another value; each
  # must be assigned.
  rdecision_vignette <- function(file, replace = list(), first = character()) {
    env <- new.env(parent = asNamespace("rdecision"))
    kept <- list()
    grDevices::pdf(NULL)
    on.exit(grDevices::dev.off())
    for (e in parse(system.file("doc", file, package = "rdecision"))) {
      code <- paste(deparse(e), collapse = "\n")
      if (code %in% names(replace)) {
        e <- replace[[code]]
        replace[[code]] <- NULL
      }
      if ((is.call(e) && identical(e[[1L]], as.name("library"))) ||
          grepl("DiagrammeR::", code, fixed = TRUE)) next
      eval(e, env)
      for (v in setdiff(intersect(first, ls(env)), names(kept))) kept[[v]] <- env[[v]]
    }
    if (length(replace) > 0L) stop("Not in ", file, ": ", names(replace)[1L], call. = FALSE)
    unassigned <- setdiff(first, names(kept))
    if (length(unassigned) > 0L) {
      stop("Not assigned in ", file, ": ", unassigned[1L], call. = FALSE)
    }
    env$.first <- kept
    env
  }
  # Rows of node_values, each c(strategy, node, value, formula); a matrix
  # gives several rows.
  tree_values <- function(...) {
    rows <- rbind(...)
    data.frame(strategy = rows[, 1L], node = rows[, 2L], value = rows[, 3L],
               expression = rows[, 4L])
  }

  # DT00, the tutorial: a diet or an exercise programme, after which those
  # whose programme fails need a stent, which costs 0.05 QALYs. The vignette
  # also works out the costs, the ICER and the two values at which both
  # programmes cost the same (the cost of exercise, and its probability of
  # success) in closed form, and evaluates the tree with both probabilities
  # of success at their 2.5% and at their 97.5% quantiles: two scenarios
  # here. A willingness to pay of 0 makes pex_threshold() find where the
  # costs are the same.
  dt00 <- rdecision_vignette("DT00-DecisionTreeTutorial.R")
  q_diet <- stats::qbeta(c(0.025, 0.975), 12, 56)
  q_exercise <- stats::qbeta(c(0.025, 0.975), 18, 40)
  diet <- pex_model(
    name = "Diet or exercise", type = "decision_tree",
    settings = pex_settings(comparator = "Diet"), strategies = c("Diet", "Exercise"),
    parameters = data.frame(name = c("c_diet", "c_exercise", "c_stent", "p_diet", "p_exercise"),
                            value = c(50, 750, 5000, 12 / 68, 18 / 58)),
    nodes = data.frame(name = c("Outcome", "Success", "Failure"),
                       parent = c("", "Outcome", "Outcome")),
    node_values = tree_values(
      c("Diet", "Outcome", "cost", "c_diet"), c("Exercise", "Outcome", "cost", "c_exercise"),
      c("Diet", "Success", "probability", "p_diet"),
      c("Exercise", "Success", "probability", "p_exercise"), c("", "Success", "qaly", "1"),
      c("", "Failure", "probability", "C"), c("", "Failure", "cost", "c_stent"),
      c("", "Failure", "qaly", "0.95")),
    scenarios = data.frame(
      scenario = rep(c("2.5% quantiles", "97.5% quantiles"), each = 2),
      input = c("p_diet", "p_exercise"),
      value = sprintf("%.17g", c(q_diet[1], q_exercise[1], q_diet[2], q_exercise[2]))))
  dt00_label <- "Diet or exercise, rdecision's vignette DT00"
  diet_res <- pex_run(diet)$summary
  diet_theirs <- dt00$dt$evaluate()
  diet_theirs <- diet_theirs[match(diet_res$strategy, diet_theirs$Programme), ]
  diet_runs <- pex_run_scenarios(diet)$runs
  diet_quantiles <- function(scenario, theirs, quantile) {
    ours <- diet_runs[diet_runs$scenario == scenario, ]
    theirs <- theirs[match(ours$strategy, theirs$Programme), ]
    at <- paste0(", both probabilities of success at their ", quantile, " quantiles")
    rbind(
      compare("rdecision", rdecision_source, dt00_label, paste0("cost", at), ours$strategy,
              ours$cost, theirs$Cost, exact(theirs$Cost)),
      compare("rdecision", rdecision_source, dt00_label, paste0("QALYs", at), ours$strategy,
              ours$qaly, theirs$QALY, exact(theirs$QALY)))
  }
  diet_same <- c(
    pex_threshold(diet, "c_exercise", "Exercise", wtp = 0, range = c(0, 5000))$thresholds,
    pex_threshold(diet, "p_exercise", "Exercise", wtp = 0, range = c(0, 1))$thresholds)
  same_cost <- c("cost of exercise at which both programmes cost the same",
                 "probability of success with exercise at which both programmes cost the same")
  closed_diet <- c(dt00$e_netc_diet, dt00$e_netc_exercise, dt00$e_icer,
                   dt00$e_cost_threshold, dt00$e_success_threshold)
  checks$rdecision_dt00 <- rbind(
    compare("rdecision", rdecision_source, dt00_label, "cost", diet_res$strategy,
            diet_res$cost, diet_theirs$Cost, exact(diet_theirs$Cost)),
    compare("rdecision", rdecision_source, dt00_label, "QALYs", diet_res$strategy,
            diet_res$qaly, diet_theirs$QALY, exact(diet_theirs$QALY)),
    compare("rdecision", rdecision_source, dt00_label, "ICER per QALY", "Exercise",
            icer_of(diet_res, "qaly"), dt00$icer, exact(dt00$icer)),
    diet_quantiles("2.5% quantiles", dt00$rs_025, "2.5%"),
    diet_quantiles("97.5% quantiles", dt00$rs_975, "97.5%"),
    compare("rdecision, closed forms", "Closed forms in rdecision's vignette DT00", dt00_label,
            c("cost", "cost", "ICER per QALY", same_cost), c(diet_res$strategy, rep("Exercise", 3)),
            c(diet_res$cost, icer_of(diet_res, "qaly"), diet_same), closed_diet,
            exact(closed_diet)),
    compare("rdecision threshold", rdecision_source, paste0(dt00_label, ", thresholds"),
            same_cost, "Exercise", diet_same, c(dt00$cost_threshold, dt00$success_threshold),
            c(0.1, 0.001))
  )

  # DT01: Evans et al.'s (1997) migraine tree, pex_example("migraine_tree"),
  # with the utilities of the 24 hours of an attack. rdecision's leaves A to E
  # are Sumatriptan's paths, and F to J Caffeine-Ergotamine's, in the order
  # of `leaf_nodes`. The vignette's one-way analysis sets the probability of
  # relief with sumatriptan 9.1 and 26.8 points above caffeine/ergotamine's,
  # the example's DSA low and high values. The vignette's tests, which its
  # code leaves out, also find the probabilities of relief at which the ICER
  # is each of Evans et al.'s three ICERs, and draw a tornado diagram of the
  # ICER with the cost of each drug drawn from a gamma distribution whose
  # shape is that cost; they are run here on the vignette's tree.
  dt01 <- rdecision_vignette("DT01-Sumatriptan.R")
  migraine <- pex_example("migraine_tree")
  mig <- pex_run(migraine)
  mig_s <- mig$summary
  dt01_label <- "Migraine, rdecision's vignette DT01"
  drugs <- c("Sumatriptan", "Caffeine-Ergotamine")
  leaf_nodes <- c("No recurrence", "Recurrence", "Endures attack", "Relief in ER",
                  "Hospitalisation")
  ep <- dt01$ep[order(dt01$ep$Leaf), ]
  paths <- mig$paths[match(paste(ep$d1, leaf_nodes),
                           paste(mig$paths$strategy, mig$paths$node)), ]
  path_of <- paste0("path ", ep$Leaf, " (", paths$path, ")")
  base <- list(cost = c(dt01$cost_s, dt01$cost_c), qaly = c(dt01$qaly_s, dt01$qaly_c))
  base <- lapply(base, \(x) x[match(mig_s$strategy, drugs)])
  # The ICER of Sumatriptan in a run of pex_run_dsa().
  dsa_icer <- function(runs, parameter, bound) {
    r <- runs[runs$parameter == parameter & runs$bound == bound, ]
    r <- r[match(drugs, r$strategy), ]
    (r$cost[1] - r$cost[2]) / (r$qaly[1] - r$qaly[2])
  }
  mig_dsa <- pex_run_dsa(migraine)$runs
  relief <- mig_dsa[mig_dsa$parameter == "p_relief_sumatriptan" &
                      mig_dsa$strategy == "Sumatriptan", ]
  relief <- relief[match(c("low", "high"), relief$bound), ]
  relief_at <- paste0(", p_relief_sumatriptan = ", relief$value, " (", relief$bound, ")")
  relief_icer <- c(dsa_icer(mig_dsa, "p_relief_sumatriptan", "low"),
                   dsa_icer(mig_dsa, "p_relief_sumatriptan", "high"))
  # The vignette's tests: the thresholds, then the tornado diagram.
  p_relief <- rdecision::ConstModVar$new("P(relief|sumatriptan)", "P", 0.558)
  dt01$e7$set_probability(p_relief)
  evans <- c(29366, 18950, 60839)
  searched <- list(c(0.5, 0.6), c(0.6, 0.7), c(0.4, 0.5))
  relief_same <- mapply(function(icer, range) {
    pex_threshold(migraine, "p_relief_sumatriptan", "Sumatriptan", wtp = icer,
                  range = range)$thresholds
  }, evans, searched)
  relief_theirs <- mapply(function(icer, range) {
    dt01$dt$threshold(index = list(dt01$e17), ref = list(dt01$e18), outcome = "ICER",
                      mvd = p_relief$description(), a = range[1], b = range[2],
                      lambda = icer, tol = 1e-4)
  }, evans, searched)
  c_suma <- rdecision::GammaModVar$new("Sumatriptan", "CAD", shape = 16.10, scale = 1)
  c_caff <- rdecision::GammaModVar$new("Caffeine", "CAD", shape = 1.32, scale = 1)
  for (e in c("e2", "e17")) dt01[[e]]$set_cost(c_suma)
  for (e in c("e10", "e18")) dt01[[e]]$set_cost(c_caff)
  tornado <- dt01$dt$tornado(index = dt01$e17, ref = dt01$e18, outcome = "ICER", draw = FALSE)
  tornado <- tornado[match(c("Sumatriptan", "Caffeine"), tornado$Description), ]
  mig_gamma <- migraine
  k <- match(c("c_sumatriptan", "c_caffeine"), mig_gamma$parameters$name)
  mig_gamma$parameters$dsa_low[k] <- stats::qgamma(0.025, shape = c(16.10, 1.32))
  mig_gamma$parameters$dsa_high[k] <- stats::qgamma(0.975, shape = c(16.10, 1.32))
  gamma_dsa <- pex_run_dsa(mig_gamma)$runs
  gamma_icer <- c(dsa_icer(gamma_dsa, "c_sumatriptan", "low"),
                  dsa_icer(gamma_dsa, "c_caffeine", "low"),
                  dsa_icer(gamma_dsa, "c_sumatriptan", "high"),
                  dsa_icer(gamma_dsa, "c_caffeine", "high"))
  gamma_ref <- c(tornado$outcome.min, tornado$outcome.max)
  gamma_at <- paste0("ICER per QALY, ", c("c_sumatriptan", "c_caffeine"), " at the ",
                     rep(c("2.5%", "97.5%"), each = 2), " quantile of a gamma distribution",
                     " with shape ", c("16.1", "1.32"), " and scale 1")
  dt01_dsa <- paste0(dt01_label, ", one-way analyses")
  checks$rdecision_dt01 <- rbind(
    compare("rdecision", rdecision_source, dt01_label, paste("probability of", path_of), ep$d1,
            paths$probability, ep$Probability, exact(ep$Probability)),
    compare("rdecision", rdecision_source, dt01_label, paste("cost x probability of", path_of),
            ep$d1, paths$probability * paths$cost, ep$Cost, exact(ep$Cost)),
    compare("rdecision", rdecision_source, dt01_label, paste("QALYs x probability of", path_of),
            ep$d1, paths$probability * paths$qaly, ep$QALY, exact(ep$QALY)),
    compare("rdecision", rdecision_source, dt01_label, "cost", mig_s$strategy, mig_s$cost,
            base$cost, exact(base$cost)),
    compare("rdecision", rdecision_source, dt01_label, "QALYs", mig_s$strategy, mig_s$qaly,
            base$qaly, exact(base$qaly)),
    compare("rdecision", rdecision_source, dt01_label, "ICER per QALY", "Sumatriptan",
            icer_of(mig_s, "qaly"), dt01$icer, exact(dt01$icer)),
    compare("sensitivity analysis", rdecision_source, dt01_dsa, paste0("cost", relief_at),
            "Sumatriptan", relief$cost, c(dt01$cost_s_lower, dt01$cost_s_upper),
            exact(c(dt01$cost_s_lower, dt01$cost_s_upper))),
    compare("sensitivity analysis", rdecision_source, dt01_dsa, paste0("QALYs", relief_at),
            "Sumatriptan", relief$qaly, c(dt01$qaly_s_lower, dt01$qaly_s_upper),
            exact(c(dt01$qaly_s_lower, dt01$qaly_s_upper))),
    compare("sensitivity analysis", rdecision_source, dt01_dsa,
            paste0("ICER per QALY", relief_at), "Sumatriptan", relief_icer,
            c(dt01$icer_lower, dt01$icer_upper), exact(c(dt01$icer_lower, dt01$icer_upper))),
    compare("sensitivity analysis", rdecision_source, dt01_dsa, gamma_at, "Sumatriptan",
            gamma_icer, gamma_ref, exact(gamma_ref)),
    compare("rdecision threshold", rdecision_source, paste0(dt01_label, ", thresholds"),
            paste0("probability of relief with sumatriptan at which the ICER is ",
                   format(evans, big.mark = ",")),
            "Sumatriptan", relief_same, relief_theirs, 1e-4)
  )

  # DT02: Jenks et al.'s (2016) tree of a chlorhexidine dressing (Tegaderm)
  # against a standard dressing for a catheter, which counts costs only. A
  # catheter may cause a bloodstream infection (CRBSI), then a local
  # infection (LSI), then dermatitis. The vignette's tornado diagram sets each
  # input at the 2.5% and the 97.5% quantile of its distribution, here its DSA
  # low and high values, and gives the saving with Tegaderm. Its scenario of a
  # baseline CRBSI rate of 0.3 per 1,000 catheter days finds the hazard ratio
  # of CRBSI with Tegaderm and the cost of a CRBSI at which Tegaderm saves
  # nothing. Each complication's probability is the same on every path of a
  # strategy, so a strategy's cost is its dressings plus each complication's
  # probability times its cost, and both thresholds have closed forms. The
  # paths are compared in that scenario, whose tree the vignette's code ends
  # with: rdecision's leaves t01 to t14 are Standard's and t31 to t44
  # Tegaderm's.
  dt02 <- rdecision_vignette("DT02-Tegaderm.R")
  gamma_q <- function(mean, sd) {
    stats::qgamma(c(0.025, 0.975), shape = (mean / sd)^2, scale = sd^2 / mean)
  }
  lnorm_q <- function(mean, sd) {
    s <- sqrt(log(1 + (sd / mean)^2))
    stats::qlnorm(c(0.025, 0.975), log(mean) - s^2 / 2, s)
  }
  hr_sd <- (0.868 - 0.186) / (2 * 1.96)
  limits <- rbind(gamma_q(1.48, 0.12), gamma_q(0.14, 0.5), stats::qbeta(c(0.025, 0.975), 1, 475),
                  lnorm_q(0.402, hr_sd), lnorm_q(0.402, hr_sd), lnorm_q(1, 0.5),
                  gamma_q(9900, 3000), gamma_q(100, 30), gamma_q(6, 3), gamma_q(3, 2),
                  gamma_q(10, 5))
  crbsi <- c("CRBSI", "No CRBSI")
  lsi <- paste0(rep(crbsi, each = 2), ", ", c("LSI", "no LSI"))
  derm <- paste0(rep(lsi, each = 2), ", ", c("dermatitis", "no dermatitis"))
  event <- c(crbsi[1], lsi[c(1, 3)], derm[c(1, 3, 5, 7)])
  of_event <- \(x) x[c(1, 2, 2, 3, 3, 3, 3)]
  teg <- pex_model(
    name = "Tegaderm", type = "decision_tree",
    settings = pex_settings(currency = "GBP", comparator = "Standard"),
    strategies = c("Standard", "Tegaderm"),
    parameters = data.frame(
      name = c("r_crbsi", "r_lsi", "r_derm", "hr_crbsi", "hr_lsi", "rr_derm", "c_crbsi",
               "c_lsi", "c_derm", "n_dressings", "n_cathdays"),
      description = c("Baseline CRBSI rate", "Baseline LSI rate", "Baseline dermatitis risk",
                      "Tegaderm CRBSI HR", "Tegaderm LSI HR", "Tegaderm Dermatitis RR",
                      "CRBSI cost", "LSI cost", "Dermatitis cost", "No. dressings",
                      "No. days with catheter"),
      value = c(1.48, 0.14, 1 / 476, 0.402, 0.402, 1, 9900, 100, 6, 3, 10),
      dsa_low = limits[, 1], dsa_high = limits[, 2]),
    calculations = data.frame(
      name = c("p_crbsi", "p_lsi"),
      expression = c("r_crbsi * n_cathdays / 1000", "r_lsi * n_cathdays / 1000")),
    nodes = data.frame(name = c("Dressing", crbsi, lsi, derm),
                       parent = c("", "Dressing", "Dressing", rep(crbsi, each = 2),
                                  rep(lsi, each = 2))),
    node_values = tree_values(
      c("Standard", "Dressing", "cost", "1.54 * n_dressings"),
      c("Tegaderm", "Dressing", "cost", "6.26 * n_dressings"),
      cbind("Standard", event, "probability", of_event(c("p_crbsi", "p_lsi", "r_derm"))),
      cbind("Tegaderm", event, "probability",
            of_event(c("p_crbsi * hr_crbsi", "p_lsi * hr_lsi", "r_derm * rr_derm"))),
      cbind("", event, "cost", of_event(c("c_crbsi", "c_lsi", "c_derm"))),
      cbind("", setdiff(c(crbsi, lsi, derm), event), "probability", "C")))
  dt02_label <- "Tegaderm, rdecision's vignette DT02"
  teg_res <- pex_run(teg)$summary
  teg_theirs <- dt02$RES[match(teg_res$strategy, dt02$RES$d1), ]
  teg_dsa <- pex_run_dsa(teg)$runs
  standard <- teg_dsa[teg_dsa$strategy == "Standard", ]
  tegaderm <- teg_dsa[teg_dsa$strategy == "Tegaderm", ]
  to <- dt02$to[match(standard$description, dt02$to$Description), ]
  to_saving <- ifelse(standard$bound == "low", to$outcome.min, to$outcome.max)
  teg_low <- teg
  teg_low$parameters$value[teg_low$parameters$name == "r_crbsi"] <- 0.3
  low <- pex_run(teg_low)
  low_theirs <- dt02$DT$evaluate()
  low_theirs <- low_theirs[match(low$summary$strategy, low_theirs$d1), ]
  leaves <- c("t01", "t02", "t03", "t04", "t11", "t12", "t13", "t14",
              "t41", "t42", "t43", "t44", "t31", "t32", "t33", "t34")
  lp <- dt02$DT$evaluate(by = "path")
  lp <- lp[match(leaves, lp$Leaf), ]
  low_paths <- low$paths[match(paste(lp$d1, derm),
                               paste(low$paths$strategy, low$paths$node)), ]
  leaf_of <- paste0("path to ", lp$Leaf, " (", low_paths$path, ")")
  teg_same <- c(
    pex_threshold(teg_low, "hr_crbsi", "Tegaderm", wtp = 0, range = c(0.1, 0.9))$thresholds,
    pex_threshold(teg_low, "c_crbsi", "Tegaderm", wtp = 0, range = c(0, 9900))$thresholds)
  # Tegaderm's extra cost but for its effect on CRBSI: dressings, LSI and
  # dermatitis.
  p_crbsi <- 0.3 * 10 / 1000
  extra <- (6.26 - 1.54) * 3 + 0.14 * 10 / 1000 * (0.402 - 1) * 100 + (1 - 1) / 476 * 6
  closed_teg <- c(1 - extra / (p_crbsi * 9900), extra / (p_crbsi * (1 - 0.402)))
  same_saving <- c("hazard ratio of CRBSI with Tegaderm at which both dressings cost the same",
                   "cost of a CRBSI at which both dressings cost the same")
  dt02_low <- paste0(dt02_label, ", baseline CRBSI rate 0.3")
  checks$rdecision_dt02 <- rbind(
    compare("rdecision", rdecision_source, dt02_label, "cost", teg_res$strategy, teg_res$cost,
            teg_theirs$Cost, exact(teg_theirs$Cost)),
    compare("sensitivity analysis", rdecision_source, paste0(dt02_label, ", one-way analyses"),
            paste0("saving with Tegaderm, ", standard$parameter, " = ", signif(standard$value, 4),
                   " (", standard$bound, ")"),
            "Tegaderm", standard$cost - tegaderm$cost, to_saving, exact(to_saving)),
    compare("rdecision", rdecision_source, dt02_low, paste("probability of", leaf_of), lp$d1,
            low_paths$probability, lp$Probability, exact(lp$Probability)),
    compare("rdecision", rdecision_source, dt02_low, paste("cost x probability of", leaf_of),
            lp$d1, low_paths$probability * low_paths$cost, lp$Cost, exact(lp$Cost)),
    compare("rdecision", rdecision_source, dt02_low, "cost", low$summary$strategy,
            low$summary$cost, low_theirs$Cost, exact(low_theirs$Cost)),
    compare("rdecision threshold", rdecision_source, paste0(dt02_low, ", thresholds"),
            same_saving, "Tegaderm", teg_same, c(dt02$hr_threshold, dt02$c_crbsi_threshold),
            c(0.01, 10)),
    compare("rdecision, closed forms", "Closed forms", paste0(dt02_low, ", thresholds"),
            same_saving, "Tegaderm", teg_same, closed_teg, exact(closed_teg))
  )

  # Published numbers: Evans et al.'s ICERs, which a tree of their published
  # inputs reproduces only within 5%, the tolerance of rdecision's vignette
  # (the base case is in their abstract; the vignette quotes the others from
  # their Table VIII); paths A and H of Box 2.3 of Briggs et al. (2006),
  # with utilities over the attack rather than QALYs, and the hazard ratio
  # threshold of Jenks et al. (2016), both as the vignettes quote them.
  box <- paths[match(c("A", "H"), ep$Leaf), ]
  checks$rdecision_published <- rbind(
    compare("published, within 5%", "Evans et al. (1997)", "Migraine",
            paste0("ICER per QALY", c("", paste0(", relief ", c("9.1", "26.8"),
                                                " points above caffeine/ergotamine's"))),
            "Sumatriptan", c(icer_of(mig_s, "qaly"), relief_icer), evans[c(1, 3, 2)],
            0.05 * evans[c(1, 3, 2)]),
    compare("published", "Briggs et al. (2006)", "Migraine, Box 2.3",
            paste(c("probability", "cost x probability", "utility x probability"),
                  rep(c("of path A (relief, no recurrence)", "of path H (no relief, endures)"),
                      each = 3)),
            rep(drugs, each = 3),
            as.vector(rbind(box$probability, box$probability * box$cost,
                            box$probability * box$qaly * 365.25)),
            c(0.331, 5.34, 0.33, 0.571, 0.75, -0.17), c(5e-4, 0.005, 0.005, 5e-4, 0.005, 0.005)),
    compare("published", "Jenks et al. (2016)", "Tegaderm, baseline CRBSI rate 0.3",
            same_saving[1], "Tegaderm", teg_same[1], 0.53, 0.005)
  )


  # rdecision's vignettes SM00, SM01 and SM02 build Markov cohort models (its
  # semi-Markov models), which PExEasy builds as models of its own (D132).
  # rdecision counts the cohort at the end of each cycle and discounts each
  # cycle at its end: PExEasy's correction and discount_timing "end". The
  # numbers agree exactly, but for the PSAs, whose means and standard
  # deviations of the differences agree within n_se standard errors of the
  # difference, and the published numbers, which the vignettes' tests quote
  # with tolerances.
  # Each strategy's mean cost and effect and the standard deviations of the
  # differences, each with its standard error (that of a standard deviation
  # by the delta method, from the fourth central moment).
  psa_moments <- function(cost, effect) {
    mean_se <- function(x) c(mean(x), stats::sd(x) / sqrt(length(x)))
    sd_se <- function(x) {
      s <- stats::sd(x)
      c(s, sqrt((mean((x - mean(x))^4) - s^4) / length(x)) / (2 * s))
    }
    rbind(mean_se(cost[, 1]), mean_se(cost[, 2]), mean_se(effect[, 1]), mean_se(effect[, 2]),
          sd_se(cost[, 2] - cost[, 1]), sd_se(effect[, 2] - effect[, 1]))
  }
  psa_rows <- function(source, model, strategies, effect, ours, theirs) {
    compare("rdecision PSA", source, model,
            c("mean cost", "mean cost", paste("mean", effect), paste("mean", effect),
              "SD of the incremental cost", paste("SD of the incremental", effect)),
            strategies[c(1, 2, 1, 2, 2, 2)], ours[, 1], theirs[, 1],
            n_se * sqrt(ours[, 2]^2 + theirs[, 2]^2))
  }
  # A series by cycle, by its value where PExEasy and rdecision differ most
  # for the allowed difference.
  worst_cycle <- function(model, quantity, strategy, pex, theirs) {
    k <- which.max(abs(pex - theirs) / exact(theirs))
    compare("rdecision", rdecision_source, model,
            paste0(quantity, ", by cycle k = 1 to ", length(pex),
                   " (largest relative difference at k = ", k, ")"),
            strategy, pex[k], theirs[k], exact(theirs[k]))
  }

  # SM00: Sonnenberg and Beck's (1993) prosthetic heart valve: 10,000 people
  # start in Well, 25 yearly cycles, no discounting. The vignette's tests
  # quote their Table 2: the people in each state, the utility of the cycle
  # (the "cycle sum") and the "cumulative utility", as whole numbers. Cycles
  # 1 and 2 are compared here to the published digits; cycles 23 and 24
  # within the tolerances of the tests of cycle 23: 1, but 5 for the
  # cumulative utility, 23,752 after both (the test of cycle 24's utility
  # takes it per person, which sets no limit).
  sm00 <- rdecision_vignette("SM00-PHV.R")
  phv_states <- c("Well", "Disabled", "Dead")
  phv <- pex_model(
    name = "Prosthetic heart valve",
    settings = pex_settings(cycle_length = 1, n_cycles = 25, discount_costs = 0,
                            discount_effects = 0, discount_timing = "end", correction = "end"),
    states = data.frame(name = phv_states, initial = c(1, 0, 0), dead = c(FALSE, FALSE, TRUE)),
    strategies = "Prosthetic valve",
    parameters = data.frame(name = c("p_disabled", "p_dead_well", "p_dead_disabled", "u_disabled"),
                            value = c(0.2, 0.2, 0.4, 0.7)),
    transitions = data.frame(
      from = c("Well", "Well", "Well", "Disabled", "Disabled", "Dead"),
      to = c("Well", "Disabled", "Dead", "Disabled", "Dead", "Dead"),
      expression = c("C", "p_disabled", "p_dead_well", "C", "p_dead_disabled", "1")),
    state_values = data.frame(state = c("Well", "Disabled"), value = "utility",
                              expression = c("1", "u_disabled")))
  phv_res <- pex_run(phv)
  phv_qaly <- phv_res$cycles[[1L]]$qaly
  phv_ours <- cbind(phv_res$trace[[1L]][-1L, phv_states] * 10000, "cycle sum" = phv_qaly * 10000,
                    "cumulative utility" = cumsum(phv_qaly) * 10000)
  phv_label <- "Prosthetic heart valve, rdecision's vignette SM00"
  sb <- data.frame(
    cycle = rep(c(1, 2, 23, 24), each = 5),
    what = colnames(phv_ours),
    value = c(6000, 2000, 2000, 7400, 7400, 3600, 2400, 4000, 5280, 12680,
              0, 1, 9999, 0, 23752, 0, 0, 10000, 0, 23752),
    allowed = c(rep(0.5, 10), rep(c(1, 1, 1, 1, 5), 2)))
  sb_rows <- function(check, cycles) {
    r <- sb[sb$cycle %in% cycles, ]
    compare(check, "Sonnenberg and Beck (1993)",
            paste0("Prosthetic heart valve, 10,000 people, cycles ", cycles[1], " and ", cycles[2]),
            paste0(r$what, ", cycle ", r$cycle), "Prosthetic valve",
            phv_ours[cbind(r$cycle, match(r$what, colnames(phv_ours)))], r$value, r$allowed)
  }
  checks$rdecision_sm00 <- rbind(
    do.call(rbind, lapply(phv_states, function(s) {
      worst_cycle(phv_label, paste("people in", s, "(of 10,000)"), "Prosthetic valve",
                  phv_ours[, s], sm00$mt[[s]][-1L])
    })),
    worst_cycle(phv_label, "QALYs of the cycle", "Prosthetic valve", phv_qaly, sm00$mt$QALY[-1L]),
    compare("rdecision", rdecision_source, phv_label, "QALYs", "Prosthetic valve",
            phv_res$summary$qaly, sum(sm00$mt$QALY), exact(sum(sm00$mt$QALY))),
    sb_rows("published", c(1, 2)),
    sb_rows("published, within rdecision's tolerances", c(23, 24))
  )

  # SM01: the HIV model of Chancellor et al. (1997), as in Briggs et al.
  # (2006) and PExEasy's example "hiv": 20 yearly cycles, costs discounted
  # at 6%, life years. The vignette's lamivudine costs 2,087 a year (the
  # example's 2,086.5), and each state's direct medical and community care
  # costs are two gamma parameters with standard errors equal to their means
  # (shape 1), whose sum the example has as one. Its probability from A to
  # AIDS with combination therapy divides the transitions from A to AIDS by
  # those from AIDS (`pAC <- RR * nAC / nC`); it runs here with those from
  # A, as in Briggs et al. and in its own PSA. It runs the model without and
  # with a half-cycle correction, which it applies to the cohort and the life
  # years but not to the costs: PExEasy's correction "trapezoid" for the
  # life years and "end" for the costs. Its PSA (1,000 runs) draws the
  # relative risk from a lognormal distribution given by its mean, 0.509,
  # and standard deviation (LN7); PExEasy's lognormal takes the median,
  # exp(log(mean) - s2 / 2), and the standard deviation of the logarithm,
  # sqrt(s2), with s2 = log(1 + (sd / mean)^2). The vignette shows the 1,000
  # runs of Briggs et al.'s workbook next to it (rdecision's data
  # BriggsEx47, rounded to 0.01 life years and whole pounds but the first),
  # which correct half cycles for the costs too: they are compared with
  # PExEasy's example as it is, whose relative risk has the median 0.509, with
  # the correction "trapezoid" and the costs in two parts.
  set.seed(2026)
  sm01 <- rdecision_vignette(
    "SM01-HIV.R", replace = list("pAC <- RR * nAC/nC" = quote(pAC <- RR * nAC / nA)),
    first = c("dmca", "dmcb", "dmcc", "ccca", "cccb", "cccc", "cLam", "RR", "el.mono",
              "cost.mono", "el.comb", "cost.comb", "icer"))
  hiv_first <- sm01$.first
  hiv_two_part <- function(correction, rr = NULL, c_lami = NULL) {
    m <- pex_example("hiv")
    m$settings$correction <- correction
    p <- m$parameters
    if (!is.null(rr)) p[p$name == "rr_comb", c("value", "se")] <- as.list(rr)
    if (!is.null(c_lami)) p$value[p$name == "c_lami"] <- c_lami
    part <- p[rep(match("c_med_A", p$name), 6L), ]
    part$name <- paste0("c_", c("dm", "cc"), "_", rep(c("A", "B", "C"), each = 2L))
    part$description <- paste(c("Direct medical", "Community care"), "costs in state",
                              rep(c("A", "B", "C"), each = 2L), "per year")
    part$value <- part$se <- unname(unlist(hiv_first[c("dmca", "ccca", "dmcb", "cccb", "dmcc",
                                                       "cccc")]))
    part$dsa_low <- part$dsa_high <- NA
    m$parameters <- rbind(p[!startsWith(p$name, "c_med_"), ], part)
    m$state_values$expression <- sub("^c_med_([ABC])$", "c_dm_\\1 + c_cc_\\1",
                                     m$state_values$expression)
    pex_dsa_fill_ranges(m)
  }
  rr_s2 <- log(1 + (sm01$RR$SD() / sm01$RR$mean())^2)
  rr_lognormal <- c(sm01$RR$mean() * exp(-rr_s2 / 2), sqrt(rr_s2))
  hiv_end <- pex_run(hiv_two_part("end", c(hiv_first$RR, rr_lognormal[2]),
                                  hiv_first$cLam))$summary
  hiv_trap <- pex_run(hiv_two_part("trapezoid", c(hiv_first$RR, rr_lognormal[2]),
                                   hiv_first$cLam))$summary
  hiv_label <- "HIV, rdecision's vignette SM01"
  hiv_theirs <- c(hiv_first$el.mono, hiv_first$el.comb, hiv_first$cost.mono, hiv_first$cost.comb,
                  hiv_first$icer, sm01$el.mono.hcc, sm01$el.comb.hcc, sm01$icer.hcc)
  hiv_ours <- c(hiv_end$ly, hiv_end$cost, icer_of(hiv_end, "ly"), hiv_trap$ly,
                (hiv_end$cost[2] - hiv_end$cost[1]) / (hiv_trap$ly[2] - hiv_trap$ly[1]))
  # PExEasy's PSAs of 10,000 samples, the same with either correction.
  sm01_psa <- function(correction, rr = NULL, c_lami = NULL) {
    pex_run_psa(hiv_two_part(correction, rr, c_lami), n_sim = 10000, seed = 2027)
  }
  sm01_trap <- sm01_psa("trapezoid", rr_lognormal, hiv_first$cLam)
  sm01_end <- sm01_psa("end", rr_lognormal, hiv_first$cLam)
  workbook_trap <- sm01_psa("trapezoid")
  briggs <- new.env()
  utils::data("BriggsEx47", package = "rdecision", envir = briggs)
  briggs <- briggs$BriggsEx47
  hiv_psa_label <- "PSA (1,000 runs; PExEasy 10,000 samples)"
  checks$rdecision_sm01 <- rbind(
    compare("rdecision", rdecision_source, hiv_label,
            c("life years", "life years", "cost", "cost", "ICER per life year",
              "life years, half-cycle correction", "life years, half-cycle correction",
              "ICER per life year, half-cycle correction of the life years"),
            c(hiv_end$strategy, hiv_end$strategy, "Combination", hiv_end$strategy, "Combination"),
            hiv_ours, hiv_theirs, exact(hiv_theirs)),
    psa_rows(rdecision_source, paste0(hiv_label, ", ", hiv_psa_label), hiv_end$strategy,
             "life years", psa_moments(sm01_end$cost, sm01_trap$ly),
             psa_moments(sm01$psa[, c("cost.mono", "cost.comb")],
                         sm01$psa[, c("el.mono", "el.comb")])),
    psa_rows("Briggs et al. (2006), their workbook's runs (rdecision's BriggsEx47)",
             paste0("HIV, ", hiv_psa_label), hiv_end$strategy, "life years",
             psa_moments(workbook_trap$cost, workbook_trap$ly),
             psa_moments(cbind(briggs$Mono.Cost, briggs$Comb.Cost),
                         cbind(briggs$Mono.LYs, briggs$Comb.LYs)))
  )

  # SM02: Dong and Buxton's (2006) total knee replacement with conventional
  # or computer-assisted surgery (CAS): 1,000 people over 120 monthly cycles,
  # costs and QALYs discounted at 3.5%. rdecision puts the cost of each
  # operation on the transitions into the states that are operations
  # (complex and simple revision, other treatments), and that of the first
  # operation on the transitions out of its state, A, which everyone leaves
  # in the first cycle. PExEasy puts them in `entry_values`: the first
  # operation's on entering B, C and D in the first cycle. CAS costs 235 more
  # per operation but other treatments, and takes 34% off each probability
  # of a transition into serious complications (B), which goes to the rest
  # of the row (the complement). The vignette counts the QALYs with its
  # default half-cycle correction, which also discounts each cycle at its
  # middle, (1 + r)^-(t - 1/2)h: PExEasy's correction "trapezoid", which
  # discounts at the end, times (1 + r)^(h/2). Its PSA draws each row of
  # transition probabilities from a Dirichlet distribution with parameters
  # 1,000 times the probabilities, which PExEasy draws as gamma counts
  # divided by their row's total; the utilities from beta distributions
  # given by their means and "sample sizes" nu; the costs from gamma
  # distributions with standard deviations from published ranges (that of
  # CAS 4 times the first operation's, relative to the costs); and the
  # effect of CAS from a lognormal distribution with median 0.34 and
  # standard deviation of the logarithm log(1.25). It runs here 2,000 times
  # rather than 250, for a closer comparison. Dong and Buxton's Table 4, as
  # the vignette's tests quote it, sums each month's people in a state, in
  # per cent of the cohort; the tests take its numbers within 0.2 percentage
  # points, 100 pounds and 0.25 QALYs a person, and the differences within
  # 50 pounds and 0.005 QALYs. Their test of the QALYs with CAS sets a
  # relative tolerance of 250, which is no limit; here it is 0.25 too.
  set.seed(2026)
  sm02 <- rdecision_vignette("SM02-TKR.R", replace = list("nruns <- 250L" = quote(nruns <- 2000L)))
  tkr_ids <- names(sm02$states)
  tkr_p <- sm02$Pt
  dimnames(tkr_p) <- list(tkr_ids, tkr_ids)
  tkr_comp <- is.na(tkr_p)
  tkr_p[tkr_comp] <- (1 - rowSums(tkr_p, na.rm = TRUE))[row(tkr_p)[tkr_comp]]
  tkr_cell <- which(tkr_p > 0, arr.ind = TRUE)
  tkr_cell <- tkr_cell[order(tkr_cell[, 1L], tkr_cell[, 2L]), ]
  tkr_from <- tkr_ids[tkr_cell[, 1L]]
  tkr_to <- tkr_ids[tkr_cell[, 2L]]
  tkr_drawn <- tkr_from != "I"
  tkr_g <- paste0("g_", tkr_from, tkr_to)[tkr_drawn]
  tkr_count <- 1000 * tkr_p[tkr_cell][tkr_drawn]
  tkr_tr <- ifelse(tkr_comp[tkr_cell], "C", paste0("g_", tkr_from, tkr_to, " / tot_", tkr_from))
  tkr_tr[!tkr_drawn] <- "1"
  tkr_u <- vapply(tkr_ids[1:8], \(s) sm02[[paste0("utility_", s)]], 0)
  tkr_nu <- vapply(tkr_ids[1:8], \(s) sm02[[paste0("utility_", s, "_nu")]], 0)
  tkr_cost <- vapply(c("A", "E", "F", "G"), \(s) sm02[[paste0("cost_", s)]], 0)
  tkr_cost_sd <- vapply(c("A", "E", "F", "G"), \(s) sm02[[paste0("cost_", s, "_stdev")]], 0)
  tkr_strategies <- c("Conventional", "Computer-assisted")
  tkr_entry <- c(rep("ifelse(cycle == 1, c_A, 0)", 3), "c_E", "c_F", "c_G")
  tkr <- pex_model(
    name = "Total knee replacement",
    settings = pex_settings(cycle_length = 1 / 12, n_cycles = 120, discount_costs = 0.035,
                            discount_effects = 0.035, discount_timing = "end",
                            correction = "end", currency = "GBP", comparator = "Conventional"),
    states = data.frame(name = tkr_ids, description = unname(sm02$states),
                        initial = c(1, rep(0, 8)), dead = c(rep(FALSE, 8), TRUE)),
    strategies = tkr_strategies, cost_categories = "operations",
    parameters = data.frame(
      name = c(tkr_g, paste0("u_", tkr_ids[1:8]), paste0("c_", names(tkr_cost)), "c_CAS",
               "cas_effect"),
      value = unname(c(tkr_count, tkr_u, tkr_cost, sm02$cost_CAS, sm02$CAS_effect_mean)),
      dist = c(rep("gamma", length(tkr_g)), rep("beta", 8), rep("gamma", 5), "lognormal"),
      se = unname(c(sqrt(tkr_count), sqrt(tkr_u * (1 - tkr_u) / (tkr_nu + 1)), tkr_cost_sd,
                    sm02$cost_CAS_stdev, log(sm02$CAS_effect_sd)))),
    calculations = data.frame(
      name = paste0("tot_", tkr_ids[1:8]),
      expression = vapply(tkr_ids[1:8], function(s) {
        paste(tkr_g[tkr_from[tkr_drawn] == s], collapse = " + ")
      }, "", USE.NAMES = FALSE)),
    transitions = data.frame(
      strategy = rep(tkr_strategies, each = length(tkr_tr)), from = tkr_from, to = tkr_to,
      expression = c(tkr_tr, ifelse(tkr_to == "B", paste0(tkr_tr, " * (1 - cas_effect)"),
                                    tkr_tr))),
    state_values = data.frame(state = tkr_ids[1:8], value = "utility",
                              expression = paste0("u_", tkr_ids[1:8])),
    entry_values = data.frame(
      strategy = rep(tkr_strategies, each = 6), state = c("B", "C", "D", "E", "F", "G"),
      value = "operations",
      expression = c(tkr_entry, sub("c_([AEF])", "(c_\\1 + c_CAS)", tkr_entry))))
  tkr_trapezoid <- tkr
  tkr_trapezoid$settings$correction <- "trapezoid"
  tkr_middle <- (1 + tkr$settings$discount_effects)^(tkr$settings$cycle_length / 2)
  tkr_end <- pex_run(tkr)
  tkr_qaly <- pex_run(tkr_trapezoid)$summary$qaly * tkr_middle
  # Table 4 after 10 years: each month's people in B, C, E and F added up and
  # those dead, in per cent of the cohort, and the cost and QALYs per person.
  table4_pex <- function(k) {
    shares <- tkr_end$trace[[k]] * 100
    c(colSums(shares[, c("B", "C", "E", "F")]), shares[121L, "I"], tkr_end$summary$cost[k],
      tkr_qaly[k])
  }
  table4_rdecision <- function(trace) {
    c(colSums(trace[, sm02$states[c("B", "C", "E", "F")]]) / 10,
      trace[121L, sm02$states[["I"]]] / 10, sum(trace$Cost), sum(trace$QALY))
  }
  tkr_ours <- c(table4_pex(1L), table4_pex(2L))
  tkr_theirs <- c(table4_rdecision(sm02$SMM_base_10years),
                  table4_rdecision(sm02$SMM_CAS_10years))
  tkr_ours <- c(tkr_ours, tkr_ours[13:14] - tkr_ours[6:7])
  tkr_theirs <- c(tkr_theirs, tkr_theirs[13:14] - tkr_theirs[6:7])
  tkr_what <- c(paste0("cumulative ", c("serious complication", "minor complication",
                                        "complex revision", "simple revision", "death"), " (%)"),
                "cost", "QALYs")
  tkr_what <- c(tkr_what, tkr_what, "incremental cost", "incremental QALYs")
  tkr_by <- c(rep(tkr_strategies, each = 7), rep(tkr_strategies[2], 2))
  cost_col <- grep("^Discounted costs", colnames(sm02$t4_CS))
  tkr_psa_of <- function(col) {
    cbind(sm02$t4_CS_PSA[10L, col, ], sm02$t4_CAS_PSA[10L, col, ]) / 1000
  }
  tkr_psa_end <- pex_run_psa(tkr, n_sim = 10000, seed = 2027)
  tkr_psa_trapezoid <- pex_run_psa(tkr_trapezoid, n_sim = 10000, seed = 2027)
  checks$rdecision_sm02 <- rbind(
    compare("rdecision", rdecision_source,
            "Knee replacement, rdecision's vignette SM02, after 10 years", tkr_what, tkr_by,
            tkr_ours, tkr_theirs, exact(tkr_theirs)),
    compare("published, within rdecision's tolerances", "Dong and Buxton (2006)",
            "Knee replacement, Table 4 after 10 years", tkr_what, tkr_by, tkr_ours,
            c(87.32, 135.87, 5.13, 2.55, 37.10, 7791.2889, 5.5264,
              58.14, 136.52, 3.56, 1.89, 37.06, 7208.6714, 5.5412, -583, 0.0164),
            c(rep(c(0.2, 0.2, 0.2, 0.2, 0.2, 100, 0.25), 2), 50, 0.005)),
    psa_rows(rdecision_source,
             paste("Knee replacement, rdecision's vignette SM02, PSA",
                   "(2,000 runs; PExEasy 10,000 samples)"),
             tkr_strategies, "QALYs",
             psa_moments(tkr_psa_end$cost, tkr_psa_trapezoid$qaly * tkr_middle),
             psa_moments(tkr_psa_of(cost_col), tkr_psa_of("Discounted QALYs")))
  )
}

# Results ------------------------------------------------------------------------

results <- do.call(rbind, checks)
rownames(results) <- NULL
path <- file.path("vignettes", "articles", "pexeasy-validation.csv")
utils::write.csv(results, path, row.names = FALSE)
by_model <- stats::aggregate(cbind(numbers = 1, agree = agree) ~ check + source + model,
                             data = results, FUN = sum)
print(by_model[order(match(by_model$check, unique(results$check))), ], row.names = FALSE)
if (!all(results$agree)) stop("Some results differ; see ", path, call. = FALSE)
cat(nrow(results), "numbers compared; all agree. Written to", path, "\n")
