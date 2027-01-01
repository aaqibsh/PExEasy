# Tests for R/pex_analysis_f.R

test_that("pex_icer finds the frontier with strong and extended dominance", {
  x <- pex_icer(cost = c(0, 10000, 30000, 25000, 35000),
                effect = c(0, 1, 1.5, 1.2, 1.4),
                strategy = c("A", "B", "C", "D", "E"))
  expect_equal(x$strategy, c("A", "B", "D", "C", "E"))
  expect_equal(x$status, c("reference", "frontier", "extendedly dominated",
                           "frontier", "dominated"))
  expect_equal(x$icer[x$strategy == "B"], 10000)
  expect_equal(x$icer[x$strategy == "C"], 40000)
  expect_equal(x$compared_to[x$strategy == "C"], "B")
  expect_true(is.na(x$icer[x$strategy == "D"]))
  expect_match(x$note[x$strategy == "E"], "C")
})

test_that("pex_icer handles dominance, ties and single strategies", {
  x <- pex_icer(c(100, 50), c(1, 2), c("old", "new"))
  expect_equal(x$status[x$strategy == "old"], "dominated")
  expect_equal(x$status[x$strategy == "new"], "reference")
  x <- pex_icer(c(100, 100, 200), c(1, 1, 2), c("a", "b", "c"))
  expect_equal(x$status, c("reference", "identical", "frontier"))
  expect_equal(x$icer[3], 100)
  x <- pex_icer(c(100, 100), c(1, 2), c("a", "b"))
  expect_equal(x$status[x$strategy == "a"], "dominated")
  x <- pex_icer(5, 1, "only")
  expect_equal(x$status, "reference")
  expect_error(pex_icer(c(1, NA), c(1, 2), c("a", "b")), "finite")
})

test_that("pex_compare labels every quadrant of the CE plane", {
  x <- pex_compare(cost = c(100, 200, 50, 300, 20),
                   effect = c(1, 2, 2, 0.5, 0.5),
                   strategy = c("ref", "ne", "se", "nw", "sw"),
                   comparator = "ref", wtp = 50)
  expect_equal(x$strategy, c("ne", "se", "nw", "sw"))
  expect_equal(x$inc_cost, c(100, -50, 200, -80))
  expect_equal(x$inc_effect, c(1, 1, -0.5, -0.5))
  expect_equal(x$icer, c(100, NA, NA, 160))
  expect_equal(x$inmb, 50 * x$inc_effect - x$inc_cost)
  expect_true(all(mapply(grepl, c("more costly, more effective", "dominant",
                                  "dominated", "less costly, less effective"),
                         x$quadrant)))
  expect_equal(x$cost_effective, c(FALSE, TRUE, FALSE, TRUE))
  expect_error(pex_compare(1, 1, "a", "zzz", 1), "comparator")
})

test_that("a model with one strategy has a summary without comparisons", {
  expect_equal(nrow(pex_compare(1, 1, "a", "a", 1)), 0)
  sm <- summary(pex_run(pex_test_two_state()))
  expect_equal(nrow(sm$pairwise), 0)
  expect_output(print(sm), "Full incremental analysis")
})

test_that("pex_severity gives the QALY shortfall, NICE's weight and the weighted results", {
  m <- pex_example("hiv")
  res <- pex_run(m)
  q <- res$summary$qaly[res$summary$strategy == .pex_comparator(m)]
  sev <- pex_severity(res, general_qalys = q + 12)
  expect_equal(c(sev$comparator_qalys, sev$absolute, sev$proportional), c(q, 12, 12 / (q + 12)))
  expect_equal(sev$weight, 1.2)
  p <- summary(res)$pairwise
  expect_equal(sev$comparison$weighted_inc_qaly, 1.2 * p$inc_effect)
  expect_equal(sev$comparison$weighted_inmb, m$settings$wtp * 1.2 * p$inc_effect - p$inc_cost)
  ok <- !is.na(p$icer)
  expect_equal(sev$comparison$weighted_icer[ok], p$icer[ok] / 1.2)
  expect_equal(pex_severity(res, general_qalys = q + 18)$weight, 1.7)
  expect_equal(pex_severity(res, general_qalys = q + 17.9)$weight, 1.2)
  w <- data.frame(weight = 1.5, proportional = 0.5, absolute = NA)
  expect_equal(pex_severity(res, general_qalys = 2 * q, weights = w)$weight, 1.5)
  expect_equal(pex_severity(res, general_qalys = 1.9 * q, weights = w)$weight, 1)
  m$analysis_settings$general_qalys <- q + 12
  expect_equal(pex_severity(pex_run(m))$general_qalys, q + 12)
  expect_output(print(sev), "Proportional QALY shortfall")
  expect_error(pex_severity(res), "expected QALYs of the general population")
  expect_error(pex_severity(res, general_qalys = -1), "a number above 0")
  expect_error(pex_severity(res, general_qalys = 10, weights = data.frame(weight = 2)),
               "'weights' must be")
})

test_that("summary and print give a tree's small QALYs enough decimals", {
  m <- pex_example("migraine_tree")
  res <- pex_run(m)
  sm <- summary(res)
  expect_match(sm$interpretation[1], "gives 0.00059 more QALYs", fixed = TRUE)
  for (x in c("0.00114", "0.00055", "0.00059")) expect_output(print(sm), x, fixed = TRUE)
  expect_output(print(res), "0.00114", fixed = TRUE)
  sc <- pex_run_scenarios(pex_add_scenarios(m, data.frame(scenario = "Cheaper",
                                                          input = "c_sumatriptan", value = "10")))
  expect_output(print(sc), "0.00059", fixed = TRUE)
  hiv <- summary(pex_run(pex_example("hiv")))
  expect_match(hiv$interpretation[1], "gives 0.946 more QALYs", fixed = TRUE)
  expect_output(print(hiv), paste0(.pex_fmt(hiv$results$qaly[1], 3), " "), fixed = TRUE)
})

test_that("pex_horizon gives the results of every shorter time horizon", {
  for (ex in c("hiv", "thr", "sick_sicker", "sick_sicker_time")) {
    m <- pex_example(ex)
    res <- pex_run(m)
    h <- pex_horizon(res)
    n <- m$settings$n_cycles
    expect_equal(nrow(h), n * nrow(m$strategies))
    for (k in c(1, 2, 7, n - 1)) {
      m2 <- m
      m2$settings$n_cycles <- k
      s2 <- pex_run(m2)$summary
      hk <- h[h$cycle == k, ]
      expect_equal(hk$cost, s2$cost, tolerance = 1e-10)
      expect_equal(hk$qaly, s2$qaly, tolerance = 1e-10)
      expect_equal(hk$ly, s2$ly, tolerance = 1e-10)
    }
    last <- h[h$cycle == n, ]
    expect_equal(last$cost, res$summary$cost, tolerance = 1e-10)
    expect_equal(last$years, rep(n * m$settings$cycle_length, nrow(last)))
  }
})

test_that("every time horizon counts the values at the start", {
  m <- pex_add_start_values(pex_test_three_state(), data.frame(
    strategy = "New", state = "Healthy", value = c("cost", "qaly"), expression = c("2000", "-0.05")))
  h <- pex_horizon(pex_run(m))
  ref <- pex_horizon(pex_run(pex_test_three_state()))
  new <- h$strategy == "New"
  expect_equal(h$cost[new] - ref$cost[new], rep(0.9 * 2000, 15))
  expect_equal(h$qaly[new] - ref$qaly[new], rep(0.9 * -0.05, 15))
  expect_equal(h$cost[!new], ref$cost[!new])
  for (k in c(1, 4)) {
    short <- m
    short$settings$n_cycles <- k
    expect_equal(pex_run(short)$summary$cost, h$cost[h$cycle == k], tolerance = 1e-10)
  }
})

test_that("pex_horizon compares the strategies at each time horizon", {
  res <- pex_run(pex_example("sick_sicker"))
  h <- pex_horizon(res)
  expect_named(h, c("cycle", "years", "strategy", "cost", "qaly", "ly", "nmb", "inc_cost",
                    "inc_qaly", "inmb", "icer", "optimal"))
  ref <- h[h$strategy == "SoC", ]
  expect_true(all(ref$inc_cost == 0 & ref$inc_qaly == 0 & ref$inmb == 0 & is.na(ref$icer)))
  b <- h[h$strategy == "B", ]
  dc <- b$cost - ref$cost
  dq <- b$qaly - ref$qaly
  expect_equal(b$inc_cost, dc)
  expect_equal(b$inmb, 100000 * dq - dc)
  expect_equal(b$icer, ifelse((dc > 0 & dq > 0) | (dc < 0 & dq < 0), dc / dq, NA))
  expect_equal(b$nmb, 100000 * b$qaly - b$cost)
  expect_equal(as.vector(tapply(h$optimal, h$cycle, sum)), rep(1, 75))
  opt <- h[h$optimal, ]
  opt <- opt[order(opt$cycle), ]
  expect_equal(opt$strategy, c("SoC", "A", "B", "AB")[tapply(h$nmb, h$cycle, which.max)])
  expect_equal(attr(h, "wtp"), 100000)
  expect_equal(attr(h, "comparator"), "SoC")
  expect_equal(attr(h, "strategies"), c("SoC", "A", "B", "AB"))
  other <- pex_horizon(res, wtp = 50000, comparator = "B")
  ab <- other[other$strategy == "AB", ]
  b <- other[other$strategy == "B", ]
  expect_equal(ab$inmb, 50000 * (ab$qaly - b$qaly) - (ab$cost - b$cost))
  expect_error(pex_horizon(pex_example("hiv")), "pex_run")
  expect_error(pex_horizon(res, wtp = NA), "wtp")
  expect_error(pex_horizon(res, comparator = "Nope"), "Nope")
})

test_that("the time horizon sentence names the optimal strategy over ranges", {
  h <- data.frame(cycle = rep(1:5, 2), years = rep(1:5, 2), strategy = rep(c("A", "B"), each = 5),
                  optimal = c(TRUE, TRUE, FALSE, FALSE, FALSE, FALSE, FALSE, TRUE, TRUE, TRUE))
  attr(h, "wtp") <- 20000
  attr(h, "strategies") <- c("A", "B")
  start <- "At GBP 20,000 per QALY, the strategy with the highest net monetary benefit is "
  expect_equal(.pex_horizon_sentence(h, "GBP"),
               paste0(start, "A with time horizons up to 2 years and B from 3 years."))
  h$optimal <- rep(c(FALSE, TRUE), each = 5)
  expect_equal(.pex_horizon_sentence(h, "GBP"), paste0(start, "B at every time horizon."))
  h$optimal <- c(TRUE, FALSE, FALSE, TRUE, TRUE, FALSE, TRUE, TRUE, FALSE, FALSE)
  h$years <- h$cycle / 12
  expect_equal(.pex_horizon_sentence(h, "GBP"),
               paste0(start, "A with time horizons up to 0.0833 years, B from 0.167 to 0.25 ",
                      "years and A from 0.333 years."))
  h$optimal <- c(TRUE, FALSE, TRUE, TRUE, TRUE, FALSE, TRUE, FALSE, FALSE, FALSE)
  h$years <- h$cycle
  expect_equal(.pex_horizon_sentence(h, "GBP"),
               paste0(start, "A with time horizons up to 1 year, B at 2 years and A from 3 ",
                      "years."))
})

test_that("pex_budget_impact adds up the cohorts that start each year", {
  bia <- pex_budget_impact(pex_run(pex_test_budget()))
  expect_s3_class(bia, "pex_budget_impact")
  y <- bia$years
  expect_equal(y$year, 1:3)
  expect_equal(y$cost_current, c(100000, 90000, 82000))
  expect_equal(y$cost_new, c(120000, 119000, 119400))
  expect_equal(y$impact, c(20000, 29000, 37400))
  expect_equal(y$cumulative_impact, c(20000, 49000, 86400))
  s <- bia$by_strategy
  expect_equal(s$year, rep(1:3, each = 2))
  expect_equal(s$strategy, rep(c("A", "B"), 3))
  expect_equal(s$people_current, c(1000, 0, 100, 0, 100, 0))
  expect_equal(s$people_new, c(900, 100, 50, 50, 50, 50))
  expect_equal(s$cost_new, c(90000, 30000, 77000, 42000, 66600, 52800))
  expect_equal(s$impact, s$cost_new - s$cost_current)
  k <- bia$by_category
  expect_equal(k$category, rep(c("drug", "care"), 3))
  expect_equal(k$cost_current[k$category == "drug"], c(60000, 54000, 49200))
  expect_equal(k$cost_new[k$category == "drug"], c(79000, 81200, 83960))
  expect_equal(k$cost_new[k$category == "care"], c(41000, 37800, 35440))
  expect_equal(bia$per_person$strategy, rep(c("A", "B"), each = 3))
  expect_equal(bia$per_person$cost, c(100, 80, 64, 300, 270, 243))
  drug <- pex_budget_impact(pex_run(pex_test_budget()), categories = "drug")
  expect_equal(drug$years$cost_new, c(79000, 81200, 83960))
  expect_equal(attr(drug, "categories"), "drug")
  expect_output(print(bia), "86,400", fixed = TRUE)
})

test_that("pex_budget_impact sums the cycles of each year and shares those across a year end", {
  monthly <- pex_budget_impact(pex_run(pex_test_budget(cycle_length = 1 / 12, n_cycles = 36)))
  first_year <- 100 / 12 * 0.2 / (1 - 0.8^(1 / 12))
  expect_equal(monthly$per_person$cost[1:3], first_year * 0.8^(0:2))
  m <- pex_test_budget(cycle_length = 28 / 365.25, n_cycles = 40)
  m$parameters$value <- c(0, 0)
  four_weekly <- pex_budget_impact(pex_run(m))
  expect_equal(four_weekly$per_person$cost, c(100, 100, 100, 300, 300, 300))
})

test_that("pex_budget_impact follows each cohort from the start of the model", {
  res <- pex_run(pex_example("thr"))
  later <- data.frame(year = 1:3, strategy = "NP1", current = 0, new = c(0, 100, 0))
  bia <- pex_budget_impact(res, budget = later)
  np1 <- res$cycles$NP1$cost
  expect_equal(bia$years$cost_new, c(0, 100 * np1[1], 100 * np1[2]))
  expect_equal(bia$years$cost_current, c(0, 0, 0))
  expect_equal(bia$per_person$cost[bia$per_person$strategy == "NP1"], np1[1:3])
  three <- pex_run(pex_test_three_state())
  one <- data.frame(year = 1, strategy = "New", current = 0, new = 10)
  expect_equal(pex_budget_impact(three, budget = one)$years$cost_new,
               10 * three$cycles$New$cost[1])
})

test_that("the budget impact counts values at the start in the first year, even with longer cycles", {
  x <- unclass(pex_test_budget(cycle_length = 2, n_cycles = 5))
  x$parameters <- rbind(x$parameters, data.frame(
    name = "c_op", description = "", value = 1000, dist = "gamma", se = 200, min = NA,
    max = NA, dsa_low = NA, dsa_high = NA, source = "", unit = "", confidential = FALSE))
  m <- pex_add_start_values(.pex_as_model(x), data.frame(
    strategy = "A", state = "Alive", value = "drug", expression = "c_op"))
  res <- pex_run(m)
  expect_equal(res$cycles$A$cost[1:2], c(1200, 128))
  bia <- pex_budget_impact(res)
  pp <- bia$per_person
  expect_equal(pp$cost[pp$strategy == "A"], c(1100, 100, 64))
  plain <- pex_budget_impact(pex_run(pex_test_budget(cycle_length = 2, n_cycles = 5)))
  expect_equal(pp$cost[pp$strategy == "B"],
               plain$per_person$cost[plain$per_person$strategy == "B"])
  drug <- pex_budget_impact(res, categories = "drug")$per_person
  expect_equal(drug$cost[drug$strategy == "A"], c(1060, 60, 38.4))
  expect_equal(bia$years$cost_current, c(1100000, 210000, 184000))
  psa <- pex_run_psa(m, n_sim = 6, seed = 4)
  c_op <- unname(psa$params[, "c_op"])
  expect_gt(sd(c_op), 10)
  expect_equal(unname(psa$costs_by_year[, , "A", "drug"]), cbind(60 + c_op, 60, 38.4))
  expect_equal(unname(psa$costs_by_year[, , "A", "care"]),
               matrix(c(40, 40, 25.6), 6, 3, byrow = TRUE))
  sc <- pex_run_scenarios(pex_add_scenarios(m, data.frame(scenario = "Dearer", input = "c_op",
                                                          value = "3000")))
  sbia <- pex_budget_impact(sc)
  expect_equal(sbia$years$cost_current[sbia$years$scenario == "Base case"],
               bia$years$cost_current)
  expect_equal(sbia$years$cost_current[sbia$years$scenario == "Dearer"],
               c(3100000, 410000, 384000))
  expect_equal(sc$costs_at_start[["Dearer"]]["A", "drug"], 3000)
  expect_equal(sc$costs_at_start[["Base case"]]["B", ], c(drug = 0, care = 0))
  plain_sc <- pex_run_scenarios(pex_add_scenarios(pex_test_budget(), data.frame(
    scenario = "Riskier", input = "p_A", value = "0.3")))
  older <- plain_sc
  older$costs_at_start <- NULL
  expect_equal(pex_budget_impact(older)$years, pex_budget_impact(plain_sc)$years)
})

test_that("the HIV example's budget impact is the sum of its cohorts", {
  res <- pex_run(pex_example("hiv"))
  b <- res$model$budget
  expect_gt(nrow(b), 0)
  bia <- pex_budget_impact(res)
  years <- max(b$year)
  for (w in c("current", "new")) {
    cost <- numeric(years)
    for (k in seq_len(nrow(b))) {
      per_person <- res$cycles[[b$strategy[k]]]$cost
      for (t in b$year[k]:years) cost[t] <- cost[t] + b[[w]][k] * per_person[t - b$year[k] + 1]
    }
    expect_equal(bia$years[[paste0("cost_", w)]], cost)
  }
})

test_that("pex_budget_impact explains what it cannot compute", {
  res <- pex_run(pex_test_budget())
  expect_error(pex_budget_impact(res$summary), "'results' must come from pex_run()",
               fixed = TRUE)
  expect_error(pex_budget_impact(pex_run(pex_test_three_state())),
               "the model has no budget table", fixed = TRUE)
  bad <- data.frame(year = c(0, 1), strategy = c("A", "Z"), current = 1, new = 1)
  expect_error(pex_budget_impact(res, budget = bad),
               paste0("row 1: the year must be a whole number of at least 1; row 2: 'Z' is ",
                      "not a strategy of the model"), fixed = TRUE)
  long <- data.frame(year = 11, strategy = "A", current = 1, new = 1)
  expect_error(pex_budget_impact(res, budget = long),
               "the budget runs for 11 years, longer than the time horizon of 10 years",
               fixed = TRUE)
  expect_error(pex_budget_impact(res, categories = "drugs"),
               "'drugs' is not a cost category of the model", fixed = TRUE)
})

test_that("pex_budget_impact says when the model has no cost categories", {
  m <- pex_test_budget()
  m$cost_categories <- m$cost_categories[0, ]
  m$state_values <- m$state_values[m$state_values$value == "utility", ]
  expect_error(pex_budget_impact(suppressWarnings(pex_run(m))),
               "the model has no cost categories, so all its costs are zero", fixed = TRUE)
})

test_that("pex_budget_impact gives each year's life years, QALYs and people in each state", {
  res <- pex_run(pex_example("hiv"))
  bia <- pex_budget_impact(res)
  mono <- res$cycles$Monotherapy
  expect_equal(bia$outcomes$ly_current[1], 1000 * mono$ly[1])
  expect_equal(bia$outcomes$qaly_current[2], 1000 * mono$qaly[2] + 250 * mono$qaly[1])
  expect_equal(bia$outcomes$ly_difference, bia$outcomes$ly_new - bia$outcomes$ly_current)
  tr <- res$trace$Monotherapy
  expect_equal(bia$states$people_current[bia$states$year == 2],
               unname(1000 * tr[3, ] + 250 * tr[2, ]))
  b <- res$model$budget
  expect_equal(unname(c(tapply(bia$states$people_new, bia$states$year, sum))),
               cumsum(unname(c(tapply(b$new, b$year, sum)))))
  expect_null(pex_budget_impact(pex_run_psa(res$model, n_sim = 20, seed = 1))$outcomes)
})

test_that("pex_set_budget fills the budget table from eligible people and market shares", {
  m <- pex_set_budget(pex_example("hiv"), eligible = c(1000, 250), current = c(Monotherapy = 1),
                      new = rbind(c(Monotherapy = 0.75, Combination = 0.25), c(0.5, 0.5)))
  expect_equal(m$budget$strategy, rep(c("Monotherapy", "Combination"), 2))
  expect_equal(m$budget$current, c(1000, 0, 250, 0))
  expect_equal(m$budget$new, c(750, 250, 125, 125))
  expect_error(pex_set_budget(m, 100, c(Monotherapy = 80, Combination = 20), c(Monotherapy = 1)),
               "fractions from 0 to 1")
  expect_error(pex_set_budget(m, 100, c(Monotherapy = 0.5), c(Monotherapy = 1)), "add up to 0.5")
  expect_error(pex_set_budget(m, 100, c(Other = 1), c(Monotherapy = 1)),
               "'Other' in 'current' is not a strategy")
  expect_error(pex_set_budget(m, 1:3, c(Monotherapy = 1),
                              rbind(c(Monotherapy = 1), c(Monotherapy = 1))), "'new' gives 2 years")
})

test_that("pex_budget_impact applies price changes from a year of the budget on", {
  m <- pex_test_budget()
  m$price_changes <- data.frame(strategy = "B", category = "drug", year = c(2, 3),
                                multiplier = c(0.5, 1))
  res <- pex_run(m)
  bia <- pex_budget_impact(res)
  expect_equal(bia$years$cost_current, c(100000, 90000, 82000))
  expect_equal(bia$years$cost_new, c(120000, 101500, 119400))
  expect_equal(bia$per_person$cost, c(100, 80, 64, 300, 270, 243))
  expect_equal(pex_budget_impact(res, price_changes = m$price_changes[1, ])$years$cost_new,
               c(120000, 101500, 97400))
  expect_equal(pex_budget_impact(res, categories = "care")$years$cost_new,
               pex_budget_impact(pex_run(pex_test_budget()), categories = "care")$years$cost_new)
  m$price_changes$multiplier[2] <- -1
  expect_error(pex_budget_impact(pex_run(m)), "the multiplier cannot be negative")
  expect_true(any(pex_validate(m)$section == "Price changes"))
})

test_that("pex_budget_impact follows the people already in a state from that state", {
  m <- pex_example("hiv")
  m$budget_prevalent <- data.frame(strategy = c("Monotherapy", "Monotherapy", "Combination"),
                                   state = c("CD4 below 200", "AIDS", "CD4 below 200"),
                                   current = c(300, 100, 0), new = c(150, 100, 150))
  bia <- pex_budget_impact(pex_run(m))
  base <- pex_budget_impact(pex_run(pex_example("hiv")))
  # The same people as the year 1 starters of a model that starts in the state.
  starting_in <- function(state, current, new) {
    s <- pex_example("hiv")
    s$initial_shares <- data.frame(strategy = c("Monotherapy", "Combination"), state = state,
                                   expression = "1")
    s$budget <- data.frame(year = rep(1:5, each = 2),
                           strategy = rep(c("Monotherapy", "Combination"), 5),
                           current = c(current, rep(0, 8)), new = c(new, rep(0, 8)))
    pex_budget_impact(pex_run(s))
  }
  in_b <- starting_in("CD4 below 200", c(300, 0), c(150, 150))
  in_c <- starting_in("AIDS", c(100, 0), c(100, 0))
  expect_equal(bia$prevalent$cost_current, in_b$years$cost_current + in_c$years$cost_current)
  expect_equal(bia$prevalent$impact, in_b$years$impact + in_c$years$impact)
  expect_equal(bia$years$cost_new, base$years$cost_new + bia$prevalent$cost_new)
  expect_equal(bia$outcomes$qaly_new,
               base$outcomes$qaly_new + in_b$outcomes$qaly_new + in_c$outcomes$qaly_new)
  expect_equal(bia$states$people_current, base$states$people_current +
                 in_b$states$people_current + in_c$states$people_current)
  expect_output(print(bia), "people already in a state at the start", fixed = TRUE)
  expect_error(pex_budget_impact(pex_run_psa(m, n_sim = 20, seed = 1)),
               "counted only in the budget impact of a base case", fixed = TRUE)
  m$budget_prevalent$state[3] <- "Death"
  expect_error(pex_budget_impact(pex_run(m)), "no one is already in 'Death', a state of death",
               fixed = TRUE)
  expect_true(any(pex_validate(m)$section == "People already in a state"))
  psm <- pex_example("cancer_psm")
  psm$budget <- data.frame(year = 1, strategy = psm$strategies$name[1], current = 10, new = 10)
  psm$budget_prevalent <- data.frame(strategy = psm$strategies$name[1],
                                     state = psm$states$name[2], current = 10, new = 10)
  expect_error(pex_budget_impact(pex_run(psm)), "counted only in Markov models", fixed = TRUE)
})

