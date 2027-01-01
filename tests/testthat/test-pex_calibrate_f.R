pex_test_calibration <- function() {
  pex_model(
    name = "Calibration test",
    settings = pex_settings(n_cycles = 10, discount_costs = 0, discount_effects = 0),
    states = data.frame(name = c("Alive", "Dead"), initial = c(1, 0), dead = c(FALSE, TRUE)),
    strategies = c("A", "B"),
    parameters = data.frame(name = c("p_a", "p_b", "c_alive"), value = c(0.1, 0.2, 100),
                            dist = "fixed", dsa_low = c(0.01, 0.01, NA),
                            dsa_high = c(0.5, 0.5, NA)),
    transitions = data.frame(strategy = c("A", "B", NA, NA),
                             from = c("Alive", "Alive", "Alive", "Dead"),
                             to = c("Dead", "Dead", "Alive", "Dead"),
                             expression = c("p_a", "p_b", "C", "1")),
    state_values = data.frame(state = "Alive", value = c("utility", "cost"),
                              expression = c("1", "c_alive")))
}

pex_two_targets <- data.frame(strategy = c("A", "B"), state = "Dead", time = c(5, 3),
                              share = c(0.5, 0.6))
pex_two_solution <- c(p_a = 1 - 0.5^(1 / 5), p_b = 1 - 0.4^(1 / 3))

test_that("pex_calibrate finds one probability from the share dead at a time", {
  m <- pex_test_calibration()
  cal <- pex_calibrate(m, "p_a", data.frame(strategy = "A", state = "Dead", time = 5,
                                            share = 0.5))
  expect_s3_class(cal, "pex_calibration")
  expect_equal(cal$method, "Brent")
  expect_equal(cal$parameters$name, "p_a")
  expect_equal(cal$parameters$lower, 0.01)
  expect_equal(cal$parameters$upper, 0.5)
  expect_equal(cal$parameters$start, 0.1)
  expect_equal(cal$parameters$calibrated, unname(pex_two_solution["p_a"]), tolerance = 1e-7)
  expect_equal(cal$targets$start, 1 - 0.9^5)
  expect_equal(cal$targets$calibrated, 0.5, tolerance = 1e-7)
  expect_equal(cal$searches$convergence, 0L)
  expect_equal(cal$searches$infeasible, 0L)
  expect_gt(cal$searches$evaluations, 0L)
  p <- cal$model$parameters
  expect_equal(p$value[p$name == "p_a"], cal$parameters$calibrated)
  expect_equal(p$value[p$name != "p_a"], c(0.2, 100))
  expect_equal(unname(pex_run(cal$model)$trace$A[6, "Dead"]), cal$targets$calibrated)
})

test_that("pex_calibrate finds two probabilities from two targets by Nelder-Mead", {
  m <- pex_test_calibration()
  cal <- pex_calibrate(m, c("p_a", "p_b"), pex_two_targets, control = list(reltol = 1e-12))
  expect_equal(cal$method, "Nelder-Mead")
  expect_equal(cal$parameters$calibrated, unname(pex_two_solution), tolerance = 1e-6)
  expect_equal(cal$targets$start, c(1 - 0.9^5, 1 - 0.8^3))
  expect_equal(cal$targets$calibrated, c(0.5, 0.6), tolerance = 1e-6)
  expect_equal(cal$searches$sum_of_squares,
               sum((cal$targets$calibrated - cal$targets$share)^2))
  expect_equal(unname(cal$values[1, ]), cal$parameters$calibrated)
  expect_equal(colnames(cal$values), c("p_a", "p_b"))
  expect_equal(cal$best, 1L)
})

test_that("pex_calibrate joins the shares of two boundaries for a time between them", {
  m <- pex_test_calibration()
  cal <- pex_calibrate(m, "p_a", data.frame(strategy = "A", state = "Dead", time = 4.5,
                                            share = 0.5))
  expect_equal(cal$targets$start, 1 - (0.9^4 + 0.9^5) / 2)
  dead <- pex_run(cal$model)$trace$A[, "Dead"]
  expect_equal(cal$targets$calibrated, (dead[5] + dead[6]) / 2)
  expect_equal(cal$targets$calibrated, 0.5, tolerance = 1e-7)
})

