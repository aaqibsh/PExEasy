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
