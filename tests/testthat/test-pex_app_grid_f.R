# Tests for R/pex_app_grid_f.R

grid_ids <- function(g) setNames(g$rows$name, g$rows$.id)

test_that("states grid propagates renames, additions and deletions", {
  m <- pex_test_three_state()
  g <- .pex_grid_get(m, "states")
  expect_equal(g$rows$name, m$states$name)
  rows <- g$rows
  rows$name[2] <- "Ill"
  rows <- rbind(rows, data.frame(.id = "new1", name = "Cured", description = "",
                                 initial = 0, dead = FALSE, max_cycle_in_state = NA))
  rows <- rows[rows$name != "Dead", ]
  out <- .pex_grid_set(m, "states", rows, ids = grid_ids(g))
  m2 <- out$model
  expect_null(out$error)
  expect_equal(m2$states$name, c("Healthy", "Ill", "Cured"))
  expect_false(any(c(m2$transitions$from, m2$transitions$to) %in% c("Sick", "Dead")))
  expect_true(any(m2$transitions$from == "Ill"))
  expect_true(all(m2$state_values$state %in% m2$states$name))
  expect_equal(unname(out$ids), m2$states$name)
})

test_that("states grid swaps names without mixing up transitions", {
  m <- pex_test_three_state()
  g <- .pex_grid_get(m, "states")
  rows <- g$rows
  rows$name[1:2] <- c("Sick", "Healthy")
  m2 <- .pex_grid_set(m, "states", rows, ids = grid_ids(g))$model
  old_p <- m$transitions$expression[m$transitions$from == "Sick" &
                                       m$transitions$to == "Dead"]
  expect_equal(m2$transitions$expression[m2$transitions$from == "Healthy" &
                                            m2$transitions$to == "Dead"], old_p)
})

test_that("states grid rejects duplicate or empty names", {
  m <- pex_test_three_state()
  g <- .pex_grid_get(m, "states")
  rows <- g$rows
  rows$name[2] <- "Healthy"
  out <- .pex_grid_set(m, "states", rows, ids = grid_ids(g))
  expect_match(out$error, "unique")
  expect_identical(out$model, m)
  rows$name[2] <- " "
  expect_match(.pex_grid_set(m, "states", rows, ids = grid_ids(g))$error, "empty")
})

test_that("a blank share is zero, and every number cell refuses text", {
  m <- pex_test_three_state()
  g <- .pex_grid_get(m, "states")
  rows <- g$rows
  rows$initial <- c("1", "", "0")
  m2 <- .pex_grid_set(m, "states", rows, ids = grid_ids(g))$model
  expect_equal(m2$states$initial, c(1, 0, 0))
  rows$initial[3] <- "0,5"
  out <- .pex_grid_set(m, "states", rows, ids = grid_ids(g))
  expect_match(out$error, "Share at start in row 3 \\('Dead'\\): '0,5' is not a number")
  expect_identical(out$model, m)
  p <- .pex_grid_get(m, "parameters")$rows
  p$dsa_low[1] <- "0,4"
  out <- .pex_grid_set(m, "parameters", p)
  expect_match(out$error, "DSA low in row 1 \\('base_rate'\\): '0,4' is not a number")
  expect_identical(out$model, m)
})

test_that("the grids read numbers as the browser marks them, in decimal notation only", {
  m <- pex_test_three_state()
  p <- .pex_grid_get(m, "parameters")$rows
  p$dsa_low[1] <- "1e"
  out <- .pex_grid_set(m, "parameters", p)
  expect_match(out$error, "DSA low in row 1 \\('base_rate'\\): '1e' is not a number")
  p <- .pex_grid_get(m, "parameters")$rows
  p$value[4] <- "0x1A"
  out <- .pex_grid_set(m, "parameters", p)
  expect_match(out$error, "Value in row 4 \\(.*\\): '0x1A' is not a number")
  js <- readLines(system.file("pexeasy", "www", "pex-grid.js", package = "PExEasy"))
  number <- sub("^ *var NUMBER = /(.*)/;$", "\\1", grep("var NUMBER = ", js, value = TRUE))
  expect_identical(number, .pex_number_pattern)
})

test_that("states grid keeps the time limit of a state and refuses text there", {
  m <- pex_example("sick_sicker_time")
  g <- .pex_grid_get(m, "states")
  expect_true("max_cycle_in_state" %in% vapply(g$columns, `[[`, "", "key"))
  rows <- g$rows
  rows$max_cycle_in_state <- c("", "12", "", "")
  m2 <- .pex_grid_set(m, "states", rows, ids = grid_ids(g))$model
  expect_equal(m2$states$max_cycle_in_state, c(NA, 12, NA, NA))
  rows$max_cycle_in_state[2] <- "12,5"
  out <- .pex_grid_set(m, "states", rows, ids = grid_ids(g))
  expect_match(out$error, "row 2 \\('Sick'\\): '12,5' is not a number")
  expect_identical(out$model, m)
})

test_that("strategies grid renames, copies new strategies and updates comparator", {
  m <- pex_test_three_state()
  g <- .pex_grid_get(m, "strategies")
  rows <- g$rows
  rows$name[1] <- "Usual care"
  rows <- rbind(rows, data.frame(.id = "n1", name = "Newer", description = "", excluded = FALSE))
  m2 <- .pex_grid_set(m, "strategies", rows, ids = grid_ids(g))$model
  expect_equal(m2$strategies$name, c("Usual care", "New", "Newer"))
  expect_equal(m2$settings$comparator, "Usual care")
  expect_equal(
    m2$transitions[m2$transitions$strategy == "Newer", c("from", "to", "expression")],
    m2$transitions[m2$transitions$strategy == "Usual care", c("from", "to", "expression")],
    ignore_attr = TRUE)
  expect_equal(sum(m2$state_values$strategy == "Newer"),
               sum(m2$state_values$strategy == "Usual care"))
})

test_that("a strategy added in the strategies grid starts with the shares of the health states", {
  m <- pex_add_initial_shares(pex_test_three_state(), data.frame(
    strategy = "Old", state = c("Healthy", "Sick"), expression = c("C", "0.3")))
  g <- .pex_grid_get(m, "strategies")
  rows <- rbind(g$rows, data.frame(.id = "n1", name = "Newer", description = "", excluded = FALSE))
  m2 <- .pex_grid_set(m, "strategies", rows, ids = grid_ids(g))$model
  expect_equal(m2$strategies$name, c("Old", "New", "Newer"))
  expect_equal(m2$initial_shares$strategy, c("Old", "Old"))
  expect_equal(sum(m2$transitions$strategy == "Newer"), sum(m2$transitions$strategy == "Old"))
})

test_that("a copied strategy has the formulas and results of the original", {
  m <- pex_example("hiv")
  m$entry_values <- data.frame(strategy = c("Monotherapy", "Combination"), state = "Death",
                               value = "medical", expression = c("100", "200"))
  m <- .pex_as_model(m)
  m2 <- .pex_copy_strategy(m, "Combination", "Combination B")
  expect_equal(m2$strategies$name, c("Monotherapy", "Combination", "Combination B"))
  expect_equal(m2$strategies$description[3], m$strategies$description[2])
  for (sec in c("transitions", "state_values", "entry_values")) {
    old <- m[[sec]]
    expect_equal(m2[[sec]][seq_len(nrow(old)), ], old, ignore_attr = TRUE)
    copy <- m2[[sec]][m2[[sec]]$strategy == "Combination B", ]
    orig <- old[old$strategy == "Combination", ]
    expect_equal(copy[names(copy) != "strategy"], orig[names(orig) != "strategy"],
                 ignore_attr = TRUE)
  }
  expect_identical(m2$settings, m$settings)
  s <- pex_run(m2)$summary
  expect_equal(s[s$strategy == "Combination B", -1], s[s$strategy == "Combination", -1],
               ignore_attr = TRUE)
})

test_that(".pex_grid_spread sets the cells an edit changed in every strategy", {
  m <- .pex_copy_strategy(pex_test_three_state(), "New", "Newer")
  g <- .pex_grid_get(m, "transitions", "New")
  rows <- g$rows
  rows$k3[rows$from == "Sick"] <- "p_SD * 2"
  rows$k1[rows$from == "Sick"] <- ""
  after <- .pex_grid_set(m, "transitions", rows, context = g$context)$model
  spread <- .pex_grid_spread(m, after, "transitions", "New")
  cell <- function(model, s, from, to) {
    tr <- model$transitions
    tr$expression[tr$strategy == s & tr$from == from & tr$to == to]
  }
  for (s in c("Old", "New", "Newer")) {
    expect_equal(cell(spread, s, "Sick", "Dead"), "p_SD * 2")
    expect_length(cell(spread, s, "Sick", "Healthy"), 0L)
    expect_equal(cell(spread, s, "Sick", "Sick"), "C")
  }
  expect_equal(cell(spread, "Old", "Healthy", "Sick"), "p_HS")
  expect_equal(cell(spread, "Newer", "Healthy", "Sick"), "p_HS_new")
  expect_equal(nrow(spread$transitions), nrow(m$transitions) - 3L)
  expect_identical(.pex_grid_spread(m, m, "transitions", "New"), m)

  g <- .pex_grid_get(m, "state_values", "Old")
  rows <- g$rows
  rows$k2[rows$state == "Sick"] <- "1500"
  after <- .pex_grid_set(m, "state_values", rows, context = g$context)$model
  sv <- .pex_grid_spread(m, after, "state_values", "Old")$state_values
  cost <- \(s, state) sv$expression[sv$strategy == s & sv$state == state & sv$value == "cost"]
  expect_equal(vapply(c("Old", "New", "Newer"), cost, "", "Sick"),
               c(Old = "1500", New = "1500", Newer = "1500"))
  expect_equal(vapply(c("Old", "New", "Newer"), cost, "", "Healthy"),
               c(Old = "100", New = "100 + c_new", Newer = "100 + c_new"))
})

