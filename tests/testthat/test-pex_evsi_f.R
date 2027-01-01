
test_that("pex_enbs() takes log-normal study costs (D415)", {
  ev <- data.frame(n = c(50, 100, 200, 400), evsi = c(20, 35, 50, 60), se = c(2, 2, 3, 3))
  args <- list(ev, 2e5, 500, population = 20000, setup_cost_range = c(1e5, 4e5),
               cost_per_person_range = c(300, 900), wtp = 20000, groups = 2)
  normal <- do.call(pex_enbs, args)
  logn <- do.call(pex_enbs, c(args, costs = "lognormal"))
  s1 <- log(4) / (2 * stats::qnorm(0.975))
  s2 <- log(3) / (2 * stats::qnorm(0.975))
  expect_equal(logn$cost, 2e5 * exp(s1^2 / 2) + 2 * ev$n * 500 * exp(s2^2 / 2))
  expect_equal(logn$enbs, logn$evsi - logn$cost)
  expect_true(all(logn$cost > normal$cost))
  expect_true(all(logn$p_worth > 0 & logn$p_worth <= 1))
  expect_equal(logn$cost_sd[1L], sqrt((exp(s1^2) - 1) * 2e5^2 * exp(s1^2) +
                                        (100 * 500)^2 * (exp(s2^2) - 1) * exp(s2^2)),
               tolerance = 0.02)
  expect_identical(do.call(pex_enbs, c(args, costs = "lognormal"))$p_worth, logn$p_worth)
  expect_error(do.call(pex_enbs, c(utils::modifyList(args, list(setup_cost_range = c(0, 4e5))),
                                   costs = "lognormal")), "interval above 0")
})
