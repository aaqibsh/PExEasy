test_that("pex_add_wide_table adds a table per value column (item 225)", {
  costs <- data.frame(age = c(60, 40, 80), nurse = c(180, 120, 260), drug = c(950, 900, 1000))
  m <- pex_add_wide_table(pex_example("hiv"), "cost_age", costs)
  expect_true(all(c("cost_age_nurse", "cost_age_drug") %in% m$tables$name))
  expect_equal(m$tables$x[m$tables$name == "cost_age_nurse"], c(40, 60, 80))
  expect_error(pex_add_wide_table(m, "cost_age", transform(costs, age = 40)), "twice")
})

test_that("pex_add_combined_distribution draws mixtures, sums, splices and compounds (item 231)", {
  parts <- list(pex_distribution("gamma", mean = 1000, sd = 200),
                pex_distribution("gamma", mean = 8000, sd = 2000))
  hiv <- pex_example("hiv")
  m <- pex_add_combined_distribution(hiv, "c_event", parts, "mixture", weights = c(0.9, 0.1))
  p <- m$parameters[m$parameters$name == "c_event", ]
  expect_equal(p$dist, "samples")
  expect_equal(p$value, 1700, tolerance = 0.05)
  s <- pex_add_combined_distribution(hiv, "c_sum", parts, "sum")
  expect_equal(s$parameters$value[s$parameters$name == "c_sum"], 9000, tolerance = 0.02)
  rate <- pex_distribution("gamma", mean = 2, sd = 0.5)
  co <- pex_add_combined_distribution(hiv, "c_year", list(parts[[1]], rate), "compound")
  expect_equal(co$parameters$value[co$parameters$name == "c_year"], 2000, tolerance = 0.05)
  sp <- pex_add_combined_distribution(hiv, "c_spl", parts, "splice", weights = c(0.7, 0.3),
                                      at = 3000)
  x <- pex_sample_parameters(sp, 2000, seed = 1)[, "c_spl"]
  expect_equal(mean(x < 3000), 0.7, tolerance = 0.05)
  expect_error(pex_add_combined_distribution(hiv, "c_x", parts, "mixture", weights = 1),
               "add up to 1")
})