test_that("cost category renames propagate to values", {
  m <- pex_example("hiv")
  g <- .pex_grid_get(m, "cost_categories")
  rows <- g$rows
  rows$name[rows$name == "drug"] <- "drugs"
  m2 <- .pex_grid_set(m, "cost_categories", rows, ids = grid_ids(g))$model
  expect_false(any(m2$state_values$value == "drug"))
  expect_equal(sum(m2$state_values$value == "drugs"),
               sum(m$state_values$value == "drug"))
  rows$name[rows$name == "drugs"] <- "utility"
  out <- .pex_grid_set(m, "cost_categories", rows, ids = grid_ids(g))
  expect_match(out$error, "reserved")
  expect_identical(out$model, m)
})

test_that("cost categories say whether their costs in the states are per cycle or per year", {
  m <- pex_test_budget()
  g <- .pex_grid_get(m, "cost_categories")
  expect_equal(vapply(g$columns, `[[`, "", "key"),
               c("name", "description", "unit", "perspective"))
  rows <- g$rows
  rows$unit <- c("year", "cycle")
  m2 <- .pex_grid_set(m, "cost_categories", rows, ids = grid_ids(g))$model
  expect_equal(m2$cost_categories$unit, c("year", "cycle"))
  labels <- vapply(.pex_grid_get(m2, "state_values")$columns, `[[`, "", "label")
  expect_true(all(c("Cost: drug (per year)", "Cost: care (per cycle)") %in% labels))
  tree <- .pex_grid_get(pex_example("diet_tree"), "cost_categories")
  expect_equal(vapply(tree$columns, `[[`, "", "key"), c("name", "description", "perspective"))
})

test_that("renaming a parameter, calculation or table rewrites the formulas", {
  m <- pex_test_three_state()
  g <- .pex_grid_get(m, "parameters")
  rows <- g$rows
  rows$name[rows$name == "base_rate"] <- "rate_sick"
  out <- .pex_grid_set(m, "parameters", rows, ids = grid_ids(g))
  expect_equal(out$model$calculations$expression[1:2],
               c("rate_to_prob(rate_sick * hr_new)", "rate_to_prob(rate_sick)"))
  expect_equal(out$changed, "calculations")
  expect_equal(pex_run(out$model)$summary, pex_run(m)$summary)

  g <- .pex_grid_get(out$model, "calculations")
  rows <- g$rows
  rows$name[rows$name == "p_HS"] <- "p_sick"
  out <- .pex_grid_set(out$model, "calculations", rows, ids = grid_ids(g))
  expect_equal(out$model$transitions$expression[2], "p_sick")
  expect_equal(out$changed, "transitions")

  # A name that is already used, or not a valid name, is not propagated.
  g <- .pex_grid_get(out$model, "calculations")
  for (bad in c("p_SD", "2nd", "cycle")) {
    rows <- g$rows
    rows$name[rows$name == "p_sick"] <- bad
    res <- .pex_grid_set(out$model, "calculations", rows, ids = grid_ids(g))
    expect_equal(res$model$transitions$expression[2], "p_sick", info = bad)
    expect_length(res$changed, 0)
  }

  m <- pex_example("thr")
  g <- .pex_grid_get(m, "tables")
  rows <- g$rows
  rows$name[rows$name == "mr_male"] <- "mortality_men"
  out <- .pex_grid_set(m, "tables", rows, ids = grid_ids(g))
  expect_match(out$model$calculations$expression, "lookup(mortality_men, age)",
               fixed = TRUE, all = FALSE)
  rows$name[which(rows$name == "mortality_men")[1]] <- "mr_male"
  out <- .pex_grid_set(m, "tables", rows, ids = grid_ids(g))
  expect_length(out$changed, 0)
})

test_that("names moved to other rows are not passed on to formulas", {
  m <- pex_test_three_state()
  g <- .pex_grid_get(m, "parameters")
  for (moved in list(c("hr_new", "base_rate"), c("hr_new", "hr_2"))) {
    rows <- g$rows
    rows$name[1:2] <- moved
    out <- .pex_grid_set(m, "parameters", rows, ids = grid_ids(g))
    expect_equal(out$model$calculations$expression, m$calculations$expression)
    expect_length(out$changed, 0)
  }
})

test_that("scenarios grid offers the inputs and follows renames", {
  m <- pex_add_scenarios(pex_test_three_state(), data.frame(
    scenario = "A", input = c("hr_new", "p_HS"),
    value = c("0.5", "rate_to_prob(base_rate / 2)")))
  g <- .pex_grid_get(m, "scenarios")
  input <- Filter(\(col) col$key == "input", g$columns)[[1]]
  expect_equal(input$options, c(m$parameters$name, m$calculations$name, "discount_costs",
                                "discount_effects", "time_horizon", "correction",
                                "discount_timing", "discount_steps"))
  rows <- g$rows
  rows$value[1] <- "0.4"
  expect_equal(.pex_grid_set(m, "scenarios", rows)$model$scenarios$value[1], "0.4")

  g <- .pex_grid_get(m, "parameters")
  rows <- g$rows
  rows$name[rows$name == "base_rate"] <- "rate_sick"
  rows$name[rows$name == "hr_new"] <- "hr"
  out <- .pex_grid_set(m, "parameters", rows, ids = grid_ids(g))
  expect_equal(out$model$scenarios$input, c("hr", "p_HS"))
  expect_equal(out$model$scenarios$value, c("0.5", "rate_to_prob(rate_sick / 2)"))
  expect_true("scenarios" %in% out$changed)
  g <- .pex_grid_get(out$model, "calculations")
  rows <- g$rows
  rows$name[rows$name == "p_HS"] <- "p_sick"
  out <- .pex_grid_set(out$model, "calculations", rows, ids = grid_ids(g))
  expect_equal(out$model$scenarios$input, c("hr", "p_sick"))
})

test_that("subgroups grids offer the subgroups and inputs, and follow renames and deletions", {
  m <- pex_set_subgroups(pex_test_three_state(),
                         data.frame(hr_new = c(0.5, 0.8), p_HS = c("p_HS * 2", "p_HS")),
                         names = c("Frail", "Fit"), weights = c(1, 3))
  g <- .pex_grid_get(m, "subgroups")
  expect_equal(vapply(g$columns, `[[`, "", "key"), c("name", "description", "weight"))
  expect_equal(g$rows$name, c("Frail", "Fit"))
  gv <- .pex_grid_get(m, "subgroup_values")
  expect_equal(vapply(gv$columns, `[[`, "", "key"), c("subgroup", "input", "value"))
  expect_equal(gv$columns[[1]]$options, c("Frail", "Fit"))
  expect_equal(gv$columns[[2]]$options, c(m$parameters$name, m$calculations$name, "time_horizon"))
  rows <- gv$rows
  rows$value[1] <- "0.4"
  expect_equal(.pex_grid_set(m, "subgroup_values", rows)$model$subgroup_values$value[1], "0.4")

  rows <- g$rows
  rows$name[1] <- "Frail elderly"
  rows$weight[2] <- "2"
  out <- .pex_grid_set(m, "subgroups", rows, ids = grid_ids(g))
  expect_null(out$error)
  expect_equal(out$model$subgroups$weight, c(1, 2))
  expect_equal(out$model$subgroup_values$subgroup, rep(c("Frail elderly", "Fit"), each = 2))
  expect_equal(unname(out$ids), c("Frail elderly", "Fit"))
  m2 <- .pex_grid_set(m, "subgroups", g$rows[2, ], ids = grid_ids(g))$model
  expect_equal(m2$subgroup_values$subgroup, c("Fit", "Fit"))
  rows <- g$rows
  rows$weight[2] <- "a lot"
  expect_match(.pex_grid_set(m, "subgroups", rows, ids = grid_ids(g))$error, "row 2")
  rows <- g$rows
  rows$name[2] <- "Frail"
  expect_match(.pex_grid_set(m, "subgroups", rows, ids = grid_ids(g))$error, "unique")
  rows <- rbind(g$rows, data.frame(.id = "new1", name = "Old", description = "Over 80",
                                   weight = NA))
  out <- .pex_grid_set(m, "subgroups", rows, ids = grid_ids(g))
  expect_equal(out$model$subgroups$name, c("Frail", "Fit", "Old"))
  expect_equal(nrow(out$model$subgroup_values), 4L)
})

