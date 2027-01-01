# Tests for R/pex_engine_f.R

closed_form <- function(p, n, h, r_c, r_e, timing, correction, cost, u) {
  a <- (1 - p)^(0:n)
  occ <- switch(correction, start = a[1:n], end = a[2:(n + 1)],
                trapezoid = (a[1:n] + a[2:(n + 1)]) / 2)
  k <- if (timing == "start") 0:(n - 1) else 1:n
  dc <- (1 + r_c)^(-k * h)
  de <- (1 + r_e)^(-k * h)
  list(cost = sum(occ * cost * dc), qaly = sum(occ * u * h * de),
       ly = sum(occ * h * de), cost_undisc = sum(occ * cost),
       ly_undisc = sum(occ * h))
}

test_that("two-state model matches closed form for all settings", {
  for (corr in c("start", "end", "trapezoid")) {
    for (timing in c("start", "end")) {
      for (h in c(1, 0.5)) {
        n <- 10 / h
        m <- pex_test_two_state(cycle_length = h, n_cycles = n,
                                discount_costs = 0.05, discount_effects = 0.02,
                                correction = corr, discount_timing = timing)
        res <- pex_run(m)
        cf <- closed_form(0.1, n, h, 0.05, 0.02, timing, corr, 100, 0.8)
        info <- paste(corr, timing, h)
        expect_equal(res$summary$cost, cf$cost, info = info)
        expect_equal(res$summary$qaly, cf$qaly, info = info)
        expect_equal(res$summary$ly, cf$ly, info = info)
        expect_equal(res$summary$cost_undisc, cf$cost_undisc, info = info)
        expect_equal(res$summary$ly_undisc, cf$ly_undisc, info = info)
      }
    }
  }
})

test_that("cycles are discounted from their middle, or by whole years", {
  run <- function(...) {
    pex_run(pex_test_two_state(cycle_length = 1 / 12, n_cycles = 36, discount_costs = 0.05,
                               discount_effects = 0.02, ...))$cycles$Base
  }
  t <- 0:35
  mid <- run(discount_timing = "middle")
  expect_equal(mid$df_cost, 1.05^(-(t + 0.5) / 12))
  expect_equal(mid$df_effect, 1.02^(-(t + 0.5) / 12))
  for (timing in c("start", "middle", "end")) {
    at <- c(start = 0, middle = 0.5, end = 1)[[timing]]
    got <- run(discount_timing = timing, discount_steps = "year")
    expect_equal(got$df_cost, 1.05^(-(t %/% 12 + at)), info = timing)
  }
  yearly <- pex_test_two_state(n_cycles = 10, discount_timing = "middle", discount_steps = "year")
  expect_equal(pex_run(yearly)$summary,
               pex_run(pex_test_two_state(n_cycles = 10, discount_timing = "middle"))$summary)
})

test_that("trace and per-cycle outputs are returned for the base case", {
  res <- pex_run(pex_test_two_state(n_cycles = 5))
  tr <- res$trace$Base
  expect_equal(dim(tr), c(6, 2))
  expect_equal(unname(tr[, "Alive"]), 0.9^(0:5))
  expect_equal(rowSums(tr), rep(1, 6))
  cyc <- res$cycles$Base
  expect_equal(cyc$cycle, 1:5)
  expect_equal(cyc$time, 0:4)
  expect_equal(sum(cyc$cost_disc), res$summary$cost)
  expect_equal(sum(cyc$qaly), res$summary$qaly_undisc)
})

test_that("entry values apply to inflows only", {
  entry <- data.frame(strategy = NA, state = "Dead", value = c("cost", "qaly"),
                      expression = c("1000", "-0.1"))
  res <- pex_run(pex_test_two_state(entry = entry, n_cycles = 10,
                                    discount_costs = 0, discount_effects = 0,
                                    correction = "start"))
  deaths <- 1 - 0.9^10
  expect_equal(res$summary$cost_undisc,
               100 * sum(0.9^(0:9)) + 1000 * deaths)
  expect_equal(res$summary$qaly_undisc, 0.8 * sum(0.9^(0:9)) - 0.1 * deaths)
  res_d <- pex_run(pex_test_two_state(entry = entry, n_cycles = 10,
                                      discount_costs = 0.05,
                                      correction = "start"))
  expect_equal(res_d$summary$cost,
               sum((100 * 0.9^(0:9) + 1000 * 0.1 * 0.9^(0:9)) * 1.05^-(0:9)))
})

test_that("time-dependent transitions use the current cycle", {
  res <- pex_run(pex_test_two_state(p = "min(0.05 * cycle, 1)", n_cycles = 10,
                                    discount_costs = 0, discount_effects = 0,
                                    correction = "start"))
  a <- cumprod(c(1, 1 - 0.05 * (1:10)))
  expect_equal(unname(res$trace$Base[, "Alive"]), a)
  expect_equal(res$summary$ly, sum(a[1:10]))
  res_t <- pex_run(pex_test_two_state(p = "0.1 + time / 100", cycle_length = 0.5,
                                      n_cycles = 4, correction = "start"))
  expect_equal(unname(res_t$trace$Base[, "Alive"]),
               cumprod(c(1, 1 - (0.1 + c(0, 0.5, 1, 1.5) / 100))))
})

test_that("time in a state follows the tutorial's tunnel states", {
  m <- pex_example("sick_sicker_time")
  v <- .pex_base_values(m)
  r2p <- function(r) 1 - exp(-r)
  p_HD <- r2p(v[["r_HD"]])
  p_S1D <- r2p(v[["r_HD"]] * v[["hr_S1"]])
  p_S2D <- r2p(v[["r_HD"]] * v[["hr_S2"]])
  p_HS1 <- r2p(v[["r_HS1"]])
  p_S1H <- r2p(v[["r_S1H"]])
  P <- matrix(c((1 - p_HD) * (1 - p_HS1), (1 - p_HD) * p_HS1, 0, p_HD,
                0, 0, 0, 0,
                0, 0, 1 - p_S2D, p_S2D,
                0, 0, 0, 1), 4, byrow = TRUE)
  progression <- function(k, hr) {
    r2p(hr * ((v[["r_S1S2_scale"]] * k)^v[["r_S1S2_shape"]] -
                (v[["r_S1S2_scale"]] * (k - 1))^v[["r_S1S2_shape"]]))
  }
  for (L in c(75, 10)) {
    m$states$max_cycle_in_state <- c(NA, if (L < 75) L else NA, NA, NA)
    for (corr in c("start", "end", "trapezoid")) {
      for (timing in c("start", "end")) {
        m$settings$correction <- corr
        m$settings$discount_timing <- timing
        res <- pex_run(m)
        for (s in c("SoC", "AB")) {
          treated <- s == "AB"
          hr <- if (treated) v[["hr_S1S2_trtB"]] else 1
          ref <- pex_tunnel_reference(c(1, 0, 0, 0), 2, L, 75, function(t) P,
                                      function(t, k) {
            p <- progression(k, hr)
            c((1 - p_S1D) * p_S1H, (1 - p_S1D) * (1 - p_S1H - p), (1 - p_S1D) * p, p_S1D)
          })
          trt <- if (treated) v[["c_trtA"]] + v[["c_trtB"]] else 0
          u_S1 <- if (treated) v[["u_trtA"]] else v[["u_S1"]]
          tot <- pex_tunnel_totals(
            ref, cost = c(v[["c_H"]], rep(v[["c_S1"]] + trt, L), v[["c_S2"]] + trt, 0),
            utility = c(v[["u_H"]], rep(u_S1, L), v[["u_S2"]], 0),
            entry_cost = c(0, v[["ic_HS1"]], 0, v[["ic_D"]]),
            entry_qaly = c(0, -v[["du_HS1"]], 0, 0), dead = c(FALSE, FALSE, FALSE, TRUE),
            h = 1, rate = 0.03, correction = corr, timing = timing)
          info <- paste(L, corr, timing, s)
          got <- res$summary[res$summary$strategy == s, ]
          expect_equal(got$cost, tot$cost, info = info)
          expect_equal(got$qaly, tot$qaly, info = info)
          expect_equal(got$ly, tot$ly, info = info)
          expect_equal(got$cost_undisc, tot$cost_undisc, info = info)
          expect_equal(got$qaly_undisc, tot$qaly_undisc, info = info)
          expect_equal(unname(res$trace[[s]]), tot$trace, info = info)
        }
      }
    }
  }
})

test_that("time in a state restarts on re-entry and combines with the cycle", {
  m <- pex_model(
    name = "Tunnel",
    settings = pex_settings(n_cycles = 8, discount_costs = 0.04, discount_effects = 0.04,
                            correction = "trapezoid", discount_timing = "start"),
    states = data.frame(name = c("A", "B", "D"), initial = c(0.6, 0.4, 0),
                        dead = c(FALSE, FALSE, TRUE), max_cycle_in_state = c(NA, 5, NA)),
    strategies = "S",
    transitions = data.frame(
      strategy = NA, from = c("A", "A", "A", "B", "B", "B", "D"),
      to = c("A", "B", "D", "A", "B", "D", "D"),
      expression = c("C", "0.2", "0.01 * cycle", "0.1 * cycle_in_state", "C",
                     "0.02 * cycle + 0.03 * cycle_in_state", "1")),
    state_values = data.frame(
      strategy = NA, state = c("A", "B", "A", "B"),
      value = c("utility", "utility", "cost", "cost"),
      expression = c("0.9", "0.7 - 0.02 * time_in_state", "100",
                     "ifelse(cycle_in_state == 1, 1000, 100)")),
    entry_values = data.frame(strategy = NA, state = "B", value = "cost", expression = "50"))
  res <- pex_run(m)
  ref <- pex_tunnel_reference(
    c(0.6, 0.4, 0), 2, 5, 8,
    function(t) matrix(c(0.8 - 0.01 * t, 0.2, 0.01 * t, 0, 0, 0, 0, 0, 1), 3, byrow = TRUE),
    function(t, k) c(0.1 * k, 1 - 0.1 * k - 0.02 * t - 0.03 * k, 0.02 * t + 0.03 * k))
  k <- 1:5
  tot <- pex_tunnel_totals(ref, cost = c(100, ifelse(k == 1, 1000, 100), 0),
                           utility = c(0.9, 0.7 - 0.02 * (k - 1), 0),
                           entry_cost = c(0, 50, 0), entry_qaly = c(0, 0, 0),
                           dead = c(FALSE, FALSE, TRUE), h = 1, rate = 0.04,
                           correction = "trapezoid", timing = "start")
  expect_equal(unname(res$trace$S), tot$trace)
  expect_equal(res$summary$cost, tot$cost)
  expect_equal(res$summary$qaly, tot$qaly)
  expect_equal(res$summary$ly, tot$ly)
})

test_that("tracking time in a state changes nothing when formulas do not use it", {
  entry <- data.frame(strategy = NA, state = "Dead", value = c("cost", "qaly"),
                      expression = c("1000", "-0.1"))
  for (corr in c("start", "end", "trapezoid")) {
    for (timing in c("start", "end")) {
      plain <- pex_run(pex_test_two_state(p = "0.1 + 0.01 * cycle", entry = entry,
                                          n_cycles = 12, correction = corr,
                                          discount_timing = timing))
      tracked <- pex_run(pex_test_two_state(p = "0.1 + 0.01 * cycle + 0 * cycle_in_state",
                                            cost = "100 + 0 * time_in_state", entry = entry,
                                            n_cycles = 12, correction = corr,
                                            discount_timing = timing))
      expect_equal(tracked$summary, plain$summary, tolerance = 1e-12)
      expect_equal(tracked$trace, plain$trace, tolerance = 1e-12)
      expect_equal(tracked$cycles, plain$cycles, tolerance = 1e-12)
    }
  }
})

