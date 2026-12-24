test_that("the distribution functions give flexsurv's values and draws", {
  skip_if_not_installed("flexsurv")
  q <- c(-1, 0, 0.3, 2.5, 50, Inf, NA)
  p <- c(0, 0.1, 0.5, 0.999, 1, NA)
  for (lt in c(TRUE, FALSE)) {
    for (shape in c(-0.5, 0, 0.2)) {
      expect_identical(pgompertz(q, shape, 0.3, lt), flexsurv::pgompertz(q, shape, 0.3, lt))
      expect_identical(qgompertz(p, shape, 0.3, lt), flexsurv::qgompertz(p, shape, 0.3, lt))
    }
    expect_identical(pllogis(q, 1.7, 4, lt, TRUE), flexsurv::pllogis(q, 1.7, 4, lt, TRUE))
    expect_identical(qllogis(p, 1.7, 4, lt), flexsurv::qllogis(p, 1.7, 4, lt))
    expect_identical(pweibullPH(q, 1.4, 0.2, lt), flexsurv::pweibullPH(q, 1.4, 0.2, lt))
    for (Q in c(-0.8, 0, 0.6)) {
      expect_identical(pgengamma(q, 1, 0.7, Q, lt), flexsurv::pgengamma(q, 1, 0.7, Q, lt))
      expect_identical(qgengamma(p, 1, 0.7, Q, lt), flexsurv::qgengamma(p, 1, 0.7, Q, lt))
    }
  }
  same_draws <- function(f, g, ...) {
    set.seed(7)
    a <- f(...)
    set.seed(7)
    expect_identical(a, g(...))
  }
  same_draws(rgompertz, flexsurv::rgompertz, 100, -0.3, c(0.05, 0.2))
  same_draws(rllogis, flexsurv::rllogis, 100, 2, 6)
  same_draws(rweibullPH, flexsurv::rweibullPH, 100, 1.5, 0.05)
  for (Q in c(-0.8, 0, 0.6)) same_draws(rgengamma, flexsurv::rgengamma, 100, 1, 0.7, Q)
  expect_warning(expect_identical(qgompertz(0.5, 0.1, -1), NaN), "Negative rate parameter")
})

test_that("the distribution functions correct flexsurv's log.p and mixed Q draws", {
  expect_equal(qllogis(log(0.5), 1.7, 4, log.p = TRUE), 4)
  set.seed(3)
  x <- rgengamma(2, mu = c(0, 5), sigma = 0.5, Q = c(0.5, 0))
  set.seed(3)
  normal <- rlnorm(2, c(0, 5), 0.5)
  expect_equal(x[2], normal[2])
})
