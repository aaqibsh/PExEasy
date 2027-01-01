# Decision trees (D119) -------------------------------------------------------------

tree_checks <- function(m, severity = "error") {
  ch <- pex_validate(m)
  ch[ch$severity == severity, , drop = FALSE]
}

expect_tree_check <- function(m, section, pattern, severity = "error") {
  ch <- tree_checks(m, severity)
  hit <- ch$section == section & grepl(pattern, ch$message, fixed = TRUE)
  expect_true(any(hit), info = paste(c(section, pattern, ch$message), collapse = " | "))
}

# Rows of node_values, each c(strategy, node, value, formula).
tree_values <- function(...) {
  rows <- list(...)
  data.frame(strategy = vapply(rows, `[`, "", 1L), node = vapply(rows, `[`, "", 2L),
             value = vapply(rows, `[`, "", 3L), expression = vapply(rows, `[`, "", 4L))
}

# Two strategies on a tree of three levels, worked out by hand in the tests:
# everyone costs 100 at the start (600 with New's drug), people who do not
# respond 300 more, New's side effect 1,000 and a stay in hospital 2,000.
# Old has no side effect: its branch has no probability there, so it is 0.
tree_test <- function() {
  pex_model(
    name = "Tree test", type = "decision_tree",
    settings = pex_settings(comparator = "Old", wtp = 20000),
    strategies = c("Old", "New"), cost_categories = c("drug", "hospital"),
    parameters = data.frame(
      name = c("p_old", "p_new", "p_cure", "p_se", "p_hosp", "c_new", "c_er", "c_se", "c_hosp"),
      value = c(0.4, 0.6, 0.7, 0.1, 0.2, 500, 300, 1000, 2000),
      dist = c("beta", "beta", "fixed", "fixed", "fixed", "gamma", "fixed", "fixed", "fixed"),
      se = c(0.05, 0.05, NA, NA, NA, 50, NA, NA, NA),
      dsa_low = c(0.3, 0.5, NA, NA, NA, 300, NA, NA, NA),
      dsa_high = c(0.5, 0.7, NA, NA, NA, 700, NA, NA, NA)),
    nodes = data.frame(
      name = c("Start", "Respond", "Cured", "Side effect", "Relapse", "No response",
               "Hospital", "Home"),
      description = c("Everyone starts here", "", "", "Only with New", "", "", "Admitted", ""),
      parent = c("", "Start", "Respond", "Respond", "Respond", "Start", "No response",
                 "No response")),
    node_values = tree_values(
      c("", "Start", "drug", "100"), c("New", "Start", "drug", "100 + c_new"),
      c("Old", "Respond", "probability", "p_old"), c("New", "Respond", "probability", "p_new"),
      c("", "Cured", "probability", "p_cure"), c("", "Cured", "qaly", "0.9"),
      c("", "Cured", "ly", "1"),
      c("New", "Side effect", "probability", "p_se"), c("", "Side effect", "hospital", "c_se"),
      c("", "Side effect", "qaly", "0.7"), c("", "Side effect", "ly", "1"),
      c("", "Relapse", "probability", "C"), c("", "Relapse", "qaly", "0.5"),
      c("", "Relapse", "ly", "1"),
      c("", "No response", "probability", "C"), c("", "No response", "hospital", "c_er"),
      c("", "Hospital", "probability", "p_hosp"), c("", "Hospital", "hospital", "c_hosp"),
      c("", "Hospital", "qaly", "0.3"), c("", "Hospital", "ly", "0.8"),
      c("", "Home", "probability", "C"), c("", "Home", "qaly", "0.6"),
      c("", "Home", "ly", "1")))
}

# rdecision's vignette DT00: a diet or an exercise programme, after which
# those it fails need a stent.
tree_diet_exercise <- function() {
  pex_model(
    name = "Diet or exercise", type = "decision_tree",
    settings = pex_settings(comparator = "Diet"), strategies = c("Diet", "Exercise"),
    parameters = data.frame(name = c("c_diet", "c_exercise", "c_stent", "p_diet", "p_exercise"),
                            value = c(50, 750, 5000, 12 / 68, 18 / 58)),
    nodes = data.frame(name = c("Outcome", "Success", "Failure"),
                       parent = c("", "Outcome", "Outcome")),
    node_values = tree_values(
      c("Diet", "Outcome", "cost", "c_diet"), c("Exercise", "Outcome", "cost", "c_exercise"),
      c("Diet", "Success", "probability", "p_diet"),
      c("Exercise", "Success", "probability", "p_exercise"), c("", "Success", "qaly", "1"),
      c("", "Failure", "probability", "C"), c("", "Failure", "cost", "c_stent"),
      c("", "Failure", "qaly", "0.95")))
}

tree_one_node <- function() {
  pex_model(name = "One node", type = "decision_tree", strategies = "A",
            nodes = data.frame(name = "Only"),
            node_values = tree_values(c("", "Only", "cost", "5"), c("", "Only", "qaly", "0.5")))
}

tree_set <- function(m, strategy, node, value, expression) {
  nv <- m$node_values
  k <- which(nv$strategy == strategy & nv$node == node & nv$value == value)
  if (length(k) == 0L) {
    nv <- rbind(nv, data.frame(strategy = strategy, node = node, value = value,
                               expression = expression))
  } else {
    nv$expression[k] <- expression
  }
  m$node_values <- nv
  m
}

test_that("a decision tree has its sections, normalised as the other tables", {
  m <- tree_test()
  expect_identical(m$type, "decision_tree")
  expect_named(m$nodes, c("name", "description", "parent", "link", "kind"))
  expect_named(m$node_values, c("strategy", "node", "value", "expression"))
  expect_identical(nrow(pex_model()$nodes), 0L)
  expect_identical(nrow(pex_model()$node_values), 0L)
  nv <- m$node_values
  expect_identical(nrow(nv), 41L)
  expect_identical(unique(nv$strategy), c("Old", "New"))
  old <- nv[nv$strategy == "Old", ]
  expect_identical(paste(old$node, old$value)[1:9],
                   c("Start drug", "Respond probability", "Cured probability", "Cured qaly",
                     "Cured ly", "Side effect hospital", "Side effect qaly", "Side effect ly",
                     "Relapse probability"))
  expect_identical(old$expression[old$node == "Start"], "100")
  expect_identical(nv$expression[nv$strategy == "New" & nv$node == "Start"], "100 + c_new")
  expect_identical(nv$expression[nv$strategy == "New" & nv$node == "Side effect" &
                                   nv$value == "probability"], "p_se")
  x <- unclass(m)
  x$nodes <- rbind(x$nodes, data.frame(name = "", description = "", parent = "", link = "",
                                       kind = ""))
  x$nodes$name[2] <- " Respond "
  x$node_values <- rbind(x$node_values, data.frame(strategy = "Old", node = "Home",
                                                   value = "hospital", expression = ""))
  n <- .pex_as_model(x)
  expect_identical(n$nodes, m$nodes)
  expect_identical(n$node_values, m$node_values)
  expect_error(pex_model(type = "cube"), "'decision_tree'", fixed = TRUE)
})