test_that("pex_calibrate weighs the targets", {
  m <- pex_test_calibration()
  conflicting <- data.frame(strategy = "A", state = "Dead", time = 5, share = c(0.5, 0.3),
                            weight = c(1, 3))
  cal <- pex_calibrate(m, "p_a", conflicting)
  expect_equal(cal$parameters$calibrated, 1 - 0.65^(1 / 5), tolerance = 1e-7)
  expect_equal(cal$targets$weight, c(1, 3))
  left_out <- data.frame(strategy = "A", state = "Dead", time = 5, share = c(0.5, 0.9),
                         weight = c(1, 0))
  expect_equal(pex_calibrate(m, "p_a", left_out)$parameters$calibrated,
               unname(pex_two_solution["p_a"]), tolerance = 1e-7)
})

test_that("pex_calibrate keeps within the bounds and says when a value is at one", {
  m <- pex_test_calibration()
  expect_warning(
    cal <- pex_calibrate(m, c("p_a", "p_b"), pex_two_targets, upper = c(p_a = 0.1),
                         control = list(reltol = 1e-12)),
    "'p_a'.*upper bound")
  expect_lte(cal$parameters$calibrated[1], 0.1)
  expect_gt(cal$parameters$calibrated[1], 0.0999)
  expect_equal(cal$parameters$upper, c(0.1, Inf))
  expect_equal(cal$parameters$lower, c(-Inf, -Inf))
  expect_gt(cal$searches$infeasible, 0L)
  expect_warning(
    cal <- pex_calibrate(m, c("p_a", "p_b"), pex_two_targets, method = "L-BFGS-B",
                         lower = c(0, 0), upper = c(0.1, 1)),
    "upper bound")
  expect_equal(cal$parameters$calibrated[1], 0.1)
  expect_equal(cal$parameters$calibrated[2], unname(pex_two_solution["p_b"]),
               tolerance = 1e-4)
})

test_that("pex_calibrate steps over values where the model cannot run", {
  m <- pex_test_calibration()
  targets <- data.frame(strategy = c("A", "B"), state = "Dead", time = c(2, 3),
                        share = c(1 - 0.03^2, 0.6))
  cal <- pex_calibrate(m, c("p_a", "p_b"), targets, start = c(0.9, 0.2),
                       control = list(reltol = 1e-12))
  expect_gt(cal$searches$infeasible, 0L)
  expect_equal(cal$parameters$calibrated, c(0.97, unname(pex_two_solution["p_b"])),
               tolerance = 1e-5)
})

test_that("pex_calibrate searches from several starts and keeps the best", {
  m <- pex_test_calibration()
  starts <- data.frame(p_b = c(0.1, 0.4), p_a = c(0.05, 0.3))
  cal <- pex_calibrate(m, c("p_a", "p_b"), pex_two_targets, start = starts,
                       control = list(reltol = 1e-12))
  expect_equal(unname(cal$start_values), cbind(c(0.05, 0.3), c(0.1, 0.4)))
  expect_equal(colnames(cal$start_values), c("p_a", "p_b"))
  expect_equal(nrow(cal$searches), 2L)
  expect_equal(nrow(cal$values), 2L)
  expect_equal(cal$best, which.min(cal$searches$sum_of_squares))
  expect_equal(cal$parameters$start, unname(cal$start_values[cal$best, ]))
  for (s in 1:2) expect_equal(unname(cal$values[s, ]), unname(pex_two_solution), tolerance = 1e-6)
  expect_output(print(cal), "Search")
})

test_that("pex_calibrate warns when a search does not converge", {
  m <- pex_test_calibration()
  expect_warning(cal <- pex_calibrate(m, c("p_a", "p_b"), pex_two_targets,
                                      control = list(maxit = 3)),
                 "did not converge")
  expect_equal(cal$searches$convergence, 1L)
})

test_that("pex_calibrate calibrates a partitioned survival model", {
  m <- pex_test_psm()
  cal <- pex_calibrate(m, "r_pfs", data.frame(strategy = "A", state = "PF", time = 2,
                                              share = exp(-0.4 * 2)),
                       lower = 0.1, upper = 1)
  expect_equal(cal$parameters$calibrated, 0.4, tolerance = 1e-7)
  expect_equal(cal$targets$start, exp(-0.3 * 2))
})