test_that("renaming a parameter or calculation follows into the subgroup values", {
  m <- pex_set_subgroups(pex_test_three_state(),
                         data.frame(hr_new = c(0.5, 0.8),
                                    p_HS = c("rate_to_prob(base_rate * 2)", "p_HS")),
                         names = c("Frail", "Fit"))
  g <- .pex_grid_get(m, "parameters")
  rows <- g$rows
  rows$name[rows$name == "base_rate"] <- "rate_sick"
  rows$name[rows$name == "hr_new"] <- "hr"
  out <- .pex_grid_set(m, "parameters", rows, ids = grid_ids(g))
  expect_equal(out$model$subgroup_values$input, rep(c("hr", "p_HS"), 2))
  expect_equal(out$model$subgroup_values$value[2], "rate_to_prob(rate_sick * 2)")
  expect_true("subgroup_values" %in% out$changed)
  g <- .pex_grid_get(out$model, "calculations")
  rows <- g$rows
  rows$name[rows$name == "p_HS"] <- "p_sick"
  out <- .pex_grid_set(out$model, "calculations", rows, ids = grid_ids(g))
  expect_equal(out$model$subgroup_values$input, rep(c("hr", "p_sick"), 2))
  expect_equal(out$model$subgroup_values$value[4], "p_sick")
  expect_false(any(pex_validate(out$model)$severity == "error"))
})

test_that("correlations grid offers the uncertain parameters and follows renames", {
  m <- pex_example("thr")
  g <- .pex_grid_get(m, "correlations")
  uncertain <- m$parameters$name[m$parameters$dist != "fixed"]
  expect_equal(g$columns[[1]]$options, uncertain)
  expect_equal(g$columns[[2]]$options, uncertain)
  rows <- g$rows
  rows$correlation[1] <- "0.25"
  expect_equal(.pex_grid_set(m, "correlations", rows)$model$correlations$correlation[1], 0.25)

  g <- .pex_grid_get(m, "parameters")
  rows <- g$rows
  rows$name[rows$name == "cons"] <- "constant"
  out <- .pex_grid_set(m, "parameters", rows, ids = grid_ids(g))
  pairs <- c(out$model$correlations$parameter_1, out$model$correlations$parameter_2)
  expect_false("cons" %in% pairs)
  expect_equal(sum(pairs == "constant"), sum(c(m$correlations$parameter_1,
                                                m$correlations$parameter_2) == "cons"))
  expect_true("correlations" %in% out$changed)
  expect_false(any(pex_validate(out$model)$severity == "error"))
})

test_that("the correlations grid leaves out parameters drawn from samples", {
  m <- pex_set_samples(pex_example("thr"), data.frame(u_successP = c(0.8, 0.85, 0.9)), "U")
  g <- .pex_grid_get(m, "correlations")
  uncertain <- m$parameters$name[!m$parameters$dist %in% c("fixed", "samples")]
  expect_equal(g$columns[[1]]$options, uncertain)
  expect_equal(g$columns[[2]]$options, uncertain)
  expect_false("u_successP" %in% uncertain)
})

test_that("the samples of a set follow a renamed parameter and leave with a deleted one", {
  m <- pex_set_samples(pex_example("thr"),
                       data.frame(u_successP = c(0.8, 0.85), u_successR = c(0.7, 0.75)), "U")
  g <- .pex_grid_get(m, "parameters")
  rows <- g$rows
  rows$name[rows$name == "u_successP"] <- "u_primary"
  out <- .pex_grid_set(m, "parameters", rows, ids = grid_ids(g))$model
  expect_identical(out$samples$parameter, rep(c("u_primary", "u_successR"), each = 2L))
  expect_false(any(pex_validate(out)$section == "Samples"))
  g <- .pex_grid_get(out, "parameters")
  out2 <- .pex_grid_set(out, "parameters", g$rows[g$rows$name != "u_primary", ],
                        ids = grid_ids(g))$model
  expect_identical(out2$samples$parameter, rep("u_successR", 2L))
  expect_identical(out2$samples$value, c(0.7, 0.75))
  expect_false(any(pex_validate(out2)$section == "Samples"))
  g <- .pex_grid_get(out2, "parameters")
  out3 <- .pex_grid_set(out2, "parameters", g$rows[g$rows$name != "u_successR", ],
                        ids = grid_ids(g))$model
  expect_identical(nrow(out3$samples), 0L)
  # A parameter deleted and added again in one edit keeps its samples.
  g <- .pex_grid_get(out2, "parameters")
  rows <- g$rows[c(setdiff(seq_len(nrow(g$rows)), which(g$rows$name == "u_successR")),
                   which(g$rows$name == "u_successR")), ]
  rows$.id[nrow(rows)] <- "new"
  out4 <- .pex_grid_set(out2, "parameters", rows, ids = grid_ids(g))$model
  expect_identical(out4$samples, out2$samples)
})

test_that("parameter grid coerces numbers and keeps blanks as NA", {
  m <- pex_test_three_state()
  g <- .pex_grid_get(m, "parameters")
  rows <- g$rows
  rows[] <- lapply(rows, function(x) if (is.logical(x)) x else as.character(x))
  rows$value[1] <- " 0.25 "
  rows$se[1] <- ""
  rows$value[2] <- ""
  rows$dist[4] <- ""
  m2 <- .pex_grid_set(m, "parameters", rows)$model
  expect_equal(m2$parameters$value[1], 0.25)
  expect_true(is.na(m2$parameters$se[1]))
  expect_true(is.na(m2$parameters$value[2]))
  expect_equal(m2$parameters$dist[4], "fixed")
  expect_true(is.numeric(m2$parameters$dsa_low))
  rows$value[2] <- "abc"
  expect_match(.pex_grid_set(m, "parameters", rows)$error, "Value in row 2")
})

test_that("transition matrix grid round trips one strategy", {
  m <- pex_test_three_state()
  g <- .pex_grid_get(m, "transitions", strategy = "New")
  expect_equal(g$rows$from, m$states$name)
  rows <- g$rows
  rows[[g$context$keys[2]]][1] <- "p_HS_new * 0.9"
  m2 <- .pex_grid_set(m, "transitions", rows, context = g$context)$model
  tr <- m2$transitions
  expect_equal(tr$expression[tr$strategy == "New" & tr$from == "Healthy" &
                               tr$to == "Sick"], "p_HS_new * 0.9")
  expect_equal(tr[tr$strategy == "Old", ], m$transitions[m$transitions$strategy == "Old", ],
               ignore_attr = TRUE)
  rows[[g$context$keys[3]]][3] <- ""
  m3 <- .pex_grid_set(m, "transitions", rows, context = g$context)$model
  expect_false(any(m3$transitions$strategy == "New" & m3$transitions$from == "Dead"))
})

test_that("curves grid round trips one strategy and follows renames and copies", {
  m <- pex_test_psm()
  g <- .pex_grid_get(m, "curves", strategy = "B")
  expect_equal(g$rows$state, c("PF", "PD"))
  key <- g$context$keys[1]
  expect_equal(g$rows[[key]], c("surv_exponential(time, r_pfs * hr)",
                                "surv_exponential(time, r_os)"))
  rows <- g$rows
  rows[[key]][1] <- "surv_exponential(time, 0.2)"
  m2 <- .pex_grid_set(m, "curves", rows, context = g$context)$model
  cv <- m2$curves
  expect_equal(cv$expression[cv$strategy == "B" & cv$state == "PF"],
               "surv_exponential(time, 0.2)")
  expect_equal(cv[cv$strategy == "A", ], m$curves[m$curves$strategy == "A", ],
               ignore_attr = TRUE)
  gs <- .pex_grid_get(m, "states")
  rows <- gs$rows
  rows$name[1] <- "Progression-free"
  m3 <- .pex_grid_set(m, "states", rows, ids = grid_ids(gs))$model
  expect_equal(unique(m3$curves$state), c("Progression-free", "PD"))
  m4 <- .pex_copy_strategy(m, "B", "C")
  expect_equal(m4$curves$expression[m4$curves$strategy == "C"],
               m$curves$expression[m$curves$strategy == "B"])
})

