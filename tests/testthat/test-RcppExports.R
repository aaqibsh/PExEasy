test_that("qcond_*() give the time left after lower_bound, as the curves' quantiles do", {
  u <- c(0.05, 0.3, 0.7, 0.95)
  lb <- 3
  left <- \(surv, inv) inv((1 - u) * surv(lb)) - lb
  expect_equal(qcond_exp(u, 0.2), qexp(u, 0.2))
  expect_equal(qcond_weibull(u, 1.5, 8, lb),
               left(\(t) pweibull(t, 1.5, 8, lower.tail = FALSE),
                    \(s) qweibull(s, 1.5, 8, lower.tail = FALSE)))
  expect_equal(qcond_weibullPH(u, 1.5, 0.05, lb),
               left(\(t) flexsurv::pweibullPH(t, 1.5, 0.05, lower.tail = FALSE),
                    \(s) flexsurv::qweibullPH(s, 1.5, 0.05, lower.tail = FALSE)))
  expect_equal(qcond_llogis(u, 2, 6, lb),
               left(\(t) flexsurv::pllogis(t, 2, 6, lower.tail = FALSE),
                    \(s) flexsurv::qllogis(s, 2, 6, lower.tail = FALSE)))
  expect_equal(qcond_gompertz(u, 0.1, 0.05, lb),
               left(\(t) flexsurv::pgompertz(t, 0.1, 0.05, lower.tail = FALSE),
                    \(s) flexsurv::qgompertz(s, 0.1, 0.05, lower.tail = FALSE)))
  expect_equal(qcond_lnorm(u, 2, 0.7, lb, plnorm(lb, 2, 0.7, lower.tail = FALSE)),
               left(\(t) plnorm(t, 2, 0.7, lower.tail = FALSE),
                    \(s) qlnorm(s, 2, 0.7, lower.tail = FALSE)))
  expect_equal(qcond_norm(u, 10, 3, lb, pnorm(lb, 10, 3, lower.tail = FALSE)),
               left(\(t) pnorm(t, 10, 3, lower.tail = FALSE),
                    \(s) qnorm(s, 10, 3, lower.tail = FALSE)))
  expect_equal(qcond_gamma(u, 2, 0.2, lb, pgamma(lb, 2, 0.2, lower.tail = FALSE)),
               left(\(t) pgamma(t, 2, 0.2, lower.tail = FALSE),
                    \(s) qgamma(s, 2, 0.2, lower.tail = FALSE)))
})

test_that("qcond_*() give NA for a quantile outside 0 to 1 and refuse parameters of another length", {
  expect_identical(qcond_exp(c(-0.1, 1.2), 0.2), c(NA_real_, NA_real_))
  expect_identical(is.na(qcond_weibull(c(-0.1, 0.5, 1.2), 1.5, 8)), c(TRUE, FALSE, TRUE))
  expect_error(qcond_weibull(c(0.2, 0.5, 0.7), c(1, 2), 8), "length 1 or equal to 'rnd'")
  expect_error(qcond_norm(c(0.2, 0.5), 10, 3, 0, c(1, 1, 1)), "length 1 or equal to 'rnd'")
})

test_that("qcond_gompertz() gives Inf to the share that never has the event after the bound", {
  cap <- pcond_gompertz(Inf, -0.5, 0.1, 2)
  p <- c(0.2, 0.6) * cap
  expect_equal(pcond_gompertz(qcond_gompertz(p, -0.5, 0.1, 2), -0.5, 0.1, 2), p)
  expect_identical(qcond_gompertz(c(cap + 0.01, 1), -0.5, 0.1, 2), c(Inf, Inf))
})

test_that("rpoisgamma_rcpp() gives the same draws for the same seed, as rpoisgamma() does", {
  a <- rpoisgamma_rcpp(5, rate = 1, theta = 1, obs_time = 5, seed = 7, return_ind_rate = TRUE)
  expect_identical(a, rpoisgamma_rcpp(5, rate = 1, theta = 1, obs_time = 5, seed = 7,
                                      return_ind_rate = TRUE))
  expect_equal(a, rpoisgamma(5, rate = 1, theta = 1, obs_time = 5, seed = 7,
                             return_ind_rate = TRUE))
  expect_equal(rpoisgamma_rcpp(2, rate = 1, obs_time = 1, seed = 1,
                               return_ind_rate = TRUE)$ind_rate, c(1, 1))
  df <- rpoisgamma_rcpp(3, rate = 2, obs_time = 1, seed = 8, return_df = TRUE,
                        return_ind_rate = TRUE)$df
  expect_equal(df$ind_rate, rep(2, nrow(df)))
})