test_that("a tree ignores the sections of cohort models, and they ignore its sections", {
  m <- tree_test()
  mk <- unclass(pex_test_three_state())
  mk$nodes <- m$nodes
  mk$node_values <- m$node_values
  mk <- .pex_as_model(mk)
  expect_identical(pex_run(mk)$summary, pex_run(pex_test_three_state())$summary)
  expect_false(any(pex_validate(mk)$section %in% c("Tree", "Tree values")))
  tr <- unclass(m)
  three <- pex_test_three_state()
  tr$states <- three$states
  tr$transitions <- three$transitions
  tr$state_values <- three$state_values
  tr <- .pex_as_model(tr)
  expect_identical(pex_run(tr)$summary, pex_run(m)$summary)
  expect_identical(pex_validate(tr), pex_validate(m))
})

test_that("the tree has one first node that reaches every node, with names that can be used", {
  m <- tree_test()
  expect_identical(nrow(tree_checks(m)), 0L)
  none <- m
  none$nodes <- none$nodes[0, ]
  expect_tree_check(none, "Tree", "The tree has no nodes")
  no_root <- m
  no_root$nodes$parent[1] <- "Home"
  expect_tree_check(no_root, "Tree", "No node is the first of the tree")
  two <- m
  two$nodes$parent[6] <- ""
  expect_tree_check(two, "Tree", "Nodes 'Start' and 'No response' have no parent")
  unknown <- m
  unknown$nodes$parent[7] <- "Nowhere"
  expect_tree_check(unknown, "Tree",
                    "Node 'Hospital': its parent 'Nowhere' is not a node of the tree.")
  loop <- m
  loop$nodes$parent[2] <- "Relapse"
  expect_tree_check(loop, "Tree", paste("Nodes 'Respond', 'Cured', 'Side effect' and 'Relapse'",
                                        "cannot be reached from the first node 'Start'"))
  empty <- m
  empty$nodes$name[5] <- ""
  expect_tree_check(empty, "Tree", "Node names cannot be empty.")
  twice <- m
  twice$nodes$name[8] <- "Hospital"
  expect_tree_check(twice, "Tree", "Node names must be unique: 'Hospital' is used more than once.")
  long <- m
  long$nodes$name[8] <- strrep("h", 61)
  expect_tree_check(long, "Tree", "is longer than 60 characters")
  one <- tree_one_node()
  expect_identical(nrow(tree_checks(one)), 0L)
  expect_tree_check(one, "Tree", "The tree has one node", "warning")
})

test_that("the values of the nodes are checked", {
  m <- tree_test()
  add <- function(...) {
    x <- m
    x$node_values <- rbind(x$node_values, tree_values(...))
    x
  }
  expect_tree_check(add(c("Neither", "Cured", "qaly", "1")), "Tree values",
                    "unknown strategy 'Neither'")
  expect_tree_check(add(c("Old", "Nowhere", "qaly", "1")), "Tree values", "unknown node 'Nowhere'")
  expect_tree_check(add(c("Old", "Cured", "utility", "1")), "Tree values",
                    "'utility' is not a valid value here")
  expect_tree_check(add(c("Old", "Cured", "qaly", "0.8")), "Tree values",
                    "There is a duplicate value 'qaly' for node 'Cured' in strategy 'Old'.")
  expect_tree_check(add(c("Old", "Start", "probability", "1")), "Tree values",
                    paste("'Start' is the first node, where everyone starts,",
                          "so it cannot have a probability"))
  expect_tree_check(tree_set(m, "Old", "Cured", "qaly", "C"), "Tree values",
                    "QALYs of 'Cured' (strategy 'Old'): C is for probabilities only")
  expect_tree_check(tree_set(m, "Old", "Cured", "probability", "C"), "Tree values",
                    paste("The branches of 'Respond' have more than one complement ('C')",
                          "in strategy 'Old'"))
  expect_tree_check(tree_set(m, "Old", "Cured", "qaly", "0.9 +"), "Tree values",
                    "QALYs of 'Cured' (strategy 'Old'): the formula cannot be read")
  expect_tree_check(tree_set(m, "New", "Start", "drug", "c_drug"), "Tree values",
                    "Cost 'drug' of 'Start' (strategy 'New'): unknown name 'c_drug'.")
  expect_tree_check(tree_set(m, "Old", "Hospital", "ly", "lyf"), "Tree values",
                    "Life years of 'Hospital' (strategy 'Old'): unknown name 'lyf'.")
  expect_tree_check(tree_set(m, "Old", "Respond", "probability", "p_x"), "Tree values",
                    "Probability of 'Respond' (strategy 'Old'): unknown name 'p_x'.")
})

test_that("probability and ly are reserved cost categories in a tree only", {
  m <- tree_test()
  for (nm in c("probability", "ly")) {
    x <- m
    x$cost_categories <- data.frame(name = c("drug", "hospital", nm), description = "")
    expect_tree_check(x, "Costs", paste0("Cost category '", nm, "' is a reserved name"))
  }
  mk <- pex_test_three_state()
  mk$cost_categories <- data.frame(name = c("cost", "probability", "ly"), description = "")
  expect_false(any(pex_validate(mk)$section == "Costs"))
})

test_that("a tree has no time: its formulas and calculations cannot use it", {
  m <- tree_test()
  for (v in c("cycle", "time", "cycle_length", "cycle_in_state", "time_in_state")) {
    expect_tree_check(tree_set(m, "Old", "Cured", "qaly", paste0("0.9 + 0 * ", v)),
                      "Tree values", "a decision tree has no time")
  }
  x <- m
  x$calculations <- data.frame(name = c("u_t", "c_t"),
                               expression = c("0.9 - 0.01 * time", "100 * cycle"))
  x <- tree_set(x, "Old", "Cured", "qaly", "u_t")
  expect_tree_check(x, "Calculations", "Calculation 'u_t': a decision tree has no time")
  expect_tree_check(x, "Calculations", "Calculation 'c_t': a decision tree has no time")
  expect_tree_check(x, "Tree values",
                    "QALYs of 'Cured' (strategy 'Old'): a decision tree has no time")
})

test_that("a tree's settings, scenarios and subgroups are checked for what applies to it", {
  m <- tree_test()
  x <- m
  x$settings$cycle_length <- -1
  x$settings$n_cycles <- 0.5
  expect_false(any(tree_checks(x)$section == "Settings"))
  x$settings$discount_costs <- 1.5
  expect_tree_check(x, "Settings", "The discount rate for costs must be at least 0%")
  y <- m
  y$settings$comparator <- "Nobody"
  expect_tree_check(y, "Settings", "Comparator strategy 'Nobody' does not exist.")
  s <- m
  s$calculations <- data.frame(name = "c_drug", expression = "100")
  s <- tree_set(s, "Old", "Start", "drug", "c_drug")
  s <- pex_add_scenarios(s, data.frame(scenario = c("No discount", "Later"),
                                       input = c("discount_costs", "c_drug"),
                                       value = c("0", "100 + time")))
  expect_tree_check(s, "Scenarios", "a scenario cannot change the settings of a decision tree",
                    "warning")
  expect_tree_check(s, "Scenarios", "unknown name 'time'", "warning")
  expect_error(pex_run_scenarios(s), "Some scenarios cannot be run")
})

