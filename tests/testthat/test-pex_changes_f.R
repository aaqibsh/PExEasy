# Tests for R/pex_changes_f.R

test_that("pex_changes finds no changes between two entries of the same model", {
  m <- pex_test_three_state()
  ch <- pex_changes(m, m)
  expect_s3_class(ch, "pex_changes")
  expect_named(ch, c("section", "item", "change", "field", "old", "new"))
  expect_equal(nrow(ch), 0)
  expect_output(print(ch), "No changes.", fixed = TRUE)
  x <- unclass(m)
  x$parameters$value <- as.character(x$parameters$value)
  healthy <- x$state_values$state == "Healthy" & x$state_values$value == "utility"
  x$state_values <- rbind(data.frame(strategy = "", state = "Healthy", value = "utility",
                                     expression = "u_H"),
                          x$state_values[!healthy, ])
  class(x) <- "pex_model"
  expect_equal(nrow(pex_changes(m, x)), 0)
})

test_that("pex_changes lists changed, removed and added rows with their fields", {
  old <- pex_test_three_state()
  new <- old
  p <- new$parameters
  p$value[p$name == "c_new"] <- 600
  p$dist[p$name == "base_rate"] <- "lognormal"
  p <- rbind(p[p$name != "u_S", ],
             data.frame(name = "u_X", description = "", value = 0.5, dist = "beta", se = 0.1,
                        min = NA, max = NA, dsa_low = NA, dsa_high = NA, source = "", unit = "",
                        confidential = FALSE))
  new$parameters <- p
  tr <- new$transitions
  tr$expression[tr$strategy == "New" & tr$from == "Healthy" & tr$to == "Sick"] <- "p_HS_new * 0.9"
  new$transitions <- tr
  new$settings$discount_costs <- 0.035
  new$name <- "Three-state, revised"
  ch <- pex_changes(old, new)
  expect_equal(ch$section, c("Model", "Settings", rep("Parameters", 4), "Transitions"))
  expect_equal(ch$item, c("Name", "Discount rate for costs", "base_rate", "c_new", "u_S", "u_X",
                          "Healthy -> Sick (New)"))
  expect_equal(ch$change, c("changed", "changed", "changed", "changed", "removed", "added",
                            "changed"))
  expect_equal(ch$field, c("", "", "Distribution (PSA)", "Value", "", "", "Formula"))
  expect_equal(ch$old[c(1, 2, 4, 5)],
               c("Three-state", "0.03", "500",
                 "Value: 0.6; Distribution (PSA): beta; SE: 0.05; DSA low: 0.5; DSA high: 0.7"))
  expect_equal(ch$new[c(2, 6, 7)], c("0.035", "Value: 0.5; Distribution (PSA): beta; SE: 0.1",
                                     "p_HS_new * 0.9"))
  expect_equal(attr(ch, "new_name"), "Three-state, revised")
  expect_output(print(ch), "7 changes from 'Three-state' to 'Three-state, revised':",
                fixed = TRUE)
  expect_output(print(ch), "changed c_new: Value 500 -> 600", fixed = TRUE)
})

test_that("pex_changes lists the analysis settings that changed, after the settings", {
  old <- pex_test_three_state()
  new <- old
  new$settings$wtp <- 30000
  new$analysis_settings$psa_samples <- 5000
  new$analysis_settings$psa_seed <- NA
  new$analysis_settings$threshold_parameter <- "c_new"
  new$analysis_settings$population_discount <- 0.015
  new$analysis_settings$budget_categories <- character(0)
  ch <- pex_changes(old, new)
  expect_equal(ch$section, c("Settings", rep("Analysis settings", 5)))
  expect_equal(ch$item[-1], c("PSA: number of samples", "PSA: random seed",
                              "Threshold: parameter", "Value of information: discount rate",
                              "Budget impact: cost categories"))
  expect_equal(ch$change, rep("changed", 6))
  expect_equal(ch$old[-1], c("1000", "12345", "", "", "all"))
  expect_equal(ch$new[-1], c("5000", "", "c_new", "0.015", "none"))
  x <- new
  x$analysis_settings$budget_categories <- c("cost", "other")
  y <- x
  y$analysis_settings$budget_categories <- c("other", "cost")
  expect_equal(nrow(pex_changes(x, y)), 0)
  expect_equal(pex_changes(new, x)$new, "cost, other")
})

test_that("pex_changes lists the repeated runs' choices and the PSA's scenario", {
  old <- pex_test_three_state()
  new <- old
  new$analysis_settings$replicate_runs <- 50L
  new$analysis_settings$replicate_patients <- c(100, 500)
  new$analysis_settings$psa_scenario <- "Longer"
  ch <- pex_changes(old, new)
  expect_equal(ch$item, c("Repeated runs: number of runs", "Repeated runs: numbers of patients",
                          "PSA: scenario"))
  expect_equal(ch$old, c("20", "the model's number", ""))
  expect_equal(ch$new, c("50", "100, 500", "Longer"))
  expect_equal(nrow(pex_changes(new, new)), 0)
})

