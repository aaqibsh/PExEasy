# Tests for R/pex_methods_f.R

test_that("pex_methods writes the methods of the HIV model in Markdown", {
  md <- pex_methods(pex_example("hiv"))
  expect_match(md, "^# Methods: HIV: combination versus monotherapy\n")
  for (x in c("A Markov cohort model with 4 health states", "Monotherapy (the comparator)",
              "20 cycles of 1 year", "$$m_t = m_{t-1} P_t", "\\bar m_t = m_t$$",
              "$$d_t = (1 + r)^{-t h}$$", "$r$ = 6% for costs and 0% for QALYs and life years",
              "$h$ = 1 year", "$T$ = 20 cycles", "\\mathrm{INMB}_j", "`rr_comb`",
              "No sensitivity analysis was run.", "GBP 6,276 per QALY gained", "Husereau D",
              "## Budget impact", "Sullivan SD")) {
    expect_match(md, x, fixed = TRUE)
  }
  for (x in c("Elbasha", "Strong M", "a_{t,s}", "\\tilde S", "Gaussian copula")) {
    expect_false(grepl(x, md, fixed = TRUE))
  }
  heads <- regmatches(md, gregexpr("(?m)^## .*$", md, perl = TRUE))[[1]]
  expect_identical(heads, paste("##", c("Model description", "Key points", "Model structure",
                                        "Calculations", "Inputs", "Transitions",
                                        "Costs and utilities", "Sensitivity analyses",
                                        "Budget impact", "Base-case results",
                                        "CHEERS 2022 checklist", "Software and references")))
})

test_that("pex_methods describes the checks, the PSAs of every run and a DCEA", {
  m <- pex_example("hiv")
  md <- pex_methods(m, verify = pex_verify(m),
                    psa_scenarios = pex_run_psa_scenarios(m, n_sim = 20, seed = 1),
                    dcea = pex_dcea(m, patients = 1000))
  for (h in c("## Verification", "## Probabilistic analysis of every scenario and subgroup",
              "## Distributional cost-effectiveness analysis")) {
    expect_match(md, h, fixed = TRUE)
  }
  expect_match(md, "Love-Koh J, Cookson R", fixed = TRUE)
  expect_match(md, "Robson M, Asaria M", fixed = TRUE)
  expect_false(grepl("Love-Koh J", pex_methods(m), fixed = TRUE))
})

test_that("pex_cheers fills in the CHEERS 2022 checklist from the model", {
  m <- pex_example("thr")
  x <- pex_cheers(m)
  expect_s3_class(x, "pex_cheers")
  expect_equal(x$item, 1:28)
  expect_true(all(x$source %in% c("model", "partly", "results", "authors")))
  expect_equal(x$topic[c(8, 10, 28)], c("Perspective", "Discount rate", "Conflicts of interest"))
  expect_match(x$note[7], "Standard and NP1, against Standard", fixed = TRUE)
  expect_match(x$note[10], "Costs at 6%, effects at 1.5% a year", fixed = TRUE)
  expect_equal(x$note[24], paste("The report gives the sensitivity analyses run. The scenarios",
                                 "vary the discount rates and time horizon."))
  m$scenarios <- m$scenarios[0, ]
  expect_match(pex_cheers(m)$note[24], "Add scenarios of the discount rates and time horizon.",
               fixed = TRUE)
  expect_match(pex_cheers(pex_add_discount_scenarios(m))$note[24],
               "vary the discount rates; add scenarios of the time horizon.", fixed = TRUE)
  expect_equal(pex_cheers(pex_example("diet_tree"))$note[9], "None: a decision tree has no time.")
  expect_match(pex_cheers(pex_example("cancer_sim"))$note[24],
               "Add scenarios of the discount rates.", fixed = TRUE)
  expect_output(print(x), "10. Discount rate [partly]: Costs at 6%", fixed = TRUE)
  expect_match(x$note[22], "ranges, distributions and sources, in the inputs", fixed = TRUE)
  m <- pex_test_three_state()
  expect_match(pex_cheers(m)$note[22], "give each parameter's source in its Source column",
               fixed = TRUE)
  m$parameters$source[1] <- "Trial X (2021)"
  expect_match(pex_cheers(m)$note[22], "; 1 of them has a source, and the others need one.",
               fixed = TRUE)
  methods <- pex_methods(pex_example("thr"), dsa = pex_run_dsa(pex_example("thr")))
  expect_match(methods, "## CHEERS 2022 checklist", fixed = TRUE)
  expect_match(methods, "The one-way analyses were run.", fixed = TRUE)
})

test_that("pex_methods describes discounting from the middle and by whole years", {
  m <- pex_test_two_state(cycle_length = 1 / 12, n_cycles = 24, discount_timing = "middle")
  expect_match(pex_methods(m), "$$d_t = (1 + r)^{-(t - 1/2) h}$$", fixed = TRUE)
  m$settings$discount_steps <- "year"
  md <- pex_methods(m)
  expect_match(md, "$$d_t = (1 + r)^{-(\\lfloor (t - 1) h \\rfloor + 1/2)}$$", fixed = TRUE)
  expect_match(md, "each cycle as the middle of the year it started in", fixed = TRUE)
})

test_that("the correction, the discounting, one-off values and tunnels choose the equations", {
  ss <- pex_methods(pex_example("sick_sicker"))
  expect_match(ss, "\\bar m_t = \\tfrac{1}{2}\\left(m_{t-1} + m_t\\right)$$", fixed = TRUE)
  expect_match(ss, "$$d_t = (1 + r)^{-(t - 1) h}$$", fixed = TRUE)
  expect_match(ss, "$r$ = 3% for costs, QALYs and life years", fixed = TRUE)
  expect_match(ss, "Elbasha EH", fixed = TRUE)
  expect_false(grepl("a_{t,s}", ss, fixed = TRUE))
  thr <- pex_methods(pex_example("thr"))
  expect_match(thr, "\\bar m_t = m_{t-1}$$", fixed = TRUE)
  expect_false(grepl("Elbasha", thr, fixed = TRUE))
  m <- pex_example("sick_sicker_time")
  sst <- pex_methods(m)
  for (x in c("a_{t,s}", "e^{C}_{t,s}", "e^{Q}_{t,s}",
              "followed by the number of cycles spent there")) {
    expect_match(sst, x, fixed = TRUE)
  }
  expect_false(grepl("up to 75 cycles", sst, fixed = TRUE))
  m$states$max_cycle_in_state[m$states$name == "Sick"] <- 10
  expect_match(pex_methods(m), "up to 10 cycles", fixed = TRUE)
})