test_that("a node without a probability is 0 there, with a warning that a 0 written in silences", {
  m <- tree_test()
  expect_tree_check(m, "Tree values", "Node 'Side effect' has no probability in strategy 'Old'",
                    "warning")
  zero <- tree_set(m, "Old", "Side effect", "probability", "0")
  expect_false(any(grepl("has no probability", tree_checks(zero, "warning")$message)))
  expect_identical(pex_run(zero)$summary, pex_run(m)$summary)
  both <- m
  both$node_values <- both$node_values[!(both$node_values$node == "Side effect" &
                                           both$node_values$value == "probability"), ]
  expect_tree_check(both, "Tree values", "Node 'Side effect' has no probability in any strategy",
                    "warning")
  expect_tree_check(both, "Tree", "No one reaches node 'Side effect'", "warning")
  unused <- m
  unused$parameters <- rbind(unused$parameters, data.frame(
    name = "spare", description = "", value = 1, dist = "fixed", se = NA, min = NA, max = NA,
    dsa_low = NA, dsa_high = NA, source = "", unit = "", confidential = FALSE))
  expect_tree_check(unused, "Parameters", "Parameter 'spare' does not change the results",
                    "warning")
})

test_that("a tree's probabilities and values are checked in every run", {
  m <- tree_test()
  big <- m
  big$parameters$value[big$parameters$name == "p_cure"] <- 1.2
  expect_identical(tree_checks(big)$message,
                   paste("Strategy 'Old', branches of 'Respond': the probability of 'Cured'",
                         "is 1.2, which is not between 0 and 1 (base case)."))
  short <- tree_set(m, "Old", "Relapse", "probability", "0.2")
  expect_identical(tree_checks(short)$message,
                   paste("Strategy 'Old', branches of 'Respond': the probabilities must sum to 1",
                         "but sum to 0.9; correct them or use C for one of them (base case)."))
  over <- m
  over$parameters$value[over$parameters$name == "p_cure"] <- 0.95
  expect_identical(tree_checks(over)$message,
                   paste("Strategy 'New', branches of 'Respond': the probabilities sum to 1.05,",
                         "which is more than 1, so the complement (C) would be negative",
                         "(base case)."))
  inf <- tree_set(m, "Old", "Cured", "qaly", "log(0)")
  expect_tree_check(inf, "Run",
                    "QALYs of 'Cured' (strategy 'Old'): the result is not a finite number")
  neg <- m
  neg$parameters$value[neg$parameters$name == "c_er"] <- -300
  expect_tree_check(neg, "Tree values",
                    "Node 'No response' has a negative cost (-300) in strategy 'Old'.", "warning")
  same <- m
  nv <- same$node_values[same$node_values$strategy == "Old", ]
  nv$strategy <- ""
  same$node_values <- nv
  expect_tree_check(same, "Strategies", "give the same costs, QALYs and life years", "warning")
  psa <- m
  psa$parameters$dist[psa$parameters$name == "p_old"] <- "normal"
  psa$parameters$se[psa$parameters$name == "p_old"] <- 0.45
  expect_error(pex_run_psa(psa, n_sim = 20, seed = 1), "branches of 'Start'")
})

test_that("a tree's expected values are the sums over its nodes, worked out by hand", {
  res <- pex_run(tree_test())
  s <- res$summary
  expect_identical(s$strategy, c("Old", "New"))
  expect_equal(s$cost, c(520, 940))
  expect_equal(s$qaly, c(0.636, 0.696))
  expect_equal(s$ly, c(0.976, 0.984))
  expect_identical(s$cost_undisc, s$cost)
  expect_identical(s$qaly_undisc, s$qaly)
  expect_identical(s$ly_undisc, s$ly)
  cc <- res$costs_by_category
  expect_identical(paste(cc$strategy, cc$category),
                   c("Old drug", "Old hospital", "New drug", "New hospital"))
  expect_equal(cc$cost, c(100, 420, 600, 340))
  expect_identical(cc$cost_undisc, cc$cost)
  for (f in c("by_state", "trace", "cycles", "cycles_by_category", "start_values")) {
    expect_null(res[[f]], info = f)
  }
  expect_identical(nrow(res$checks), 1L)
  expect_match(res$checks$message, "Node 'Side effect' has no probability in strategy 'Old'",
               fixed = TRUE)
  expect_output(print(res), "PExEasy base case: Tree test")
  expect_identical(capture.output(print(summary(res)))[1], "Results")
})

test_that("each path of a tree has its probability and the values of its nodes", {
  m <- tree_test()
  s <- pex_run(m)$summary
  p <- pex_run(m)$paths
  expect_named(p, c("strategy", "node", "path", "probability", "cost", "qaly", "ly"))
  expect_identical(p$strategy, rep(c("Old", "New"), each = 5))
  expect_identical(p$node, rep(c("Cured", "Side effect", "Relapse", "Hospital", "Home"), 2))
  expect_identical(p$path[1:5], c("Respond > Cured", "Respond > Side effect", "Respond > Relapse",
                                  "No response > Hospital", "No response > Home"))
  expect_equal(p$probability, c(0.28, 0, 0.12, 0.12, 0.48, 0.42, 0.06, 0.12, 0.08, 0.32))
  expect_equal(p$cost, c(100, 1100, 100, 2400, 400, 600, 1600, 600, 2900, 900))
  expect_equal(p$qaly, rep(c(0.9, 0.7, 0.5, 0.3, 0.6), 2))
  expect_equal(p$ly, rep(c(1, 1, 1, 0.8, 1), 2))
  for (k in c("Old", "New")) {
    q <- p[p$strategy == k, ]
    expect_equal(sum(q$probability), 1)
    expect_equal(sum(q$probability * q$cost), s$cost[s$strategy == k])
    expect_equal(sum(q$probability * q$qaly), s$qaly[s$strategy == k])
    expect_equal(sum(q$probability * q$ly), s$ly[s$strategy == k])
  }
  shuffled <- m
  shuffled$nodes <- m$nodes[c(1, 6, 7, 8, 2, 3, 4, 5), ]
  res <- pex_run(shuffled)
  expect_identical(res$paths$node[1:5], c("Hospital", "Home", "Cured", "Side effect", "Relapse"))
  expect_equal(res$summary, pex_run(m)$summary)
  one <- pex_run(tree_one_node())
  expect_identical(one$paths$path, "Only")
  expect_equal(one$paths$probability, 1)
  expect_equal(one$summary$cost, 5)
  expect_equal(one$summary$qaly, 0.5)
})

