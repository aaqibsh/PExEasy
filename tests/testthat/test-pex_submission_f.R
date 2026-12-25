test_that("pex_submission_tables lays the results out as NICE's template does (D321)", {
  m <- pex_example("sick_sicker")
  x <- pex_submission_tables(m)
  expect_s3_class(x, "pex_submission")
  expect_identical(names(x), c("base", "pairwise", "nhb", "variables"))
  b <- x$base
  expect_identical(b$Technologies, c("SoC", "B", "A", "AB"))
  expect_identical(b[[8]][3], "Dominated")
  s <- pex_run(m)$summary
  icer <- (s$cost[s$strategy == "B"] - s$cost[s$strategy == "SoC"]) /
    (s$qaly[s$strategy == "B"] - s$qaly[s$strategy == "SoC"])
  expect_identical(b[[8]][2], format(round(icer), big.mark = ",", trim = TRUE))
  expect_equal(nrow(x$variables), nrow(m$parameters))
  m2 <- pex_example("thr")
  y <- pex_submission_tables(m2, psa = pex_run_psa(m2, 50, seed = 1),
                             scenarios = pex_run_scenarios(m2))
  expect_true(all(c("psa", "scenarios") %in% names(y)))
  expect_error(pex_submission_tables(m, thresholds = 20000), "two positive numbers")
})
