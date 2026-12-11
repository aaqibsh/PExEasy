# Tests for R/pex_expr_f.R

test_that("rate and probability helpers compute the textbook formulas", {
  expect_equal(rate_to_prob(0.1), 1 - exp(-0.1))
  expect_equal(rate_to_prob(0.1, time = 0.5), 1 - exp(-0.05))
  expect_equal(prob_to_rate(rate_to_prob(c(0.01, 0.5, 2))), c(0.01, 0.5, 2))
  expect_equal(prob_to_rate(1), Inf)
  expect_equal(rescale_prob(0.2, from = 1, to = 1 / 12), 1 - 0.8^(1 / 12))
  expect_equal(rescale_prob(rescale_prob(0.3, 1, 0.25), 0.25, 1), 0.3)
  expect_equal(odds_to_prob(prob_to_odds(c(0, 0.1, 0.5, 0.9))),
               c(0, 0.1, 0.5, 0.9))
  expect_equal(odds_to_prob(Inf), 1)
  expect_equal(apply_hr(0.2, 0.5), 1 - 0.8^0.5)
  expect_equal(apply_rr(0.2, 0.5), 0.1)
  expect_equal(apply_or(0.5, 3), 0.75)
  expect_equal(apply_or(c(0, 1), 2), c(0, 1))
})

test_that("rate and probability helpers reject invalid inputs", {
  expect_error(rate_to_prob(-0.1), "rate")
  expect_error(rate_to_prob(0.1, time = -1), "time")
  expect_error(prob_to_rate(1.2), "prob")
  expect_error(rescale_prob(-0.1), "prob")
  expect_error(rescale_prob(0.1, from = 0), "from")
  expect_error(prob_to_odds(1), "prob")
  expect_error(odds_to_prob(-1), "odds")
  expect_error(apply_hr(0.2, -1), "hr")
  expect_error(apply_rr(0.2, -1), "rr")
  expect_error(apply_or(0.2, -1), "or")
  expect_error(rate_to_prob(NA_real_), "rate")
})

test_that("survival helpers give 1 - S(t + h) / S(t) of stats and flexsurv", {
  t <- c(0, 0.5, 1, 7.25, 30, 60)
  for (h in c(1, 1 / 12)) {
    tp_ref <- function(S) 1 - S(t + h) / S(t)
    expect_equal(tp_exponential(t, h, 0.15),
                 tp_ref(function(x) stats::pexp(x, 0.15, lower.tail = FALSE)), tolerance = 1e-12)
    expect_equal(tp_weibull(t, h, 1.4, 12),
                 tp_ref(function(x) stats::pweibull(x, 1.4, 12, lower.tail = FALSE)),
                 tolerance = 1e-12)
    expect_equal(tp_weibull_ph(t, h, 1.3, 0.03),
                 tp_ref(function(x) flexsurv::pweibullPH(x, 1.3, 0.03, lower.tail = FALSE)),
                 tolerance = 1e-12)
    expect_equal(tp_gompertz(t, h, 0.08, 0.02),
                 tp_ref(function(x) flexsurv::pgompertz(x, 0.08, 0.02, lower.tail = FALSE)),
                 tolerance = 1e-12)
    expect_equal(tp_gompertz(t, h, -0.1, 0.2),
                 tp_ref(function(x) flexsurv::pgompertz(x, -0.1, 0.2, lower.tail = FALSE)),
                 tolerance = 1e-12)
    expect_equal(tp_loglogistic(t, h, 1.8, 9),
                 tp_ref(function(x) flexsurv::pllogis(x, 1.8, 9, lower.tail = FALSE)),
                 tolerance = 1e-12)
    expect_equal(tp_lognormal(t, h, 2, 0.9),
                 tp_ref(function(x) stats::plnorm(x, 2, 0.9, lower.tail = FALSE)),
                 tolerance = 1e-12)
    expect_equal(tp_gamma(t, h, 2.2, 0.25),
                 tp_ref(function(x) stats::pgamma(x, 2.2, 0.25, lower.tail = FALSE)),
                 tolerance = 1e-12)
    for (Q in c(0.6, -0.4)) {
      expect_equal(tp_gengamma(t, h, 2.2, 0.7, Q),
                   tp_ref(function(x) flexsurv::pgengamma(x, 2.2, 0.7, Q, lower.tail = FALSE)),
                   tolerance = 1e-12, info = paste("Q =", Q))
    }
  }
  shape <- c(0.8, 1, 1.5)
  scale <- c(5, 10, 20)
  expect_equal(tp_weibull(2, 1, shape, scale),
               vapply(1:3, function(i) tp_weibull(2, 1, shape[i], scale[i]), 0))
  expect_equal(tp_gengamma(1, 1, 2, 0.7, c(-0.5, 0, 0.5)),
               c(tp_gengamma(1, 1, 2, 0.7, -0.5), tp_lognormal(1, 1, 2, 0.7),
                 tp_gengamma(1, 1, 2, 0.7, 0.5)))
})

