test_that("draw_tte draws with flexsurv's coefficients, beta_tx acting on the rate or the times", {
  same <- function(dist, coefs, ref) {
    drawn <- do.call(draw_tte, c(list(5, dist), coefs, list(beta_tx = 0.5, seed = 11)))
    set.seed(11)
    expect_equal(drawn, ref(), info = dist)
  }
  same("exp", list(coef1 = log(0.1)), \() rexp(5, 0.1 * 0.5))
  same("weibull", list(coef1 = log(1.5), coef2 = log(10)), \() rweibull(5, 1.5, 10 * 0.5))
  same("weibullPH", list(coef1 = log(1.5), coef2 = log(0.03)),
       \() flexsurv::rweibullPH(5, 1.5, 0.03 * 0.5))
  same("llogis", list(coef1 = log(2), coef2 = log(10)), \() flexsurv::rllogis(5, 2, 10 * 0.5))
  same("gompertz", list(coef1 = 0.05, coef2 = log(0.05)),
       \() flexsurv::rgompertz(5, 0.05, 0.05 * 0.5))
  same("lnorm", list(coef1 = log(10), coef2 = log(0.8)), \() rlnorm(5, log(10 / 0.5), 0.8))
  same("gamma", list(coef1 = log(2), coef2 = log(0.2)), \() rgamma(5, 2, 0.2 * 0.5))
  same("gengamma", list(coef1 = log(10), coef2 = log(0.8), coef3 = 0.5),
       \() flexsurv::rgengamma(5, log(10 * 0.5), 0.8, 0.5))
  same("beta", list(coef1 = 2, coef2 = 3), \() rbeta(5, 2, 3))
  expect_error(draw_tte(1, "cauchy", 0, 1), "Invalid distribution")
})

test_that("draw_tte's normal draws are around coef1 unless beta_tx is given", {
  expect_equal(mean(draw_tte(1e5, "norm", 10, 1, seed = 1)), 10, tolerance = 0.002)
  expect_equal(colMeans(draw_tte(1e5, "mvnorm", c(10, 20), diag(2), seed = 1)), c(10, 20),
               tolerance = 0.002)
})

test_that("draw_tte's draws with beta_tx = 0 are R's, and no beta_tx has no effect", {
  drawn <- draw_tte(5, "norm", 10, 1, beta_tx = 0, seed = 11)
  set.seed(11)
  expect_equal(drawn, rnorm(5, 10, 1))
  drawn <- draw_tte(5, "mvnorm", c(10, 20), diag(2), beta_tx = 0, seed = 11)
  set.seed(11)
  expect_equal(drawn, MASS::mvrnorm(5, c(10, 20), diag(2)))
  expect_equal(draw_tte(5, "exp", log(0.2), seed = 11), draw_tte(5, "exp", log(0.2), beta_tx = 1,
                                                                 seed = 11))
  expect_equal(draw_tte(5, "norm", 10, 1, seed = 11), draw_tte(5, "norm", 10, 1, beta_tx = 0,
                                                               seed = 11))
})

test_that("rbeta_mse and qbeta_mse follow the beta distribution of the mean and SE given", {
  moment <- \(k) integrate(\(u) qbeta_mse(u, 0.3, 0.08)^k, 0, 1, rel.tol = 1e-10)$value
  expect_equal(c(moment(1), sqrt(moment(2) - moment(1)^2)), c(0.3, 0.08), tolerance = 1e-8)
  x <- rbeta_mse(1e5, c(0.3, 0.8), c(0.08, 0.05), seed = 1)
  expect_length(x, 2e5)
  first <- x[c(TRUE, FALSE)]
  second <- x[c(FALSE, TRUE)]
  expect_equal(c(mean(first), sd(first)), c(0.3, 0.08), tolerance = 0.01)
  expect_equal(c(mean(second), sd(second)), c(0.8, 0.05), tolerance = 0.01)
})

test_that("rgamma_mse and qgamma_mse follow the gamma distribution of the mean and SE given", {
  moment <- \(k) integrate(\(u) qgamma_mse(u, 2, 0.5)^k, 0, 1, rel.tol = 1e-10)$value
  expect_equal(c(moment(1), sqrt(moment(2) - moment(1)^2)), c(2, 0.5), tolerance = 1e-6)
  x <- rgamma_mse(1e5, 2, 0.5, seed = 1)
  expect_equal(c(mean(x), sd(x)), c(2, 0.5), tolerance = 0.01)
  expect_identical(rgamma_mse(2, c(2, 5, 0), c(0, 0, 0.1), seed = 1), c(2, 5, 0, 2, 5, 0))
})

