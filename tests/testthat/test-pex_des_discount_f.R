test_that("discounting by steps is exact and one rate throughout is the engine's (D413)", {
  steps <- list(breaks = c(4, 9), rates = c(0.03, 0.01, 0.02))
  same <- list(breaks = c(4, 9), rates = rep(0.03, 3))
  t0 <- c(0, 1, 3.5, 6, 10)
  t1 <- c(2, 5, 12, 6, 14)
  expect_equal(.pex_disc_ongoing(0.03, t0, t1, 2, same), disc_ongoing_v(0.03, t0, t1, 2))
  expect_equal(.pex_disc_instant(0.03, t1, 2, same), disc_instant_v(0.03, t1, 2))
  expect_equal(.pex_disc_cycle(0.03, t0, 0.5, t1, 2, 0, NULL, same),
               disc_cycle_v(0.03, t0, 0.5, t1, 2, 0))
  f <- function(s) exp(-.pex_disc_log(s, steps))
  expect_equal(f(c(2, 6, 11)), c(1.03^-2, 1.03^-4 * 1.01^-2, 1.03^-4 * 1.01^-5 * 1.02^-2))
  area <- vapply(seq_along(t0), \(i) stats::integrate(f, t0[i], t1[i], rel.tol = 1e-12)$value, 1)
  expect_equal(.pex_disc_ongoing(0.03, t0, t1, 1, steps), area, tolerance = 1e-9)
  n <- disc_cycle_v(0, t0, 0.5, t1, 1, 0)
  by_hand <- vapply(seq_along(t0), \(i) sum(f(t0[i] + (seq_len(n[i]) - 1) * 0.5)), 1)
  expect_equal(.pex_disc_cycle(0.03, t0, 0.5, t1, 1, 0, NULL, steps), by_hand)
  # With steps, their rates apply, a first rate of 0 included (D417).
  expect_equal(.pex_disc_ongoing(0, t0, t1, 1, steps), area, tolerance = 1e-9)
  expect_null(.pex_des_disc_steps(pex_settings()))
  s <- .pex_des_disc_steps(pex_settings(discount_after = c(30, 75), discount_costs_after = 0.02,
                                        time_unit = "months"))
  expect_equal(s$clock$costs$breaks, c(360, 900))
  expect_equal(s$years$effects$rates, rep(0.035, 3))
  expect_equal(s$clock$costs$rates, (1 + c(0.035, 0.02, 0.02))^(1 / 12) - 1)
})

test_that("a simulation discounts at rates that change after some years (D413)", {
  m <- pex_model(
    type = "des", name = "hand", strategies = c("A", "B"),
    settings = pex_settings(patients = 1, simulation_seed = 1, discount_costs = 0.03,
                            discount_effects = 0.03, discount_after = 4,
                            discount_costs_after = 0.01, discount_effects_after = 0.02),
    parameters = data.frame(name = "x", value = 1),
    items = data.frame(name = c("c_on", "c_in", "c_cy", "q"), level = "patient_strategy",
                       expression = c("100", "0", "10", "1"), output = FALSE),
    events = data.frame(name = c("start", "mid", "death")),
    outcomes = data.frame(variable = c("c_on", "c_in", "c_cy", "q"),
                          kind = c("cost", "cost", "cost", "qaly"),
                          accrual = c("ongoing", "instant", "cycle", "ongoing")),
    reactions = data.frame(event = c("", "", "", "mid", "death"),
                           action = c("schedule", "schedule", "schedule", "set", "end"),
                           target = c("start", "mid", "death", "c_in", ""),
                           expression = c("0", "5", "10", "1000", "")))
  expect_false(any(pex_validate(m)$severity == "error"))
  r <- pex_run(m)
  d <- function(s, later) ifelse(s < 4, 1.03^-s, 1.03^-4 * (1 + later)^-(s - 4))
  ongoing <- 100 * ((1 - 1.03^-4) / log(1.03) + 1.03^-4 * (1 - 1.01^-6) / log(1.01))
  instant <- 1000 * d(5, 0.01)
  cycles <- 10 * sum(d(0:10, 0.01))
  qaly <- (1 - 1.03^-4) / log(1.03) + 1.03^-4 * (1 - 1.02^-6) / log(1.02)
  a <- r$outcomes[r$outcomes$strategy == "A", ]
  expect_equal(a$value, c(ongoing, instant, cycles, qaly))
  expect_equal(r$summary$cost[1L], ongoing + instant + cycles)
  expect_equal(r$summary$ly[1L], qaly)
  years <- r$cycles$A
  expect_equal(sum(years$cost_disc), r$summary$cost[1L])
  expect_equal(sum(years$qaly_disc), r$summary$qaly[1L])
  one <- pex_example("ssd_sim")
  flat <- one
  flat$settings$discount_after <- 5
  flat$settings$discount_costs_after <- one$settings$discount_costs
  flat$settings$discount_effects_after <- one$settings$discount_effects
  cols <- c("cost", "qaly", "ly")
  expect_equal(pex_run(flat)$summary[, cols], pex_run(one)$summary[, cols], tolerance = 1e-12)
})

test_that("a first rate of 0 takes the later rates, and years on another clock hold their cycles (D417)", {
  m <- pex_example("ssd_sim")
  m$settings$patients <- 50L
  m$settings$discount_after <- 1
  m$settings$discount_costs_after <- m$settings$discount_effects_after <- 0.5
  zero <- m
  zero$settings$discount_costs <- zero$settings$discount_effects <- 0
  tiny <- m
  tiny$settings$discount_costs <- tiny$settings$discount_effects <- 1e-12
  expect_equal(pex_run(zero)$summary$cost, pex_run(tiny)$summary$cost, tolerance = 1e-9)
  cycles <- function(unit, k) pex_model(
    type = "des", strategies = c("A", "B"),
    settings = pex_settings(patients = 1, simulation_seed = 5, time_unit = unit,
                            discount_costs = 0, discount_effects = 0),
    items = data.frame(name = c("cc", "cc_cycle_l", "q"), level = "patient_strategy",
                       expression = c("100", as.character(0.5 * k), "1")),
    events = data.frame(name = c("st", "death")),
    outcomes = data.frame(variable = c("cc", "q"), kind = c("cost", "qaly"),
                          accrual = c("cycle", "ongoing")),
    reactions = data.frame(event = c("", "", "death"), action = c("schedule", "schedule", "end"),
                           target = c("st", "death", ""),
                           expression = c("0", as.character(1.5 * k), "")))
  years <- pex_run(cycles("years", 1))$cycles$A
  months <- pex_run(cycles("months", 12))$cycles$A
  expect_equal(months$cost, c(200, 200))
  expect_equal(months$cost, years$cost)
})
