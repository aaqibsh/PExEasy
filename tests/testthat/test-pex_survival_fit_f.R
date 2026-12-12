fs_times <- c(0, 0.25, 0.5, 1, 2, 3, 5, 7.5, 10, 15)

# Row `row` of a curve's formulas at `time`, with each parameter at its value,
# evaluated as the engine evaluates formulas.
fit_curve <- function(x, row, time, what = "survival", cycle_length = 1) {
  env <- new.env(parent = .pex_sandbox())
  for (k in seq_len(nrow(x$parameters))) {
    assign(x$parameters$name[k], x$parameters$value[k], envir = env)
  }
  env$time <- env$time_in_state <- time
  env$cycle_length <- cycle_length
  .pex_eval(.pex_parse(x$formulas[[what]][row], "test"), env, length(time), "test")
}

rel_diff <- function(a, b) max(abs(a - b) / pmax(abs(b), 1e-300))

fs_bc_fit <- function(dist, ...) {
  if (dist == "spline") {
    flexsurv::flexsurvspline(survival::Surv(recyrs, censrec) ~ group, data = flexsurv::bc, ...)
  } else {
    flexsurv::flexsurvreg(survival::Surv(recyrs, censrec) ~ group, data = flexsurv::bc,
                          dist = dist, ...)
  }
}

# flexsurv's survival at `time`, one column per row of `newdata`.
fs_survival <- function(fit, time, newdata = data.frame(group = c("Good", "Medium", "Poor"))) {
  s <- summary(fit, newdata = newdata, t = time, type = "survival", ci = FALSE, tidy = TRUE)
  matrix(s$est, nrow = length(time))
}

test_that("pex_survival_fit reproduces flexsurv's survival and probabilities for every distribution", {
  fits <- list(exponential = fs_bc_fit("exp"), weibull = fs_bc_fit("weibull"),
               weibull_ph = fs_bc_fit("weibullPH"), gompertz = fs_bc_fit("gompertz"),
               loglogistic = fs_bc_fit("llogis"), lognormal = fs_bc_fit("lnorm"),
               gamma = fs_bc_fit("gamma"), gengamma = fs_bc_fit("gengamma"),
               spline = fs_bc_fit("spline", k = 1),
               spline_odds = fs_bc_fit("spline", k = 2, scale = "odds"),
               spline_normal = fs_bc_fit("spline", k = 1, scale = "normal"))
  for (d in names(fits)) {
    x <- pex_survival_fit(fits[[d]], "rfs")
    expect_equal(x$formulas$group, c("Good", "Medium", "Poor"), info = d)
    expect_match(x$formulas$survival, paste0("^surv_", d, "\\(time, "), info = d)
    expect_match(x$formulas$probability, paste0("^tp_", d, "\\(time, cycle_length, "), info = d)
    s <- fs_survival(fits[[d]], fs_times)
    s_next <- fs_survival(fits[[d]], fs_times + 0.25)
    for (i in 1:3) {
      expect_lt(rel_diff(fit_curve(x, i, fs_times), s[, i]), 1e-12,
                label = paste("survival", d, i))
      expect_lt(rel_diff(fit_curve(x, i, fs_times, "probability", 0.25), 1 - s_next[, i] / s[, i]),
                1e-9, label = paste("probability", d, i))
    }
  }
})

test_that("pex_survival_fit writes the formulas in the model's years, on either clock", {
  fit <- flexsurv::flexsurvreg(survival::Surv(rectime, censrec) ~ 1, data = flexsurv::bc,
                               dist = "weibull")
  x <- pex_survival_fit(fit, "rfs", unit = "days", clock = "time_in_state")
  expect_equal(x$formulas, data.frame(
    survival = "surv_weibull(time_in_state * 365.25, rfs_shape, rfs_scale)",
    probability = "tp_weibull(time_in_state * 365.25, cycle_length * 365.25, rfs_shape, rfs_scale)"))
  s <- fs_survival(fit, fs_times * 365.25, newdata = NULL)
  expect_lt(rel_diff(fit_curve(x, 1, fs_times), s[, 1]), 1e-12)
  expect_match(pex_survival_fit(fit, "rfs", unit = "weeks")$formulas$survival,
               "^surv_weibull\\(time \\* 365.25 / 7, rfs_shape")
  expect_match(pex_survival_fit(fit, "rfs", unit = "months")$formulas$probability,
               "^tp_weibull\\(time \\* 12, cycle_length \\* 12, rfs_shape")
  expect_error(pex_survival_fit(fit, "rfs", unit = "decades"), "'unit'")
  expect_error(pex_survival_fit(fit, "rfs", clock = "cycle"), "'clock'")
})

