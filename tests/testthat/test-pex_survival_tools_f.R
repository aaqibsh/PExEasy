test_that("pex_general_survival follows the life table (item 160)", {
  g <- pex_general_survival("GBR", 60, times = c(0, 10), male_share = 0.5)
  lt <- pex_life_table("GBR", "both", male_share = 0.5, start_age = 60)
  expect_equal(g$survival[2], prod(1 - lt$q[1:10]), tolerance = 1e-10)
  expect_equal(g$survival[1], 1)
  expect_true(all(g$hazard > 0))
  expect_error(pex_general_survival("GBR", 60.5), "whole number")
  fits <- pex_fit_survival(data.frame(t = rexp(50, 0.2), e = 1), "t", "e", "os",
                           distributions = "exponential")
  pdf(NULL)
  on.exit(grDevices::dev.off())
  expect_silent(plot(fits, max_time = 20, general = g))
  expect_error(plot(fits, type = "cloglog", general = g), "survival and hazard")
})

test_that("pex_hazard_table gives each interval's constant hazard (item 164)", {
  h <- pex_hazard_table(c(0, 1, 3), c(1, 0.8, 0.5))
  expect_equal(h$hazard, c(-log(0.8), -log(0.5 / 0.8) / 2))
  expect_equal(h$probability, c(0.2, 1 - 0.5 / 0.8))
  sm <- pex_hazard_table(c(0, 1, 2, 3), c(1, 0.8, 0.7, 0.4), smooth = 3)
  expect_equal(sm$hazard[2], mean(-log(c(0.8, 0.7 / 0.8, 0.4 / 0.7))))
  to_zero <- pex_hazard_table(c(0, 1, 2, 3), c(1, 0.5, 0.25, 0), smooth = 3)
  expect_equal(to_zero$probability, c(0.5, 0.5, 1))
  expect_error(pex_hazard_table(c(0, 1), c(1, 1.2)), "never rising")
})

test_that("pex_simulate_survival draws data that refit to the curve (item 166)", {
  curve <- pex_survival_curve("os", "weibull", shape = 1.2, scale = 6)
  set.seed(99)
  before <- .Random.seed
  d <- pex_simulate_survival(curve, n = 4000, follow_up = 40, seed = 1)
  expect_identical(.Random.seed, before)
  fit <- pex_fit_survival(d, "time", "event", "os", distributions = "weibull")$weibull
  expect_equal(fit$parameters$value, c(1.2, 6), tolerance = 0.05)
  cured <- pex_survival_curve("os", "weibull", shape = 1.2, scale = 6, cure = "mixture",
                              theta = 0.3)
  d2 <- pex_simulate_survival(cured, n = 4000, follow_up = 60, seed = 2)
  expect_equal(mean(d2$event == 0), 0.3, tolerance = 0.03)
  short <- pex_simulate_survival(curve, n = 100, follow_up = 1, accrual = 1)
  expect_true(all(short$time <= 2 + 1e-12))
})

test_that("pex_multistate_data and pex_pfs_os_data reshape both ways (item 162)", {
  d <- data.frame(pfs = c(1, 2, 3, 2), pfs_e = c(1, 1, 0, 1), os = c(2, 2, 3, 2),
                  os_e = c(1, 1, 0, 0))
  ms <- pex_multistate_data(d, "pfs", "pfs_e", "os", "os_e")
  expect_equal(nrow(ms), 9)
  expect_equal(sum(ms$status), 4)
  back <- pex_pfs_os_data(ms, "from", "to", "start", "stop", "status")
  expect_equal(back$pfs_time, d$pfs)
  expect_equal(back$os_time, d$os)
  expect_equal(back$os_event[1:3], d$os_e[1:3])
  expect_error(pex_multistate_data(transform(d, pfs = os + 1), "pfs", "pfs_e", "os", "os_e"),
               "longer than overall")
})

test_that("pex_export_curves writes a curve's survival with its draws (item 161)", {
  curve <- pex_survival_curve("os", "weibull", shape = 1.2, scale = 6,
                              cov = matrix(c(0.01, 0, 0, 0.02), 2))
  out <- pex_export_curves(curve, 0:4, n_sim = 3)
  expect_equal(names(out), c("time", "estimate", "draw_1", "draw_2", "draw_3"))
  expect_equal(out$estimate, surv_weibull(0:4, 1.2, 6))
  f <- tempfile(fileext = ".csv")
  pex_export_curves(curve, 0:4, n_sim = 2, file = f)
  expect_equal(nrow(utils::read.csv(f)), 5)
  expect_error(pex_export_curves(curve, -1), "at least 0")
})
