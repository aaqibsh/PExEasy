fs_times <- c(0, 0.25, 0.5, 1, 2, 3, 5, 7.5, 10, 15)

# Row `row` of a curve's formulas at `time`, with each parameter at its value,
# evaluated as the engine evaluates formulas.
fit_curve <- function(x, row, time, what = "survival", cycle_length = 1) {
  env <- new.env(parent = .pex_sandbox())
  for (k in seq_len(nrow(x$parameters))) {
    assign(x$parameters$name[k], x$parameters$value[k], envir = env)
  }
  tb <- x$tables
  for (nm in unique(tb$name)) {
    assign(nm, .pex_table(tb$x[tb$name == nm], tb$y[tb$name == nm], nm), envir = env)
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

test_that("pex_survival_fit gives standardised curves, the mean of the people's curves", {
  d <- flexsurv::bc
  d$age <- 45 + 5 * ((seq_len(nrow(d)) * 37) %% 6)
  fit <- flexsurv::flexsurvreg(survival::Surv(recyrs, censrec) ~ group + age, data = d,
                               dist = "weibull")
  nd <- data.frame(strategy = c("A", "B"), group = c("Good", "Poor"))
  x <- pex_survival_fit(fit, "rfs", newdata = nd, standardize = d)
  expect_equal(x$formulas$strategy, c("A", "B"))
  expect_equal(x$curve$standardized, nrow(d))
  for (i in 1:2) {
    people <- d
    people$group <- nd$group[i]
    each <- fs_survival(fit, fs_times, people[c("group", "age")])
    expect_lt(rel_diff(fit_curve(x, i, fs_times), rowMeans(each)), 1e-12)
  }
  t <- c(1, 4)
  expect_equal(fit_curve(x, 2, t, "probability", 0.5),
               1 - fit_curve(x, 2, t + 0.5) / fit_curve(x, 2, t))
  expect_output(print(x), "mean of the curves of 686 people")

  by_group <- fs_bc_fit("weibull")
  all <- pex_survival_fit(by_group, "rfs", standardize = flexsurv::bc)
  expect_equal(nrow(all$formulas), 1L)
  n <- as.vector(table(flexsurv::bc$group))
  groups <- pex_survival_fit(by_group, "rfs")
  mix <- sapply(1:3, \(i) fit_curve(groups, i, fs_times)) %*% n / sum(n)
  expect_equal(fit_curve(all, 1, fs_times), drop(mix))
  same <- pex_survival_fit(by_group, "rfs", newdata = nd, standardize = flexsurv::bc)
  expect_equal(same$formulas, pex_survival_fit(by_group, "rfs", newdata = nd)$formulas)

  no_covariates <- flexsurv::flexsurvreg(survival::Surv(recyrs, censrec) ~ 1, data = d,
                                         dist = "weibull")
  expect_error(pex_survival_fit(no_covariates, "rfs", standardize = d), "no covariates")
  expect_error(pex_survival_fit(fit, "rfs", newdata = nd, standardize = d["group"]),
               "no column for the covariate 'age'")
  bad <- d
  bad$age[3] <- NA
  expect_error(pex_survival_fit(fit, "rfs", newdata = nd, standardize = bad),
               "row 3 of 'standardize'")
  wide <- d
  wide$age <- seq_len(nrow(d))
  expect_error(pex_survival_fit(fit, "rfs", newdata = nd, standardize = wide),
               "686 different combinations")
  wide$age <- 20 + seq_len(nrow(d)) %% 60
  expect_error(pex_survival_fit(fit, "rfs", newdata = nd, standardize = wide),
               "60 different combinations of the covariates for row 1")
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
                                  aic = fit$AIC, bic = -2 * fit$loglik + 4 * log(686),
                                  bic_events = -2 * fit$loglik + 4 * log(299)))
  expect_equal(x$statistics$bic, stats::BIC(fit))
  expect_equal(x$statistics$bic_events, -2 * fit$loglik + fit$npars * log(fit$events))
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
  m2$parameters$source[n + 1L] <- "Trial Z, fitted in 2026"
  expect_identical(pex_add_survival_fit(m2, y)$parameters$source[n + 1L],
                   "Trial Z, fitted in 2026")
  m$calculations <- rbind(m$calculations,
                          data.frame(name = "rfs_scale", description = "", expression = "1"))
  expect_error(pex_add_survival_fit(m, x), "'rfs_scale'")
  expect_error(pex_add_survival_fit(pex_example("cancer_psm"), list()), "pex_survival_fit")
})

test_that("pex_km_tail follows the Kaplan-Meier curve up to a time and the fitted curve after it", {
  set.seed(3)
  t <- rweibull(150, shape = 1.3, scale = 3)
  dat <- data.frame(years = pmin(t, 4), died = as.numeric(t <= 4))
  fits <- pex_fit_survival(dat, "years", "died", "os", distributions = c("weibull", "exponential"))
  x <- pex_km_tail(fits, 2, "weibull")
  km <- .pex_kaplan_meier(dat$years, dat$died)
  km <- km[km$time <= 2, ]
  expect_equal(x$tables, data.frame(name = "os_km", x = c(0, km$time), y = c(1, km$survival),
                                    by = NA_real_))
  w <- fits$weibull
  expect_identical(x$parameters, w$parameters)
  expect_equal(x$curve$km_at, 2)
  expect_match(x$curve$label, "^Kaplan-Meier curve up to 2 years, then ")
  times <- c(0, 0.5, 1.99, 2, 3, 7)
  step <- c(1, km$survival)[findInterval(times, c(0, km$time))]
  tail <- km$survival[nrow(km)] * fit_curve(w, 1L, times) / fit_curve(w, 1L, 2)
  expect_equal(fit_curve(x, 1L, times), ifelse(times < 2, step, tail))
  tt <- c(0, 1, 1.5, 1.75, 2, 2.5, 6)
  expect_equal(fit_curve(x, 1L, tt, "probability", 0.5),
               1 - fit_curve(x, 1L, tt + 0.5) / fit_curve(x, 1L, tt), tolerance = 1e-10)
  z <- pex_km_tail(w, 2, data = data.frame(time = dat$years, event = dat$died == 1))
  expect_equal(z$formulas, x$formulas)
  expect_equal(z$tables, x$tables)
  months <- pex_fit_survival(transform(dat, months = years * 12), "months", "died", "os",
                             distributions = "weibull", unit = "months")
  expect_equal(fit_curve(pex_km_tail(months, 24), 1L, times), fit_curve(x, 1L, times),
               tolerance = 1e-4)
  dat$arm <- rep(c("A", "B b"), length.out = 150)
  g <- pex_km_tail(pex_fit_survival(dat, "years", "died", "os", group = "arm",
                                    distributions = "weibull"), 2)
  expect_equal(unique(g$tables$name), c("os_km_A", "os_km_B_b"))
  expect_match(g$formulas$survival[2], "lookup(os_km_B_b, time)", fixed = TRUE)
  expect_error(pex_km_tail(fits, 5, "weibull"),
               "'at' (5) is beyond the follow-up, which ends at 4", fixed = TRUE)
  expect_error(pex_km_tail(fits, 2), "'distribution' must name the curve to follow", fixed = TRUE)
  expect_error(pex_km_tail(fits, 0, "weibull"), "'at' must be a time above 0", fixed = TRUE)
})