test_that("pex_survival_fit applies covariates to every parameter they act on", {
  fit <- flexsurv::flexsurvreg(survival::Surv(recyrs, censrec) ~ group, anc = list(shape = ~ group),
                               data = flexsurv::bc, dist = "weibull")
  x <- pex_survival_fit(fit, "rfs")
  expect_equal(x$parameters$name, c("rfs_shape", "rfs_scale", "rfs_groupMedium", "rfs_groupPoor",
                                    "rfs_shape_groupMedium", "rfs_shape_groupPoor"))
  expect_equal(x$formulas$survival[2], paste("surv_weibull(time, rfs_shape * exp(rfs_shape_groupMedium),",
                                             "rfs_scale * exp(rfs_groupMedium))"))
  s <- fs_survival(fit, fs_times)
  for (i in 1:3) expect_lt(rel_diff(fit_curve(x, i, fs_times), s[, i]), 1e-12)
  expect_equal(pex_survival_fit(fs_bc_fit("gengamma"), "rfs")$formulas$survival[3],
               "surv_gengamma(time, rfs_mu + rfs_groupPoor, rfs_sigma, rfs_Q)")
  fit <- flexsurv::flexsurvspline(survival::Surv(recyrs, censrec) ~ group, anc = list(gamma1 = ~ group),
                                  data = flexsurv::bc, k = 1)
  x <- pex_survival_fit(fit, "rfs")
  expect_match(x$formulas$survival[3], paste0("^surv_spline\\(time, c\\(rfs_gamma0 \\+ rfs_groupPoor, ",
                                              "rfs_gamma1 \\+ rfs_gamma1_groupPoor, rfs_gamma2\\), ",
                                              "c\\(-1.6232312"))
  s <- fs_survival(fit, fs_times)
  for (i in 1:3) expect_lt(rel_diff(fit_curve(x, i, fs_times), s[, i]), 1e-12)
})

test_that("pex_survival_fit takes covariate values from newdata and keeps its other columns", {
  d <- flexsurv::bc
  d$age <- 45 + (seq_len(nrow(d)) * 37) %% 30
  fit <- flexsurv::flexsurvreg(survival::Surv(recyrs, censrec) ~ group + age, data = d,
                               dist = "weibull")
  expect_error(pex_survival_fit(fit, "rfs"), "newdata")
  nd <- data.frame(strategy = c("A", "B"), group = c("Good", "Poor"), age = c(55, 62.5))
  x <- pex_survival_fit(fit, "rfs", newdata = nd)
  expect_equal(x$formulas[c("strategy", "group", "age")], nd)
  expect_equal(x$formulas$survival[2],
               "surv_weibull(time, rfs_shape, rfs_scale * exp(rfs_groupPoor + rfs_age * 62.5))")
  s <- fs_survival(fit, fs_times, nd[c("group", "age")])
  for (i in 1:2) expect_lt(rel_diff(fit_curve(x, i, fs_times), s[, i]), 1e-12)
  expect_error(pex_survival_fit(fit, "rfs", newdata = data.frame(group = "Excellent", age = 60)),
               "Excellent")
  expect_error(pex_survival_fit(fit, "rfs", newdata = data.frame(group = "Good", age = NA)),
               "missing")
  expect_error(pex_survival_fit(fit, "rfs", newdata = data.frame(group = "Good")), "'age'")
  fit <- flexsurv::flexsurvreg(survival::Surv(recyrs, censrec) ~ group + splines::ns(age, 2),
                               data = d, dist = "weibull")
  x <- pex_survival_fit(fit, "rfs", newdata = nd)
  s <- fs_survival(fit, fs_times, nd[c("group", "age")])
  for (i in 1:2) expect_lt(rel_diff(fit_curve(x, i, fs_times), s[, i]), 1e-12)
})

test_that("pex_survival_fit gives the parameters on flexsurv's scale with the fit's covariance", {
  fit <- fs_bc_fit("gompertz")
  x <- pex_survival_fit(fit, "rfs")
  p <- x$parameters
  expect_equal(names(p), names(.pex_cols$parameters))
  expect_equal(p$name, c("rfs_shape", "rfs_rate", "rfs_groupMedium", "rfs_groupPoor"))
  expect_equal(p$dist, c("normal", "lognormal", "normal", "normal"))
  est <- fit$res.t[, "est"]
  expect_equal(p$value, c(est[1], exp(est[2]), est[3:4]), ignore_attr = TRUE)
  expect_equal(p$se, sqrt(diag(fit$cov)), ignore_attr = TRUE)
  pairs <- cbind(c(1, 1, 1, 2, 2, 3), c(2, 3, 4, 3, 4, 4))
  expect_equal(x$correlations, data.frame(parameter_1 = p$name[pairs[, 1]],
                                          parameter_2 = p$name[pairs[, 2]],
                                          correlation = stats::cov2cor(fit$cov)[pairs]))
  fit <- fs_bc_fit("weibull", fixedpars = 1)
  x <- pex_survival_fit(fit, "rfs")
  expect_equal(x$parameters$dist, c("fixed", "lognormal", "normal", "normal"))
  expect_equal(x$parameters$value[1], exp(fit$res.t[1, "est"]))
  expect_true(is.na(x$parameters$se[1]))
  expect_equal(nrow(x$correlations), 3)
  expect_false("rfs_shape" %in% c(x$correlations$parameter_1, x$correlations$parameter_2))
  expect_output(print(x), "Weibull")
  expect_output(print(x), "surv_weibull(time, rfs_shape, rfs_scale * exp(rfs_groupPoor))", fixed = TRUE)
})