test_that("three-state model matches a manual matrix calculation", {
  m <- pex_test_three_state()
  res <- pex_run(m)
  r2p <- function(r) 1 - exp(-r)
  P_old <- lapply(1:15, function(t) {
    p_hd <- 0.01 + 0.001 * t
    matrix(c(1 - r2p(0.2) - p_hd, r2p(0.2), p_hd,
             0, 0.9, 0.1,
             0, 0, 1), 3, byrow = TRUE)
  })
  tr <- pex_manual_trace(c(0.9, 0.1, 0), P_old)
  expect_equal(unname(res$trace$Old), tr)
  occ <- (tr[1:15, ] + tr[2:16, ]) / 2
  dc <- 1.03^-(0:14)
  de <- 1.015^-(0:14)
  expect_equal(res$summary$cost[1], sum((occ %*% c(100, 1000, 0)) * dc))
  expect_equal(res$summary$qaly[1], sum((occ %*% c(0.9, 0.6, 0)) * de))
  expect_equal(res$summary$ly[1], sum(rowSums(occ[, 1:2]) * de))
  expect_equal(res$summary$strategy, c("Old", "New"))
  expect_true(res$summary$qaly[2] > res$summary$qaly[1])
})

pex_test_rates <- function(r_hd = "b") {
  pex_model(
    name = "Rates",
    settings = pex_settings(n_cycles = 6, cycle_length = 0.5, transitions = "rates",
                            correction = "start", discount_costs = 0, discount_effects = 0),
    states = data.frame(name = c("Healthy", "Sick", "Dead"), initial = c(1, 0, 0),
                        dead = c(FALSE, FALSE, TRUE)),
    strategies = "Base",
    parameters = data.frame(name = c("a", "b", "c"), value = c(0.3, 0.1, 0.5)),
    transitions = data.frame(strategy = NA,
                             from = c("Healthy", "Healthy", "Healthy", "Sick", "Sick", "Dead"),
                             to = c("Healthy", "Sick", "Dead", "Sick", "Dead", "Dead"),
                             expression = c("C", "a", r_hd, "C", "c", "C")),
    state_values = data.frame(strategy = NA, state = c("Healthy", "Sick"),
                              value = "utility", expression = c("1", "0.5"))
  )
}

# Illness-death probabilities over h years from yearly rates a, b, c.
pex_illness_death <- function(a, b, c, h) {
  hs <- a / (a + b - c) * (exp(-c * h) - exp(-(a + b) * h))
  matrix(c(exp(-(a + b) * h), hs, 1 - exp(-(a + b) * h) - hs,
           0, exp(-c * h), 1 - exp(-c * h),
           0, 0, 1), 3, byrow = TRUE)
}

test_that("the exact time in each state gives continuous time at any cycle length (item 207)", {
  a <- 0.3
  b <- 0.1
  c <- 0.5
  t_h <- (1 - exp(-(a + b) * 3)) / (a + b)
  t_s <- a / (a + b - c) * ((1 - exp(-c * 3)) / c - (1 - exp(-(a + b) * 3)) / (a + b))
  for (h in c(0.5, 1, 3)) {
    m <- pex_test_rates()
    m$settings$cycle_length <- h
    m$settings$n_cycles <- 3 / h
    m$settings$correction <- "exact"
    r <- pex_run(m)
    expect_equal(r$summary$qaly[1], t_h + 0.5 * t_s, tolerance = 1e-9)
    expect_equal(r$summary$ly[1], t_h + t_s, tolerance = 1e-9)
  }
  m$settings$transitions <- "probabilities"
  expect_error(pex_run(m), "integrates the yearly rates")
})

test_that("yearly rates give each cycle's probabilities by the matrix exponential", {
  rates <- rbind(c(0.3, 0.1, 0.5), c(3, 1, 0.2))
  for (h in c(0.5, 5)) {
    Q <- list(cbind(0, rates[, 1], rates[, 2]), cbind(0, 0, rates[, 3]), matrix(0, 2, 3))
    P <- .pex_rates_expm(Q, h)
    for (r in 1:2) {
      expect_equal(t(vapply(P, \(p) p[r, ], numeric(3))),
                   pex_illness_death(rates[r, 1], rates[r, 2], rates[r, 3], h),
                   tolerance = 1e-12)
    }
  }
  res <- pex_run(pex_test_rates())
  P <- pex_illness_death(0.3, 0.1, 0.5, 0.5)
  expect_equal(unname(res$trace$Base), pex_manual_trace(c(1, 0, 0), rep(list(P), 6)),
               tolerance = 1e-12)
  res_t <- pex_run(pex_test_rates("b * (1 + cycle / 10)"))
  P_t <- lapply(1:6, \(t) pex_illness_death(0.3, 0.1 * (1 + t / 10), 0.5, 0.5))
  expect_equal(unname(res_t$trace$Base), pex_manual_trace(c(1, 0, 0), P_t),
               tolerance = 1e-12)
  expect_error(pex_run(pex_test_rates("-b")),
               "transitions from 'Healthy' \\(all cycles\\): the yearly rate to 'Dead' is -0.1")
})

test_that("a strategy with starting shares of its own starts with them", {
  m <- pex_add_initial_shares(pex_test_three_state(), data.frame(
    strategy = "New", state = c("Healthy", "Sick"), expression = c("C", "p_SD * 2.5")))
  res <- pex_run(m)
  r2p <- function(r) 1 - exp(-r)
  P <- function(p_hs) {
    lapply(1:15, function(t) {
      p_hd <- 0.01 + 0.001 * t
      matrix(c(1 - p_hs - p_hd, p_hs, p_hd, 0, 0.9, 0.1, 0, 0, 1), 3, byrow = TRUE)
    })
  }
  expect_equal(unname(res$trace$Old), pex_manual_trace(c(0.9, 0.1, 0), P(r2p(0.2))))
  tr <- pex_manual_trace(c(0.75, 0.25, 0), P(r2p(0.2 * 0.6)))
  expect_equal(unname(res$trace$New), tr)
  occ <- (tr[1:15, ] + tr[2:16, ]) / 2
  expect_equal(res$summary$cost[2], sum((occ %*% c(600, 1500, 0)) * 1.03^-(0:14)))
  expect_equal(res$summary$qaly[2], sum((occ %*% c(0.9, 0.6, 0)) * 1.015^-(0:14)))
  sick <- pex_add_initial_shares(m, data.frame(strategy = "New", state = "Sick", expression = "1"))
  expect_equal(unname(pex_run(sick)$trace$New[1, ]), c(0, 1, 0))
})

test_that("starting shares of a strategy give the results of a model that starts there", {
  m <- pex_example("sick_sicker_time")
  own <- pex_run(pex_add_initial_shares(m, data.frame(
    strategy = "AB", state = c("Healthy", "Sick"), expression = c("C", "0.3"))))
  ref_m <- m
  ref_m$states$initial <- c(0.7, 0.3, 0, 0)
  ref <- pex_run(ref_m)
  plain <- pex_run(m)
  cols <- c("strategy", "cost", "qaly", "ly", "cost_undisc", "qaly_undisc", "ly_undisc")
  ab <- own$summary$strategy == "AB"
  expect_equal(own$summary[ab, cols], ref$summary[ab, cols])
  expect_equal(own$summary[!ab, cols], plain$summary[!ab, cols])
  expect_equal(own$trace$AB, ref$trace$AB)
  expect_equal(own$trace$AB[1, ], c(Healthy = 0.7, Sick = 0.3, Sicker = 0, Dead = 0))
})

test_that("the PSA of a starting share is linear in it, with the same samples", {
  x <- unclass(pex_test_three_state())
  x$parameters <- rbind(x$parameters, data.frame(
    name = "p_start", description = "", value = 0.3, dist = "beta", se = 0.1, min = NA,
    max = NA, dsa_low = 0.1, dsa_high = 0.5, source = "", unit = "", confidential = FALSE))
  shares <- function(sick) {
    pex_add_initial_shares(.pex_as_model(x), data.frame(
      strategy = "New", state = c("Healthy", "Sick"), expression = c("C", sick)))
  }
  psa <- pex_run_psa(shares("p_start"), n_sim = 40, seed = 7)
  healthy <- pex_run_psa(shares("0"), n_sim = 40, seed = 7)
  sick <- pex_run_psa(shares("1"), n_sim = 40, seed = 7)
  expect_identical(healthy$params, psa$params)
  p <- psa$params[, "p_start"]
  expect_gt(sd(p), 0.05)
  for (out in c("cost", "qaly", "ly")) {
    expect_equal(psa[[out]][, "New"], (1 - p) * healthy[[out]][, "New"] + p * sick[[out]][, "New"])
    expect_identical(psa[[out]][, "Old"], healthy[[out]][, "Old"])
  }
})

test_that("values at the start add the starting shares times the values, once and undiscounted", {
  x <- unclass(pex_add_initial_shares(pex_test_three_state(), data.frame(
    strategy = "New", state = c("Healthy", "Sick"), expression = c("C", "0.25"))))
  x$cost_categories <- c("cost", "drug")
  x$settings$discount_timing <- "end"
  base <- .pex_as_model(x)
  m <- pex_add_start_values(base, data.frame(
    strategy = c(NA, NA, "New", NA, "Old"),
    state = c("Healthy", "Sick", "Healthy", "Sick", "Healthy"),
    value = c("cost", "cost", "cost", "qaly", "drug"),
    expression = c("200", "1000", "c_new", "-0.1", "40")))
  res <- pex_run(m)
  ref <- pex_run(base)
  cost0 <- c(0.9 * 200 + 0.1 * 1000, 0.75 * 500 + 0.25 * 1000)
  drug0 <- c(0.9 * 40, 0)
  qaly0 <- c(0.1 * -0.1, 0.25 * -0.1)
  d <- res$summary[-1L] - ref$summary[-1L]
  expect_equal(d$cost, cost0 + drug0)
  expect_equal(d$cost_undisc, cost0 + drug0)
  expect_equal(d$qaly, qaly0)
  expect_equal(d$qaly_undisc, qaly0)
  expect_equal(d$ly, c(0, 0))
  expect_equal(d$ly_undisc, c(0, 0))
  expect_equal(res$trace, ref$trace)
  by_cat <- c(cost0[1], drug0[1], cost0[2], drug0[2])
  expect_equal(res$costs_by_category$cost - ref$costs_by_category$cost, by_cat)
  expect_equal(res$costs_by_category$cost_undisc - ref$costs_by_category$cost_undisc, by_cat)
  for (k in 1:2) {
    dc <- res$cycles[[k]] - ref$cycles[[k]]
    expect_equal(dc$cost, c(cost0[k] + drug0[k], rep(0, 14)))
    expect_equal(dc$cost_disc, c(cost0[k] + drug0[k], rep(0, 14)))
    expect_equal(dc$qaly, c(qaly0[k], rep(0, 14)))
    expect_equal(dc$qaly_disc, c(qaly0[k], rep(0, 14)))
    expect_equal(dc$ly_disc, rep(0, 15))
    expect_equal(dc$df_cost, rep(0, 15))
  }
  bc <- res$cycles_by_category
  rc <- ref$cycles_by_category
  first <- bc$cycle == 1
  expect_equal(bc$cost[first] - rc$cost[first], by_cat)
  expect_equal(bc$cost_disc[first] - rc$cost_disc[first], by_cat)
  expect_equal(bc[!first, ], rc[!first, ])
  bs <- res$by_state[-(1:2)] - ref$by_state[-(1:2)]
  expect_equal(bs$cost, c(0.9 * 240, 0.1 * 1000, 0, 0.75 * 500, 0.25 * 1000, 0))
  expect_equal(bs$cost_undisc, bs$cost)
  expect_equal(bs$qaly, c(0, 0.1 * -0.1, 0, 0, 0.25 * -0.1, 0))
  expect_equal(bs$qaly_undisc, bs$qaly)
  expect_equal(bs$ly, rep(0, 6))
  expect_equal(res$start_values, data.frame(
    strategy = rep(c("Old", "New"), each = 3), value = rep(c("cost", "drug", "qaly"), 2),
    amount = c(cost0[1], drug0[1], qaly0[1], cost0[2], drug0[2], qaly0[2])))
  expect_equal(ref$start_values$amount, rep(0, 6))
})