test_that("a tree's PSA gives each sample the tree's values at its parameters", {
  psa <- pex_run_psa(tree_test(), n_sim = 50, seed = 7)
  p_old <- unname(psa$params[, "p_old"])
  p_new <- unname(psa$params[, "p_new"])
  c_new <- unname(psa$params[, "c_new"])
  expect_gt(sd(p_old), 0.01)
  expect_equal(unname(psa$cost[, "Old"]), 100 + 700 * (1 - p_old))
  expect_equal(unname(psa$cost[, "New"]), 100 + c_new + 700 * (1 - p_new) + 100 * p_new)
  expect_equal(unname(psa$qaly[, "Old"]), 0.78 * p_old + 0.54 * (1 - p_old))
  expect_equal(unname(psa$qaly[, "New"]), 0.8 * p_new + 0.54 * (1 - p_new))
  expect_equal(unname(psa$ly[, "Old"]), p_old + 0.96 * (1 - p_old))
  expect_identical(psa$cost_undisc, psa$cost)
  evpi <- pex_evpi(psa, c(0, 20000))
  expect_equal(evpi$evpi[1], 0)
  expect_true(all(is.finite(evpi$evpi) & evpi$evpi >= 0))
  expect_equal(pex_ceac(psa, 0)$prob[pex_ceac(psa, 0)$strategy == "Old"], 1)
})

test_that("one-way, threshold and two-way analyses run the tree at other values", {
  m <- tree_test()
  r <- pex_run_dsa(m)$runs
  expect_equal(r$cost[r$parameter == "p_old" & r$bound == "low" & r$strategy == "Old"],
               100 + 700 * 0.7)
  expect_equal(r$cost[r$parameter == "c_new" & r$bound == "high" & r$strategy == "New"], 1140)
  expect_equal(r$qaly[r$parameter == "p_new" & r$bound == "high" & r$strategy == "New"],
               0.8 * 0.7 + 0.54 * 0.3)
  tw <- pex_twoway(m, "p_old", "p_new", n = 3)
  g <- tw$grid
  expect_equal(unname(tw$cost[, "Old"]), 100 + 700 * (1 - g$x))
  expect_equal(unname(tw$cost[, "New"]), 600 + 700 * (1 - g$y) + 100 * g$y)
  dt <- tree_diet_exercise()
  res <- pex_run(dt)
  expect_equal(res$summary$cost, c(50 + 56 / 68 * 5000, 750 + 40 / 58 * 5000))
  expect_equal(res$summary$qaly, c(12 / 68 + 0.95 * 56 / 68, 18 / 58 + 0.95 * 40 / 58))
  cost <- pex_threshold(dt, "c_exercise", "Exercise", wtp = 0, range = c(0, 5000))
  expect_equal(cost$thresholds, 50 + 5000 * (56 / 68 - 40 / 58), tolerance = 1e-9)
  success <- pex_threshold(dt, "p_exercise", "Exercise", wtp = 0, range = c(0, 1))
  expect_equal(success$thresholds, 1 - 56 / 68 + 700 / 5000, tolerance = 1e-9)
})

test_that("scenarios and subgroups of a tree are runs of the tree changed by hand", {
  m <- tree_test()
  sc <- pex_run_scenarios(pex_add_scenarios(m, data.frame(
    scenario = c("Dearer", "Riskier"), input = c("c_new", "p_hosp"), value = c("1000", "0.3"))))
  expect_equal(sc$runs$cost[sc$runs$scenario == "Dearer"], c(520, 1440))
  expect_equal(sc$runs$cost[sc$runs$scenario == "Riskier"], c(640, 1020))
  riskier <- m
  riskier$parameters$value[riskier$parameters$name == "p_hosp"] <- 0.3
  expect_equal(sc$runs$qaly[sc$runs$scenario == "Riskier"], pex_run(riskier)$summary$qaly)
  base <- matrix(c(100, 600, 420, 340), 2, dimnames = list(c("Old", "New"), c("drug", "hospital")))
  expect_equal(sc$costs_at_start[["Base case"]], base)
  expect_identical(dim(sc$costs_by_cycle[["Base case"]]), c(1L, 2L, 2L))
  expect_equal(sc$costs_by_cycle[["Base case"]][1, , ], base)
  sg <- pex_run_subgroups(pex_set_subgroups(m, data.frame(p_hosp = c(0.1, 0.3)),
                                            names = c("Low risk", "High risk"),
                                            weights = c(3, 1)))
  expect_equal(sg$runs$cost[sg$runs$subgroup == "Low risk"], c(400, 860))
  expect_equal(sg$runs$cost[sg$runs$subgroup == "High risk"], c(640, 1020))
  expect_equal(sg$runs$cost[sg$runs$subgroup == "Population"], c(460, 900))
})

test_that("analyses that need time or health states refuse a tree and say why", {
  m <- tree_test()
  res <- pex_run(m)
  calls <- list(\() pex_horizon(res), \() pex_by_state(res), \() pex_plot_trace(res),
                \() pex_survival_summary(res), \() pex_plot_survival(res),
                \() pex_compare_observed(res), \() pex_calibrate(m),
                \() pex_compare_targets(res))
  for (f in calls) expect_error(f(), "not available for decision trees")
})

test_that("the budget impact counts a tree's costs in the year people start", {
  m <- pex_add_budget(tree_test(), data.frame(year = rep(1:2, each = 2), strategy = c("Old", "New"),
                                              current = c(1000, 0, 100, 0),
                                              new = c(900, 100, 50, 50)))
  expect_false(any(pex_validate(m)$section == "Budget table"))
  res <- pex_run(m)
  bia <- pex_budget_impact(res)
  expect_equal(bia$years$cost_current, c(520000, 52000))
  expect_equal(bia$years$cost_new, c(562000, 73000))
  expect_equal(bia$per_person$cost, c(520, 0, 940, 0))
  expect_equal(pex_budget_impact(res, categories = "drug")$per_person$cost, c(100, 0, 600, 0))
  psa <- pex_run_psa(m, n_sim = 5, seed = 2)
  expect_identical(dim(psa$costs_by_year), c(5L, 2L, 2L, 2L))
  expect_equal(unname(psa$costs_by_year[, 1, "New", "drug"]), 100 + unname(psa$params[, "c_new"]))
  expect_equal(unname(psa$costs_by_year[, 1, "Old", "hospital"]),
               700 * (1 - unname(psa$params[, "p_old"])))
  expect_true(all(psa$costs_by_year[, 2, , ] == 0))
  expect_s3_class(pex_budget_impact(psa), "pex_budget_impact")
  sc <- pex_run_scenarios(pex_add_scenarios(m, data.frame(scenario = "Dearer", input = "c_new",
                                                          value = "1000")))
  sbia <- pex_budget_impact(sc)
  expect_equal(sbia$years$cost_new[sbia$years$scenario == "Dearer"],
               c(900 * 520 + 100 * 1440, 50 * 520 + 50 * 1440))
  expect_equal(sbia$years$cost_new[sbia$years$scenario == "Base case"], c(562000, 73000))
})

