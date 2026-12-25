# Tests for R/pex_subgroups_f.R

pex_test_subgroups <- function(weights = c(1, 3)) {
  pex_set_subgroups(pex_test_three_state(),
                    data.frame(hr_new = c(0.5, 0.8), p_HD = c("p_HD * 2", "0.02")),
                    names = c("Frail", "Fit"), weights = weights,
                    descriptions = c("Twice the background mortality", ""))
}

test_that("pex_set_subgroups writes a row per subgroup and one per value", {
  m <- pex_test_subgroups()
  expect_equal(m$subgroups, data.frame(name = c("Frail", "Fit"),
                                       description = c("Twice the background mortality", ""),
                                       weight = c(1, 3)))
  expect_equal(m$subgroup_values, data.frame(subgroup = c("Frail", "Frail", "Fit", "Fit"),
                                             input = c("hr_new", "p_HD", "hr_new", "p_HD"),
                                             value = c("0.5", "p_HD * 2", "0.8", "0.02")))
  expect_false(any(pex_validate(m)$section == "Subgroups"))
  plain <- pex_set_subgroups(m, data.frame(c_new = c(0.1 + 0.2, 250)))
  expect_equal(plain$subgroups$name, c("1", "2"))
  expect_equal(plain$subgroups$weight, c(NA_real_, NA_real_))
  expect_equal(plain$subgroup_values$value, c("0.30000000000000004", "250"))
  expect_equal(plain$subgroup_values$input, c("c_new", "c_new"))
})

test_that("pex_set_subgroups refuses tables it cannot store", {
  m <- pex_test_three_state()
  expect_error(pex_set_subgroups(m, list(hr_new = 1)), "data frame")
  expect_error(pex_set_subgroups(m, data.frame(age = 60)), "'age' is not a parameter")
  expect_error(pex_set_subgroups(m, data.frame(hr_new = 0.5, discount_costs = 0)),
               "'discount_costs' is a setting")
  expect_error(pex_set_subgroups(m, data.frame(hr_new = c(0.5, NA))),
               "Subgroup '2': give the value of 'hr_new'")
  expect_error(pex_set_subgroups(m, data.frame(hr_new = c(0.5, 1)), names = c("A", "A")),
               "more than once")
  expect_error(pex_set_subgroups(m, data.frame(hr_new = 0.5), names = c("A", "B")),
               "names")
  expect_error(pex_set_subgroups(m, data.frame(hr_new = c(0.5, 1)), weights = 1), "weights")
  expect_error(pex_set_subgroups(m, data.frame(hr_new = c(0.5, 1)), weights = c(1, -1)),
               "at least 0")
})

test_that("each subgroup is a run of the model changed by hand, and the population their weighted mean", {
  sg <- pex_run_subgroups(pex_test_subgroups())
  expect_s3_class(sg, "pex_subgroups")
  expect_equal(unique(sg$runs$subgroup), c("Base case", "Frail", "Fit", "Population"))
  expect_equal(unique(sg$runs$weight), c(NA, 0.25, 0.75, 1))
  expect_equal(sg$runs$strategy, rep(c("Old", "New"), 4))
  totals <- function(model) unname(as.list(pex_run(model)$summary[c("cost", "qaly", "ly")]))
  result <- function(name) {
    unname(as.list(sg$runs[sg$runs$subgroup == name, c("cost", "qaly", "ly")]))
  }
  frail <- fit <- pex_test_three_state()
  frail$parameters$value[frail$parameters$name == "hr_new"] <- 0.5
  frail$calculations$expression[frail$calculations$name == "p_HD"] <- "(0.01 + 0.001 * cycle) * 2"
  fit$parameters$value[fit$parameters$name == "hr_new"] <- 0.8
  fit$calculations$expression[fit$calculations$name == "p_HD"] <- "0.02"
  expect_equal(result("Base case"), totals(pex_test_three_state()))
  expect_equal(result("Frail"), totals(frail))
  expect_equal(result("Fit"), totals(fit))
  expect_equal(result("Population"), Map(\(a, b) 0.25 * a + 0.75 * b, result("Frail"),
                                         result("Fit")))
  expect_equal(nrow(sg$checks), 0)
})