test_that("pex_km_tail fits the tail again to the data after the time, in the time since it", {
  set.seed(5)
  t <- rweibull(300, shape = 1.4, scale = 4)
  dat <- data.frame(years = pmin(t, runif(300, 3, 6)), arm = rep(c("A", "B"), 150))
  dat$died <- as.numeric(dat$years == t)
  fits <- pex_fit_survival(dat, "years", "died", "os", group = "arm",
                           distributions = c("exponential", "weibull"))
  x <- pex_km_tail(fits, 2, "weibull", fit = "after")
  later <- transform(dat[dat$years > 2, ], years = years - 2)
  refit <- pex_fit_survival(later, "years", "died", "os_tail", group = "arm",
                            distributions = "weibull")$weibull
  expect_identical(x$parameters, refit$parameters)
  expect_equal(x$curve$km_fit, "after")
  expect_match(x$curve$label, "fitted to the data after it$")
  times <- c(0.5, 1.99, 2, 2.5, 4, 7)
  km <- .pex_kaplan_meier(dat$years[dat$arm == "B"], dat$died[dat$arm == "B"])
  step <- c(1, km$survival)[findInterval(times, c(0, km$time))]
  at_2 <- km$survival[max(which(km$time <= 2))]
  expect_equal(fit_curve(x, 2L, times),
               ifelse(times < 2, step, at_2 * fit_curve(refit, 2L, pmax(times - 2, 0))))
  tt <- c(0, 1.5, 1.75, 2, 3)
  expect_equal(fit_curve(x, 1L, tt, "probability", 0.5),
               1 - fit_curve(x, 1L, tt + 0.5) / fit_curve(x, 1L, tt), tolerance = 1e-10)
  e <- pex_km_tail(fits, 2, "exponential", fit = "after")
  rate <- tapply(later$died, later$arm, sum) / tapply(later$years, later$arm, sum)
  expect_equal(e$parameters$value[1], rate[["A"]], tolerance = 1e-6)
  expect_error(pex_km_tail(fits$weibull, 2, data = transform(dat, time = years, event = died),
                           fit = "after"), "needs curves from pex_fit_survival()", fixed = TRUE)
  expect_error(pex_km_tail(fits, 2, "weibull", fit = "later"), "'fit' must be", fixed = TRUE)
  dat$died[dat$arm == "A" & dat$years > 2.5] <- 0
  expect_error(pex_km_tail(pex_fit_survival(dat, "years", "died", "os", group = "arm",
                                            distributions = "weibull"), 2.6, fit = "after"),
               "of the group 'A' have no events after 'at' (2.6)", fixed = TRUE)
})

test_that("pex_km_tail and the survival report take the fit's weights and entry times (D417)", {
  skip_if_not_installed("survival")
  set.seed(3)
  x <- rbinom(400, 1, 0.5)
  t <- rweibull(400, 1.2, ifelse(x == 1, 2, 8))
  d <- data.frame(years = pmin(t, 5), died = as.integer(t <= 5), w = ifelse(x == 1, 4, 0.25),
                  start = ifelse(x == 1, 0, pmin(0.5, t / 2)))
  f <- pex_fit_survival(d, "years", "died", "os", distributions = "weibull", weights = "w",
                        entry = "start")
  km <- summary(survival::survfit(survival::Surv(start, years, died) ~ 1, data = d, weights = w),
                times = c(1, 2, 3))$surv
  expect_equal(tail(pex_km_tail(f, 3, "weibull")$tables$y, 1), km[3])
  later <- transform(d[d$years > 3, ], years = years - 3, start = pmax(start - 3, 0))
  refit <- pex_fit_survival(later, "years", "died", "os_tail", distributions = "weibull",
                            weights = "w", entry = "start")$weibull
  expect_identical(pex_km_tail(f, 3, "weibull", fit = "after")$parameters, refit$parameters)
  report <- attr(pex_survival_report(f, times = 1:2), "table")
  expect_equal(unlist(report[1L, c("survival_1", "survival_2")], use.names = FALSE), km[1:2])
})

test_that("pex_add_survival_fit adds the Kaplan-Meier tables of pex_km_tail()", {
  set.seed(4)
  t <- rweibull(200, shape = 1.2, scale = 8)
  dat <- data.frame(years = pmin(t, 3), died = t <= 3)
  x <- pex_km_tail(pex_fit_survival(dat, "years", "died", "os", distributions = "weibull"), 2.5)
  m <- pex_add_survival_fit(pex_example("cancer_psm"), x)
  expect_equal(m$tables, x$tables)
  expect_identical(pex_add_survival_fit(m, x)$tables, m$tables)
  m$curves$expression[2] <- x$formulas$survival
  months <- (0:240) / 12
  expect_equal(unname(rowSums(pex_run(m)$trace[["Standard care"]][, 1:2])),
               fit_curve(x, 1L, months), tolerance = 1e-10)
  clash <- pex_example("cancer_psm")
  clash$parameters$name[13] <- "os_km"
  expect_error(pex_add_survival_fit(clash, x), "'os_km' is already the name of a parameter",
               fixed = TRUE)
})