test_that("survival functions give S(t) of stats and flexsurv and match the tp_ helpers", {
  t <- c(0, 0.5, 1, 7.25, 30, 60)
  expect_equal(surv_exponential(t, 0.15), stats::pexp(t, 0.15, lower.tail = FALSE))
  expect_equal(surv_weibull(t, 1.4, 12), stats::pweibull(t, 1.4, 12, lower.tail = FALSE))
  expect_equal(surv_weibull_ph(t, 1.3, 0.03),
               flexsurv::pweibullPH(t, 1.3, 0.03, lower.tail = FALSE))
  for (shape in c(0.08, -0.1)) {
    expect_equal(surv_gompertz(t, shape, 0.02),
                 flexsurv::pgompertz(t, shape, 0.02, lower.tail = FALSE))
  }
  expect_equal(surv_gompertz(t, 0, 0.1), surv_exponential(t, 0.1))
  expect_equal(surv_loglogistic(t, 1.8, 9), flexsurv::pllogis(t, 1.8, 9, lower.tail = FALSE))
  expect_equal(surv_lognormal(t, 2, 0.9), stats::plnorm(t, 2, 0.9, lower.tail = FALSE))
  expect_equal(surv_gamma(t, 2.2, 0.25), stats::pgamma(t, 2.2, 0.25, lower.tail = FALSE))
  for (Q in c(0.6, -0.4)) {
    expect_equal(surv_gengamma(t, 2.2, 0.7, Q),
                 flexsurv::pgengamma(t, 2.2, 0.7, Q, lower.tail = FALSE), info = paste("Q =", Q))
  }
  expect_equal(surv_gengamma(t, 2.2, 0.7, 0), surv_lognormal(t, 2.2, 0.7))
  h <- 0.25
  grid <- seq(0, 10, by = h)
  expect_equal(surv_gompertz(grid, 0.08, 0.02),
               c(1, cumprod(1 - tp_gompertz(utils::head(grid, -1), h, 0.08, 0.02))))
  expect_equal(surv_gengamma(grid, 1, 0.8, -0.3),
               c(1, cumprod(1 - tp_gengamma(utils::head(grid, -1), h, 1, 0.8, -0.3))))
  expect_equal(surv_weibull(2, c(0.8, 1.5), c(5, 20)),
               c(surv_weibull(2, 0.8, 5), surv_weibull(2, 1.5, 20)))
  expect_error(surv_weibull(-1, 1.2, 10), "'time'")
  expect_error(surv_lognormal(1, 1, 0), "'sdlog'")
  expect_true("surv_weibull" %in% .pex_reserved_names())
})

test_that("survival helpers handle their limits and far tails", {
  t <- c(0, 2, 10, 40)
  expect_equal(tp_gompertz(t, 1, shape = 0, rate = 0.1), tp_exponential(t, 1, 0.1))
  expect_equal(tp_gengamma(t, 1, mu = 2, sigma = 0.8, Q = 0), tp_lognormal(t, 1, 2, 0.8))
  expect_equal(tp_exponential(c(0, 5), 1, 0), c(0, 0))
  # A negative Gompertz shape levels off: the risk falls towards 0.
  late <- tp_gompertz(c(50, 100, 200), 1, shape = -0.2, rate = 0.1)
  expect_true(all(diff(late) < 0) && late[3] < 1e-15)
  # Where the survival itself underflows, the probability is still computed.
  tails <- c(tp_lognormal(5000, 1, meanlog = 0, sdlog = 0.2),
             tp_gompertz(150, 1, shape = 0.1, rate = 0.05),
             tp_weibull(500, 1, shape = 3, scale = 2),
             tp_gamma(800, 1, shape = 2, rate = 1),
             tp_loglogistic(1e6, 1, shape = 2, scale = 1),
             tp_gengamma(300, 1, mu = 0, sigma = 0.3, Q = 0.5))
  expect_true(all(is.finite(tails) & tails >= 0 & tails <= 1))
  expect_equal(tp_gamma(800, 1, shape = 1, rate = 1), 1 - exp(-1))
})

