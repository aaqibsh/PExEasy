dose_model <- function() {
  pex_model(
    name = "Dose", settings = pex_settings(cycle_length = 1, n_cycles = 30, discount_costs = 0,
                                           discount_effects = 0, wtp = 20000),
    states = data.frame(name = c("Alive", "Dead"), initial = c(1, 0), dead = c(FALSE, TRUE)),
    strategies = data.frame(name = c("None", "Drug")),
    cost_categories = data.frame(name = "drug"),
    parameters = data.frame(name = c("dose", "p0"), value = c(1, 0.1)),
    transitions = data.frame(strategy = rep(c("None", "Drug"), each = 3),
                             from = c("Alive", "Alive", "Dead"), to = c("Dead", "Alive", "Dead"),
                             expression = c("p0", "C", "1", "p0 * exp(-0.5 * dose)", "C", "1")),
    state_values = data.frame(strategy = rep(c("None", "Drug"), each = 2), state = "Alive",
                              value = rep(c("utility", "drug"), 2),
                              expression = c("1", "0", "1", "2000 * dose^2")))
}

test_that("pex_optimize() finds a best value between the grid's points", {
  o <- pex_optimize(dose_model(), "dose", 0, 5)
  expect_s3_class(o, "pex_optimum")
  expect_equal(unname(o$best), 1.286, tolerance = 1e-3)
  nmb <- function(d) {
    m <- dose_model()
    m$parameters$value[1] <- d
    r <- pex_run(m)$summary
    20000 * r$qaly[2] - r$cost[2]
  }
  expect_gte(o$value, nmb(1.28) - 1e-6)
  expect_gte(o$value, nmb(1.29) - 1e-6)
  expect_output(print(o), "dose = 1.28")
})

test_that("pex_optimize() keeps a budget, takes two parameters and refuses wrong input", {
  m <- pex_example("hiv")
  o <- pex_optimize(m, c("rr_comb", "c_lami"), c(0.3, 0), c(0.9, 5000), objective = "qaly",
                    max_cost = 50000)
  expect_lte(o$cost, 50000 * (1 + 1e-9))
  expect_equal(length(o$best), 2L)
  expect_error(pex_optimize(m, "nothing", 0, 1), "name one to three")
  expect_error(pex_optimize(m, "rr_comb", 1, 0), "each lower below upper")
  expect_error(pex_optimize(m, "c_lami", 0, 5000, max_cost = 1), "no value within the bounds")
  expect_error(pex_optimize(pex_example("ssd_sim"), "p", 0, 1), "simulation")
  pdf(NULL)
  on.exit(grDevices::dev.off())
  expect_invisible(plot(o))
})

test_that("pex_optimize takes the mean over PSA samples and keeps the trade-off (item 181)", {
  m <- dose_model()
  m$parameters$dist[m$parameters$name == "p0"] <- "beta"
  m$parameters$se[m$parameters$name == "p0"] <- 0.03
  o <- pex_optimize(m, "dose", 0, 5, psa = 100, seed = 1)
  expect_equal(o$n_samples, 100L)
  expect_true(o$best > 0 && o$best < 5)
  f <- pex_optimize(m, "dose", 0, 5)$frontier
  expect_true(all(diff(f$cost) >= 0) && all(diff(f$qaly) > 0))
  pdf(NULL)
  on.exit(grDevices::dev.off())
  expect_silent(plot(o, type = "tradeoff"))
})

test_that("pex_optimize keeps only values whose outputs meet the limits (item 213)", {
  m <- pex_example("hiv")
  free <- pex_optimize(m, "c_lami", lower = 0, upper = 5000, objective = "nmb")
  lim <- pex_optimize(m, "c_lami", lower = 0, upper = 5000, objective = "nmb",
                      limits = list(inc_cost = c(-Inf, 5000)))
  expect_true(all(lim$grid$feasible <= free$grid$feasible))
  expect_error(pex_optimize(m, "c_lami", 0, 5000, limits = list(qaly = c(100, Inf))),
               "within the limits")
  expect_error(pex_optimize(m, "c_lami", 0, 5000, limits = list(speed = c(0, 1))), "names")
})