test_that("with people counted at the start of each cycle, values at the start are those of cycle 1", {
  base <- pex_add_initial_shares(pex_test_three_state(), data.frame(
    strategy = "New", state = c("Healthy", "Sick"), expression = c("C", "0.25")))
  base$settings$correction <- "start"
  base$settings$cycle_length <- 0.5
  base$settings$n_cycles <- 30
  start <- pex_add_start_values(base, data.frame(
    strategy = c(NA, NA, "New"), state = c("Healthy", "Sick", "Sick"),
    value = c("cost", "qaly", "cost"), expression = c("200", "-0.1", "c_new * 3")))
  sv <- base$state_values
  add <- function(strategy, state, value, extra) {
    k <- which(sv$strategy %in% strategy & sv$state == state & sv$value == value)
    sv$expression[k] <<- paste0(sv$expression[k], " + ifelse(cycle == 1, ", extra, ", 0)")
  }
  add(c("Old", "New"), "Healthy", "cost", "200")
  add(c("Old", "New"), "Sick", "utility", "-0.1 / cycle_length")
  add("New", "Sick", "cost", "c_new * 3")
  cycle1 <- base
  cycle1$state_values <- sv
  a <- pex_run(start)
  b <- pex_run(cycle1)
  expect_equal(a$summary, b$summary)
  expect_equal(a$costs_by_category, b$costs_by_category)
  expect_equal(a$by_state, b$by_state)
  expect_equal(a$cycles, b$cycles)
  expect_equal(a$cycles_by_category, b$cycles_by_category)
})

test_that("a partitioned survival model counts values at the start with its shares at time 0", {
  m <- pex_test_psm()
  pf <- m$curves$state == "PF"
  m$curves$expression[pf] <- paste("0.8 *", m$curves$expression[pf])
  ref <- pex_run(m)
  res <- pex_run(pex_add_start_values(m, data.frame(
    state = c("PF", "PD", "PD"), value = c("cost", "cost", "qaly"),
    expression = c("1000", "3000", "-0.2"))))
  expect_equal(unname(res$trace$A[1, ]), c(0.8, 0.2, 0))
  expect_equal(res$summary$cost - ref$summary$cost, c(1400, 1400))
  expect_equal(res$summary$qaly - ref$summary$qaly, c(-0.04, -0.04))
  expect_equal(res$by_state$cost - ref$by_state$cost, rep(c(800, 600, 0), 2))
})

test_that("values at the start of a state that tracks the time in it count its starting share", {
  m <- pex_add_initial_shares(pex_example("sick_sicker_time"), data.frame(
    strategy = "AB", state = c("Healthy", "Sick"), expression = c("C", "0.3")))
  res <- pex_run(pex_add_start_values(m, data.frame(
    strategy = "AB", state = "Sick", value = m$cost_categories$name[1], expression = "5000")))
  ref <- pex_run(m)
  ab <- res$summary$strategy == "AB"
  expect_equal(res$summary$cost[ab] - ref$summary$cost[ab], 0.3 * 5000)
  expect_equal(res$summary$cost[!ab], ref$summary$cost[!ab])
  expect_equal(res$summary$qaly, ref$summary$qaly)
})

test_that("the PSA of a value at the start adds each sample's value, with the same samples", {
  x <- unclass(pex_test_three_state())
  x$parameters <- rbind(x$parameters, data.frame(
    name = "c_op", description = "", value = 2000, dist = "gamma", se = 500, min = NA,
    max = NA, dsa_low = 1000, dsa_high = 3000, source = "", unit = "", confidential = FALSE))
  m <- .pex_as_model(x)
  op <- pex_add_start_values(m, data.frame(strategy = "New", state = "Healthy", value = "cost",
                                           expression = "c_op"))
  psa <- pex_run_psa(op, n_sim = 30, seed = 11)
  ref <- pex_run_psa(m, n_sim = 30, seed = 11)
  expect_identical(ref$params, psa$params)
  expect_gt(sd(psa$params[, "c_op"]), 100)
  expect_equal(psa$cost[, "New"] - ref$cost[, "New"], 0.9 * unname(psa$params[, "c_op"]))
  expect_identical(psa$cost[, "Old"], ref$cost[, "Old"])
  expect_identical(psa$qaly, ref$qaly)
  dsa <- pex_run_dsa(op)$runs
  low <- dsa[dsa$parameter == "c_op" & dsa$bound == "low", ]
  high <- dsa[dsa$parameter == "c_op" & dsa$bound == "high", ]
  expect_equal(high$cost[high$strategy == "New"] - low$cost[low$strategy == "New"],
               0.9 * 2000)
})

test_that("costs by category add up to the total", {
  res <- pex_run(pex_example("hiv"))
  bycat <- res$costs_by_category
  for (s in res$summary$strategy) {
    expect_equal(sum(bycat$cost[bycat$strategy == s]),
                 res$summary$cost[res$summary$strategy == s])
    expect_equal(sum(bycat$cost_undisc[bycat$strategy == s]),
                 res$summary$cost_undisc[res$summary$strategy == s])
  }
})

test_that("results keep each cost category's cost per cycle", {
  res <- pex_run(pex_test_budget())
  cc <- res$cycles_by_category
  expect_named(cc, c("strategy", "category", "cycle", "time", "cost", "cost_disc"))
  expect_equal(cc$category[1:10], rep("drug", 10))
  expect_equal(cc$cost[cc$strategy == "A" & cc$category == "drug"], 60 * 0.8^(0:9))
  for (s in c("A", "B")) {
    x <- cc[cc$strategy == s, ]
    expect_equal(as.vector(tapply(x$cost, x$cycle, sum)), res$cycles[[s]]$cost)
    expect_equal(as.vector(tapply(x$cost_disc, x$cycle, sum)), res$cycles[[s]]$cost_disc)
    bc <- res$costs_by_category[res$costs_by_category$strategy == s, ]
    expect_equal(as.vector(tapply(x$cost, x$category, sum)[bc$category]), bc$cost_undisc)
    expect_equal(as.vector(tapply(x$cost_disc, x$category, sum)[bc$category]), bc$cost)
  }
})

test_that("a cost category's costs per year count for the length of each cycle", {
  m <- pex_test_budget(cycle_length = 0.25, n_cycles = 40)
  x <- unclass(m)
  x$cost_categories$unit <- c("year", "cycle")
  x$state_values$expression[x$state_values$value == "drug"] <- c("60", "250")
  y <- .pex_as_model(x)
  a <- pex_run(m)
  b <- pex_run(y)
  expect_equal(b$summary, a$summary)
  expect_equal(b$cycles_by_category, a$cycles_by_category)
  expect_equal(pex_by_state(b, "cost"), pex_by_state(a, "cost"))
})

test_that("a model without cost categories runs, with no costs", {
  m <- pex_test_budget()
  m$cost_categories <- m$cost_categories[0, ]
  m$state_values <- m$state_values[m$state_values$value == "utility", ]
  res <- suppressWarnings(pex_run(m))
  expect_equal(res$summary$cost, c(0, 0))
  expect_equal(nrow(res$costs_by_category), 0L)
  expect_named(res$cycles_by_category,
               c("strategy", "category", "cycle", "time", "cost", "cost_disc"))
  expect_equal(nrow(res$cycles_by_category), 0L)
})

test_that("results by health state add up to the totals", {
  models <- list(pex_test_three_state(), pex_example("hiv"), pex_example("thr"),
                 pex_example("sick_sicker"), pex_example("sick_sicker_time"))
  for (m in models) {
    res <- pex_run(m)
    bs <- res$by_state
    expect_named(bs, c("strategy", "state", "ly", "qaly", "cost", "ly_undisc", "qaly_undisc",
                       "cost_undisc"))
    expect_equal(bs$strategy, rep(m$strategies$name, each = nrow(m$states)))
    expect_equal(bs$state, rep(m$states$name, nrow(m$strategies)))
    by_strategy <- factor(bs$strategy, m$strategies$name)
    for (v in c("ly", "qaly", "cost", "ly_undisc", "qaly_undisc", "cost_undisc")) {
      expect_equal(as.vector(tapply(bs[[v]], by_strategy, sum)), res$summary[[v]],
                   tolerance = 1e-10, info = paste(m$name, v))
    }
    expect_true(all(bs$ly[bs$state %in% m$states$name[m$states$dead]] == 0))
  }
})

test_that("results by health state follow the trace and the state values", {
  res <- pex_run(pex_test_three_state())
  for (s in c("Old", "New")) {
    tr <- res$trace[[s]]
    occ <- (tr[1:15, ] + tr[2:16, ]) / 2
    cy <- res$cycles[[s]]
    cost <- c(100, 1000, 0) + if (s == "New") c(500, 500, 0) else 0
    bs <- res$by_state[res$by_state$strategy == s, ]
    expect_equal(bs$ly, unname(colSums(occ * cy$df_effect)) * c(1, 1, 0))
    expect_equal(bs$qaly, unname(colSums(occ * cy$df_effect)) * c(0.9, 0.6, 0))
    expect_equal(bs$cost, unname(colSums(occ * cy$df_cost)) * cost)
    expect_equal(bs$ly_undisc, unname(colSums(occ)) * c(1, 1, 0))
    expect_equal(bs$cost_undisc, unname(colSums(occ)) * cost)
  }
})

