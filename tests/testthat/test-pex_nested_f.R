.front_tree <- function(strategies) {
  pex_model(type = "decision_tree", name = "Front tree",
    strategies = strategies,
    cost_categories = data.frame(name = c("cost", "test"), description = c("Costs", "Tests")),
    parameters = data.frame(name = c("p_treat", "p_resp", "c_test", "c_trt"),
                            value = c(0.7, 0.6, 100, 2000), dist = "fixed", description = ""),
    nodes = data.frame(name = c("Diagnosis", "Treated", "Responds", "No response", "Untreated"),
                       description = "",
                       parent = c("", "Diagnosis", "Treated", "Treated", "Diagnosis")),
    node_values = data.frame(
      strategy = "",
      node = c("Treated", "Responds", "No response", "Untreated", "Diagnosis", "Treated",
               "Treated"),
      value = c("probability", "probability", "probability", "probability", "test", "cost",
                "qaly"),
      expression = c("p_treat", "p_resp", "C", "C", "c_test", "c_trt", "-0.01")))
}

test_that("a tree in front of a Markov model sets its starting shares and one-off values", {
  s <- pex_example("sick_sicker")
  tree <- .front_tree(s$strategies[, c("name", "description")])
  m <- pex_tree_front(s, tree, c(Responds = "Healthy", `No response` = "Sick",
                                 Untreated = "Sicker"))
  r <- pex_run(m)
  expect_equal(unname(r$trace$SoC[1, ]), c(0.42, 0.28, 0.30, 0))
  sv <- r$start_values[r$start_values$strategy == "SoC", ]
  expect_equal(sv$amount[sv$value == "cost"], 1400)
  expect_equal(sv$amount[sv$value == "test"], 100)
  expect_equal(sv$amount[sv$value == "qaly"], -0.007)
  expect_true(all(c("p_treat", "c_trt") %in% m$parameters$name))
})

test_that("pex_tree_front() refuses end nodes without a state and clashing inputs", {
  s <- pex_example("sick_sicker")
  tree <- .front_tree(s$strategies[, c("name", "description")])
  expect_error(pex_tree_front(s, tree, c(Responds = "Healthy")), "leads to no state")
  expect_error(pex_tree_front(s, tree, c(Responds = "Healthy", `No response` = "Sick",
                                         Untreated = "Nowhere")), "not a state")
  t2 <- tree
  t2$parameters$name[1] <- "c_H"
  t2$node_values$expression[t2$node_values$expression == "p_treat"] <- "c_H"
  expect_error(pex_tree_front(s, t2, c(Responds = "Healthy", `No response` = "Sick",
                                       Untreated = "Sicker")), "different rows")
})