test_that("luck_adj() gives the luck of the time left after a curve changes", {
  expect_equal(luck_adj(0.8, 0.6, 0.9), 1 - 0.1 * 0.8 / 0.6)
  expect_equal(luck_adj(0.8, 0.6, 0.9, condq = FALSE), 1 - 0.1 * 0.6 / 0.8)
  l0 <- 0.37
  l10 <- luck_adj(1, pweibull(10, 3, 50, lower.tail = FALSE), l0)
  expect_equal(qcond_weibull(l10, 3, 50, 10) + 10, qweibull(l0, 3, 50))
  s_old <- pweibull(10, 3, 50, lower.tail = FALSE)
  s_new <- pweibull(10, 3, 40, lower.tail = FALSE)
  l_new <- luck_adj(s_old, s_new, l0, condq = FALSE)
  expect_equal((1 - l_new) / s_new, (1 - l0) / s_old)
  expect_equal(luck_adj(c(1, 0.8), c(0.7, 0.6), c(A = 0.5, B = 0.6)),
               c(A = 1 - 0.5 / 0.7, B = 1 - 0.4 * 0.8 / 0.6))
  expect_identical(luck_adj(0, 0.5, 0.7), 0.7)
  expect_identical(luck_adj(0.8, 0, 0.5), 1e-9)
  expect_identical(luck_adj(1, 1, 1), 0.999999999)
})

test_that("luck_adj() refuses survivals of a length other than 1 or the luck's", {
  skip("D115 [discuss]: WARDEN's luck_adj() reads past the end of shorter survivals")
  expect_error(luck_adj(c(0.8, 0.7), 0.6, rep(0.5, 3)))
  expect_error(luck_adj(c(1, 0.8, 0.7), c(0.7, 0.6, 0.5), 0.5))
})

test_that("qtimecov() with \"exp\" gives the exact time, with a rate that changes at the steps of dt", {
  u <- c(0.05, 0.5, 0.95)
  rate <- \(.time) 0.2
  for (dt in c(0.1, 0.5, 1)) {
    expect_equal(vapply(u, \(l) qtimecov(l, rate, dist = "exp", dt = dt)$tte, 1),
                 qexp(u, 0.2), info = paste("dt", dt))
  }
  stepped <- \(.time) if (.time < 5) 0.1 else 0.3
  h <- -log1p(-c(0.2, 0.5, 0.9))
  expect_equal(vapply(c(0.2, 0.5, 0.9), \(l) qtimecov(l, stepped, dist = "exp", dt = 0.25)$tte, 1),
               ifelse(h <= 0.5, h / 0.1, 5 + (h - 0.5) / 0.3))
  rates <- 0.1 + 0.01 * (0:99)
  cum <- c(0, cumsum(rates))
  h <- -log1p(-0.7)
  k <- findInterval(h, cum)
  expect_equal(qtimecov(0.7, \(.time) 0.1 + 0.01 * floor(.time), dist = "exp", dt = 1)$tte,
               k - 1 + (h - cum[k]) / rates[k])
  expect_equal(qtimecov(0.6, rate, dist = "exp", start_time = 2)$tte, 2 + qexp(0.6, 0.2))
})

test_that("qtimecov() with \"weibullPH\" gives flexsurv's times where it is exact", {
  u <- c(0.05, 0.5, 0.95)
  expect_equal(vapply(u, \(l) qtimecov(l, \(.time) 1, \(.time) 0.2, "weibullPH", dt = 0.5)$tte, 1),
               qexp(u, 0.2))
  stepped <- \(.time) 0.1 + 0.05 * floor(.time)
  expect_equal(vapply(u, \(l) qtimecov(l, \(.time) 1, stepped, "weibullPH", dt = 1)$tte, 1),
               vapply(u, \(l) qtimecov(l, stepped, dist = "exp", dt = 1)$tte, 1))
  first <- function(l, start) {
    qtimecov(l, \(.time) 1.5, \(.time) 0.05, "weibullPH", dt = 50, start_time = start)$tte
  }
  expect_equal(vapply(u, first, 1, start = 0), flexsurv::qweibullPH(u, 1.5, 0.05))
  s2 <- flexsurv::pweibullPH(2, 1.5, 0.05, lower.tail = FALSE)
  expect_equal(vapply(u, first, 1, start = 2), flexsurv::qweibullPH(1 - (1 - u) * s2, 1.5, 0.05))
})