test_that("results by health state count a tunnel and the values on entry", {
  m <- pex_model(
    name = "Tunnel",
    settings = pex_settings(n_cycles = 8, discount_costs = 0.04, discount_effects = 0.04,
                            correction = "trapezoid", discount_timing = "start"),
    states = data.frame(name = c("A", "B", "D"), initial = c(0.6, 0.4, 0),
                        dead = c(FALSE, FALSE, TRUE), max_cycle_in_state = c(NA, 5, NA)),
    strategies = "S",
    transitions = data.frame(
      strategy = NA, from = c("A", "A", "A", "B", "B", "B", "D"),
      to = c("A", "B", "D", "A", "B", "D", "D"),
      expression = c("C", "0.2", "0.01 * cycle", "0.1 * cycle_in_state", "C",
                     "0.02 * cycle + 0.03 * cycle_in_state", "1")),
    state_values = data.frame(
      strategy = NA, state = c("A", "B", "A", "B"),
      value = c("utility", "utility", "cost", "cost"),
      expression = c("0.9", "0.7 - 0.02 * time_in_state", "100",
                     "ifelse(cycle_in_state == 1, 1000, 100)")),
    entry_values = data.frame(strategy = NA, state = c("B", "D", "D"),
                              value = c("cost", "cost", "qaly"),
                              expression = c("50", "2000", "-0.1")))
  res <- pex_run(m)
  ref <- pex_tunnel_reference(
    c(0.6, 0.4, 0), 2, 5, 8,
    function(t) matrix(c(0.8 - 0.01 * t, 0.2, 0.01 * t, 0, 0, 0, 0, 0, 1), 3, byrow = TRUE),
    function(t, k) c(0.1 * k, 1 - 0.1 * k - 0.02 * t - 0.03 * k, 0.02 * t + 0.03 * k))
  k <- 1:5
  tot <- pex_tunnel_totals(ref, cost = c(100, ifelse(k == 1, 1000, 100), 0),
                           utility = c(0.9, 0.7 - 0.02 * (k - 1), 0),
                           entry_cost = c(0, 50, 2000), entry_qaly = c(0, 0, -0.1),
                           dead = c(FALSE, FALSE, TRUE), h = 1, rate = 0.04,
                           correction = "trapezoid", timing = "start")
  expect_equal(res$summary$cost, tot$cost)
  expect_equal(res$by_state$cost, tot$cost_state)
  expect_equal(res$by_state$qaly, tot$qaly_state)
  expect_equal(res$by_state$ly, tot$ly_state)
})

test_that("in the C locale a strategy whose name has an accent runs without warnings", {
  skip_on_os("windows")
  cafe <- intToUtf8(c(67, 97, 102, 233))
  m <- pex_test_three_state()
  for (s in names(m)) {
    if (is.data.frame(m[[s]]) && "strategy" %in% names(m[[s]])) {
      m[[s]]$strategy[m[[s]]$strategy %in% "New"] <- cafe
    }
  }
  m$strategies$name[2] <- cafe
  ref <- pex_run(m)
  ctype <- Sys.getlocale("LC_CTYPE")
  on.exit(Sys.setlocale("LC_CTYPE", ctype), add = TRUE)
  Sys.setlocale("LC_CTYPE", "C")
  expect_no_warning(res <- pex_run(m))
  expect_identical(res$by_state, ref$by_state)
  expect_identical(unique(res$by_state$strategy), c("Old", cafe))
})

test_that("batched runs equal separate runs", {
  m <- pex_test_three_state()
  prep <- .pex_prepare(m)
  base <- .pex_base_values(m)
  pm <- rbind(base, base, base)
  pm[2, "base_rate"] <- 0.3
  pm[3, "u_S"] <- 0.5
  out <- .pex_engine(prep, pm)
  for (r in 1:3) {
    m_r <- m
    m_r$parameters$value <- unname(pm[r, m$parameters$name])
    single <- pex_run(m_r)
    expect_equal(unname(out$cost[r, ]), single$summary$cost)
    expect_equal(unname(out$qaly[r, ]), single$summary$qaly)
    expect_equal(unname(out$ly_undisc[r, ]), single$summary$ly_undisc)
  }
})

test_that("batched runs equal separate runs with a tracked state, also in chunks", {
  m <- pex_example("sick_sicker_time")
  prep <- .pex_prepare(m)
  base <- .pex_base_values(m)
  pm <- rbind(base, base, base)
  pm[2, "r_S1S2_scale"] <- 0.12
  pm[3, "hr_S1S2_trtB"] <- 0.8
  out <- .pex_engine(prep, pm)
  expect_equal(.pex_engine(prep, pm, max_cells = 1), out)
  for (r in 2:3) {
    m_r <- m
    m_r$parameters$value <- unname(pm[r, m$parameters$name])
    single <- pex_run(m_r)
    expect_equal(unname(out$cost[r, ]), single$summary$cost)
    expect_equal(unname(out$qaly[r, ]), single$summary$qaly)
    expect_equal(unname(out$ly_undisc[r, ]), single$summary$ly_undisc)
  }
})

test_that("engine errors name the strategy, state, cycle and run", {
  m <- pex_test_three_state()
  m$transitions$expression[m$transitions$strategy == "New" &
                             m$transitions$from == "Healthy" &
                             m$transitions$to == "Sick"] <-
    "ifelse(cycle >= 4, 0.995, p_HS_new)"
  expect_error(pex_run(m), "New.*Healthy.*cycle 4")
  prep <- .pex_prepare(pex_test_three_state())
  pm <- rbind(.pex_base_values(m), .pex_base_values(m))
  pm[2, "p_SD"] <- 1.5
  expect_error(.pex_engine(prep, pm, run_labels = c("base", "PSA sample 2")),
               "Sick.*PSA sample 2")
})

test_that("starting shares that cannot be used stop the run with the strategy, state and run", {
  m <- pex_add_initial_shares(pex_test_three_state(), data.frame(
    strategy = "New", state = c("Healthy", "Sick"), expression = c("C", "p_SD * 2.5")))
  prep <- .pex_prepare(m)
  pm <- rbind(.pex_base_values(m), .pex_base_values(m))
  pm[2, "p_SD"] <- 0.5
  expect_error(.pex_engine(prep, pm, run_labels = c("base", "PSA sample 2")), paste0(
    "Strategy 'New', starting shares: the share starting in 'Sick' is 1.25, which is not ",
    "between 0 and 1 (PSA sample 2)."), fixed = TRUE)
  timed <- pex_add_initial_shares(m, data.frame(strategy = "New", state = c("Healthy", "Sick"),
                                                expression = c("C", "p_HD")))
  expect_error(.pex_prepare(timed), "pex_validate()", fixed = TRUE)
})

test_that("a value at the start that is not a number stops the run with its strategy, state and run", {
  m <- pex_add_start_values(pex_test_three_state(), data.frame(
    strategy = "New", state = "Sick", value = "cost", expression = "log(p_SD - 0.05)"))
  prep <- .pex_prepare(m)
  pm <- rbind(.pex_base_values(m), .pex_base_values(m))
  pm[2, "p_SD"] <- 0.01
  expect_error(.pex_engine(prep, pm, run_labels = c("base", "PSA sample 2")), paste0(
    "Cost 'cost' at the start in 'Sick' (strategy 'New'): the result is not a finite number ",
    "(NaN) for PSA sample 2."), fixed = TRUE)
  timed <- pex_add_start_values(m, data.frame(strategy = "New", state = "Sick", value = "qaly",
                                              expression = "p_HD"))
  expect_error(.pex_prepare(timed), "pex_validate()", fixed = TRUE)
})

pex_test_row_model <- function(to_A = "C", to_B = "pB", to_C = "pC", n_cycles = 4) {
  pex_model(
    name = "Rows",
    settings = pex_settings(n_cycles = n_cycles, comparator = "Old"),
    states = data.frame(name = c("A", "B", "C"), initial = c(1, 0, 0),
                        dead = c(FALSE, FALSE, TRUE)),
    strategies = c("Old", "New"),
    parameters = data.frame(name = c("pA", "pB", "pC"), value = c(0.8, 0.1, 0.1)),
    transitions = data.frame(from = c("A", "A", "A", "B", "B", "C"),
                             to = c("A", "B", "C", "B", "C", "C"),
                             expression = c(to_A, to_B, to_C, "C", "pC", "1")),
    state_values = data.frame(state = c("A", "B", "A", "B"),
                              value = c("cost", "cost", "utility", "utility"),
                              expression = c("100", "200", "1", "0.5")))
}

test_that("a transition probability out of range names the first run and state with one", {
  m <- pex_test_row_model()
  prep <- .pex_prepare(m)
  b <- .pex_base_values(m)
  pm <- rbind(b, b, b)
  pm[2, "pC"] <- 1.5
  pm[3, "pB"] <- 2
  labels <- c("base case", "PSA sample 2", "PSA sample 3")
  expect_error(.pex_engine(prep, pm, run_labels = labels), paste0(
    "Strategy 'Old', transitions from 'A' (all cycles): the probability to 'C' is 1.5, ",
    "which is not between 0 and 1 (PSA sample 2)."), fixed = TRUE)
  timed <- pex_test_row_model(to_C = "pC * cycle")
  pm <- rbind(b, b, b)
  pm[2:3, "pC"] <- c(0.6, 0.7)
  expect_error(.pex_engine(.pex_prepare(timed), pm, run_labels = labels), paste0(
    "Strategy 'Old', transitions from 'A' at cycle 2: the probability to 'C' is 1.2, ",
    "which is not between 0 and 1 (PSA sample 2)."), fixed = TRUE)
})

test_that("transition probabilities that sum to more than 1, or not to 1, name the first run", {
  labels <- c("base case", "PSA sample 2", "PSA sample 3")
  m <- pex_test_row_model(to_B = "pB + 0.1 * cycle")
  b <- .pex_base_values(m)
  pm <- rbind(b, b, b)
  pm[2:3, "pB"] <- c(0.75, 0.8)
  expect_error(.pex_engine(.pex_prepare(m), pm, run_labels = labels), paste0(
    "Strategy 'Old', transitions from 'A' at cycle 2: the probabilities sum to 1.05, which is ",
    "more than 1, so the complement (C) would be negative (PSA sample 2)."), fixed = TRUE)
  m <- pex_test_row_model(to_A = "pA")
  pm <- rbind(b, b, b)
  pm[2:3, "pA"] <- c(0.6, 0.7)
  expect_error(.pex_engine(.pex_prepare(m), pm, run_labels = labels), paste0(
    "Strategy 'Old', transitions from 'A' (all cycles): the probabilities must sum to 1 but sum ",
    "to 0.8; correct them or use C for one of them (PSA sample 2)."), fixed = TRUE)
})

test_that("a transition probability just below 0, within the tolerance, runs as 0", {
  m <- pex_test_row_model()
  prep <- .pex_prepare(m)
  b <- .pex_base_values(m)
  pm <- rbind(b, b)
  pm[, "pB"] <- c(-1e-10, 0)
  out <- .pex_engine(prep, pm, keep_trace = TRUE)
  expect_true(all(out$traces$Old[, , "B"] == 0))
  expect_true(all(out$traces$New[, , "B"] == 0))
  expect_equal(out$cost[1, ], out$cost[2, ], tolerance = 1e-9)
  expect_equal(out$qaly[1, ], out$qaly[2, ], tolerance = 1e-9)
})

test_that("pex_run refuses models with validation errors", {
  m <- pex_test_two_state()
  m$states$initial <- c(0.5, 0.2)
  expect_error(pex_run(m), "sum to 1")
})

test_that("HIV textbook model reproduces the published results", {
  res <- pex_run(pex_example("hiv"))
  s <- res$summary
  expect_equal(s$strategy, c("Monotherapy", "Combination"))
  expect_equal(s$cost, c(44663.45, 50601.65), tolerance = 1e-6)
  expect_equal(s$ly, c(7.991207, 8.937389), tolerance = 1e-6)
  bycat <- res$costs_by_category
  expect_equal(bycat$cost_undisc[bycat$category == "medical"],
               c(45541.24, 48082.83), tolerance = 1e-6)
  expect_equal(bycat$cost_undisc[bycat$category == "drug"],
               c(18203.97, 24492.28), tolerance = 1e-6)
  icer <- (s$cost[2] - s$cost[1]) / (s$ly[2] - s$ly[1])
  expect_equal(icer, 6275.956, tolerance = 1e-6)
})