test_that("the time spent in a state and the times of a partitioned survival model are defined", {
  sst <- pex_methods(pex_example("sick_sicker_time"))
  expect_match(sst, "people who left and came back started again from 1", fixed = TRUE)
  expect_match(sst, "m_{t-1,s'}\\, p_{t,s's}", fixed = TRUE)
  expect_match(sst, "the sum runs over its parts by $\\tau$, each with its own probabilities)",
               fixed = TRUE)
  psm <- pex_methods(pex_example("cancer_psm"))
  expect_match(psm, "as in a Markov model, `cycle` is $t$ and `time` is", fixed = TRUE)
})

test_that("the methods give the starting shares of the strategies that have their own", {
  m <- pex_add_initial_shares(pex_test_three_state(), data.frame(
    strategy = "New", state = c("Healthy", "Sick"), expression = c("C", "p_SD * 2.5")))
  md <- pex_methods(m)
  expect_match(md, paste("the shares at the start, from the health states under Model structure",
                         "or, for New, from its starting shares under Transitions"), fixed = TRUE)
  expect_match(md, "New: starting shares", fixed = TRUE)
  expect_match(md, "`p_SD * 2.5`", fixed = TRUE)
  expect_false(grepl("Old: starting shares", md, fixed = TRUE))
  expect_false(grepl("starting shares", pex_methods(pex_test_three_state()), fixed = TRUE))
})

test_that("the methods count the values at the start in the totals", {
  m <- pex_add_start_values(pex_test_three_state(), data.frame(
    strategy = "New", state = c("Healthy", "Sick"), value = c("cost", "qaly"),
    expression = c("c_new * 4", "-0.1")))
  md <- pex_methods(m)
  for (x in c("C = c_0 + \\sum_{t=1}^{T} d^{C}_t\\, c_t",
              "Q = q_0 + \\sum_{t=1}^{T} d^{E}_t\\, q_t",
              "c_0 = \\sum_{s} m_{0,s}\\, b^{C}_s", "q_0 = \\sum_{s} m_{0,s}\\, b^{Q}_s",
              "counted once at the start", "New: values at the start", "`c_new * 4`")) {
    expect_match(md, x, fixed = TRUE)
  }
  expect_false(grepl("Old: values at the start", md, fixed = TRUE))
  plain <- pex_methods(pex_test_three_state())
  expect_false(grepl("c_0", plain, fixed = TRUE))
  expect_false(grepl("counted once at the start", plain, fixed = TRUE))
  html <- pex_methods(m, format = "html")
  expect_match(html, "<i>c</i><sub>0</sub>", fixed = TRUE)
})

test_that("the methods of a partitioned survival model follow its curves", {
  md <- pex_methods(pex_example("cancer_psm"))
  for (x in c("A partitioned survival model with 3 health states", "\\tilde S_k",
              "## Survival curves", "surv_weibull", "240 cycles of 1 month",
              "$h$ = 0.08333333 years (1 month)", "a_{t,D} = m_{t,D} - m_{t-1,D}")) {
    expect_match(md, x, fixed = TRUE)
  }
  for (x in c("P_t", "## Transitions", "Share at start")) {
    expect_false(grepl(x, md, fixed = TRUE))
  }
})

test_that("the methods say how a curve built cycle by cycle was computed, when one is", {
  m <- pex_example("cancer_psm")
  expect_false(grepl("surv_from_tp", pex_methods(m), fixed = TRUE))
  os_new <- m$curves$strategy == "New drug" & m$curves$state == "Progressed"
  m$curves$expression[os_new] <- paste0(
    "surv_from_tp(apply_hr(tp_weibull(time, cycle_length, os_shape, os_scale), ",
    "waning_hr(hr_os, time + cycle_length / 2, 5, 0, \"instant\")))")
  md <- pex_methods(m)
  for (x in c("The curve of Progressed (strategy New drug) was built cycle by cycle",
              "`surv_from_tp(p)`", "\\prod_{u=1}^{t} (1 - p_u)")) {
    expect_match(md, x, fixed = TRUE)
  }
  expect_match(pex_methods(m, format = "html"),
               "&prod;<span class=\"ss\"><sup><i>t</i></sup><sub><i>u</i>=1</sub></span>",
               fixed = TRUE)
})

test_that("a model with one strategy has no comparison", {
  md <- pex_methods(pex_test_two_state())
  expect_match(md, "followed 1 strategy: Base.", fixed = TRUE)
  expect_false(grepl("\\mathrm{INMB}", md, fixed = TRUE))
  expect_false(grepl("\\mathrm{ICER}", md, fixed = TRUE))
})

test_that("a probabilistic analysis of one strategy compares nothing", {
  m <- pex_model(
    name = "One strategy",
    states = data.frame(name = c("Alive", "Dead"), initial = c(1, 0), dead = c(FALSE, TRUE)),
    strategies = "Base",
    parameters = data.frame(name = "p_die", value = 0.1, dist = "beta", se = 0.02),
    transitions = data.frame(strategy = NA, from = c("Alive", "Alive", "Dead"),
                             to = c("Alive", "Dead", "Dead"), expression = c("C", "p_die", "1")),
    state_values = data.frame(strategy = NA, state = "Alive", value = c("utility", "cost"),
                              expression = c("0.8", "100")))
  md <- pex_methods(m, psa = pex_run_psa(m, n_sim = 20, seed = 1))
  expect_match(md, "With one strategy, there was nothing to compare.", fixed = TRUE)
  for (x in c("Cost-effectiveness planes", "\\mathrm{EVPI}", "Strong M", "Alarid-Escudero F")) {
    expect_false(grepl(x, md, fixed = TRUE))
  }
})