test_that("pex_budget_impact gives the budget impact of each scenario of the budget table", {
  m <- pex_test_budget()
  m$budget_scenarios <- data.frame(scenario = c("Faster", "Faster", "Later"), year = c(1, 1, 4),
                                   strategy = c("A", "B", "B"), current = c(1000, 0, 0),
                                   new = c(500, 500, 10))
  bia <- pex_budget_impact(pex_run(m))
  sc <- bia$scenarios
  expect_s3_class(sc, "pex_budget_scenarios")
  expect_equal(sc$totals$scenario, c("Base case", "Faster", "Later"))
  faster <- sc$years[sc$years$scenario == "Faster", ]
  expect_equal(faster$cost_new, c(200000, 195000, 191000))
  expect_equal(faster$impact, c(100000, 105000, 109000))
  expect_equal(sc$totals$change[2], 314000 - 86400)
  expect_true(is.na(sc$totals$total_impact[3]))
  expect_match(.pex_budget_scenarios_notes(sc), "Scenario 'Later'", fixed = TRUE)
  expect_match(pex_validate(m)$message[pex_validate(m)$section == "Budget scenarios"],
               "after the last year of the budget table (3)", fixed = TRUE)
  expect_output(print(bia), "Budget impact of each scenario of the budget table", fixed = TRUE)
  expect_null(pex_budget_impact(pex_run(pex_test_budget()))$scenarios)
  set <- pex_set_budget(m, 100, c(A = 1), c(A = 0.5, B = 0.5), scenario = "Faster")
  expect_equal(set$budget, m$budget)
  expect_equal(set$budget_scenarios$scenario, c("Later", "Faster", "Faster"))
  expect_equal(set$budget_scenarios$new, c(10, 50, 50))
})

test_that("pex_budget_impact of a PSA gives the budget impact of each sample", {
  m <- pex_test_budget_psa()
  psa <- pex_run_psa(m, n_sim = 40, seed = 3)
  expect_identical(dim(psa$costs_by_year), c(40L, 3L, 2L, 2L))
  expect_identical(dimnames(psa$costs_by_year)[3:4], list(c("A", "B"), c("drug", "care")))
  bia <- pex_budget_impact(psa)
  expect_s3_class(bia, "pex_budget_impact")
  expect_identical(attr(bia, "n_sim"), 40L)
  expect_null(attr(bia, "scenario"))
  # Costs per person in year y: 100 (1 - p_A)^(y - 1) with A and
  # (c_B + 50) (1 - p_B)^(y - 1) with B, counted at the start of each year.
  p <- psa$params
  alive_a <- outer(1 - p[, "p_A"], 0:2, `^`)
  alive_b <- outer(1 - p[, "p_B"], 0:2, `^`)
  a <- 100 * alive_a
  b <- (p[, "c_B"] + 50) * alive_b
  cost <- function(n_a, n_b, a, b) {
    out <- matrix(0, 40, 3)
    for (t in 1:3) for (x in seq_len(t)) {
      out[, t] <- out[, t] + n_a[x] * a[, t - x + 1] + n_b[x] * b[, t - x + 1]
    }
    out
  }
  current <- cost(c(1000, 100, 100), c(0, 0, 0), a, b)
  new <- cost(c(900, 50, 50), c(100, 50, 50), a, b)
  impact <- new - current
  cumulative <- t(apply(impact, 1, cumsum))
  expect_true(any(impact < 0) && any(impact > 0))
  s <- bia$samples
  expect_named(s, c("sample", "year", "cost_current", "cost_new", "impact", "cumulative_impact"))
  expect_equal(s$sample, rep(1:40, each = 3))
  expect_equal(s$year, rep(1:3, 40))
  expect_equal(s$cost_current, as.vector(t(current)))
  expect_equal(s$cost_new, as.vector(t(new)))
  expect_equal(s$impact, as.vector(t(impact)))
  expect_equal(s$cumulative_impact, as.vector(t(cumulative)))
  y <- bia$years
  quantiles <- function(x, prob) apply(x, 2, stats::quantile, prob, names = FALSE)
  expect_named(y, c("year", "cost_current", "cost_new", "impact", "cumulative_impact",
                    "impact_lower", "impact_upper", "cumulative_lower", "cumulative_upper",
                    "prob_increase"))
  expect_equal(y$cost_current, colMeans(current))
  expect_equal(y$cost_new, colMeans(new))
  expect_equal(y$impact, colMeans(impact))
  expect_equal(y$cumulative_impact, colMeans(cumulative))
  expect_equal(y$impact_lower, quantiles(impact, 0.025))
  expect_equal(y$impact_upper, quantiles(impact, 0.975))
  expect_equal(y$cumulative_lower, quantiles(cumulative, 0.025))
  expect_equal(y$cumulative_upper, quantiles(cumulative, 0.975))
  expect_equal(y$prob_increase, colMeans(impact > 0))
  expect_equal(bia$per_person$cost, c(colMeans(a), colMeans(b)))
  st <- bia$by_strategy
  expect_equal(st$cost_new[st$strategy == "B"], colMeans(cost(c(0, 0, 0), c(100, 50, 50), a, b)))
  expect_equal(unname(rowsum(st$cost_new, st$year)[, 1]), y$cost_new)
  k <- bia$by_category
  drug_a <- 60 * alive_a
  drug_b <- p[, "c_B"] * alive_b
  expect_equal(k$cost_new[k$category == "drug"],
               colMeans(cost(c(900, 50, 50), c(100, 50, 50), drug_a, drug_b)))
  drug <- pex_budget_impact(psa, categories = "drug")
  expect_equal(drug$per_person$cost, c(colMeans(drug_a), colMeans(drug_b)))
  drug_impact <- cost(c(900, 50, 50), c(100, 50, 50), drug_a, drug_b) -
    cost(c(1000, 100, 100), c(0, 0, 0), drug_a, drug_b)
  expect_equal(drug$samples$impact, as.vector(t(drug_impact)))
  expect_equal(drug$years$prob_increase, colMeans(drug_impact > 0))
  expect_equal(attr(drug, "categories"), "drug")
  expect_output(print(bia), "means over 40 PSA samples, with 95% intervals", fixed = TRUE)
  expect_output(print(bia), "Probability the new mix costs more", fixed = TRUE)
  expect_output(print(bia), paste0(.pex_fmt(y$impact[1], 0), " (",
                                   .pex_fmt(y$impact_lower[1], 0), " to ",
                                   .pex_fmt(y$impact_upper[1], 0), ")"), fixed = TRUE)
})

test_that("each PSA sample's yearly costs are those of the base case at its values", {
  thr <- pex_add_budget(pex_example("thr"), data.frame(
    year = rep(1:4, each = 2), strategy = c("Standard", "NP1"),
    current = c(500, 0, 400, 0, 300, 0, 200, 0), new = c(300, 200, 200, 200, 100, 200, 0, 200)))
  psm <- pex_add_budget(pex_example("cancer_psm"), data.frame(
    year = c(1, 1, 2, 2), strategy = c("Standard care", "New drug"),
    current = c(100, 0, 100, 0), new = c(60, 40, 40, 60)))
  for (m in list(pex_example("hiv"), thr, psm)) {
    psa <- pex_run_psa(m, n_sim = 12, seed = 5)
    kept <- psa$costs_by_year
    expect_identical(dim(kept)[2L], as.integer(max(m$budget$year)))
    bia <- pex_budget_impact(psa)
    for (i in c(1L, 7L, 12L)) {
      x <- m
      x$parameters$value <- unname(psa$params[i, x$parameters$name])
      res <- suppressWarnings(pex_run(x))
      for (k in x$strategies$name) {
        for (ct in x$cost_categories$name) {
          pp <- pex_budget_impact(res, categories = ct)$per_person
          expect_equal(unname(kept[i, , k, ct]), pp$cost[pp$strategy == k], tolerance = 1e-12)
        }
      }
      base <- pex_budget_impact(res)$years
      s <- bia$samples[bia$samples$sample == i, ]
      expect_equal(s$cost_current, base$cost_current, tolerance = 1e-12)
      expect_equal(s$cost_new, base$cost_new, tolerance = 1e-12)
      expect_equal(s$cumulative_impact, base$cumulative_impact, tolerance = 1e-12)
    }
  }
})

test_that("a PSA keeps the yearly costs of a budget only when it can compute them", {
  m <- pex_test_budget_psa()
  psa <- pex_run_psa(m, n_sim = 20, seed = 2)
  none <- pex_run_psa(pex_add_budget(m, m$budget[0, ]), n_sim = 20, seed = 2)
  expect_null(none$costs_by_year)
  for (f in c("params", "cost", "qaly", "ly", "cost_undisc", "qaly_undisc", "ly_undisc")) {
    expect_identical(none[[f]], psa[[f]])
  }
  expect_error(pex_budget_impact(none), "the model has no budget table", fixed = TRUE)
  expect_error(pex_budget_impact(none, budget = m$budget),
               paste0("the PSA kept no yearly costs, as the model had no budget table it ",
                      "could use when the PSA ran. Run the PSA again"), fixed = TRUE)
  longer <- rbind(m$budget, data.frame(year = 4, strategy = "A", current = 10, new = 10))
  expect_error(pex_budget_impact(psa, budget = longer),
               paste0("the PSA kept the costs of the first 3 years after starting, the years ",
                      "of the budget table when it ran, and this budget runs for 4 years. Run ",
                      "the PSA again"), fixed = TRUE)
  first <- m$budget[m$budget$year <= 2, ]
  expect_equal(pex_budget_impact(psa, budget = first)$samples$impact,
               pex_budget_impact(psa)$samples$impact[rep(c(TRUE, TRUE, FALSE), 20)])
  expect_identical(pex_run_psa(m, n_sim = 20, seed = 2, chunk_size = 7)$costs_by_year,
                   psa$costs_by_year)
  short <- pex_add_scenarios(m, data.frame(scenario = c("Short", "Rate"),
                                           input = c("time_horizon", "discount_costs"),
                                           value = c("2", "0.1")))
  short_psa <- pex_run_psa(short, n_sim = 20, seed = 2, scenario = "Short")
  expect_null(short_psa$costs_by_year)
  expect_error(pex_budget_impact(short_psa),
               paste0("the budget runs for 3 years, longer than the time horizon of 2 years in ",
                      "scenario 'Short'"), fixed = TRUE)
  rate_psa <- pex_run_psa(short, n_sim = 20, seed = 2, scenario = "Rate")
  expect_identical(rate_psa$costs_by_year, psa$costs_by_year)
  expect_identical(attr(pex_budget_impact(rate_psa), "scenario"), "Rate")
  des <- structure(list(model = pex_test_des()), class = "pex_psa")
  expect_error(pex_budget_impact(des), "not available for patient-level simulations",
               fixed = TRUE)
  expect_error(pex_budget_impact(psa$cost), "'results' must come from pex_run() or pex_run_psa()",
               fixed = TRUE)
})

test_that("the engine's chunks of runs keep each run's yearly costs", {
  m <- pex_add_budget(pex_example("sick_sicker_time"), data.frame(
    year = c(1, 1, 2, 2), strategy = c("SoC", "AB"), current = c(100, 0, 100, 0),
    new = c(50, 50, 50, 50)))
  prep <- .pex_prepare(m)
  pm <- pex_sample_parameters(m, 5, seed = 1)
  whole <- .pex_engine(prep, pm, budget_years = 2L)
  parts <- .pex_engine(prep, pm, budget_years = 2L, max_cells = 1)
  expect_identical(dim(whole$cat_years), c(5L, 2L, 4L, 1L))
  expect_identical(parts$cat_years, whole$cat_years)
  expect_identical(parts$cost_undisc, whole$cost_undisc)
  expect_null(.pex_engine(prep, pm)$cat_years)
})

test_that("pex_budget_impact gives each scenario's budget impact from the scenario's own model", {
  hiv <- pex_example("hiv")
  m <- pex_add_scenarios(hiv, rbind(hiv$scenarios, data.frame(
    scenario = c("Three years", "Start"), input = c("time_horizon", "correction"),
    value = c("3", "start"))))
  sc <- pex_run_scenarios(m)
  bia <- pex_budget_impact(sc)
  expect_s3_class(bia, "pex_budget_scenarios")
  labels <- c("Base case", unique(m$scenarios$scenario))
  expect_identical(bia$totals$scenario, labels)
  expect_identical(bia$years$scenario, rep(labels, each = 5))
  own <- function(s, ...) {
    x <- if (s == "Base case") m else pex_apply_scenario(m, s)
    pex_budget_impact(pex_run(x), ...)$years
  }
  computed <- setdiff(labels, "Three years")
  for (s in computed) {
    expect_equal(as.list(bia$years[bia$years$scenario == s, -1L]), as.list(own(s)))
  }
  t <- bia$totals
  expect_equal(t$total_impact[t$scenario %in% computed],
               vapply(computed, \(s) sum(own(s)$impact), 1, USE.NAMES = FALSE))
  expect_equal(t$change, t$total_impact - t$total_impact[1])
  expect_equal(t$change[t$scenario %in% c("Time horizon 10 years", "Discount rates 3.5%")],
               c(0, 0))
  expect_gt(t$change[t$scenario == "Lamivudine for 3 years"], 0)
  expect_true(abs(t$change[t$scenario == "Start"]) > 0)
  short <- t$scenario == "Three years"
  expect_identical(t$note[short],
                   "the budget runs for 5 years, longer than the time horizon of 3 years")
  expect_true(all(is.na(t$note[!short])))
  expect_true(is.na(t$total_impact[short]) && is.na(t$change[short]))
  expect_true(all(is.na(unlist(bia$years[bia$years$scenario == "Three years", -(1:2)]))))
  expect_identical(attr(bia, "categories"), m$cost_categories$name)
  expect_identical(attr(bia, "currency"), m$settings$currency)
  expect_identical(attr(bia, "strategies"), m$strategies$name)
  ct <- m$cost_categories$name[2]
  one <- pex_budget_impact(sc, categories = ct)
  expect_identical(attr(one, "categories"), ct)
  expect_equal(as.list(one$years[one$years$scenario == "Start", -1L]),
               as.list(own("Start", categories = ct)))
  two <- m$budget[m$budget$year <= 2, ]
  shorter <- pex_budget_impact(sc, budget = two)
  expect_false(anyNA(shorter$totals$total_impact))
  expect_equal(as.list(shorter$years[shorter$years$scenario == "Three years", -1L]),
               as.list(own("Three years", budget = two)))
})

test_that("pex_add_discount_scenarios adds a scenario per discount rate", {
  m <- pex_example("thr")
  out <- pex_add_discount_scenarios(m)
  added <- out$scenarios[!out$scenarios$scenario %in% m$scenarios$scenario, ]
  expect_equal(added$scenario, rep(c("Discounting at 1.5%", "No discounting"), each = 2))
  expect_equal(added$input, rep(c("discount_costs", "discount_effects"), 2))
  expect_equal(added$value, c("0.015", "0.015", "0", "0"))
  expect_identical(pex_add_discount_scenarios(out), out)
  undiscounted <- m
  undiscounted$settings$discount_costs <- 0
  undiscounted$settings$discount_effects <- 0
  runs <- pex_run_scenarios(out)$runs
  expect_equal(runs$cost[runs$scenario == "No discounting"],
               summary(pex_run(undiscounted))$results$cost)
  same <- pex_add_discount_scenarios(pex_example("sick_sicker"), c(0.03, 0.05))
  expect_equal(unique(same$scenarios$scenario[same$scenarios$value == "0.05"]),
               "Discounting at 5%")
  expect_false("Discounting at 3%" %in% same$scenarios$scenario)
  expect_error(pex_add_discount_scenarios(m, 1.5), "below 1")
  expect_error(pex_add_discount_scenarios(pex_example("diet_tree")), "no time")
})

test_that("pex_run_scenarios keeps each run's costs per cycle", {
  m <- pex_add_scenarios(pex_test_budget(), data.frame(
    scenario = c("Short", "Riskier"), input = c("time_horizon", "p_A"), value = c("4", "0.3")))
  sc <- pex_run_scenarios(m)
  kept <- sc$costs_by_cycle
  expect_named(kept, c("Base case", "Short", "Riskier"))
  for (s in names(kept)) {
    res <- pex_run(if (s == "Base case") m else pex_apply_scenario(m, s))
    cc <- res$cycles_by_category
    expect_identical(dimnames(kept[[s]]), list(NULL, c("A", "B"), c("drug", "care")))
    expect_equal(dim(kept[[s]])[1L], res$model$settings$n_cycles)
    for (k in c("A", "B")) {
      for (ct in c("drug", "care")) {
        expect_equal(kept[[s]][, k, ct], cc$cost[cc$strategy == k & cc$category == ct])
      }
    }
  }
  des <- pex_add_scenarios(pex_test_des(), data.frame(scenario = "Rate",
                                                      input = "discount_costs", value = "0.03"))
  expect_null(pex_run_scenarios(des)$costs_by_cycle)
})

test_that("pex_budget_impact explains what it cannot compute for scenarios", {
  m <- pex_add_scenarios(pex_test_budget(), data.frame(scenario = "Riskier", input = "p_A",
                                                       value = "0.3"))
  sc <- pex_run_scenarios(m)
  short <- pex_run_scenarios(pex_add_scenarios(pex_test_budget(n_cycles = 2), m$scenarios))
  expect_error(pex_budget_impact(short),
               "the budget runs for 3 years, longer than the time horizon of 2 years",
               fixed = TRUE)
  old <- sc
  old$costs_by_cycle <- NULL
  expect_error(pex_budget_impact(old),
               paste0("the scenario analysis has no costs per cycle, as an earlier version of ",
                      "PExEasy ran it. Run it again to see the budget impact of each scenario."),
               fixed = TRUE)
  none <- pex_run_scenarios(pex_add_budget(m, m$budget[0, ]))
  expect_error(pex_budget_impact(none), "the model has no budget table", fixed = TRUE)
  expect_equal(pex_budget_impact(none, budget = m$budget)$years,
               pex_budget_impact(sc)$years)
  expect_error(pex_budget_impact(sc, categories = "drugs"),
               "'drugs' is not a cost category of the model", fixed = TRUE)
  des <- structure(list(model = pex_test_des()), class = "pex_scenarios")
  expect_error(pex_budget_impact(des), "not available for patient-level simulations",
               fixed = TRUE)
  expect_error(pex_budget_impact(sc$runs),
               paste0("'results' must come from pex_run() or pex_run_psa(), or be a scenario ",
                      "analysis from pex_run_scenarios()."), fixed = TRUE)
})

test_that("print shows the budget impact of each scenario by year", {
  m <- pex_add_scenarios(pex_test_budget(), data.frame(
    scenario = c("Riskier", "Short"), input = c("p_A", "time_horizon"), value = c("0.3", "2")))
  bia <- pex_budget_impact(pex_run_scenarios(m))
  expect_equal(bia$totals$total_impact, c(86400, 89400, NA))
  expect_equal(bia$years$impact[4:6], c(20000, 30000, 39400))
  out <- capture.output(expect_invisible(print(bia)))
  expect_identical(out[1], "Budget impact of each scenario, undiscounted (GBP)")
  expect_match(out[2], "^ *Scenario +Year 1 +Year 2 +Year 3 +Total +Change from the base case$")
  expect_match(out[3], "^ *Base case +20,000 +29,000 +37,400 +86,400 +0$")
  expect_match(out[4], "^ *Riskier +20,000 +30,000 +39,400 +89,400 +3,000$")
  expect_match(out[5], "^ *Short +- +- +- +- +-$")
  expect_identical(out[6], "Cost categories: drug, care")
  expect_identical(out[7], "Not computed:")
  expect_identical(out[8], paste0("  - Scenario 'Short': the budget runs for 3 years, longer ",
                                  "than the time horizon of 2 years."))
  expect_length(out, 8)
})

test_that("pex_by_state tabulates an outcome by health state", {
  res <- pex_run(pex_example("sick_sicker"))
  tab <- pex_by_state(res)
  states <- res$model$states$name
  rows <- seq_along(states)
  expect_named(tab, c("state", "SoC", "A", "B", "AB", "A vs SoC", "B vs SoC", "AB vs SoC"))
  expect_equal(tab$state, c(states, "Total"))
  expect_equal(unlist(tab[nrow(tab), c("SoC", "A", "B", "AB")], use.names = FALSE),
               res$summary$qaly, tolerance = 1e-10)
  b <- res$by_state[res$by_state$strategy == "B", ]
  soc <- res$by_state[res$by_state$strategy == "SoC", ]
  expect_equal(tab$B[rows], b$qaly)
  expect_equal(tab$`B vs SoC`[rows], b$qaly - soc$qaly)
  expect_equal(tab$`B vs SoC`[nrow(tab)], sum(b$qaly - soc$qaly))
  expect_equal(attr(tab, "outcome"), "qaly")
  expect_equal(attr(tab, "comparator"), "SoC")
  expect_true(attr(tab, "discounted"))
  undisc <- pex_by_state(res, "cost", comparator = "B", discounted = FALSE)
  expect_named(undisc, c("state", "SoC", "A", "B", "AB", "SoC vs B", "A vs B", "AB vs B"))
  expect_equal(undisc$SoC[nrow(undisc)], res$summary$cost_undisc[1], tolerance = 1e-10)
  expect_equal(undisc$`A vs B`[rows],
               res$by_state$cost_undisc[res$by_state$strategy == "A"] - b$cost_undisc)
  expect_false(attr(undisc, "discounted"))
  one <- pex_by_state(pex_run(pex_test_two_state()), "ly")
  expect_named(one, c("state", "Base"))
  expect_error(pex_by_state(pex_example("hiv")), "pex_run")
  expect_error(pex_by_state(res, comparator = "Nope"), "Nope")
  expect_error(pex_by_state(res, "icer"), "qaly")
  old <- res
  old$by_state <- NULL
  expect_error(pex_by_state(old), "again")
})

test_that("pex_by_state gives each state's share of the absolute increments", {
  res <- pex_run(pex_example("sick_sicker"))
  tab <- pex_by_state(res, shares = TRUE)
  expect_named(tab[1:7], c("state", "SoC", "A", "B", "AB", "A vs SoC",
                           "A vs SoC, % of absolute increment"))
  d <- abs(tab$`A vs SoC`[-nrow(tab)])
  expect_equal(tab$`A vs SoC, % of absolute increment`, c(100 * d / sum(d), 100))
  expect_true(attr(tab, "shares"))
  expect_identical(ncol(pex_by_state(pex_run(pex_test_two_state()), shares = TRUE)), 2L)
  expect_error(pex_by_state(res, shares = NA), "'shares'")
})

test_that("pex_by_state keeps column names unique", {
  res <- pex_run(pex_test_three_state())
  res$model$strategies$name <- c("Old", "state")
  expect_named(pex_by_state(res), c("state", "Old", "state.1", "state vs Old"))
})

test_that("pex_survival_summary gives exact medians and means of straight-line curves", {
  m <- pex_test_psm(pex_settings(n_cycles = 10, discount_costs = 0, discount_effects = 0))
  m$curves$expression <- ifelse(m$curves$state == "PF", "1 - time / 10", "1 - time / 20")
  res <- pex_run(m)
  s <- pex_survival_summary(res)
  expect_named(s, c("curve", "strategy", "median", "mean", "at_end"))
  expect_equal(s$curve, rep(c("PF", "Alive (overall survival)"), each = 2))
  expect_equal(s$strategy, rep(c("A", "B"), 2))
  expect_equal(s$median, c(5, 5, 10, 10))
  expect_equal(s$mean, c(5, 5, 7.5, 7.5))
  expect_equal(s$at_end, c(0, 0, 0.5, 0.5))
  expect_equal(s$mean[3:4], res$summary$ly_undisc)
  m$settings$correction <- "start"
  s <- pex_survival_summary(pex_run(m))
  expect_equal(s$mean, c(5.5, 5.5, 7.75, 7.75))
})

test_that("pex_survival_summary solves a partitioned survival model's medians from its curves", {
  m <- pex_test_psm(pex_settings(n_cycles = 20, discount_costs = 0, discount_effects = 0))
  m$curves$expression <- ifelse(m$curves$state == "PF", "surv_weibull(time, 1.5, 2)",
                                "surv_weibull(time, 1.2, 5)")
  s <- pex_survival_summary(pex_run(m))
  expect_equal(s$median, rep(c(2 * log(2)^(1 / 1.5), 5 * log(2)^(1 / 1.2)), each = 2),
               tolerance = 1e-8)
  m$curves$expression[m$curves$state == "PF"] <-
    "surv_from_tp(tp_weibull(time, cycle_length, 1.5, 2))"
  res <- pex_run(m)
  cv <- .pex_survival_curves(res, "test")$A
  expect_equal(pex_survival_summary(res)$median[1L], .pex_median_time(cv$PF, cv$time))
  expect_equal(pex_survival_summary(res)$median[3L], 5 * log(2)^(1 / 1.2), tolerance = 1e-8)
})

test_that("pex_survival_summary gives overall survival of a Markov model", {
  res <- pex_run(pex_test_two_state(p = "0.2", n_cycles = 10))
  s <- pex_survival_summary(res)
  expect_equal(s$curve, "Alive (overall survival)")
  expect_equal(s$median, 3 + 0.012 / 0.1024)
  expect_equal(s$mean, res$summary$ly_undisc)
  expect_equal(s$at_end, 0.8^10)
  expect_true(is.na(pex_survival_summary(pex_run(pex_test_two_state(p = "0.01", n_cycles = 10)))$median))
  expect_error(pex_survival_summary(pex_test_two_state()), "pex_run")
})

test_that("pex_survival_summary names each curve after the states it covers", {
  m <- pex_model(
    type = "psm", settings = pex_settings(n_cycles = 3), strategies = "S",
    states = data.frame(name = c("A", "B", "C", "Dead"), dead = c(FALSE, FALSE, FALSE, TRUE)),
    curves = data.frame(state = c("A", "B", "C"),
                        expression = c("surv_exponential(time, 0.5)",
                                       "surv_exponential(time, 0.3)",
                                       "surv_exponential(time, 0.1)")))
  expect_equal(pex_survival_summary(pex_run(m))$curve,
               c("A", "A or B", "Alive (overall survival)"))
})

