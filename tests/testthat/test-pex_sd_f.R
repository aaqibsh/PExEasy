test_that("a stock that empties at a constant rate matches its closed form", {
  m <- pex_sd_model(stocks = data.frame(name = "S", initial = "1000"),
                    flows = data.frame(name = "out", from = "S", to = "", rate = "k * S"),
                    parameters = data.frame(name = "k", value = 0.3),
                    outcomes = data.frame(name = "c", kind = "cost", rate = "S"),
                    horizon = 10, discount = 0.035)
  r <- pex_sd_run(m)
  expect_equal(r$summary$c, 1000 * (1 - exp(-3.35)) / 0.335, tolerance = 1e-7)
  s <- r$trajectory[r$trajectory$name == "S", ]
  # Runge-Kutta's error at the default step is about 5e-8 here.
  expect_equal(s$value[nrow(s)], 1000 * exp(-3), tolerance = 1e-6)
})

test_that("delays and smoothing of a step match their exact forms", {
  m <- pex_sd_model(stocks = data.frame(name = c("A", "B", "C"), initial = "0"),
                    flows = data.frame(name = c("fa", "fb", "fc"), from = "", to = c("A", "B", "C"),
                                       rate = c("smooth(step(1, 1), 2)", "delay3(step(1, 1), 2)",
                                                "delay1(step(100, 1), 2)")),
                    horizon = 6, dt = 1 / 32)
  tr <- pex_sd_run(m)$trajectory
  at <- function(nm, t) tr$value[tr$name == nm & abs(tr$time - t) < 1e-9]
  for (t in c(2, 3, 5)) {
    u <- t - 1
    k <- 1.5 * u
    expect_equal(at("fa", t), 1 - exp(-u / 2), tolerance = 1e-6)
    expect_equal(at("fb", t), 1 - exp(-k) * (1 + k + k^2 / 2), tolerance = 1e-6)
    expect_equal(at("fc", t), 100 * (1 - exp(-u / 2)), tolerance = 1e-6)
  }
})

test_that("a stratified model equals its strata run apart", {
  strat <- pex_sd_model(
    dimensions = data.frame(name = "sex", levels = "f, m"),
    stocks = data.frame(name = c("S", "D"), initial = c("pop", "0"), dims = "sex"),
    flows = data.frame(name = "die", from = "S", to = "D", rate = "S * mu", dims = "sex"),
    parameters = data.frame(name = c("pop", "pop", "mu", "mu"), value = c(500, 480, 0.1, 0.2),
                            at = c("sex = f", "sex = m", "sex = f", "sex = m")),
    outcomes = data.frame(name = "ly", kind = "effect", rate = "total(S)"), horizon = 10)
  one <- function(pop, mu) {
    pex_sd_run(pex_sd_model(
      stocks = data.frame(name = c("S", "D"), initial = c(pop, "0")),
      flows = data.frame(name = "die", from = "S", to = "D", rate = paste("S *", mu)),
      outcomes = data.frame(name = "ly", kind = "effect", rate = "S"), horizon = 10))$summary$ly
  }
  expect_equal(pex_sd_run(strat)$summary$ly, one(500, 0.1) + one(480, 0.2))
})

test_that("system dynamics models refuse loops without stocks, wrong dimensions and code", {
  expect_error(pex_sd_model(stocks = data.frame(name = "S", initial = "1"),
                            variables = data.frame(name = c("a", "b"),
                                                   formula = c("b + 1", "a * 2"))),
               "a feedback loop needs a stock")
  expect_error(pex_sd_model(dimensions = data.frame(name = "sex", levels = "f, m"),
                            stocks = data.frame(name = "S", initial = "1", dims = "sex"),
                            variables = data.frame(name = "v", formula = "S * 2")),
               "use total\\(S\\)")
  expect_error(pex_sd_model(stocks = data.frame(name = "S", initial = "system('ls')")),
               "not allowed")
  expect_error(pex_sd_model(stocks = data.frame(name = "S", initial = "1"),
                            flows = data.frame(name = "f", from = "T", to = "", rate = "1")),
               "not a stock")
})

test_that("the examples compare strategies and their PSA leaves the session's seed alone", {
  r <- pex_sd_run(pex_sd_example("waiting_list"))
  expect_equal(nrow(r$summary), 2L)
  expect_true(all(c("cost", "effect", "nmb") %in% names(r$summary)))
  expect_equal(nrow(pex_sd_run(pex_sd_example("chronic"))$summary), 2L)
  set.seed(3)
  before <- .Random.seed
  p <- pex_sd_psa(pex_sd_example("waiting_list"), n_samples = 4)
  expect_identical(.Random.seed, before)
  expect_s3_class(p, "pex_psa")
  expect_equal(dim(p$cost), c(4L, 2L))
  expect_equal(pex_sd_psa(pex_sd_example("waiting_list"), n_samples = 4)$cost, p$cost)
})

test_that("lookups are read in formulas and outcomes are summed over dimensions", {
  m <- pex_sd_model(stocks = data.frame(name = "S", initial = "0"),
                    flows = data.frame(name = "f", from = "", to = "S",
                                       rate = "lookup_linear(cap, time)"),
                    tables = data.frame(name = "cap", x = c(0, 10), y = c(0, 100)),
                    horizon = 10, dt = 0.25)
  tr <- pex_sd_run(m)$trajectory
  expect_equal(tr$value[tr$name == "S"][sum(tr$name == "S")], 500)
  m2 <- pex_sd_model(dimensions = data.frame(name = "sex", levels = "f, m"),
                     stocks = data.frame(name = "S", initial = "pop", dims = "sex"),
                     flows = data.frame(name = "d", from = "S", to = "", rate = "S * 0.1",
                                        dims = "sex"),
                     parameters = data.frame(name = "pop", value = c(500, 480),
                                             at = c("sex = f", "sex = m")),
                     outcomes = data.frame(name = c("a", "b"), kind = "effect",
                                           rate = c("S", "total(S)")), horizon = 5)
  s <- pex_sd_run(m2)$summary
  expect_equal(s$a, s$b)
})

test_that("an outcome cannot take a column of the summary", {
  oc <- function(name, kind) data.frame(name = name, kind = kind, rate = "S")
  sd <- function(outcomes) {
    pex_sd_model(stocks = data.frame(name = "S", initial = "1"),
                 flows = data.frame(name = "out", from = "S", to = "", rate = "0.1 * S"),
                 outcomes = outcomes, horizon = 2)
  }
  expect_error(sd(oc(c("cost", "drug"), "cost")), "must be the only cost outcome")
  expect_error(sd(oc("effect", "cost")), "must be the only effect outcome")
  expect_error(sd(oc("icer", "effect")), "takes the name of a column")
  expect_error(sd(oc("ly_undisc", "effect")), "takes the name of a column")
  expect_s3_class(sd(oc(c("cost", "ly"), c("cost", "effect"))), "pex_sd_model")
})