test_that("pex_methods describes each sensitivity analysis it is given", {
  m <- pex_example("hiv")
  dsa <- pex_run_dsa(m)
  th <- pex_threshold(m, "rr_comb", "Combination", n = 20)
  tw <- pex_twoway(m, "c_lami", "rr_comb", x_range = c(0, 10000), n = 11)
  sc <- pex_run_scenarios(m)
  psa <- pex_run_psa(m, n_sim = 200, seed = 7)
  md <- pex_methods(m, dsa = dsa, scenarios = sc, psa = psa, threshold = th, twoway = tw,
                    population = 5000)
  for (x in c("Each of the 13 parameters with a low and a high value", "`rr_comb`",
              "of Combination against Monotherapy", "at 20 evenly spaced values",
              "11 \u00d7 11", "Each of the 3 scenarios", "Lamivudine for 3 years",
              "`ifelse(cycle <= 3, rr_comb, 1)`",
              "200 samples of the 13 parameters with a distribution", "with seed 7",
              "\\mathrm{EVPI}", "\\mathrm{EVPPI}", "Strong M", "Alarid-Escudero F",
              "Rothery C", "a population of 5,000 people")) {
    expect_match(md, x, fixed = TRUE)
  }
  expect_false(grepl("No sensitivity analysis was run.", md, fixed = TRUE))
  expect_false(grepl("Gaussian copula", md, fixed = TRUE))
  heads <- regmatches(md, gregexpr("(?m)^### .*$", md, perl = TRUE))[[1]]
  analyses <- c("One-way sensitivity analysis", "Threshold analysis",
                "Two-way sensitivity analysis", "Scenario analysis",
                "Probabilistic sensitivity analysis")
  expect_identical(heads[heads %in% paste("###", analyses)], paste("###", analyses))
})

test_that("pex_methods says that a simulation's threshold and two-way runs had the same patients", {
  m <- pex_test_des()
  th <- pex_threshold(m, "cost_on", "B", range = c(50, 150), n = 3)
  tw <- pex_twoway(m, "cost_on", "cost_check", x_range = c(50, 150), y_range = c(0, 100),
                   n = 3)
  md <- pex_methods(m, threshold = th, twoway = tw)
  for (x in c("Sensitivity analyses: threshold and two-way.",
              "the simulation was run at 3 evenly spaced values",
              "every run with the same patient and random numbers",
              "to a millionth of the range",
              "each combination a run of the simulation with the same patient and random")) {
    expect_match(md, x, fixed = TRUE)
  }
})

test_that("pex_methods says when the PSA gives the budget impact of its samples", {
  m <- pex_test_budget_psa()
  psa <- pex_run_psa(m, n_sim = 30, seed = 1)
  sentence <- paste("The budget impact was also computed for each sample of the probabilistic",
                    "sensitivity analysis, with that sample's costs")
  md <- pex_methods(m, psa = psa)
  budget <- sub("^.*\n## Budget impact\n", "", md)
  expect_match(budget, sentence, fixed = TRUE)
  expect_match(budget, "its 2.5th and 97.5th percentiles", fixed = TRUE)
  expect_false(grepl(sentence, pex_methods(m), fixed = TRUE))
  longer <- pex_add_budget(m, rbind(m$budget, data.frame(year = 4, strategy = "A",
                                                         current = 10, new = 10)))
  expect_false(grepl(sentence, pex_methods(longer, psa = psa), fixed = TRUE))
})

test_that("pex_methods says when the budget impact of each scenario was computed", {
  m <- pex_add_scenarios(pex_test_budget(), data.frame(
    scenario = c("Riskier", "Short"), input = c("p_A", "time_horizon"), value = c("0.3", "2")))
  sc <- pex_run_scenarios(m)
  sentence <- paste("The budget impact was also computed for each scenario of the scenario",
                    "analysis, with the costs of the scenario's model and the same people",
                    "starting each strategy.")
  budget <- sub("^.*\n## Budget impact\n", "", pex_methods(m, scenarios = sc))
  expect_match(budget, sentence, fixed = TRUE)
  expect_match(budget, "It was not computed for Short, whose time horizon is shorter than the budget.",
               fixed = TRUE)
  expect_false(grepl(sentence, pex_methods(m), fixed = TRUE))
  first <- pex_add_budget(m, m$budget[m$budget$year == 1, ])
  budget <- sub("^.*\n## Budget impact\n", "", pex_methods(first, scenarios = sc))
  expect_match(budget, sentence, fixed = TRUE)
  expect_false(grepl("It was not computed", budget, fixed = TRUE))
  html <- pex_methods(m, scenarios = sc, format = "html")
  expect_match(html, "with the costs of the scenario&#39;s model", fixed = TRUE)
})

test_that("pex_methods describes the budget impact of a simulation's base case only", {
  m <- pex_example("ssd_sim")
  m$settings$patients <- 20L
  m <- pex_add_budget(m, data.frame(year = 1:2, strategy = "int", current = 0, new = 10))
  md <- pex_methods(m)
  budget <- sub("^.*\n## Budget impact\n", "", md)
  expect_match(budget, paste("the simulated patients' mean cost in that year of the",
                             "simulation, 0 after its last event"), fixed = TRUE)
  expect_match(md, "Sullivan SD", fixed = TRUE)
  expect_false(grepl("was not computed", md, fixed = TRUE))
  psa <- pex_run_psa(m, n_sim = 2, seed = 1)
  sc <- pex_run_scenarios(m, "scenario_1")
  only <- "a simulation keeps the yearly costs of its base case only."
  expect_match(pex_methods(m, psa = psa, scenarios = sc),
               paste("The budget impact of the probabilistic sensitivity analysis and of the",
                     "scenarios was not computed:", only), fixed = TRUE)
  expect_match(pex_methods(m, scenarios = sc),
               paste("The budget impact of the scenarios was not computed:", only), fixed = TRUE)
})

test_that("the comparison and the PSA give their rules for signs, ties and few values", {
  m <- pex_example("hiv")
  md <- pex_methods(m, psa = pex_run_psa(m, n_sim = 50, seed = 1))
  for (x in c("had the same sign (both negative: a saving per QALY lost)",
              "(incremental net monetary benefit", "\\left[j = \\arg\\max_k",
              "the first listed if several tie", "A single parameter with fewer than 10")) {
    expect_match(md, x, fixed = TRUE)
  }
})

test_that("the scenarios note rounded horizons and calculations that use their own name", {
  m <- pex_add_scenarios(pex_test_three_state(), data.frame(
    scenario = c("Longer", "Faster"), input = c("time_horizon", "p_HS"),
    value = c("15.4", "p_HS * 1.2")))
  md <- pex_methods(m, scenarios = pex_run_scenarios(m))
  expect_match(md, "the calculation's own name stood for its base-case formula", fixed = TRUE)
  expect_match(md, "In Longer, the time horizon of 15.4 years was rounded to 15 cycles (15 years).",
               fixed = TRUE)
})