test_that("a tree survives JSON, a link and its R script, which leaves out the calibration", {
  skip_if_not_installed("jsonlite")
  m <- tree_test()
  expect_identical(pex_from_json(pex_to_json(m)), m)
  expect_identical(pex_from_link(pex_to_link(m, "https://example.org/app/")), m)
  ex <- pex_example("migraine_tree")
  expect_identical(pex_from_json(pex_to_json(ex)), ex)
  script <- pex_to_r_script(ex)
  expect_match(script, "type = \"decision_tree\"", fixed = TRUE)
  expect_match(script, "  nodes = data.frame(", fixed = TRUE)
  expect_match(script, "  node_values = data.frame(", fixed = TRUE)
  lines <- strsplit(script, "\n", fixed = TRUE)[[1]]
  lines <- lines[!grepl("^library\\(", lines)]
  env <- new.env()
  capture.output(eval(parse(text = lines), envir = env))
  expect_equal(env$model, ex)
  expect_equal(env$results$summary, pex_run(ex)$summary)
  x <- unclass(m)
  x$calibration_targets <- data.frame(strategy = "Old", state = "Home", time = 1, share = 0.5)
  x$calibration_parameters <- data.frame(parameter = "p_old", lower = 0, upper = 1)
  x <- .pex_as_model(x)
  expect_false(grepl("pex_calibrate", pex_to_r_script(x), fixed = TRUE))
  expect_false(any(pex_validate(x)$section %in% c("Calibration targets", "Calibration")))
})

test_that("the diet example gives the costs and QALYs of rdecision's vignette and its scenarios", {
  m <- pex_example("diet_tree")
  expect_identical(nrow(pex_validate(m)), 0L)
  s <- pex_run(m)$summary
  expect_equal(s$cost, c(4167.64705882353, 4198.27586206897))
  expect_equal(s$qaly, c(0.958823529411765, 0.96551724137931))
  r <- pex_run_scenarios(m)$runs
  r <- r[r$scenario != "Base case", ]
  expect_equal(r$cost, c(4569.40300204573, 4754.74961130891, 3675.99591979123,
                         3579.86793211216))
  expect_equal(r$qaly, c(0.954805969979543, 0.959952503886911, 0.963740040802088,
                         0.971701320678878))
})

test_that("the screening template gives the costs and QALYs worked out by hand", {
  m <- pex_example("screening_tree")
  expect_false(any(pex_validate(m)$severity == "error"))
  s <- pex_run(m)$summary
  early <- 0.85 + 0.15 * 0.3
  expect_equal(s$cost, c(0.01 * (300 + 0.3 * 10000 + 0.7 * 18000),
                         100 + 0.01 * (300 + early * 10000 + (1 - early) * 18000) +
                           0.99 * 0.05 * 300))
  expect_equal(s$qaly, c(0.01 * (0.3 * 9 + 0.7 * 8) + 0.99 * 12,
                         0.01 * (early * 9 + (1 - early) * 8) + 0.99 * (12 - 0.05 * 0.02)))
})

test_that("the Tegaderm example gives the costs of rdecision's vignette", {
  m <- pex_example("tegaderm_tree")
  expect_identical(nrow(pex_validate(m)), 0L)
  expect_equal(pex_run(m)$summary$cost, c(151.292605042017, 77.7499250420168))
  psa <- pex_run_psa(m, n_sim = 200, seed = 1)
  expect_identical(dim(psa$cost), c(200L, 2L))
  expect_true(all(psa$params[, "r_derm"] > 0 & psa$params[, "r_derm"] < 1))
})

test_that("the migraine example reproduces Briggs et al.'s Box 2.3 and Evans et al.'s ICER", {
  m <- pex_example("migraine_tree")
  expect_identical(m$type, "decision_tree")
  expect_identical(nrow(pex_validate(m)), 0L)
  res <- pex_run(m)
  s <- res$summary
  su <- s[s$strategy == "Sumatriptan", ]
  ca <- s[s$strategy == "Caffeine-Ergotamine", ]
  er <- 0.08 * (63.16 + 0.002 * 1093)
  ue <- 0.92 * -0.3 + 0.08 * (0.998 * 0.1 + 0.002 * -0.3)
  cost_c <- 1.32 + 0.379 * 0.297 * 1.32 + 0.621 * er
  u_c <- 0.379 * (0.703 + 0.297 * 0.9) + 0.621 * ue
  cost_s <- function(p) 16.10 + p * 0.406 * 16.10 + (1 - p) * er
  u_s <- function(p) p * (0.594 + 0.406 * 0.9) + (1 - p) * ue
  icer <- function(p) (cost_s(p) - cost_c) / ((u_s(p) - u_c) / 365.25)
  expect_equal(su$cost, cost_s(0.558))
  expect_equal(ca$cost, cost_c)
  expect_equal(su$qaly, u_s(0.558) / 365.25)
  expect_equal(ca$qaly, u_c / 365.25)
  expect_equal(su$ly, 1 / 365.25)
  expect_equal(round(c(su$cost, ca$cost), 2), c(22.06, 4.71))
  expect_lt(abs((su$cost - ca$cost) / (su$qaly - ca$qaly) / 29366 - 1), 0.001)
  p <- res$paths
  a <- p[p$strategy == "Sumatriptan" & p$node == "No recurrence", ]
  expect_identical(a$path, "Relief > No recurrence")
  expect_equal(round(c(a$probability, a$probability * a$cost, a$probability * a$qaly * 365.25),
                     c(3, 2, 2)), c(0.331, 5.34, 0.33))
  h <- p[p$strategy == "Caffeine-Ergotamine" & p$node == "Endures attack", ]
  expect_equal(round(c(h$probability, h$probability * h$cost, h$probability * h$qaly * 365.25),
                     c(3, 2, 2)), c(0.571, 0.75, -0.17))
  expect_identical(p$path[p$strategy == "Sumatriptan"],
                   c("Relief > No recurrence", "Relief > Recurrence", "No relief > Endures attack",
                     "No relief > Emergency room > Relief in ER",
                     "No relief > Emergency room > Hospitalisation"))
  tor <- pex_tornado(pex_run_dsa(m), "Sumatriptan", outcome = "icer")
  expect_identical(tor$parameter, "p_relief_sumatriptan")
  expect_equal(c(tor$low_value, tor$high_value), c(0.470, 0.647))
  expect_equal(c(tor$low_result, tor$high_result), icer(c(0.470, 0.647)))
  expect_identical(nrow(pex_run_scenarios(m)$runs), 6L)
})

test_that("changes, the checklist and the print know a tree's sections", {
  a <- tree_test()
  b <- a
  b$nodes$description[3] <- "Cured for good"
  b$nodes$parent[8] <- "Respond"
  b <- tree_set(b, "New", "Start", "drug", "100 + c_new * 2")
  ch <- pex_changes(a, b)
  expect_identical(ch$section, c("Tree", "Tree", "Tree values"))
  expect_identical(ch$item, c("Cured", "Home", "Start: drug (New)"))
  expect_identical(ch$field, c("Description", "Parent", "Formula"))
  expect_identical(ch$new, c("Cured for good", "Respond", "100 + c_new * 2"))
  mk <- pex_changes(pex_test_three_state(), a)
  expect_identical(mk$new[mk$section == "Model" & mk$item == "Type"], "Decision tree")
  cl <- pex_checklist(a)
  expect_true(all(c("Add QALYs", "Add costs") %in% cl$item))
  expect_false(any(c("Give each alive state a utility", "Compare the survival with observed data")
                   %in% cl$item))
  expect_identical(cl$step[cl$item %in% c("Add QALYs", "Add costs")],
                   rep("Build > 7. Costs and effects", 2))
  expect_identical(cl$status[cl$item %in% c("Add QALYs", "Add costs")], c("done", "done"))
  bare <- a
  bare$node_values <- bare$node_values[bare$node_values$value == "probability" |
                                         bare$node_values$strategy == "Old", ]
  bare$node_values <- bare$node_values[!bare$node_values$value %in% c("drug", "hospital"), ]
  bl <- pex_checklist(bare)
  expect_identical(bl$status[bl$item %in% c("Add QALYs", "Add costs")], c("to do", "to do"))
  expect_match(bl$message[bl$item == "Add QALYs"], "'New'", fixed = TRUE)
  out <- capture.output(print(a))
  expect_identical(out[1], "PExEasy decision tree: Tree test ")
  expect_true(any(grepl("Nodes:       8 (5 end nodes)", out, fixed = TRUE)))
  expect_false(any(grepl("Cycles:|Discount:|States:", out)))
})