test_that("pex_calibrate prints the parameters, the targets and the fit", {
  m <- pex_test_calibration()
  cal <- pex_calibrate(m, c("p_a", "p_b"), pex_two_targets)
  out <- capture.output(print(cal))
  expect_match(out[1], "Calibration of 2 parameters to 2 targets (Nelder-Mead)", fixed = TRUE)
  expect_true(any(grepl("p_a", out)) && any(grepl("p_b", out)))
  expect_true(any(grepl("A, Dead at 5 years", out, fixed = TRUE)))
  expect_true(any(grepl("Sum of squared differences", out, fixed = TRUE)))
  expect_true(any(grepl("converged", out, fixed = TRUE)))
})

test_that("pex_calibrate explains what it cannot do", {
  m <- pex_test_calibration()
  t1 <- data.frame(strategy = "A", state = "Dead", time = 5, share = 0.5)
  expect_error(pex_calibrate(m, "nope", t1), "'nope' is not a parameter")
  expect_error(pex_calibrate(pex_test_three_state(), "p_HS", t1), "'p_HS' is a calculation")
  expect_error(pex_calibrate(m, c("p_a", "p_a"), t1), "more than once")
  expect_error(pex_calibrate(m, character(0), t1), "at least one parameter")
  expect_error(pex_calibrate(m, "p_a", t1[, -4]), "columns strategy, state, time and share")
  bad <- data.frame(strategy = c("A", "C", "A", "A", "A", "A"),
                    state = c("Dead", "Dead", "Gone", "Dead", "Dead", "Dead"),
                    time = c(5, 5, 5, 11, -1, 5), share = c(0.5, 0.5, 0.5, 0.5, 0.5, 50),
                    weight = c(1, 1, 1, 1, 1, -1))
  expect_error(pex_calibrate(m, "p_a", bad), paste0(
    "(?s)row 2: 'C' is not a strategy.*row 3: 'Gone' is not a state.*",
    "row 4: the time is after the time horizon.*row 5: the time cannot be negative.*",
    "row 6: the share must be between 0 and 1 \\(0.85 for 85%\\); the weight"), perl = TRUE)
  expect_error(pex_calibrate(m, "p_a", transform(t1, weight = 0)), "weight above 0")
  expect_error(pex_calibrate(m, "c_alive", t1), "DSA low and high values of 'c_alive'")
  expect_error(pex_calibrate(m, c("p_a", "p_b"), pex_two_targets, method = "Brent"),
               "one parameter")
  expect_error(pex_calibrate(m, c("p_a", "p_b"), pex_two_targets, method = "BFGS",
                             lower = c(0, 0)), "BFGS takes no bounds")
  expect_error(pex_calibrate(m, "p_a", t1, method = "SANN"), "'method' must be one of")
  expect_error(pex_calibrate(m, "p_a", t1, lower = 0.4, upper = 0.2), "below its upper bound")
  expect_error(pex_calibrate(m, c("p_a", "p_b"), pex_two_targets, lower = c(0, 0, 0)),
               "one value per parameter")
  expect_error(pex_calibrate(m, c("p_a", "p_b"), pex_two_targets, upper = c(p_c = 1)),
               "one value per parameter")
  expect_error(pex_calibrate(m, "p_a", t1, start = 0.6), "outside its bounds")
  expect_error(pex_calibrate(m, c("p_a", "p_b"), pex_two_targets, start = c(NA, 0.2)),
               "finite numbers")
  expect_error(pex_calibrate(m, c("p_a", "p_b"), pex_two_targets, start = c(1.5, 0.2)),
               "cannot run at start 1 \\(p_a = 1.5")
  expect_error(pex_calibrate(m, "p_a", t1, start = data.frame(p_a = c(0.1, 0.2))),
               "one start at most")
  # A simulation is calibrated to the states its patients are in (D326).
  expect_error(pex_calibrate(pex_test_des(), "p_a", t1), "the setting state_item")
  broken <- unclass(m)
  broken$transitions$expression[1] <- "p_unknown"
  expect_error(pex_calibrate(.pex_as_model(broken), "p_a", t1), "The model has 1 error")
})