test_that("the methods name the scenario of a PSA and its changes", {
  m <- pex_test_three_state()
  m$parameters$dist[m$parameters$name == "c_new"] <- "uniform"
  m$parameters$min[m$parameters$name == "c_new"] <- 300
  m$parameters$max[m$parameters$name == "c_new"] <- 700
  m <- pex_add_scenarios(m, data.frame(scenario = "Dear", input = c("c_new", "p_HD"),
                                       value = c("600", "p_HD * 2")))
  psa <- pex_run_psa(m, n_sim = 20, seed = 1, scenario = "Dear")
  md <- pex_methods(m, psa = psa)
  for (x in c("Sensitivity analyses: probabilistic (of the scenario Dear).",
              paste0("The probabilistic sensitivity analysis was of a scenario, Dear: the base ",
                     "case with the changes below. A parameter whose value the scenario ",
                     "changed kept its distribution and standard error, centred on its value ",
                     "in the scenario (its mean; its median for lognormal and its mode for ",
                     "triangular and PERT distributions)."),
              "Table: Changes of the scenario", "| c\\_new | `600` |", "| p\\_HD | `p_HD * 2` |",
              paste0("The scenario's value of `c_new` (600) was not used: its uniform ",
                     "distribution was drawn from 300 to 700 whatever its value."))) {
    expect_match(md, x, fixed = TRUE)
  }
  html <- pex_methods(m, psa = psa, format = "html")
  expect_match(html, "of a scenario, Dear: the base case", fixed = TRUE)
  plain <- pex_methods(m, psa = pex_run_psa(m, n_sim = 20, seed = 1))
  expect_match(plain, "Sensitivity analyses: probabilistic.", fixed = TRUE)
  expect_false(grepl("of a scenario", plain, fixed = TRUE))
  other <- m
  other$scenarios$value[1] <- "650"
  expect_error(pex_methods(other, psa = psa), "another version", fixed = TRUE)
})

test_that("pex_methods describes how the subgroups and the population were computed", {
  m <- pex_set_subgroups(pex_test_three_state(),
                         data.frame(hr_new = c(0.5, 0.8), p_HS = c("p_HS * 2", "p_HS")),
                         names = c("Frail", "Fit"), weights = c(1, 3),
                         descriptions = c("Over 80", "Under 80"))
  sg <- pex_run_subgroups(m)
  md <- pex_methods(m, subgroups = sg)
  for (x in c("## Subgroups", "The base case and each of the 2 subgroups",
              "| Frail | Over 80 | 25% |", "| Fit | p\\_HS | `p_HS` |",
              "the calculation's own name stood for its base-case formula", "Zaric GS",
              "https://doi.org/10.1177/0272989X03256883",
              "Subgroups: 2 subgroups, each run as a model of its own",
              "No sensitivity analysis was run.")) {
    expect_match(md, x, fixed = TRUE)
  }
  expect_match(pex_methods(m, subgroups = sg, format = "html"), "<h2>Subgroups</h2>",
               fixed = TRUE)
  m2 <- m
  m2$subgroups$weight <- NA
  expect_error(pex_methods(m2, subgroups = sg), "'subgroups'.*another version")
  expect_false(grepl("Zaric", pex_methods(m), fixed = TRUE))
})

test_that("pex_methods defines the subgroups' shares and compares nothing for one strategy", {
  m <- pex_set_subgroups(pex_test_three_state(), data.frame(hr_new = c(0.5, 0.8)))
  expect_match(pex_methods(m, subgroups = pex_run_subgroups(m)),
               "the share of subgroup", fixed = TRUE)
  x <- unclass(pex_test_three_state())
  x$strategies <- x$strategies[1, , drop = FALSE]
  x$transitions <- x$transitions[x$transitions$strategy != "New", ]
  x$state_values <- x$state_values[x$state_values$strategy != "New", ]
  one <- pex_set_subgroups(.pex_as_model(x), data.frame(base_rate = c(0.1, 0.3)))
  md <- pex_methods(one, subgroups = pex_run_subgroups(one))
  expect_match(md, "(Zaric, 2003)", fixed = TRUE)
  expect_false(grepl("its ICER", md, fixed = TRUE))
})

test_that("the PSA's paragraph follows its seed, correlations and groups", {
  thr <- pex_example("thr")
  md <- pex_methods(thr, psa = pex_run_psa(thr, n_sim = 20, seed = NULL))
  for (x in c("Gaussian copula", "without a seed", "per person")) {
    expect_match(md, x, fixed = TRUE)
  }
  expect_false(grepl("Rothery C", md, fixed = TRUE))
  m <- pex_add_parameter_groups(pex_test_three_state(), data.frame(
    group = c("Utilities", "Utilities", "Rates", "Rates", "Rates"),
    parameter = c("u_H", "u_S", "base_rate", "hr_new", "p_SD")))
  md <- pex_methods(m, psa = pex_run_psa(pex_test_three_state(), n_sim = 100, seed = 1))
  expect_match(md, "for the group of parameters Utilities", fixed = TRUE)
  expect_match(md, "The group Rates (3 parameters) was left out", fixed = TRUE)
})

test_that("the methods say how the parameters of each set were drawn from its samples", {
  m <- pex_set_samples(pex_test_three_state(), data.frame(hr_new = c(0.5, 0.6, 0.7)), "NMA")
  m <- pex_set_samples(m, data.frame(u_S = seq(0.5, 0.7, length.out = 8)), "Utility")
  m <- pex_set_samples(m, data.frame(p_SD = c(0.08, 0.09, 0.1, 0.11, 0.12)), "Deaths")
  md <- pex_methods(m, psa = pex_run_psa(m, n_sim = 5, seed = 1))
  for (x in c("Samples for the PSA",
              paste("Each value of a parameter with a named distribution was drawn by inverse",
                    "transform sampling"),
              paste("NMA (3 samples, fewer than the PSA's 5): samples drawn at random with",
                    "replacement, so some were used more than once."),
              paste("Utility (8 samples, more than the PSA's 5): 5 of its samples drawn at",
                    "random without replacement."),
              paste("Deaths (5 samples, as many as the PSA): each sample of the PSA took the",
                    "sample of the set with the same number."))) {
    expect_match(md, x, fixed = TRUE)
  }
  plain <- pex_methods(pex_test_three_state(),
                       psa = pex_run_psa(pex_test_three_state(), n_sim = 5, seed = 1))
  expect_false(grepl("named distribution", plain, fixed = TRUE))
})

test_that("the groups table lists the parameters the EVPPI uses", {
  m <- pex_add_parameter_groups(pex_test_three_state(), data.frame(
    group = "Mixed", parameter = c("c_new", "u_H", "u_S")))
  md <- pex_methods(m)
  expect_match(md, "| Mixed | `u_S` |", fixed = TRUE)
  expect_false(grepl("| Mixed | `c_new` |", md, fixed = TRUE))
  expect_match(md, "Rows of the groups that the EVPPI cannot use were left out", fixed = TRUE)
})