test_that("pex_compare_observed gives the largest difference from the observed survival", {
  m <- pex_add_observed(pex_test_psm(), data.frame(
    strategy = c("A", "A", "A", "A", "B", "B", "B"),
    curve = c("PF", "PF", "PF", "Overall survival", "PD", "PF", "Dead"),
    time = c(1, 0.5, 4, 2, 1.5, 0, 1), survival = c(0.7, 0.85, 0.2, 0.85, 0.9, 1, 0.5)))
  cmp <- pex_compare_observed(pex_run(m))
  expect_named(cmp, c("curve", "strategy", "points", "last_time", "largest_difference",
                      "at_time"))
  expect_equal(cmp$curve, rep(c("PF", "Alive (overall survival)"), each = 2))
  expect_equal(cmp$strategy, c("A", "B", "A", "B"))
  expect_equal(cmp$points, c(2, 1, 1, 1))
  expect_equal(cmp$last_time, c(4, 0, 2, 1.5))
  expect_equal(cmp$largest_difference,
               c(exp(-0.3) - 0.7, 0, exp(-0.2) - 0.85, (exp(-0.1) + exp(-0.2)) / 2 - 0.9))
  expect_equal(cmp$at_time, c(1, 0, 2, 1.5))

  late <- pex_add_observed(pex_test_psm(), data.frame(
    strategy = c("B", "B", "A"), curve = "", time = c(3, 5, 5), survival = c(0.75, 0.5, 0.5)))
  cmp <- pex_compare_observed(pex_run(late))
  expect_equal(cmp$strategy, c("A", "B"))
  expect_equal(cmp$points, c(0, 1))
  expect_equal(cmp$last_time, c(5, 5))
  expect_equal(cmp$largest_difference, c(NA, exp(-0.3) - 0.75))
  expect_equal(cmp$at_time, c(NA, 3))

  res <- pex_run(pex_add_observed(pex_test_three_state(), data.frame(
    strategy = "New", curve = "", time = 5, survival = 0.6)))
  expect_equal(pex_compare_observed(res)$largest_difference,
               unname(1 - res$trace$New[6, "Dead"] - 0.6))
  none <- pex_compare_observed(pex_run(pex_test_psm()))
  expect_equal(nrow(none), 0)
  expect_named(none, names(cmp))
  expect_error(pex_compare_observed(pex_test_psm()), "pex_run")
})

test_that("pex_se_from_ci gives the standard error of each distribution", {
  hiv <- pex_example("hiv")$parameters
  expect_equal(pex_se_from_ci(0.365, 0.710, "lognormal"), hiv$se[hiv$name == "rr_comb"])
  z <- stats::qnorm(0.975)
  expect_equal(pex_se_from_ci(1, 3, "normal"), 1 / z)
  expect_equal(pex_se_from_ci(0.79, 0.91, "beta"), 0.12 / (2 * z))
  expect_equal(pex_se_from_ci(1, 3, "gamma", level = 0.9), 1 / stats::qnorm(0.95))
  expect_equal(pex_se_from_ci(c(1, 2), c(3, 6), "normal"), c(1, 2) / z)
  expect_error(pex_se_from_ci(1, 3), "dist")
  expect_error(pex_se_from_ci(1, 3, "weibull"), "lognormal")
  expect_error(pex_se_from_ci(3, 1, "normal"), "lower")
  expect_error(pex_se_from_ci(1, NA, "normal"), "lower")
  expect_error(pex_se_from_ci(c(1, 2), 3, "normal"), "same length")
  expect_error(pex_se_from_ci(0, 2, "lognormal"), "greater than 0")
  expect_error(pex_se_from_ci(0.5, 1.2, "beta"), "between 0 and 1")
  expect_error(pex_se_from_ci(-1, 2, "gamma"), "0 or more")
  expect_error(pex_se_from_ci(1, 3, "normal", level = 95), "level")
})

test_that("pex_se_from_ci fits a beta or gamma standard error to both limits", {
  miss <- function(se) {
    q <- .pex_quantile(list(value = 2756, dist = "gamma", se = se), c(0.025, 0.975))
    sum((q - c(1500, 4500))^2)
  }
  fit <- pex_se_from_ci(1500, 4500, "gamma", value = 2756)
  expect_lt(miss(fit), miss(pex_se_from_ci(1500, 4500, "gamma")))
  expect_lt(miss(fit), miss(fit * 1.001))
  expect_lt(miss(fit), miss(fit * 0.999))
  expect_length(pex_se_from_ci(c(0.79, 0.6), c(0.91, 0.8), "beta", value = c(0.85, 0.7)), 2L)
  expect_identical(pex_se_from_ci(0.4, 0.7, "lognormal", value = 0.5),
                   pex_se_from_ci(0.4, 0.7, "lognormal"))
  expect_error(pex_se_from_ci(0.1, 0.2, "beta", value = 1.2), "between 0 and 1")
  expect_error(pex_se_from_ci(1, 2, "gamma", value = c(1, 2, 3)), "one for all intervals")
})

test_that("parameter sampling is reproducible and recovers the moments", {
  m <- pex_test_three_state()
  s1 <- pex_sample_parameters(m, n_sim = 5, seed = 42)
  s2 <- pex_sample_parameters(m, n_sim = 5, seed = 42)
  s3 <- pex_sample_parameters(m, n_sim = 5, seed = 43)
  expect_identical(s1, s2)
  expect_false(identical(s1, s3))
  expect_equal(colnames(s1), m$parameters$name)
  expect_equal(unname(s1[, "c_new"]), rep(500, 5))

  par <- data.frame(
    name = c("b", "g", "n", "l", "u", "t"),
    value = c(0.3, 50, 2, 0.7, 5, 4),
    dist = c("beta", "gamma", "normal", "lognormal", "uniform", "triangular"),
    se = c(0.05, 10, 0.5, 0.2, NA, NA),
    min = c(NA, NA, NA, NA, 2, 1), max = c(NA, NA, NA, NA, 8, 10))
  m2 <- pex_model(states = c("A", "B"), strategies = "s", parameters = par)
  s <- pex_sample_parameters(m2, n_sim = 40000, seed = 1)
  expect_equal(mean(s[, "b"]), 0.3, tolerance = 0.01)
  expect_equal(sd(s[, "b"]), 0.05, tolerance = 0.03)
  expect_equal(mean(s[, "g"]), 50, tolerance = 0.01)
  expect_equal(sd(s[, "g"]), 10, tolerance = 0.03)
  expect_equal(mean(s[, "n"]), 2, tolerance = 0.01)
  expect_equal(median(s[, "l"]), 0.7, tolerance = 0.01)
  expect_equal(sd(log(s[, "l"])), 0.2, tolerance = 0.03)
  expect_true(all(s[, "u"] >= 2 & s[, "u"] <= 8))
  expect_equal(mean(s[, "t"]), (1 + 4 + 10) / 3, tolerance = 0.01)
  expect_true(all(s[, "t"] >= 1 & s[, "t"] <= 10))
})

test_that("a beta-PERT parameter is drawn from its minimum to its maximum around its mode", {
  par <- data.frame(name = c("k", "x"), value = c(4, 7), dist = c("pert", "fixed"),
                    se = NA, min = c(1, NA), max = c(10, NA))
  m <- pex_model(states = c("A", "B"), strategies = "s", parameters = par)
  s <- pex_sample_parameters(m, n_sim = 40000, seed = 1)
  expect_equal(mean(s[, "k"]), (1 + 4 * 4 + 10) / 6, tolerance = 0.005)
  expect_true(all(s[, "k"] >= 1 & s[, "k"] <= 10))
  u <- c(0, 0.1, 0.5, 0.9, 1)
  expect_equal(.pex_qpert(u, 1, 4, 10), 1 + 9 * qbeta(u, 1 + 4 * 3 / 9, 1 + 4 * 6 / 9))
  expect_equal(.pex_qpert(0.5, 2, 5, 8), 5)
  bad <- m
  bad$parameters$value[1] <- 12
  expect_match(pex_validate(bad)$message, "mode of the PERT distribution", all = FALSE)
  bad$parameters$min[1] <- 10
  expect_match(pex_validate(bad)$message, "PERT distribution needs min below max", all = FALSE)
})

test_that("a truncated normal parameter stays within its bounds", {
  par <- data.frame(name = c("u", "x"), value = c(0.95, 7), dist = c("truncnormal", "fixed"),
                    se = c(0.05, NA), min = NA, max = c(1, NA))
  m <- pex_model(states = c("A", "B"), strategies = "s", parameters = par)
  expect_false(any(pex_validate(m)$section == "Parameters"))
  s <- pex_sample_parameters(m, n_sim = 20000, seed = 1)
  expect_true(all(s[, "u"] <= 1))
  expect_lt(abs(mean(s[, "u"]) - (0.95 - 0.05 * dnorm(1) / pnorm(1))), 0.001)
  expect_equal(.pex_qtruncnorm(c(0.25, 0.5), 0, 1, -1, 1), qnorm(pnorm(-1) + c(0.25, 0.5) *
                                                                  (pnorm(1) - pnorm(-1))))
  far <- .pex_qtruncnorm(c(0.01, 0.5, 0.99), 0, 1, 6, NA)
  expect_true(all(is.finite(far) & far >= 6) && !is.unsorted(far))
  bad <- m
  bad$parameters$value[1] <- 1.2
  expect_match(pex_validate(bad)$message, "must be between min and max", all = FALSE)
  bad$parameters$max[1] <- NA
  bad$parameters$value[1] <- 0.95
  expect_match(pex_validate(bad)$message, "without a min or a max", all = FALSE)
})

test_that("truncated gamma and lognormal parameters stay within their bounds (D329)", {
  par <- data.frame(name = c("cost", "hr"), value = c(1000, 0.8),
                    dist = c("truncgamma", "trunclognormal"), se = c(400, 0.3),
                    min = c(500, NA), max = c(2000, 1))
  m <- pex_model(states = c("A", "B"), strategies = "s", parameters = par)
  expect_false(any(pex_validate(m)$section == "Parameters"))
  s <- pex_sample_parameters(m, n_sim = 5000, seed = 1)
  expect_true(all(s[, "cost"] >= 500 & s[, "cost"] <= 2000) && all(s[, "hr"] <= 1))
  shape <- 1000^2 / 400^2
  scale <- 400^2 / 1000
  pa <- pgamma(500, shape, scale = scale)
  expect_equal(.pex_qtruncgamma(0.5, 1000, 400, 500, 2000),
               qgamma(pa + 0.5 * (pgamma(2000, shape, scale = scale) - pa), shape, scale = scale))
  expect_equal(.pex_qtrunclnorm(0.5, 0.8, 0.3, NA, 1), qlnorm(0.5 * plnorm(1, log(0.8), 0.3),
                                                               log(0.8), 0.3))
  bad <- m
  bad$parameters$value[2] <- 1.2
  expect_match(pex_validate(bad)$message, "the median of the lognormal", all = FALSE)
  bad$parameters$value[1] <- 0
  expect_match(pex_validate(bad)$message, "truncated gamma distribution needs a value",
               all = FALSE)
  d <- pex_distribution("truncgamma", lower = 600, upper = 1500, value = 1000, max = 1400)
  expect_identical(c(d$dist, d$max), c("truncgamma", "1400"))
  expect_lte(d$quantiles[["97.5%"]], 1400)
})

test_that("Archimedean and t copulas, shifted distributions, the generator (items 227, 230, 232)", {
  m <- pex_example("hiv")
  m$correlations <- data.frame(parameter_1 = "n_AA", parameter_2 = "n_AB", correlation = 0.5,
                               kind = "clayton")
  for (k in c("clayton", "gumbel", "frank")) {
    m$correlations$kind <- k
    x <- pex_sample_parameters(m, 4000, seed = 1)
    expect_equal(cor(x[, "n_AA"], x[, "n_AB"], method = "kendall"), 0.5, tolerance = 0.06)
  }
  m$correlations$correlation <- -0.4
  x <- pex_sample_parameters(m, 4000, seed = 1)
  expect_equal(cor(x[, "n_AA"], x[, "n_AB"], method = "kendall"), -0.4, tolerance = 0.08)
  m$correlations$kind <- "clayton"
  expect_error(pex_sample_parameters(m, 10, seed = 1), "above 0")
  m$correlations <- data.frame(parameter_1 = "n_AA", parameter_2 = "n_AB", correlation = 0.6,
                               kind = "normal")
  m$settings$psa_copula <- "t"
  m$settings$psa_copula_df <- 3
  x <- pex_sample_parameters(m, 4000, seed = 1)
  # About four standard errors of Kendall's tau from 4,000 samples (seeds 1 to 8
  # give 0.404 to 0.435 around 0.410).
  expect_equal(cor(x[, "n_AA"], x[, "n_AB"], method = "kendall"), 2 / pi * asin(0.6),
               tolerance = 0.1)
  h <- pex_example("hiv")
  h$settings$psa_rng <- "L'Ecuyer-CMRG"
  kind <- RNGkind()[1L]
  expect_false(identical(pex_sample_parameters(h, 5, seed = 1),
                         pex_sample_parameters(pex_example("hiv"), 5, seed = 1)))
  expect_identical(RNGkind()[1L], kind)
  s <- pex_example("hiv")
  k <- match("n_AA", s$parameters$name)
  s$parameters$dist[k] <- "shiftedgamma"
  s$parameters$min[k] <- 100
  x <- pex_sample_parameters(s, 20000, seed = 2)[, "n_AA"]
  expect_equal(mean(x), s$parameters$value[k], tolerance = 0.01)
  expect_true(all(x > 100))
  s$parameters$min[k] <- NA
  expect_error(pex_sample_parameters(s, 10, seed = 2), "needs min")
})

test_that("pex_evsi takes a study design of one's own (item 233)", {
  psa <- pex_run_psa(pex_example("thr"), n_sim = 1000, seed = 1)
  own <- function(inputs, n) stats::rnorm(nrow(inputs), inputs$u_successP, 0.2 / sqrt(n))
  ev <- pex_evsi(psa, "u_successP", own, wtp = 2200, n = c(10, 1000))
  expect_equal(attr(ev, "design"), "own")
  expect_true(all(ev$evsi >= 0 & ev$evsi <= attr(ev, "evpi") + 1e-8))
  expect_equal(ev, pex_evsi(psa, "u_successP", own, wtp = 2200, n = c(10, 1000)))
  expect_error(pex_evsi(psa, "u_successP", function(inputs, n) 1, wtp = 2200), "a number per")
  expect_error(pex_evsi(psa, "u_successP", own, wtp = 2200, method = "gaussian"), "regression")
})

test_that("pex_run_dsa varies tables in their low and high versions (item 215)", {
  m <- pex_example("hiv")
  m$tables <- rbind(m$tables, PExEasy:::.pex_df(list(name = "cost_scale", x = c(0, 100),
                                                         y = c(1, 1)), "tables"))
  k <- which(m$state_values$value != "utility")[1]
  m$state_values$expression[k] <- paste0("(", m$state_values$expression[k],
                                         ") * lookup(cost_scale, time)")
  d <- pex_run_dsa(m, tables = list(cost_scale = c(0.8, 1.2)))
  rows <- d$runs[d$runs$parameter == "table cost_scale", ]
  expect_equal(nrow(rows), 4L)
  expect_lt(rows$cost[rows$bound == "low" & rows$strategy == "Monotherapy"],
            rows$cost[rows$bound == "high" & rows$strategy == "Monotherapy"])
  expect_true("table cost_scale" %in% pex_tornado(d, "Combination")$parameter)
  expect_error(pex_run_dsa(m, tables = list(nothing = c(0.8, 1.2))), "not a table")
})

test_that("a Latin hypercube puts one sample in each equal part of every distribution", {
  u <- .pex_psa_uniforms(40, 3, "latin")
  for (j in 1:3) expect_identical(sort(ceiling(40 * u[, j])), as.numeric(1:40))
  m <- pex_example("hiv")
  x <- pex_sample_parameters(m, n_sim = 40, seed = 2, sampling = "latin")
  expect_false(isTRUE(all.equal(x, pex_sample_parameters(m, n_sim = 40, seed = 2))))
  psa <- pex_run_psa(m, n_sim = 40, seed = 2, sampling = "latin")
  expect_identical(psa$sampling, "latin")
  expect_equal(unname(psa$params), unname(x))
  expect_error(pex_analysis_settings(psa_sampling = "halton"), "'psa_sampling'", fixed = TRUE)
})

test_that("without correlations each parameter maps its own seeded uniforms", {
  m <- pex_test_three_state()
  s <- pex_sample_parameters(m, n_sim = 6, seed = 9)
  unc <- which(m$parameters$dist != "fixed")
  set.seed(9)
  u <- matrix(runif(6 * length(unc)), 6, length(unc))
  for (q in seq_along(unc)) {
    expect_identical(s[, unc[q]], .pex_quantile(m$parameters[unc[q], ], u[, q]))
  }
})

test_that("correlated parameters keep their distributions and the others their samples", {
  m <- pex_test_three_state()
  mc <- pex_add_correlations(m, data.frame(parameter_1 = "base_rate", parameter_2 = "p_SD",
                                           correlation = 0.6))
  s <- pex_sample_parameters(m, n_sim = 20000, seed = 5)
  sc <- pex_sample_parameters(mc, n_sim = 20000, seed = 5)
  others <- c("hr_new", "c_new", "u_H", "u_S")
  expect_identical(sc[, others], s[, others])
  expect_equal(cor(sc[, "base_rate"], sc[, "p_SD"], method = "spearman"),
               6 / pi * asin(0.6 / 2), tolerance = 0.03)
  expect_lt(abs(cor(s[, "base_rate"], s[, "p_SD"], method = "spearman")), 0.03)
  expect_equal(mean(sc[, "base_rate"]), 0.2, tolerance = 0.01)
  expect_equal(sd(sc[, "p_SD"]), 0.02, tolerance = 0.03)
  expect_identical(pex_sample_parameters(mc, n_sim = 50, seed = 5),
                   pex_sample_parameters(mc, n_sim = 50, seed = 5))

  bad <- pex_add_correlations(m, data.frame(parameter_1 = c("u_H", "u_S", "u_H"),
                                            parameter_2 = c("u_S", "p_SD", "p_SD"),
                                            correlation = c(0.9, 0.9, -0.9)))
  expect_error(pex_sample_parameters(bad, n_sim = 10), "not consistent")
  expect_error(pex_run_psa(bad, n_sim = 10), "not consistent")
})

test_that("the parameters of a set take one of its samples together, after the others' uniforms", {
  m <- pex_test_three_state()
  draws <- data.frame(hr_new = seq(0.5, 0.75, by = 0.05), u_S = seq(0.55, 0.65, by = 0.02))
  ms <- pex_set_samples(m, draws, "NMA")
  fixed <- m
  fixed$parameters$dist[fixed$parameters$name %in% names(draws)] <- "fixed"
  others <- c("base_rate", "p_SD", "c_new", "u_H")
  set <- c("hr_new", "u_S")
  same <- pex_sample_parameters(ms, n_sim = 6, seed = 9)
  after <- .Random.seed
  expect_equal(unname(same[, set]), unname(as.matrix(draws)))
  expect_identical(same[, others], pex_sample_parameters(fixed, n_sim = 6, seed = 9)[, others])
  set.seed(9)
  stats::runif(6 * 3)
  expect_identical(after, .Random.seed)

  fewer <- pex_sample_parameters(ms, n_sim = 4, seed = 9)
  set.seed(9)
  stats::runif(4 * 3)
  rows <- order(stats::runif(6))[1:4]
  expect_equal(unname(fewer[, set]), unname(as.matrix(draws[rows, ])))
  expect_identical(fewer[, others], pex_sample_parameters(fixed, n_sim = 4, seed = 9)[, others])

  more <- pex_sample_parameters(ms, n_sim = 10, seed = 9)
  set.seed(9)
  stats::runif(10 * 3)
  rows <- ceiling(6 * stats::runif(10))
  expect_equal(unname(more[, set]), unname(as.matrix(draws[rows, ])))

  two <- pex_set_samples(ms, data.frame(p_SD = c(0.08, 0.1, 0.12)), "Other")
  s2 <- pex_sample_parameters(two, n_sim = 4, seed = 9)
  set.seed(9)
  stats::runif(4 * 2)
  first <- order(stats::runif(6))[1:4]
  second <- ceiling(3 * stats::runif(4))
  expect_equal(unname(s2[, "hr_new"]), draws$hr_new[first])
  expect_equal(unname(s2[, "p_SD"]), c(0.08, 0.1, 0.12)[second])

  cr <- data.frame(parameter_1 = "base_rate", parameter_2 = "p_SD", correlation = 0.6)
  expect_identical(pex_sample_parameters(pex_add_correlations(ms, cr), 6, seed = 9)[, others],
                   pex_sample_parameters(pex_add_correlations(fixed, cr), 6, seed = 9)[, others])
})

test_that("a PSA runs the model at the sets' samples and says when a set repeats samples", {
  ms <- pex_set_samples(pex_test_three_state(), data.frame(hr_new = c(0.5, 0.6, 0.7)), "NMA")
  psa <- pex_run_psa(ms, n_sim = 5, seed = 2)
  expect_identical(psa$params, pex_sample_parameters(ms, n_sim = 5, seed = 2))
  m_5 <- ms
  m_5$parameters$value <- unname(psa$params[5, ms$parameters$name])
  expect_equal(unname(psa$cost[5, ]), pex_run(m_5)$summary$cost)
  expect_equal(psa$checks, data.frame(
    section = "Samples", item = "NMA",
    message = paste0("Set 'NMA' has 3 samples, fewer than the PSA's 5, so they are drawn with ",
                     "replacement and some are used more than once.")))
  out <- capture.output(print(summary(psa)))
  expect_equal(out[match("Samples for the PSA", out) + 1L], paste0("  - ", psa$checks$message))
  expect_false(any(grepl("Warnings of the scenario", out, fixed = TRUE)))
  expect_equal(nrow(pex_run_psa(ms, n_sim = 3, seed = 2)$checks), 0)
})

test_that("the PSA of a scenario says it does not use the scenario's value of a set's parameter", {
  ms <- pex_set_samples(pex_test_three_state(), data.frame(hr_new = c(0.5, 0.6, 0.7)), "NMA")
  ms <- pex_add_scenarios(ms, data.frame(scenario = "Low", input = c("hr_new", "u_H"),
                                         value = c("0.4", "0.88")))
  psa <- pex_run_psa(ms, n_sim = 3, seed = 2, scenario = "Low")
  expect_equal(psa$checks, data.frame(
    section = "Parameters", item = "hr_new",
    message = paste0("Parameter 'hr_new': its samples are drawn from the set 'NMA' whatever ",
                     "its value, so the PSA does not use the scenario's value (0.4).")))
  expect_identical(psa$params[, "hr_new"], c(0.5, 0.6, 0.7))
  expect_identical(psa$params[, "base_rate"],
                   pex_run_psa(ms, n_sim = 3, seed = 2)$params[, "base_rate"])
  out <- capture.output(print(summary(psa)))
  expect_true("Warnings of the scenario's model" %in% out)
  expect_false("Samples for the PSA" %in% out)
})

test_that("pex_dsa_fill_ranges takes the quantiles of a parameter's samples", {
  draws <- data.frame(hr_new = c(0.3, 0.5, 0.6, 0.65, 0.9, 0.62, 0.58))
  m <- pex_set_samples(pex_test_three_state(), draws, "NMA")
  k <- match("hr_new", m$parameters$name)
  f <- pex_dsa_fill_ranges(m, overwrite = TRUE)$parameters
  expect_equal(c(f$dsa_low[k], f$dsa_high[k]), unname(quantile(draws$hr_new, c(0.025, 0.975))))
  f <- pex_dsa_fill_ranges(m, level = 0.8, overwrite = TRUE)$parameters
  expect_equal(c(f$dsa_low[k], f$dsa_high[k]), unname(quantile(draws$hr_new, c(0.1, 0.9))))
  expect_equal(pex_dsa_fill_ranges(m)$parameters, m$parameters)
})

test_that("a Dirichlet group is drawn together around its values", {
  m <- pex_test_dirichlet()
  s <- pex_sample_parameters(m, 5000, seed = 1)
  g <- s[, c("p_HH", "p_HS", "p_HD")]
  expect_equal(unname(rowSums(g)), rep(1, 5000), tolerance = 1e-12)
  expect_equal(unname(colMeans(g)), c(0.7, 0.2, 0.1), tolerance = 0.02)
  a <- c(70, 20, 10)
  expect_equal(unname(apply(g, 2, stats::var)), a * (100 - a) / (100^2 * 101), tolerance = 0.1)
  b <- m
  b$parameters$dist[1:3] <- "beta"
  b$parameters$se[1:3] <- 0.01
  b$dirichlet <- NULL
  expect_identical(pex_sample_parameters(b, 5000, seed = 1)[, "p_SD"], s[, "p_SD"])
  f <- pex_dsa_fill_ranges(m)$parameters
  expect_equal(c(f$dsa_low[2], f$dsa_high[2]), stats::qbeta(c(0.025, 0.975), 20, 80))
  expect_equal(c(f$dsa_low[1], f$dsa_high[1]), c(0.6, 0.8))
})

test_that("analyses that set probabilities of a Dirichlet group share the rest among the others", {
  g <- list(list(group = "g", parameter = c("a", "b", "c"), col = 1:3, value = c(0.5, 0.3, 0.2)))
  pm <- rbind(c(0.5, 0.3, 0.2, 9), c(0.6, 0.3, 0.2, 9), c(0.7, 0.2, 0.2, 9), c(0.4, 0.4, 0.2, 9))
  out <- .pex_dirichlet_rescale(pm, g)
  expect_equal(out[1, ], pm[1, ])
  expect_equal(out[2, ], c(0.6, 0.24, 0.16, 9))
  expect_equal(out[3, ], c(0.7, 0.2, 0.1, 9))
  expect_equal(out[4, ], pm[4, ])
  expect_error(.pex_dirichlet_rescale(rbind(c(1.2, 0.3, 0.2, 9)), g, "DSA run"),
               paste0("DSA run: the probabilities of Dirichlet group 'g' that it sets (a = 1.2) ",
                      "add up to more than 1"), fixed = TRUE)
  m <- pex_test_dirichlet()
  dsa <- pex_run_dsa(m)
  low <- m
  low$parameters$value[1:3] <- c(0.6, 0.2 * 0.4 / 0.3, 0.1 * 0.4 / 0.3)
  r <- dsa$runs[dsa$runs$parameter == "p_HH" & dsa$runs$bound == "low", ]
  expect_equal(r$cost, pex_run(low)$summary$cost)
  expect_equal(r$qaly, pex_run(low)$summary$qaly)
  sc <- pex_add_scenarios(m, data.frame(scenario = "More stay", input = "p_HH", value = "0.8"))
  expect_equal(pex_apply_scenario(sc, "More stay")$parameters$value[1:3],
               c(0.8, 0.2 * 0.2 / 0.3, 0.1 * 0.2 / 0.3))
})

