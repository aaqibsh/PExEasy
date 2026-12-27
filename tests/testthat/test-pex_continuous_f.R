test_that("levels, times to a level and means agree for each law", {
  expect_equal(time_to_level(60, -3, 15), 15)
  expect_equal(level_at(60, -3, 5), 45)
  expect_equal(mean_level(60, -3, 5), 52.5)
  for (law in c("exponential", "logistic")) {
    t <- time_to_level(2, 0.3, 5, law, top = 10)
    expect_equal(level_at(2, 0.3, t, law, top = 10), 5)
    num <- stats::integrate(\(s) level_at(2, 0.3, s, law, top = 10), 0, 4)$value / 4
    expect_equal(mean_level(2, 0.3, 4, law, top = 10), num, tolerance = 1e-7)
  }
  expect_equal(time_to_level(60, 1, 15), Inf)
  expect_equal(time_to_level(c(60, 20), -3, 15), c(15, 5 / 3))
  expect_error(level_at(1, 1, 1, "cubic"), "law must be")
})

test_that("the kidney example brings dialysis forward and the drug delays it", {
  m <- pex_example("ckd_sim")
  m$settings$patients <- 300L
  r <- pex_run(m)
  ev <- r$events[r$events$event == "dialysis", ]
  expect_lt(ev$count[ev$strategy == "new_drug"], ev$count[ev$strategy == "standard_care"])
})