test_that("the diagram draws a strategy's tree from left to right", {
  m <- tree_test()
  count <- function(svg, x) lengths(regmatches(svg, gregexpr(x, svg, fixed = TRUE)))
  old <- pex_diagram_svg(m, "Old")
  new <- pex_diagram_svg(m, "New")
  expect_match(old, "aria-label=\"Decision tree for strategy Old\"", fixed = TRUE)
  expect_identical(count(old, "<rect "), 1L)
  expect_identical(count(old, "<circle "), 3L)
  expect_identical(count(old, "class=\"en\""), 5L)
  expect_identical(count(old, "class=\"bz\""), 1L)
  expect_identical(count(new, "class=\"bz\""), 0L)
  expect_match(old, ">Old</text>", fixed = TRUE)
  expect_match(old, ">p_old</text>", fixed = TRUE)
  expect_false(grepl(">p_new</text>", old, fixed = TRUE))
  expect_match(new, ">p_new</text>", fixed = TRUE)
  expect_match(old, ">Side effect</text>", fixed = TRUE)
  expect_match(new, paste0("<title>Side effect: Only with New\nProbability: p_se\n",
                           "Cost, hospital: c_se\nQALYs: 0.7\nLife years: 1</title>"), fixed = TRUE)
  expect_match(old, "<title>Side effect: Only with New\nProbability: none, so 0\n", fixed = TRUE)
  expect_identical(pex_diagram_svg(m), old)
  lay <- .pex_tree_layout(m$nodes)
  expect_identical(lay$name, m$nodes$name)
  expect_equal(lay$depth, c(0, 1, 2, 2, 2, 1, 2, 2))
  expect_equal(lay$row[match(c("Cured", "Side effect", "Relapse", "Hospital", "Home"), lay$name)],
               0:4)
  expect_equal(lay$row[match(c("Respond", "No response", "Start"), lay$name)], c(1, 3.5, 2.25))
  one <- pex_diagram_svg(tree_one_node())
  expect_identical(c(count(one, "<rect "), count(one, "<circle "), count(one, "class=\"en\"")),
                   c(1L, 0L, 1L))
  expect_match(one, ">A</text>", fixed = TRUE)
  expect_match(pex_diagram_svg(pex_model(type = "decision_tree")), "Add nodes to see the tree.",
               fixed = TRUE)
  bad <- m
  bad$nodes$parent[1] <- "Home"
  expect_match(pex_diagram_svg(bad, "Old"), "The tree cannot be drawn", fixed = TRUE)
})

test_that("the report shows a tree, each strategy's values and its paths", {
  skip_if_not_installed("jsonlite")
  m <- pex_example("migraine_tree")
  html <- pex_report(m)
  for (x in c("<td>Decision tree</td>", "<h2>Tree</h2>",
              "<th>Node</th><th>Parent</th><th>Description</th>",
              "aria-label=\"Decision tree for strategy Sumatriptan\"",
              "aria-label=\"Decision tree for strategy Caffeine-Ergotamine\"",
              "<caption>Sumatriptan: probabilities and values</caption>",
              "<td class=\"code\">p_relief_sumatriptan</td>",
              "<caption>Paths of Sumatriptan</caption>", "<td>Relief &gt; No recurrence</td>",
              "<caption>Results (costs in CAD)</caption>")) {
    expect_match(html, x, fixed = TRUE)
  }
  for (x in c("<td>Cycle length</td>", "<td>Discount rate for costs</td>", "<h3>Cohort trace</h3>",
              "<h3>Results by health state</h3>", "<h3>Survival</h3>", "<caption>Health states",
              "<h3>Results by time horizon</h3>", "Results without discounting",
              "Cost without discounting")) {
    expect_false(grepl(x, html, fixed = TRUE), info = x)
  }
  budget <- pex_add_budget(tree_test(), data.frame(year = 1, strategy = "New", current = 0,
                                                   new = 10))
  expect_match(pex_report(budget), "<h3>Budget impact</h3>", fixed = TRUE)
})

test_that("the methods describe a tree's structure, equations and formulas", {
  m <- pex_add_budget(pex_example("migraine_tree"), data.frame(
    year = 1:2, strategy = "Sumatriptan", current = 0, new = c(100, 100)))
  md <- pex_methods(m)
  for (x in c("A decision tree with 9 nodes (5 end nodes)", "\\pi_n = \\pi_{a(n)}\\, p_n",
              "C = \\sum_{n} \\pi_n\\, c_n", "## Tree", "without discounting",
              "Sumatriptan: probabilities and values", "`p_relief_sumatriptan`",
              "in the year people start")) {
    expect_match(md, x, fixed = TRUE)
  }
  for (x in c("P_t", "## Transitions", "half-cycle", "Health states", "discounted at")) {
    expect_false(grepl(x, md, fixed = TRUE), info = x)
  }
  expect_match(pex_methods(m, format = "html"), "&pi;", fixed = TRUE)
})

test_that("pex_tree_rollback gives each node's expected values (D270)", {
  m <- pex_example("migraine_tree")
  rb <- pex_tree_rollback(m)
  s <- pex_run(m)$summary
  first <- rb[!duplicated(rb$strategy), ]
  expect_equal(first$cost, s$cost[match(first$strategy, s$strategy)])
  expect_equal(first$qaly, s$qaly[match(first$strategy, s$strategy)])
  expect_match(pex_diagram_svg(m, values = TRUE), "QALYs</text>")
})