test_that("the hip replacement coefficients have their published covariance", {
  m <- pex_example("thr")
  V <- pex_thr_vcov()
  coefs <- colnames(V)
  par <- m$parameters[match(coefs, m$parameters$name), ]
  expect_equal(par$dist, rep("normal", 5))
  expect_equal(par$se, unname(sqrt(diag(V))), tolerance = 1e-12)
  n <- 20000
  s <- pex_sample_parameters(m, n_sim = n, seed = 1)[, coefs]
  expect_true(all(abs(colMeans(s) - par$value) < 4 * par$se / sqrt(n)))
  # The variance of a sample covariance of normal data is (V_ii V_jj + V_ij^2) / n.
  se_cov <- sqrt((outer(diag(V), diag(V)) + V^2) / n)
  expect_true(all(abs(cov(s) - V) < 4 * se_cov))
})

test_that("PSA results equal deterministic runs at the sampled values", {
  m <- pex_test_three_state()
  psa <- pex_run_psa(m, n_sim = 4, seed = 7)
  expect_s3_class(psa, "pex_psa")
  expect_equal(dim(psa$cost), c(4, 2))
  for (i in 1:4) {
    m_i <- m
    m_i$parameters$value <- unname(psa$params[i, m$parameters$name])
    det <- pex_run(m_i)$summary
    expect_equal(unname(psa$cost[i, ]), det$cost)
    expect_equal(unname(psa$qaly[i, ]), det$qaly)
    expect_equal(unname(psa$ly[i, ]), det$ly)
  }
  expect_identical(pex_run_psa(m, n_sim = 4, seed = 7)$cost, psa$cost)
})

test_that("PSA in chunks gives the same answer as one batch", {
  m <- pex_test_three_state()
  a <- pex_run_psa(m, n_sim = 25, seed = 3)
  b <- pex_run_psa(m, n_sim = 25, seed = 3, chunk_size = 7)
  expect_equal(a$cost, b$cost)
  expect_equal(a$qaly, b$qaly)
  expect_error(pex_run_psa(m, n_sim = 0), "between 1 and 1,000,000")
  expect_error(pex_run_psa(m, n_sim = 5, chunk_size = 2.5), "of at least 1")
})

test_that("a target standard error sets the number of PSA samples (item 100)", {
  m <- pex_test_three_state()
  psa <- pex_run_psa(m, n_sim = 20, seed = 3, target_se = 300)
  pc <- attr(psa, "precision")
  expect_true(pc$reached && pc$se <= 300 && pc$n_sim == psa$n_sim && pc$n_sim > 20)
  expect_equal(psa$cost, pex_run_psa(m, n_sim = pc$n_sim, seed = 3)$cost)
  capped <- attr(pex_run_psa(m, n_sim = 20, seed = 3, target_se = 1e-6, max_sim = 40),
                 "precision")
  expect_false(capped$reached)
  expect_equal(capped$n_sim, 40)
  expect_error(pex_run_psa(m, n_sim = 20, target_se = 0), "a number above 0")
  expect_error(pex_run_psa(m, n_sim = 20, target_se = 1, max_sim = 10), "at least 'n_sim'")
})

test_that("PSA summary reports means and intervals", {
  psa <- pex_run_psa(pex_test_three_state(), n_sim = 50, seed = 1)
  sm <- summary(psa, wtp = 20000)
  expect_equal(sm$results$strategy, c("Old", "New"))
  expect_equal(sm$results$cost_mean, unname(colMeans(psa$cost)))
  expect_true(all(sm$results$cost_lower <= sm$results$cost_upper))
  expect_equal(sum(sm$prob_cost_effective$prob), 1)
  expect_output(print(sm), "New")
})

test_that("PSA summary gives the share of samples in each quadrant of the plane", {
  psa <- pex_run_psa(pex_test_three_state(), n_sim = 50, seed = 1)
  sm <- summary(psa, wtp = 20000)
  dq <- psa$qaly[, "New"] - psa$qaly[, "Old"]
  dc <- psa$cost[, "New"] - psa$cost[, "Old"]
  cols <- c("share_ne", "share_se", "share_sw", "share_nw", "share_same_effect")
  expect_equal(unname(unlist(sm$pairwise[cols])),
               c(mean(dq > 0 & dc > 0), mean(dq > 0 & dc <= 0), mean(dq < 0 & dc < 0),
                 mean(dq < 0 & dc >= 0), 0))
  expect_output(print(sm), "Share of samples in each quadrant of the cost-effectiveness plane",
                fixed = TRUE)
})

test_that("PSA summary prints small QALYs with the decimals of their means and bounds", {
  sm <- summary(pex_run_psa(pex_example("migraine_tree"), n_sim = 100, seed = 1))
  r <- sm$results
  p <- sm$pairwise
  rng <- function(m, lo, hi) {
    paste0(.pex_fmt(m, 5), " (", .pex_fmt(lo, 5), " to ", .pex_fmt(hi, 5), ")")
  }
  expect_output(print(sm), rng(r$qaly_mean[1], r$qaly_lower[1], r$qaly_upper[1]), fixed = TRUE)
  expect_output(print(sm), rng(p$inc_qaly_mean, p$inc_qaly_lower, p$inc_qaly_upper), fixed = TRUE)
})

test_that("as.data.frame of a PSA gives each sample's parameters and outcomes", {
  psa <- pex_run_psa(pex_test_three_state(), n_sim = 5, seed = 2)
  d <- as.data.frame(psa)
  expect_s3_class(d, "data.frame")
  expect_equal(names(d), c("sample", colnames(psa$params), "Cost (Old)", "Cost (New)",
                           "QALYs (Old)", "QALYs (New)", "Life years (Old)",
                           "Life years (New)"))
  expect_equal(d$sample, 1:5)
  expect_equal(unname(as.matrix(d[colnames(psa$params)])), unname(psa$params))
  expect_equal(d[["Cost (New)"]], unname(psa$cost[, 2]))
  expect_equal(d[["QALYs (Old)"]], unname(psa$qaly[, 1]))
  expect_equal(d[["Life years (New)"]], unname(psa$ly[, 2]))
})

test_that("as.data.frame of a PSA keeps a parameter called sample apart from the sample number", {
  m <- pex_test_three_state()
  m$parameters$name[m$parameters$name == "c_new"] <- "sample"
  m$state_values$expression <- gsub("\\bc_new\\b", "sample", m$state_values$expression)
  psa <- pex_run_psa(m, n_sim = 3, seed = 1)
  d <- as.data.frame(psa)
  expect_equal(d[["Sample number"]], 1:3)
  expect_equal(d$sample, unname(psa$params[, "sample"]))
})

test_that("pex_psa() gives the samples of a model's PSA that PSA's results", {
  psa <- pex_run_psa(pex_example("hiv"), n_sim = 300, seed = 4)
  ext <- pex_psa(psa$cost, psa$qaly, psa$params, wtp = 6300, seed = 4)
  expect_s3_class(ext, "pex_psa")
  a <- summary(ext)
  b <- summary(psa, wtp = 6300)
  ly <- grepl("^ly_", names(a$results))
  expect_identical(a$results[!ly], b$results[!ly])
  expect_true(all(is.na(a$results[ly])))
  same <- c("pairwise", "prob_cost_effective", "comparator", "wtp", "n_sim", "currency",
            "scenario", "checks")
  expect_identical(a[same], b[same])
  wtp <- seq(0, 20000, 2500)
  expect_identical(pex_ceac(ext, wtp), pex_ceac(psa, wtp))
  expect_identical(pex_expected_loss(ext, wtp), pex_expected_loss(psa, wtp))
  expect_identical(pex_evpi(ext, wtp), pex_evpi(psa, wtp))
  ours <- pex_evppi(ext, se = TRUE)
  theirs <- pex_evppi(psa, wtp = 6300, se = TRUE)
  expect_gt(max(ours$evppi), 0)
  expect_identical(ours[names(ours) != "description"], theirs[names(theirs) != "description"])
  expect_identical(attributes(ours)[c("wtp", "evpi", "population")],
                   attributes(theirs)[c("wtp", "evpi", "population")])
  expect_identical(ours$description, rep("", nrow(ours)))
  expect_identical(pex_evsi(ext, "rr_comb", "normal_known", n = c(10, 100), sd = 0.2, se = TRUE),
                   pex_evsi(psa, "rr_comb", "normal_known", n = c(10, 100), sd = 0.2,
                            wtp = 6300, se = TRUE))
  expect_identical(pex_convergence(ext), pex_convergence(psa, wtp = 6300))
  grDevices::pdf(NULL)
  on.exit(grDevices::dev.off())
  expect_identical(pex_plot_ce_plane(ext, "Combination"),
                   pex_plot_ce_plane(psa, "Combination", wtp = 6300))
})

test_that("pex_psa() takes the columns in order and names the strategies", {
  set.seed(1)
  cost <- matrix(rnorm(20, 1000, 100), 10, 2)
  qaly <- matrix(rnorm(20, 5, 1), 10, 2)
  named <- function(m, names) `colnames<-`(m, names)
  p <- pex_psa(cost, qaly)
  expect_identical(p$strategies, c("Strategy 1", "Strategy 2"))
  expect_identical(p$model$strategies, data.frame(name = p$strategies))
  expect_identical(unname(p$cost), cost)
  expect_identical(colnames(p$cost), p$strategies)
  expect_identical(colnames(p$qaly), p$strategies)
  expect_identical(pex_psa(named(cost, c("A", "B")), qaly)$strategies, c("A", "B"))
  expect_identical(pex_psa(cost, named(qaly, c("A", "B")))$strategies, c("A", "B"))
  spaced <- data.frame(` A ` = cost[, 1], B = cost[, 2], check.names = FALSE)
  expect_identical(pex_psa(spaced, named(qaly, c("A", "B")))$strategies, c("A", "B"))
  labeled <- pex_psa(named(cost, c("Cost A", "Cost B")), named(qaly, c("QALY A", "QALY B")),
                     strategies = c("A", "B"))
  expect_identical(labeled$strategies, c("A", "B"))
  expect_identical(unname(labeled$qaly), qaly)
  expect_identical(pex_psa(named(cost, c("A", "A")), qaly, strategies = c("A", "B"))$strategies,
                   c("A", "B"))
  expect_error(pex_psa(named(cost, c("A", "B")), named(qaly, c("B", "A"))),
               paste("pex_psa(): column 1 of 'cost' is 'A' but column 1 of 'effect' is 'B':",
                     "give the strategies' names in 'strategies' to take the columns in their",
                     "order."), fixed = TRUE)
  expect_error(pex_psa(named(cost, c("B", "A")), qaly, strategies = c("A", "B")),
               paste("pex_psa(): the columns of 'cost' are the strategies in another order",
                     "(column 1 is 'B'): put them in the order of 'strategies'."), fixed = TRUE)
  expect_error(pex_psa(cost, named(qaly, c("B", "A")), strategies = c("A", "B")),
               "the columns of 'effect' are the strategies in another order", fixed = TRUE)
  each <- paste("pex_psa(): 'strategies' must name the 2 strategies, one per column of",
                "'cost', each once.")
  expect_error(pex_psa(cost, qaly, strategies = "A"), each, fixed = TRUE)
  expect_error(pex_psa(cost, qaly, strategies = c("A", "A ")), each, fixed = TRUE)
  expect_error(pex_psa(cost, qaly, strategies = c("A", " ")), each, fixed = TRUE)
  expect_error(pex_psa(cost, qaly, strategies = c("A", NA)), each, fixed = TRUE)
  expect_error(pex_psa(cost, qaly, strategies = 1:2), each, fixed = TRUE)
  columns <- paste("pex_psa(): the columns of 'cost' must have different names, the",
                   "strategies'; or give them in 'strategies'.")
  expect_error(pex_psa(named(cost, c("A", "A")), qaly), columns, fixed = TRUE)
  expect_error(pex_psa(named(cost, c("A", "")), qaly), columns, fixed = TRUE)
  expect_error(pex_psa(cost, named(qaly, c("B", "B"))),
               "the columns of 'effect' must have different names", fixed = TRUE)
})

test_that("pex_psa() says what is wrong with its tables", {
  cost <- matrix(1:20 + 0.5, 10, 2)
  qaly <- matrix(1:20 / 10, 10, 2)
  par <- matrix(1:10 / 20, 10, 1, dimnames = list(NULL, "p"))
  expect_error(pex_psa(1:10, qaly),
               paste("pex_psa(): 'cost' must be a data frame or matrix of numbers, with a row",
                     "per sample and a column per strategy."), fixed = TRUE)
  expect_error(pex_psa(cost, matrix(letters[1:20], 10, 2)),
               "pex_psa(): 'effect' must be a data frame or matrix of numbers", fixed = TRUE)
  expect_error(pex_psa(cost, qaly, list(p = 1:10)),
               paste("pex_psa(): 'parameters' must be a data frame or matrix of numbers, with a",
                     "row per sample and a column per parameter, or NULL."), fixed = TRUE)
  expect_error(pex_psa(cost, qaly, matrix(TRUE, 10, 1, dimnames = list(NULL, "p"))),
               "'parameters' must be a data frame or matrix of numbers", fixed = TRUE)
  expect_error(pex_psa(data.frame(A = 1:10, B = letters[1:10]), qaly),
               "pex_psa(): column 'B' of 'cost' must be a column of numbers.", fixed = TRUE)
  unnamed <- stats::setNames(data.frame(1:10, letters[1:10]), c("A", ""))
  expect_error(pex_psa(unnamed, qaly), "pex_psa(): column 2 of 'cost' must be a column of numbers.",
               fixed = TRUE)
  bad <- cost
  bad[3, 2] <- NA
  bad[5, 1] <- Inf
  expect_error(pex_psa(bad, qaly),
               paste("pex_psa(): column 1 of 'cost' has a value that is not a finite number",
                     "(sample 5)."), fixed = TRUE)
  expect_error(pex_psa(cost, data.frame(A = 1:10, B = c(1:9, NaN))),
               paste("pex_psa(): column 'B' of 'effect' has a value that is not a finite",
                     "number (sample 10)."), fixed = TRUE)
  expect_error(pex_psa(cost[1, , drop = FALSE], qaly[1, , drop = FALSE]),
               "pex_psa(): a PSA needs two or more samples; 'cost' has 1.", fixed = TRUE)
  expect_error(pex_psa(data.frame(A = numeric(0), B = numeric(0)), qaly),
               "pex_psa(): a PSA needs two or more samples; 'cost' has 0.", fixed = TRUE)
  expect_error(pex_psa(cost[, 1, drop = FALSE], qaly[, 1, drop = FALSE]),
               "pex_psa(): a PSA compares two or more strategies; 'cost' has 1 column.",
               fixed = TRUE)
  expect_error(pex_psa(cost, qaly[, 1, drop = FALSE]),
               paste("pex_psa(): 'effect' must have a row per sample and a column per",
                     "strategy, as 'cost' (10 x 2); it has 10 x 1."), fixed = TRUE)
  expect_error(pex_psa(cost, qaly, par[-1, , drop = FALSE]),
               paste("pex_psa(): 'parameters' must have a row per sample, as 'cost' (10); it",
                     "has 9."), fixed = TRUE)
  expect_error(pex_psa(cost, qaly, cbind(par, 1:10)),
               "pex_psa(): column 2 of 'parameters' needs a name, the parameter's.", fixed = TRUE)
  expect_error(pex_psa(cost, qaly, unname(par)),
               "pex_psa(): column 1 of 'parameters' needs a name, the parameter's.", fixed = TRUE)
  expect_error(pex_psa(cost, qaly, cbind(par, `p ` = 1:10)),
               "pex_psa(): 'p' names more than one column of 'parameters'.", fixed = TRUE)
  expect_error(pex_psa(cost, qaly, wtp = -1), "pex_psa(): 'wtp' must be a number of at least 0.",
               fixed = TRUE)
  expect_error(pex_psa(cost, qaly, wtp = NA_real_), "'wtp' must be a number", fixed = TRUE)
  expect_error(pex_psa(cost, qaly, wtp = c(1, 2)), "'wtp' must be a number", fixed = TRUE)
  expect_error(pex_psa(cost, qaly, wtp = "100"), "'wtp' must be a number", fixed = TRUE)
  expect_error(pex_psa(cost, qaly, comparator = "X"),
               "pex_psa(): the comparator 'X' is not one of the strategies.", fixed = TRUE)
  expect_error(pex_psa(cost, qaly, currency = NA_character_),
               "pex_psa(): 'currency' must be a single string.", fixed = TRUE)
  expect_error(pex_psa(cost, qaly, currency = c("A", "B")), "'currency' must be a single string",
               fixed = TRUE)
  expect_error(pex_psa(cost, qaly, seed = 1.5),
               "pex_psa(): 'seed' must be NULL or a whole number", fixed = TRUE)
})

test_that("pex_psa() keeps the samples, settings and parameters the PSA's functions read", {
  set.seed(3)
  n <- 50
  cost <- data.frame(A = rnorm(n, 100), B = rnorm(n, 150))
  qaly <- data.frame(A = rnorm(n, 1, 0.1), B = rnorm(n, 1.2, 0.1))
  pars <- data.frame(`p one` = runif(n), fixed = 2L, check.names = FALSE)
  p <- pex_psa(cost, qaly, pars, wtp = 500, comparator = "B", currency = "USD", seed = NULL)
  expect_identical(p$cost, cbind(A = cost$A, B = cost$B))
  expect_identical(p$qaly, cbind(A = qaly$A, B = qaly$B))
  expect_identical(p$params, cbind(`p one` = pars[[1]], fixed = 2))
  expect_identical(p$n_sim, 50L)
  expect_null(p$seed)
  for (field in c("scenario", "ly", "cost_undisc", "qaly_undisc", "ly_undisc", "costs_by_year")) {
    expect_true(field %in% names(p))
    expect_null(p[[field]])
  }
  expect_identical(p$checks, data.frame(section = character(), item = character(),
                                        message = character()))
  expect_false(inherits(p$model, "pex_model"))
  expect_identical(p$model$settings, list(wtp = 500, comparator = "B", currency = "USD"))
  expect_identical(p$model$parameters,
                   data.frame(name = c("p one", "fixed"), description = "",
                              dist = c("samples", "fixed")))
  expect_identical(nrow(p$model$parameter_groups), 0L)
  expect_identical(pex_evppi(p)$parameter, "p one")
  expect_identical(attr(pex_evppi(p), "wtp"), 500)
  expect_identical(summary(p)$comparator, "B")
  expect_identical(pex_psa(cost, qaly)$model$settings,
                   list(wtp = 20000, comparator = NA_character_, currency = "GBP"))
  expect_identical(pex_psa(cost, qaly)$seed, 12345L)
  none <- pex_psa(cost, qaly)
  expect_identical(dim(none$params), c(50L, 0L))
  expect_identical(nrow(pex_evppi(none)), 0L)
  expect_identical(names(as.data.frame(none)),
                   c("sample", "Cost (A)", "Cost (B)", "QALYs (A)", "QALYs (B)"))
})

test_that("a PSA made from samples has no life years, and its data frame no clashing names", {
  set.seed(5)
  n <- 20
  cost <- data.frame(A = rnorm(n, 100), B = rnorm(n, 150))
  qaly <- data.frame(A = rnorm(n, 1, 0.1), B = rnorm(n, 1.2, 0.1))
  p <- pex_psa(cost, qaly, data.frame(sample = runif(n)))
  d <- as.data.frame(p)
  expect_identical(names(d), c("Sample number", "sample", "Cost (A)", "Cost (B)", "QALYs (A)",
                               "QALYs (B)"))
  expect_identical(d[["Sample number"]], 1:20)
  expect_identical(d$sample, unname(p$params[, "sample"]))
  expect_identical(d[["QALYs (B)"]], qaly$B)
  sm <- summary(p)
  expect_true(all(is.na(unlist(sm$results[c("ly_mean", "ly_lower", "ly_upper")]))))
  expect_output(print(sm), "QALYs")
  clash <- pex_psa(cost, qaly, data.frame(`Cost (A)` = runif(n), check.names = FALSE))
  expect_error(as.data.frame(clash),
               paste("as.data.frame(): the parameter 'Cost (A)' has the name of another column;",
                     "rename it."), fixed = TRUE)
  both <- pex_psa(cost, qaly, data.frame(sample = runif(n), `Sample number` = runif(n),
                                         check.names = FALSE))
  expect_error(as.data.frame(both), "the parameter 'Sample number' has the name of another column",
               fixed = TRUE)
})

test_that("a PSA made from samples is named in messages and refused where a model is needed", {
  set.seed(6)
  n <- 20
  p <- pex_psa(matrix(rnorm(2 * n, 100), n, 2), matrix(rnorm(2 * n, 1), n, 2),
               data.frame(q = runif(n)))
  expect_error(pex_evppi(p, parameters = "nope"),
               "pex_evppi(): 'nope' is not a parameter of the PSA.", fixed = TRUE)
  expect_error(pex_evppi(p, parameters = c("nope", "nada")),
               "pex_evppi(): 'nope', 'nada' are not parameters of the PSA.", fixed = TRUE)
  expect_error(pex_evsi(p, "nope", "binary"), "pex_evsi(): 'nope' is not a parameter of the PSA.",
               fixed = TRUE)
  expect_error(pex_budget_impact(p),
               paste("pex_budget_impact(): 'results' is a PSA made from samples by pex_psa(),",
                     "with no model to compute the budget impact from."), fixed = TRUE)
  psa <- pex_run_psa(pex_test_three_state(), n_sim = 20, seed = 1)
  expect_error(pex_evppi(psa, parameters = "nope"), "'nope' is not a parameter of the model.",
               fixed = TRUE)
})

test_that("the PSA's functions name both makers of a PSA", {
  msg <- "'psa' must be a pex_psa object from pex_run_psa() or pex_psa()."
  expect_error(pex_ceac(data.frame(A = 1:2, B = 3:4), 1000), msg, fixed = TRUE)
  expect_error(pex_evppi(list()), msg, fixed = TRUE)
  expect_error(pex_plot_ce_plane(list(), "A"), msg, fixed = TRUE)
})

test_that("CEAC probabilities sum to one and EVPI is non-negative", {
  psa <- pex_run_psa(pex_test_three_state(), n_sim = 200, seed = 11)
  wtp <- c(0, 5000, 20000, 50000)
  ceac <- pex_ceac(psa, wtp)
  expect_equal(nrow(ceac), 8)
  expect_equal(as.vector(unname(tapply(ceac$prob, ceac$wtp, sum))), rep(1, 4))
  expect_equal(as.vector(unname(tapply(ceac$optimal, ceac$wtp, sum))), rep(1, 4))
  evpi <- pex_evpi(psa, wtp)
  expect_true(all(evpi$evpi >= 0))
  nmb <- 20000 * psa$qaly - psa$cost
  expect_equal(evpi$evpi[evpi$wtp == 20000],
               mean(apply(nmb, 1, max)) - max(colMeans(nmb)))
})

test_that("EVPI is zero and CEAC is 0/1 without uncertainty", {
  m <- pex_test_three_state()
  m$parameters$dist <- "fixed"
  psa <- pex_run_psa(m, n_sim = 10, seed = 1)
  expect_equal(pex_evpi(psa, c(0, 1e5))$evpi, c(0, 0))
  ceac <- pex_ceac(psa, 1e5)
  expect_setequal(ceac$prob, c(0, 1))
})

test_that("CEAC and EVPI agree with dampack and BCEA", {
  # Reference values from dampack 1.0.2.1000 (ceac(), calc_evpi()) and BCEA
  # 2.4.83 (multi.ce()), which give the same numbers for these samples.
  set.seed(2026)
  n <- 400
  cost <- cbind(rnorm(n, 10000, 2000), rnorm(n, 15000, 3000), rnorm(n, 22000, 4000))
  qaly <- cbind(rnorm(n, 5, 0.5), rnorm(n, 5.3, 0.6), rnorm(n, 5.45, 0.7))
  psa <- structure(list(strategies = c("A", "B", "C"), cost = cost, qaly = qaly),
                   class = "pex_psa")
  wtp <- c(0, 20000, 50000)
  ceac <- pex_ceac(psa, wtp)
  expect_equal(ceac$prob, c(0.93, 0.07, 0, 0.325, 0.375, 0.3, 0.2225, 0.35, 0.4275))
  expect_equal(ceac$strategy[ceac$optimal], c("A", "B", "C"))
  expect_equal(pex_evpi(psa, wtp)$evpi,
               c(109.91338986, 8629.76448985, 21384.84093475))
})