test_that("the methods describe the EVSI of each study", {
  m <- pex_example("thr")
  psa <- pex_run_psa(m, n_sim = 200, seed = 1)
  normal <- pex_evsi(psa, "u_successP", "normal_known", n = c(10, 100), sd = 0.2, wtp = 2200)
  md <- pex_methods(m, psa = psa, evsi = normal)
  for (x in c("The expected value of sample information (EVSI) of the study below",
              "\\mathrm{EVSI} = ", "\\hat g_j\\left(T^{(i)}\\right)",
              "the mean of $m$ measurements",
              "Table: Studies of the expected value of sample information",
              "| Mean of a measurement | `u_successP` | 10, 100 | 0.2 | GBP 2,200 | 1 |",
              "Strong M, Oakley JE, Brennan A, Breeze P.")) {
    expect_match(md, x, fixed = TRUE)
  }
  for (x in c("fewer than five distinct values", "continued the session's random numbers",
              "people with an event among $m$")) {
    expect_false(grepl(x, md, fixed = TRUE), label = x)
  }
  trial <- pex_evsi(psa, c("omrPTHR", "omrRTHR"), "trial_binary", n = c(5, 50), wtp = 2200,
                    seed = NULL)
  md <- pex_methods(m, psa = psa, evsi = list(normal, trial))
  for (x in c("of the 2 studies below", "fewer than five distinct values",
              "continued the session's random numbers", "people with an event among $m$",
              paste("| People with an event in two groups | `omrPTHR, omrRTHR` |",
                    "5, 50 per group | - | GBP 2,200 | none |"))) {
    expect_match(md, x, fixed = TRUE)
  }
  html <- pex_methods(m, psa = psa, evsi = trial, format = "html")
  expect_match(html, "EVSI = (1/<i>n</i>) &sum;", fixed = TRUE)
  expect_false(grepl("\\mathrm", html, fixed = TRUE))
  expect_false(grepl("Breeze P", pex_methods(m, psa = psa), fixed = TRUE))
  expect_error(pex_methods(m, psa = pex_run_psa(m, n_sim = 200, seed = 2), evsi = normal),
               "pex_methods(): 'evsi' was estimated from another PSA", fixed = TRUE)
  expect_error(pex_methods(m, evsi = normal), "pex_methods(): 'evsi' needs the PSA",
               fixed = TRUE)
})

test_that("the methods describe the net benefit of each study", {
  m <- pex_example("thr")
  psa <- pex_run_psa(m, n_sim = 200, seed = 1)
  normal <- pex_evsi(psa, "u_successP", "normal_known", n = c(10, 100), sd = 0.2, wtp = 2200)
  pop <- pex_population(1000, 10)
  en <- pex_enbs(normal, setup_cost = 5000, cost_per_person = 12.5, population = pop)
  md <- pex_methods(m, psa = psa, population = pop, enbs = en)
  for (x in c("The expected value of sample information (EVSI) of the study below",
              "| Mean of a measurement | `u_successP` | 10, 100 | 0.2 | GBP 2,200 | 1 |",
              paste("The expected net benefit of sampling (ENBS) of each number of people in",
                    "the study was its EVSI for the population less its cost (Ades, Lu and",
                    "Claxton, 2004):"),
              "\\mathrm{ENBS}(m) = N \\, \\mathrm{EVSI}(m) - (C + c \\, m)",
              paste0("= the population of the values of information, ", .pex_fmt(pop, 0),
                     " people"),
              "= the cost of setting up the study",
              "Table: Costs of the studies",
              "| Mean of a measurement | `u_successP` | GBP 5,000 | GBP 12.50 |",
              "The costs were taken as known.",
              "Ades AE, Lu G, Claxton K. Expected value of sample information calculations",
              "Strong M, Oakley JE, Brennan A, Breeze P.")) {
    expect_match(md, x, fixed = TRUE)
  }
  expect_false(grepl("number of groups", md, fixed = TRUE))
  expect_lt(regexpr("The values of information were for a population", md, fixed = TRUE),
            regexpr("The expected net benefit of sampling", md, fixed = TRUE))
  trial <- pex_evsi(psa, c("omrPTHR", "omrRTHR"), "trial_binary", n = c(5, 50), wtp = 2200)
  md <- pex_methods(m, psa = psa, population = pop, evsi = normal,
                    enbs = list(en, pex_enbs(trial, 1000, 20, population = pop)))
  for (x in c("of the 2 studies below", "in each study was its EVSI", "(C + c \\, k \\, m)",
              "the number of groups",
              paste("| People with an event in two groups | `omrPTHR, omrRTHR` | GBP 1,000 |",
                    "GBP 20 |"))) {
    expect_match(md, x, fixed = TRUE)
  }
  expect_length(gregexpr("| Mean of a measurement | `u_successP` | 10, 100 |", md,
                         fixed = TRUE)[[1]], 1L)
  html <- pex_methods(m, psa = psa, population = pop, enbs = en, format = "html")
  expect_match(html, paste("ENBS(<i>m</i>) = <i>N</i> EVSI(<i>m</i>) &minus; (<i>C</i> +",
                           "<i>c</i> <i>m</i>)"), fixed = TRUE)
  expect_false(grepl("\\mathrm", html, fixed = TRUE))
  expect_false(grepl("Ades AE", pex_methods(m, psa = psa, evsi = normal), fixed = TRUE))
  expect_error(pex_methods(m, psa = psa, enbs = en),
               "pex_methods(): 'enbs' is for a population of", fixed = TRUE)
})