test_that("hip replacement textbook model reproduces the published results", {
  res <- pex_run(pex_example("thr"))
  s <- res$summary
  expect_equal(s$strategy, c("Standard", "NP1"))
  expect_equal(s$qaly, c(14.65283, 14.69734), tolerance = 1e-6)
  expect_equal(s$cost, c(512.4327, 610.3112), tolerance = 1e-6)
  icer <- (s$cost[2] - s$cost[1]) / (s$qaly[2] - s$qaly[1])
  expect_equal(icer, 2198.977, tolerance = 1e-6)
})

test_that("survival helpers reproduce the examples' hand-written curves", {
  thr <- pex_example("thr")
  calc <- thr$calculations
  calc$expression[calc$name == "standardRR"] <-
    "tp_weibull_ph(time, cycle_length, gamma_shape, lambda)"
  calc$expression[calc$name == "np1RR"] <-
    "apply_hr(tp_weibull_ph(time, cycle_length, gamma_shape, lambda), rrNP1)"
  thr_tp <- thr
  thr_tp$calculations <- calc
  expect_equal(pex_run(thr_tp)$summary, pex_run(thr)$summary, tolerance = 1e-12)
  sst <- pex_example("sick_sicker_time")
  calc <- sst$calculations
  weibull <- "tp_weibull(time_in_state, cycle_length, r_S1S2_shape, 1 / r_S1S2_scale)"
  calc$expression[calc$name == "p_S1S2"] <- weibull
  calc$expression[calc$name == "p_S1S2_trtB"] <- paste0("apply_hr(", weibull, ", hr_S1S2_trtB)")
  sst_tp <- sst
  sst_tp$calculations <- calc
  expect_equal(pex_run(sst_tp)$summary, pex_run(sst)$summary, tolerance = 1e-12)
})

test_that("Sick-Sicker model reproduces the published tutorial results", {
  # The tutorial counts the cohort at the boundaries 0 to 75 with its own
  # weights (Alarid-Escudero et al. 2023, Tables 4 and 5).
  m <- pex_example("sick_sicker")
  m$settings$n_cycles <- 76
  m$settings$correction <- "start"
  m$settings$discount_timing <- "start"
  m$calculations <- rbind(m$calculations, data.frame(
    name = "w", description = "",
    expression = "ifelse(cycle == 1 | cycle == 76, 1/3, ifelse(cycle %% 2 == 0, 2/3, 4/3))"))
  m$state_values$expression <- paste0("(", m$state_values$expression, ") * w")
  s <- pex_run(m)$summary
  expect_lte(max(abs(s$cost - c(151580, 284805, 259100, 378875))), 0.5)
  expect_lte(max(abs(s$qaly - c(20.711, 21.499, 22.184, 23.137))), 5e-4)
  x <- pex_icer(s$cost, s$qaly, s$strategy)
  expect_equal(x$strategy, c("SoC", "B", "A", "AB"))
  expect_equal(x$status, c("reference", "frontier", "dominated", "frontier"))
  expect_lte(max(abs(x$icer[c(2, 4)] - c(72988, 125764))), 0.5)
})

test_that("time in a state agrees with heemod's state_time", {
  # heemod 1.1.1, state_time in the progression from Sick to Sicker, method
  # "life-table"; heemod has no transition rewards (tools/pex_crossvalidate.R).
  m <- pex_example("sick_sicker_time")
  m$entry_values <- m$entry_values[0, ]
  s <- pex_run(m)$summary
  expect_equal(s$cost, c(135408.8565751171, 259258.0721564185, 237265.8957390429,
                         349303.5000495831), tolerance = 1e-10)
  expect_equal(s$qaly, c(22.618116934108, 23.562780043754, 23.886895379383,
                         24.975460678835), tolerance = 1e-10)
})