test_that("a subgroup of a model with cycles can have a time horizon of its own", {
  m <- pex_set_subgroups(pex_test_three_state(),
                         data.frame(hr_new = c(0.5, 0.8), time_horizon = c(5, 7.4)),
                         names = c("Older", "Younger"), weights = c(1, 3))
  sg <- pex_run_subgroups(m)
  totals <- function(model) unname(as.list(pex_run(model)$summary[c("cost", "qaly", "ly")]))
  result <- function(name) {
    unname(as.list(sg$runs[sg$runs$subgroup == name, c("cost", "qaly", "ly")]))
  }
  older <- younger <- pex_test_three_state()
  older$parameters$value[older$parameters$name == "hr_new"] <- 0.5
  older$settings$n_cycles <- 5L
  younger$parameters$value[younger$parameters$name == "hr_new"] <- 0.8
  younger$settings$n_cycles <- 7L
  expect_equal(result("Older"), totals(older))
  expect_equal(result("Younger"), totals(younger))
  expect_equal(result("Population"), Map(\(a, b) 0.25 * a + 0.75 * b, result("Older"),
                                         result("Younger")))
  expect_equal(sg$checks$subgroup, "Younger")
  expect_match(sg$checks$message, "7.4 years is 7.4 cycles, rounded to 7 cycles")
  expect_true("time_horizon" %in% .pex_grid_columns("subgroup_values", m)[[2L]]$options)

  x <- unclass(m)
  x$subgroup_values$value[x$subgroup_values$input == "time_horizon"] <- c("abc", "0.2")
  ch <- .pex_subgroup_changes(.pex_as_model(x))$values
  problem <- ch$problem[ch$input == "time_horizon"]
  expect_match(problem[1], "'abc'.*not a number of years")
  expect_match(problem[2], "between one cycle and")
  tree <- pex_example("diet_tree")
  expect_error(pex_set_subgroups(tree, data.frame(time_horizon = 5)),
               "'time_horizon' is a setting, which every subgroup shares")
})

test_that("subgroups without weights count equally", {
  r <- pex_run_subgroups(pex_test_subgroups(weights = NULL))$runs
  expect_equal(r$weight[r$subgroup %in% c("Frail", "Fit")], rep(0.5, 4))
  expect_equal(r$qaly[r$subgroup == "Population"],
               (r$qaly[r$subgroup == "Frail"] + r$qaly[r$subgroup == "Fit"]) / 2)
})

test_that("the PSA of every subgroup is each subgroup's PSA, and the population their mean", {
  all <- pex_run_psa_subgroups(pex_test_subgroups(), n_sim = 20, seed = 3)
  expect_s3_class(all, "pex_psa_subgroups")
  expect_named(all$runs, c("Base case", "Frail", "Fit", "Population"))
  expect_equal(unname(all$weights), c(0.25, 0.75))
  frail <- pex_test_three_state()
  frail$parameters$value[frail$parameters$name == "hr_new"] <- 0.5
  frail$calculations$expression[frail$calculations$name == "p_HD"] <- "(0.01 + 0.001 * cycle) * 2"
  for (run in list(list("Base case", pex_test_three_state()), list("Frail", frail))) {
    one <- pex_run_psa(run[[2]], n_sim = 20, seed = 3)
    for (f in c("params", "cost", "qaly", "ly")) {
      expect_equal(all$runs[[run[[1]]]][[f]], one[[f]], label = paste(run[[1]], f))
    }
  }
  pop <- all$runs$Population
  expect_equal(pop$qaly, 0.25 * all$runs$Frail$qaly + 0.75 * all$runs$Fit$qaly)
  expect_equal(pop$params, all$runs[["Base case"]]$params)
  sm <- summary(all)
  expect_equal(unique(sm$table$subgroup), names(all$runs))
  expect_equal(sm$table$cost_mean[sm$table$subgroup == "Population"], unname(colMeans(pop$cost)))
  expect_output(print(all), "PSA of the base case, 2 subgroups and their population")
  cc <- pex_ceac(all, c(0, 20000))
  expect_equal(names(cc)[1:2], c("subgroup", "wtp"))
  expect_equal(cc[cc$subgroup == "Fit", -1], pex_ceac(all$runs$Fit, c(0, 20000)),
               ignore_attr = TRUE)
  grDevices::pdf(NULL)
  expect_no_error(pex_plot_ceac(cc))
  grDevices::dev.off()
  expect_error(pex_run_psa_subgroups(pex_test_three_state(), n_sim = 10), "has no subgroups")
})