test_that("pex_join_tree starts a Markov model from a tree's end nodes (D288)", {
  tree <- pex_model(
    name = "T", type = "decision_tree", strategies = c("A", "B"),
    cost_categories = data.frame(name = "acute"),
    parameters = data.frame(name = c("p_surv", "c_acute"), value = c(0.9, 1000)),
    nodes = data.frame(name = c("Event", "Survive", "Die"), parent = c("", "Event", "Event")),
    node_values = data.frame(
      strategy = c("A", "B", "", "A", "B", ""),
      node = c("Survive", "Survive", "Die", "Event", "Event", "Survive"),
      value = c("probability", "probability", "probability", "acute", "acute", "qaly"),
      expression = c("p_surv", "p_surv + 0.05", "C", "c_acute", "2 * c_acute", "0.02")))
  mk <- pex_model(
    name = "M", strategies = c("A", "B"),
    states = data.frame(name = c("Well", "Dead"), initial = c(1, 0), dead = c(FALSE, TRUE)),
    cost_categories = data.frame(name = "care"),
    transitions = data.frame(strategy = "", from = c("Well", "Well", "Dead"),
                             to = c("Well", "Dead", "Dead"), expression = c("C", "0.1", "1")),
    state_values = data.frame(strategy = "", state = c("Well", "Well"),
                              value = c("utility", "care"), expression = c("0.8", "500")))
  j <- pex_join_tree(tree, mk, c(Survive = "Well", Die = "Dead"))
  rj <- pex_run(j)
  rt <- pex_run(tree)
  manual <- mk
  manual$initial_shares <- data.frame(strategy = c("A", "A", "B", "B"),
                                      state = c("Well", "Dead", "Well", "Dead"),
                                      expression = c("0.9", "0.1", "0.95", "0.05"))
  rm <- pex_run(manual)
  expect_equal(rj$summary$cost, rm$summary$cost + rt$summary$cost)
  expect_equal(rj$summary$qaly, rm$summary$qaly + rt$summary$qaly)
  expect_error(pex_join_tree(tree, mk, c(Survive = "Well")), "every end node")
})

test_that("pex_diagnostic_tree builds test strategies from sensitivity and specificity (D290)", {
  tests <- data.frame(name = c("A", "B"), sensitivity = c(0.9, 0.8),
                      specificity = c(0.8, 0.95), cost = c(10, 20))
  out <- data.frame(result = c("TP", "FN", "FP", "TN"), cost = c(100, 500, 50, 0), qaly = 0)
  tree <- pex_diagnostic_tree(tests, list(None = character(0), A = "A", AB = c("A", "B"),
                                          AorB = c("A", "B")), 0.1,
                              rule = c("all", "all", "all", "any"), outcomes = out)
  s <- pex_run(tree)$summary
  expect_equal(s$cost[s$strategy == "None"], 0.1 * 500)
  expect_equal(s$cost[s$strategy == "A"], 33)
  expect_equal(s$cost[s$strategy == "AB"], 15.4 + 7.2 + 14 + 0.45)
  pos_d <- 1 - 0.1 * 0.2
  pos_n <- 1 - 0.8 * 0.95
  cost_any <- 10 + 20 * (0.1 * 0.1 + 0.9 * 0.8) +
    0.1 * (pos_d * 100 + (1 - pos_d) * 500) + 0.9 * pos_n * 50
  expect_equal(s$cost[s$strategy == "AorB"], cost_any)
  d <- .pex_diagnostic_from_dialog(list(
    dx_tests = "A; 0.9; 0.8; 10\nB; 0.8; 0.95; 20", dx_prev = 0.1,
    dx_strategies = "No test; ; all\nTest A; A; all\nA then B; A B; all",
    dx_outcomes = "TP; 100; 0\nFN; 500; 0\nFP; 50; 0\nTN; 0; 0"))
  expect_equal(pex_run(d)$summary$cost, s$cost[1:3])
})

test_that("a decision inside a tree makes one strategy per choice (D346)", {
  m <- pex_example("diet_tree")
  x <- unclass(m)
  x$nodes <- rbind(x$nodes, data.frame(name = c("Stent", "Bypass"), description = "",
                                       parent = "Failure", link = "", kind = ""))
  x$node_values <- rbind(x$node_values, data.frame(
    strategy = c("Diet", "Exercise"), node = "Bypass", value = "cost", expression = "5000"))
  p <- pex_tree_policies(.pex_as_model(x), "Failure")
  expect_identical(p$strategies$name,
                   c("Diet: Stent", "Diet: Bypass", "Exercise: Stent", "Exercise: Bypass"))
  expect_identical(p$settings$comparator, "Diet: Stent")
  s <- pex_run(p)$summary
  expect_equal(s$cost[2] - s$cost[1], (1 - m$parameters$value[m$parameters$name == "p_diet"]) *
                 5000)
  expect_error(pex_tree_policies(p, "Outcome"), "first node")
  expect_error(pex_tree_policies(p, "Stent"), "two branches")
  expect_false(any(grepl("has no probability", pex_validate(p)$message)))
})

test_that("a branch of a tree is copied under another node with its values (item 105)", {
  m <- pex_example("diet_tree")
  m2 <- pex_copy_subtree(m, "Failure", under = "Success", suffix = " later")
  expect_equal(m2$nodes$parent[m2$nodes$name == "Failure later"], "Success")
  old <- m$node_values[m$node_values$node == "Failure", c("strategy", "value", "expression")]
  new <- m2$node_values[m2$node_values$node == "Failure later",
                        c("strategy", "value", "expression")]
  expect_equal(new, old, ignore_attr = TRUE)
  expect_error(pex_copy_subtree(m, "Outcome", under = "Success"), "or a node below it")
  expect_error(pex_copy_subtree(m2, "Failure", under = "Success", suffix = " later"),
               "choose another suffix")
  expect_error(pex_copy_subtree(m, "Nope", under = "Success"), "not a node")
})

test_that("a linked node takes the branches of its template, kept in step", {
  m <- pex_example("migraine_tree")
  x <- unclass(m)
  x$nodes$link[x$nodes$name == "Recurrence"] <- "Emergency room"
  ml <- .pex_as_model(x)
  expect_false(any(pex_validate(ml)$severity == "error"))
  e <- .pex_tree_expand(ml)
  expect_true(all(c("Relief in ER (Recurrence)", "Hospitalisation (Recurrence)") %in%
                    e$nodes$name))
  expect_equal(e$nodes$parent[e$nodes$name == "Relief in ER (Recurrence)"], "Recurrence")
  # A change to the template changes the copy.
  nv <- ml$node_values
  k <- which(nv$node == "Hospitalisation" & nv$value == "hospital")
  r1 <- pex_run(ml)
  ml2 <- ml
  ml2$node_values$expression[k] <- paste0("(", nv$expression[k], ") * 2")
  e2 <- .pex_tree_expand(ml2)
  expect_equal(e2$node_values$expression[e2$node_values$node == "Hospitalisation (Recurrence)" &
                                           e2$node_values$value == "hospital"],
               ml2$node_values$expression[k])
  # A local value replaces the template's in the copy only.
  loc <- nv[k[1L], ]
  loc$node <- "Hospitalisation (Recurrence)"
  loc$expression <- "0"
  ml3 <- ml
  ml3$node_values <- rbind(ml3$node_values, loc)
  e3 <- .pex_tree_expand(ml3)
  got <- e3$node_values$expression[e3$node_values$node == "Hospitalisation (Recurrence)" &
                                     e3$node_values$value == "hospital" &
                                     e3$node_values$strategy == loc$strategy]
  expect_equal(got, "0")
  expect_false(isTRUE(all.equal(pex_run(ml3)$summary$cost, r1$summary$cost)))
})