test_that("pex_expected_loss agrees with dampack and its lowest loss is the EVPI", {
  # Reference values from dampack 1.0.2.1000 (calc_exp_loss()), same samples
  # as the CEAC test above.
  set.seed(2026)
  n <- 400
  cost <- cbind(rnorm(n, 10000, 2000), rnorm(n, 15000, 3000), rnorm(n, 22000, 4000))
  qaly <- cbind(rnorm(n, 5, 0.5), rnorm(n, 5.3, 0.6), rnorm(n, 5.45, 0.7))
  psa <- structure(list(strategies = c("A", "B", "C"), cost = cost, qaly = qaly),
                   class = "pex_psa")
  wtp <- c(0, 20000, 50000)
  el <- pex_expected_loss(psa, wtp)
  expect_equal(names(el), c("wtp", "strategy", "loss", "optimal"))
  expect_equal(el$wtp, rep(wtp, each = 3))
  expect_equal(el$loss, c(109.91338986, 5215.63854720, 12114.19472158,
                          9618.13632376, 8629.76448985, 12442.86040816,
                          32329.45272132, 22199.93540053, 21384.84093475))
  expect_equal(el$strategy[el$optimal], c("A", "B", "C"))
  expect_identical(el$loss[el$optimal], pex_evpi(psa, wtp)$evpi)
  expect_identical(el$optimal, pex_ceac(psa, wtp)$optimal)
  pop <- pex_population(1000, 10)
  many <- pex_expected_loss(psa, wtp, population = pop)
  expect_equal(many$loss, el$loss * pop)
  expect_equal(attr(many, "population"), pop)
  expect_equal(attr(el, "population"), 1)
  expect_error(pex_expected_loss(list(), wtp), "pex_psa")
  expect_error(pex_expected_loss(psa, wtp, population = -1), "population")
})

test_that("pex_expected_loss without uncertainty is the net benefit given up", {
  m <- pex_test_three_state()
  m$parameters$dist <- "fixed"
  psa <- pex_run_psa(m, n_sim = 5, seed = 1)
  s <- pex_run(m)$summary
  nmb <- 20000 * s$qaly - s$cost
  el <- pex_expected_loss(psa, 20000)
  expect_equal(el$loss, max(nmb) - nmb)
  expect_equal(el$optimal, nmb == max(nmb))
})

test_that("pex_population discounts the people treated in each year", {
  expect_equal(pex_population(1000, 3, 0.035), 1000 + 1000 / 1.035 + 1000 / 1.035^2)
  expect_equal(pex_population(c(100, 200, 300), 3, 0), 600)
  expect_equal(pex_population(c(100, 200), 2, 0.1), 100 + 200 / 1.1)
  expect_equal(pex_population(500, 1), 500)
  expect_equal(pex_population(1000, 10), 1000 * (1 - 1.035^-10) / (1 - 1 / 1.035))
  expect_error(pex_population(-1, 3), "per_year")
  expect_error(pex_population(c(1, 2), 3), "per_year")
  expect_error(pex_population(NA, 3), "per_year")
  expect_error(pex_population(Inf, 3), "per_year")
  expect_error(pex_population(100, 2.5), "years")
  expect_error(pex_population(100, 0), "years")
  expect_error(pex_population(100, 1001), "years")
  expect_error(pex_population(100, c(2, 3)), "years")
  expect_error(pex_population(100, 3, -0.01), "discount")
  expect_error(pex_population(100, 3, NA), "discount")
})

test_that("pex_population discounts continuously as voi's pop_voi()", {
  expect_equal(pex_population(46000, 10, continuous = TRUE),
               46000 * (1 - exp(-0.035 * 10)) / 0.035)
  expect_equal(round(pex_population(46000, 10, continuous = TRUE)), 388124)
  each_year <- \(k) integrate(\(t) exp(-0.05 * t), k - 1, k)$value
  expect_equal(pex_population(c(100, 200, 300), 3, 0.05, continuous = TRUE),
               sum(c(100, 200, 300) * vapply(1:3, each_year, 0)))
  expect_equal(pex_population(c(100, 200), 2, 0, continuous = TRUE), 300)
  expect_equal(pex_population(1000, 5, 1e-12, continuous = TRUE), 5000, tolerance = 1e-9)
  expect_error(pex_population(100, 3, continuous = NA),
               "pex_population(): 'continuous' must be TRUE or FALSE.", fixed = TRUE)
})

test_that("population values of information multiply the per-person values", {
  psa <- pex_run_psa(pex_test_three_state(), n_sim = 200, seed = 11)
  wtp <- c(0, 20000, 50000)
  pop <- pex_population(1000, 10)
  per_person <- pex_evpi(psa, wtp)
  ev <- pex_evpi(psa, wtp, population = pop)
  expect_equal(ev$evpi, per_person$evpi * pop)
  expect_equal(attr(ev, "population"), pop)
  expect_equal(attr(per_person, "population"), 1)
  one <- pex_evppi(psa)
  many <- pex_evppi(psa, population = pop)
  expect_equal(many$evppi, one$evppi * pop)
  expect_equal(attr(many, "evpi"), attr(one, "evpi") * pop)
  expect_equal(attr(many, "population"), pop)
  expect_equal(pex_evpi(psa, wtp, population = 0)$evpi, c(0, 0, 0))
  expect_error(pex_evpi(psa, wtp, population = -1), "population")
  expect_error(pex_evpi(psa, wtp, population = c(1, 2)), "population")
  expect_error(pex_evppi(psa, population = NA), "population")
})

test_that("pex_convergence gives the running mean INMB with its Monte Carlo interval", {
  psa <- pex_run_psa(pex_test_three_state(), n_sim = 300, seed = 3)
  conv <- pex_convergence(psa)
  dq <- psa$qaly[, "New"] - psa$qaly[, "Old"]
  dc <- psa$cost[, "New"] - psa$cost[, "Old"]
  x <- 20000 * dq - dc
  z <- stats::qnorm(0.975)
  expect_equal(conv$n, 1:300)
  expect_true(all(conv$strategy == "New"))
  expect_equal(conv$inmb, cumsum(x) / 1:300)
  for (n in c(2, 17, 150, 300)) {
    expect_equal(conv$upper[n], mean(x[1:n]) + z * sd(x[1:n]) / sqrt(n))
    expect_equal(conv$lower[n], mean(x[1:n]) - z * sd(x[1:n]) / sqrt(n))
  }
  expect_true(is.na(conv$lower[1]) && is.na(conv$upper[1]))
  expect_equal(conv$inmb[300], summary(psa)$pairwise$inmb_mean)
  expect_equal(attr(conv, "wtp"), 20000)
  expect_equal(attr(conv, "comparator"), "Old")
  expect_equal(attr(conv, "strategies"), c("Old", "New"))
  other <- pex_convergence(psa, wtp = 5000, comparator = "New")
  expect_true(all(other$strategy == "Old"))
  expect_equal(other$inmb, cumsum(dc - 5000 * dq) / 1:300)
  big <- psa
  big$cost[, "New"] <- big$cost[, "New"] + 1e9
  shifted <- pex_convergence(big)
  expect_equal(shifted$upper - shifted$inmb, conv$upper - conv$inmb, tolerance = 1e-6)
  expect_equal(nrow(pex_convergence(pex_run_psa(pex_test_two_state(), n_sim = 20, seed = 1))), 0)
  expect_error(pex_convergence(pex_run(pex_test_three_state())), "pex_psa")
  expect_error(pex_convergence(psa, wtp = -1), "wtp")
  expect_error(pex_convergence(psa, comparator = "Nope"), "Nope")
})

test_that("EVPPI equals the EVPI when only one parameter is uncertain", {
  m <- pex_test_three_state()
  m$parameters$dist <- "fixed"
  m$parameters$value[m$parameters$name == "c_new"] <-
    pex_threshold(m, "c_new", "New", range = c(-1e4, 1e5))$thresholds
  linear <- m
  k <- linear$parameters$name == "c_new"
  linear$parameters$dist[k] <- "normal"
  linear$parameters$se[k] <- 100
  psa <- pex_run_psa(linear, n_sim = 500, seed = 1)
  ev <- pex_evppi(psa)
  evpi <- pex_evpi(psa, 20000)$evpi
  expect_gt(evpi, 0)
  expect_equal(ev$parameter, "c_new")
  expect_equal(ev$evppi, evpi, tolerance = 1e-8)
  expect_equal(attr(ev, "evpi"), evpi)
  curved <- m
  curved$parameters$dist[curved$parameters$name == "hr_new"] <- "lognormal"
  psa <- pex_run_psa(curved, n_sim = 500, seed = 1)
  evpi <- pex_evpi(psa, 20000)$evpi
  expect_gt(evpi, 0)
  expect_equal(pex_evppi(psa)$evppi, evpi, tolerance = 1e-3)
})

test_that("the EVPPI regression is mgcv's cubic regression spline or a line", {
  x <- (1:200 / 200)^2
  y <- sin(6 * x) + 0.3 * cos(37 * (1:200))
  fit <- .pex_smooth_fit(x, cbind(y, 2 + 3 * x))
  # mgcv::gam(y ~ s(x, bs = "cr", k = 10), method = "GCV.Cp", gamma = 1.4)
  # with the same knots
  expect_equal(fit[c(1, 50, 100, 150, 200), 1],
               c(0.008843, 0.364994, 0.984939, -0.227625, -0.315472),
               tolerance = 1e-4)
  expect_equal(fit[, 2], 2 + 3 * x)
})

test_that("EVPPI stays exact for a parameter spread over many orders of magnitude", {
  m <- pex_test_three_state()
  m$parameters$dist <- "fixed"
  k <- m$parameters$name == "c_new"
  m$parameters$value[k] <-
    pex_threshold(m, "c_new", "New", range = c(-1e4, 1e5))$thresholds
  m$parameters$dist[k] <- "gamma"
  m$parameters$se[k] <- m$parameters$value[k] / sqrt(0.05)
  psa <- pex_run_psa(m, n_sim = 500, seed = 1)
  evpi <- pex_evpi(psa, 20000)$evpi
  expect_gt(evpi, 0)
  expect_equal(pex_evppi(psa)$evppi, evpi, tolerance = 1e-8)
})

test_that("pex_evppi ranks every uncertain parameter between 0 and the EVPI", {
  m <- pex_example("hiv")
  psa <- pex_run_psa(m, n_sim = 5000, seed = 1)
  ev <- pex_evppi(psa)
  p <- m$parameters
  expect_setequal(ev$parameter, p$name[p$dist != "fixed"])
  expect_identical(ev$evppi, sort(ev$evppi, decreasing = TRUE))
  expect_true(all(ev$evppi >= 0 & ev$evppi <= attr(ev, "evpi")))
  expect_gt(ev$evppi[1], 0)
  expect_equal(attr(ev, "wtp"), 20000)
  expect_equal(ev$description, p$description[match(ev$parameter, p$name)])
  two <- pex_evppi(psa, wtp = 30000, parameters = c("c_zido", "rr_comb"))
  expect_setequal(two$parameter, c("c_zido", "rr_comb"))
  expect_equal(two$evppi[two$parameter == "c_zido"], 0)
  expect_equal(attr(two, "evpi"), pex_evpi(psa, 30000)$evpi)
})

test_that("pex_evppi explains what it cannot do", {
  m <- pex_test_three_state()
  psa <- pex_run_psa(m, n_sim = 20, seed = 1)
  expect_error(pex_evppi(pex_run(m)), "pex_psa")
  expect_error(pex_evppi(psa, parameters = c("u_H", "nope")), "nope")
  expect_error(pex_evppi(psa, wtp = -1), "wtp")
})

test_that("the EVPPI regression of a group is mgcv's tensor product spline", {
  i <- 1:300
  x1 <- (i / 300)^2
  x2 <- ((i * 37) %% 300 + 1) / 300
  y <- sin(4 * x1) * cos(3 * x2) + 0.2 * cos(41 * i)
  plane <- 1 + 2 * x1 - 3 * x2 + 0.5 * x1 * x2
  fit <- .pex_tensor_fit(cbind(x1, x2), cbind(y, plane))
  # mgcv::gam(y ~ te(x1, x2, bs = "cr", k = 5), method = "GCV.Cp",
  # gamma = 1.4) with the same knots
  expect_equal(fit[c(1, 60, 120, 180, 240, 300), 1],
               c(0.026749, 0.052961, -0.423845, 0.758224, -0.117708, -0.963495),
               tolerance = 1e-3)
  expect_equal(fit[, 2], plane, tolerance = 1e-8)
  i <- 1:600
  z <- sapply(c(7, 11, 13, 17), \(m) ((i * m) %% 600 + 1) / 600)
  y <- sin(3 * z[, 1]) + z[, 2] * z[, 3] + cos(2 * z[, 4]) * z[, 1] + 0.2 * cos(53 * i)
  # The same with four parameters and k = 4
  expect_equal(.pex_tensor_fit(z, cbind(y))[c(1, 120, 240, 360, 480, 600), 1],
               c(0.072072, 1.309550, 0.731532, 1.230334, 1.494285, 0.022530),
               tolerance = 1e-3)
})

test_that("the EVPPI regressions give the posterior of their fitted values, as mgcv's", {
  posterior_sd <- function(fit, col = 1) {
    v <- numeric(nrow(fit))
    for (b in attr(fit, "posterior")[[col]]) {
      rows <- if (is.null(b$rows)) seq_len(nrow(fit)) else b$rows
      v[rows] <- v[rows] + rowSums((b$X %*% b$L)^2)
    }
    sqrt(v)
  }
  i <- 1:200
  x <- (i / 200)^2
  y <- cbind(sin(6 * x) + 0.3 * cos(37 * i), 2 + 3 * x + 0.3 * cos(37 * i))
  fit <- .pex_smooth_fit(x, y, posterior = TRUE)
  expect_equal(c(fit), c(.pex_smooth_fit(x, y)))
  # mgcv::gam(y ~ s(x, bs = "cr", k = 10), method = "GCV.Cp", gamma = 1.4)
  # with the same knots: predict(se.fit = TRUE)
  expect_equal(posterior_sd(fit)[c(1, 50, 100, 150, 200)],
               c(0.038712, 0.029384, 0.035455, 0.039812, 0.085575), tolerance = 1e-4)
  expect_equal(posterior_sd(fit, 2),
               unname(stats::predict(stats::lm(y[, 2] ~ x), se.fit = TRUE)$se.fit),
               tolerance = 1e-10)
  x3 <- rep(c(0.1, 0.5, 0.9), length.out = 200)[order(cos(i))]
  means <- .pex_smooth_fit(x3, y[, 1, drop = FALSE], posterior = TRUE)
  expect_equal(posterior_sd(means),
               unname(stats::predict(stats::lm(y[, 1] ~ factor(x3)), se.fit = TRUE)$se.fit),
               tolerance = 1e-10)
  expect_equal(posterior_sd(.pex_smooth_fit(numeric(200), y, posterior = TRUE), 2),
               rep(sd(y[, 2]) / sqrt(200), 200))
  i <- 1:300
  x1 <- (i / 300)^2
  x2 <- ((i * 37) %% 300 + 1) / 300
  y <- cbind(sin(4 * x1) * cos(3 * x2) + 0.2 * cos(41 * i))
  tensor <- .pex_tensor_fit(cbind(x1, x2), y, posterior = TRUE)
  expect_equal(c(tensor), c(.pex_tensor_fit(cbind(x1, x2), y)))
  # mgcv::gam(y ~ te(x1, x2, bs = "cr", k = 5), method = "GCV.Cp",
  # gamma = 1.4) with the same knots: predict(se.fit = TRUE)
  expect_equal(posterior_sd(tensor)[c(1, 60, 120, 180, 240, 300)],
               c(0.034421, 0.022055, 0.025565, 0.028379, 0.029780, 0.082081),
               tolerance = 1e-4)
})

test_that("EVPPI of a group equals the EVPI when only its parameters are uncertain", {
  m <- pex_test_three_state()
  m$parameters$dist <- "fixed"
  k <- m$parameters$name == "c_new"
  m$parameters$value[k] <-
    pex_threshold(m, "c_new", "New", range = c(-1e4, 1e5))$thresholds
  m$parameters$dist[k] <- "normal"
  m$parameters$se[k] <- 100
  m$parameters$dist[m$parameters$name == "u_S"] <- "beta"
  psa <- pex_run_psa(m, n_sim = 500, seed = 1)
  evpi <- pex_evpi(psa, 20000)$evpi
  ev <- pex_evppi(psa, parameters = list(Both = c("c_new", "u_S")))
  expect_gt(evpi, 0)
  expect_equal(ev$parameter, "Both")
  expect_equal(ev$description, "c_new, u_S")
  expect_equal(ev$n_parameters, 2)
  expect_equal(ev$evppi, evpi, tolerance = 1e-6)
  m$parameters$dist[m$parameters$name == "hr_new"] <- "lognormal"
  psa <- pex_run_psa(m, n_sim = 1000, seed = 1)
  evpi <- pex_evpi(psa, 20000)$evpi
  all3 <- pex_evppi(psa, parameters = list(c("c_new", "u_S", "hr_new")))
  expect_equal(all3$parameter, "c_new + u_S + hr_new")
  expect_equal(all3$evppi, evpi, tolerance = 1e-2)
})

test_that("pex_evppi estimates groups of parameters next to single ones", {
  m <- pex_test_three_state()
  psa <- pex_run_psa(m, n_sim = 300, seed = 1)
  ev <- pex_evppi(psa, parameters = list("u_S", Utilities = c("u_H", "u_S"),
                                         c("hr_new", "base_rate", "c_new")))
  expect_named(ev, c("parameter", "description", "n_parameters", "evppi"))
  row <- match(c("u_S", "Utilities", "hr_new + base_rate + c_new"), ev$parameter)
  expect_false(anyNA(row))
  expect_equal(ev$description[row], c("", "u_H, u_S", "hr_new, base_rate, c_new"))
  expect_equal(ev$n_parameters[row], c(1, 2, 3))
  expect_equal(ev$evppi[row[3]],
               pex_evppi(psa, parameters = list(c("hr_new", "base_rate")))$evppi)
  expect_equal(pex_evppi(psa, parameters = list(G = c("c_new", "u_S", "u_S")))$evppi,
               pex_evppi(psa, parameters = "u_S")$evppi)
  expect_equal(pex_evppi(psa, parameters = c("u_H", "u_S")),
               pex_evppi(psa, parameters = list("u_H", "u_S")))
  expect_error(pex_evppi(psa, parameters = list(G = c("u_H", "nope"))), "nope")
  expect_error(pex_evppi(psa, parameters = list(
    Big = c("base_rate", "hr_new", "p_SD", "u_H", "u_S"))), "four")
  expect_error(pex_evppi(pex_run_psa(m, n_sim = 100, seed = 1),
                         parameters = list(G = c("base_rate", "hr_new", "u_H"))), "250")
  grouped <- pex_add_parameter_groups(m, data.frame(
    group = c("Utilities", "Utilities", "Rates", "Rates", "Rates"),
    parameter = c("u_H", "u_S", "base_rate", "hr_new", "p_SD")))
  small <- pex_evppi(pex_run_psa(grouped, n_sim = 100, seed = 1))
  expect_equal(small$parameter[small$n_parameters > 1], "Utilities")
  expect_setequal(pex_evppi(pex_run_psa(grouped, n_sim = 300, seed = 1))$parameter,
                  c(m$parameters$name[m$parameters$dist != "fixed"], "Utilities", "Rates"))
})

test_that("pex_evppi estimates a group of five or more by voi's Gaussian process", {
  psa <- pex_run_psa(pex_example("thr"), n_sim = 1000, seed = 1)
  ev <- pex_evppi(psa, parameters = list(
    Survival = c("lngamma", "cons", "ageC", "maleC", "lnrrNP1")))
  # voi 1.0.3: evppi(nb, inputs, pars = list(group), method = "gp",
  # maxSample = 5000), the comparator's net benefit first
  expect_equal(ev$evppi, 0.141697848636909, tolerance = 1e-8)
  expect_equal(ev$n_parameters, 5)
  psa <- pex_run_psa(pex_example("hiv"), n_sim = 1000, seed = 1)
  ev <- pex_evppi(psa, wtp = 6300, parameters = list(
    c("rr_comb", "c_med_A", "c_med_B", "c_med_C", "n_AA")))
  expect_equal(ev$evppi, 891.916978868162, tolerance = 1e-8)
  expect_lte(ev$evppi, attr(ev, "evpi"))
})

test_that("the Gaussian process follows voi's posterior and the textbook fit", {
  set.seed(1)
  x <- matrix(runif(60 * 3), 60, 3)
  y <- sin(3 * x[, 1]) + x[, 2] * x[, 3] + rnorm(60, 0, 0.1)
  sq <- lapply(1:3, \(k) outer(x[, k], x[, k], "-")^2)
  post <- vapply(list(c(0, 0, 0, 0), c(-1, 0.5, 0.2, -3), c(0.3, -0.4, 1, -2)),
                 \(theta) .pex_gp_log_post(theta, sq, y, cbind(1, x)), numeric(1))
  # voi:::post.density(theta, y, x), voi 1.0.3
  expect_equal(post, c(-46.376637953758, -26.7334362742853, -44.1081041478349),
               tolerance = 1e-10)
  delta <- c(0.6, 1.5, 0.9)
  nu <- 0.05
  A <- exp(-as.matrix(dist(sweep(x, 2, delta, "/")))^2)
  S <- A + nu * diag(60)
  H <- cbind(1, x)
  b <- solve(t(H) %*% solve(S, H) + 1e-7 * diag(4), t(H) %*% solve(S, y))
  expect_equal(.pex_gp_fitted(x, y, delta, nu),
               c(H %*% b + A %*% solve(S, y - H %*% b)), tolerance = 1e-10)
})

test_that("the Gaussian process uses the first max_n samples only", {
  set.seed(2)
  xs <- matrix(rnorm(150 * 5), 150, 5)
  y <- cbind(xs[, 1] + xs[, 2] * xs[, 3], xs[, 4] - xs[, 5]) + rnorm(300, 0, 0.5)
  fit <- .pex_gp_fit(xs, y, max_n = 100)
  expect_equal(dim(fit), c(100L, 2L))
  expect_equal(fit, .pex_gp_fit(xs[1:100, ], y[1:100, ]))
})

test_that("the Gaussian process finds voi's hyperparameters and needs varying parameters", {
  set.seed(3)
  x <- matrix(runif(80 * 3), 80, 3)
  y <- sin(4 * x[, 1]) + cos(5 * x[, 2]) + sin(6 * x[, 3]) + rnorm(80, 0, 0.1)
  # voi:::estimate.hyperparameters(y, x), voi 1.0.3
  expect_equal(.pex_gp_hyper(x, y), c(0.560923673752739, 0.507931053166472,
                                      0.427638764897605, 0.079501059118302),
               tolerance = 1e-6)
  xs <- cbind(matrix(1, 150, 4), c(rep(5, 100), 1:50))
  expect_error(.pex_gp_fit(xs, cbind(rnorm(150)), max_n = 100),
               "single value over the first 100 samples")
})

test_that("a Gaussian process takes up to 100 parameters", {
  set.seed(4)
  expect_error(.pex_gp_fit(matrix(runif(150 * 101), 150), cbind(rnorm(150))),
               "up to 100 parameters; this group has 101")
})

test_that("a group of five needs 512 samples and gives the EVPI when only it is uncertain", {
  m <- pex_test_three_state()
  k <- m$parameters$name == "c_new"
  m$parameters$value[k] <-
    pex_threshold(m, "c_new", "New", range = c(-1e4, 1e5))$thresholds
  five <- list(Big = c("base_rate", "hr_new", "p_SD", "u_H", "u_S"))
  expect_error(pex_evppi(pex_run_psa(m, n_sim = 300, seed = 1), parameters = five),
               paste0("the EVPPI of 'Big' (5 parameters) needs a PSA of at least 512 ",
                      "samples, as for a group of four; this one has 300."), fixed = TRUE)
  psa <- pex_run_psa(m, n_sim = 600, seed = 1)
  expect_equal(pex_evppi(psa, parameters = five)$evppi, pex_evpi(psa, 20000)$evpi,
               tolerance = 1e-3)
  # c_new is fixed, so this group is one of four
  expect_equal(pex_evppi(psa, parameters = list(G = c(five$Big[-5], "c_new")))$evppi,
               pex_evppi(psa, parameters = list(G = five$Big[-5]))$evppi)
})

test_that("pex_evppi gives the standard error of each estimate with se = TRUE", {
  m <- pex_test_three_state()
  k <- m$parameters$name == "c_new"
  m$parameters$value[k] <-
    pex_threshold(m, "c_new", "New", range = c(-1e4, 1e5))$thresholds
  psa <- pex_run_psa(m, n_sim = 600, seed = 3)
  targets <- list("hr_new", "c_new", Both = c("hr_new", "base_rate"),
                  Five = c("base_rate", "hr_new", "p_SD", "u_H", "u_S"))
  plain <- pex_evppi(psa, parameters = targets)
  set.seed(8)
  before <- .Random.seed
  ev <- pex_evppi(psa, parameters = targets, se = TRUE)
  expect_identical(.Random.seed, before)
  expect_named(ev, c("parameter", "description", "n_parameters", "evppi", "se"))
  expect_identical(ev$parameter, plain$parameter)
  expect_identical(ev$evppi, plain$evppi)
  expect_identical(attributes(ev)[c("wtp", "evpi", "population")],
                   attributes(plain)[c("wtp", "evpi", "population")])
  se <- setNames(ev$se, ev$parameter)
  expect_true(se[["hr_new"]] > 0 && se[["Both"]] > 0)
  expect_identical(se[["c_new"]], 0)
  expect_identical(se[["Five"]], NA_real_)
  set.seed(3)
  stats::runif(600 * ncol(psa$params))
  nmb <- 20000 * psa$qaly - psa$cost
  inb <- nmb[, 2, drop = FALSE] - nmb[, 1]
  fit <- .pex_smooth_fit(psa$params[, "hr_new"], inb, posterior = TRUE)
  b <- attr(fit, "posterior")[[1]][[1]]
  draws <- c(fit) + b$X %*% (b$L %*% matrix(stats::rnorm(ncol(b$L) * 1000), ncol(b$L)))
  expect_equal(se[["hr_new"]], sd(colMeans(pmax(draws, 0)) - pmax(colMeans(draws), 0)),
               tolerance = 1e-10)
  expect_identical(pex_evppi(psa, parameters = list(Both = c("hr_new", "base_rate")),
                             se = TRUE)$se, se[["Both"]])
  big <- pex_evppi(psa, parameters = targets[1:3], population = 1000, se = TRUE)
  expect_equal(big$se, 1000 * se[big$parameter], ignore_attr = TRUE)
  expect_false(identical(pex_evppi(psa, parameters = "hr_new", se = TRUE, seed = 4)$se,
                         se[["hr_new"]]))
  set.seed(5)
  start <- .Random.seed
  pex_evppi(psa, parameters = "hr_new")
  expect_identical(.Random.seed, start)
  unseeded <- pex_evppi(psa, parameters = "hr_new", se = TRUE, seed = NULL)
  expect_false(identical(.Random.seed, start))
  set.seed(5)
  expect_identical(pex_evppi(psa, parameters = "hr_new", se = TRUE, seed = NULL), unseeded)
  rm(".Random.seed", envir = globalenv())
  pex_evppi(psa, parameters = "hr_new", se = TRUE)
  expect_false(exists(".Random.seed", envir = globalenv(), inherits = FALSE))
  for (bad in list(NA, "yes", c(TRUE, TRUE), 1)) {
    expect_error(pex_evppi(psa, parameters = "hr_new", se = bad),
                 "pex_evppi(): 'se' must be TRUE or FALSE.", fixed = TRUE)
  }
  expect_error(pex_evppi(psa, parameters = "hr_new", seed = 1.5),
               "pex_evppi(): 'seed' must be NULL or a whole number", fixed = TRUE)
})