test_that("pex_survival_fit refuses fits and names it cannot use", {
  fit <- fs_bc_fit("weibull")
  expect_error(pex_survival_fit(stats::lm(dist ~ speed, datasets::cars), "rfs"), "flexsurv")
  bad <- fit
  bad$dlist$name <- "gengamma.orig"
  expect_error(pex_survival_fit(bad, "rfs"), "gengamma.orig")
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

# A cure model fitted as flexsurvcure fits one, with flexsurv alone: a
# flexsurvreg() fit of a distribution named <name>_mix whose first parameter,
# theta, is the cure fraction on the scale of `link`, given the elements
# `link` and `mixture` and the class that flexsurvcure adds. Its survival is
# theta + (1 - theta) S(t) (mixture) or theta^(1 - S(t)) (non-mixture), S
# being the Weibull's or the lognormal's.
cure_fit <- function(formula, dist = "weibull", link = "logistic", mixture = TRUE, ...) {
  base <- switch(dist,
    weibull = list(name = "weibull.quiet", pars = c("shape", "scale"), p = stats::pweibull,
                   d = stats::dweibull, transforms = c(log, log), inv = c(exp, exp),
                   inits = c(1, 2)),
    lnorm = list(name = "lnorm", pars = c("meanlog", "sdlog"), p = stats::plnorm,
                 d = stats::dlnorm, transforms = c(identity, log), inv = c(identity, exp),
                 inits = c(1, 1)))
  links <- list(logistic = c(stats::qlogis, stats::plogis),
                loglog = c(function(p) log(-log(p)), function(x) exp(-exp(x))),
                probit = c(stats::qnorm, stats::pnorm), identity = c(identity, identity))
  s_u <- function(q, args) do.call(base$p, c(list(q), args, lower.tail = FALSE))
  p_cure <- function(q, theta, ..., lower.tail = TRUE, log.p = FALSE) {
    s <- if (mixture) theta + (1 - theta) * s_u(q, list(...)) else theta^(1 - s_u(q, list(...)))
    p <- if (lower.tail) 1 - s else s
    if (log.p) log(p) else p
  }
  d_cure <- function(x, theta, ..., log = FALSE) {
    f <- do.call(base$d, c(list(x), list(...)))
    d <- if (mixture) (1 - theta) * f else -base::log(theta) * f * theta^(1 - s_u(x, list(...)))
    if (log) base::log(d) else d
  }
  dist_list <- list(name = paste0(base$name, "_mix"), pars = c("theta", base$pars),
                    location = "theta", transforms = c(links[[link]][[1]], base$transforms),
                    inv.transforms = c(links[[link]][[2]], base$inv),
                    inits = function(t) c(0.5, base$inits))
  # flexsurv's messages, and the warnings of its optimiser's trial steps.
  fit <- suppressWarnings(suppressMessages(flexsurv::flexsurvreg(
    formula, data = flexsurv::bc, dist = dist_list, dfns = list(d = d_cure, p = p_cure), ...)))
  fit$link <- link
  fit$mixture <- mixture
  class(fit) <- c("flexsurvcure", class(fit))
  fit
}

test_that("pex_survival_fit reproduces a cure model's survival, probabilities and cure fraction", {
  rfs <- survival::Surv(recyrs, censrec) ~ group
  fits <- list("mixture, logistic" = cure_fit(rfs),
               "non-mixture, loglog" = cure_fit(rfs, mixture = FALSE, link = "loglog"),
               "mixture, probit, lognormal" = cure_fit(rfs, dist = "lnorm", link = "probit",
                                                       anc = list(sdlog = ~ group)),
               "mixture, identity" = cure_fit(survival::Surv(recyrs, censrec) ~ 1,
                                              link = "identity"))
  for (d in names(fits)) {
    fit <- fits[[d]]
    # The probit lognormal fit heads towards a cure fraction of 0 in the Poor
    # group, which pex_survival_fit() rightly warns of (D111).
    x <- suppressWarnings(pex_survival_fit(fit, "rfs"))
    nd <- if (d == "mixture, identity") NULL else data.frame(group = c("Good", "Medium", "Poor"))
    expect_equal(nrow(x$formulas), if (is.null(nd)) 1 else 3, info = d)
    s <- fs_survival(fit, fs_times, nd)
    s_next <- fs_survival(fit, fs_times + 0.25, nd)
    cure <- summary(fit, newdata = nd, type = "link", ci = FALSE, tidy = TRUE)$est
    for (i in seq_len(nrow(x$formulas))) {
      expect_lt(rel_diff(fit_curve(x, i, fs_times), s[, i]), 1e-12, label = paste("survival", d, i))
      expect_lt(rel_diff(fit_curve(x, i, fs_times, "probability", 0.25), 1 - s_next[, i] / s[, i]),
                1e-9, label = paste("probability", d, i))
      expect_lt(rel_diff(fit_curve(x, i, 0, "cure_fraction"), cure[i]), 1e-12,
                label = paste("cure fraction", d, i))
    }
  }
})

test_that("pex_survival_fit keeps a cure fraction normal on its link's scale, named after it", {
  fit <- cure_fit(survival::Surv(recyrs, censrec) ~ group, link = "probit",
                  anc = list(shape = ~ group))
  x <- pex_survival_fit(fit, "rfs")
  p <- x$parameters
  expect_equal(p$name, c("rfs_probit_theta", "rfs_shape", "rfs_scale", "rfs_groupMedium",
                         "rfs_groupPoor", "rfs_shape_groupMedium", "rfs_shape_groupPoor"))
  expect_equal(p$dist, c("normal", "lognormal", "lognormal", rep("normal", 4)))
  est <- fit$res.t[, "est"]
  expect_equal(p$value, c(est[1], exp(est[2:3]), est[4:7]), ignore_attr = TRUE)
  expect_equal(p$se, sqrt(diag(fit$cov)), ignore_attr = TRUE)
  expect_equal(p$description[c(1, 2, 4, 6)],
               paste("rfs (mixture cure, Weibull):",
                     c("theta, the cure fraction, on the probit scale", "shape",
                       "coefficient of groupMedium on probit(theta)",
                       "coefficient of groupMedium on log(shape)")))
  expect_equal(nrow(x$correlations), 21)
  expect_equal(x$formulas$cure_fraction,
               c("pnorm(rfs_probit_theta)", "pnorm(rfs_probit_theta + rfs_groupMedium)",
                 "pnorm(rfs_probit_theta + rfs_groupPoor)"))
  expect_equal(x$formulas$survival[3],
               paste("pnorm(rfs_probit_theta + rfs_groupPoor) +",
                     "(1 - pnorm(rfs_probit_theta + rfs_groupPoor)) *",
                     "surv_weibull(time, rfs_shape * exp(rfs_shape_groupPoor), rfs_scale)"))
  expect_equal(x$curve[c("label", "cure", "link")],
               list(label = "mixture cure, Weibull", cure = "mixture", link = "probit"))
  expect_output(print(x), "mixture cure, Weibull")
  expect_output(print(x), "cure fraction: pnorm(rfs_probit_theta + rfs_groupPoor) = ", fixed = TRUE)

  fit <- cure_fit(survival::Surv(recyrs, censrec) ~ group)
  x <- pex_survival_fit(fit, "rfs")
  expect_equal(x$parameters$name[1], "rfs_logit_theta")
  expect_equal(x$formulas$probability[1],
               paste("1 - (plogis(rfs_logit_theta) + (1 - plogis(rfs_logit_theta)) *",
                     "surv_weibull(time + cycle_length, rfs_shape, rfs_scale)) /",
                     "(plogis(rfs_logit_theta) + (1 - plogis(rfs_logit_theta)) *",
                     "surv_weibull(time, rfs_shape, rfs_scale))"))
  expect_output(print(x), paste0("cure fraction: plogis(rfs_logit_theta) = ",
                                 signif(stats::plogis(fit$res.t[1, "est"]), 4)), fixed = TRUE)
  # The identity link, with a covariate's effect in parentheses.
  fit$link <- "identity"
  fit$dlist$transforms[[1]] <- identity
  fit$dlist$inv.transforms[[1]] <- identity
  x <- suppressWarnings(pex_survival_fit(fit, "rfs"))
  expect_equal(x$parameters$name[1], "rfs_theta")
  expect_equal(x$parameters$description[c(1, 4)],
               paste("rfs (mixture cure, Weibull):",
                     c("theta, the cure fraction", "coefficient of groupMedium on theta")))
  expect_equal(x$formulas$survival[2],
               paste("(rfs_theta + rfs_groupMedium) + (1 - (rfs_theta + rfs_groupMedium)) *",
                     "surv_weibull(time, rfs_shape, rfs_scale)"))
  expect_equal(x$formulas$cure_fraction[1:2], c("rfs_theta", "(rfs_theta + rfs_groupMedium)"))
})

test_that("pex_survival_fit writes a non-mixture cure model on the model's clock", {
  fit <- cure_fit(survival::Surv(rectime, censrec) ~ 1, mixture = FALSE, link = "loglog",
                  inits = c(0.5, 1, 1500))
  x <- pex_survival_fit(fit, "pfs", unit = "days", clock = "time_in_state")
  cure <- "exp(-exp(pfs_loglog_theta))"
  expect_equal(x$formulas, data.frame(
    survival = paste0(cure, "^(1 - surv_weibull(time_in_state * 365.25, pfs_shape, pfs_scale))"),
    probability = paste0("1 - ", cure, "^(surv_weibull(time_in_state * 365.25, pfs_shape, ",
                         "pfs_scale) - surv_weibull((time_in_state + cycle_length) * 365.25, ",
                         "pfs_shape, pfs_scale))"),
    cure_fraction = cure))
  expect_equal(x$parameters$description[1],
               "pfs (non-mixture cure, Weibull): theta, the cure fraction, on the log(-log) scale")
  expect_equal(x$curve[c("label", "cure", "link")],
               list(label = "non-mixture cure, Weibull", cure = "non_mixture", link = "loglog"))
  s <- fs_survival(fit, fs_times * 365.25, newdata = NULL)
  s_next <- fs_survival(fit, (fs_times + 0.5) * 365.25, newdata = NULL)
  expect_lt(rel_diff(fit_curve(x, 1, fs_times), s[, 1]), 1e-12)
  expect_lt(rel_diff(fit_curve(x, 1, fs_times, "probability", 0.5), 1 - s_next[, 1] / s[, 1]), 1e-9)
})

test_that("the PSA draws a cure model's parameters from the fit's multivariate normal", {
  fit <- cure_fit(survival::Surv(recyrs, censrec) ~ group, link = "loglog")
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

test_that("a cure curve runs in a partitioned survival model and in a Markov model", {
  fit <- cure_fit(survival::Surv(recyrs, censrec) ~ group)
  x <- pex_survival_fit(fit, "rfs")
  psm <- pex_add_survival_fit(pex_model(
    name = "Cure", type = "psm", settings = pex_settings(n_cycles = 40),
    states = data.frame(name = c("Alive", "Dead"), dead = c(FALSE, TRUE)),
    strategies = x$formulas$group,
    curves = data.frame(strategy = x$formulas$group, state = "Alive",
                        expression = x$formulas$survival),
    state_values = data.frame(state = "Alive", value = "utility", expression = "1")), x)
  expect_false(any(pex_validate(psm)$severity == "error"))
  res <- pex_run(psm)
  for (i in 1:3) {
    expect_equal(unname(res$trace[[x$formulas$group[i]]][, "Alive"]), fit_curve(x, i, 0:40),
                 tolerance = 1e-12)
  }
  markov <- pex_add_survival_fit(pex_test_two_state(p = x$formulas$probability[3], n_cycles = 40,
                                                    cycle_length = 0.5), x)
  expect_false(any(pex_validate(markov)$severity == "error"))
  expect_equal(unname(pex_run(markov)$trace$Base[, "Alive"]), fit_curve(x, 3, (0:40) * 0.5),
               tolerance = 1e-12)
})

test_that("pex_survival_fit refuses cure models it cannot read", {
  fit <- cure_fit(survival::Surv(recyrs, censrec) ~ group)
  bad <- fit
  bad$link <- "cloglog"
  expect_error(pex_survival_fit(bad, "rfs"), "link of this cure model")
  bad <- fit
  bad$mixture <- NA
  expect_error(pex_survival_fit(bad, "rfs"), "whether this cure model is a mixture model")
  bad <- fit
  bad$dlist$name <- "gengamma.orig_mix"
  expect_error(pex_survival_fit(bad, "rfs"), "flexsurvcure's distribution 'gengamma.orig_mix'")
  bad <- fit
  bad$dlist$transforms[[1]] <- log
  expect_error(pex_survival_fit(bad, "rfs"), "other than that of its link 'logistic'")
  bad <- fit
  bad$dlist$inv.transforms[[1]] <- stats::pnorm
  expect_error(pex_survival_fit(bad, "rfs"), "other than that of its link 'logistic'")
  bad <- fit
  bad$dlist$pars <- c("cure", "shape", "scale")
  expect_error(pex_survival_fit(bad, "rfs"), "not those of PExEasy's mixture cure, Weibull curve")
  expect_error(pex_survival_fit(fit, "rfs", newdata = data.frame(group = "Good",
                                                                  cure_fraction = 1)),
               "'cure_fraction'")
  expect_error(pex_survival_fit(fit, strrep("a", 50)), "longer than 60")
})

test_that("pex_survival_fit warns that a fit with background hazards gives relative survival", {
  d <- flexsurv::bc
  d$expected <- 0.01
  fit <- flexsurv::flexsurvreg(survival::Surv(recyrs, censrec) ~ group, data = d,
                               dist = "weibull", bhazard = expected)
  expect_warning(x <- pex_survival_fit(fit, "rfs"),
                 "background hazards \\(bhazard\\), so its curve is a relative survival curve")
  expect_true(x$curve$relative)
  expect_output(print(x), "Relative survival: combine the curve with the population's survival.",
                fixed = TRUE)
  expect_null(pex_survival_fit(fs_bc_fit("weibull"), "rfs")$curve$relative)
  d$expected <- 0
  fit <- flexsurv::flexsurvreg(survival::Surv(recyrs, censrec) ~ group, data = d,
                               dist = "weibull", bhazard = expected)
  expect_no_warning(x <- pex_survival_fit(fit, "rfs"))
  expect_null(x$curve$relative)
})

test_that("pex_survival_fit gives a cure model's cure fractions with their 95% intervals", {
  fit <- cure_fit(survival::Surv(recyrs, censrec) ~ group, mixture = FALSE, link = "loglog")
  x <- pex_survival_fit(fit, "rfs")
  cf <- x$cure_fraction
  expect_named(cf, c("group", "estimate", "lower", "upper"))
  expect_equal(cf$group, c("Good", "Medium", "Poor"))
  design <- cbind(1, 0, 0, diag(3)[, -1])
  lp <- drop(design %*% fit$res.t[, "est"])
  sd <- sqrt(rowSums((design %*% fit$cov) * design))
  z <- stats::qnorm(0.975)
  # The log(-log) link decreases, so the lower bound comes from lp + z sd.
  expect_equal(cf$estimate, exp(-exp(lp)))
  expect_equal(cf$lower, exp(-exp(lp + z * sd)))
  expect_equal(cf$upper, exp(-exp(lp - z * sd)))
  expect_true(all(cf$lower < cf$estimate & cf$estimate < cf$upper))
  expect_output(print(x), paste0(" (95% interval ", signif(cf$lower[1], 4), " to ",
                                 signif(cf$upper[1], 4), ")"), fixed = TRUE)
})

test_that("pex_survival_fit standardises a cure model's curve and cure fraction", {
  fit <- cure_fit(survival::Surv(recyrs, censrec) ~ group)
  n <- as.vector(table(flexsurv::bc$group))
  cure <- pex_survival_fit(fit, "rfs", standardize = flexsurv::bc)
  plain <- pex_survival_fit(fit, "rfs")
  expect_equal(cure$cure_fraction$estimate, sum(n * plain$cure_fraction$estimate) / sum(n))
  expect_true(is.na(cure$cure_fraction$lower))
  expect_equal(fit_curve(cure, 1, 1e3), cure$cure_fraction$estimate, tolerance = 1e-6)
  expect_output(print(cure), "cure fraction")
})

test_that("pex_survival_fit warns of a cure model whose cure fraction is below 0.0001", {
  one <- cure_fit(survival::Surv(recyrs, censrec) ~ 1, inits = c(1e-6, 1, 2), fixedpars = 1)
  expect_warning(x <- pex_survival_fit(one, "rfs"),
                 paste("pex_survival_fit(): the cure fraction is below 0.0001: the fit has",
                       "stopped on its way towards a cure fraction of 0, so its estimate and",
                       "standard error are not reliable."), fixed = TRUE)
  expect_equal(x$cure_fraction$estimate, 1e-6)
  rfs <- survival::Surv(recyrs, censrec) ~ group
  expect_warning(pex_survival_fit(cure_fit(rfs, inits = c(0.5, 1, 2, 0, -20), fixedpars = 5),
                                  "rfs"),
                 "the cure fraction is below 0.0001 in row 3 of the formulas: ", fixed = TRUE)
  expect_warning(pex_survival_fit(cure_fit(rfs, inits = c(0.5, 1, 2, -20, -20),
                                           fixedpars = 4:5), "rfs"),
                 "the cure fraction is below 0.0001 in rows 2 and 3 of the formulas: ",
                 fixed = TRUE)
  identity <- cure_fit(survival::Surv(recyrs, censrec) ~ 1, link = "identity",
                       inits = c(1e-6, 1, 2), fixedpars = 1)
  expect_no_warning(pex_survival_fit(identity, "rfs"))
})

test_that("pex_survival_fit warns of a cure fraction stopped at 0 with the identity link", {
  fit <- cure_fit(survival::Surv(recyrs, censrec) ~ 1, link = "identity", method = "L-BFGS-B",
                  lower = c(-1, -Inf, -Inf), upper = c(0, Inf, Inf))
  expect_warning(x <- pex_survival_fit(fit, "rfs"),
                 paste("pex_survival_fit(): the cure fraction is 0, the bound of its range with",
                       "the identity link, where the fit has stopped: its standard error is not",
                       "reliable, and its normal distribution would give values outside 0 to 1,",
                       "whose curves are not survival curves, in 50% of PSA samples."),
                 fixed = TRUE)
  expect_identical(x$parameters$value[1], 0)
  expect_equal(x$parameters$se[1], fit$res["theta", "se"])
  expect_equal(x$parameters$dist, c("normal", "lognormal", "lognormal"))
  expect_equal(x$formulas$survival,
               "rfs_theta + (1 - rfs_theta) * surv_weibull(time, rfs_shape, rfs_scale)")
  fixed <- cure_fit(survival::Surv(recyrs, censrec) ~ 1, link = "identity",
                    inits = c(0, 1, 2), fixedpars = 1)
  expect_no_warning(pex_survival_fit(fixed, "rfs"))
})

test_that("pex_survival_fit warns of cure fractions outside 0 to 1 with the identity link", {
  identity_link <- function(fit) {
    fit$link <- "identity"
    fit$dlist$transforms[[1]] <- identity
    fit$dlist$inv.transforms[[1]] <- identity
    fit
  }
  one <- identity_link(cure_fit(survival::Surv(recyrs, censrec) ~ 1))
  below <- signif(one$res.t["theta", "est"], 3)
  expect_lt(below, 0)
  expect_warning(pex_survival_fit(one, "rfs"),
                 paste0("pex_survival_fit(): the cure fraction is below 0 (", below, "), so its ",
                        "curve is not a survival curve; the logistic link keeps cure fractions ",
                        "between 0 and 1."), fixed = TRUE)
  groups <- identity_link(cure_fit(survival::Surv(recyrs, censrec) ~ group))
  got <- character()
  withCallingHandlers(x <- pex_survival_fit(groups, "rfs"), warning = function(w) {
    got <<- c(got, conditionMessage(w))
    invokeRestart("muffleWarning")
  })
  cf <- x$cure_fraction
  expect_true(cf$estimate[1] > 0 && cf$estimate[1] < 1 && all(cf$estimate[2:3] < 0))
  sd <- (cf$upper[1] - cf$estimate[1]) / stats::qnorm(0.975)
  share <- stats::pnorm(0, cf$estimate[1], sd) +
    stats::pnorm(1, cf$estimate[1], sd, lower.tail = FALSE)
  expect_equal(got, c(
    paste0("pex_survival_fit(): the cure fraction is below 0 in rows 2 and 3 of the formulas (",
           signif(cf$estimate[2], 3), " and ", signif(cf$estimate[3], 3), "), so their curves ",
           "are not survival curves; the logistic link keeps cure fractions between 0 and 1."),
    paste0("pex_survival_fit(): with the identity link, the normal distribution of the cure ",
           "fraction in row 1 of the formulas would give values outside 0 to 1, whose curves ",
           "are not survival curves, in ", signif(100 * share, 2), "% of PSA samples; the ",
           "logistic link keeps cure fractions between 0 and 1.")))
})

test_that("cure fractions drawn outside 0 to 1 with the identity link give a warning", {
  fit <- cure_fit(survival::Surv(recyrs, censrec) ~ group, link = "identity")
  cf <- suppressWarnings(pex_survival_fit(fit, "rfs"))$cure_fraction
  sd <- (cf$upper - cf$estimate) / stats::qnorm(0.975)
  share <- stats::pnorm(0, cf$estimate, sd) + stats::pnorm(1, cf$estimate, sd, lower.tail = FALSE)
  expect_equal(which(share > 0.001), 3L)
  expect_warning(pex_survival_fit(fit, "rfs"),
                 paste0("pex_survival_fit(): with the identity link, the normal distribution of ",
                        "the cure fraction in row 3 of the formulas would give values outside 0 ",
                        "to 1, whose curves are not survival curves, in ",
                        signif(100 * share[3], 2), "% of PSA samples; the logistic link keeps ",
                        "cure fractions between 0 and 1."), fixed = TRUE)
  expect_warning(pex_survival_curve("os", "exponential", theta = 0.05, rate = 0.5,
                                    cure = "mixture", link = "identity",
                                    cov = diag(c(0.03^2, 0.01))),
                 paste("pex_survival_curve(): with the identity link, the normal distribution",
                       "of the cure fraction would give values outside 0 to 1, whose curves are",
                       "not survival curves, in 4.8% of PSA samples; the logistic link keeps cure",
                       "fractions between 0 and 1."), fixed = TRUE)
  expect_no_warning(pex_survival_curve("os", "exponential", theta = 0.3, rate = 0.5,
                                       cure = "mixture", link = "identity",
                                       cov = diag(c(0.05^2, 0.01))))
  expect_no_warning(pex_survival_curve("os", "exponential", theta = 0, rate = 0.5,
                                       cure = "mixture", link = "identity"))
})

test_that("the warnings of identity-link cure fractions name the side, the bound and the rows", {
  warns <- \(theta, sd, msg) {
    expect_warning(.pex_warn_identity_cure(theta, sd, "pex_survival_fit"),
                   paste0("pex_survival_fit(): ", msg), fixed = TRUE)
  }
  logistic <- "; the logistic link keeps cure fractions between 0 and 1."
  warns(1.2, 0.1, paste0("the cure fraction is above 1 (1.2), so its curve is not a survival ",
                         "curve", logistic))
  warns(c(-0.1, 1.2), c(0.1, 0.1),
        paste0("the cure fraction is outside 0 to 1 in rows 1 and 2 of the formulas (-0.1 and ",
               "1.2), so their curves are not survival curves", logistic))
  warns(1, 0.1, paste("the cure fraction is 1, the bound of its range with the identity link,",
                      "where the fit has stopped: its standard error is not reliable, and its",
                      "normal distribution would give values outside 0 to 1, whose curves are",
                      "not survival curves, in 50% of PSA samples."))
  warns(c(0, 1), c(0.1, 0.2),
        paste("the cure fraction is 0 or 1 in rows 1 and 2 of the formulas, the bound of its",
              "range with the identity link, where the fit has stopped: their standard errors",
              "are not reliable, and their normal distributions would give values outside 0",
              "to 1, whose curves are not survival curves, in up to 50% of PSA samples."))
  warns(c(0.05, 0.3), c(0.03, 0.1),
        paste0("with the identity link, the normal distributions of the cure fractions in rows ",
               "1 and 2 of the formulas would give values outside 0 to 1, whose curves are not ",
               "survival curves, in up to 4.8% of PSA samples", logistic))
})

test_that("pex_survival_fit refuses a covariate named cure_fraction in any fit", {
  d <- transform(flexsurv::bc, cure_fraction = group)
  fit <- flexsurv::flexsurvreg(survival::Surv(recyrs, censrec) ~ cure_fraction, data = d,
                               dist = "weibull")
  expect_error(pex_survival_fit(fit, "rfs"),
               "the fit's covariate 'cure_fraction' has the name of a column that holds",
               fixed = TRUE)
  fit <- flexsurv::flexsurvreg(survival::Surv(recyrs, censrec) ~ group, data = flexsurv::bc,
                               dist = "weibull")
  expect_error(pex_survival_fit(fit, "rfs", newdata = data.frame(group = "Good",
                                                                  cure_fraction = 1)),
               "'newdata' cannot have a column named 'cure_fraction'", fixed = TRUE)
})

test_that("pex_survival_fit labels a spline curve with its knots, as pex_fit_survival does", {
  cases <- list(list("hazard", 1, "spline"), list("odds", 2, "spline_odds"),
                list("normal", 1, "spline_normal"))
  for (case in cases) {
    n <- case[[2]]
    fit <- fs_bc_fit("spline", k = n, scale = case[[1]])
    x <- pex_survival_fit(fit, "rfs")
    label <- paste0("spline, ", case[[1]], " scale, ", n, " internal knot", if (n > 1) "s")
    expect_equal(x$curve$label, label)
    expect_equal(x$curve$knots, unname(fit$knots))
    expect_equal(x$parameters$description[1], paste0("rfs (", label, "): gamma0"))
    fitted <- pex_fit_survival(flexsurv::bc, "recyrs", "censrec", "rfs", group = "group",
                               distributions = paste0(case[[3]], "_", n))[[1]]
    expect_identical(fitted$formulas, x$formulas)
    expect_identical(fitted$parameters[c("name", "description", "dist")],
                     x$parameters[c("name", "description", "dist")])
  }
})

test_that("pex_survival_fit warns of a spline curve whose survival rises", {
  fit <- fs_bc_fit("spline", k = 1)
  expect_no_warning(pex_survival_fit(fit, "rfs"))
  fit$res.t["gamma2", "est"] <- 1
  expect_warning(pex_survival_fit(fit, "rfs"),
                 paste("pex_survival_fit(): the curve's survival rises between 0.197 and 1.77",
                       "years in row 1 of the formulas, where its spline falls, so it is not a",
                       "survival curve."), fixed = TRUE)
  one <- flexsurv::flexsurvspline(survival::Surv(rectime, censrec) ~ 1, data = flexsurv::bc,
                                  k = 1)
  one$res.t["gamma2", "est"] <- 1
  expect_warning(pex_survival_fit(one, "rfs", unit = "days"),
                 "pex_survival_fit(): the curve's survival rises between 72 and 646 days, where",
                 fixed = TRUE)
})

test_that("pex_survival_curve makes a curve from its parameters, fixed without a covariance", {
  x <- pex_survival_curve("os", "weibull", scale = 18, shape = 1.2, unit = "months")
  expect_s3_class(x, "pex_survival_fit")
  p <- x$parameters
  expect_equal(names(p), names(.pex_cols$parameters))
  expect_equal(p$name, c("os_shape", "os_scale"))
  expect_equal(p$value, c(1.2, 18))
  expect_equal(p$dist, c("fixed", "fixed"))
  expect_true(all(is.na(p$se)))
  expect_equal(nrow(x$correlations), 0)
  expect_equal(x$formulas$survival, "surv_weibull(time * 12, os_shape, os_scale)")
  expect_equal(x$formulas$probability,
               "tp_weibull(time * 12, cycle_length * 12, os_shape, os_scale)")
  expect_null(x$statistics)
  expect_equal(fit_curve(x, 1, c(0, 1, 2.5)), exp(-(c(0, 12, 30) / 18)^1.2))
  expect_output(print(x),
                "Survival curve 'os': Weibull, parameters in months; formulas on the clock 'time'",
                fixed = TRUE)
  expect_identical(pex_survival_curve("os", "weibullPH", shape = 1.2, scale = 0.03)$formulas,
                   pex_survival_curve("os", "weibull_ph", shape = 1.2, scale = 0.03)$formulas)
  y <- pex_survival_curve("pfs", "gengamma", Q = -0.5, mu = 1, sigma = 0.8, clock = "time_in_state")
  expect_equal(y$parameters$name, c("pfs_mu", "pfs_sigma", "pfs_Q"))
  expect_equal(y$formulas$probability,
               "tp_gengamma(time_in_state, cycle_length, pfs_mu, pfs_sigma, pfs_Q)")
})

test_that("pex_survival_curve with a fit's estimates and covariance gives the fit's curve", {
  set.seed(1)
  t <- stats::rweibull(300, 1.3, 4)
  d <- data.frame(years = pmin(t, 5), event = as.integer(t <= 5))
  fits <- pex_fit_survival(d, "years", "event", "os", distributions = c("weibull", "gompertz"))
  for (dist in c("weibull", "gompertz")) {
    fit <- fits[[dist]]
    p <- fit$parameters
    pars <- sub("^os_", "", p$name)
    v <- matrix(fit$correlations$correlation, 2, 2, dimnames = list(pars, pars))
    diag(v) <- 1
    v <- v * outer(p$se, p$se)
    args <- c(list("os", dist), as.list(stats::setNames(p$value, pars)))
    x <- do.call(pex_survival_curve, c(args, list(cov = v[2:1, 2:1])))
    expect_equal(x$parameters, fit$parameters)
    expect_equal(x$correlations, fit$correlations)
    expect_equal(x$formulas, fit$formulas)
    expect_equal(do.call(pex_survival_curve, c(args, list(cov = unname(v))))$parameters,
                 fit$parameters)
  }
})

test_that("pex_survival_curve draws parameters independently from standard errors", {
  expect_warning(
    x <- pex_survival_curve("os", "weibull", shape = 1.2, scale = 18,
                            se = c(scale = 0.05, shape = 0.08)),
    "drawn independently")
  expect_equal(x$parameters$dist, c("lognormal", "lognormal"))
  expect_equal(x$parameters$se, c(0.08, 0.05))
  expect_equal(nrow(x$correlations), 0L)
  expect_error(pex_survival_curve("os", "weibull", shape = 1.2, scale = 18, se = c(0.1, 0.1),
                                  cov = diag(0.01, 2)), "not both")
  expect_error(pex_survival_curve("os", "weibull", shape = 1.2, scale = 18, se = 0.1),
               "2 standard errors above 0")
})

test_that("pex_survival_curve converts survreg's and Stata's estimates to flexsurv's", {
  skip_if_not_installed("survival")
  fit <- survival::survreg(survival::Surv(time, status) ~ 1, data = survival::lung,
                           dist = "weibull")
  v <- vcov(fit)
  x <- pex_survival_curve("os", "weibull", intercept = coef(fit)[[1]],
                          log_scale = log(fit$scale), cov = v, unit = "days",
                          software = "survreg")
  expect_equal(x$parameters$value, c(1 / fit$scale, exp(coef(fit)[[1]])))
  expect_equal(x$parameters$se, sqrt(c(v[2, 2], v[1, 1])))
  expect_equal(x$correlations$correlation, -stats::cov2cor(v)[1, 2])
  t <- c(100, 400)
  expect_equal(.pex_fit_survival_values(x, 1L, t / 365.25),
               stats::pweibull(t, 1 / fit$scale, exp(coef(fit)[[1]]), lower.tail = FALSE))
  expect_match(paste(utils::capture.output(print(x)), collapse = " "),
               "converted from survival's survreg()", fixed = TRUE)

  expect_warning(
    y <- pex_survival_curve("os", "weibull", cons = -3.9, ln_p = 0.26,
                            se = c("/ln_p" = 0.05, "_t:_cons" = 0.2), software = "stata_ph"),
    "drawn independently")
  expect_equal(y$curve$distribution, "weibull_ph")
  expect_equal(y$parameters$value, exp(c(0.26, -3.9)))
  expect_equal(y$parameters$se, c(0.05, 0.2))
  expect_equal(y$curve$reported, c(cons = -3.9, ln_p = 0.26))
  z <- pex_survival_curve("os", "loglogistic", cons = 2, ln_gam = log(0.5), software = "stata_aft")
  expect_equal(z$parameters$value, c(2, exp(2)))
  w <- pex_survival_curve("os", "exponential", cons = 1, software = "stata_aft")
  expect_equal(w$parameters$value, exp(-1))
  expect_error(pex_survival_curve("os", "lognormal", cons = 1, ln_sig = 0, software = "stata_ph"),
               "gives no 'lognormal' curve")
  expect_error(pex_survival_curve("os", "weibull", theta = 0.2, intercept = 1, log_scale = 0,
                                  cure = "mixture", software = "survreg"), "flexsurvcure")
  expect_error(pex_survival_curve("os", "weibull", shape = 1, scale = 2, software = "survreg"),
               "'shape' is not a parameter")
})

test_that("pex_survival_curve makes a spline curve from its coefficients and knots", {
  fit <- flexsurv::flexsurvspline(survival::Surv(recyrs, censrec) ~ 1, data = flexsurv::bc, k = 1)
  ref <- pex_survival_fit(fit, "rfs")
  args <- c(list("rfs", "spline"), as.list(fit$res.t[, "est"]),
            list(knots = unname(fit$knots), cov = stats::vcov(fit)))
  x <- do.call(pex_survival_curve, args)
  expect_equal(x$parameters, ref$parameters)
  expect_equal(x$correlations, ref$correlations)
  expect_equal(x$formulas, ref$formulas)
  expect_equal(x$curve$label, "spline, hazard scale, 1 internal knot")
  args$gamma2 <- 1
  expect_warning(do.call(pex_survival_curve, args),
                 paste("pex_survival_curve(): the curve's survival rises between 0.197 and 1.77",
                       "years, where its spline falls, so it is not a survival curve."),
                 fixed = TRUE)
})

test_that("pex_survival_curve makes cure models with the cure fraction on its link's scale", {
  for (case in list(list("mixture", "logistic"), list("non_mixture", "loglog"))) {
    fit <- cure_fit(survival::Surv(recyrs, censrec) ~ 1, mixture = case[[1]] == "mixture",
                    link = case[[2]])
    ref <- pex_survival_fit(fit, "rfs")
    est <- fit$res[, "est"]
    x <- pex_survival_curve("rfs", "weibull", shape = est[["shape"]], scale = est[["scale"]],
                            theta = est[["theta"]], cure = case[[1]], link = case[[2]],
                            cov = stats::vcov(fit))
    expect_equal(x$parameters, ref$parameters)
    expect_equal(x$correlations, ref$correlations)
    expect_equal(x$formulas, ref$formulas)
    expect_equal(x$cure_fraction, ref$cure_fraction)
  }
  x <- pex_survival_curve("os", "exponential", theta = 0.3, rate = 0.5, cure = "mixture",
                          link = "identity")
  expect_equal(x$parameters$name, c("os_theta", "os_rate"))
  expect_equal(fit_curve(x, 1, c(0, 2)), 0.3 + 0.7 * exp(-0.5 * c(0, 2)))
  expect_equal(c(x$cure_fraction$estimate, x$cure_fraction$lower, x$cure_fraction$upper),
               c(0.3, 0.3, 0.3))
})

test_that("pex_survival_curve refuses a spline whose gamma1 is not above 0", {
  for (gamma1 in c(0, -0.5)) {
    expect_error(pex_survival_curve("os", "spline", gamma0 = -2, gamma1 = gamma1, knots = c(-1, 1)),
                 "pex_survival_curve(): 'gamma1' must be above 0 for the curve to start at 1.",
                 fixed = TRUE)
  }
})

test_that("pex_survival_curve refuses distributions, parameters and covariances it cannot use", {
  refused <- function(msg, ...) {
    expect_error(pex_survival_curve("os", ...), paste0("pex_survival_curve(): ", msg), fixed = TRUE)
  }
  refused("'weibul' is not a distribution PExEasy has a curve for", "weibul", shape = 1, scale = 2)
  refused("give each parameter of the curve by name", "weibull", 1, scale = 2)
  refused("'shape' is given more than once.", "weibull", shape = 1, shape = 2, scale = 2)
  refused("'rate' is not a parameter of the curve, whose parameters are 'shape' and 'scale'.",
          "weibull", shape = 1, scale = 2, rate = 3)
  refused(paste0("'theta' is not a parameter of the curve, whose parameters are 'shape' and ",
                 "'scale'; a cure fraction needs cure = \"mixture\" or \"non_mixture\"."),
          "weibull", theta = 0.2, shape = 1, scale = 2)
  refused("the curve's parameter 'scale' is missing: its parameters are 'shape' and 'scale'.",
          "weibull", shape = 1)
  refused("'shape' must be a single finite number.", "weibull", shape = NA, scale = 2)
  refused("'shape' must be a single finite number.", "weibull", shape = c(1, 2), scale = 2)
  refused("'shape' must be above 0.", "weibull", shape = 0, scale = 2)
  refused("'theta', the cure fraction, must be between 0 and 1", "weibull", theta = 1, shape = 1,
          scale = 2, cure = "mixture")
  refused("'theta', the cure fraction, must be between 0 and 1", "weibull", theta = 1.2,
          shape = 1, scale = 2, cure = "mixture", link = "identity")
  refused("'knots' are given only for spline curves.", "weibull", shape = 1, scale = 2,
          knots = c(-1, 1))
  refused("a spline curve needs its 'knots', on log time.", "spline", gamma0 = -2, gamma1 = 1.5)
  refused("'knots' must be at least two finite numbers in increasing order.", "spline",
          gamma0 = -2, gamma1 = 1.5, knots = c(1, -1))
  refused("spline curves have no cure model.", "spline", theta = 0.2, gamma0 = -2, gamma1 = 1.5,
          knots = c(-1, 1), cure = "mixture")
  refused("'cure' must be 'none', 'mixture' or 'non_mixture'.", "weibull", shape = 1, scale = 2,
          cure = "partial")
  refused("'link' must be 'logistic', 'loglog', 'probit' or 'identity'.", "weibull", theta = 0.2,
          shape = 1, scale = 2, cure = "mixture", link = "logit")
  expect_error(pex_survival_curve("1os", "weibull", shape = 1, scale = 2),
               "pex_survival_curve(): '1os' is not a valid name", fixed = TRUE)
  v <- matrix(c(0.01, 0.002, 0.002, 0.02), 2, 2, dimnames = rep(list(c("shape", "scale")), 2))
  size <- paste("'cov' must be a square matrix of finite numbers with a row and a column for each",
                "of the curve's 2 parameters.")
  refused(size, "weibull", shape = 1, scale = 2, cov = diag(0.01, 3))
  refused(size, "weibull", shape = 1, scale = 2, cov = v[1, , drop = FALSE])
  refused(size, "weibull", shape = 1, scale = 2, cov = replace(v, 1, NA))
  refused("name the rows and columns of 'cov' alike, after the curve's parameters",
          "weibull", shape = 1, scale = 2, cov = `dimnames<-`(v, rep(list(c("shape", "rate")), 2)))
  refused(paste("'cov' is not symmetric: row 'shape', column 'scale' holds 0.003 but row 'scale',",
                "column 'shape' holds 0.002."),
          "weibull", shape = 1, scale = 2, cov = replace(v, 3, 0.003))
  refused("the variance of 'shape' in 'cov' must be above 0.", "weibull", shape = 1, scale = 2,
          cov = replace(v, 1, 0))
  refused("'cov' is not positive definite", "weibull", shape = 1, scale = 2,
          cov = matrix(c(1, 2, 2, 1), 2, 2))
})

test_that("a curve from its parameters runs in a partitioned survival model and a Markov model", {
  x <- pex_survival_curve("os", "loglogistic", shape = 1.5, scale = 2)
  psm <- pex_add_survival_fit(pex_model(
    name = "Published curve", type = "psm", settings = pex_settings(n_cycles = 40),
    states = data.frame(name = c("Alive", "Dead"), dead = c(FALSE, TRUE)),
    strategies = "Base",
    curves = data.frame(strategy = "Base", state = "Alive", expression = x$formulas$survival),
    state_values = data.frame(state = "Alive", value = "utility", expression = "1")), x)
  expect_false(any(pex_validate(psm)$severity == "error"))
  expect_equal(unname(pex_run(psm)$trace$Base[, "Alive"]), 1 / (1 + ((0:40) / 2)^1.5),
               tolerance = 1e-12)
  y <- pex_survival_curve("os", "loglogistic", shape = 1.5, scale = 24, unit = "months",
                          clock = "time_in_state")
  markov <- pex_add_survival_fit(pex_test_two_state(p = y$formulas$probability, n_cycles = 40,
                                                    cycle_length = 0.5), y)
  expect_false(any(pex_validate(markov)$severity == "error"))
  expect_equal(unname(pex_run(markov)$trace$Base[, "Alive"]), 1 / (1 + ((0:40) / 4)^1.5),
               tolerance = 1e-12)
})

test_that("pex_combine_relative gives a relative curve the population's deaths (L43)", {
  set.seed(1)
  d <- data.frame(years = rweibull(300, 1.3, 6), age = rnorm(300, 60, 5))
  d$event <- d$years < 5
  d$years <- pmin(d$years, 5)
  d$hazard <- 0.01 * exp(0.08 * (d$age + d$years - 60))
  fits <- pex_fit_survival(d, "years", "event", distributions = "weibull",
                           background = "hazard", name = "os")
  x <- pex_combine_relative(fits[["weibull"]], "life_table", 60)
  expect_null(x$curve$relative)
  expect_error(pex_combine_relative(x, "life_table", 60), "not a relative survival curve")
  m <- pex_add_life_table(pex_example("cancer_psm"), "United Kingdom", name = "life_table")
  m <- pex_add_survival_fit(m, x)
  k <- m$curves$state == "Progressed" & m$curves$strategy == "Standard care"
  m$curves$expression[k] <- x$formulas$survival
  r <- pex_run(m)
  p <- stats::setNames(m$parameters$value, m$parameters$name)
  t <- (0:m$settings$n_cycles) * m$settings$cycle_length
  lt <- m$tables[m$tables$name == "life_table", ]
  q <- vapply(60 + t[-length(t)], \(a) lt$y[max(which(lt$x <= a))], numeric(1))
  os <- exp(-(t / p[["os_scale"]])^p[["os_shape"]]) * c(1, cumprod((1 - q)^m$settings$cycle_length))
  alive <- rowSums(r$trace[["Standard care"]][, c("Progression-free", "Progressed")])
  expect_equal(unname(alive), os)
})