test_that("the methods describe the standard errors of the EVPPIs and of the studies", {
  m <- pex_example("thr")
  psa <- pex_run_psa(m, n_sim = 200, seed = 1)
  md <- pex_methods(m, psa = psa, evppi_se = TRUE)
  for (x in c(paste("The standard error of each EVPPI was estimated as in Strong, Oakley and",
                    "Brennan (2014), as `voi::evppi()` and `voi::evsi()` do with `se = TRUE`:",
                    "1,000 sets of each regression's coefficients were drawn from their",
                    "approximate posterior distribution"),
              paste("The draws of each estimate started from the same random numbers, those",
                    "after the PSA's samples following `set.seed()` with the PSA's seed, so that",
                    "they could be reproduced."),
              paste("The standard errors show how precisely the samples determine the",
                    "regressions, not the estimates' bias."))) {
    expect_match(md, x, fixed = TRUE)
  }
  expect_lt(regexpr("The standard error of each EVPPI", md, fixed = TRUE),
            regexpr("The values of information were per person", md, fixed = TRUE))
  for (x in c("for its EVSI", "Gaussian process", "Without a seed")) {
    expect_false(grepl(x, md, fixed = TRUE), label = x)
  }
  expect_false(grepl("The standard error of", pex_methods(m, psa = psa), fixed = TRUE))
  normal <- pex_evsi(psa, "u_successP", "normal_known", n = c(10, 100), sd = 0.2, wtp = 2200,
                     se = TRUE)
  md <- pex_methods(m, psa = psa, evsi = normal)
  expect_match(md, "The standard error of the EVSI of the study was estimated", fixed = TRUE)
  expect_match(md, paste("those after the PSA's samples (and after a study's data, for its EVSI)",
                         "following `set.seed()` with the PSA's seed (the study's, for its EVSI)"),
               fixed = TRUE)
  expect_match(md, "| Mean of a measurement | `u_successP` | 10, 100 | 0.2 | GBP 2,200 | 1 |",
               fixed = TRUE)
  expect_false(grepl("Standard errors |", md, fixed = TRUE))
  trial <- pex_evsi(psa, c("omrPTHR", "omrRTHR"), "trial_binary", n = c(5, 50), wtp = 2200)
  md <- pex_methods(m, psa = psa, evsi = list(normal, trial), evppi_se = TRUE)
  expect_match(md, paste("The standard error of each EVPPI and of the EVSI of the studies so",
                         "marked in the table was estimated"), fixed = TRUE)
  expect_match(md, "| GBP 2,200 | 1 | yes |", fixed = TRUE)
  expect_match(md, "| GBP 2,200 | 1 | no |", fixed = TRUE)
  md <- pex_methods(m, psa = psa, evsi = list(normal, normal[1, ]), evppi_se = TRUE)
  expect_match(md, "The standard error of each EVPPI and of the EVSI of each study", fixed = TRUE)
  free <- pex_run_psa(m, n_sim = 200, seed = NULL)
  expect_match(pex_methods(m, psa = free, evppi_se = TRUE),
               "Without a seed, the draws continued the session's random numbers.", fixed = TRUE)
  pop <- pex_population(1000, 10)
  md <- pex_methods(m, psa = psa, population = pop,
                    enbs = pex_enbs(normal, 5000, 12.5, population = pop))
  expect_match(md, "The standard error of the EVSI of the study was estimated", fixed = TRUE)
  expect_match(md, "The standard error of an ENBS was that of its population EVSI.", fixed = TRUE)
  expect_false(grepl("The standard error of an ENBS", pex_methods(
    m, psa = psa, population = pop,
    enbs = pex_enbs(pex_evsi(psa, "u_successP", "normal_known", n = 10, sd = 0.2), 5000, 12.5,
                    population = pop)), fixed = TRUE))
  expect_error(pex_methods(m, psa = psa, evppi_se = NA),
               "pex_methods(): 'evppi_se' must be TRUE or FALSE.", fixed = TRUE)
})

test_that("the methods name a Gaussian process only for five parameters whose samples vary", {
  m <- pex_add_parameter_groups(pex_example("thr"), data.frame(
    group = "Survival", parameter = c("lngamma", "cons", "ageC", "maleC", "lnrrNP1")))
  psa <- pex_run_psa(m, n_sim = 600, seed = 1)
  gp <- "a group of five or more by Gaussian process regression"
  no_se <- "A group of five or more parameters, a Gaussian process, had no standard error."
  md <- pex_methods(m, psa = psa, evppi_se = TRUE)
  for (x in c(gp, no_se)) expect_match(md, x, fixed = TRUE)
  psa$params[, "maleC"] <- psa$params[1, "maleC"]
  md <- pex_methods(m, psa = psa, evppi_se = TRUE)
  for (x in c(gp, no_se)) expect_false(grepl(x, md, fixed = TRUE), label = x)
  expect_match(md, paste("; a group was regressed on the tensor product of its parameters'",
                         "splines"), fixed = TRUE)
})

test_that("the methods describe a study's uncertain costs", {
  m <- pex_example("thr")
  psa <- pex_run_psa(m, n_sim = 200, seed = 1)
  normal <- pex_evsi(psa, "u_successP", "normal_known", n = c(10, 100), sd = 0.2, wtp = 2200)
  pop <- pex_population(1000, 10)
  en <- pex_enbs(normal, 5000, 12.5, population = pop, setup_cost_range = c(4000, 7000))
  md <- pex_methods(m, psa = psa, population = pop, enbs = en)
  for (x in c(paste("| Study | Parameters | Cost to set up | Cost per person | 95% interval of",
                    "the setup cost | 95% interval of the cost per person |"),
              paste("| Mean of a measurement | `u_successP` | GBP 5,000 | GBP 12.50 | GBP 4,000",
                    "to GBP 7,000 | - |"),
              paste("A cost given as a 95% interval was taken as normal, with a standard",
                    "deviation of the interval's width over 3.92. The costs and, where it had",
                    "a standard error, the population EVSI were taken as independent, and the",
                    "probability that a study was worth its cost was that of an ENBS above 0",
                    "under a normal distribution, as `voi::enbs()` works it out (Jackson and",
                    "Heath, 2024):"),
              "P(m) = \\Phi\\left(\\frac{\\mathrm{ENBS}(m)}{\\sigma(m)}\\right)",
              "\\sigma(m) = \\sqrt{N^2 \\, \\mathrm{SE}(m)^2 + \\sigma_C^2 + (\\sigma_c \\, m)^2}",
              "= the probability that a study of",
              "= the standard deviation of the setup cost, 0 when it was known",
              "= the standard deviation of the cost per person, 0 when it was known",
              "Jackson C, Heath A. voi: Expected Value of Information.")) {
    expect_match(md, x, fixed = TRUE)
  }
  expect_false(grepl("The costs were taken as known.", md, fixed = TRUE))
  trial <- pex_evsi(psa, c("omrPTHR", "omrRTHR"), "trial_binary", n = c(5, 50), wtp = 2200)
  md <- pex_methods(m, psa = psa, population = pop,
                    enbs = list(pex_enbs(normal, 5000, 12.5, population = pop),
                                pex_enbs(trial, 1000, 20, population = pop,
                                         cost_per_person_range = c(15, 30))))
  for (x in c("| GBP 5,000 | GBP 12.50 | - | - |",
              "| GBP 1,000 | GBP 20 | - | GBP 15 to GBP 30 |", "(\\sigma_c \\, k \\, m)^2")) {
    expect_match(md, x, fixed = TRUE)
  }
  html <- pex_methods(m, psa = psa, population = pop, enbs = en, format = "html")
  expect_match(html, paste("<i>P</i>(<i>m</i>) = &Phi;(ENBS(<i>m</i>) / &sigma;(<i>m</i>)),",
                           "&emsp; &sigma;(<i>m</i>) = &radic;[<i>N</i><sup>2</sup>",
                           "SE(<i>m</i>)<sup>2</sup> +",
                           "&sigma;<span class=\"ss\"><sup>2</sup><sub><i>C</i></sub></span> +",
                           "(&sigma;<sub><i>c</i></sub> <i>m</i>)<sup>2</sup>]"), fixed = TRUE)
  known <- pex_methods(m, psa = psa, population = pop,
                       enbs = pex_enbs(normal, 5000, 12.5, population = pop))
  expect_false(grepl("Jackson C, Heath A", known, fixed = TRUE))
  expect_false(grepl("95% interval of the setup cost", known, fixed = TRUE))
})