# One cycle whose incremental net benefit of B, w u (p_A - p_B) - c_B (1 -
# p_B), is linear in each of its independent parameters, so that the EVSI of
# each design has a closed form.
pex_test_linear <- function() {
  pex_model(
    name = "Linear",
    settings = pex_settings(cycle_length = 1, n_cycles = 1, discount_costs = 0,
                            discount_effects = 0, correction = "end", wtp = 20000,
                            comparator = "A"),
    states = data.frame(name = c("Alive", "Dead"), initial = c(1, 0), dead = c(FALSE, TRUE)),
    strategies = c("A", "B"),
    parameters = data.frame(name = c("p_A", "p_B", "u", "c_B"), value = c(0.3, 0.2, 0.7, 1300),
                            dist = c("beta", "beta", "normal", "fixed"),
                            se = c(0.05, 0.06, 0.3, NA)),
    transitions = data.frame(strategy = rep(c("A", "B"), each = 3),
                             from = rep(c("Alive", "Alive", "Dead"), 2),
                             to = rep(c("Alive", "Dead", "Dead"), 2),
                             expression = c("C", "p_A", "1", "C", "p_B", "1")),
    state_values = data.frame(strategy = rep(c("A", "B"), each = 2), state = "Alive",
                              value = rep(c("utility", "cost"), 2),
                              expression = c("u", "0", "u", "c_B")))
}

test_that("pex_evsi agrees with the closed forms of a model linear in its parameters", {
  w <- 20000
  beta_ab <- function(mean, se) {
    k <- mean * (1 - mean) / se^2 - 1
    c(mean * k, (1 - mean) * k)
  }
  inb <- function(pa, pb, u = 0.7) w * u * (pa - pb) - 1300 * (1 - pb)
  posterior <- function(x, n, ab) {
    list(prob = exp(lchoose(n, x) + lbeta(x + ab[1], n - x + ab[2]) - lbeta(ab[1], ab[2])),
         mean = (ab[1] + x) / (sum(ab) + n))
  }
  n <- c(10, 100, 1000)
  binary <- vapply(n, function(k) {
    post <- posterior(0:k, k, beta_ab(0.2, 0.06))
    sum(post$prob * pmax(inb(0.3, post$mean), 0)) - inb(0.3, 0.2)
  }, numeric(1))
  normal <- vapply(n, function(k) {
    m0 <- inb(0.3, 0.2)
    v <- (w * 0.1)^2 * 0.3^4 / (0.3^2 + 1 / k)
    m0 * pnorm(m0 / sqrt(v)) + sqrt(v) * dnorm(m0 / sqrt(v)) - m0
  }, numeric(1))
  trial <- vapply(n, function(k) {
    a <- posterior(0:k, k, beta_ab(0.3, 0.05))
    b <- posterior(0:k, k, beta_ab(0.2, 0.06))
    sum(outer(a$prob, b$prob) * pmax(outer(a$mean, b$mean, inb), 0)) - inb(0.3, 0.2)
  }, numeric(1))
  psa <- pex_run_psa(pex_test_linear(), n_sim = 20000, seed = 1)
  # Within four standard deviations of the estimates of 12 PSAs (seeds 1-12)
  expect_lt(max(abs(pex_evsi(psa, "p_B", "binary", n)$evsi - binary) / c(1.7, 3.1, 3.5)), 4)
  expect_lt(max(abs(pex_evsi(psa, "u", "normal_known", n, sd = 1)$evsi - normal) /
                  c(1.7, 2.1, 1.7)), 4)
  expect_lt(max(abs(pex_evsi(psa, c("p_A", "p_B"), "trial_binary", n)$evsi - trial) /
                  c(2.9, 4.3, 4.3)), 4)
})

test_that("pex_evsi draws the study after the PSA's uniforms, the same for every size", {
  psa <- pex_run_psa(pex_test_linear(), n_sim = 2000, seed = 7)
  set.seed(99)
  before <- .Random.seed
  ev <- pex_evsi(psa, c("p_A", "p_B"), "trial_binary", n = 2)
  expect_identical(.Random.seed, before)
  set.seed(7)
  stats::runif(2000 * 4)
  u <- matrix(stats::runif(2000 * 2), 2000, 2)
  count_a <- stats::qbinom(u[, 1], 2, psa$params[, "p_A"])
  count_b <- stats::qbinom(u[, 2], 2, psa$params[, "p_B"])
  inb <- 20000 * (psa$qaly[, 2] - psa$qaly[, 1]) - (psa$cost[, 2] - psa$cost[, 1])
  fit <- stats::ave(inb, count_a, count_b)
  expect_equal(ev$evsi, mean(pmax(fit, 0)) - max(mean(inb), 0), tolerance = 1e-12)
  sizes <- pex_evsi(psa, "u", "normal_known", n = c(100, 10, 100), sd = 1)
  expect_equal(sizes$n, c(10, 100))
  expect_identical(sizes$evsi, c(pex_evsi(psa, "u", "normal_known", n = 10, sd = 1)$evsi,
                                 pex_evsi(psa, "u", "normal_known", n = 100, sd = 1)$evsi))
  set.seed(3)
  unseeded <- pex_evsi(psa, "u", "normal_known", n = 10, sd = 1, seed = NULL)
  after <- .Random.seed
  set.seed(3)
  stats::runif(2000)
  expect_identical(after, .Random.seed)
  set.seed(3)
  expect_identical(pex_evsi(psa, "u", "normal_known", n = 10, sd = 1, seed = NULL), unseeded)
  rm(".Random.seed", envir = globalenv())
  pex_evsi(psa, "p_B", "binary", n = 10)
  expect_false(exists(".Random.seed", envir = globalenv(), inherits = FALSE))
})

test_that("pex_evsi and the EVPPI's standard errors skip the sets' draws too", {
  lin <- pex_test_linear()
  set.seed(1)
  big <- pex_set_samples(lin, data.frame(p_A = stats::rbeta(3000, 25, 58)), "Trial")
  small <- pex_set_samples(lin, data.frame(p_A = stats::rbeta(500, 25, 58)), "Trial")
  psa <- pex_run_psa(big, n_sim = 2000, seed = 7)
  ev <- pex_evsi(psa, c("p_A", "p_B"), "trial_binary", n = 2)
  set.seed(7)
  stats::runif(2000 * 4 + 3000)
  u <- matrix(stats::runif(2000 * 2), 2000, 2)
  count_a <- stats::qbinom(u[, 1], 2, psa$params[, "p_A"])
  count_b <- stats::qbinom(u[, 2], 2, psa$params[, "p_B"])
  inb <- 20000 * (psa$qaly[, 2] - psa$qaly[, 1]) - (psa$cost[, 2] - psa$cost[, 1])
  fit <- stats::ave(inb, count_a, count_b)
  expect_equal(ev$evsi, mean(pmax(fit, 0)) - max(mean(inb), 0), tolerance = 1e-12)

  past <- .pex_seed_past
  skips <- numeric()
  local_mocked_bindings(.pex_seed_past = function(seed, skip) {
    skips <<- c(skips, skip)
    past(seed, skip)
  })
  pex_evppi(psa, parameters = "p_A", se = TRUE)
  pex_evppi(pex_run_psa(small, n_sim = 2000, seed = 7), parameters = "p_A", se = TRUE)
  pex_evppi(pex_run_psa(lin, n_sim = 2000, seed = 7), parameters = "p_A", se = TRUE)
  pex_evsi(psa, "p_A", "binary", n = 10)
  expect_equal(skips, c(2000 * 4 + 3000, 2000 * 4 + 2000, 2000 * 4, 2000 * 4 + 3000))
})

test_that("pex_evsi regresses on the other count for each value of a count with few values", {
  m <- pex_test_linear()
  m$parameters$value <- c(0.04, 0.03, 0.7, 140)
  m$parameters$se[1:2] <- 0.015
  psa <- pex_run_psa(m, n_sim = 3000, seed = 5)
  ev <- pex_evsi(psa, c("p_A", "p_B"), "trial_binary", n = c(5, 400))
  set.seed(5)
  stats::runif(3000 * 4)
  u <- matrix(stats::runif(3000 * 2), 3000, 2)
  counts <- function(n) {
    cbind(stats::qbinom(u[, 1], n, psa$params[, "p_A"]),
          stats::qbinom(u[, 2], n, psa$params[, "p_B"]))
  }
  nmb <- 20000 * psa$qaly - psa$cost
  inb <- nmb[, 2, drop = FALSE] - nmb[, 1]
  evsi_of <- function(fit) mean(pmax(fit, 0)) - max(mean(inb), 0)
  few <- counts(5)
  distinct <- apply(few, 2, \(x) length(unique(x)))
  expect_lt(min(distinct), 5)
  level <- which.min(distinct)
  fit <- inb
  for (rows in split(seq_len(3000), few[, level])) {
    fit[rows, ] <- .pex_smooth_fit(few[rows, 3 - level], inb[rows, , drop = FALSE])
  }
  many <- counts(400)
  expect_gte(min(apply(many, 2, \(x) length(unique(x)))), 5)
  expect_gt(ev$evsi[1], 0)
  expect_equal(ev$evsi, c(evsi_of(fit), evsi_of(.pex_tensor_fit(many, inb))),
               tolerance = 1e-12)
})

test_that("pex_evsi returns the EVSI by sample size with the EVPPI it approaches", {
  psa <- pex_run_psa(pex_test_linear(), n_sim = 2000, seed = 2)
  ev <- pex_evsi(psa, "u", "normal_known", n = c(10, 1e10), sd = 1, wtp = 25000,
                 population = 1000)
  expect_named(ev, c("n", "evsi"))
  expect_equal(ev$n, c(10, 1e10))
  expect_equal(attr(ev, "evppi"), 1000 * pex_evppi(psa, 25000, parameters = "u")$evppi)
  expect_equal(attr(ev, "evpi"), 1000 * pex_evpi(psa, 25000)$evpi)
  expect_equal(ev$evsi[2], attr(ev, "evppi"), tolerance = 1e-3)
  expect_lt(ev$evsi[1], ev$evsi[2])
  expect_equal(ev$evsi, 1000 * pex_evsi(psa, "u", "normal_known", n = c(10, 1e10), sd = 1,
                                        wtp = 25000)$evsi)
  expect_equal(attributes(ev)[c("wtp", "population", "design", "parameters", "sd", "seed")],
               list(wtp = 25000, population = 1000, design = "normal_known",
                    parameters = "u", sd = 1, seed = 2))
  binary <- pex_evsi(psa, "p_B", n = 10)
  expect_null(attr(binary, "sd"))
  expect_equal(attr(binary, "design"), "binary")
  expect_equal(attr(binary, "wtp"), 20000)
})

test_that("pex_evsi explains what it cannot do", {
  m <- pex_test_linear()
  psa <- pex_run_psa(m, n_sim = 40, seed = 1)
  expect_error(pex_evsi(pex_run(m), "p_B"), "pex_psa")
  expect_error(pex_evsi(psa, "nope"), "'nope' is not a parameter of the model.", fixed = TRUE)
  expect_error(pex_evsi(psa, c("p_A", "p_B")),
               "the design 'binary' informs one parameter; 'parameters' has 2.", fixed = TRUE)
  expect_error(pex_evsi(psa, "p_A", "trial_binary"),
               "the design 'trial_binary' informs two parameters; 'parameters' has 1.",
               fixed = TRUE)
  expect_error(pex_evsi(psa, c("p_A", "p_B"), "trial_binary"),
               "needs a PSA of at least 50 samples; this one has 40.", fixed = TRUE)
  expect_error(pex_evsi(psa, "c_B", "normal_known", sd = 1),
               "'c_B' does not vary in the PSA", fixed = TRUE)
  expect_error(pex_evsi(psa, "u"), "'u' takes values outside 0 to 1", fixed = TRUE)
  expect_error(pex_evsi(psa, "u", "normal_known"), "'sd'")
  expect_error(pex_evsi(psa, "u", "normal_known", sd = 0), "'sd'")
  expect_error(pex_evsi(psa, "p_B", sd = 1), "'sd'")
  for (bad in list(0, 2.5, NA, -1, "10", numeric(0), Inf)) {
    expect_error(pex_evsi(psa, "p_B", n = bad), "'n' must be", fixed = TRUE)
  }
  expect_error(pex_evsi(psa, "p_B", design = "unknown"), "'design' must be one of")
  expect_error(pex_evsi(psa, "p_B", wtp = -1), "'wtp'")
  expect_error(pex_evsi(psa, "p_B", population = -1), "'population'")
  expect_error(pex_evsi(psa, "p_B", seed = "a"), "'seed'")
})

test_that("pex_evsi gives the standard error of each size with se = TRUE", {
  psa <- pex_run_psa(pex_test_linear(), n_sim = 2000, seed = 2)
  plain <- pex_evsi(psa, "u", "normal_known", n = c(10, 100), sd = 1, wtp = 25000)
  set.seed(8)
  before <- .Random.seed
  ev <- pex_evsi(psa, "u", "normal_known", n = c(10, 100), sd = 1, wtp = 25000, se = TRUE)
  expect_identical(.Random.seed, before)
  expect_named(ev, c("n", "evsi", "se"))
  expect_identical(ev$evsi, plain$evsi)
  kept <- c("wtp", "evpi", "evppi", "population", "design", "parameters", "sd", "seed")
  expect_identical(attributes(ev)[kept], attributes(plain)[kept])
  expect_true(all(ev$se > 0))
  set.seed(2)
  stats::runif(2000 * ncol(psa$params))
  stat <- psa$params[, "u"] + 1 / sqrt(10) * stats::qnorm(stats::runif(2000))
  nmb <- 25000 * psa$qaly - psa$cost
  inb <- nmb[, 2, drop = FALSE] - nmb[, 1]
  fit <- .pex_smooth_fit(stat, inb, posterior = TRUE)
  expect_equal(.pex_voi_se(fit, attr(fit, "posterior")), ev$se[1], tolerance = 1e-12)
  expect_identical(pex_evsi(psa, "u", "normal_known", n = 100, sd = 1, wtp = 25000,
                            se = TRUE)$se, ev$se[2])
  expect_equal(pex_evsi(psa, "u", "normal_known", n = c(10, 100), sd = 1, wtp = 25000,
                        population = 1000, se = TRUE)$se, 1000 * ev$se)
  set.seed(5)
  unseeded <- pex_evsi(psa, "u", "normal_known", n = 10, sd = 1, seed = NULL, se = TRUE)
  set.seed(5)
  expect_identical(pex_evsi(psa, "u", "normal_known", n = 10, sd = 1, seed = NULL, se = TRUE),
                   unseeded)
  m <- pex_test_linear()
  m$parameters$value <- c(0.04, 0.03, 0.7, 140)
  m$parameters$se[1:2] <- 0.015
  rare <- pex_run_psa(m, n_sim = 3000, seed = 5)
  trial <- pex_evsi(rare, c("p_A", "p_B"), "trial_binary", n = c(5, 400), se = TRUE)
  expect_true(all(is.finite(trial$se) & trial$se > 0))
  set.seed(5)
  stats::runif(3000 * 4)
  u <- matrix(stats::runif(3000 * 2), 3000, 2)
  few <- cbind(stats::qbinom(u[, 1], 5, rare$params[, "p_A"]),
               stats::qbinom(u[, 2], 5, rare$params[, "p_B"]))
  level <- which.min(apply(few, 2, \(x) length(unique(x))))
  nmb <- 20000 * rare$qaly - rare$cost
  inb <- nmb[, 2, drop = FALSE] - nmb[, 1]
  fit <- inb
  blocks <- list()
  residual <- 0
  for (rows in split(seq_len(3000), few[, level])) {
    f <- .pex_smooth_fit(few[rows, 3 - level], inb[rows, , drop = FALSE], posterior = TRUE,
                         sigma2 = 1)
    fit[rows, ] <- f
    residual <- residual + attr(f, "residual")
    blocks <- c(blocks, lapply(attr(f, "posterior")[[1]], \(b) replace(b, "rows", list(rows))))
  }
  scale <- sqrt(residual[1, ] / residual[2, ])
  blocks <- lapply(blocks, \(b) replace(b, "L", list(b$L * scale)))
  expect_equal(.pex_voi_se(fit, list(blocks)), trial$se[1], tolerance = 1e-12)
  expect_error(pex_evsi(psa, "u", "normal_known", sd = 1, se = "yes"),
               "pex_evsi(): 'se' must be TRUE or FALSE.", fixed = TRUE)
})

test_that("pex_enbs weighs the population EVSI against the cost of each size", {
  ev <- structure(data.frame(n = c(10, 20, 40), evsi = c(1, 2, 2.5)), wtp = 2200, evpi = 5,
                  evppi = 3, population = 1, design = "binary", parameters = "p", seed = 1)
  en <- pex_enbs(ev, setup_cost = 10, cost_per_person = 1, population = 100)
  expect_s3_class(en, "pex_enbs")
  expect_named(en, c("n", "people", "evsi", "cost", "enbs"))
  expect_equal(en$people, c(10, 20, 40))
  expect_equal(en$evsi, c(100, 200, 250))
  expect_equal(en$cost, c(20, 30, 50))
  expect_equal(en$enbs, c(80, 170, 200))
  expect_equal(attributes(en)[c("best_n", "best_enbs", "near", "population", "setup_cost",
                                "cost_per_person", "wtp", "evppi", "design", "parameters")],
               list(best_n = 40, best_enbs = 200, near = c(40, 40), population = 100,
                    setup_cost = 10, cost_per_person = 1, wtp = 2200, evppi = 300,
                    design = "binary", parameters = "p"))
  expect_output(print(en), "The best of these sizes is 40 people (ENBS 200).", fixed = TRUE)
  expect_output(print(en), "No other size has an ENBS within 5% of it.", fixed = TRUE)
  tie <- pex_enbs(ev, 10, 2.5, 100)
  expect_equal(tie$enbs, c(65, 140, 140))
  expect_equal(attr(tie, "best_n"), 20)
  expect_equal(attr(tie, "near"), c(20, 40))
  expect_output(print(tie), paste("The smallest and largest sizes with an ENBS within 5% of it",
                                  "are 20 and 40 people."), fixed = TRUE)
  loss <- pex_enbs(ev, 1000, 1, 100)
  expect_equal(attr(loss, "best_n"), 40)
  expect_equal(attr(loss, "best_enbs"), -790)
  expect_equal(attr(loss, "near"), c(20, 40))
  expect_output(print(loss),
                "No size is worth its cost: the highest ENBS, at 40 people, is -790.",
                fixed = TRUE)
  attr(ev, "design") <- "trial_binary"
  attr(ev, "parameters") <- c("p1", "p2")
  trial <- pex_enbs(ev, 10, 1, 100)
  expect_equal(trial$people, c(20, 40, 80))
  expect_equal(trial$cost, c(30, 50, 90))
  expect_equal(trial$enbs, c(70, 150, 160))
  expect_output(print(trial), "The best of these sizes is 40 people per group (ENBS 160).",
                fixed = TRUE)
})

test_that("pex_enbs takes the EVSI's population or rescales it to the one given", {
  ev <- structure(data.frame(n = c(10, 20), evsi = c(500, 1000)), wtp = 2200, evpi = 2500,
                  evppi = 1500, population = 500, design = "normal_known", parameters = "u",
                  sd = 0.2, seed = 1)
  own <- pex_enbs(ev, 0, 0)
  expect_equal(own$evsi, c(500, 1000))
  expect_equal(own$enbs, c(500, 1000))
  expect_equal(attr(own, "population"), 500)
  expect_equal(attr(own, "evppi"), 1500)
  expect_equal(attr(own, "sd"), 0.2)
  other <- pex_enbs(ev, 0, 0, population = 1000)
  expect_equal(other$evsi, c(1000, 2000))
  expect_equal(attr(other, "evppi"), 3000)
  expect_output(print(other), "of measurements of 'u', each with a standard deviation of 0.2",
                fixed = TRUE)
  psa <- pex_run_psa(pex_test_linear(), n_sim = 500, seed = 2)
  real <- pex_evsi(psa, "u", "normal_known", n = c(10, 100), sd = 1, wtp = 25000)
  pop <- pex_population(100, 10)
  en <- pex_enbs(real, 1000, 10, pop)
  expect_equal(en$evsi, real$evsi * pop)
  expect_equal(en$enbs, real$evsi * pop - (1000 + 10 * c(10, 100)))
  expect_equal(attr(en, "wtp"), 25000)
})

test_that("pex_enbs smooths the ENBS over the sizes and finds the best size between them", {
  n <- c(10, 25, 50, 100, 250, 500, 1000, 2500, 5000)
  # A noiseless EVSI of 1e7 x n / (n + 100) for the population, at a cost of
  # 1,000 per person: the best size is sqrt(1e7 x 100 / 1000) - 100 = 900.
  ev <- structure(data.frame(n = n, evsi = 1e7 * n / (n + 100)), wtp = 20000, evpi = 2e7,
                  evppi = 1e7, population = 100, design = "binary", parameters = "p", seed = 1)
  en <- pex_enbs(ev, 0, 1000, smooth = TRUE)
  expect_named(en, c("n", "people", "evsi", "cost", "enbs", "enbs_smooth"))
  expect_lt(max(abs(en$enbs_smooth - en$enbs)), 0.05 * max(en$enbs))
  expect_equal(attr(en, "best_n"), 900, tolerance = 0.05)
  expect_equal(attr(en, "best_n") %% 1, 0)
  expect_true(attr(en, "near")[1] <= attr(en, "best_n") &&
                attr(en, "best_n") <= attr(en, "near")[2])
  curve <- attr(en, "smooth")
  expect_equal(range(curve$knots), log(range(n)))
  expect_length(curve$knots, 6)
  expect_equal(stats::splinefun(curve$knots, curve$values, method = "natural")(log(n)),
               en$enbs_smooth)
  expect_output(print(en), "Smoothed over the sizes, the best size is", fixed = TRUE)
  expect_true("Smoothed ENBS" %in% names(.pex_enbs_table(en)))
  grDevices::pdf(NULL)
  on.exit(grDevices::dev.off())
  expect_silent(pex_plot_enbs(en))
  plain <- pex_enbs(ev, 0, 1000)
  expect_equal(attr(plain, "best_n"), 1000)
  expect_null(attr(plain, "smooth"))
  expect_error(pex_enbs(ev[1:3, ], 0, 1000, smooth = TRUE),
               "pex_enbs(): smoothing needs the EVSI of four sizes of study or more.",
               fixed = TRUE)
  expect_error(pex_enbs(ev, 0, 1000, smooth = "yes"),
               "pex_enbs(): 'smooth' must be TRUE or FALSE.", fixed = TRUE)
})

test_that("pex_enbs explains what it needs", {
  ev <- structure(data.frame(n = 10, evsi = 1), wtp = 2200, evpi = 5, evppi = 3,
                  population = 1, design = "binary", parameters = "p", seed = 1)
  expect_error(pex_enbs(data.frame(n = 10, evsi = 1), 0, 0, 10),
               "pex_enbs(): give 'wtp', the threshold at which 'evsi' was estimated.",
               fixed = TRUE)
  expect_error(pex_enbs(ev, 0, 0),
               paste("pex_enbs(): 'evsi' is per person; give the 'population' the decision",
                     "affects (see pex_population())."), fixed = TRUE)
  for (bad in list(-1, NA, "1", c(1, 2), Inf, numeric(0))) {
    expect_error(pex_enbs(ev, bad, 0, 10),
                 "pex_enbs(): 'setup_cost' must be a number of 0 or more.", fixed = TRUE)
    expect_error(pex_enbs(ev, 0, bad, 10),
                 "pex_enbs(): 'cost_per_person' must be a number of 0 or more.", fixed = TRUE)
  }
  for (bad in list(0, -1, NA, "10", c(1, 2), Inf)) {
    expect_error(pex_enbs(ev, 0, 0, bad), "pex_enbs(): 'population' must be a number above 0.",
                 fixed = TRUE)
  }
  attr(ev, "population") <- 0
  expect_error(pex_enbs(ev, 0, 0, 10),
               paste("pex_enbs(): 'evsi' was estimated for a population of 0, which keeps no",
                     "values per person; estimate it again with population = 1."), fixed = TRUE)
})