test_that("pex_changes names the rows of curves, values and observed survival", {
  old <- pex_test_psm()
  new <- old
  cv <- new$curves
  cv$expression[cv$strategy == "B" & cv$state == "PF"] <- "surv_exponential(time, r_pfs * 0.4)"
  new$curves <- cv
  sv <- new$state_values
  sv$expression[sv$strategy == "A" & sv$state == "PD" & sv$value == "cost"] <- "3500"
  new$state_values <- sv
  new <- pex_add_observed(new, data.frame(strategy = "A", curve = "Overall survival",
                                          time = 1, survival = 0.8))
  ch <- pex_changes(old, new)
  expect_equal(ch$section, c("Survival curves", "Values in each state", "Observed survival"))
  expect_equal(ch$item, c("PF (B)", "PD: cost (A)", "A, Overall survival, 1"))
  expect_equal(ch$new[3], "Survival (0 to 1): 0.8")
})

test_that("pex_changes names calibration targets and the parameters to calibrate", {
  old <- pex_add_calibration(
    pex_test_three_state(),
    targets = data.frame(strategy = "Old", state = "Dead", time = 5, share = 0.3),
    parameters = data.frame(parameter = "hr_new", lower = NA, upper = NA, start = ""))
  new <- pex_add_calibration(
    old, targets = transform(old$calibration_targets, share = 0.35),
    parameters = transform(old$calibration_parameters, lower = 0.1, start = "0.5 0.7"))
  ch <- pex_changes(old, new)
  expect_equal(ch$section, c("Calibration targets", rep("Parameters to calibrate", 2)))
  expect_equal(ch$item, c("Old, Dead, 5", "hr_new", "hr_new"))
  expect_equal(ch$field, c("Share (0 to 1)", "Lower bound", "Starting values"))
  expect_equal(ch$new, c("0.35", "0.1", "0.5 0.7"))
})

test_that("pex_changes names starting shares by state and strategy, after the curves", {
  old <- pex_test_three_state()
  new <- pex_add_initial_shares(old, data.frame(strategy = "New", state = c("Healthy", "Sick"),
                                                expression = c("C", "0.25")))
  new$curves <- data.frame(strategy = "Old", state = "Sick", expression = "0.5")
  ch <- pex_changes(old, .pex_as_model(new))
  expect_equal(ch$section, c("Survival curves", "Starting shares", "Starting shares"))
  expect_equal(ch$item, c("Sick (Old)", "Healthy (New)", "Sick (New)"))
  expect_equal(ch$change, rep("added", 3))
  expect_equal(ch$new[2:3], c("Formula: C", "Formula: 0.25"))
})

test_that("pex_changes names values at the start by state, value and strategy, after values on entry", {
  old <- pex_test_three_state()
  new <- pex_add_start_values(old, data.frame(strategy = "New", state = c("Healthy", "Sick"),
                                              value = c("cost", "qaly"),
                                              expression = c("200", "-0.1")))
  new$entry_values <- data.frame(strategy = "Old", state = "Dead", value = "cost",
                                 expression = "500")
  ch <- pex_changes(old, .pex_as_model(new))
  expect_equal(ch$section, c("One-off values on entry", "Values at the start",
                             "Values at the start"))
  expect_equal(ch$item, c("Dead: cost (Old)", "Healthy: cost (New)", "Sick: qaly (New)"))
  expect_equal(ch$change, rep("added", 3))
  expect_equal(ch$new[2:3], c("Formula: 200", "Formula: -0.1"))
})

test_that("pex_changes matches correlations in either order and repeated rows in turn", {
  old <- pex_add_correlations(pex_test_three_state(),
                              data.frame(parameter_1 = "u_H", parameter_2 = "u_S",
                                         correlation = 0.5))
  new <- pex_add_correlations(old, data.frame(parameter_1 = "u_S", parameter_2 = "u_H",
                                              correlation = 0.5))
  expect_equal(nrow(pex_changes(old, new)), 0)
  twice <- pex_test_three_state()
  twice$parameters <- rbind(twice$parameters, twice$parameters[4, ])
  ch <- pex_changes(twice, pex_test_three_state())
  expect_equal(unname(unlist(ch[, c("section", "item", "change")])),
               c("Parameters", "c_new", "removed"))
})

test_that("pex_changes writes numbers in full and flags as yes or no", {
  old <- pex_test_three_state()
  new <- old
  old$parameters$value[1] <- 0.1 + 0.2
  new$parameters$value[1] <- 0.3
  new$parameters$value[4] <- 1e6
  new$states$dead[2] <- TRUE
  ch <- pex_changes(old, new)
  expect_equal(ch$old[ch$item == "base_rate"], "0.30000000000000004")
  expect_equal(ch$new[ch$item == "base_rate"], "0.29999999999999999")
  expect_equal(ch$new[ch$item == "c_new"], "1000000")
  expect_equal(unname(unlist(ch[ch$item == "Sick", c("section", "field", "old", "new")])),
               c("Health states", "Dead", "no", "yes"))
})