test_that("survival helpers reject invalid inputs", {
  expect_error(tp_weibull(-1, 1, 1.2, 10), "'time'")
  expect_error(tp_weibull(Inf, 1, 1.2, 10), "'time'")
  expect_error(tp_weibull(1, 0, 1.2, 10), "'cycle_length'")
  expect_error(tp_weibull(1, 1, 0, 10), "'shape'")
  expect_error(tp_weibull(1, 1, 1.2, -10), "'scale'")
  expect_error(tp_weibull_ph(1, 1, 1.2, 0), "'scale'")
  expect_error(tp_exponential(1, 1, -0.1), "'rate'")
  expect_error(tp_gompertz(1, 1, NA_real_, 0.1), "'shape'")
  expect_error(tp_gompertz(1, 1, 0.1, 0), "'rate'")
  expect_error(tp_loglogistic(1, 1, 2, 0), "'scale'")
  expect_error(tp_lognormal(1, 1, Inf, 1), "'meanlog'")
  expect_error(tp_lognormal(1, 1, 1, 0), "'sdlog'")
  expect_error(tp_gamma(1, 1, 2, 0), "'rate'")
  expect_error(tp_gengamma(1, 1, 1, 0, 0.5), "'sigma'")
  expect_error(tp_gengamma(1, 1, 1, 0.5, Inf), "'Q'")
})

test_that("survival helpers work in formulas over runs and cycles", {
  env <- new.env(parent = .pex_sandbox())
  env$shape <- c(1.1, 1.3, 1.5)
  env$time <- rep(0:1, each = 3)
  env$cycle_length <- 1
  got <- .pex_eval(.pex_parse("tp_weibull(time, cycle_length, shape, 12)", "t"), env, 6L,
                   "t", n_runs = 3L)
  expect_equal(got, tp_weibull(rep(0:1, each = 3), 1, rep(c(1.1, 1.3, 1.5), 2), 12))
  syms <- c("time_in_state", "cycle_length", "log_rate", "hr")
  f <- "apply_hr(tp_gompertz(time_in_state, cycle_length, shape = 0.1, rate = exp(log_rate)), hr)"
  expect_silent(.pex_check_ast(.pex_parse(f, "t"), syms, character(), "t"))
  expect_true("tp_lognormal" %in% .pex_reserved_names())
})

test_that("formula checker accepts safe formulas", {
  syms <- c("p", "hr", "cycle", "lt")
  ok <- c("1 - exp(-p * hr)", "ifelse(cycle <= 2, p * hr, p)", "min(p, 0.5)",
          "max(p, hr, 0)", "-p + (hr / 2)^2", "rate_to_prob(p, time = 0.5)",
          "lookup(lt, 40 + cycle)", "p >= 0.1 & !(hr > 1) | cycle == 1",
          "pmin(p, 1)", "round(p, 2) + floor(hr) + sqrt(abs(-hr))",
          "TRUE", "3", "1e-3 * p", "apply_hr(p, hr) + log(1 + p)")
  for (f in ok) {
    expect_silent(.pex_check_ast(.pex_parse(f, "test"), syms, "lt", "test"))
  }
})