test_that("starting shares grid round trips one strategy and follows edits of names", {
  m <- pex_add_initial_shares(pex_test_three_state(), data.frame(
    strategy = "New", state = c("Healthy", "Sick"), expression = c("C", "p_SD * 2.5")))
  g <- .pex_grid_get(m, "initial_shares", strategy = "New")
  key <- g$context$keys
  expect_length(key, 1L)
  expect_equal(g$rows$state, c("Healthy", "Sick", "Dead"))
  expect_equal(g$rows[[key]], c("C", "p_SD * 2.5", ""))
  expect_equal(g$columns[[2]][c("label", "type")], list(label = "Share at start", type = "formula"))
  expect_equal(.pex_grid_get(m, "initial_shares", strategy = "Old")$rows[[key]], rep("", 3))
  rows <- g$rows
  rows[[key]] <- c("", "1", "")
  m2 <- .pex_grid_set(m, "initial_shares", rows, context = g$context)$model
  expect_equal(m2$initial_shares, data.frame(strategy = "New", state = "Sick", expression = "1"),
               ignore_attr = TRUE)
  rows[[key]] <- rep("", 3)
  emptied <- .pex_grid_set(m, "initial_shares", rows, context = g$context)$model
  expect_equal(nrow(emptied$initial_shares), 0L)

  gs <- .pex_grid_get(m, "states")
  rows <- gs$rows
  rows$name[2] <- "Ill"
  m3 <- .pex_grid_set(m, "states", rows[rows$name != "Healthy", ], ids = grid_ids(gs))$model
  expect_equal(m3$initial_shares[c("state", "expression")],
               data.frame(state = "Ill", expression = "p_SD * 2.5"), ignore_attr = TRUE)
  gt <- .pex_grid_get(m, "strategies")
  rows <- gt$rows
  rows$name[2] <- "Newer"
  renamed <- .pex_grid_set(m, "strategies", rows, ids = grid_ids(gt))$model
  expect_equal(renamed$initial_shares$strategy, c("Newer", "Newer"))
  expect_equal(nrow(.pex_grid_set(m, "strategies", gt$rows[1, ],
                                  ids = grid_ids(gt))$model$initial_shares), 0L)
  gp <- .pex_grid_get(m, "parameters")
  rows <- gp$rows
  rows$name[rows$name == "p_SD"] <- "p_sick_dead"
  out <- .pex_grid_set(m, "parameters", rows, ids = grid_ids(gp))
  expect_equal(out$model$initial_shares$expression, c("C", "p_sick_dead * 2.5"))
  expect_true("initial_shares" %in% out$changed)
  m4 <- .pex_copy_strategy(m, "New", "New B")
  expect_equal(m4$initial_shares$expression[m4$initial_shares$strategy == "New B"],
               c("C", "p_SD * 2.5"))
})

test_that("values at the start grid round trips one strategy and follows edits of names", {
  x <- unclass(pex_test_three_state())
  x$cost_categories <- c("cost", "drug")
  m <- pex_add_start_values(.pex_as_model(x), data.frame(
    strategy = c("Old", "New", "New", "New"), state = c("Healthy", "Healthy", "Sick", "Healthy"),
    value = c("cost", "cost", "qaly", "drug"),
    expression = c("300", "c_new * 4", "-0.1", "50")))
  g <- .pex_grid_get(m, "start_values", strategy = "New")
  expect_equal(g$context$values, c("cost", "drug", "qaly"))
  keys <- g$context$keys
  expect_equal(g$rows$state, c("Healthy", "Sick", "Dead"))
  expect_equal(g$rows[[keys[1]]], c("c_new * 4", "", ""))
  expect_equal(g$rows[[keys[2]]], c("50", "", ""))
  expect_equal(g$rows[[keys[3]]], c("", "-0.1", ""))
  expect_equal(vapply(g$columns[-1], `[[`, "", "label"),
               c("Cost at the start: cost", "Cost at the start: drug", "QALYs at the start"))
  expect_equal(.pex_grid_get(m, "start_values", strategy = "Old")$rows[[keys[1]]],
               c("300", "", ""))
  rows <- g$rows
  rows[[keys[1]]] <- rep("", 3)
  rows[[keys[2]]] <- rep("", 3)
  rows[[keys[3]]] <- c("0.2", "-0.1", "")
  m2 <- .pex_grid_set(m, "start_values", rows, context = g$context)$model
  expect_equal(m2$start_values, data.frame(
    strategy = c("Old", "New", "New"), state = c("Healthy", "Healthy", "Sick"),
    value = c("cost", "qaly", "qaly"), expression = c("300", "0.2", "-0.1")), ignore_attr = TRUE)

  gs <- .pex_grid_get(m, "states")
  rows <- gs$rows
  rows$name[2] <- "Ill"
  m3 <- .pex_grid_set(m, "states", rows[rows$name != "Healthy", ], ids = grid_ids(gs))$model
  expect_equal(m3$start_values[c("strategy", "state", "expression")],
               data.frame(strategy = "New", state = "Ill", expression = "-0.1"),
               ignore_attr = TRUE)
  gt <- .pex_grid_get(m, "strategies")
  rows <- gt$rows
  rows$name[2] <- "Newer"
  renamed <- .pex_grid_set(m, "strategies", rows, ids = grid_ids(gt))$model
  expect_equal(renamed$start_values$strategy, c("Old", "Newer", "Newer", "Newer"))
  expect_equal(.pex_grid_set(m, "strategies", gt$rows[1, ],
                             ids = grid_ids(gt))$model$start_values$strategy, "Old")
  added <- .pex_grid_set(m, "strategies",
                         rbind(gt$rows, data.frame(.id = "n1", name = "Third", description = "",
                                                   excluded = FALSE)),
                         ids = grid_ids(gt))$model
  expect_false("Third" %in% added$start_values$strategy)
  expect_equal(sum(added$transitions$strategy == "Third"), sum(added$transitions$strategy == "Old"))
  gc <- .pex_grid_get(m, "cost_categories")
  rows <- gc$rows
  rows$name[rows$name == "drug"] <- "drugs"
  m5 <- .pex_grid_set(m, "cost_categories", rows, ids = grid_ids(gc))$model
  expect_equal(m5$start_values$value, c("cost", "cost", "drugs", "qaly"))
  m6 <- .pex_grid_set(m, "cost_categories", gc$rows[gc$rows$name == "cost", ],
                      ids = grid_ids(gc))$model
  expect_equal(m6$start_values$value, c("cost", "cost", "qaly"))
  gp <- .pex_grid_get(m, "parameters")
  rows <- gp$rows
  rows$name[rows$name == "c_new"] <- "c_new_drug"
  out <- .pex_grid_set(m, "parameters", rows, ids = grid_ids(gp))
  expect_equal(out$model$start_values$expression[2], "c_new_drug * 4")
  expect_true("start_values" %in% out$changed)
  m7 <- .pex_copy_strategy(m, "New", "New B")
  expect_equal(m7$start_values$expression[m7$start_values$strategy == "New B"],
               m$start_values$expression[m$start_values$strategy == "New"])
})

test_that("parameter groups grid offers the parameters and follows renames", {
  m <- pex_add_parameter_groups(pex_test_three_state(), data.frame(
    group = "Utilities", parameter = c("u_H", "u_S")))
  g <- .pex_grid_get(m, "parameter_groups")
  expect_equal(vapply(g$columns, `[[`, "", "key"), c("group", "parameter"))
  expect_equal(g$columns[[2]]$options, m$parameters$name)
  rows <- data.frame(group = c("Utilities", "Utilities", "Rates"),
                     parameter = c("u_H", "u_S", "hr_new"))
  expect_equal(.pex_grid_set(m, "parameter_groups", rows)$model$parameter_groups, rows)
  g <- .pex_grid_get(m, "parameters")
  rows <- g$rows
  rows$name[rows$name == "u_S"] <- "u_sick"
  out <- .pex_grid_set(m, "parameters", rows, ids = grid_ids(g))
  expect_equal(out$model$parameter_groups$parameter, c("u_H", "u_sick"))
  expect_true("parameter_groups" %in% out$changed)
})

test_that("observed survival grid offers the curves and follows renames and deletions", {
  m <- pex_add_observed(pex_test_psm(), data.frame(
    strategy = c("A", "A", "B"), curve = c("PF", "Overall survival", "PF"),
    time = c(1, 2, 1), survival = c(0.7, 0.8, 0.85)))
  g <- .pex_grid_get(m, "observed")
  expect_equal(g$columns[[1]]$options, c("A", "B"))
  expect_equal(g$columns[[2]]$options, c("Overall survival", "PF"))
  expect_equal(.pex_grid_get(pex_test_three_state(), "observed")$columns[[2]]$options,
               "Overall survival")
  rows <- g$rows
  rows$survival[1] <- "0.75"
  expect_equal(.pex_grid_set(m, "observed", rows)$model$observed$survival, c(0.75, 0.8, 0.85))
  rows$time[2] <- "two"
  expect_match(.pex_grid_set(m, "observed", rows)$error, "Time (years) in row 2", fixed = TRUE)

  gs <- .pex_grid_get(m, "states")
  rows <- gs$rows
  rows$name[1] <- "Progression-free"
  m2 <- .pex_grid_set(m, "states", rows, ids = grid_ids(gs))$model
  expect_equal(m2$observed$curve, c("Progression-free", "Overall survival", "Progression-free"))
  m3 <- .pex_grid_set(m, "states", gs$rows[-1, ], ids = grid_ids(gs))$model
  expect_equal(m3$observed$curve, "Overall survival")

  gk <- .pex_grid_get(m, "strategies")
  rows <- gk$rows
  rows$name[2] <- "New"
  rows <- rbind(rows, data.frame(.id = "n1", name = "Newer", description = "", excluded = FALSE))
  m4 <- .pex_grid_set(m, "strategies", rows, ids = grid_ids(gk))$model
  expect_equal(m4$observed$strategy, c("A", "A", "New"))
  m5 <- .pex_grid_set(m, "strategies", gk$rows[2, ], ids = grid_ids(gk))$model
  expect_equal(m5$observed$strategy, "B")
  expect_equal(.pex_copy_strategy(m, "A", "C")$observed, m$observed)
})