test_that("pex_changes names subgroups and their values by subgroup and input", {
  old <- pex_set_subgroups(pex_test_three_state(), data.frame(hr_new = c(0.5, 0.8)),
                           names = c("Frail", "Fit"), weights = c(1, 3))
  new <- old
  new$subgroups$weight[2] <- 4
  new$subgroup_values$value[1] <- "0.4"
  ch <- pex_changes(old, new)
  expect_identical(ch$section, c("Subgroups", "Subgroup values"))
  expect_identical(ch$item, c("Fit", "Frail: hr_new"))
  expect_identical(ch$field, c("Weight (share of the population)", "Value in the subgroup"))
  expect_identical(c(ch$old, ch$new), c("3", "0.5", "4", "0.4"))
})

test_that("pex_changes names the rows of patient data by patient and variable", {
  old <- pex_test_des()
  old$patient_data <- data.frame(patient = c(1, 2), variable = "w", value = c(10, 20))
  old <- pex_model(type = "des", items = old$items, events = old$events,
                   reactions = old$reactions, outcomes = old$outcomes,
                   strategies = old$strategies, patient_data = old$patient_data)
  new <- old
  new$patient_data$value[2] <- 25
  ch <- pex_changes(old, new)
  expect_identical(ch$section, "Patient data")
  expect_identical(ch$item, "Patient 2, w")
  expect_identical(c(ch$old, ch$new), c("20", "25"))
})

test_that("pex_changes names the samples of a set by set, sample and parameter", {
  old <- pex_set_samples(pex_test_three_state(), data.frame(hr_new = c(0.5, 0.6)), "NMA")
  new <- old
  new$samples$value[2] <- 0.65
  ch <- pex_changes(old, new)
  expect_identical(ch$section, "Samples")
  expect_identical(ch$item, "Set NMA, sample 2, hr_new")
  expect_identical(c(ch$old, ch$new), c("0.6", "0.65"))
})

test_that("pex_changes names the settings that draw patients from the patient data", {
  old <- pex_test_des()
  new <- old
  new$settings$patient_rows <- "with_replacement"
  new$settings$patient_weight <- "w"
  ch <- pex_changes(old, new)
  expect_identical(ch$item, c("Patients from the patient data",
                              "Weight of each patient in the draw"))
  expect_identical(ch$new, c("with_replacement", "w"))
})

test_that("pex_changes names resources by name and the constrained setting", {
  old <- pex_example("beds_sim")
  new <- old
  new$resources$expression[1] <- "600"
  new$settings$constrained <- FALSE
  ch <- pex_changes(old, new)
  expect_identical(ch$section, c("Settings", "Resources"))
  expect_identical(ch$item, c("Patients share the resources (constrained)", "beds"))
  expect_identical(ch$new, c("no", "600"))
})

test_that("pex_compare_versions puts two versions' results side by side (D307)", {
  a <- pex_example("hiv")
  b <- a
  b$settings$discount_costs <- 0.05
  x <- pex_compare_versions(a, b, c("A", "B"))
  ra <- pex_run(a)
  rb <- pex_run(b)
  expect_equal(x$cost_A, ra$summary$cost)
  expect_equal(x$cost_change, rb$summary$cost - ra$summary$cost)
  expect_equal(x$nmb_B, attr(x, "wtp") * rb$summary$qaly - rb$summary$cost)
  expect_error(pex_compare_versions(a, b, c("A", "A")), "two different names")
})

test_that("pex_add_note keeps reviewers' notes in the model, changing no result (D325)", {
  m <- pex_example("hiv")
  n <- pex_add_note(m, "parameters", "rr", "Which trial gives this?", author = "Reviewer")
  expect_identical(n$review_notes$status, "open")
  expect_true(.pex_same_results(m, n))
  back <- pex_from_json(pex_to_json(n))
  expect_identical(back$review_notes, n$review_notes)
  expect_match(paste(pex_report(n), collapse = "\n"), "Which trial gives this?", fixed = TRUE)
  expect_error(pex_add_note(m, "nowhere", "x", "y"), "parts")
  expect_error(pex_add_note(m, "parameters", "rr", " "), "empty")
})

test_that("every column of a compared section has a label in the changes", {
  special <- c("scenarios", "subgroup_values", "calibration_targets", "calibration_parameters")
  for (sec in setdiff(names(.pex_change_keys), special)) {
    fields <- setdiff(names(.pex_cols[[sec]]), .pex_change_keys[[sec]])
    expect_true(all(fields %in% names(.pex_change_fields)), label = sec)
  }
  a <- pex_example("hiv")
  b <- a
  b$parameters$source[1] <- "Trial X"
  b$cost_categories$unit[1] <- "year"
  ch <- pex_changes(a, b)
  expect_identical(ch$field, c("Costs in the states", "Source"))
})