test_that("qtimecov() gives max_time for a later event, and chains two calls at max_time", {
  slow <- \(.time) 0.01
  expect_identical(qtimecov(0.9, slow, dist = "exp")$tte, 100)
  expect_identical(qtimecov(0.9, slow, dist = "exp", max_time = 50)$tte, 50)
  first <- qtimecov(0.3, \(.time) 0.1, dist = "exp", dt = 0.25, max_time = 1)
  expect_identical(first$tte, 1)
  second <- qtimecov(first$luck, \(.time) 0.2, dist = "exp", dt = 0.25, start_time = first$tte)
  expect_equal(second$tte, 1 + (-log1p(-0.3) - 0.1) / 0.2)
})

test_that("qtimecov() with parameters that never change gives the curve's quantile", {
  skip("D115 [discuss]: WARDEN's qtimecov() takes the time left from the previous step")
  u <- c(0.2, 0.6, 0.9)
  draw <- function(dist, a, b) {
    vapply(u, \(l) qtimecov(l, \(.time) a, \(.time) b, dist, dt = 0.5)$tte, 1)
  }
  expect_equal(draw("weibull", 1.5, 8), qweibull(u, 1.5, 8))
  expect_equal(draw("weibullPH", 1.5, 0.05), flexsurv::qweibullPH(u, 1.5, 0.05))
  expect_equal(draw("llogis", 2, 6), flexsurv::qllogis(u, 2, 6))
  expect_equal(draw("gompertz", 0.1, 0.05), flexsurv::qgompertz(u, 0.1, 0.05))
  expect_equal(draw("lnorm", 2, 0.7), qlnorm(u, 2, 0.7))
  expect_equal(draw("norm", 10, 3),
               qnorm((1 - u) * pnorm(0, 10, 3, lower.tail = FALSE), 10, 3, lower.tail = FALSE))
  expect_equal(draw("gamma", 2, 0.2), qgamma(u, 2, 0.2))
})

test_that("qtimecov() with parameters that change at the steps of dt gives the stepped curve's time", {
  skip("D115 [discuss]: WARDEN's qtimecov() takes the time left from the previous step")
  scale <- \(.time) 8 + 0.5 * floor(.time)
  stepped <- function(u, dt) {
    target <- -log1p(-u)
    t <- 0
    h <- 0
    repeat {
      b <- scale(t)
      step <- ((t + dt) / b)^1.5 - (t / b)^1.5
      if (h + step >= target) return(b * ((t / b)^1.5 + target - h)^(1 / 1.5))
      h <- h + step
      t <- t + dt
    }
  }
  for (u in c(0.2, 0.6)) {
    expect_equal(qtimecov(u, \(.time) 1.5, scale, "weibull", dt = 0.5)$tte, stepped(u, 0.5),
                 info = paste("luck", u))
  }
})

test_that("qtimecov() chained at max_time gives the time of one call, whatever dt", {
  skip("D115 [discuss]: WARDEN's qtimecov() can return the luck of a time after max_time")
  rate <- \(.time) 0.1
  for (dt in c(0.1, 0.3)) {
    first <- qtimecov(0.3, rate, dist = "exp", dt = dt, max_time = 1)
    second <- qtimecov(first$luck, rate, dist = "exp", dt = dt, start_time = first$tte)
    expect_equal(second$tte, qexp(0.3, 0.1), info = paste("dt", dt))
  }
})

test_that("qtimecov() refuses a dt of 0 or below", {
  skip("D115 [discuss]: WARDEN's qtimecov() loops for ever with a dt of 0 or below")
  expect_error(qtimecov(0.5, \(.time) 0.1, dist = "exp", dt = 0))
  expect_error(qtimecov(0.5, \(.time) 0.1, dist = "exp", dt = -1))
})