test_that("pex_calibrate takes the parameters, bounds, starts and targets from the model", {
  m <- pex_add_calibration(
    pex_test_calibration(), targets = pex_two_targets,
    parameters = data.frame(parameter = c("p_a", "p_b"), lower = c(NA, 0), upper = NA,
                            start = c("0.05 0.3", "0.1")))
  cal <- pex_calibrate(m, control = list(reltol = 1e-12))
  same <- pex_calibrate(m, c("p_a", "p_b"), pex_two_targets,
                        start = cbind(p_a = c(0.05, 0.3), p_b = 0.1), lower = c(p_b = 0),
                        control = list(reltol = 1e-12))
  expect_equal(cal$parameters, same$parameters)
  expect_equal(cal$targets, same$targets)
  expect_equal(cal$values, same$values)
  expect_equal(cal$parameters$lower, c(-Inf, 0))
  expect_equal(unname(cal$start_values), cbind(c(0.05, 0.3), c(0.1, 0.1)))
  expect_equal(cal$parameters$calibrated, unname(pex_two_solution), tolerance = 1e-6)
  expect_equal(cal$targets$weight, c(1, 1))
  given <- pex_calibrate(m, start = c(0.2, 0.3), control = list(reltol = 1e-12))
  expect_equal(unname(given$start_values), cbind(0.2, 0.3))
  expect_equal(given$parameters$lower, c(-Inf, 0))
  blank <- pex_add_calibration(m, parameters = transform(m$calibration_parameters, start = ""))
  expect_equal(unname(pex_calibrate(blank)$start_values), cbind(0.1, 0.2))
  own <- pex_calibrate(m, "p_a", pex_two_targets[1, ])
  expect_equal(own$method, "Brent")
  expect_equal(own$parameters$lower, 0.01)
  weighted <- pex_add_calibration(m, targets = transform(pex_two_targets, weight = c(NA, 2)))
  expect_equal(pex_calibrate(weighted)$targets$weight, c(1, 2))
})

test_that("pex_calibrate explains what is missing or wrong in the model's sections", {
  m <- pex_test_calibration()
  expect_error(pex_calibrate(m), "the model has no parameters to calibrate")
  expect_error(pex_calibrate(m, "p_a"), "the model has no calibration targets")
  bad_targets <- pex_add_calibration(m, targets = data.frame(
    strategy = c("A", "X"), state = "Dead", time = 5, share = 0.5))
  expect_error(pex_calibrate(bad_targets, "p_a"),
               "the targets cannot be used:.*row 2: 'X' is not a strategy of the model")
  bad_parameters <- pex_add_calibration(
    bad_targets, targets = pex_two_targets,
    parameters = data.frame(parameter = c("p_a", "p_a"), lower = NA, upper = NA, start = ""))
  expect_error(pex_calibrate(bad_parameters),
               "the parameters to calibrate cannot be used:.*row 2: 'p_a' is named in an earlier row")
  expect_error(pex_calibrate(m, "p_a", data.frame(strategy = "A", state = "Dead", time = 5,
                                                  share = 0.5, weight = Inf)),
               "the weight must be a number of at least 0")
})

test_that("the starts of a parameter to calibrate are numbers in decimal notation", {
  expect_equal(.pex_parse_starts("0.1; 2e-1"), c(0.1, 0.2))
  expect_null(.pex_parse_starts("0.1 1e"))
  expect_null(.pex_parse_starts("0x1A"))
  m <- pex_add_calibration(pex_test_calibration(), targets = pex_two_targets,
                           parameters = data.frame(parameter = "p_a", lower = NA, upper = NA,
                                                   start = "1e"))
  expect_error(pex_calibrate(m),
               "row 1: the starts must be numbers separated by spaces or semicolons")
})

test_that("pex_calibrate keeps its warnings and the traces at the start and the calibrated values", {
  m <- pex_test_calibration()
  t1 <- data.frame(strategy = "A", state = "Dead", time = 5, share = 0.5)
  cal <- pex_calibrate(m, "p_a", t1)
  expect_identical(cal$warnings, character(0))
  expect_named(cal$traces, c("start", "calibrated"))
  expect_named(cal$traces$calibrated, "A")
  expect_equal(cal$traces$calibrated$A, pex_run(cal$model)$trace$A)
  expect_equal(cal$traces$start$A, pex_run(m)$trace$A)
  expect_warning(slow <- pex_calibrate(m, c("p_a", "p_b"), pex_two_targets,
                                       control = list(maxit = 3)), "did not converge")
  expect_length(slow$warnings, 1)
  expect_match(slow$warnings, "the search did not converge", fixed = TRUE)
  expect_named(slow$traces$calibrated, c("A", "B"))
})