test_that("budget grid takes numbers and follows strategy renames and deletions", {
  m <- pex_test_budget()
  g <- .pex_grid_get(m, "budget")
  expect_equal(vapply(g$columns, `[[`, "", "key"), c("year", "strategy", "current", "new"))
  expect_equal(g$columns[[2]]$options, c("A", "B"))
  rows <- g$rows
  rows$new[1] <- "950"
  expect_equal(.pex_grid_set(m, "budget", rows)$model$budget$new[1], 950)
  rows$current[2] <- "many"
  expect_match(.pex_grid_set(m, "budget", rows)$error, "People, current mix in row 2",
               fixed = TRUE)

  gk <- .pex_grid_get(m, "strategies")
  rows <- gk$rows
  rows$name[1] <- "A2"
  m2 <- .pex_grid_set(m, "strategies", rows, ids = grid_ids(gk))$model
  expect_equal(m2$budget$strategy, rep(c("A2", "B"), 3))
  m3 <- .pex_grid_set(m, "strategies", gk$rows[2, ], ids = grid_ids(gk))$model
  expect_equal(m3$budget$strategy, rep("B", 3))
  expect_equal(.pex_copy_strategy(m, "A", "C")$budget, m$budget)
})

test_that("price change and budget scenario grids follow renames of strategies and categories", {
  m <- pex_test_budget()
  m$price_changes <- data.frame(strategy = "B", category = "drug", year = 2, multiplier = 0.5)
  m$budget_scenarios <- data.frame(scenario = "Faster", year = 1, strategy = "B", current = 0,
                                   new = 500)
  g <- .pex_grid_get(m, "price_changes")
  expect_equal(vapply(g$columns, `[[`, "", "key"), c("strategy", "category", "year", "multiplier"))
  expect_equal(g$columns[[2]]$options, c("drug", "care"))
  rows <- g$rows
  rows$multiplier[1] <- "0.25"
  expect_equal(.pex_grid_set(m, "price_changes", rows)$model$price_changes$multiplier, 0.25)
  gk <- .pex_grid_get(m, "strategies")
  rows <- gk$rows
  rows$name[2] <- "B2"
  m2 <- .pex_grid_set(m, "strategies", rows, ids = grid_ids(gk))$model
  expect_equal(m2$price_changes$strategy, "B2")
  expect_equal(m2$budget_scenarios$strategy, "B2")
  gc <- .pex_grid_get(m, "cost_categories")
  rows <- gc$rows
  rows$name[1] <- "medicines"
  m3 <- .pex_grid_set(m, "cost_categories", rows, ids = grid_ids(gc))$model
  expect_equal(m3$price_changes$category, "medicines")
})

test_that("calibration grids offer the model's names, check numbers and follow renames", {
  m <- pex_add_calibration(
    pex_test_three_state(),
    targets = data.frame(strategy = c("Old", "New"), state = c("Dead", "Sick"), time = 5,
                         share = 0.3),
    parameters = data.frame(parameter = c("hr_new", "u_S"), lower = c(0.1, NA),
                            upper = c(1, NA), start = c("0.5 0.8", "")))
  g <- .pex_grid_get(m, "calibration_targets")
  expect_equal(vapply(g$columns, `[[`, "", "key"),
               c("strategy", "state", "time", "share", "weight", "n"))
  expect_equal(g$columns[[1]]$options, m$strategies$name)
  expect_equal(g$columns[[2]]$options, m$states$name)
  rows <- g$rows
  rows$share[1] <- "0.25"
  rows$weight[2] <- "4"
  out <- .pex_grid_set(m, "calibration_targets", rows)$model
  expect_equal(out$calibration_targets$share, c(0.25, 0.3))
  expect_equal(out$calibration_targets$weight, c(NA, 4))
  rows$share[1] <- "25%"
  expect_match(.pex_grid_set(m, "calibration_targets", rows)$error,
               "Share (0 to 1) in row 1", fixed = TRUE)

  gp <- .pex_grid_get(m, "calibration_parameters")
  expect_equal(vapply(gp$columns, `[[`, "", "key"), c("parameter", "lower", "upper", "start"))
  expect_equal(gp$columns[[1]]$options, m$parameters$name)
  rows <- gp$rows
  rows$start[2] <- "0.5; 0.7"
  expect_equal(.pex_grid_set(m, "calibration_parameters", rows)$model$calibration_parameters$start,
               c("0.5 0.8", "0.5; 0.7"))
  rows$start[2] <- "0,5"
  expect_match(.pex_grid_set(m, "calibration_parameters", rows)$error,
               "Starting values in row 2", fixed = TRUE)
  rows$start[2] <- ""
  rows$upper[1] <- "high"
  expect_match(.pex_grid_set(m, "calibration_parameters", rows)$error,
               "Upper bound in row 1", fixed = TRUE)

  gs <- .pex_grid_get(m, "states")
  rows <- gs$rows
  rows$name[rows$name == "Sick"] <- "Ill"
  expect_equal(.pex_grid_set(m, "states", rows, ids = grid_ids(gs))$model$calibration_targets$state,
               c("Dead", "Ill"))
  m2 <- .pex_grid_set(m, "states", gs$rows[gs$rows$name != "Dead", ], ids = grid_ids(gs))$model
  expect_equal(m2$calibration_targets$state, "Sick")
  gk <- .pex_grid_get(m, "strategies")
  rows <- gk$rows
  rows$name[rows$name == "New"] <- "Newer"
  m3 <- .pex_grid_set(m, "strategies", rows, ids = grid_ids(gk))$model
  expect_equal(m3$calibration_targets$strategy, c("Old", "Newer"))
  expect_equal(.pex_copy_strategy(m, "New", "New B")$calibration_targets, m$calibration_targets)
  g <- .pex_grid_get(m, "parameters")
  rows <- g$rows
  rows$name[rows$name == "hr_new"] <- "hazard_ratio"
  out <- .pex_grid_set(m, "parameters", rows, ids = grid_ids(g))
  expect_equal(out$model$calibration_parameters$parameter, c("hazard_ratio", "u_S"))
  expect_true("calibration_parameters" %in% out$changed)
})

test_that("analysis settings follow renamed parameters, strategies and cost categories", {
  m <- pex_test_budget()
  m$parameters <- rbind(m$parameters, transform(m$parameters[1, ], name = "p_C"))
  m$analysis_settings <- pex_analysis_settings(
    threshold_parameter = "p_A", threshold_strategy = "B", twoway_x = "p_B", twoway_y = "p_A",
    budget_categories = c("care", "gone"))
  g <- .pex_grid_get(m, "parameters")
  rows <- g$rows
  rows$name[rows$name == "p_A"] <- "p_alive"
  a <- .pex_grid_set(m, "parameters", rows, ids = grid_ids(g))$model$analysis_settings
  expect_equal(c(a$threshold_parameter, a$twoway_x, a$twoway_y), c("p_alive", "p_B", "p_alive"))
  a <- .pex_grid_set(m, "parameters", g$rows[-1, ], ids = grid_ids(g))$model$analysis_settings
  expect_equal(a$threshold_parameter, "p_A")
  gk <- .pex_grid_get(m, "strategies")
  rows <- gk$rows
  rows$name[2] <- "B2"
  a <- .pex_grid_set(m, "strategies", rows, ids = grid_ids(gk))$model$analysis_settings
  expect_equal(a$threshold_strategy, "B2")
  a <- .pex_grid_set(m, "strategies", gk$rows[1, ], ids = grid_ids(gk))$model$analysis_settings
  expect_equal(a$threshold_strategy, "B")
  gc <- .pex_grid_get(m, "cost_categories")
  rows <- gc$rows
  rows$name[rows$name == "care"] <- "nursing"
  a <- .pex_grid_set(m, "cost_categories", rows, ids = grid_ids(gc))$model$analysis_settings
  expect_equal(a$budget_categories, c("nursing", "gone"))
})

test_that("the states grid of a partitioned survival model keeps its hidden columns", {
  m <- pex_test_psm()
  m$states$initial <- c(1, 0, 0)
  m$states$max_cycle_in_state <- c(NA, 2, NA)
  g <- .pex_grid_get(m, "states")
  keys <- vapply(g$columns, `[[`, "", "key")
  expect_false(any(c("initial", "max_cycle_in_state") %in% keys))
  expect_true("initial" %in% vapply(.pex_grid_get(pex_test_three_state(), "states")$columns,
                                    `[[`, "", "key"))
  rows <- g$rows[, c(".id", keys)]
  rows$name[1] <- "Stable"
  rows <- rbind(rows, data.frame(.id = "", name = "Extra", description = "", dead = FALSE))
  m2 <- .pex_grid_set(m, "states", rows, ids = grid_ids(g))$model
  expect_equal(m2$states$name, c("Stable", "PD", "Dead", "Extra"))
  expect_equal(m2$states$initial, c(1, 0, 0, 0))
  expect_equal(m2$states$max_cycle_in_state, c(NA, 2, NA, NA))
  expect_equal(unique(m2$curves$state), c("Stable", "PD"))
})