test_that("pex_compare_subgroups gives the population's ICER from its mean costs and QALYs", {
  sg <- pex_run_subgroups(pex_test_subgroups())
  cmp <- pex_compare_subgroups(sg, wtp = 30000)
  expect_equal(names(cmp), c("subgroup", "weight", "strategy", "comparator", "inc_cost",
                             "inc_qaly", "icer", "inmb", "quadrant", "cost_effective"))
  expect_equal(cmp$subgroup, c("Base case", "Frail", "Fit", "Population"))
  expect_equal(cmp$weight, c(NA, 0.25, 0.75, 1))
  for (s in cmp$subgroup) {
    r <- sg$runs[sg$runs$subgroup == s, ]
    ref <- pex_compare(r$cost, r$qaly, r$strategy, "Old", 30000)
    row <- cmp[cmp$subgroup == s, ]
    expect_equal(c(row$inc_cost, row$inc_qaly, row$icer, row$inmb),
                 c(ref$inc_cost, ref$inc_effect, ref$icer, ref$inmb))
    expect_equal(row$quadrant, ref$quadrant)
  }
  pop <- cmp[cmp$subgroup == "Population", ]
  sub <- cmp[cmp$subgroup %in% c("Frail", "Fit"), ]
  expect_equal(pop$inc_cost, sum(sub$weight * sub$inc_cost))
  expect_equal(pop$icer, pop$inc_cost / pop$inc_qaly)
  expect_false(isTRUE(all.equal(pop$icer, sum(sub$weight * sub$icer))))
  expect_equal(pex_compare_subgroups(sg, comparator = "New")$strategy, rep("Old", 4))
  expect_error(pex_compare_subgroups(sg, "Old"), "comparator")
  expect_error(pex_compare_subgroups(list()), "pex_run_subgroups")
  expect_output(print(sg), "Frail +25%")
  expect_output(print(sg), "Population +100%")
})

test_that("the subgroup tables and print give a tree's small QALYs enough decimals", {
  m <- pex_example("migraine_tree")
  sg <- pex_run_subgroups(pex_set_subgroups(m, data.frame(p_relief_sumatriptan = c(0.5, 0.6)),
                                           names = c("Low", "High")))
  cmp <- pex_compare_subgroups(sg)
  expect_identical(.pex_subgroup_table(cmp)$`Inc. QALYs`, .pex_fmt(cmp$inc_qaly, 5))
  expect_output(print(sg), .pex_fmt(cmp$inc_qaly[2], 5), fixed = TRUE)
  runs <- data.frame(subgroup = c("Low", "High"), weight = c(0.5, 0.5), cost = c(22, 5),
                     qaly = c(0.00114, 0.00055), ly = c(0.0027, 0.0027))
  tab <- .pex_subgroup_runs_table(runs)
  expect_identical(tab$QALYs, c("0.00114", "0.00055"))
  expect_identical(tab$`Life years`, c("0.0027", "0.0027"))
})

test_that("print.pex_subgroups shows the first ten warnings", {
  sg <- pex_run_subgroups(pex_test_subgroups())
  sg$checks <- data.frame(subgroup = as.character(1:12), section = "Settings", item = "",
                          message = paste("warning", 1:12))
  out <- capture.output(print(sg))
  expect_true(any(grepl("warning 10$", out)))
  expect_false(any(grepl("warning 11", out)))
  expect_true(any(grepl("and 2 more in the checks element", out)))
})

test_that("pex_run_subgroups refuses a model without subgroups or with rows it cannot use", {
  expect_error(pex_run_subgroups(pex_test_three_state()), "no subgroups")
  x <- unclass(pex_test_three_state())
  x$subgroups <- data.frame(name = c("S", "T"), weight = c(-1, 1))
  x$subgroup_values <- data.frame(subgroup = c("S", "T"), input = "hr_new", value = "0.5")
  expect_error(pex_run_subgroups(.pex_as_model(x)), "Subgroup 'S'.*at least 0")
  x$subgroups$weight <- NA
  x$subgroup_values <- data.frame(subgroup = c("S", "T"), input = "p_SD", value = c("0.2", "1.5"))
  expect_error(pex_run_subgroups(.pex_as_model(x)), "Subgroup 'T' cannot be run")
})

test_that("weights given as text that is not a number are not taken for blank weights", {
  x <- unclass(pex_test_three_state())
  x$subgroups <- data.frame(name = c("S", "T"), weight = c("25%", "75%"))
  x$subgroup_values <- data.frame(subgroup = c("S", "T"), input = "hr_new", value = c("0.5", "0.7"))
  m <- .pex_as_model(x)
  expect_true(all(is.nan(m$subgroups$weight)))
  ch <- pex_validate(m)
  expect_true(any(grepl("Subgroup 'S': the weight must be a number of at least 0", ch$message)))
  expect_error(pex_run_subgroups(m), "Subgroup 'T': the weight must be a number")
  x$subgroups$weight <- c(" 1 ", "NA")
  expect_equal(.pex_as_model(x)$subgroups$weight, c(1, NA))
})