test_that("the model's text is escaped in both formats", {
  m <- pex_test_three_state()
  m$name <- "A *bold* | <b>name</b> $5"
  m$description <- "# Not a heading\n1. not a list\n- not an item"
  m$parameters$description[1] <- "cost | per <i>cycle</i> & $ more"
  md <- pex_methods(m)
  expect_match(md, "# Methods: A \\*bold\\* \\| \\<b\\>name\\</b\\> \\$5\n", fixed = TRUE)
  expect_match(md, "\\# Not a heading\\\n1\\. not a list\\\n\\- not an item", fixed = TRUE)
  expect_match(md, "cost \\| per \\<i\\>cycle\\</i\\> \\& \\$ more", fixed = TRUE)
  html <- pex_methods(m, format = "html")
  expect_match(html, "<h1>Methods: A *bold* | &lt;b&gt;name&lt;/b&gt; $5</h1>", fixed = TRUE)
  expect_match(html, "# Not a heading<br>1. not a list<br>- not an item", fixed = TRUE)
  expect_match(html, "cost | per &lt;i&gt;cycle&lt;/i&gt; &amp; $ more", fixed = TRUE)
  expect_false(grepl("<script", html, ignore.case = TRUE))
  expect_false(grepl("<b>name", html, fixed = TRUE))
  expect_match(html, "Content-Security-Policy\" content=\"default-src 'none'", fixed = TRUE)
})

test_that("formulas are code spans that hold any text", {
  expect_identical(.pex_md_code("a + b"), "`a + b`")
  expect_identical(.pex_md_code("a`b"), "``a`b``")
  expect_identical(.pex_md_code("`a`"), "`` `a` ``")
  m <- pex_test_three_state()
  m$calculations$expression[3] <- "ifelse(cycle > 5 | cycle < 2, 0.02, 0.01)"
  expect_match(pex_methods(m), "<code>ifelse(cycle \\> 5 \\| cycle \\< 2, 0.02, 0.01)</code>",
               fixed = TRUE)
  expect_match(pex_methods(m, format = "html"),
               "ifelse(cycle &gt; 5 | cycle &lt; 2, 0.02, 0.01)", fixed = TRUE)
})

test_that("pex_methods chooses the format from the file name or the argument", {
  m <- pex_test_three_state()
  paths <- tempfile(fileext = c(".html", ".md", ".txt"))
  on.exit(unlink(paths))
  expect_invisible(pex_methods(m, paths[1]))
  expect_match(readLines(paths[1], n = 1), "^<!DOCTYPE html>")
  md <- pex_methods(m, paths[2])
  expect_identical(readLines(paths[2], encoding = "UTF-8"), strsplit(md, "\n", fixed = TRUE)[[1]])
  expect_match(md, "^# Methods: Three-state")
  pex_methods(m, paths[3], format = "html")
  expect_match(readLines(paths[3], n = 1), "^<!DOCTYPE html>")
  expect_visible(pex_methods(m))
  expect_error(pex_methods(m, format = "pdf"), "pex_methods\\(\\): 'format'")
})

test_that("both formats have the same headings", {
  m <- pex_example("hiv")
  dsa <- pex_run_dsa(m)
  sc <- pex_run_scenarios(m)
  md <- pex_methods(m, dsa = dsa, scenarios = sc)
  html <- pex_methods(m, dsa = dsa, scenarios = sc, format = "html")
  md_h <- regmatches(md, gregexpr("(?m)^#{1,3} [^\n]*", md, perl = TRUE))[[1]]
  md_h <- paste0("h", nchar(sub(" .*", "", md_h)), ":", sub("^#+ ", "", md_h))
  html_h <- regmatches(html, gregexpr("<h[1-3]>[^<]*</h[1-3]>", html))[[1]]
  html_h <- paste0(substr(html_h, 2, 3), ":", gsub("<[^>]+>", "", html_h))
  expect_gt(length(md_h), 15)
  expect_identical(md_h, html_h)
})

test_that("the web page writes the equations in HTML", {
  html <- pex_methods(pex_example("hiv"), format = "html")
  expect_match(html, "^<!DOCTYPE html>")
  expect_match(html, "<i>P</i><sub><i>t</i></sub>", fixed = TRUE)
  for (x in c("$$", "\\mathrm", "\\bar")) expect_false(grepl(x, html, fixed = TRUE))
})

test_that("the same model and analyses give the same text", {
  m <- pex_example("hiv")
  undated <- function(x) sub("Written on [^\n]*", "", x)
  expect_identical(undated(pex_methods(m)), undated(pex_methods(m)))
})

test_that("pex_methods refuses analyses of another model and models with errors", {
  m <- pex_example("hiv")
  dsa <- pex_run_dsa(m)
  m2 <- m
  m2$parameters$value[m2$parameters$name == "c_lami"] <- 2000
  expect_error(pex_methods(m2, dsa = dsa), "pex_methods\\(\\): 'dsa' was run on another version")
  expect_error(pex_methods(m, psa = dsa), "pex_methods\\(\\): 'psa' must be the result of pex_run_psa")
  expect_error(pex_methods(m, threshold = list(dsa)),
               "pex_methods\\(\\): 'threshold' must be the result of pex_threshold")
  expect_error(pex_methods(m, population = -1), "pex_methods\\(\\): 'population'")
  expect_error(pex_methods(m, wtp = 5), "pex_methods\\(\\): 'wtp'")
  bad <- m
  bad$transitions$expression[1] <- "1 +"
  expect_error(pex_methods(bad), "The model has 1 error")
})