test_that("pex_calibrate's SIR draws a posterior that the model takes as a set of samples", {
  m <- pex_example("thr")
  m$calibration_targets$weight <- 1 / 0.0005^2
  sir <- function(model, ...) {
    pex_calibrate(model, method = "SIR", control = list(n_sim = 500, n_post = 200), ...)
  }
  cal <- sir(m)
  expect_equal(dim(cal$posterior), c(200L, 2L))
  expect_equal(colnames(cal$posterior), c("lngamma", "lnrrNP1"))
  expect_equal(cal$parameters$calibrated, unname(colMeans(cal$posterior)))
  expect_true(all(cal$parameters$low < cal$parameters$calibrated &
                    cal$parameters$calibrated < cal$parameters$high))
  expect_true(cal$sir$ess > 1 && cal$sir$ess <= 500)
  expect_identical(sir(m)$posterior, cal$posterior)
  expect_match(.pex_calibration_sentence(cal), "drew 500 samples of 2 parameters")
  used <- .pex_use_calibration(cal, m)
  expect_true(.pex_uses_calibration(cal, used))
  expect_true(.pex_calibration_matches(cal, used))
  expect_match(.pex_calibration_use_sentence(cal, used), "the set 'Calibration'", fixed = TRUE)
  drawn <- pex_sample_parameters(used, 200, seed = 1)[, colnames(cal$posterior)]
  expect_equal(unname(colMeans(drawn)), cal$parameters$calibrated)
  expect_error(sir(m, start = 0.3), "takes no 'start'")
  expect_error(sir(used), "drawn from a set of samples")
  expect_warning(sir(pex_example("thr")), "every target has the weight 1")
})

test_that("pex_calibrate's SIR gives each target's posterior interval and plots the posteriors", {
  m <- pex_example("thr")
  m$calibration_targets$weight <- 1 / 0.0005^2
  cal <- pex_calibrate(m, method = "SIR", control = list(n_sim = 500, n_post = 200))
  expect_equal(dim(cal$prior), c(500L, 2L))
  expect_true(all(cal$targets$low <= cal$targets$high))
  expect_true(all(c("2.5%", "97.5%") %in% names(.pex_calibration_tables(cal)$targets)))
  grDevices::pdf(NULL)
  on.exit(grDevices::dev.off())
  drawn <- pex_plot_calibration(cal, show = "parameters")
  expect_equal(drawn$posterior_mean, cal$parameters$calibrated)
  expect_true(all(drawn$prior_low < drawn$prior_high))
  expect_no_error(pex_plot_calibration(cal))
  expect_error(pex_plot_calibration(pex_run(m), show = "parameters"), "Bayesian calibration")
})

test_that("pex_compare_targets compares the base case with the model's targets", {
  m <- pex_add_calibration(pex_test_calibration(), targets = data.frame(
    strategy = c("A", "B", "X"), state = "Dead", time = c(5, 4.5, 1), share = c(0.5, 0.6, 0.1),
    weight = c(NA, 2, 1)))
  cmp <- pex_compare_targets(pex_run(m))
  expect_named(cmp, c("strategy", "state", "time", "share", "weight", "n", "model",
                      "difference"))
  expect_equal(cmp$strategy, c("A", "B"))
  expect_equal(cmp$weight, c(1, 2))
  expect_equal(cmp$model, c(1 - 0.9^5, 1 - (0.8^4 + 0.8^5) / 2))
  expect_equal(cmp$difference, cmp$model - cmp$share)
  usable <- pex_add_calibration(m, targets = m$calibration_targets[1:2, ])
  cal <- pex_calibrate(usable, c("p_a", "p_b"), control = list(reltol = 1e-12))
  expect_equal(pex_compare_targets(pex_run(cal$model))$model, cal$targets$calibrated)
  none <- pex_compare_targets(pex_run(pex_test_calibration()))
  expect_equal(nrow(none), 0)
  expect_named(none, names(cmp))
  expect_equal(nrow(pex_compare_targets(pex_run(pex_test_des()))), 0)
  expect_error(pex_compare_targets(m), "pex_run()", fixed = TRUE)
})

