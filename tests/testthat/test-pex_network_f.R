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
  bn <- \(f) getExportedValue("bnlearn", f)
  g <- bn("arcs<-")(bn("empty.graph")(names(dd)), value = as.matrix(links))
  expect_equal(attr(net, "learning")$value, bn("score")(g, dd, type = "bic"), tolerance = 1e-8)
})

test_that("network rows name several states and number ranges, the most specific wins (A18)", {
  nodes <- data.frame(name = c("Age", "Sev", "Event"),
                      states = c("40,50,60,70,80", "mild,moderate,severe", "no,yes"),
                      parents = c("", "", "Age, Sev"))
  probs <- data.frame(
    node = c(rep("Age", 5), rep("Sev", 3), rep("Event", 8)),
    parents = c(rep("", 8), "", "", "Age >= 65", "Age >= 65", "Sev = severe, Age >= 65",
                "Age >= 65, Sev = severe", "Age = 80", "Age = 80"),
    state = c("40", "50", "60", "70", "80", "mild", "moderate", "severe", "no", "yes", "no",
              "yes", "no", "yes", "no", "yes"),
    probability = c(0.2, 0.2, 0.2, 0.2, 0.2, 0.5, 0.3, 0.2, 0.9, 0.1, 0.7, 0.3, 0.4, 0.6, 0.5,
                    0.5))
  net <- pex_network(nodes, probs)
  yes <- net$cpt$Event["yes", , ]
  expect_equal(unname(yes[, "mild"]), c(0.1, 0.1, 0.1, 0.3, 0.5))
  expect_equal(unname(yes[, "severe"]), c(0.1, 0.1, 0.1, 0.6, 0.6))
  shared <- probs
  shared$parents[11:12] <- "Age = 70..80, Sev = mild|moderate"
  shared$parents[15:16] <- "Age > 70, Sev = mild|moderate"
  expect_equal(pex_network(nodes, shared)$cpt$Event, net$cpt$Event)
  bad <- probs
  bad$parents[15:16] <- "Age >= 75"
  expect_equal(pex_network(nodes, bad)$cpt$Event, net$cpt$Event)
  bad$parents[15:16] <- "Age = 60|80"
  expect_error(pex_network(nodes, bad), "both hold for Age = 80")
  bad$parents[15:16] <- "Sev >= 1"
  expect_error(pex_network(nodes, bad), "its states are not all numbers")
  bad$parents[15:16] <- "Age = 80..70"
  expect_error(pex_network(nodes, bad), "from the lower number")
  bad$parents[15:16] <- "Sev = mild|bad"
  expect_error(pex_network(nodes, bad), "'bad' is not a state of 'Sev'")
})

test_that("network rows that overlap without one inside the other are refused (D417)", {
  nodes <- data.frame(name = c("A", "B", "C"), kind = "chance",
                      states = c("a1, a2", "b1, b2, b3", "no, yes"), parents = c("", "", "A, B"))
  pr <- data.frame(
    node = c("A", "A", "B", "B", "B", rep("C", 6)),
    parents = c(rep("", 5), "A = a1", "A = a1", "B = b1|b2", "B = b1|b2", "", ""),
    state = c("a1", "a2", "b1", "b2", "b3", "no", "yes", "no", "yes", "no", "yes"),
    probability = c(0.5, 0.5, 1 / 3, 1 / 3, 1 / 3, 0.1, 0.9, 0.8, 0.2, 0.5, 0.5))
  expect_error(pex_network(nodes, pr), "'A = a1' and for 'B = b1|b2' both hold", fixed = TRUE)
  pr$parents[pr$parents == "B = b1|b2"] <- "A = a1, B = b1|b2"
  net <- pex_network(nodes, pr)
  expect_equal(pex_network_query(net, evidence = list(A = "a1", B = "b1"), nodes = "C")$posterior,
               c(0.8, 0.2))
})

test_that("a noisy-OR node's chance is one less the product of the causes' misses (T7)", {
  cpt <- pex_network_example("diagnosis")$cpt$Disease
  for (smoker in c("no", "yes")) for (old in c("no", "yes")) {
    miss <- 0.98 * (if (smoker == "yes") 0.85 else 1) * (if (old == "yes") 0.92 else 1)
    expect_equal(cpt["present", smoker, old], 1 - miss)
    expect_equal(cpt["absent", smoker, old], miss)
  }
})

test_that("a noisy-MAX node multiplies the leak's and the causes' cumulative chances (T7)", {
  net <- pex_network(
    nodes = data.frame(name = c("A", "B", "Y"),
                       states = c("no, yes", "low, mid, high", "none, mild, severe"),
                       parents = c("", "", "A, B"), model = c("table", "table", "noisy_max")),
    probabilities = data.frame(
      node = c("A", "A", "B", "B", "B", rep("Y", 12)),
      parents = c(rep("", 8), rep(c("A = yes", "B = mid", "B = high"), each = 3)),
      state = c("no", "yes", "low", "mid", "high", rep(c("none", "mild", "severe"), 4)),
      probability = c(0.7, 0.3, 0.5, 0.3, 0.2, 0.9, 0.08, 0.02, 0.6, 0.3, 0.1, 0.8, 0.15, 0.05,
                      0.5, 0.3, 0.2)))
  leak <- cumsum(c(0.9, 0.08, 0.02))
  a <- list(no = c(1, 1, 1), yes = cumsum(c(0.6, 0.3, 0.1)))
  b <- list(low = c(1, 1, 1), mid = cumsum(c(0.8, 0.15, 0.05)), high = cumsum(c(0.5, 0.3, 0.2)))
  for (i in names(a)) for (j in names(b)) {
    expect_equal(unname(net$cpt$Y[, i, j]), diff(c(0, leak * a[[i]] * b[[j]])))
  }
  expect_equal(net$cpt$Y["none", "yes", "high"], 0.9 * 0.6 * 0.5)
})