test_that("pex_enbs takes an EVSI estimated elsewhere, such as voi's", {
  ev <- structure(data.frame(n = c(10, 20, 40), evsi = c(1, 2, 2.5), se = c(0.5, 0.25, 0.2)),
                  wtp = 2200, evpi = 5, evppi = 3, population = 1, design = "trial_binary",
                  parameters = c("p1", "p2"), seed = 1)
  own <- pex_enbs(ev, 10, 1, 100)
  given <- pex_enbs(data.frame(n = c(10, 20, 40), evsi = c(1, 2, 2.5), se = c(0.5, 0.25, 0.2)),
                    10, 1, 100, wtp = 2200, groups = 2)
  expect_equal(given[names(own)], own[names(own)])
  expect_equal(attributes(given)[c("best_n", "best_enbs", "near", "wtp", "design", "groups")],
               list(best_n = 40, best_enbs = 160, near = c(40, 40), wtp = 2200,
                    design = "given", groups = 2))
  expect_output(print(given), "estimated outside PExEasy", fixed = TRUE)
  expect_output(print(given), "The best of these sizes is 40 people per group (ENBS 160).",
                fixed = TRUE)
  voi <- data.frame(n = rep(c(10, 20, 40), each = 2), k = rep(c(2000, 2200), 3),
                    evsi = c(9, 1, 9, 2, 9, 2.5))
  at <- pex_enbs(voi, 10, 1, 100, wtp = 2200)
  expect_equal(at$evsi, c(100, 200, 250))
  expect_equal(at$people, c(10, 20, 40))
  expect_equal(attr(pex_enbs(voi[voi$k == 2000, ], 10, 1, 100), "wtp"), 2000)
  expect_error(pex_enbs(voi, 10, 1, 100),
               "'evsi' holds the EVSI at 2 thresholds (its column 'k'); choose one with 'wtp'.",
               fixed = TRUE)
  expect_error(pex_enbs(voi, 10, 1, 100, wtp = 3000), "no rows at the threshold 3000",
               fixed = TRUE)
  expect_error(pex_enbs(data.frame(n = c(10, 10), evsi = 1:2), 0, 0, 100, wtp = 1),
               "more than one row for the size 10", fixed = TRUE)
  expect_error(pex_enbs(data.frame(n = 10, evsi = 1), 0, 0, 100, wtp = 1, groups = 1.5),
               "'groups' must be a whole number of at least 1", fixed = TRUE)
  expect_error(pex_enbs(ev, 10, 1, 100, groups = 2),
               "'wtp' and 'groups' are for an EVSI estimated elsewhere", fixed = TRUE)
  expect_error(.pex_check_enbs(given, NULL, 100, "pex_report"),
               "'enbs' comes from an EVSI estimated outside PExEasy", fixed = TRUE)
  grDevices::pdf(NULL)
  on.exit(grDevices::dev.off())
  expect_silent(pex_plot_enbs(given))
})

test_that("pex_enbs keeps the EVSI's EVPI and seed, and parts of it are plain data", {
  ev <- structure(data.frame(n = c(10, 20, 40), evsi = c(1, 2, 2.5)), wtp = 2200, evpi = 5,
                  evppi = 3, population = 1, design = "binary", parameters = "p", seed = 7)
  en <- pex_enbs(ev, setup_cost = 10, cost_per_person = 1, population = 100)
  expect_equal(attr(en, "evpi"), 500)
  expect_identical(attr(en, "seed"), 7)
  attr(ev, "seed") <- NULL
  expect_null(attr(pex_enbs(ev, 10, 1, 100), "seed"))
  for (part in list(en[1:2, ], en[, c("n", "enbs")], en["enbs"], head(en, 2))) {
    expect_identical(class(part), "data.frame")
    expect_null(attr(part, "best_n"))
    expect_null(attr(part, "evpi"))
  }
  expect_identical(en[, "enbs"], c(80, 170, 200))
  changed <- en
  changed$enbs[2] <- NA
  expect_false(any(grepl("Expected net benefit", capture.output(print(changed)), fixed = TRUE)))
})

test_that("pex_enbs keeps the EVSI's standard error, for its population", {
  ev <- structure(data.frame(n = c(10, 20, 40), evsi = c(1, 2, 2.5), se = c(0.5, 0.25, 0.2)),
                  wtp = 2200, evpi = 5, evppi = 3, population = 1, design = "binary",
                  parameters = "p", seed = 7)
  en <- pex_enbs(ev, setup_cost = 10, cost_per_person = 1, population = 100)
  expect_named(en, c("n", "people", "evsi", "cost", "enbs", "se"))
  expect_equal(en$se, c(50, 25, 20))
  expect_equal(names(.pex_enbs_table(en)),
               c("People", "Population EVSI", "Study cost", "ENBS", "Standard error"))
  expect_equal(.pex_enbs_table(en)[["Standard error"]], c("50", "25", "20"))
  expect_output(print(en), "Standard error")
  plain <- ev
  plain$se <- NULL
  expect_length(.pex_enbs_table(pex_enbs(plain, 10, 1, 100)), 4)
  attr(ev, "population") <- 50
  expect_equal(pex_enbs(ev, 10, 1, 100)$se, c(1, 0.5, 0.4))
  ev$se[2] <- NA
  expect_true(.pex_is_enbs(pex_enbs(ev, 10, 1, 100)))
  ev$se[2] <- -1
  expect_error(pex_enbs(ev, 10, 1, 100),
               "pex_enbs(): 'evsi' must be the result of pex_evsi()", fixed = TRUE)
  en$se[1] <- -1
  expect_false(.pex_is_enbs(en))
})

test_that("pex_enbs takes the costs' 95% intervals and gives the probability a study is worth it", {
  ev <- structure(data.frame(n = c(10, 20, 40), evsi = c(1, 2, 2.5)), wtp = 2200, evpi = 5,
                  evppi = 3, population = 1, design = "binary", parameters = "p", seed = 1)
  z <- 2 * stats::qnorm(0.975)
  en <- pex_enbs(ev, 10, 1, 100, setup_cost_range = c(5, 20), cost_per_person_range = c(0.5, 2))
  expect_named(en, c("n", "people", "evsi", "cost", "enbs", "cost_sd", "enbs_sd", "p_worth"))
  expect_equal(en$enbs, c(80, 170, 200))
  cost_sd <- sqrt((15 / z)^2 + (c(10, 20, 40) * 1.5 / z)^2)
  expect_equal(en$cost_sd, cost_sd)
  expect_equal(en$enbs_sd, cost_sd)
  expect_equal(en$p_worth, stats::pnorm(c(80, 170, 200) / cost_sd))
  expect_equal(attributes(en)[c("best_n", "setup_cost", "cost_per_person", "setup_cost_range",
                                "cost_per_person_range")],
               list(best_n = 40, setup_cost = 10, cost_per_person = 1,
                    setup_cost_range = c(5, 20), cost_per_person_range = c(0.5, 2)))
  one <- pex_enbs(ev, 10, 1, 100, cost_per_person_range = c(1, 1.5))
  expect_equal(one$cost_sd, c(10, 20, 40) * 0.5 / z)
  expect_null(attr(one, "setup_cost_range"))
  expect_equal(attr(one, "cost_per_person_range"), c(1, 1.5))
  expect_true(.pex_is_enbs(one))
  flat <- pex_enbs(ev, 10, 1, 100, setup_cost_range = c(10, 10))
  expect_equal(flat$enbs_sd, c(0, 0, 0))
  expect_equal(flat$p_worth, c(1, 1, 1))
  expect_equal(pex_enbs(ev, 1000, 1, 100, setup_cost_range = c(1000, 1000))$p_worth, c(0, 0, 0))
  expect_equal(pex_enbs(ev, 200, 0, 100, setup_cost_range = c(200, 200))$p_worth, c(0, 0, 1))
  attr(ev, "design") <- "trial_binary"
  attr(ev, "parameters") <- c("p1", "p2")
  trial <- pex_enbs(ev, 10, 1, 100, cost_per_person_range = c(0.5, 2))
  expect_equal(trial$cost_sd, c(20, 40, 80) * 1.5 / z)
  expect_named(pex_enbs(ev, 10, 1, 100), c("n", "people", "evsi", "cost", "enbs"))
})

test_that("pex_enbs adds the EVSI's standard error to the costs' standard deviation", {
  ev <- structure(data.frame(n = c(10, 20, 40), evsi = c(1, 2, 2.5), se = c(0.5, NA, 0.2)),
                  wtp = 2200, evpi = 5, evppi = 3, population = 1, design = "binary",
                  parameters = "p", seed = 7)
  z <- 2 * stats::qnorm(0.975)
  en <- pex_enbs(ev, 10, 1, 100, setup_cost_range = c(5, 20))
  expect_named(en, c("n", "people", "evsi", "cost", "enbs", "se", "cost_sd", "enbs_sd",
                     "p_worth"))
  expect_equal(en$se, c(50, NA, 20))
  expect_equal(en$enbs_sd, c(sqrt(50^2 + (15 / z)^2), NA, sqrt(20^2 + (15 / z)^2)))
  expect_equal(en$p_worth, c(stats::pnorm(80 / en$enbs_sd[1]), NA,
                             stats::pnorm(200 / en$enbs_sd[3])))
  expect_true(.pex_is_enbs(en))
  expect_equal(attr(en, "best_n"), 40)
})

test_that("pex_enbs refuses an interval that does not hold its cost", {
  ev <- structure(data.frame(n = 10, evsi = 1), wtp = 2200, evpi = 5, evppi = 3,
                  population = 1, design = "binary", parameters = "p", seed = 1)
  for (bad in list(c(-1, 20), c(20, 5), c(15, 20), c(1, 5), NA, c(NA, 20), "5", c(5, 10, 20),
                   numeric(0), c(5, Inf), list(5, 20))) {
    expect_error(pex_enbs(ev, 10, 1, 100, setup_cost_range = bad),
                 paste("pex_enbs(): 'setup_cost_range' must be NULL or two numbers of 0 or",
                       "more, the lower and upper ends of a 95% interval that holds",
                       "'setup_cost'."), fixed = TRUE)
    expect_error(pex_enbs(ev, 10, 10, 100, cost_per_person_range = bad),
                 paste("pex_enbs(): 'cost_per_person_range' must be NULL or two numbers of 0",
                       "or more, the lower and upper ends of a 95% interval that holds",
                       "'cost_per_person'."), fixed = TRUE)
  }
})

test_that("the print of pex_enbs gives the costs' intervals and the best size's probability", {
  ev <- structure(data.frame(n = c(10, 20, 40), evsi = c(1, 2, 2.5)), wtp = 2200, evpi = 5,
                  evppi = 3, population = 1, design = "binary", parameters = "p", seed = 1)
  en <- pex_enbs(ev, 10, 1, 100, setup_cost_range = c(5, 800), cost_per_person_range = c(0.5, 2))
  out <- paste(capture.output(print(en)), collapse = "\n")
  expect_match(out, paste("the study costs 10 (95% interval 5 to 800) to set up and 1 (95%",
                          "interval 0.5 to 2) per person"), fixed = TRUE)
  expect_match(out, "Standard deviation of the ENBS", fixed = TRUE)
  expect_match(out, "The probability that a study of 40 people is worth its cost is 84%.",
               fixed = TRUE)
  expect_equal(.pex_enbs_table(en)[["Probability worth its cost"]], c("65%", "80%", "84%"))
  expect_equal(.pex_enbs_table(en)[["Standard deviation of the ENBS"]], c("203", "203", "203"))
  loss <- pex_enbs(ev, 260, 1, 100, setup_cost_range = c(5, 800))
  expect_output(print(loss), paste("No size is worth its cost: the highest ENBS, at 40 people,",
                                   "is -50.\nThe probability that a study of 40 people is worth",
                                   "its cost is 40%."), fixed = TRUE)
  sure <- pex_enbs(ev, 10, 1, 100, setup_cost_range = c(10, 10))
  expect_equal(.pex_enbs_table(sure)[["Probability worth its cost"]], rep("100%", 3))
  attr(ev, "design") <- "trial_binary"
  attr(ev, "parameters") <- c("p1", "p2")
  expect_output(print(pex_enbs(ev, 10, 1, 100, setup_cost_range = c(5, 800))),
                "The probability that a study of 40 people per group is worth its cost is",
                fixed = TRUE)
  ev$se <- c(0.5, 0.25, NA)
  attr(ev, "design") <- "binary"
  attr(ev, "parameters") <- "p"
  gap <- pex_enbs(ev, 10, 1, 100, setup_cost_range = c(5, 800))
  expect_equal(.pex_enbs_table(gap)[["Probability worth its cost"]][3], "-")
  expect_false(grepl("The probability that", paste(capture.output(print(gap)), collapse = "\n"),
                     fixed = TRUE))
  expect_false(grepl("95% interval", paste(capture.output(print(pex_enbs(ev, 10, 1, 100))),
                                          collapse = "\n"), fixed = TRUE))
})

test_that(".pex_is_enbs checks the columns and intervals of uncertain costs", {
  ev <- structure(data.frame(n = c(10, 20), evsi = c(1, 2)), wtp = 2200, evpi = 5, evppi = 3,
                  population = 1, design = "binary", parameters = "p", seed = 1)
  en <- pex_enbs(ev, 10, 1, 100, setup_cost_range = c(5, 20))
  expect_true(.pex_is_enbs(en))
  for (change in list(\(x) {x$p_worth[1] <- 2; x}, \(x) {x$cost_sd[1] <- -1; x},
                      \(x) {x$cost_sd[1] <- NA; x}, \(x) {x$enbs_sd[2] <- -1; x},
                      \(x) {x$p_worth <- NULL; x},
                      \(x) {attr(x, "setup_cost_range") <- c(15, 20); x},
                      \(x) {attr(x, "setup_cost_range") <- NULL; x})) {
    expect_false(.pex_is_enbs(change(en)))
  }
  known <- pex_enbs(ev, 10, 1, 100)
  attr(known, "cost_per_person_range") <- c(0.5, 2)
  expect_false(.pex_is_enbs(known))
})

test_that("DSA runs equal manual runs at each bound", {
  m <- pex_test_three_state()
  dsa <- pex_run_dsa(m)
  expect_s3_class(dsa, "pex_dsa")
  varied <- m$parameters$name[!is.na(m$parameters$dsa_low)]
  expect_setequal(unique(dsa$runs$parameter), varied)
  row <- dsa$runs[dsa$runs$parameter == "hr_new" & dsa$runs$bound == "low" &
                    dsa$runs$strategy == "New", ]
  m_low <- m
  m_low$parameters$value[m$parameters$name == "hr_new"] <- 0.4
  det <- pex_run(m_low)$summary
  expect_equal(row$value, 0.4)
  expect_equal(row$cost, det$cost[det$strategy == "New"])
  expect_equal(row$qaly, det$qaly[det$strategy == "New"])
  expect_equal(dsa$base$cost, pex_run(m)$summary$cost)
})

test_that("pex_tornado sorts by the width of the effect", {
  dsa <- pex_run_dsa(pex_test_three_state())
  tor <- pex_tornado(dsa, intervention = "New", outcome = "inmb", wtp = 20000)
  expect_equal(tor$range, sort(tor$range, decreasing = TRUE))
  expect_equal(tor$range, abs(tor$high_result - tor$low_result))
  base <- pex_run(pex_test_three_state())$summary
  expect_equal(tor$base_result[1],
               20000 * (base$qaly[2] - base$qaly[1]) - (base$cost[2] - base$cost[1]))
  tor_icer <- pex_tornado(dsa, intervention = "New", outcome = "icer")
  expect_equal(nrow(tor_icer), nrow(tor))
  expect_error(pex_tornado(dsa, intervention = "Old"), "comparator")
})

test_that("pex_dsa_fill_ranges fills blanks from the distributions", {
  m <- pex_test_three_state()
  m$parameters$dsa_low[1] <- NA
  m$parameters$dsa_high[1] <- NA
  filled <- pex_dsa_fill_ranges(m)
  expect_equal(filled$parameters$dsa_low[1], qgamma_mse(0.025, 0.2, 0.04))
  expect_equal(filled$parameters$dsa_high[1], qgamma_mse(0.975, 0.2, 0.04))
  expect_equal(filled$parameters$dsa_low[2], 0.4)
  expect_true(is.na(filled$parameters$dsa_low[4]))
  over <- pex_dsa_fill_ranges(m, overwrite = TRUE)
  expect_equal(over$parameters$dsa_low[2], qlnorm(0.025, log(0.6), 0.1))
})

test_that("pex_threshold finds the price at which the combination stops being cost-effective", {
  m <- pex_example("hiv")
  inmb_at <- function(price) {
    x <- unclass(m)
    x$parameters$value[x$parameters$name == "c_lami"] <- price
    s <- pex_run(.pex_as_model(x))$summary
    20000 * (s$qaly[2] - s$qaly[1]) - (s$cost[2] - s$cost[1])
  }
  exact <- 1000 - inmb_at(1000) * 1000 / (inmb_at(2000) - inmb_at(1000))
  th <- pex_threshold(m, "c_lami", "Combination", range = c(0, 10000))
  expect_equal(th$thresholds, exact, tolerance = 1e-8)
  expect_lt(abs(inmb_at(th$thresholds)), 1e-4)
  expect_equal(nrow(th$curve), 50)
  expect_equal(th$regions$cost_effective, c(TRUE, FALSE))
  expect_output(print(th), "below")
})

test_that("pex_oneway finds where the optimal strategy changes over each range", {
  m <- pex_example("hiv")
  ow <- pex_oneway(m, "c_lami", ranges = c(0, 10000), n = 21)
  th <- pex_threshold(m, "c_lami", "Combination", range = c(0, 10000), n = 21)
  expect_equal(ow$changes$value, th$thresholds, tolerance = 1e-8)
  expect_identical(ow$regions$optimal, c("Combination", "Monotherapy"))
  expect_identical(ow$base$optimal, "Combination")
  expect_match(.pex_oneway_sentences(ow)[2L], "Combination up to 9,236.99 and Monotherapy from")
  expect_error(pex_oneway(m, "nope"), "not a parameter")
})

test_that("pex_threshold reports ranges without a threshold and zeros on the grid", {
  m <- pex_test_three_state()
  none <- pex_threshold(m, "hr_new", "New", wtp = 1e6)
  expect_equal(none$range, c(0.4, 0.8))
  expect_length(none$thresholds, 0)
  expect_true(none$regions$cost_effective)
  expect_output(print(none), "every value")
  m$parameters$value[m$parameters$name == "hr_new"] <- 1
  zero <- pex_threshold(m, "c_new", "New", range = c(-100, 100), n = 3)
  expect_identical(zero$thresholds, 0)
  expect_equal(zero$regions$cost_effective, c(TRUE, FALSE))
})

test_that("pex_threshold says when the strategies do not differ", {
  m <- pex_test_three_state()
  m$parameters$value[m$parameters$name %in% c("hr_new", "c_new")] <- c(1, 0)
  same <- pex_threshold(m, "u_H", "New")
  expect_length(same$thresholds, 0)
  expect_false(same$regions$cost_effective)
  expect_output(print(same), "same net monetary benefit")
})

test_that("threshold sentences write numbers in full", {
  th <- pex_threshold(pex_example("hiv"), "c_lami", "Combination", range = c(0, 1e5))
  expect_match(.pex_threshold_sentence(th), "to 100,000).", fixed = TRUE)
})

test_that("pex_threshold explains what it cannot do", {
  m <- pex_example("hiv")
  expect_error(pex_threshold(m, "nope", "Combination", range = c(0, 1)), "nope")
  expect_error(pex_threshold(m, "c_lami", "Monotherapy", range = c(0, 1)), "comparator")
  expect_error(pex_threshold(m, "c_lami", "Combination"), "range")
  expect_error(pex_threshold(m, "c_lami", "Combination", range = c(5, 1)), "range")
  expect_error(pex_threshold(m, "rr_comb", "Combination", range = c(0.5, 6)), "rr_comb = ")
  expect_error(pex_threshold(m, "c_med_A", "Combination", range = c(0, 1e308)), "finite")
})

test_that("pex_twoway runs every combination of two parameters", {
  m <- pex_example("hiv")
  tw <- pex_twoway(m, "c_lami", "rr_comb", x_range = c(0, 10000), y_range = c(0.3, 0.9),
                   n = 5)
  expect_equal(tw$grid$x, rep(seq(0, 10000, length.out = 5), 5))
  expect_equal(tw$grid$y, rep(seq(0.3, 0.9, length.out = 5), each = 5))
  run_at <- function(price, rr) {
    x <- unclass(m)
    x$parameters$value[x$parameters$name == "c_lami"] <- price
    x$parameters$value[x$parameters$name == "rr_comb"] <- rr
    pex_run(.pex_as_model(x))$summary
  }
  for (k in c(1, 13, 24)) {
    s <- run_at(tw$grid$x[k], tw$grid$y[k])
    expect_equal(unname(tw$cost[k, ]), s$cost)
    expect_equal(unname(tw$qaly[k, ]), s$qaly)
  }
  nmb <- 20000 * tw$qaly - tw$cost
  expect_equal(tw$grid$optimal, colnames(nmb)[max.col(nmb, ties.method = "first")])
  expect_equal(tw$base, list(x = 2086.5, y = 0.509, optimal = "Combination"))
  expect_output(print(tw), "Combination is optimal")
})

test_that("pex_twoway changes strategy where pex_threshold finds the threshold", {
  m <- pex_example("hiv")
  tw <- pex_twoway(m, "c_lami", "rr_comb", x_range = c(0, 10000),
                   y_range = 0.509 + c(-0.2, 0.2), n = 21)
  row <- tw$grid[abs(tw$grid$y - 0.509) < 1e-12, ]
  th <- pex_threshold(m, "c_lami", "Combination", range = c(0, 10000))$thresholds
  expect_equal(row$optimal, ifelse(row$x < th, "Combination", "Monotherapy"))
})

test_that("pex_twoway explains what it cannot do", {
  m <- pex_example("hiv")
  expect_error(pex_twoway(pex_test_two_state(), "a", "b"), "two strategies")
  expect_error(pex_twoway(m, "nope", "rr_comb"), "nope")
  expect_error(pex_twoway(m, "rr_comb", "rr_comb"), "different")
  expect_error(pex_twoway(m, "c_lami", "rr_comb"), "range")
  expect_error(pex_twoway(m, "rr_comb", "c_med_A", x_range = c(0.9, 0.3)), "range")
  expect_error(pex_twoway(m, "rr_comb", "c_med_A", n = 2), "'n'")
  expect_error(pex_twoway(m, "rr_comb", "c_med_A", n = 102), "'n'")
  expect_error(pex_twoway(m, "rr_comb", "c_med_A", wtp = -1), "'wtp'")
  expect_error(pex_twoway(m, "rr_comb", "c_med_A", x_range = c(0.5, 6)), "rr_comb = ")
})

test_that("a two-way PSA runs the same samples at every combination", {
  m <- pex_example("hiv")
  tw <- pex_twoway(m, "c_lami", "rr_comb", x_range = c(0, 10000), y_range = c(0.3, 0.9),
                   n = 3, n_sim = 20, seed = 1)
  expect_equal(dim(tw$prob), c(9L, 2L))
  expect_equal(unname(rowSums(tw$prob)), rep(1, 9))
  s <- pex_sample_parameters(m, 20, seed = 1)
  s[, "c_lami"] <- 0
  s[, "rr_comb"] <- 0.3
  r <- .pex_engine(.pex_prepare(m), s)
  expect_equal(unname(tw$cost[1L, ]), unname(colMeans(r$cost)))
  best <- max.col(tw$wtp * r$qaly - r$cost, ties.method = "first")
  expect_equal(unname(tw$prob[1L, ]), tabulate(best, 2L) / 20)
  nmb <- tw$wtp * tw$qaly - tw$cost
  expect_equal(tw$grid$optimal, colnames(nmb)[max.col(nmb, ties.method = "first")])
  expect_match(.pex_twoway_sentence(tw), "probability that")
  expect_error(pex_twoway(m, "c_lami", "rr_comb", x_range = c(0, 1), n_sim = -1), "'n_sim'")
  des <- pex_example("exacerbations")
  p <- des$parameters$name
  expect_error(pex_twoway(des, p[1L], p[2L], x_range = c(0, 1), y_range = c(0, 1), n_sim = 5),
               "not offered")
})

test_that("each scenario equals a run of the model changed by hand", {
  waning <- "ifelse(cycle <= 5, rate_to_prob(base_rate * hr_new), p_HS)"
  m <- pex_add_scenarios(pex_test_three_state(), data.frame(
    scenario = c("Cheap", "Waning", "Waning", "Undiscounted", "Undiscounted",
                 "Short", "Short"),
    input = c("c_new", "p_HS_new", "hr_new", "discount_costs", "discount_effects",
              "time_horizon", "correction"),
    value = c("250", waning, "0.5", "0", "0", "10", "start")))
  sc <- pex_run_scenarios(m)
  expect_s3_class(sc, "pex_scenarios")
  expect_equal(unique(sc$runs$scenario),
               c("Base case", "Cheap", "Waning", "Undiscounted", "Short"))
  result <- function(name) {
    unname(as.list(sc$runs[sc$runs$scenario == name, c("cost", "qaly", "ly")]))
  }
  by_hand <- function(change) {
    x <- pex_test_three_state()
    change(x)
  }
  totals <- function(model) unname(as.list(pex_run(model)$summary[c("cost", "qaly", "ly")]))
  base <- pex_run(pex_test_three_state())$summary
  expect_equal(result("Base case"), totals(pex_test_three_state()))
  expect_equal(result("Cheap"), totals(by_hand(function(x) {
    x$parameters$value[x$parameters$name == "c_new"] <- 250
    x
  })))
  expect_equal(result("Waning"), totals(by_hand(function(x) {
    x$calculations$expression[x$calculations$name == "p_HS_new"] <- waning
    x$parameters$value[x$parameters$name == "hr_new"] <- 0.5
    x
  })))
  expect_equal(result("Undiscounted"), unname(as.list(base[c("cost_undisc", "qaly_undisc",
                                                             "ly_undisc")])))
  short <- by_hand(function(x) {
    x$settings$n_cycles <- 10L
    x$settings$correction <- "start"
    x
  })
  expect_equal(result("Short"), totals(short))
  expect_equal(pex_run(pex_apply_scenario(m, "Short"))$summary, pex_run(short)$summary)
})