test_that("pex_plot_calibration draws the targets over the model's shares", {
  grDevices::pdf(NULL)
  on.exit(grDevices::dev.off())
  m <- pex_add_calibration(pex_test_calibration(), targets = rbind(
    pex_two_targets, data.frame(strategy = "A", state = "Alive", time = 2, share = 0.8)))
  expect_invisible(pex_plot_calibration(pex_run(m)))
  cal <- pex_calibrate(m, c("p_a", "p_b"))
  expect_invisible(pex_plot_calibration(cal))
  expect_error(pex_plot_calibration(pex_run(pex_test_calibration())), "no calibration targets")
  expect_error(pex_plot_calibration(m), "pex_run() or pex_calibrate()", fixed = TRUE)
})

test_that("the calibration plot is read at the model's times and at its targets'", {
  grDevices::png(tempfile(fileext = ".png"), width = 600, height = 400, res = 96)
  on.exit(grDevices::dev.off())
  m <- pex_add_calibration(pex_test_calibration(), targets = rbind(
    pex_two_targets, data.frame(strategy = "A", state = "Alive", time = 2.5, share = 0.8)))
  res <- pex_run(m)
  panels <- .pex_record_readout(function() pex_plot_calibration(res))
  expect_equal(vapply(panels, `[[`, "", "name"), c("Alive", "Dead"))
  read <- \(p, j, x) .pex_readout_text(p, .pex_readout_position(p[[j]], x))
  pct <- \(v) .pex_readout_value(v, "percent")
  tr <- res$trace
  expect_equal(read(panels, 2, 3.2), paste0("Dead, at 3 years: A ", pct(tr$A[4, "Dead"]), "; B ",
                                           pct(tr$B[4, "Dead"]), "; Target for B 60.0%"))
  expect_equal(read(panels, 2, 4), paste0("Dead, at 4 years: A ", pct(tr$A[5, "Dead"]), "; B ",
                                         pct(tr$B[5, "Dead"])))
  expect_equal(read(panels, 1, 2.4), paste0("Alive, at 2.5 years: A ",
                                           pct(mean(tr$A[3:4, "Alive"])), "; Target for A 80.0%"))
  cal <- pex_calibrate(m, c("p_a", "p_b"))
  panels <- .pex_record_readout(function() pex_plot_calibration(cal))
  expect_match(read(panels, 2, 5), paste0("^Dead, at 5 years: A [0-9.]+%; A at the start ",
                                         "[0-9.]+%; Target for A 50.0%; B [0-9.]+%; B at the ",
                                         "start [0-9.]+%$"))
})

test_that("calibration targets can be counts of people (D250)", {
  tg <- data.frame(share = c(0.2, 0.5), weight = c(1, 2), n = c(NA, 40))
  dev <- 2 * (20 * log(20 / (40 * 0.4)) + 20 * log(20 / (40 * 0.6)))
  expect_equal(.pex_calibration_fit(c(0.25, 0.4), tg), 0.05^2 + 2 * dev)
  expect_equal(.pex_calibration_fit(rbind(c(0.25, 0.4), c(0.25, 0.4)), tg),
               rep(0.05^2 + 2 * dev, 2))
  expect_identical(.pex_calibration_fit(c(0.25, 0), tg), Inf)
  m <- pex_example("thr")
  m$calibration_targets$n <- 500
  m <- .pex_as_model(unclass(m))
  cal <- pex_calibrate(m)
  expect_match(.pex_calibration_sentence(cal), "binomial deviances")
  expect_true("People" %in% names(.pex_calibration_tables(cal)$targets))
  m$calibration_targets$n[1] <- 0.5
  expect_match(paste(pex_validate(.pex_as_model(unclass(m)))$message, collapse = " "),
               "people observed must be a number of at least 1")
})