test_that("formula checker rejects unsafe and scalar-only code", {
  syms <- c("p", "hr", "cycle", "lt")
  bad <- c('system("ls")', "base::exp(1)", "p <- 1", "p = 1", "function(x) x",
           "p$a", "p[1]", "p[[1]]", '"a"', "if (p > 0) 1 else 0", "p && hr",
           "p || hr", "sum(p)", "c(p, hr)", "q + 1", "NA", "NULL", "Inf",
           "1e999", 'get("p")', "eval(p)", "(function() 1)()", "{p}", "T",
           "lookup(p, 1)", "lookup(lt)", "lt * 2", "exp", "Sys.time()",
           "p %in% hr", "`+`(p, 1)()")
  for (f in bad) {
    expect_error(.pex_check_ast(.pex_parse(f, "where"), syms, "lt", "where"),
                 "where", info = f)
  }
})

test_that("parser requires exactly one formula and reports where", {
  expect_error(.pex_parse("p; hr", "Transitions"), "Transitions")
  expect_error(.pex_parse("", "Calc x"), "Calc x")
  expect_error(.pex_parse("p +", "Calc y"), "Calc y")
})

test_that("sandbox cannot reach functions outside the whitelist", {
  env <- new.env(parent = .pex_sandbox())
  expect_error(eval(quote(system("echo hi")), env), "could not find function")
  expect_error(eval(quote(library(stats)), env), "could not find function")
})

test_that("sandbox ifelse and min/max are vectorized over runs", {
  env <- new.env(parent = .pex_sandbox())
  env$p <- c(0.1, 0.2, 0.3)
  env$cycle <- 1
  ev <- function(f) .pex_eval(.pex_parse(f, "t"), env, 3L, "t")
  expect_equal(ev("ifelse(cycle <= 2, p * 2, p)"), c(0.2, 0.4, 0.6))
  expect_equal(ev("ifelse(p > 0.15, 1, 0)"), c(0, 1, 1))
  expect_equal(ev("min(p, 0.15)"), c(0.1, 0.15, 0.15))
  expect_equal(ev("max(p, 0.15)"), c(0.15, 0.2, 0.3))
  expect_equal(ev("0.5"), c(0.5, 0.5, 0.5))
  expect_equal(ev("cycle <= 2"), c(1, 1, 1))
})

test_that(".pex_eval rejects non-finite and wrongly sized results", {
  env <- new.env(parent = .pex_sandbox())
  env$p <- c(0.1, 0, 0.3)
  expect_error(.pex_eval(.pex_parse("1 / p", "t"), env, 3L, "Cell X"),
               "Cell X.*run 2")
  expect_error(.pex_eval(.pex_parse("log(0.25 - p)", "t"), env, 3L, "Cell Y",
                         run_labels = c("a", "b", "PSA sample 3")),
               "Cell Y.*PSA sample 3")
  env$q <- c(1, 2)
  expect_error(.pex_eval(.pex_parse("q", "t"), env, 3L, "Cell Z"), "length")
})

test_that("lookup uses the largest key at or below the value", {
  tbl <- .pex_table(x = c(35, 45, 55), y = c(0.001, 0.002, 0.004))
  expect_equal(.pex_lookup(tbl, c(35, 44.9, 45, 60, 100)),
               c(0.001, 0.001, 0.002, 0.004, 0.004))
  expect_error(.pex_lookup(tbl, 30), "below")
  expect_error(.pex_table(x = c(2, 1), y = c(1, 2)), "increasing")
  expect_error(.pex_table(x = c(1, 2), y = c(1, NA)), "finite")
})

test_that("renaming symbols changes whole names and keeps the layout", {
  f <- c("p_HS * (1 - p_HS)", "p_HS_new + p_HS", "ifelse(x > 1,  p_HS ,0)",
         "rescale_prob(p, to = to)", "lookup(tab, age)", "a + b",
         "ifelse(x > 1, 'p_HS', 0)", "p_HS +", "", NA)
  map <- c(p_HS = "p_sick", to = "t_end", tab = "life_table", a = "b", b = "a")
  expect_equal(.pex_rename_symbols(f, map),
               c("p_sick * (1 - p_sick)", "p_HS_new + p_sick",
                 "ifelse(x > 1,  p_sick ,0)", "rescale_prob(p, to = t_end)",
                 "lookup(life_table, age)", "b + a",
                 "ifelse(x > 1, 'p_HS', 0)", "p_HS +", "", NA))
  expect_equal(.pex_rename_symbols("x +\n  p_HS", map), "x +\n  p_sick")
  expect_equal(.pex_rename_symbols(character(0), map), character(0))
})