test_that("pex_survival_fit gives the fit's log-likelihood, AIC and BIC", {
  fit <- fs_bc_fit("weibull")
  x <- pex_survival_fit(fit, "rfs")
  expect_equal(x$statistics, list(n = 686, events = 299, log_likelihood = fit$loglik,
                                  aic = fit$AIC, bic = -2 * fit$loglik + 4 * log(686)))
  expect_equal(x$statistics$bic, stats::BIC(fit))
  expect_output(print(x), "686 people, 299 events")
  fixed <- pex_survival_fit(fs_bc_fit("weibull", fixedpars = 1), "rfs")
  expect_equal(fixed$statistics$aic, -2 * fixed$statistics$log_likelihood + 2 * 3)
})

test_that("the PSA draws a fitted curve's parameters from the fit's multivariate normal distribution", {
  fit <- flexsurv::flexsurvreg(survival::Surv(recyrs, censrec) ~ group, anc = list(shape = ~ group),
                               data = flexsurv::bc, dist = "weibull")
  x <- pex_survival_fit(fit, "rfs")
  n <- 20000
  draws <- pex_sample_parameters(pex_add_survival_fit(pex_example("cancer_psm"), x), n_sim = n,
                                 seed = 1)[, x$parameters$name]
  log_scale <- x$parameters$dist == "lognormal"
  draws[, log_scale] <- log(draws[, log_scale])
  v <- fit$cov
  expect_true(all(abs(colMeans(draws) - fit$res.t[, "est"]) < 4 * sqrt(diag(v) / n)))
  expect_true(all(abs(stats::cov(draws) - v) < 4 * sqrt((outer(diag(v), diag(v)) + v^2) / n)))
})

test_that("pex_add_survival_fit adds a curve's parameters and correlations and replaces a refitted curve's", {
  m <- pex_example("cancer_psm")
  x <- pex_survival_fit(fs_bc_fit("weibull"), "rfs")
  m2 <- pex_add_survival_fit(m, x)
  n <- nrow(m$parameters)
  expect_equal(m2$parameters[seq_len(n), ], m$parameters)
  expect_equal(m2$parameters[n + 1:4, ], x$parameters, ignore_attr = TRUE)
  expect_equal(nrow(m2$correlations), nrow(m$correlations) + 6)
  expect_false(any(pex_validate(m2)$severity == "error"))
  y <- pex_survival_fit(fs_bc_fit("weibull", fixedpars = 1), "rfs")
  m3 <- pex_add_survival_fit(m2, y)
  expect_equal(m3$parameters$name, m2$parameters$name)
  expect_equal(m3$parameters[n + 1:4, ], y$parameters, ignore_attr = TRUE)
  expect_equal(nrow(m3$correlations), nrow(m$correlations) + 3)
  m$calculations <- rbind(m$calculations,
                          data.frame(name = "rfs_scale", description = "", expression = "1"))
  expect_error(pex_add_survival_fit(m, x), "'rfs_scale'")
  expect_error(pex_add_survival_fit(pex_example("cancer_psm"), list()), "pex_survival_fit")
})

test_that("pex_survival_fit refuses fits and names it cannot use", {
  fit <- fs_bc_fit("weibull")
  expect_error(pex_survival_fit(stats::lm(dist ~ speed, datasets::cars), "rfs"), "flexsurv")
  bad <- fit
  bad$dlist$name <- "genf"
  expect_error(pex_survival_fit(bad, "rfs"), "genf")
  bad <- fit
  bad$cov <- NA
  expect_error(pex_survival_fit(bad, "rfs"), "covariance")
  spline <- fs_bc_fit("spline", k = 1)
  bad <- spline
  bad$aux$spline <- "splines2ns"
  expect_error(pex_survival_fit(bad, "rfs"), "splines2ns")
  bad <- spline
  bad$aux$timescale <- "identity"
  expect_error(pex_survival_fit(bad, "rfs"), "identity")
  expect_error(pex_survival_fit(fit, "1rfs"), "not a valid name")
  expect_error(pex_survival_fit(fit, c("a", "b")), "'name'")
  expect_error(pex_survival_fit(fit, strrep("a", 55)), "longer than 60")
})