test_that("pex_calibrate's IMIS and MCMC reach the posterior that SIR draws (D298)", {
  m <- pex_example("thr")
  m$calibration_targets$weight <- 1 / 0.0005^2
  sir <- pex_calibrate(m, method = "SIR", control = list(n_sim = 4000, n_post = 500))
  imis <- pex_calibrate(m, method = "IMIS",
                        control = list(n_sim = 1000, n_round = 200, n_post = 500))
  mcmc <- suppressWarnings(pex_calibrate(m, method = "MCMC",
                                         control = list(n_sim = 4000, chains = 4, n_post = 500)))
  sd_sir <- apply(sir$posterior, 2, sd)
  expect_true(all(abs(imis$parameters$calibrated - sir$parameters$calibrated) < 2 * sd_sir))
  expect_true(all(abs(mcmc$parameters$calibrated - sir$parameters$calibrated) < 2 * sd_sir))
  expect_equal(dim(mcmc$posterior), c(500L, 2L))
  expect_true(mcmc$mcmc$acceptance > 0 && mcmc$mcmc$acceptance < 1)
  expect_match(.pex_calibration_sentence(imis), "incremental mixture importance sampling")
  expect_match(.pex_calibration_sentence(mcmc), "Markov chains")
  par <- data.frame(dist = "pert", value = 0.3, se = NA, min = 0.1, max = 0.9)
  expect_equal(integrate(\(x) exp(.pex_log_density(par, x)), 0.1, 0.9)$value, 1,
               tolerance = 1e-6)
  expect_equal(.pex_cdf(par, .pex_qpert(0.7, 0.1, 0.3, 0.9)), 0.7)
})

test_that("pex_calibrate calibrates a simulation to its state trace (D326)", {
  st <- list(time = c(0, 1, 2), shares = list(a = matrix(c(1, 0.5, 0.2, 0, 0.5, 0.8), 3,
                                                         dimnames = list(NULL, c("1", "2")))))
  tg <- data.frame(strategy = "a", state = c("1", "2"), time = c(1.5, 2), share = 0)
  expect_equal(.pex_des_target_shares(st, tg), c(0.35, 0.8))
  expect_error(.pex_des_target_shares(st, transform(tg, state = "9")), "no state '9'")
  m <- pex_example("sick_sicker_microsim")
  m$settings$patients <- 50L
  targets <- data.frame(strategy = "no_treatment", state = "2", time = 5, share = 0.1)
  expect_error(pex_calibrate(m, "p_HS1", targets, method = "SIR"), "too slow")
  expect_error(pex_calibrate(m, "p_HS1", targets, method = "L-BFGS-B", lower = 0.05,
                             upper = 0.4), "Nelder-Mead")
  no_item <- m
  no_item$settings$state_item <- NA_character_
  expect_error(pex_calibrate(no_item, "p_HS1", targets), "state_item")
  skip_on_cran()
  fit <- pex_calibrate(m, "p_HS1", targets, method = "Brent", lower = 0.05, upper = 0.4)
  expect_true(fit$parameters$calibrated > 0.05 && fit$parameters$calibrated < 0.4)
  expect_false(is.null(attr(fit$traces$calibrated, "time")))
})

test_that("an MCMC calibration keeps its chains for trace and autocorrelation plots (item 180)", {
  m <- pex_example("thr")
  m$calibration_targets$weight <- 1 / 0.0005^2
  mcmc <- suppressWarnings(pex_calibrate(m, method = "MCMC",
                                         control = list(n_sim = 2000, chains = 4, n_post = 200)))
  expect_equal(dim(mcmc$mcmc$chains)[2:3], c(4L, 2L))
  pdf(NULL)
  on.exit(grDevices::dev.off())
  tr <- pex_plot_calibration(mcmc, show = "trace")
  ac <- pex_plot_calibration(mcmc, show = "autocorrelation")
  expect_length(tr, 2L)
  expect_equal(ac[[1L]]$autocorrelation[1L], 1)
  expect_error(pex_plot_calibration(pex_run(m), show = "trace"), "MCMC")
})

test_that("IMIS and MCMC run with bounds that leave out some of the prior (D417)", {
  m <- pex_example("thr")
  m$calibration_targets$weight <- 1 / 0.0005^2
  p <- m$parameters[m$parameters$name %in% m$calibration_parameters$name, ]
  lo <- stats::setNames(vapply(seq_len(nrow(p)), \(k) .pex_quantile(p[k, ], 0.05), 0), p$name)
  hi <- stats::setNames(vapply(seq_len(nrow(p)), \(k) .pex_quantile(p[k, ], 0.95), 0), p$name)
  control <- list(IMIS = list(n_sim = 400, n_round = 100, n_post = 100),
                  MCMC = list(n_sim = 400, chains = 4, n_post = 100))
  for (method in c("IMIS", "MCMC")) {
    x <- suppressWarnings(pex_calibrate(m, method = method, lower = lo, upper = hi,
                                        control = control[[method]]))
    expect_true(all(x$parameters$calibrated >= lo & x$parameters$calibrated <= hi))
  }
})
