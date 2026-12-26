test_that("an event log gives a simulation with its chances and times", {
  set.seed(3)
  n <- 300
  recs <- lapply(seq_len(n), function(i) {
    t1 <- rexp(1, 8)
    if (runif(1) < 0.6) {
      t2 <- t1 + rexp(1, 4)
      data.frame(patient = i, activity = c("referral", "clinic", "surgery"),
                 time = c(0, t1, t2))
    } else {
      data.frame(patient = i, activity = c("referral", "clinic", "discharge"),
                 time = c(0, t1, t1 + rexp(1, 12)))
    }
  })
  log <- do.call(rbind, recs)
  m <- pex_simulation_from_log(log, costs = c(surgery = 4000))
  tr <- attr(m, "transitions")
  after <- tr[tr$from == "clinic", ]
  expect_equal(sum(after$probability), 1)
  expect_equal(after$n[after$to == "surgery"], sum(log$activity == "surgery"))
  expect_false(any(pex_validate(m)$severity == "error"))
  r <- pex_run(m)
  share <- sum(log$activity == "surgery") / n
  expect_equal(r$summary$cost / 4000, share, tolerance = 0.1)
  expect_identical(sort(m$dirichlet$parameter), sort(c("p_clinic_discharge",
                                                       "p_clinic_surgery")))
  w <- pex_simulation_from_log(log, distribution = "weibull")
  expect_true(any(startsWith(w$parameters$name, "shape_")))
  expect_error(pex_simulation_from_log(log, time = "when"), "no column")
})