test_that("a weight of text given once for all subgroups or in a matrix is not taken for blank", {
  x <- unclass(pex_test_three_state())
  x$subgroup_values <- data.frame(subgroup = c("S", "T"), input = "hr_new", value = c("0.5", "0.7"))
  x$subgroups <- list(name = c("S", "T"), weight = "25%")
  expect_true(all(is.nan(.pex_as_model(x)$subgroups$weight)))
  x$subgroups <- cbind(name = c("S", "T"), weight = c("25%", "75%"))
  expect_true(all(is.nan(.pex_as_model(x)$subgroups$weight)))
  x$subgroups <- cbind(name = c("S", "T"), weight = c("1", "3"))
  expect_equal(.pex_as_model(x)$subgroups$weight, c(1, 3))
  x$subgroups <- list(name = c("S", "T"), weight = 2)
  expect_equal(.pex_as_model(x)$subgroups$weight, c(2, 2))
})

test_that("a model with one strategy runs its subgroups", {
  x <- unclass(pex_test_three_state())
  x$strategies <- x$strategies[1, , drop = FALSE]
  x$transitions <- x$transitions[x$transitions$strategy != "New", ]
  x$state_values <- x$state_values[x$state_values$strategy != "New", ]
  m <- pex_set_subgroups(.pex_as_model(x), data.frame(base_rate = c(0.1, 0.3)))
  sg <- pex_run_subgroups(m)
  expect_equal(sg$runs$subgroup, c("Base case", "1", "2", "Population"))
  expect_equal(sg$runs$cost[4], mean(sg$runs$cost[2:3]))
  expect_equal(nrow(pex_compare_subgroups(sg)), 0L)
  expect_output(print(sg), "2 subgroups")
})

test_that("a partitioned survival model and a simulation run their subgroups", {
  psm <- pex_set_subgroups(pex_test_psm(), data.frame(hr = c(0.4, 0.9)), names = c("A1", "A2"))
  sg <- pex_run_subgroups(psm)
  changed <- pex_test_psm()
  changed$parameters$value[changed$parameters$name == "hr"] <- 0.9
  expect_equal(sg$runs$cost[sg$runs$subgroup == "A2"], pex_run(changed)$summary$cost)
  des <- pex_set_subgroups(pex_test_des(), data.frame(cost_on = c(10, 1000)),
                           names = c("Low", "High"), weights = c(3, 1))
  r <- pex_run_subgroups(des)$runs
  high <- pex_test_des()
  high$parameters$value[high$parameters$name == "cost_on"] <- 1000
  expect_equal(r$cost[r$subgroup == "High"], pex_run(high)$summary$cost)
  expect_equal(r$cost[r$subgroup == "Population"],
               0.75 * r$cost[r$subgroup == "Low"] + 0.25 * r$cost[r$subgroup == "High"])
})

test_that("pex_cohort_mix pools subgroups of ages and sexes by weight (D289)", {
  m <- pex_model(
    name = "Age", strategies = "A",
    states = data.frame(name = c("Well", "Dead"), initial = c(1, 0), dead = c(FALSE, TRUE)),
    parameters = data.frame(name = c("age_start", "male"), value = c(60, 0)),
    transitions = data.frame(strategy = "", from = c("Well", "Well", "Dead"),
                             to = c("Well", "Dead", "Dead"),
                             expression = c("C", paste(
                               "1 - exp(-0.01 * exp(0.08 * (age_start + time - 50)) *",
                               "(1 + 0.3 * male))"), "1")),
    state_values = data.frame(strategy = "", state = "Well", value = "utility",
                              expression = "1"),
    settings = pex_settings(n_cycles = 30))
  mix <- pex_cohort_mix(m, c(50, 70), c(1, 3), male_share = 0.5)
  r <- pex_run_subgroups(mix)$runs
  one <- \(a, s) {
    x <- m
    x$parameters$value[x$parameters$name == "age_start"] <- a
    x$parameters$value[x$parameters$name == "male"] <- s
    pex_run(x)$summary$qaly
  }
  pooled <- (one(50, 1) + one(50, 0) + 3 * one(70, 1) + 3 * one(70, 0)) / 8
  expect_equal(r$qaly[r$subgroup == .pex_population_label], pooled)
  expect_error(pex_cohort_mix(m, 50, age = "age0"), "age parameter")
})