test_that("a standard error of 0 in one cell leaves the beta draws of the others as they were", {
  x <- rbeta_mse(4, c(0.3, 0.6), c(0, 0.1), seed = 2)
  expect_equal(x[c(TRUE, FALSE)], rep(0.3, 4))
  a <- ((1 - 0.6) / 0.1^2 - 1 / 0.6) * 0.6^2
  set.seed(2)
  expect_identical(x[c(FALSE, TRUE)], rbeta(4, a, a * (1 / 0.6 - 1)))
  expect_equal(qbeta_mse(c(0.2, 0.8), c(0.3, 0.6), c(0, 0.1)),
               c(0.3, qbeta(0.8, a, a * (1 / 0.6 - 1))))
})

test_that("a standard error of 0 gives a mean of 0 or 1 without warnings", {
  expect_no_warning(x <- rbeta_mse(2, c(0, 1), 0, seed = 1))
  expect_equal(x, c(0, 1, 0, 1))
  expect_no_warning(expect_equal(qbeta_mse(0.4, c(0, 1), 0), c(0, 1)))
  set.seed(3)
  a <- runif(2)
  set.seed(3)
  rbeta_mse(1, 0, 0)
  expect_identical(runif(2), a)
})

test_that("a standard error of 0 gives the mean, without warnings", {
  expect_equal(rbeta_mse(3, 0.3, 0, seed = 1), rep(0.3, 3))
  expect_equal(qbeta_mse(0.6, 0.3, 0), 0.3)
  expect_no_warning(expect_equal(qgamma_mse(0.6, 2, 0), 2))
})

test_that("rdirichlet draws rows that sum to 1, with the Dirichlet's means and variances", {
  alpha <- matrix(c(80, 15, 5, 0, 60, 40), 2, byrow = TRUE)
  expect_equal(rowSums(rdirichlet(1, alpha, seed = 1)), c(1, 1))
  d <- rdirichlet(20000, alpha, seed = 2)
  expect_length(d, 20000)
  cell <- vapply(d, \(x) x[1, 1], 0)
  expect_equal(mean(cell), 0.8, tolerance = 0.005)
  expect_equal(var(cell), 0.8 * 0.2 / 101, tolerance = 0.05)
  expect_true(all(vapply(d, \(x) x[2, 1], 0) == 0))
  expect_error(rdirichlet(1, matrix(c(1, -1), 1)), "positive")
})

test_that("rdirichlet_prob keeps the means of each row", {
  p <- matrix(c(0.7, 0.2, 0.1, 0.1, 0.6, 0.3), 2, byrow = TRUE)
  d <- rdirichlet_prob(20000, p, p / 10, seed = 3)
  expect_equal(Reduce(`+`, d) / 20000, p, tolerance = 0.01)
  expect_true(all(abs(vapply(d, rowSums, numeric(2)) - 1) < 1e-12))
})

test_that("the conditional Gompertz functions follow the Gompertz distribution after the bound", {
  surv <- \(x) 1 - flexsurv::pgompertz(x, 0.08, 0.01)
  t <- c(0.5, 2, 5)
  expect_equal(pcond_gompertz(t, 0.08, 0.01, 50), 1 - surv(50 + t) / surv(50), tolerance = 1e-10)
  expect_equal(qcond_gompertz(pcond_gompertz(t, 0.08, 0.01, 50), 0.08, 0.01, 50), t)
  x <- rcond_gompertz(1000, 0.08, 0.01, 50, seed = 4)
  set.seed(4)
  expect_equal(pcond_gompertz(x, 0.08, 0.01, 50), 1 - runif(1000), tolerance = 1e-10)
  y <- rcond_gompertz_lu(1000, 0.08, 0.01, lower_bound = 50, upper_bound = 60, seed = 5)
  expect_true(all(y > 0 & y <= 10))
  set.seed(5)
  u <- runif(1000, 1 - surv(50), 1 - surv(60))
  expect_equal(1 - surv(50 + y), u, tolerance = 1e-10)
})

test_that("the conditional Gompertz functions give Inf to a share without the event, and shape 0", {
  never <- exp(0.1 / -0.5)
  x <- rcond_gompertz(1e4, -0.5, 0.1, seed = 1)
  expect_false(anyNA(x))
  expect_equal(mean(is.infinite(x)), never, tolerance = 0.02)
  expect_equal(mean(is.infinite(rcond_gompertz_lu(1e4, -0.5, 0.1, seed = 1))), never,
               tolerance = 0.02)
  expect_equal(qcond_gompertz(c(0.1, 0.9), -0.5, 0.1, 0),
               flexsurv::qgompertz(c(0.1, 0.9), -0.5, 0.1))
  expect_equal(pcond_gompertz(2, 0, 0.1), pexp(2, 0.1))
  expect_equal(qcond_gompertz(0.5, 0, 0.1, 0), qexp(0.5, 0.1))
  expect_true(is.finite(rcond_gompertz(1, 0, 0.1, seed = 1)))
})

