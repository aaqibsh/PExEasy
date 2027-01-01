test_that("a cohort model hands its survivors to a simulation", {
  s <- pex_example("sick_sicker")
  d <- pex_hybrid_example_sim()
  h <- pex_hybrid(s, d, at = 10, start_item = "start",
                  states = c(Healthy = 0, Sick = 1, Sicker = 2))
  short <- s
  short$settings$n_cycles <- 10L
  first <- pex_run(short)
  expect_equal(h$summary$cost_cohort, first$summary$cost)
  tr <- first$trace$SoC
  expect_equal(h$summary$alive[1], unname(1 - tr[nrow(tr), "Dead"]))
  expect_equal(h$summary$cost, h$summary$cost_cohort + h$summary$cost_sim)
  expect_equal(as.vector(tapply(h$shares$share, h$shares$strategy, sum)), rep(1, 4))
  expect_s3_class(h, "pex_hybrid")
  expect_output(print(h), "Against SoC")
})

test_that("pex_hybrid() refuses models that do not fit together", {
  s <- pex_example("sick_sicker")
  d <- pex_hybrid_example_sim()
  st <- c(Healthy = 0, Sick = 1, Sicker = 2)
  expect_error(pex_hybrid(s, d, at = 10.5, "start", st), "whole number")
  expect_error(pex_hybrid(s, d, at = 10, "nothing", st), "item of the simulation")
  expect_error(pex_hybrid(s, d, at = 10, "start", c(Healthy = 0, Sick = 1)), "no code")
  d2 <- d
  d2$settings$discount_costs <- 0.05
  expect_error(pex_hybrid(s, d2, at = 10, "start", st), "same discount rates")
  expect_error(pex_hybrid(pex_example("hiv"), d, at = 10, "start", st), "same strategies")
})