test_that("pex_methods refuses a PSA made from samples", {
  m <- pex_example("hiv")
  psa <- pex_run_psa(m, n_sim = 20, seed = 1)
  expect_error(pex_methods(m, psa = pex_psa(psa$cost, psa$qaly)),
               paste("pex_methods(): 'psa' was made from samples by pex_psa(); give the PSA of",
                     "this model, from pex_run_psa()."), fixed = TRUE)
})

test_that("the methods say which values come from the patient data", {
  m <- pex_example("ipd_sim")
  m$settings$patients <- 20L
  expect_match(pex_methods(m), paste0("The 500 patients of the patient data had values of ",
                                      "`SEX`, `AGE`"), fixed = TRUE)
  expect_false(grepl("patient data had", pex_methods(pex_example("ssd_sim")), fixed = TRUE))
})

test_that("the methods say how the simulated patients were drawn from the patient data", {
  m <- pex_example("ipd_sim")
  m$settings$patients <- 20L
  m$patient_data <- rbind(m$patient_data, data.frame(patient = 1:500, variable = "wt", value = 1))
  m$settings$patient_rows <- "without_replacement"
  m$settings$patient_weight <- "wt"
  expect_match(pex_methods(m), paste0("the simulated patients were drawn from them without ",
                                      "replacement, weighted by `wt`"), fixed = TRUE)
})

test_that("the methods describe the resources the patients share", {
  m <- pex_example("beds_sim")
  m$settings$patients <- 20L
  md <- pex_methods(m)
  expect_match(md, "## Resources", fixed = TRUE)
  expect_match(md, "| `shared_accumulator` | Shared value | `0` |", fixed = TRUE)
  expect_match(md, "first come, first served", fixed = TRUE)
  expect_true(regexpr("## Resources", md) < regexpr("## Reactions", md))
  expect_match(pex_methods(m, format = "html"), "<h2>Resources</h2>", fixed = TRUE)
  # Resources in a model that is not constrained are refused (D392).
  m$settings$constrained <- FALSE
  expect_error(pex_methods(m), "the model is not constrained")
  expect_false(grepl("## Resources", pex_methods(pex_example("ssd_sim")), fixed = TRUE))
})

test_that("the methods say a simulation is constrained, with or without resources", {
  m <- pex_example("ssd_sim")
  m$settings$patients <- 20L
  expect_false(grepl("constrained simulation engine", pex_methods(m), fixed = TRUE))
  m$settings$constrained <- TRUE
  expect_match(pex_methods(m), "in time order (the constrained simulation engine).", fixed = TRUE)
  b <- pex_example("beds_sim")
  b$settings$patients <- 20L
  expect_match(pex_methods(b), "shared its resources (beds and shared\\_accumulator).",
               fixed = TRUE)
})

test_that("the methods describe the repeated runs of a simulation", {
  m <- pex_example("ssd_sim")
  m$settings$patients <- 20L
  r <- pex_replicate(m, n = 2, patients = c(10, 20))
  md <- pex_methods(m, replicate = r)
  expect_match(md, "## Monte Carlo error", fixed = TRUE)
  expect_match(md, "2 times for each of 10 and 20 patients", fixed = TRUE)
  expect_match(md, "coefficient of variation", fixed = TRUE)
  expect_match(md, "No sensitivity analysis was run.", fixed = TRUE)
  expect_match(md, "Briggs AH", fixed = TRUE)
  expect_false(grepl("## Monte Carlo error", pex_methods(m), fixed = TRUE))
  expect_match(pex_methods(m, replicate = r, format = "html"), "<h2>Monte Carlo error</h2>",
               fixed = TRUE)
  expect_error(pex_methods(m, replicate = list()), "pex_replicate()", fixed = TRUE)
})

test_that("the methods say that each simulated patient draws from a stream of its own", {
  m <- pex_example("ssd_sim")
  m$settings$patients <- 10L
  expect_match(pex_methods(m), "random numbers from a stream of its own (seed 1)", fixed = TRUE)
  md <- pex_methods(m, replicate = pex_replicate(m, n = 2))
  expect_match(md, "the streams after those of the run before", fixed = TRUE)
  expect_match(md, "so the first run had the patients of the base case", fixed = TRUE)
})

test_that("the methods describe a calibration", {
  m <- pex_example("thr")
  cal <- pex_calibrate(m)
  md <- pex_methods(cal$model, calibration = cal)
  expect_match(md, "## Calibration", fixed = TRUE)
  expect_match(md, "Nelder-Mead", fixed = TRUE)
  expect_match(md, "`lngamma`", fixed = TRUE)
  expect_match(md, "RevisionTHR", fixed = TRUE)
  expect_match(md, "The base case uses the calibrated values.", fixed = TRUE)
  expect_match(md, "Vanni T", fixed = TRUE)
  expect_match(pex_methods(m, calibration = cal),
               "The base case does not use the calibrated values", fixed = TRUE)
  expect_false(grepl("## Calibration", pex_methods(m), fixed = TRUE))
  expect_match(pex_methods(cal$model, calibration = cal, format = "html"),
               "<h2>Calibration</h2>", fixed = TRUE)
  expect_error(pex_methods(m, calibration = list()), "pex_calibrate()", fixed = TRUE)
})

test_that("the methods give a tree's small QALYs enough decimals", {
  md <- pex_methods(pex_example("migraine_tree"))
  for (x in c("0.00114", "0.00055", "gives 0.00059 more QALYs")) expect_match(md, x, fixed = TRUE)
})

test_that("pex_methods() says at which thresholds the EVPPI was estimated again (D246)", {
  m <- pex_example("hiv")
  psa <- pex_run_psa(m, n_sim = 300, seed = 1)
  curve <- pex_evppi_curve(psa, wtp = c(0, 5000, 10000), parameters = "rr_comb")
  txt <- pex_methods(m, psa = psa, evppi_curve = curve)
  expect_match(txt, "The EVPPI was also estimated at 3 thresholds from", fixed = TRUE)
  expect_match(txt, "pex_evppi_curve()", fixed = TRUE)
  expect_no_match(pex_methods(m, psa = psa), "also estimated at", fixed = TRUE)
})

test_that("the methods of a model with severity weights are written (D417)", {
  md <- paste(pex_methods(pex_example("cancer_severity")), collapse = "\n")
  expect_match(md, "QALY shortfall")
  expect_match(md, "where:")
})
