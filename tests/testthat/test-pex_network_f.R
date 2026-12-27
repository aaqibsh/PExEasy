brute_force <- function(net, node, evidence) {
  nodes <- net$order
  grid <- expand.grid(net$states[nodes], stringsAsFactors = FALSE)
  p <- apply(grid, 1, function(r) {
    out <- 1
    for (x in nodes) {
      idx <- c(list(r[[x]]), lapply(net$parents[[x]], \(q) r[[q]]))
      out <- out * do.call(`[`, c(list(net$cpt[[x]]), idx))
    }
    out
  })
  keep <- rep(TRUE, nrow(grid))
  for (e in names(evidence)) keep <- keep & grid[[e]] == evidence[[e]]
  tab <- tapply(p[keep], factor(grid[[node]][keep], net$states[[node]]), sum)
  as.vector(tab / sum(tab))
}

test_that("a Bayesian network's posteriors are exact (item 144)", {
  net <- pex_network_example("diagnosis")
  ev <- list(Test = "positive", Old = "yes")
  q <- pex_network_query(net, ev)
  for (x in c("Smoker", "Disease")) {
    expect_equal(q$posterior[q$node == x], brute_force(net, x, ev), tolerance = 1e-12)
  }
  expect_equal(net$cpt$Disease["present", "yes", "yes"], 1 - 0.98 * 0.85 * 0.92)
  soft <- pex_network_query(net, list(Test = c(negative = 0, positive = 1), Old = "yes"))
  expect_equal(soft$posterior[soft$node != "Test"], q$posterior[q$node != "Test"])
})

test_that("evidence cases are computed side by side", {
  net <- pex_network_example("diagnosis")
  cases <- data.frame(case = c("A", "B"), Test = c("positive", "negative"),
                      Smoker = c("yes", ""))
  out <- pex_network_cases(net, cases)
  expect_named(out, c("node", "state", "prior", "A", "B"))
  f <- tempfile(fileext = ".csv")
  utils::write.csv(cases, f, row.names = FALSE)
  expect_equal(pex_network_cases(net, f)$A, out$A)
})

test_that("tables are checked", {
  expect_error(pex_network(data.frame(name = c("A", "B"), states = c("x, y", "u, v"),
                                      parents = c("B", "A"))), "loop")
  expect_error(pex_network(data.frame(name = "A", states = "x, y"),
                           data.frame(node = "A", state = c("x", "y"),
                                      probability = c(0.5, 0.6))), "add up to")
  expect_error(pex_network(data.frame(name = "A", states = "x")), "two or more states")
})

test_that("an influence diagram is solved as the hand computation does", {
  s <- pex_network_solve(pex_network_example("test_treat"), wtp = 20000)
  expect_equal(s$value$cost, 1085)
  expect_equal(s$value$effect, 9.8053)
  expect_equal(s$policy$choose, c("test", "no treatment", "treatment"))
  expect_equal(s$strategies$icer[2], 1085 / 0.2053)
})

test_that("restrictions remove options, and the PSA gives pex_psa()", {
  id <- pex_network_example("test_treat")
  id2 <- pex_network(id$nodes, id$probabilities, id$values,
                     restrictions = data.frame(decision = "Treat", option = "treatment",
                                               when = "Test = no test"))
  s <- pex_network_solve(id2, 20000)
  expect_equal(s$strategies$cost[s$strategies$strategy == "no test"], 0)
  psa <- pex_network_psa(id, n_samples = 50)
  expect_s3_class(psa, "pex_psa")
  expect_equal(dim(psa$cost), c(50L, 2L))
})

test_that("learning scores as bnlearn does", {
  set.seed(3)
  n <- 500
  a <- sample(c("x", "y"), n, TRUE)
  b <- ifelse(runif(n) < ifelse(a == "y", 0.8, 0.2), "u", "v")
  d <- data.frame(a, b, c = sample(c("p", "q"), n, TRUE))
  net <- pex_network_learn(d)
  links <- attr(net, "learning")$links
  expect_equal(nrow(links), 1L)
  expect_setequal(c(links$from, links$to), c("a", "b"))
  skip_if_not_installed("bnlearn")
  dd <- as.data.frame(lapply(d, factor))
  g <- bnlearn::empty.graph(names(dd))
  bnlearn::arcs(g) <- as.matrix(links)
  expect_equal(attr(net, "learning")$value, bnlearn::score(g, dd, type = "bic"),
               tolerance = 1e-8)
})
