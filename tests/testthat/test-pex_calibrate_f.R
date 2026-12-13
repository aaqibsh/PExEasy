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
  expect_equal(pex_run(cal$model)$trace$A[6, "Dead"], cal$targets$calibrated)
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
  expect_error(pex_calibrate(pex_test_des(), "p_a", t1), "not available for patient-level")
  broken <- unclass(m)
  broken$transitions$expression[1] <- "p_unknown"
  expect_error(pex_calibrate(.pex_as_model(broken), "p_a", t1), "The model has 1 error")
})