test_that("cohort results equal WARDEN's DES engine run as a cohort", {
  # The model of WARDEN's Markov article. WARDEN discounts continuously, so
  # each cycle gets an extra factor (1 - 1/1.03) / log(1.03).
  states <- c("S1", "S2", "S3", "Dead")
  P <- list(noint = c(0.4, 0.3, 0.2, 0.1, 0.1, 0.4, 0.3, 0.2,
                      0.1, 0.1, 0.5, 0.3, 0, 0, 0, 1),
            int = c(0.5, 0.3, 0.1, 0.1, 0.2, 0.4, 0.3, 0.1,
                    0.1, 0.2, 0.5, 0.2, 0, 0, 0, 1))
  m <- pex_model(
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
  pex <- pex_run(m)$summary

  # One patient carries the trace; each cycle event sets the rewards of the
  # cycle that just ended, which WARDEN adds up backwards.
  inputs <- add_item(
    transition = matrix(if (arm == "noint") {
      c(0.4, 0.3, 0.2, 0.1, 0.1, 0.4, 0.3, 0.2, 0.1, 0.1, 0.5, 0.3, 0, 0, 0, 1)
    } else {
      c(0.5, 0.3, 0.1, 0.1, 0.2, 0.4, 0.3, 0.1, 0.1, 0.2, 0.5, 0.2, 0, 0, 0, 1)
    }, 4, byrow = TRUE),
    utility = c(0.9, 0.75, 0.6, 0),
    cost = if (arm == "noint") c(2000, 4000, 7000, 0) else c(1000, 3000, 6000, 0),
    trace = c(1, 0, 0, 0), cycle_time = 0,
    q_default = trace %*% utility, c_default = trace %*% cost)
  events <- add_tte(arm = c("noint", "int"), evts = c("start", "cycle"),
                    input = { start <- 0; cycle <- 1 })
  reactions <- add_reactevt(name_evt = "start", input = {
      new_event(list(cycle = curtime + 1))
    }) |>
    add_reactevt(name_evt = "cycle", input = {
      q_default <- trace %*% utility
      c_default <- trace %*% cost
      cycle_time <- cycle_time + 1
      trace <- trace %*% transition
      if (cycle_time == 30) curtime <- Inf else new_event(list(cycle = curtime + 1))
    })
  des <- suppressMessages(run_sim(
    npats = 1, n_sim = 1, psa_bool = FALSE, arm_list = c("noint", "int"),
    common_all_inputs = add_item(drc = 0.03, drq = 0.03),
    unique_pt_inputs = inputs, init_event_list = events,
    evt_react_list = reactions, util_ongoing_list = "q_default",
    cost_ongoing_list = "c_default", accum_backwards = TRUE))[[1]][[1]]
  kappa <- (1 - 1 / 1.03) / log(1.03)
  expect_equal(unname(des$total_qalys_undisc[pex$strategy]), pex$qaly_undisc)
  expect_equal(unname(des$total_costs_undisc[pex$strategy]), pex$cost_undisc)
  expect_equal(unname(des$total_qalys[pex$strategy]), pex$qaly * kappa)
  expect_equal(unname(des$total_costs[pex$strategy]), pex$cost * kappa)
})

test_that("print and summary methods for results run", {
  res <- pex_run(pex_test_three_state())
  expect_output(print(res), "Old")
  sm <- summary(res)
  expect_s3_class(sm, "pex_summary")
  expect_equal(sm$pairwise$strategy, "New")
  expect_output(print(sm), "ICER")
})

test_that("a partitioned survival model takes its shares from the curves", {
  for (correction in c("trapezoid", "start", "end")) {
    for (timing in c("start", "end")) {
      s <- pex_settings(cycle_length = 0.5, n_cycles = 6, discount_costs = 0.035,
                        discount_effects = 0.035, correction = correction,
                        discount_timing = timing)
      res <- pex_run(pex_test_psm(s))
      for (k in 1:2) {
        ref <- pex_psm_hand(c(0.3, 0.15)[k], 0.1, 0.5, 6, correction, 0.035, timing)
        got <- res$summary[k, ]
        info <- paste(correction, timing, k)
        expect_equal(unname(res$trace[[k]]), unname(ref$trace), tolerance = 1e-14, info = info)
        for (v in c("cost", "qaly", "ly", "cost_undisc", "qaly_undisc", "ly_undisc")) {
          expect_equal(got[[v]], ref[[v]], tolerance = 1e-12, info = paste(info, v))
        }
      }
    }
  }
  expect_equal(sum(res$by_state$cost[res$by_state$strategy == "A"]), res$summary$cost[1])
})

test_that("a partitioned survival model limits a curve to the curve of a later state", {
  m <- pex_test_psm()
  m$curves$expression[m$curves$strategy == "B" & m$curves$state == "PF"] <-
    "surv_exponential(time, 0.05)"
  chk <- pex_validate(m)
  expect_false(any(chk$severity == "error"))
  expect_true(any(grepl("'PF' is above the curve of 'PD'", chk$message, fixed = TRUE)))
  res <- pex_run(m)
  ref <- pex_psm_hand(0.05, 0.1, 1, 3, "trapezoid", 0, "start")
  expect_equal(unname(res$trace$B), unname(ref$trace))
  expect_equal(res$trace$B[, "PD"], rep(0, 4))
  expect_equal(res$summary$qaly[2], ref$qaly)
})

test_that("a partitioned survival model refuses curves outside 0 to 1 or going up", {
  m <- pex_test_psm()
  m$curves$expression[m$curves$strategy == "A" & m$curves$state == "PF"] <- "0.5 + 0.1 * time"
  expect_true(any(grepl("goes up", pex_validate(m)$message)))
  m$curves$expression[m$curves$strategy == "A" & m$curves$state == "PF"] <- "1.2"
  expect_true(any(grepl("between 0 and 1", pex_validate(m)$message)))
  expect_error(pex_run(m), "between 0 and 1")
})

test_that("curves see the time at the end of each cycle and values the time at its start", {
  m <- pex_test_psm()
  m$calculations <- data.frame(name = c("s_os", "t_now"), description = "",
                               expression = c("surv_exponential(time, r_os)", "time"))
  m$curves$expression[m$curves$state == "PD"] <- "s_os"
  m$state_values$expression[m$state_values$state == "PF" &
                              m$state_values$value == "cost"] <- "1000 + 100 * t_now"
  m <- .pex_as_model(m)
  res <- pex_run(m)
  ref <- pex_psm_hand(0.3, 0.1, 1, 3, "trapezoid", 0, "start")
  expect_equal(unname(res$trace$A), unname(ref$trace))
  occ_pf <- (ref$trace[1:3, "PF"] + ref$trace[2:4, "PF"]) / 2
  expect_equal(res$summary$cost_undisc[1], ref$cost_undisc + sum(occ_pf * 100 * (0:2)))
})

test_that("a partitioned survival model's PSA equals its runs one by one", {
  m <- pex_test_psm()
  psa <- pex_run_psa(m, n_sim = 4, seed = 3)
  for (i in 1:4) {
    mi <- m
    mi$parameters$value <- unname(psa$params[i, m$parameters$name])
    s <- pex_run(mi)$summary
    expect_equal(unname(psa$cost[i, ]), s$cost, tolerance = 1e-12)
    expect_equal(unname(psa$qaly[i, ]), s$qaly, tolerance = 1e-12)
  }
})

test_that("the partitioned survival example equals a direct computation from its curves", {
  m <- pex_example("cancer_psm")
  expect_false(any(pex_validate(m)$severity == "error"))
  res <- pex_run(m)
  p <- stats::setNames(m$parameters$value, m$parameters$name)
  t <- (0:240) / 12
  surv <- function(shape, scale, hr) stats::pweibull(t, shape, scale, lower.tail = FALSE)^hr
  hr_pfs <- c(1, p[["hr_pfs"]])
  hr_os <- c(1, p[["hr_os"]])
  drug <- c(p[["c_soc"]], p[["c_new"]])
  df <- 1.035^(-(0:239) / 12)
  for (k in 1:2) {
    pfs <- surv(p[["pfs_shape"]], p[["pfs_scale"]], hr_pfs[k])
    os <- surv(p[["os_shape"]], p[["os_scale"]], hr_os[k])
    tr <- cbind(pfs, os - pfs, 1 - os)
    occ <- (tr[-241, ] + tr[-1, ]) / 2
    cost <- as.vector(occ %*% c(drug[k] + p[["c_pf"]], p[["c_soc"]] + p[["c_pd"]], 0)) +
      diff(1 - os) * p[["c_death"]]
    qaly <- as.vector(occ %*% c(p[["u_pf"]], p[["u_pd"]], 0)) / 12
    expect_equal(unname(res$trace[[k]]), unname(tr), tolerance = 1e-12)
    expect_equal(res$summary$cost[k], sum(cost * df), tolerance = 1e-12)
    expect_equal(res$summary$qaly[k], sum(qaly * df), tolerance = 1e-12)
    expect_equal(res$summary$ly_undisc[k], sum(occ[, 1:2]) / 12, tolerance = 1e-12)
  }
})

test_that("spline curves give the same survival in Markov and partitioned survival models", {
  spline <- "(time, c(g0, 1.062, 0.0018), c(-6.684, -0.237, 2.278))"
  tp <- paste0("tp_spline(time, cycle_length, ", substring(spline, 8))
  settings <- pex_settings(cycle_length = 0.25, n_cycles = 40, discount_costs = 0,
                           discount_effects = 0)
  states <- data.frame(name = c("Alive", "Dead"), initial = c(1, 0), dead = c(FALSE, TRUE))
  parameters <- data.frame(name = c("g0", "hr"), value = c(0.12, 0.7),
                           dist = c("normal", "fixed"), se = c(0.2, NA))
  values <- data.frame(state = "Alive", value = "utility", expression = "1")
  markov <- pex_model(
    name = "Spline, Markov", settings = settings, states = states, strategies = c("A", "B"),
    parameters = parameters, state_values = values,
    transitions = data.frame(strategy = c("A", "B", NA, NA),
                             from = c("Alive", "Alive", "Alive", "Dead"),
                             to = c("Dead", "Dead", "Alive", "Dead"),
                             expression = c(tp, paste0("apply_hr(", tp, ", hr)"), "C", "1")))
  psm <- pex_model(
    name = "Spline, partitioned survival", type = "psm", settings = settings,
    states = states, strategies = c("A", "B"), parameters = parameters,
    state_values = values,
    curves = data.frame(strategy = c("A", "B"), state = "Alive",
                        expression = paste0("surv_spline", spline, c("", "^hr"))))
  res <- pex_run(markov)
  S <- surv_spline((0:40) / 4, c(0.12, 1.062, 0.0018), c(-6.684, -0.237, 2.278))
  expect_equal(unname(res$trace$A[, "Alive"]), S, tolerance = 1e-12)
  expect_equal(unname(res$trace$B[, "Alive"]), S^0.7, tolerance = 1e-12)
  expect_equal(pex_run(psm)$summary$ly_undisc, res$summary$ly_undisc, tolerance = 1e-12)
  # Each PSA run keeps its own coefficient.
  psa <- pex_run_psa(markov, n_sim = 5, seed = 4)
  ly <- vapply(psa$params[, "g0"], function(g0) {
    s <- surv_spline((0:40) / 4, c(g0, 1.062, 0.0018), c(-6.684, -0.237, 2.278))
    sum(s[-1] + s[-41]) / 8
  }, 0)
  expect_equal(unname(psa$qaly[, "A"]), ly, tolerance = 1e-12)
  expect_equal(unname(pex_run_psa(psm, n_sim = 5, seed = 4)$qaly), unname(psa$qaly),
               tolerance = 1e-12)
})

test_that("surv_from_tp() of a curve's own probabilities is the curve, to the power of a hazard ratio", {
  make <- function(pf_a, os, pf_b) {
    pex_model(
      name = "Curves", type = "psm",
      settings = pex_settings(cycle_length = 0.25, n_cycles = 40, discount_costs = 0,
                              discount_effects = 0),
      states = data.frame(name = c("PF", "PD", "Dead"), dead = c(FALSE, FALSE, TRUE)),
      strategies = c("A", "B"),
      parameters = data.frame(name = c("a", "b", "c", "d", "hr"),
                              value = c(1.3, 4, 1.1, 12, 0.6),
                              dist = c("gamma", "gamma", "gamma", "gamma", "lognormal"),
                              se = c(0.1, 0.4, 0.05, 1, 0.1)),
      curves = data.frame(strategy = c("A", NA, "B"), state = c("PF", "PD", "PF"),
                          expression = c(pf_a, os, pf_b)),
      state_values = data.frame(state = c("PF", "PF", "PD", "PD"),
                                value = c("utility", "cost", "utility", "cost"),
                                expression = c("0.8", "1000", "0.5", "3000")))
  }
  direct <- make("surv_weibull(time, a, b)", "surv_weibull(time, c, d)",
                 "surv_weibull(time, a, b)^hr")
  built <- make("surv_from_tp(tp_weibull(time, cycle_length, a, b))",
                "surv_from_tp(p = tp_weibull(time, cycle_length, c, d))",
                "surv_from_tp(apply_hr(tp_weibull(time, cycle_length, a, b), hr))")
  expect_false(any(pex_validate(built)$severity == "error"))
  res_d <- pex_run(direct)
  res_b <- pex_run(built)
  for (s in c("A", "B")) expect_equal(res_b$trace[[s]], res_d$trace[[s]], tolerance = 1e-12)
  expect_equal(res_b$summary, res_d$summary, tolerance = 1e-12)
  expect_equal(pex_run_psa(built, n_sim = 5, seed = 2)$qaly,
               pex_run_psa(direct, n_sim = 5, seed = 2)$qaly, tolerance = 1e-12)
})

test_that("surv_from_tp() gives a floor, a cap, relative survival and a waning effect as loops do", {
  h <- 0.25
  n <- 40
  m <- pex_model(
    name = "Population mortality and waning", type = "psm",
    settings = pex_settings(cycle_length = h, n_cycles = n, discount_costs = 0,
                            discount_effects = 0),
    states = data.frame(name = c("PF", "PD", "Dead"), dead = c(FALSE, FALSE, TRUE)),
    strategies = c("A", "B"),
    parameters = data.frame(name = c("a", "b", "c", "d", "hr"),
                            value = c(1.05, 4, 1.1, 12, 0.6),
                            dist = c("gamma", "gamma", "gamma", "gamma", "lognormal"),
                            se = c(0.05, 0.3, 0.05, 1, 0.1)),
    tables = list(lt = data.frame(x = 60:70, y = 0.05 * 1.25^(0:10))),
    calculations = data.frame(
      name = "p_gp", description = "",
      expression = "rescale_prob(lookup(lt, 60 + floor(time)), 1, cycle_length)"),
    curves = data.frame(
      strategy = c("A", "A", "B", "B"), state = c("PF", "PD", "PF", "PD"),
      expression = c("surv_from_tp(max(tp_weibull(time, cycle_length, a, b), p_gp))",
                     "min(surv_loglogistic(time, 1.5, 6), surv_from_tp(p_gp))",
                     paste0("surv_from_tp(apply_hr(tp_weibull(time, cycle_length, a, b), ",
                            "waning_hr(hr, time + cycle_length / 2, 2, 3)))"),
                     "surv_weibull(time, c, d) * surv_from_tp(p_gp)")),
    state_values = data.frame(state = c("PF", "PF", "PD", "PD"),
                              value = c("utility", "cost", "utility", "cost"),
                              expression = c("0.8", "1000", "0.5", "3000")))
  expect_false(any(pex_validate(m)$severity == "error"))
  start <- (0:(n - 1)) * h
  ends <- (0:n) * h
  build <- function(p) cumprod(c(1, 1 - p))
  p_gp <- rescale_prob(0.05 * 1.25^floor(start), 1, h)
  gp <- build(p_gp)
  wane <- vapply(start + h / 2, \(x) waning_hr(0.6, x, 2, 3), 0)
  curves <- list(A = cbind(build(pmax(tp_weibull(start, h, 1.05, 4), p_gp)),
                           pmin(surv_loglogistic(ends, 1.5, 6), gp)),
                 B = cbind(build(1 - (1 - tp_weibull(start, h, 1.05, 4))^wane),
                           surv_weibull(ends, 1.1, 12) * gp))
  res <- pex_run(m)
  for (s in c("A", "B")) {
    pf <- pmin(curves[[s]][, 1], curves[[s]][, 2])
    os <- curves[[s]][, 2]
    expect_equal(unname(res$trace[[s]]), cbind(pf, os - pf, 1 - os, deparse.level = 0),
                 tolerance = 1e-12, info = s)
  }
  psa <- pex_run_psa(m, n_sim = 4, seed = 3)
  for (i in 1:4) {
    mi <- m
    mi$parameters$value <- unname(psa$params[i, m$parameters$name])
    s <- pex_run(mi)$summary
    expect_equal(unname(psa$cost[i, ]), s$cost, tolerance = 1e-12)
    expect_equal(unname(psa$qaly[i, ]), s$qaly, tolerance = 1e-12)
  }
  # 12,500 runs take the cycles four at a time: the products go on from block to block.
  prep <- .pex_prepare(m)
  out <- .pex_engine(prep, psa$params[rep(1:4, length.out = 12500), prep$par_names])
  expect_equal(unname(out$qaly[1:4, ]), unname(psa$qaly), tolerance = 1e-12)
  expect_equal(unname(out$cost[12497:12500, ]), unname(psa$cost), tolerance = 1e-12)
})

test_that("surv_from_tp() stops at a cycle whose probability is not between 0 and 1", {
  m <- pex_test_psm()
  pf_a <- m$curves$strategy == "A" & m$curves$state == "PF"
  m$curves$expression[pf_a] <- "surv_from_tp(0.2 * cycle + 0.6)"
  expect_error(pex_run(m), paste("Curve of 'PF' (strategy 'A'): the probability in",
                                 "surv_from_tp() is 1.2, which is not between 0 and 1",
                                 "(base case, cycle 3)."), fixed = TRUE)
  m$curves$expression[pf_a] <- "surv_from_tp(0.15 - 0.1 * time)"
  expect_error(pex_run(m), paste("the probability in surv_from_tp() is -0.05, which is not",
                                 "between 0 and 1 (base case, cycle 3)."), fixed = TRUE)
  m$curves$expression[pf_a] <- "surv_from_tp(0.1 + 0 / (cycle - 2))"
  expect_error(pex_run(m), paste("Curve of 'PF' (strategy 'A'): the result is not a finite",
                                 "number (NaN) for base case, cycle 2."), fixed = TRUE)
  m$curves$expression[pf_a] <- "surv_from_tp(ifelse(cycle == 2, 1 + 1e-12, 0.1))"
  expect_equal(unname(pex_run(m)$trace$A[, "PF"]), c(1, 0.9, 0, 0))
})

test_that("competing_prob() and rescale_competing() give the closed forms of three ways out", {
  h <- 0.25
  n <- 40
  ways <- c("Progressed", "Transplant", "Dead")
  m <- pex_model(
    name = "Three ways out",
    settings = pex_settings(cycle_length = h, n_cycles = n, discount_costs = 0,
                            discount_effects = 0),
    states = data.frame(name = c("Stable", ways), dead = c(FALSE, FALSE, FALSE, TRUE)),
    strategies = c("Rates", "Shares"),
    parameters = data.frame(name = c("r1", "r2", "r3", "q1", "q2", "q3"),
                            value = c(0.3, 0.1, 0.05, 0.5, 0.2, 0.1)),
    calculations = data.frame(name = c("p1", "p2", "p3"), description = "",
                              expression = sprintf("rate_to_prob(r%d, cycle_length)", 1:3)),
    transitions = data.frame(
      strategy = rep(c("Rates", "Shares", NA), c(4, 4, 3)),
      from = c(rep("Stable", 8), ways), to = c(rep(c("Stable", ways), 2), ways),
      expression = c("C", "competing_prob(p1, p2, p3)", "competing_prob(p2, p1, p3)",
                     "competing_prob(p3, p1, p2)", "C",
                     "rescale_competing(q1, q2, q3, from = 2, to = cycle_length)",
                     "rescale_competing(q2, q3, q1, from = 2, to = cycle_length)",
                     "rescale_competing(q3, q1, q2, from = 2, to = cycle_length)", "1", "1", "1")),
    state_values = data.frame(state = "Stable", value = c("utility", "cost"),
                              expression = c("1", "0")))
  expect_false(any(pex_validate(m)$severity == "error"))
  res <- pex_run(m)
  t <- (0:n) * h
  r <- c(0.3, 0.1, 0.05)
  q <- c(0.5, 0.2, 0.1)
  expect_equal(unname(res$trace$Rates),
               cbind(exp(-sum(r) * t), outer(1 - exp(-sum(r) * t), r / sum(r))),
               tolerance = 1e-12)
  expect_equal(unname(res$trace$Shares),
               cbind((1 - sum(q))^(t / 2), outer(1 - (1 - sum(q))^(t / 2), q / sum(q))),
               tolerance = 1e-12)
})

test_that("keep_trace gives the shares at each cycle boundary for every run", {
  models <- list(pex_test_three_state(), pex_example("sick_sicker_time"), pex_test_psm())
  changed <- c("base_rate", "r_S1S2_scale", "r_pfs")
  for (k in seq_along(models)) {
    prep <- .pex_prepare(models[[k]])
    base <- .pex_base_values(models[[k]])
    pm <- rbind(base, base)
    pm[2, changed[k]] <- pm[2, changed[k]] * 1.2
    out <- .pex_engine(prep, pm, keep_trace = TRUE)
    plain <- .pex_engine(prep, pm)
    expect_equal(out[names(plain)], plain)
    expect_equal(names(out$traces), prep$strategies)
    for (r in 1:2) {
      single <- .pex_engine(prep, pm[r, , drop = FALSE], keep_cycles = TRUE)
      for (s in prep$strategies) expect_equal(out$traces[[s]][r, , ], single$trace[[s]])
    }
  }
})

test_that("keep_trace keeps the traces of a tracked state run in chunks", {
  m <- pex_example("sick_sicker_time")
  prep <- .pex_prepare(m)
  base <- .pex_base_values(m)
  pm <- rbind(base, base, base)
  pm[2, "r_S1S2_scale"] <- 0.12
  pm[3, "hr_S1S2_trtB"] <- 0.8
  expect_equal(.pex_engine(prep, pm, keep_trace = TRUE, max_cells = 1),
               .pex_engine(prep, pm, keep_trace = TRUE))
})

test_that(".pex_small_digits gives the smallest value of a set two significant digits", {
  expect_equal(.pex_small_digits(c(7.991, 8.937)), 3)
  tree <- c(0.0011413, 0.00055106)
  expect_equal(.pex_small_digits(tree), 5)
  expect_identical(.pex_fmt_small(tree), c("0.00114", "0.00055"))
  expect_equal(.pex_small_digits(0.5, 4), 4)
  expect_equal(.pex_small_digits(0.0006, 4), 5)
  expect_equal(.pex_small_digits(c(0.5, -0.00001)), 3)
  expect_equal(.pex_small_digits(c(0.5, -0.006)), 4)
  expect_equal(.pex_small_digits(c(1e-16, NA, Inf, 0)), 3)
  expect_identical(.pex_fmt_small(c(NA, 0.0006)), c("-", "0.00060"))
  expect_identical(.pex_fmt_rows(c(1234.4, 0.0011413, 0.00055106, 7.5), c(0, 3, 3, 3),
                                 c(NA, "qaly", "qaly", "ly")),
                   c("1,234", "0.00114", "0.00055", "7.500"))
})

test_that("costs show cents when the largest of their set is below 100", {
  expect_equal(.pex_cost_digits(c(22.06, 4.71)), 2)
  expect_equal(.pex_cost_digits(c(22.06, -150)), 0)
  expect_equal(.pex_cost_digits(c(0, 0)), 0)
  expect_equal(.pex_cost_digits(c(NA, Inf)), 0)
  expect_identical(.pex_fmt_cost(c(22.06, 4.714, NA)), c("22.06", "4.71", "-"))
  expect_identical(.pex_fmt_cost(c(1234.4, 5)), c("1,234", "5"))
  expect_identical(.pex_fmt_interval(17.3, 16.9, 17.8, 0, cost = TRUE), "17.30 (16.90 to 17.80)")
  res <- pex_run(pex_example("migraine_tree"))
  expect_output(print(res), .pex_fmt(res$summary$cost[1], 2), fixed = TRUE)
  inc <- summary(res)$pairwise$inc_cost
  expect_match(paste(summary(res)$interpretation, collapse = " "),
               .pex_fmt(abs(inc[1]), 2), fixed = TRUE)
})

test_that("Simpson's rule weights each cycle's start and end and integrates smoothly", {
  w <- .pex_cycle_weights("simpson", 4L)
  expect_equal(w, rbind(c(1, 2), c(2, 1), c(1, 2), c(2, 1)) / 3)
  w5 <- .pex_cycle_weights("simpson", 5L)
  expect_equal(w5[3:5, ], rbind(c(3, 5), c(4, 4), c(5, 3)) / 8)
  expect_equal(rowSums(w5), rep(1, 5))
  expect_equal(.pex_cycle_weights("simpson", 1L), matrix(0.5, 1, 2))
  expect_equal(.pex_cycle_weights("start", 2L), rbind(c(1, 0), c(1, 0)))
  run <- function(n, correction) {
    m <- pex_test_three_state()
    m$settings$n_cycles <- n
    m$settings$correction <- correction
    m$settings$discount_effects <- 0
    pex_run(m)
  }
  for (n in c(6L, 7L)) {
    r <- run(n, "simpson")
    alive <- 1 - r$trace[[1L]][, "Dead"]
    wb <- numeric(n + 1L)
    w <- .pex_cycle_weights("simpson", n)
    wb[-(n + 1L)] <- w[, 1L]
    wb[-1L] <- wb[-1L] + w[, 2L]
    if (n == 6L) expect_equal(wb, c(1, 4, 2, 4, 2, 4, 1) / 3)
    if (n == 7L) expect_equal(wb, c(1, 4, 2, 4, 1 + 9 / 8, 9 / 8 * 3, 9 / 8 * 3, 3 / 8 * 3) / 3)
    expect_equal(r$summary$ly[1L], sum(wb * alive) * r$model$settings$cycle_length)
  }
})

test_that("the risk of death is at least the general population's (D225)", {
  floor_model <- function(m, age = "50") {
    x <- unclass(m)
    x$tables <- data.frame(name = "gp", x = c(0, 60), y = c(0.05, 0.2))
    x$settings$mortality_table <- "gp"
    x$settings$start_age <- age
    .pex_as_model(x)
  }
  s <- c(0.95^(0:10), 0.95^10 * 0.8^(1:20))
  m <- floor_model(pex_test_two_state("0.01", n_cycles = 30, discount_costs = 0,
                                      discount_effects = 0))
  r <- pex_run(m)
  expect_equal(unname(r$trace$Base[, "Alive"]), s)
  expect_equal(r$summary$ly_undisc, sum((s[-1] + s[-31]) / 2))
  half <- pex_run(floor_model(pex_test_two_state("0.5", n_cycles = 30)))
  expect_equal(unname(half$trace$Base[2, 1]), 0.5)
  # With yearly rates, a state's move to itself is C (D186).
  two <- pex_test_two_state("0.01", n_cycles = 30, transitions = "rates")
  two$transitions$expression[3] <- "C"
  rates <- floor_model(two)
  expect_equal(unname(pex_run(rates)$trace$Base[1:11, "Alive"]), 0.95^(0:10))
  psm <- floor_model(pex_test_psm(pex_settings(n_cycles = 20, discount_costs = 0,
                                               discount_effects = 0)), "55")
  tr <- pex_run(psm)$trace
  os <- c(exp(-0.1 * 0:5), exp(-0.5) * 0.8^(1:15))
  expect_equal(unname(1 - tr$A[, "Dead"]), os)
  expect_equal(unname(tr$A[, "PF"]), exp(-0.3 * 0:20))
  expect_equal(unname(tr$B[, "PF"]), c(exp(-0.15 * 0:5), exp(-0.75) * 0.8^(1:15)))
  bad <- floor_model(pex_test_two_state("0.01"), "age_start")
  expect_match(pex_validate(bad)$message, "unknown name 'age_start'", all = FALSE)
  x <- unclass(m)
  x$settings$start_age <- NA_character_
  x$tables <- x$tables[0, ]
  msgs <- pex_validate(.pex_as_model(x))$message
  expect_match(msgs, "no lookup table 'gp'", all = FALSE)
  expect_match(msgs, "age at the start", all = FALSE)
  expect_error(pex_run(floor_model(pex_test_two_state("0.01"), "-5")), "below the first age")
  expect_match(.pex_floor_sentence(m), "at least the general population's")
  expect_null(.pex_floor_text(pex_test_two_state()))
})

test_that("a general population's table with a second key asks for the cohort's shares", {
  x <- unclass(pex_test_two_state("0.01"))
  x$tables <- data.frame(name = "gp", x = c(0, 60, 0, 60), y = c(0.05, 0.2, 0.06, 0.25),
                         by = c(1, 1, 2, 2))
  x$settings$mortality_table <- "gp"
  x$settings$utility_norms <- "gp"
  x$settings$start_age <- "50"
  msgs <- pex_validate(.pex_as_model(x))$message
  expect_match(msgs, "The general population's table 'gp' has a second key: give the cohort's",
               all = FALSE)
})

test_that("a general population's table by sex mixes the groups by those still alive (D393)", {
  men <- pex_life_table("GBR", "male")
  women <- pex_life_table("GBR", "female")
  model <- function(tables, shares = NA, norms = NA, n_cycles = 50, ...) {
    x <- unclass(pex_test_two_state(p = "0.001", n_cycles = n_cycles, ...))
    x$tables <- tables
    x$settings$mortality_table <- "lt"
    x$settings$utility_norms <- norms
    x$settings$start_age <- "50"
    x$settings$population_shares <- shares
    .pex_as_model(x)
  }
  keyed <- data.frame(name = "lt", x = c(men$age, women$age), y = c(men$q, women$q),
                      by = rep(1:2, c(nrow(men), nrow(women))))
  both <- pex_life_table("GBR", "both", male_share = 0.6, start_age = 50)
  mixed <- pex_run(model(keyed, "1: 0.6; 2: 0.4"))
  single <- pex_run(model(data.frame(name = "lt", x = both$age, y = both$q, by = NA)))
  expect_equal(mixed$trace, single$trace, tolerance = 1e-12)
  only_men <- pex_run(model(keyed, "1: 1; 2: 0"))
  men_alone <- pex_run(model(data.frame(name = "lt", x = men$age, y = men$q, by = NA)))
  expect_equal(only_men$summary, men_alone$summary, tolerance = 1e-12)
  # Utilities by sex: the groups' means weighted by their time alive.
  constant <- data.frame(name = rep(c("lt", "un"), each = 2), x = 0,
                         y = c(0.02, 0.01, 0.9, 0.8), by = c(1, 2, 1, 2))
  r <- pex_run(model(constant, "1: 0.3; 2: 0.7", "un", utility = "1", cost = "0",
                     correction = "start", discount_costs = 0, discount_effects = 0,
                     n_cycles = 30))
  w <- c(0.3, 0.7)
  lam <- -log(c(0.98, 0.99))
  qaly <- 0
  for (t in 1:30) {
    alive <- (exp(-lam * (t - 1)) - exp(-lam * t)) / lam
    qaly <- qaly + sum(w * exp(-lam * (t - 1))) * sum(w * alive * c(0.9, 0.8)) /
      sum(w * alive) / sum(w * c(0.9, 0.8))
  }
  expect_equal(r$summary$qaly, qaly, tolerance = 1e-12)
  msgs <- \(...) pex_validate(model(...))$message
  expect_match(msgs(keyed, "1: 0.6"), "must give each key", all = FALSE)
  expect_match(msgs(keyed, "1: 0.6; men: 0.4"), "each pair is a key", all = FALSE)
  expect_error(pex_run(model(keyed, "1: 0.6; 2: 0.5")), "must add up to 1")
  norms_only <- rbind(data.frame(name = "lt", x = both$age, y = both$q, by = NA),
                      data.frame(name = "un", x = 0, y = c(0.9, 0.8), by = c(1, 2)))
  expect_match(msgs(norms_only, "1: 0.6; 2: 0.4", "un"), "must come from a table with the same",
               all = FALSE)
  expect_false(any(grepl("not change the results", msgs(keyed, "1: 0.6; 2: 0.4"))))
})

test_that("discount rates can change after some years (D249)", {
  m <- pex_example("hiv")
  m$settings$discount_after <- 5
  m$settings$discount_costs_after <- 0.01
  m$settings$discount_effects_after <- 0.02
  m <- .pex_as_model(unclass(m))
  cyc <- pex_run(m)$cycles[[1]]
  times <- .pex_discount_times(m$settings)
  expect_equal(cyc$df_cost, 1.06^-pmin(times, 5) * 1.01^-pmax(times - 5, 0))
  expect_equal(cyc$df_effect, 1.02^-pmax(times - 5, 0))
  expect_equal(.pex_discount_factors(0.035, c(0, 10)), 1.035^-c(0, 10))
  expect_equal(.pex_discount_factors(0.035, 40, 30, 0.015), 1.035^-30 * 1.015^-10)
  expect_equal(.pex_discount_factors(0.035, 40, 30), 1.035^-40)
  expect_match(pex_report(m), "6% per year, 1% after 5 years")
  has <- pex_apply_preset(m, "has")
  expect_identical(has$settings[c("discount_after", "discount_costs_after")],
                   list(discount_after = 30, discount_costs_after = 0.015))
  expect_true(is.na(pex_apply_preset(has, "nice")$settings$discount_after))
  # Simulations take rates that change after some years too (D413).
  sim <- pex_example("chronic_sim")
  sim$settings$discount_after <- 30
  expect_false(any(grepl("discounts at one rate",
                         pex_validate(.pex_as_model(unclass(sim)))$message)))
  expect_identical(pex_apply_preset(pex_example("chronic_sim"), "has")$settings$discount_after,
                   30)
})

test_that("discount rates can change in several steps (D261)", {
  f <- .pex_discount_factors(0.03, c(30, 31, 75, 125), c(30, 75), c(0.025, 0.0225))
  expect_equal(round(f, 4), c(0.4120, 0.4019, 0.1356, 0.0446))
  expect_equal(.pex_discount_factors(0.03, 80, c(30, 75), c(0.025, NA)), 1.03^-30 * 1.025^-50)
  m <- pex_apply_preset(pex_example("hiv"), "green_book")
  expect_equal(m$settings$discount_after, c(30, 75))
  expect_identical(pex_from_json(pex_to_json(m))$settings$discount_after, c(30, 75))
  expect_match(pex_report(m), "3% per year, 2.5% after 30 years, 2.25% after 75 years")
  bad <- m
  bad$settings$discount_costs_after <- c(0.02, 0.01, 0.005)
  expect_match(paste(pex_validate(.pex_as_model(unclass(bad)))$message, collapse = " "),
               "one for each of the 2 changes")
  flat <- pex_apply_scenario(pex_add_discount_scenarios(m, 0), "No discounting")
  expect_true(all(is.na(flat$settings$discount_costs_after)))
})

test_that("a parameter called discount_costs holds the rate in the DSA and PSA (item 109)", {
  m <- pex_example("hiv")
  extra <- m$parameters[1, ]
  extra[c("name", "description", "dist", "source", "unit")] <- c("discount_costs", "", "uniform",
                                                                 "", "")
  extra[c("value", "se", "min", "max", "dsa_low", "dsa_high")] <- c(0.5, NA, 0, 0.06, 0, 0.06)
  d <- m
  d$parameters <- rbind(m$parameters, extra)
  d <- .pex_as_model(unclass(d))
  expect_equal(d$parameters$value[d$parameters$name == "discount_costs"], 0.06)
  expect_equal(pex_run(d)$summary, pex_run(m)$summary)
  expect_false(any(grepl("discount_costs", pex_validate(d)$item)))
  none <- m
  none$settings$discount_costs <- 0
  runs <- pex_run_dsa(d)$runs
  low <- runs[runs$parameter == "discount_costs" & runs$bound == "low", ]
  expect_equal(low$cost, pex_run(none)$summary$cost)
  psa <- pex_run_psa(d, n_sim = 3, seed = 2)
  one <- d
  one$settings$discount_costs <- psa$params[2, "discount_costs"]
  one$parameters$value <- psa$params[2, one$parameters$name]
  expect_equal(unname(psa$cost[2, ]), pex_run(one)$summary$cost)
  d$scenarios <- data.frame(scenario = "None", input = "discount_costs", value = "0")
  expect_equal(pex_apply_scenario(d, "None")$settings$discount_costs, 0)
  bad <- d
  bad$parameters$dist[bad$parameters$name == "discount_costs"] <- "normal"
  bad$parameters$se[bad$parameters$name == "discount_costs"] <- 0.1
  expect_error(pex_run_psa(bad, n_sim = 20, seed = 1), "less than 1 per year")
})

test_that("parameters typed in months or per week are made years (D262)", {
  m <- pex_example("hiv")
  base <- pex_run(m)$summary
  months <- m
  months$parameters$value[14] <- 2278 * 12
  months$parameters$unit[14] <- "months"
  expect_equal(pex_run(.pex_as_model(unclass(months)))$summary, base)
  weeks <- m
  weeks$parameters$value[15] <- 2086.5 * 7 / 365.25
  weeks$parameters$unit[15] <- "per week"
  expect_equal(pex_run(.pex_as_model(unclass(weeks)))$summary, base)
  expect_match(pex_report(months), "27,336 months")
  odd <- m
  odd$parameters$unit[14] <- "fortnights"
  expect_match(paste(pex_validate(.pex_as_model(unclass(odd)))$message, collapse = " "),
               "unknown unit")
})

test_that("cycles that change length to the same length change no result", {
  m <- pex_example("hiv")
  m1 <- m
  m1$settings$cycle_after <- 5
  m1$settings$cycle_length_after <- 1
  expect_identical(pex_run(m1)$summary, pex_run(m)$summary)
})

test_that("monthly then yearly cycles of yearly rates keep the trace at whole years", {
  x <- unclass(pex_example("hiv"))
  x$settings$transitions <- "rates"
  tr <- x$transitions
  own <- tr$expression != "C" & tr$from != tr$to
  tr$expression[own] <- paste0("prob_to_rate(", tr$expression[own], ")")
  tr$expression[tr$from == tr$to] <- "C"
  x$transitions <- tr
  x$calculations$expression[x$calculations$name %in% c("rr", "c_lami_t")] <-
    c("ifelse(time < 2, rr_comb, 1)", "ifelse(time < 2, c_lami, 0)")
  x$cost_categories$unit <- "year"
  yearly <- .pex_as_model(x)
  x$settings$cycle_length <- 1 / 12
  x$settings$n_cycles <- 31L
  x$settings$cycle_after <- 1
  x$settings$cycle_length_after <- 1
  mixed <- .pex_as_model(x)
  expect_equal(.pex_cycle_times(mixed$settings)[c(13, 14, 32)], c(1, 2, 20))
  ry <- pex_run(yearly)
  rm <- pex_run(mixed)
  expect_equal(rm$trace$Monotherapy[c(13, 32), ], ry$trace$Monotherapy[c(2, 21), ],
               tolerance = 1e-10)
  expect_equal(rm$cycles$Monotherapy$time[c(1, 2, 13)], c(0, 1 / 12, 1))
  expect_equal(.pex_horizon_years(mixed$settings), 20)
})

test_that("the checks of cycles that change length", {
  m <- pex_example("hiv")
  m$settings$cycle_length <- 1 / 12
  m$settings$n_cycles <- 31L
  m$settings$cycle_after <- 1.05
  m$settings$cycle_length_after <- 1
  expect_true(any(grepl("not a whole number of cycles", pex_validate(m)$message)))
  m$settings$cycle_after <- 1
  m$settings$correction <- "simpson"
  expect_true(any(grepl("Simpson's rule needs cycles of one length", pex_validate(m)$message)))
  m$settings$correction <- "trapezoid"
  v <- pex_validate(m)
  expect_true(any(grepl("does not change with cycle_length", v$message)))
  expect_false(any(v$severity == "error"))
  x <- unclass(pex_example("sick_sicker"))
  k <- which(x$transitions$from == "Sick" & x$transitions$to == "Sicker")
  x$transitions$expression[k] <- "0.1 * cycle_in_state"
  x$states$max_cycle_in_state[x$states$name == "Sick"] <- 6
  x$settings$cycle_after <- 2
  x$settings$cycle_length_after <- 2
  expect_true(any(grepl("which cycles that change length cannot count",
                        pex_validate(.pex_as_model(x))$message)))
})