test_that("grid updates for a stale structure are refused", {
  m <- pex_test_three_state()
  g <- .pex_grid_get(m, "transitions", strategy = "Old")
  m$states$name[1] <- "Changed"
  out <- .pex_grid_set(m, "transitions", g$rows, context = g$context)
  expect_match(out$error, "changed")
  expect_identical(out$model, m)
})

test_that("value grids round trip per strategy", {
  m <- pex_test_three_state()
  g <- .pex_grid_get(m, "state_values", strategy = "New")
  expect_equal(g$context$values, c("utility", "cost"))
  rows <- g$rows
  rows[[g$context$keys[2]]][2] <- "2000"
  m2 <- .pex_grid_set(m, "state_values", rows, context = g$context)$model
  sv <- m2$state_values
  expect_equal(sv$expression[sv$strategy == "New" & sv$state == "Sick" &
                               sv$value == "cost"], "2000")
  ge <- .pex_grid_get(m, "entry_values", strategy = "Old")
  expect_equal(ge$context$values, c("cost", "qaly"))
  rows <- ge$rows
  rows[[ge$context$keys[1]]][3] <- "5000"
  m3 <- .pex_grid_set(m, "entry_values", rows, context = ge$context)$model
  expect_equal(m3$entry_values$expression, "5000")
  expect_equal(m3$entry_values$state, "Dead")
})

test_that("tables grid converts long rows", {
  m <- pex_example("thr")
  g <- .pex_grid_get(m, "tables")
  rows <- g$rows
  rows$y[1] <- "0.002"
  m2 <- .pex_grid_set(m, "tables", rows)$model
  expect_equal(m2$tables$y[1], 0.002)
  expect_equal(nrow(m2$tables), nrow(m$tables))
})

grid_ssd <- function() {
  m <- pex_example("ssd_sim")
  m$settings$patients <- 30L
  m
}
grid_col <- function(g, key) Find(\(c) c$key == key, g$columns)

test_that("simulation grids have their columns, with labels for the stored choices", {
  m <- grid_ssd()
  g <- .pex_grid_get(m, "reactions")
  expect_equal(vapply(g$columns, `[[`, "", "key"),
               c("event", "strategy", "action", "target", "expression", "condition"))
  expect_equal(grid_col(g, "event")$options, c("", "sick", "sicker", "death"))
  expect_equal(grid_col(g, "event")$labels[1], "At the start")
  expect_equal(grid_col(g, "strategy")$options, c("", "int", "noint"))
  expect_equal(grid_col(g, "strategy")$labels[1], "All strategies")
  expect_equal(grid_col(g, "action")$options, .pex_des_actions)
  expect_length(grid_col(g, "action")$labels, length(.pex_des_actions))
  expect_equal(grid_col(g, "target")$options,
               c("", "time_death", "fl.sick", "q_default", "c_default", "sick", "sicker",
                 "death"))
  expect_true(all(vapply(c("event", "action", "target"),
                         \(k) isTRUE(grid_col(g, k)$counts), logical(1))))
  expect_null(grid_col(g, "strategy")$counts)
  expect_identical(g$rows, m$reactions)
  gi <- .pex_grid_get(m, "items")
  expect_equal(vapply(gi$columns, `[[`, "", "key"),
               c("name", "description", "level", "expression", "output"))
  expect_equal(grid_col(gi, "level")$options, .pex_des_levels)
  expect_length(grid_col(gi, "level")$labels, 3L)
  expect_equal(gi$rows$.id, sprintf("r%d", seq_len(nrow(m$items))))
  go <- .pex_grid_get(m, "outcomes")
  expect_equal(grid_col(go, "variable")$options, c("time_death", "fl.sick", "q_default",
                                                     "c_default"))
  expect_equal(grid_col(go, "kind")$options, .pex_des_kinds)
  expect_equal(grid_col(go, "accrual")$options, .pex_des_accruals)
  expect_equal(.pex_grid_get(m, "events")$rows$name, m$events$name)
  expect_equal(grid_col(.pex_grid_get(m, "scenarios"), "input")$options,
               c(m$parameters$name, "discount_costs", "discount_effects"))
  expect_null(grid_col(.pex_grid_get(pex_example("hiv"), "parameters"), "dist")$labels)
  expect_identical(grid_col(.pex_grid_get(pex_example("hiv"), "parameters"), "source")$label,
                   "Source")
})

test_that("simulation grids apply edits, and a reaction to end the simulation is kept", {
  m <- grid_ssd()
  g <- .pex_grid_get(m, "reactions")
  rows <- g$rows[-10, ]
  out <- .pex_grid_set(m, "reactions", rows, context = g$context)
  expect_null(out$error)
  expect_equal(nrow(out$model$reactions), 9L)
  rows <- rbind(rows, data.frame(event = "death", strategy = "", action = "end", target = "",
                                 expression = "", condition = ""))
  out <- .pex_grid_set(out$model, "reactions", rows, context = g$context)
  expect_identical(out$model$reactions, m$reactions)
  go <- .pex_grid_get(m, "outcomes")
  rows <- go$rows
  rows$kind[2] <- "other"
  expect_equal(.pex_grid_set(m, "outcomes", rows)$model$outcomes$kind, c("qaly", "other"))
})

test_that("renaming an event or an item follows it through the simulation", {
  m <- grid_ssd()
  g <- .pex_grid_get(m, "events")
  rows <- g$rows
  rows$name[rows$name == "death"] <- "dead"
  out <- .pex_grid_set(m, "events", rows, ids = grid_ids(g))
  expect_null(out$error)
  r <- out$model$reactions
  expect_equal(r$event[8:10], rep("dead", 3L))
  expect_equal(r$target[c(3, 7)], c("dead", "dead"))
  expect_equal(r$expression[7], "max(time + (get_event(\"dead\") - time) * 0.8, time)")
  expect_equal(out$changed, "reactions")
  expect_equal(pex_run(out$model)$summary, pex_run(m)$summary)

  g <- .pex_grid_get(m, "items")
  rows <- g$rows
  rows$name[rows$name == "q_default"] <- "utility"
  rows$name[rows$name == "random_seed_death_i"] <- "u_death"
  out <- .pex_grid_set(m, "items", rows, ids = grid_ids(g))
  expect_equal(out$model$items$expression[3], "qexp(u_death[patient], exp(coef_death))")
  expect_equal(out$model$reactions$target[c(4, 8)], c("utility", "utility"))
  expect_equal(out$model$outcomes$variable, c("utility", "c_default"))
  expect_setequal(out$changed, c("items", "reactions", "outcomes"))
  expect_equal(pex_run(out$model)$summary, pex_run(m)$summary)

  # A name that is taken, reserved or invalid is not passed on.
  for (bad in c("death", "arm", "cost.int", "2nd")) {
    rows <- g$rows
    rows$name[rows$name == "fl.sick"] <- bad
    res <- .pex_grid_set(m, "items", rows, ids = grid_ids(g))
    expect_equal(res$model$reactions$target[6], "fl.sick", info = bad)
    expect_length(res$changed, 0L)
  }
  # Renaming a parameter rewrites the formulas of items and reactions.
  g <- .pex_grid_get(m, "parameters")
  rows <- g$rows
  rows$name[rows$name == "HR_int"] <- "hr_int"
  rows$name[rows$name == "cost.sicker"] <- "cost_sicker"
  out <- .pex_grid_set(m, "parameters", rows, ids = grid_ids(g))
  expect_match(out$model$reactions$expression[2],
               "beta_tx = ifelse(strategy == \"int\", hr_int, 1)", fixed = TRUE)
  expect_equal(out$model$reactions$expression[5],
               "cost_sicker + if (strategy == \"int\") cost.int else 0")
  expect_true(all(c("reactions", "scenarios") %in% out$changed))
})

test_that("renaming a strategy follows it into reactions and formulas, and deleting it removes its reactions", {
  m <- pex_test_des()
  m$items$expression[1] <- "if (strategy == \"B\") 2 * cost_on else cost_on"
  g <- .pex_grid_get(m, "strategies")
  rows <- g$rows
  rows$name[rows$name == "B"] <- "New drug"
  out <- .pex_grid_set(m, "strategies", rows, ids = grid_ids(g))
  expect_null(out$error)
  expect_equal(out$model$reactions$strategy[5:6], c("New drug", "New drug"))
  expect_equal(out$model$items$expression[1],
               "if (strategy == \"New drug\") 2 * cost_on else cost_on")
  expect_equal(unname(as.list(pex_run(out$model)$summary[-1])),
               unname(as.list(pex_run(m)$summary[-1])))
  rows <- rows[rows$name != "New drug", ]
  out2 <- .pex_grid_set(out$model, "strategies", rows, ids = out$ids)
  expect_false(any(out2$model$reactions$strategy == "New drug"))
  expect_equal(nrow(out2$model$reactions), nrow(m$reactions) - 2L)
  expect_true(any(grepl("'New drug', which is not a strategy", pex_validate(out2$model)$message)))
})