test_that("the conditional Gompertz draws keep WARDEN's values for a positive shape", {
  x <- rcond_gompertz(5, 0.08, 0.01, 50, seed = 4)
  set.seed(4)
  expect_identical(x, (1 / 0.08) * log(1 - ((0.08 / 0.01) * log(runif(5)) / exp(0.08 * 50))))
  y <- rcond_gompertz_lu(5, 0.08, 0.01, lower_bound = 50, seed = 5)
  set.seed(5)
  expect_identical(y, flexsurv::qgompertz(runif(5, flexsurv::pgompertz(50, 0.08, 0.01), 1),
                                          0.08, 0.01) - 50)
  expect_true(all(is.finite(rcond_gompertz_lu(1000, -0.5, 0.1, upper_bound = 3, seed = 1))))
})

test_that("rpoisgamma draws the events of a Poisson process, or a Poisson-gamma one with theta", {
  pois <- rpoisgamma(20000, rate = 0.8, obs_time = 2, seed = 6)
  k <- lengths(pois)
  expect_equal(c(mean(k), var(k)), c(1.6, 1.6), tolerance = 0.03)
  expect_true(all(unlist(pois) <= 2))
  expect_false(any(vapply(pois, is.unsorted, TRUE)))
  set.seed(7)
  k <- lengths(rpoisgamma(20000, rate = 0.8, theta = 2, obs_time = 2))
  expect_equal(c(mean(k), var(k)), c(1.6, 1.6 + 1.6^2 / 2), tolerance = 0.05)
  df <- rpoisgamma(3, rate = 2, obs_time = 1, seed = 8, return_df = TRUE)
  expect_named(df, c(".id", "tte", "t_btw_evt", "evt_num", "evt_count"))
  expect_equal(df$t_btw_evt, ave(df$tte, df$.id, FUN = \(x) diff(c(0, x))))
})

test_that("rpoisgamma gives the same draws for the same seed, and the rates without theta", {
  a <- rpoisgamma(5, rate = 1, theta = 1, obs_time = 5, seed = 7, return_ind_rate = TRUE)
  b <- rpoisgamma(5, rate = 1, theta = 1, obs_time = 5, seed = 7, return_ind_rate = TRUE)
  expect_identical(a, b)
  expect_equal(rpoisgamma(2, rate = 1, obs_time = 1, seed = 1, return_ind_rate = TRUE)$ind_rate,
               c(1, 1))
})

test_that("rpoisgamma's table gives each one's rate without theta", {
  df <- rpoisgamma(3, rate = 2, obs_time = 1, seed = 8, return_df = TRUE, return_ind_rate = TRUE)
  plain <- rpoisgamma(3, rate = 2, obs_time = 1, seed = 8, return_df = TRUE)
  expect_equal(df$ind_rate, rep(2, nrow(df)))
  expect_equal(df$tte, plain$tte)
  expect_equal(df$.id, plain$.id)
})

test_that("cond_mvn gives the conditional mean and covariance given one known value", {
  mu <- c(1, 2, 3)
  sigma <- matrix(c(0.2, 0.05, 0.1, 0.05, 0.3, 0.05, 0.1, 0.05, 0.4), 3)
  res <- cond_mvn(mu, sigma, 1, 1.4)
  expect_equal(c(res$mean), mu[2:3] + sigma[2:3, 1] / 0.2 * 0.4)
  expect_equal(res$covariance, sigma[2:3, 2:3] - tcrossprod(sigma[2:3, 1]) / 0.2)
  expect_error(cond_mvn(mu, sigma, 1:3, mu), "all parameters")
})

test_that("cond_dirichlet shares what the known values leave among the others by their alphas", {
  expect_equal(cond_dirichlet(c(2, 3, 4), 2, 0.5), c(2, 4) / 6 * 0.5)
  expect_equal(cond_dirichlet(c(2, 3, 4), 2, 0.5, full_output = TRUE), c(1 / 6, 0.5, 1 / 3))
  expect_error(cond_dirichlet(c(2, 3, 4), 1:2, c(0.7, 0.4)), "<= 1")
  expect_error(cond_dirichlet(c(2, 3, 4), 1, -0.1), "negative")
})