test_that("a calculation's own name in its scenario formula is its base-case formula", {
  m <- pex_test_three_state()
  m$calculations$expression[3] <- "0.01 + 0.001 * cycle # rises with age"
  m <- pex_add_scenarios(m, data.frame(scenario = "Double", input = "p_HD",
                                       value = "p_HD * 2"))
  by_hand <- pex_test_three_state()
  by_hand$calculations$expression[3] <- "(0.01 + 0.001 * cycle) * 2"
  expect_equal(pex_run(pex_apply_scenario(m, "Double"))$summary, pex_run(by_hand)$summary)
})

test_that("a scenario can discount by whole years", {
  m <- pex_test_three_state()
  m$settings$cycle_length <- 1 / 12
  m <- pex_add_scenarios(m, data.frame(scenario = "Yearly", input = "discount_steps",
                                       value = "year"))
  expect_equal(pex_apply_scenario(m, "Yearly")$settings$discount_steps, "year")
})

test_that("pex_apply_scenario changes only what the scenario lists", {
  m <- pex_test_three_state()
  m$settings$cycle_length <- 1 / 12
  m <- pex_add_scenarios(m, data.frame(
    scenario = c("A", "A", "A", "B"),
    input = c("hr_new", "time_horizon", "discount_timing", "time_horizon"),
    value = c("0.5", "10", "end", "2.51")))
  a <- pex_apply_scenario(m, "A")
  expect_equal(a$parameters$value, replace(m$parameters$value, 2, 0.5))
  expect_equal(a$parameters[, -3], m$parameters[, -3])
  expect_equal(a$calculations, m$calculations)
  expect_equal(a$settings$n_cycles, 120L)
  expect_equal(a$settings$discount_timing, "end")
  expect_equal(a$settings[c("cycle_length", "discount_costs", "correction")],
               m$settings[c("cycle_length", "discount_costs", "correction")])
  expect_equal(nrow(a$scenarios), 0)
  expect_equal(pex_apply_scenario(m, "B")$settings$n_cycles, 30L)
  sc <- pex_run_scenarios(m, scenarios = "B")
  expect_equal(unique(sc$runs$scenario), c("Base case", "B"))
  expect_match(sc$checks$message, "rounded", all = FALSE)
  expect_error(pex_apply_scenario(m, "C"), "not one of the scenarios")
})

test_that("pex_compare_scenarios compares every scenario with the comparator", {
  m <- pex_add_scenarios(pex_test_three_state(),
                         data.frame(scenario = "Cheap", input = "c_new", value = "250"))
  sc <- pex_run_scenarios(m)
  cmp <- pex_compare_scenarios(sc, wtp = 30000)
  expect_equal(cmp$scenario, c("Base case", "Cheap"))
  expect_equal(cmp$strategy, c("New", "New"))
  for (s in cmp$scenario) {
    r <- sc$runs[sc$runs$scenario == s, ]
    ref <- pex_compare(r$cost, r$qaly, r$strategy, "Old", 30000)
    row <- cmp[cmp$scenario == s, ]
    expect_equal(c(row$inc_cost, row$inc_qaly, row$icer, row$inmb),
                 c(ref$inc_cost, ref$inc_effect, ref$icer, ref$inmb))
    expect_equal(row$quadrant, ref$quadrant)
  }
  expect_equal(cmp$inmb_change, cmp$inmb - cmp$inmb[1])
  expect_equal(pex_compare_scenarios(sc, comparator = "New")$strategy, c("Old", "Old"))
  expect_error(pex_compare_scenarios(sc, "Old"), "comparator")
  expect_output(print(sc), "Cheap")
})

test_that("pex_run_scenarios names the scenario that cannot be run", {
  m <- pex_test_three_state()
  expect_error(pex_run_scenarios(m), "no scenarios")
  bad <- pex_add_scenarios(m, data.frame(scenario = c("Fine", "Broken"),
                                         input = c("c_new", "nothing"), value = "1"))
  expect_error(pex_run_scenarios(bad), "Broken")
  expect_s3_class(pex_run_scenarios(bad, scenarios = "Fine"), "pex_scenarios")
  expect_error(pex_run_scenarios(bad, scenarios = "Other"), "Other")
  risky <- pex_add_scenarios(m, data.frame(scenario = "Too likely", input = "p_HS",
                                           value = "1.5"))
  expect_error(pex_run_scenarios(risky), "Too likely")
})

test_that("a scenario can remove the time dependence of a state", {
  m <- pex_example("sick_sicker_time")
  name <- "Progression does not depend on time Sick"
  sc <- pex_run_scenarios(m, scenarios = name)
  x <- m
  changes <- m$scenarios[m$scenarios$scenario == name, ]
  for (k in seq_len(nrow(changes))) {
    x$calculations$expression[x$calculations$name == changes$input[k]] <- changes$value[k]
  }
  expect_equal(.pex_tracked_states(x), c(Healthy = 1L, Sick = 1L, Sicker = 1L, Dead = 1L))
  expect_equal(.pex_tracked_states(m)[["Sick"]], 75L)
  run <- sc$runs[sc$runs$scenario == name, ]
  expect_equal(run$cost, pex_run(x)$summary$cost)
  expect_equal(run$qaly, pex_run(x)$summary$qaly)
})

test_that("the PSA of a scenario is the PSA of the scenario's model", {
  m <- pex_example("hiv")
  base <- pex_run_psa(m, n_sim = 30, seed = 4)
  expect_null(base$scenario)
  expect_named(base$checks, c("section", "item", "message"))
  expect_identical(nrow(base$checks), 0L)
  for (s in c("Time horizon 10 years", "Lamivudine for 3 years")) {
    psa <- pex_run_psa(m, n_sim = 30, seed = 4, scenario = s)
    ref <- pex_run_psa(pex_apply_scenario(m, s), n_sim = 30, seed = 4)
    for (f in c("params", "cost", "qaly", "ly", "cost_undisc", "qaly_undisc", "ly_undisc")) {
      expect_identical(psa[[f]], ref[[f]])
    }
    expect_identical(psa$model, base$model)
    expect_identical(psa$scenario, s)
    expect_identical(as.list(psa$checks),
                     as.list(pex_run_scenarios(m, s)$checks[c("section", "item", "message")]))
    expect_identical(psa$params, base$params)
  }
  expect_false(identical(psa$cost, base$cost))
})

test_that("a scenario's PSA draws the same numbers, so only its changes differ", {
  m <- pex_add_scenarios(pex_test_three_state(), data.frame(
    scenario = "Faster", input = c("base_rate", "c_new"), value = c("0.3", "800")))
  base <- pex_run_psa(m, n_sim = 2000, seed = 9)
  psa <- pex_run_psa(m, n_sim = 2000, seed = 9, scenario = "Faster")
  same <- setdiff(colnames(base$params), c("base_rate", "c_new"))
  expect_identical(psa$params[, same], base$params[, same])
  expect_identical(unname(psa$params[, "c_new"]), rep(800, 2000))
  expect_identical(rank(psa$params[, "base_rate"]), rank(base$params[, "base_rate"]))
  expect_lt(abs(mean(psa$params[, "base_rate"]) - 0.3), 3 * 0.04 / sqrt(2000))
  expect_lt(abs(stats::sd(psa$params[, "base_rate"]) - 0.04), 0.004)
})

test_that("a scenario's PSA stops on an unknown scenario and on one that cannot run", {
  m <- pex_add_scenarios(pex_test_three_state(), data.frame(
    scenario = c("Broken", "Too likely"), input = c("nothing", "p_HS"), value = c("1", "1.5")))
  expect_error(pex_run_psa(m, n_sim = 5, scenario = "Other"),
               "pex_run_psa(): 'Other' is not one of the scenarios of the model.", fixed = TRUE)
  for (bad in list(c("Broken", "Too likely"), NA_character_, 1)) {
    expect_error(pex_run_psa(m, n_sim = 5, scenario = bad),
                 "pex_run_psa(): 'scenario' must be the name of one of the model's scenarios.",
                 fixed = TRUE)
  }
  expect_error(pex_run_psa(m, n_sim = 5, scenario = "Broken"),
               "Scenario 'Broken' cannot be applied", fixed = TRUE)
  expect_error(pex_run_psa(m, n_sim = 5, scenario = "Too likely"),
               "Scenario 'Too likely' cannot be run", fixed = TRUE)
  expect_error(pex_apply_scenario(m, 1),
               "pex_apply_scenario(): 'scenario' must be the name of one of the model's scenarios.",
               fixed = TRUE)
})

test_that("the PSA of every scenario is each scenario's PSA with the same seed", {
  m <- pex_example("hiv")
  all <- pex_run_psa_scenarios(m, n_sim = 30, seed = 4)
  expect_s3_class(all, "pex_psa_scenarios")
  named <- unique(m$scenarios$scenario)
  expect_named(all$runs, c("Base case", named))
  base <- pex_run_psa(m, n_sim = 30, seed = 4)
  expect_identical(all$runs[["Base case"]]$cost, base$cost)
  for (s in named) {
    ref <- pex_run_psa(m, n_sim = 30, seed = 4, scenario = s)
    for (f in c("params", "cost", "qaly", "checks")) expect_identical(all$runs[[s]][[f]], ref[[f]])
  }
  expect_named(pex_run_psa_scenarios(m, named[2L], n_sim = 30, seed = 4)$runs,
               c("Base case", named[2L]))
  ceac <- pex_ceac(all, c(0, 20000))
  expect_named(ceac, c("scenario", "wtp", "strategy", "prob", "optimal"))
  expect_equal(ceac[ceac$scenario == named[1L], -1L],
               pex_ceac(all$runs[[named[1L]]], c(0, 20000)), ignore_attr = TRUE)
  sm <- summary(all)
  b <- summary(base)
  first <- sm$table$scenario == "Base case"
  expect_identical(unique(sm$table$scenario), names(all$runs))
  expect_equal(sm$table$cost_mean[first], b$results$cost_mean)
  expect_equal(sm$table$prob_cost_effective[first], b$prob_cost_effective$prob)
  expect_true(is.na(sm$table$inmb_mean[first & sm$table$strategy == b$comparator]))
  expect_output(print(all), paste0("PSA of the base case and ", length(named), " scenarios, 30 ",
                                   "samples each"))
  expect_error(pex_run_psa_scenarios(m, "Other", n_sim = 5),
               "pex_run_psa_scenarios(): 'Other' is not a scenario of the model.", fixed = TRUE)
  expect_error(pex_run_psa_scenarios(pex_test_three_state(), n_sim = 5),
               "pex_run_psa_scenarios(): the model has no scenarios.", fixed = TRUE)
  broken <- pex_add_scenarios(pex_test_three_state(), data.frame(
    scenario = c("Fine", "Broken"), input = c("c_new", "nothing"), value = c("800", "1")))
  expect_error(pex_run_psa_scenarios(broken, n_sim = 5),
               "Scenario 'Broken' cannot be applied", fixed = TRUE)
})

test_that("a scenario's PSA keeps the warnings of its model that the base case does not have", {
  m <- pex_test_three_state()
  p <- m$parameters
  p$dist[p$name == "base_rate"] <- "normal"
  p$dist[p$name == "c_new"] <- "uniform"
  p$min[p$name == "c_new"] <- 300
  p$max[p$name == "c_new"] <- 700
  p$dsa_high[p$name == "u_S"] <- NA
  m$parameters <- p
  m <- pex_add_scenarios(m, data.frame(
    scenario = c("Rare", "Price", "Short"), input = c("base_rate", "c_new", "time_horizon"),
    value = c("0.12", "600", "7.4")))
  base <- pex_run_psa(m, n_sim = 20, seed = 1)
  rare <- pex_run_psa(m, n_sim = 20, seed = 1, scenario = "Rare")
  expect_identical(rare$checks$section, "Parameters")
  expect_identical(rare$checks$item, "base_rate")
  expect_match(rare$checks$message, "Parameter 'base_rate': its normal distribution gives values below 0",
               fixed = TRUE)
  price <- pex_run_psa(m, n_sim = 20, seed = 1, scenario = "Price")
  expect_identical(as.list(price$checks), list(
    section = "Parameters", item = "c_new",
    message = paste0("Parameter 'c_new': its uniform distribution is drawn from its minimum to its ",
                     "maximum (300 to 700) whatever its value, so the PSA does not use the ",
                     "scenario's value (600).")))
  expect_identical(price$params, base$params)
  short <- pex_run_psa(m, n_sim = 20, seed = 1, scenario = "Short")
  expect_identical(as.list(short$checks), list(
    section = "Settings", item = "time_horizon",
    message = "A time horizon of 7.4 years is 7.4 cycles, rounded to 7 cycles (7 years)."))
  expect_output(print(summary(price)), "PSA results of scenario 'Price', mean (95% interval) over 20",
                fixed = TRUE)
  expect_output(print(summary(price)), "maximum (300 to 700) whatever its value", fixed = TRUE)
  expect_output(print(summary(base)), "PSA results, mean (95% interval) over 20 samples",
                fixed = TRUE)
  expect_identical(summary(short)$scenario, "Short")
  expect_null(summary(base)$scenario)
})

test_that("a scenario's PSA leaves out only the DSA warnings and writes its numbers in full", {
  m <- pex_test_three_state()
  m$parameters <- rbind(m$parameters, data.frame(
    name = c("cost_DSA", "c_big"), description = "", value = c(500, 70000),
    dist = c("normal", "uniform"), se = c(100, NA), min = c(NA, 50000), max = c(NA, 100000),
    dsa_low = c(400, NA), dsa_high = c(600, NA), source = "", unit = "", confidential = FALSE))
  m <- pex_add_scenarios(m, data.frame(scenario = "Cheap", input = c("cost_DSA", "c_big"),
                                       value = c("100", "60000")))
  checks <- pex_run_psa(m, n_sim = 20, seed = 1, scenario = "Cheap")$checks
  expect_identical(checks$item, c("cost_DSA", "c_big"))
  expect_match(checks$message[1], "Parameter 'cost_DSA': its normal distribution gives values below 0",
               fixed = TRUE)
  expect_identical(checks$message[2], paste0(
    "Parameter 'c_big': its uniform distribution is drawn from its minimum to its maximum ",
    "(50,000 to 100,000) whatever its value, so the PSA does not use the scenario's value (60,000)."))
})

test_that("pex_evppi_curve gives pex_evppi's EVPPI at each threshold", {
  psa <- pex_run_psa(pex_example("hiv"), n_sim = 300, seed = 1)
  pars <- c("rr_comb", "c_med_A")
  curve <- pex_evppi_curve(psa, wtp = c(5000, 0, 5000, 10000), parameters = pars)
  expect_s3_class(curve, "pex_evppi_curve")
  expect_identical(unique(curve$wtp), c(0, 5000, 10000))
  at <- pex_evppi(psa, 5000, parameters = pars)
  got <- curve[curve$wtp == 5000, ]
  expect_equal(got$evppi[match(at$parameter, got$parameter)], at$evppi)
  expect_equal(attr(curve, "evpi")$evpi, pex_evpi(psa, c(0, 5000, 10000))$evpi)
  expect_identical(length(unique(pex_evppi_curve(psa, parameters = "rr_comb")$wtp)), 11L)
  expect_error(pex_evppi_curve(psa, wtp = 1000), "two or more thresholds")
  expect_invisible(pex_plot_evppi_curve(curve))
})

test_that("pex_evsi studies events, gamma means and normal trials (D247)", {
  psa <- pex_run_psa(pex_example("hiv"), n_sim = 600, seed = 1)
  ev <- pex_evsi(psa, "rr_comb", "poisson", n = c(10, 20), wtp = 6300, followup = 2)
  expect_identical(attr(ev, "followup"), 2)
  expect_equal(pex_evsi(psa, "rr_comb", "poisson", n = c(20, 40), wtp = 6300)$evsi, ev$evsi)
  g <- pex_evsi(psa, "c_med_A", "gamma_known", n = c(10, 1000), sd = 500, wtp = 6300)
  expect_equal(pex_evsi(psa, "c_med_A", "gamma_known", n = c(40, 4000), sd = 1000,
                        wtp = 6300)$evsi, g$evsi)
  expect_true(all(is.finite(g$evsi) & g$evsi >= 0))
  tr <- pex_evsi(psa, c("c_med_A", "c_med_B"), "trial_normal", n = c(10, 100), sd = 1000,
                 wtp = 6300)
  expect_true(all(is.finite(tr$evsi) & tr$evsi >= 0))
  expect_true(.pex_is_evsi(tr) && .pex_is_evsi(ev))
  expect_match(.pex_evsi_study(ev), "followed for 2 years each")
  expect_error(pex_evsi(psa, "rr_comb", "poisson", sd = 1), "'sd' is only for")
  expect_error(pex_evsi(psa, "rr_comb", "binary", followup = 2),
               "'followup' is only for the designs")
  expect_error(pex_evsi(psa, c("c_med_A", "c_med_A"), "trial_normal", sd = 1),
               "use 'normal_known' with twice")
  expect_error(pex_evsi(psa, "c_med_A", "trial_normal", sd = 1), "two parameters")
})


test_that("pex_eligible, pex_uptake and pex_set_budget's uptake fill a budget (D268)", {
  expect_equal(pex_eligible(1e6, c(0.01, 0.5), years = 3, growth = 0.1), 5000 * 1.1^(0:2))
  u <- pex_uptake(5, peak = 0.6, years_to_peak = 4)
  expect_equal(u[c(2, 4, 5)], c(0.3, 0.6, 0.6))
  expect_equal(pex_uptake(3, 0.5, 2, "linear"), c(0.25, 0.5, 0.5))
  m <- pex_set_budget(pex_example("hiv"), eligible = c(100, 50), current = c(Monotherapy = 1),
                      uptake = c(0.2, 0.4), strategy = "Combination")
  b <- m$budget
  expect_equal(b$new[b$strategy == "Combination"], c(20, 20))
  expect_equal(b$new[b$strategy == "Monotherapy"], c(80, 30))
})

test_that("pex_severity applies the Dutch and Norwegian rules (D282)", {
  m <- pex_example("hiv")
  r <- pex_run(m)
  q <- r$summary$qaly[1L]
  nl <- suppressWarnings(pex_severity(r, general_qalys = q / (1 - 0.5), weights = "netherlands"))
  expect_equal(c(nl$weight, nl$wtp), c(2.5, 20000))
  no <- suppressWarnings(pex_severity(r, general_qalys = q + 13, weights = "norway"))
  expect_equal(c(no$weight, no$wtp), c(2.2, 275000))
  expect_warning(pex_severity(r, general_qalys = q + 13, weights = "norway"), "NOK")
})

test_that("pex_psa_drivers ranks the parameters that drive the INMB (D294)", {
  psa <- pex_run_psa(pex_example("hiv"), n_sim = 300, seed = 4)
  d <- pex_psa_drivers(psa)
  expect_true(attr(d, "r2") > 0 && attr(d, "r2") <= 1)
  expect_true(all(diff(abs(d$coefficient)) <= 0))
  dq <- psa$qaly[, 2] - psa$qaly[, 1]
  dc <- psa$cost[, 2] - psa$cost[, 1]
  top <- d$parameter[1L]
  y <- psa$model$settings$wtp * dq - dc
  expect_equal(d$r2_alone[1L], cor(psa$params[, top], y)^2)
})

test_that("pex_voi_by gives the EVPI and EVPPI of each scenario (D295)", {
  m <- pex_add_discount_scenarios(pex_example("hiv"))
  x <- pex_run_psa_scenarios(m, n_sim = 200, seed = 5)
  v <- pex_voi_by(x, wtp = 20000, parameters = "rr_comb")
  expect_equal(v$run, names(x$runs))
  expect_equal(v$evpi[1L], pex_evpi(x$runs[[1L]], 20000)$evpi)
  expect_true(all(v$rr_comb <= v$evpi + 1e-8))
})

test_that("pex_evsi values a study of a survival endpoint (D296)", {
  psa <- pex_run_psa(pex_example("hiv"), n_sim = 1000, seed = 6)
  big <- pex_evsi(psa, "rr_comb", "survival", n = 1e6, wtp = 6000, followup = 2)
  expect_equal(big$evsi, attr(big, "evppi"), tolerance = 0.1)
  tr <- pex_evsi(psa, "rr_comb", "trial_survival", n = c(20, 2000), wtp = 6000,
                 followup = 2, rate = 0.3)
  expect_identical(attr(tr, "rate"), 0.3)
  expect_identical(.pex_study_groups(tr), 2L)
  expect_true(tr$evsi[2L] >= tr$evsi[1L] && tr$evsi[2L] <= attr(tr, "evppi") * 1.1)
  expect_error(pex_evsi(psa, "rr_comb", "trial_survival"), "needs 'rate'")
  expect_error(pex_evsi(psa, "rr_comb", "survival", rate = 1), "only for the design")
})

test_that("pex_structural_psa mixes the scenarios' samples by their weights (D297)", {
  m <- pex_add_discount_scenarios(pex_example("hiv"))
  x <- pex_run_psa_scenarios(m, n_sim = 200, seed = 7)
  w <- c("Base case" = 3, "Time horizon 10 years" = 1)
  s <- pex_structural_psa(x, w, wtp = c(0, 6000))
  expect_equal(as.vector(table(s$structure)[names(w)]), c(150, 50))
  i <- which(s$structure == "Time horizon 10 years")
  expect_equal(s$cost[i, ], x$runs[["Time horizon 10 years"]]$cost[i, ])
  nb <- sapply(x$runs[names(w)], \(p) colMeans(6000 * p$qaly - p$cost))
  expect_equal(attr(s, "structure_value")$value[2L],
               max(sum(c(0.75, 0.25) * apply(nb, 2, max)) - max(nb %*% c(0.75, 0.25)), 0))
  expect_s3_class(s, "pex_psa")
  expect_true(is.data.frame(pex_ceac(s, wtp = c(0, 6000))))
})

test_that("sampling = 'sobol' gives randomly shifted Sobol points for the PSA (D299)", {
  set.seed(3)
  u <- .pex_sobol(256, 4)
  expect_true(all(apply(u, 2, \(v) identical(sort(floor(v * 256)), 0:255 + 0))))
  expect_true(all(table(floor(u[, 1] * 16), floor(u[, 2] * 16)) == 1))
  expect_error(.pex_sobol(4, 501), "up to 500")
  m <- pex_example("hiv")
  a <- pex_sample_parameters(m, 64, seed = 2, sampling = "sobol")
  expect_identical(a, pex_sample_parameters(m, 64, seed = 2, sampling = "sobol"))
  expect_false(identical(a, pex_sample_parameters(m, 64, seed = 3, sampling = "sobol")))
  psa <- pex_run_psa(m, n_sim = 64, seed = 2, sampling = "sobol")
  expect_identical(psa$sampling, "sobol")
  expect_equal(psa$params, a)
})

test_that("PSA samples keep the model's constraints (item 123)", {
  m <- pex_model(name = "t", parameters = data.frame(name = c("a", "b"), value = c(0.5, 0.6),
                                                       dist = "beta", se = 0.15),
                 constraints = data.frame(lower = "a", upper = "b"))
  x <- pex_sample_parameters(m, 2000, seed = 1)
  expect_true(all(x[, "a"] <= x[, "b"]))
  expect_gt(attr(x, "redrawn"), 0)
  bad <- m
  bad$parameters$value <- c(0.7, 0.6)
  expect_match(paste(pex_validate(bad)$message, collapse = " "), "base case breaks it")
})

test_that("a PSA samples only the chosen inputs (item 124)", {
  m <- pex_example("hiv")
  psa <- pex_run_psa(m, n_sim = 50, seed = 1, parameters = "rr_comb")
  varies <- apply(psa$params, 2L, \(v) length(unique(v)) > 1L)
  expect_identical(names(which(varies)), "rr_comb")
  expect_error(pex_run_psa(m, n_sim = 50, parameters = "c_zido"), "no distribution")
})

test_that("the DSA leaves out unused parameters and moves linked ones together (item 125)", {
  m <- pex_example("sick_sicker")
  d <- pex_run_dsa(m, linked = list(c("c_H", "c_S1")))
  expect_true("c_H & c_S1" %in% d$runs$parameter)
  expect_false(any(c("c_H", "c_S1") %in% d$runs$parameter))
  x <- unclass(m)
  x$parameters <- rbind(x$parameters, transform(x$parameters[1L, ], name = "unused_p"))
  d2 <- pex_run_dsa(.pex_as_model(x))
  expect_identical(d2$unused, "unused_p")
  expect_error(pex_run_dsa(m, linked = list(c("c_H", "nope"))), "not a parameter")
})

test_that("the EVSI's other methods agree with the regression (item 142)", {
  psa <- pex_run_psa(pex_example("thr"), n_sim = 1000, seed = 1)
  est <- vapply(c("regression", "importance", "gaussian"), function(m) {
    pex_evsi(psa, "u_successP", "normal_known", sd = 0.2, wtp = 2200, n = 250, method = m)$evsi
  }, 1)
  expect_true(all(est > 0))
  expect_lt(max(est) / min(est), 1.5)
  expect_error(pex_evsi(psa, c("omrPTHR", "omrRTHR"), "trial_binary", method = "gaussian"),
               "one parameter")
  expect_error(pex_evsi(psa, "u_successP", "normal_known", sd = 0.2, method = "importance",
                        se = TRUE), "regression method")
})

test_that("antithetic sampling draws mirrored pairs (item 177)", {
  u <- .pex_psa_uniforms(5, 2, "antithetic")
  expect_equal(u[1, ] + u[2, ], c(1, 1))
  expect_equal(u[3, ] + u[4, ], c(1, 1))
  expect_equal(nrow(u), 5)
  psa <- pex_run_psa(pex_example("hiv"), n_sim = 100, seed = 1, sampling = "antithetic")
  expect_equal(psa$sampling, "antithetic")
  expect_equal(.pex_psa_draws(psa, psa$model), 50 * ncol(psa$params) +
                 .pex_samples_draws(psa$model, 100))
})
