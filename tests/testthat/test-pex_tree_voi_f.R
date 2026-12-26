test_that("pex_tree_node_voi values knowing a chance node's outcome (item 217)", {
  tree <- pex_model(
    type = "decision_tree", name = "Treat or not", strategies = c("Treat", "Wait"),
    settings = pex_settings(wtp = 1000),
    nodes = data.frame(name = c("Start", "Disease", "Healthy"), parent = c("", "Start", "Start")),
    node_values = data.frame(
      strategy = rep(c("Treat", "Wait"), each = 6),
      node = rep(c("Disease", "Healthy", "Disease", "Healthy", "Disease", "Healthy"), 2),
      value = rep(c("probability", "probability", "cost", "cost", "qaly", "qaly"), 2),
      expression = c("0.3", "C", "100", "100", "0.9", "0.95", "0.3", "C", "0", "0", "0.5", "1")))
  v <- pex_tree_node_voi(tree, "Start")
  expect_equal(v$value, 90)
  expect_equal(v$best, "Wait")
  expect_equal(v$outcomes$best, c("Treat", "Wait"))
  expect_error(pex_tree_node_voi(pex_example("migraine_tree"), "Attack"), "differ between")
  expect_error(pex_tree_node_voi(pex_example("hiv"), "x"), "decision tree")
})

test_that("a logic node takes the first branch whose condition holds (item 219)", {
  tr <- pex_model(
    type = "decision_tree", name = "logic", strategies = c("A", "B"),
    parameters = data.frame(name = c("age", "p_ev"), value = c(70, 0.2)),
    nodes = data.frame(name = c("Start", "Old", "Young", "Event", "None"),
                       parent = c("", "Start", "Start", "Old", "Old"),
                       kind = c("logic", "", "", "", "")),
    node_values = data.frame(strategy = NA,
                             node = c("Old", "Young", "Event", "None", "Event", "Young"),
                             value = c(rep("probability", 4), "cost", "cost"),
                             expression = c("age >= 65", "C", "p_ev", "C", "1000", "50")))
  expect_equal(pex_run(tr)$summary$cost, c(200, 200))
  tr$parameters$value[1] <- 40
  expect_equal(pex_run(tr)$summary$cost, c(50, 50))
  tr$node_values$expression[2] <- "age < 30"
  expect_error(pex_run(tr), "no branch's condition holds")
})
