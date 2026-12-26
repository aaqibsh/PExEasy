test_that("multi-state moves are fitted and make flexsurv's Markov model (item 138)", {
  skip_if_not_installed("flexsurv")
  d <- as.data.frame(flexsurv::bosms3)
  f <- pex_fit_multistate(d, "from", "to", "Tstart", "Tstop", "status",
                          distributions = c("exponential", "weibull"), clock = "forward",
                          states = c("Well", "BOS", "Dead"))
  expect_s3_class(f, "pex_multistate_fits")
  expect_identical(f$transitions$name, c("m_well_bos", "m_well_dead", "m_bos_dead"))
  expect_identical(f$states, c("Well", "BOS", "Dead"))
  m <- pex_multistate_model(f, distributions = "weibull", cycle_length = 1 / 104,
                            n_cycles = 104 * 3)
  expect_identical(m$states$dead, c(FALSE, FALSE, TRUE))
  tr <- pex_run(m)$trace$All
  fl <- lapply(1:3, function(k) {
    flexsurv::flexsurvreg(survival::Surv(Tstart, Tstop, status) ~ 1,
                          data = d[d$trans == k, ], dist = "weibull")
  })
  tmat <- rbind(c(NA, 1, 2), c(NA, NA, 3), c(NA, NA, NA))
  p <- flexsurv::pmatrix.fs(flexsurv::fmsm(fl[[1]], fl[[2]], fl[[3]], trans = tmat), t = 3,
                            trans = tmat)
  expect_equal(unname(tr[3 * 104 + 1, ]), unname(p[1, ]), tolerance = 2e-3)
  expect_error(pex_multistate_model(f, distributions = c(m_x = "weibull")), "not a fitted move")
  expect_error(pex_fit_multistate(transform(d, Tstop = Tstart), "from", "to", "Tstart", "Tstop",
                                  "status"), "not after")
})

test_that("a semi-Markov model tracks the time in each state (item 138)", {
  set.seed(1)
  n <- 300
  ill <- rexp(n, 0.3)
  die <- rexp(n, 0.1)
  cens <- runif(n, 2, 8)
  first <- pmin(ill, die, cens)
  after <- first + rexp(n, 0.4)
  ms <- rbind(
    data.frame(from = "Well", to = "Ill", start = 0, stop = first,
               status = as.numeric(first == ill)),
    data.frame(from = "Well", to = "Dead", start = 0, stop = first,
               status = as.numeric(first == die)),
    data.frame(from = "Ill", to = "Dead", start = first, stop = pmin(after, cens),
               status = as.numeric(after <= cens))[first == ill, ])
  f <- pex_fit_multistate(ms, "from", "to", "start", "stop", "status",
                          distributions = c("exponential", "weibull"))
  m <- pex_multistate_model(f, n_cycles = 60)
  expect_true(any(grepl("time_in_state", m$transitions$expression)))
  expect_true(all(grepl("competing_prob", m$transitions$expression[m$transitions$from == "Well" &
                                                                     m$transitions$to != "Well"])))
  r <- pex_run(m)
  expect_equal(rowSums(r$trace$All), rep(1, 61), tolerance = 1e-12)
})