grid_beds <- function() {
  m <- pex_example("beds_sim")
  m$settings$patients <- 40L
  m
}

test_that("the resources grid has its columns, and the reactions grid offers the resources of units", {
  m <- grid_beds()
  g <- .pex_grid_get(m, "resources")
  expect_equal(vapply(g$columns, `[[`, "", "key"),
               c("name", "description", "kind", "expression", "schedule", "cost_per_use",
                 "cost_in_use", "cost_per_unit", "preempt"))
  expect_equal(grid_col(g, "kind")$options, .pex_des_resource_kinds)
  expect_length(grid_col(g, "kind")$labels, length(.pex_des_resource_kinds))
  expect_equal(grid_col(g, "expression")$type, "formula")
  expect_equal(g$rows$.id, c("r1", "r2"))
  expect_equal(g$rows[-1], m$resources)
  out <- .pex_grid_set(m, "resources", g$rows, ids = grid_ids(g))
  expect_null(out$error)
  expect_identical(out$model, m)
  gr <- .pex_grid_get(m, "reactions")
  expect_true("beds" %in% grid_col(gr, "target")$options)
  expect_false("shared_accumulator" %in% grid_col(gr, "target")$options)
  expect_equal(grid_col(gr, "target")$label, "Item, event or resource")
  expect_equal(grid_col(.pex_grid_get(grid_ssd(), "reactions"), "target")$label, "Item or event")
})

test_that("renaming a resource follows it through the simulation", {
  m <- grid_beds()
  g <- .pex_grid_get(m, "resources")
  rows <- g$rows
  rows$name <- c("wards", "n_sick")
  out <- .pex_grid_set(m, "resources", rows, ids = grid_ids(g))
  expect_null(out$error)
  expect_equal(out$model$items$expression[c(8, 11)], c("n_free(wards)", "shared_value(n_sick)"))
  r <- out$model$reactions
  expect_equal(r$expression[c(4, 8, 13, 17)], c("shared_add(n_sick, 1)", "seize(wards)",
                                               "had_to_queue(wards)", "queue_time(wards)"))
  expect_equal(r$expression[c(5, 9, 19)], rep("n_free(wards)", 3L))
  expect_equal(r$target[18], "wards")
  expect_equal(r$expression[18], "sicker")
  expect_setequal(out$changed, c("items", "reactions"))
  expect_false(any(pex_validate(out$model)$severity == "error"))
  expect_equal(pex_run(out$model)$summary, pex_run(m)$summary)

  # A name that is taken, reserved or invalid is not passed on.
  for (bad in c("death", "util.sick", "fl.sick", "seize", "2nd", "shared_accumulator")) {
    rows <- g$rows
    rows$name[1] <- bad
    res <- .pex_grid_set(m, "resources", rows, ids = grid_ids(g))
    expect_equal(res$model$reactions$target[18], "beds", info = bad)
    expect_length(res$changed, 0L)
  }
})

test_that("renaming an event or a parameter reaches the resources, and a deleted resource leaves its reactions", {
  m <- grid_beds()
  g <- .pex_grid_get(m, "events")
  rows <- g$rows
  rows$name[rows$name == "sicker"] <- "worse"
  out <- .pex_grid_set(m, "events", rows, ids = grid_ids(g))
  expect_equal(out$model$reactions$expression[18], "worse")

  x <- unclass(m)
  p <- x$parameters[1, ]
  p$name <- "n_beds"
  p$value <- 650
  p$dist <- "fixed"
  p$se <- p$dsa_low <- p$dsa_high <- NA
  x$parameters <- rbind(x$parameters, p)
  x$resources$expression[1] <- "n_beds"
  m2 <- .pex_as_model(x)
  g <- .pex_grid_get(m2, "parameters")
  rows <- g$rows
  rows$name[rows$name == "n_beds"] <- "beds_total"
  out <- .pex_grid_set(m2, "parameters", rows, ids = grid_ids(g))
  expect_equal(out$model$resources$expression[1], "beds_total")
  expect_true("resources" %in% out$changed)

  g <- .pex_grid_get(m, "resources")
  out <- .pex_grid_set(m, "resources", g$rows[2, ], ids = grid_ids(g))
  expect_null(out$error)
  expect_equal(out$model$resources$name, "shared_accumulator")
  expect_equal(out$model$reactions$target[18], "beds")
  expect_equal(out$model$reactions$expression[8], "seize(beds)")
  msg <- pex_validate(out$model)$message
  expect_true(any(grepl("'release' needs a resource of units as its target; 'beds' is not one",
                        msg, fixed = TRUE)))
  expect_true(any(grepl("seize() takes the name of a resource of units, and 'beds' is not a resource",
                        msg, fixed = TRUE)))
})

test_that("the nodes grid offers the saved nodes as parents", {
  m <- pex_example("migraine_tree")
  g <- .pex_grid_get(m, "nodes")
  expect_equal(vapply(g$columns, `[[`, "", "key"),
               c("name", "parent", "link", "kind", "description"))
  expect_equal(vapply(g$columns, `[[`, "", "label"),
               c("Node", "Branches from", "Takes the branches of", "Kind", "Description"))
  parent <- g$columns[[2]]
  expect_equal(parent$type, "select")
  expect_equal(parent$options, c("", m$nodes$name))
  expect_equal(parent$labels, c("(none: the first node)", m$nodes$name))
  expect_equal(parent$initial, "Attack")
  expect_equal(g$rows$name, m$nodes$name)
  expect_equal(g$rows$.id, sprintf("r%d", 1:9))
  empty <- .pex_grid_get(pex_model(name = "T", type = "decision_tree", strategies = "A"),
                         "nodes")$columns[[2]]
  expect_equal(empty$options, "")
  expect_equal(empty$initial, "")
})

test_that("the parents in the nodes grid follow the names in its own rows", {
  parent <- .pex_grid_get(pex_example("migraine_tree"), "nodes")$columns[[2]]
  expect_identical(parent$names_of, "name")
})

test_that("a grid edit keeps its nonce and version only when each is one number", {
  skip_if_not_installed("jsonlite")
  edit <- function(...) {
    as.character(jsonlite::toJSON(list(rows = data.frame(name = "A"), ...), auto_unbox = TRUE))
  }
  inp <- .pex_grid_input(edit(nonce = 7, version = 3))
  expect_equal(inp[c("nonce", "version")], list(nonce = 7, version = 3))
  inp <- .pex_grid_input(edit(nonce = "7", version = c(3, 4)))
  expect_null(inp$nonce)
  expect_null(inp$version)
  expect_null(.pex_grid_input(edit())$version)
})

test_that("renaming a node follows it into its branches and values, and deleting it keeps them", {
  m <- pex_example("migraine_tree")
  g <- .pex_grid_get(m, "nodes")
  rows <- g$rows
  rows$name[rows$name == "Emergency room"] <- "ER visit"
  out <- .pex_grid_set(m, "nodes", rows, ids = grid_ids(g))
  expect_null(out$error)
  m2 <- out$model
  expect_equal(m2$nodes$parent[m2$nodes$name %in% c("Relief in ER", "Hospitalisation")],
               c("ER visit", "ER visit"))
  expect_false("Emergency room" %in% m2$node_values$node)
  expect_equal(sum(m2$node_values$node == "ER visit"), sum(m$node_values$node == "Emergency room"))
  expect_equal(unname(out$ids), m2$nodes$name)
  expect_equal(pex_run(m2)$summary, pex_run(m)$summary)

  out <- .pex_grid_set(m, "nodes", g$rows[g$rows$name != "Emergency room", ], ids = grid_ids(g))
  expect_null(out$error)
  m3 <- out$model
  expect_false("Emergency room" %in% m3$node_values$node)
  expect_equal(nrow(m3$node_values), nrow(m$node_values) - 4L)
  expect_equal(m3$nodes$parent[m3$nodes$name == "Relief in ER"], "Emergency room")
  v <- pex_validate(m3)
  expect_true(any(v$section == "Tree" & v$severity == "error" &
                    grepl("its parent 'Emergency room' is not a node", v$message, fixed = TRUE)))
})

test_that("the nodes grid refuses empty or repeated names", {
  m <- pex_example("migraine_tree")
  g <- .pex_grid_get(m, "nodes")
  rows <- g$rows
  rows$name[3] <- "Relief"
  out <- .pex_grid_set(m, "nodes", rows, ids = grid_ids(g))
  expect_match(out$error, "Node names must be unique: 'Relief'", fixed = TRUE)
  expect_identical(out$model, m)
  rows$name[3] <- ""
  out <- .pex_grid_set(m, "nodes", rows, ids = grid_ids(g))
  expect_equal(out$error, "Node names cannot be empty.")
})