test_that("the checks of linked nodes", {
  x <- unclass(pex_example("migraine_tree"))
  x$nodes$link[x$nodes$name == "Relief"] <- "Emergency room"
  expect_true(any(grepl("has no branches of its own", pex_validate(.pex_as_model(x))$message)))
  x <- unclass(pex_example("migraine_tree"))
  x$nodes$link[x$nodes$name == "Relief in ER"] <- "No relief"
  expect_true(any(grepl("never end", pex_validate(.pex_as_model(x))$message)))
  x <- unclass(pex_example("migraine_tree"))
  x$nodes$link[x$nodes$name == "Recurrence"] <- "Nowhere"
  expect_true(any(grepl("not a node of the tree", pex_validate(.pex_as_model(x))$message)))
})

test_that("pex_insert_node() puts a node between a node and its branches", {
  m <- pex_example("migraine_tree")
  m2 <- pex_insert_node(m, "Relief", "Check-up", "A visit")
  expect_equal(m2$nodes$parent[m2$nodes$name %in% c("No recurrence", "Recurrence")],
               c("Check-up", "Check-up"))
  expect_equal(m2$nodes$parent[m2$nodes$name == "Check-up"], "Relief")
  expect_equal(pex_run(m2)$summary, pex_run(m)$summary)
  expect_error(pex_insert_node(m, "Relief", "Recurrence"), "already has a node")
  expect_error(pex_insert_node(m, "Nowhere", "X"), "not a node")
})

test_that("pex_risk_profile() gives each strategy's chance of each payoff", {
  m <- pex_example("migraine_tree")
  rp <- pex_risk_profile(m, "cost")
  expect_s3_class(rp, "pex_risk_profile")
  s <- attr(rp, "summary")
  expect_equal(s$mean, pex_run(m)$summary$cost)
  expect_equal(tapply(rp$probability, rp$strategy, sum)[s$strategy], c(1, 1),
               ignore_attr = TRUE)
  expect_true(all(diff(rp$cumulative[rp$strategy == s$strategy[1]]) >= 0))
  expect_error(pex_risk_profile(m, "money"), "'outcome' must be one of")
  expect_error(pex_risk_profile(pex_example("hiv")), "decision tree")
  pdf(NULL)
  on.exit(grDevices::dev.off())
  expect_invisible(plot(rp))
})

test_that("summation and label nodes (item 185)", {
  tree <- function(kind, prob_b = "") {
    pex_model(type = "decision_tree", strategies = c("S", "T"),
              nodes = data.frame(name = c("Root", "Visit", "A", "B"),
                                 parent = c("", "Root", "Visit", "Visit"), kind = kind),
              node_values = data.frame(
                strategy = c("S", "S", "S", "S", "T", "T", "T"),
                node = c("A", "B", "A", "B", "A", "A", "B"),
                value = c("probability", "probability", "qaly", "qaly", "probability", "qaly",
                          "qaly"),
                expression = c("2", prob_b, "1", "0.5", "3", "1", "0.5")))
  }
  m <- tree(c("label", "sum", "", ""))
  expect_equal(pex_run(m)$summary$qaly, c(2.5, 3.5))
  v <- pex_validate(m)
  expect_false(any(v$level == "warning" & grepl("counts as 0", v$message)))
  expect_error(pex_decision_rules(m), "summation")
  expect_true(grepl("&#931;", pex_diagram_svg(m, "S"), fixed = TRUE))
  v <- pex_validate(tree(c("label", "sum", "", ""), "C"))
  expect_true(any(grepl("need no complement", v$message)))
  v <- pex_validate(tree(c("label", "label", "", "")))
  expect_true(any(grepl("needs exactly one branch", v$message)))
  v <- pex_validate(tree(c("odd", "sum", "", "")))
  expect_true(any(grepl("kind 'odd'", v$message)))
})

test_that("pex_best_policy() gives the best choice at each decision (item 183)", {
  best <- pex_best_policy(pex_example("migraine_tree"), "Emergency room")
  expect_equal(nrow(best), 2L)
  expect_true(all(best$branch %in% c("Relief in ER", "Hospitalisation")))
  pol <- attr(best, "policies")
  expect_lt(nchar(pex_diagram_svg(pol, best$policy[1L], reduce = TRUE)),
            nchar(pex_diagram_svg(pol, best$policy[1L])))
})

test_that("pex_decision_rules() ranks by worst, best and certainty equivalent (item 184)", {
  m <- pex_example("migraine_tree")
  r <- pex_decision_rules(m, "cost")
  expect_true(all(r$worst >= r$expected & r$expected >= r$best))
  r2 <- pex_decision_rules(m, "nmb", wtp = 20000, risk_tolerance = 500)
  expect_true(all(r2$certainty_equivalent <= r2$expected))
  expect_named(attr(r2, "choice"), c("expected", "maximin", "maximax", "minimax_regret",
                                     "certainty_equivalent"))
  expect_true(all(r2$regret >= 0))
  r3 <- pex_decision_rules(m, "nmb", wtp = 20000, risk_tolerance = 1e9)
  expect_equal(r3$certainty_equivalent, r3$expected, tolerance = 1e-4)
  expect_error(pex_decision_rules(m, risk_tolerance = -1), "above 0")
})

test_that("tree diagrams collapse nodes and show values in labels (item 186)", {
  m <- pex_example("migraine_tree")
  inner <- unique(m$nodes$parent[nzchar(m$nodes$parent)])
  full <- pex_diagram_svg(m)
  folded <- pex_diagram_svg(m, collapse = inner[2L])
  expect_lt(nchar(folded), nchar(full))
  expect_true(grepl(">+<", folded, fixed = TRUE))
  m$nodes$description[2L] <- "Costs {c_sumatriptan}"
  expect_true(grepl("Costs 16", pex_diagram_svg(m, labels = "description"), fixed = TRUE))
})

test_that("linked subtrees open level by level, a pass copying the tree as it stood (survey L13)", {
  x <- unclass(pex_example("migraine_tree"))
  x$nodes$link[x$nodes$name == "Recurrence"] <- "Emergency room"
  x$nodes$link[x$nodes$name == "Endures attack"] <- "Relief"
  m <- .pex_as_model(x)
  expect_false(any(pex_validate(m)$severity == "error"))
  one <- .pex_tree_expand(m, levels = 1)
  expect_identical(nrow(one$nodes), 13L)
  expect_identical(one$nodes$link[nzchar(one$nodes$link)], "Emergency room")
  expect_identical(one$nodes$name[nzchar(one$nodes$link)], "Recurrence (Endures attack)")
  all <- .pex_tree_expand(m)
  expect_identical(nrow(all$nodes), 15L)
  expect_true("Relief in ER (Recurrence (Endures attack))" %in% all$nodes$name)
  expect_identical(nrow(.pex_tree_expand(m, levels = 0)$nodes), 9L)
  arrows <- function(o) {
    svg <- pex_diagram_svg(m, "Sumatriptan", open = o)
    lengths(regmatches(svg, gregexpr("&#8618;", svg, fixed = TRUE)))
  }
  expect_identical(c(arrows(0), arrows(1), arrows(2), arrows(Inf)), c(2L, 1L, 0L, 0L))
  y <- x
  y$nodes <- y$nodes[c(1, 5, 6, 2:4, 7:9), ]
  expect_equal(pex_run(.pex_as_model(y))$summary, pex_run(m)$summary)
})
