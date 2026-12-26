test_that("pex_lifetime_horizon() finds when nearly everyone has died (item 187)", {
  m <- pex_example("hiv")
  h <- pex_lifetime_horizon(m)
  expect_true(h$years > 20 && h$years < 100)
  k <- h$cycles + 1L
  expect_true(all(unlist(h$alive[k, -1L]) < 0.01))
  expect_true(any(unlist(h$alive[k - 1L, -1L]) >= 0.01))
  expect_identical(pex_lifetime_horizon(m, set = TRUE)$settings$n_cycles, h$cycles)
  expect_warning(pex_lifetime_horizon(m, threshold = 1e-300, max_years = 30, set = TRUE),
                 "still alive")
  expect_error(pex_lifetime_horizon(m, threshold = 2), "between 0 and 1")
})

test_that("pex_carbon_footprint() turns costs into emissions (item 191)", {
  m <- pex_example("hiv")
  r <- pex_run(m)
  out <- pex_carbon_footprint(r, c(drug = 0.15, medical = 0.3))
  cbc <- r$costs_by_category
  s1 <- cbc$strategy == r$summary$strategy[1L]
  expect_equal(out$co2e[1L], sum(cbc$cost_undisc[s1] *
                                   c(drug = 0.15, medical = 0.3)[cbc$category[s1]]))
  expect_equal(out$difference[1L], 0)
  expect_equal(pex_carbon_footprint(m, 0.1)$co2e, 0.1 * r$summary$cost_undisc)
  expect_error(pex_carbon_footprint(m, c(fuel = 1)), "no cost category")
})

test_that("pex_lifetime_horizon takes a stopping rule of one's own (item 220)", {
  m <- pex_example("hiv")
  expect_equal(pex_lifetime_horizon(m, condition = "Death > 0.95")$years, 20)
  expect_lt(pex_lifetime_horizon(m, condition = "alive < 0.5")$years,
            pex_lifetime_horizon(m)$years)
  expect_error(pex_lifetime_horizon(m, condition = "nothing > 1"), "unknown name")
})