test_that("the probabilities grid of a tree has a row per branch and edits only probabilities", {
  m <- pex_example("migraine_tree")
  g <- .pex_grid_get(m, "node_probabilities", "Sumatriptan")
  branches <- m$nodes$name[-1]
  expect_equal(g$rows$node, branches)
  expect_equal(g$rows$parent, m$nodes$parent[-1])
  expect_equal(vapply(g$columns, `[[`, "", "label"), c("Node", "Branches from", "Probability"))
  expect_equal(vapply(g$columns, `[[`, "", "type"), c("label", "label", "formula"))
  expect_equal(g$context$values, "probability")
  expect_equal(g$context$states, branches)
  expect_equal(g$rows[[g$context$keys]][1], "p_relief_sumatriptan")
  rows <- g$rows
  rows[[g$context$keys]][1] <- "0.6"
  out <- .pex_grid_set(m, "node_probabilities", rows, context = g$context)
  expect_null(out$error)
  nv <- out$model$node_values
  expect_equal(nv$expression[nv$strategy == "Sumatriptan" & nv$node == "Relief" &
                               nv$value == "probability"], "0.6")
  same <- \(d) d[d$strategy != "Sumatriptan" | d$value != "probability", ]
  expect_equal(same(nv), same(m$node_values), ignore_attr = TRUE)
  expect_equal(nrow(nv), nrow(m$node_values))

  x <- unclass(m)
  x$nodes$name[2] <- "Relieved"
  x$nodes$parent[x$nodes$parent == "Relief"] <- "Relieved"
  stale <- .pex_as_model(x)
  out <- .pex_grid_set(stale, "node_probabilities", rows, context = g$context)
  expect_match(out$error, "changed")
  expect_identical(out$model, stale)
})

test_that("the values grid of a tree has a row per node and edits only its values", {
  m <- pex_example("migraine_tree")
  g <- .pex_grid_get(m, "node_payoffs", "Caffeine-Ergotamine")
  expect_equal(g$rows$node, m$nodes$name)
  expect_equal(vapply(g$columns, `[[`, "", "label"),
               c("Node", "Cost: drug", "Cost: hospital", "QALYs", "Life years"))
  expect_equal(g$context$values, c("drug", "hospital", "qaly", "ly"))
  rows <- g$rows
  rows[[g$context$keys[1]]][1] <- "c_caffeine + 10"
  out <- .pex_grid_set(m, "node_payoffs", rows, context = g$context)
  expect_null(out$error)
  nv <- out$model$node_values
  expect_equal(nv$expression[nv$strategy == "Caffeine-Ergotamine" & nv$node == "Attack" &
                               nv$value == "drug"], "c_caffeine + 10")
  same <- \(d) d[d$strategy != "Caffeine-Ergotamine" | d$value == "probability", ]
  expect_equal(same(nv), same(m$node_values), ignore_attr = TRUE)
  expect_equal(pex_run(out$model)$summary$cost, pex_run(m)$summary$cost + c(0, 10))
})

test_that("strategies and cost categories carry the node values of a tree", {
  m <- pex_example("migraine_tree")
  g <- .pex_grid_get(m, "strategies")
  rows <- rbind(g$rows, data.frame(.id = "n1", name = "Placebo", description = "", excluded = FALSE))
  rows$name[1] <- "Triptan"
  nv <- .pex_grid_set(m, "strategies", rows, ids = grid_ids(g))$model$node_values
  expect_false("Sumatriptan" %in% nv$strategy)
  old <- m$node_values[m$node_values$strategy == "Sumatriptan", ]
  for (s in c("Triptan", "Placebo")) {
    expect_equal(nv[nv$strategy == s, -1], old[, -1], ignore_attr = TRUE)
  }
  nv <- .pex_grid_set(m, "strategies", g$rows[1, ], ids = grid_ids(g))$model$node_values
  expect_equal(unique(nv$strategy), "Sumatriptan")

  m2 <- .pex_copy_strategy(m, "Sumatriptan", "Sumatriptan B")
  s <- pex_run(m2)$summary
  expect_equal(s[3, -1], s[1, -1], ignore_attr = TRUE)

  g <- .pex_grid_get(m, "cost_categories")
  rows <- g$rows
  rows$name[1] <- "drugs"
  nv <- .pex_grid_set(m, "cost_categories", rows, ids = grid_ids(g))$model$node_values
  expect_false("drug" %in% nv$value)
  expect_equal(sum(nv$value == "drugs"), sum(m$node_values$value == "drug"))
  nv <- .pex_grid_set(m, "cost_categories", g$rows[1, ], ids = grid_ids(g))$model$node_values
  expect_false("hospital" %in% nv$value)
  expect_equal(nrow(nv), nrow(m$node_values) - 4L)
})

test_that("the cost categories grid refuses the names a tree reserves", {
  m <- pex_example("migraine_tree")
  g <- .pex_grid_get(m, "cost_categories")
  for (nm in c("probability", "ly", "utility", "qaly")) {
    rows <- g$rows
    rows$name[1] <- nm
    out <- .pex_grid_set(m, "cost_categories", rows, ids = grid_ids(g))
    expect_match(out$error, paste0("'", nm, "' is a reserved name"), fixed = TRUE)
    expect_identical(out$model, m)
  }
  h <- pex_example("hiv")
  g <- .pex_grid_get(h, "cost_categories")
  rows <- g$rows
  rows$name[1] <- "probability"
  expect_null(.pex_grid_set(h, "cost_categories", rows, ids = grid_ids(g))$error)
  expect_equal(.pex_reserved_categories("markov"), c("utility", "qaly"))
  expect_equal(.pex_reserved_categories("decision_tree"), c("utility", "qaly", "probability", "ly"))
})

test_that("renaming a parameter rewrites the formulas of a tree's grids", {
  m <- pex_example("migraine_tree")
  g <- .pex_grid_get(m, "parameters")
  rows <- g$rows
  rows$name[rows$name == "p_er"] <- "p_emergency"
  out <- .pex_grid_set(m, "parameters", rows, ids = grid_ids(g))
  expect_equal(sum(out$model$node_values$expression == "p_emergency"), 2L)
  expect_false("p_er" %in% out$model$node_values$expression)
  expect_true(all(c("node_probabilities", "node_payoffs") %in% out$changed))
  expect_false("node_values" %in% out$changed)
  expect_equal(pex_run(out$model)$summary, pex_run(m)$summary)
})

test_that("the scenarios grid of a tree offers its parameters and calculations only", {
  m <- pex_example("migraine_tree")
  opts <- .pex_grid_columns("scenarios", m)[[2]]$options
  expect_setequal(opts, c(m$parameters$name, m$calculations$name))
  h <- pex_example("hiv")
  expect_true(all(.pex_scenario_settings %in% .pex_grid_columns("scenarios", h)[[2]]$options))
})

test_that("grids without cost categories head their values by their own names", {
  x <- unclass(pex_example("migraine_tree"))
  x$cost_categories <- x$cost_categories[0, ]
  x$node_values <- x$node_values[!x$node_values$value %in% c("drug", "hospital"), ]
  tree <- .pex_as_model(x)
  ft <- .pex_formula_table(tree, "node_values", "Sumatriptan")
  expect_equal(names(ft), c("Node", "Probability", "QALYs", "Life years"))
  expect_equal(ft$Probability[2], "p_relief_sumatriptan")
  expect_equal(ft$`Life years`[1], "days / 365.25")
  g <- .pex_grid_get(tree, "node_payoffs", "Sumatriptan")
  expect_equal(vapply(g$columns, `[[`, "", "label"), c("Node", "QALYs", "Life years"))
  x <- unclass(pex_test_three_state())
  x$cost_categories <- x$cost_categories[0, ]
  cohort <- .pex_as_model(x)
  expect_equal(names(.pex_formula_table(cohort, "entry_values", "Old"))[2], "One-off QALYs")
  expect_equal(names(.pex_formula_table(cohort, "start_values", "Old"))[2], "QALYs at the start")
  expect_equal(names(.pex_formula_table(cohort, "state_values", "Old"))[2], "Utility (per year)")
})

test_that("grids show and read numbers with a decimal comma", {
  m <- pex_example("hiv")
  g <- .pex_grid_get(m, "parameters")
  payload <- .pex_grid_payload(g, ",")
  k <- match("rr_comb", g$rows$name)
  expect_equal(as.character(payload$rows$value[k]), "0,509")
  rows <- g$rows
  rows$value <- .pex_num_text(rows$value)
  rows$value[k] <- "0,6"
  out <- .pex_grid_set(m, "parameters", rows, decimal = ",")
  expect_null(out$error)
  expect_equal(out$model$parameters$value[k], 0.6)
  rows$value[k] <- "1.000,5"
  expect_false(is.null(.pex_grid_set(m, "parameters", rows, decimal = ",")$error))
})
