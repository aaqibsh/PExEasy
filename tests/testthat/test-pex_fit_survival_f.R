fs_dists <- c(exponential = "exp", weibull = "weibull", gompertz = "gompertz",
              loglogistic = "llogis", lognormal = "lnorm", gamma = "gamma", gengamma = "gengamma")

# flexsurv's fit with a tight tolerance: the reference.
fs_tight <- function(dist, formula, data) {
  flexsurv::flexsurvreg(formula, data = data, dist = fs_dists[[dist]],
                        control = list(reltol = 1e-15, maxit = 10000))
}

# A curve's estimates on the scale they were estimated on.
estimation_scale <- function(x) {
  p <- x$parameters
  ifelse(p$dist == "lognormal", log(p$value), p$value)
}

test_that("pex_fit_survival agrees with flexsurv for every distribution, with and without a group", {
  bc <- flexsurv::bc
  for (grouped in c(FALSE, TRUE)) {
    fits <- pex_fit_survival(bc, "recyrs", "censrec", "rfs", group = if (grouped) "group")
    expect_s3_class(fits, "pex_survival_fits")
    expect_named(fits, names(fs_dists))
    formula <- if (grouped) survival::Surv(recyrs, censrec) ~ group else
      survival::Surv(recyrs, censrec) ~ 1
    for (d in names(fs_dists)) {
      label <- paste(d, if (grouped) "by group" else "")
      ref <- fs_tight(d, formula, bc)
      ref_curve <- pex_survival_fit(ref, "rfs")
      x <- fits[[d]]
      expect_s3_class(x, "pex_survival_fit")
      expect_equal(x$parameters[c("name", "description", "dist")],
                   ref_curve$parameters[c("name", "description", "dist")], label = label)
      expect_equal(x$formulas, ref_curve$formulas, label = label)
      expect_equal(x$curve, ref_curve$curve, label = label)
      expect_lt(max(abs(estimation_scale(x) - ref$res.t[, "est"])), 1e-5, label = label)
      expect_lt(max(abs(x$parameters$se / sqrt(diag(ref$cov)) - 1)), 1e-4, label = label)
      expect_equal(x$correlations[1:2], ref_curve$correlations[1:2], label = label)
      expect_lt(max(abs(x$correlations$correlation - ref_curve$correlations$correlation)), 1e-4,
                label = label)
      st <- x$statistics
      expect_lt(abs(st$log_likelihood - ref$loglik), 1e-6, label = label)
      expect_gt(st$log_likelihood - ref$loglik, -1e-9, label = label)
      k <- nrow(x$parameters)
      expect_equal(st[c("n", "events")], list(n = 686L, events = 299L), label = label)
      expect_equal(st$aic, -2 * st$log_likelihood + 2 * k, label = label)
      expect_equal(st$bic, -2 * st$log_likelihood + k * log(686), label = label)
    }
  }
})

test_that("the generalized gamma fits at least as well as the curves nested in it", {
  fits <- pex_fit_survival(survival::veteran, "time", "status", "os", group = "trt",
                           unit = "days")
  ll <- vapply(fits, \(x) x$statistics$log_likelihood, 0)
  expect_gte(ll[["gengamma"]], max(ll[c("weibull", "lognormal", "gamma")]) - 1e-9)
  for (d in c("weibull", "gompertz", "gamma")) expect_gte(ll[[d]], ll[["exponential"]] - 1e-9)
  expect_equal(fits$weibull$formulas$survival[2],
               "surv_weibull(time * 365.25, os_shape, os_scale * exp(os_trt2))")
  # Lognormal data: the generalized gamma's Q ends near 0.
  set.seed(1)
  t <- rlnorm(500, 1, 0.8)
  censor <- runif(500, 0, 15)
  d <- data.frame(t = pmin(t, censor), e = as.numeric(t <= censor))
  x <- pex_fit_survival(d, "t", "e", "s", distributions = "gengamma")$gengamma
  ref <- fs_tight("gengamma", survival::Surv(t, e) ~ 1, d)
  expect_lt(max(abs(estimation_scale(x) - ref$res.t[, "est"])), 1e-5)
  expect_gt(x$statistics$log_likelihood - ref$loglik, -1e-9)
})

test_that("the exponential fit has the closed-form rate and standard error", {
  bc <- flexsurv::bc
  x <- pex_fit_survival(bc, "recyrs", "censrec", "rfs", distributions = "exponential")$exponential
  expect_equal(x$parameters$value, 299 / sum(bc$recyrs), tolerance = 1e-10)
  expect_equal(x$parameters$se, 1 / sqrt(299), tolerance = 1e-6)
})

test_that("the generalized gamma's density and survival are exact near Q = 0", {
  t <- c(0.05, 0.5, 2.7, 8, 40)
  for (Q in c(-1.2, -0.3, -1e-3, -1e-4, 1e-4, 1e-3, 0.3, 1.5)) {
    expect_lt(max(abs(.pex_gengamma_logf(t, 1, 0.7, Q) -
                        flexsurv::dgengamma(t, 1, 0.7, Q, log = TRUE))), 1e-10, label = Q)
    expect_lt(max(abs(.pex_gengamma_logS(t, 1, 0.7, Q) -
                        flexsurv::pgengamma(t, 1, 0.7, Q, lower.tail = FALSE, log.p = TRUE))),
              1e-10, label = Q)
  }
  expect_equal(.pex_gengamma_logf(t, 1, 0.7, 0), dlnorm(t, 1, 0.7, log = TRUE))
  expect_equal(.pex_gengamma_logS(t, 1, 0.7, 0),
               plnorm(t, 1, 0.7, lower.tail = FALSE, log.p = TRUE))
  # The first-order term of log S in Q, and no seam where the expansion ends.
  w <- (log(t) - 1) / 0.7
  a1 <- -(w^2 + 2) * exp(dnorm(w, log = TRUE) - pnorm(w, lower.tail = FALSE, log.p = TRUE)) / 6
  logS0 <- plnorm(t, 1, 0.7, lower.tail = FALSE, log.p = TRUE)
  for (Q in c(-1e-7, 1e-7)) {
    expect_lt(max(abs(.pex_gengamma_logS(t, 1, 0.7, Q) - logS0 - Q * a1)), 1e-12, label = Q)
  }
  slope <- (.pex_gengamma_logS(t[1:4], 1, 0.7, 1.01e-5) -
              .pex_gengamma_logS(t[1:4], 1, 0.7, 0.99e-5)) / 0.02e-5
  expect_lt(max(abs(slope - a1[1:4])), 1e-4)
})

test_that("pex_fit_survival names the groups' coefficients as flexsurv and keeps the reference", {
  bc <- flexsurv::bc
  d <- data.frame(years = bc$recyrs, event = bc$censrec == 1,
                  arm = factor(bc$group, levels = c("Poor", "Medium", "Good")))
  fits <- pex_fit_survival(d, "years", "event", "os", group = "arm",
                           distributions = c("lognormal", "weibull"))
  expect_named(fits, c("weibull", "lognormal"))
  x <- fits$weibull
  expect_equal(x$parameters$name, c("os_shape", "os_scale", "os_armMedium", "os_armGood"))
  expect_equal(x$formulas$arm, c("Poor", "Medium", "Good"))
  expect_equal(x$formulas$survival[2], "surv_weibull(time, os_shape, os_scale * exp(os_armMedium))")
  d$arm <- as.character(d$arm)
  sorted <- pex_fit_survival(d, "years", "event", "os", group = "arm", distributions = "exponential")
  expect_equal(sorted$exponential$formulas$arm, c("Good", "Medium", "Poor"))

  m <- pex_model(
    name = "Fitted curves", type = "psm", settings = pex_settings(cycle_length = 1, n_cycles = 10),
    states = data.frame(name = c("Alive", "Dead"), dead = c(FALSE, TRUE)),
    strategies = x$formulas$arm,
    curves = data.frame(strategy = x$formulas$arm, state = "Alive",
                        expression = x$formulas$survival),
    state_values = data.frame(state = "Alive", value = "utility", expression = "1"))
  m <- pex_add_survival_fit(m, x)
  curves <- .pex_survival_curves(pex_run(m), "test")
  p <- stats::setNames(x$parameters$value, x$parameters$name)
  expect_equal(curves$Good[curves$Good$time == 5, "Alive (overall survival)"],
               pweibull(5, p[["os_shape"]], p[["os_scale"]] * p[["os_armGood"]],
                        lower.tail = FALSE))
})

test_that("pex_fit_survival refuses data it cannot fit", {
  d <- data.frame(t = c(1, 2, 3, 4), e = c(1, 0, 1, 1), g = c("a", "a", "b", "b"))
  expect_error(pex_fit_survival(list(t = 1), "t", "e", "os"), "'data' must be a data frame")
  expect_error(pex_fit_survival(d, "time", "e", "os"), "no column 'time'")
  expect_error(pex_fit_survival(transform(d, t = c(0, 2, 3, 4)), "t", "e", "os"), "row 1")
  expect_error(pex_fit_survival(transform(d, t = c(1, NA, 3, 4)), "t", "e", "os"), "row 2")
  expect_error(pex_fit_survival(transform(d, e = c(1, 2, 0, 1)), "t", "e", "os"), "row 2")
  expect_error(pex_fit_survival(transform(d, e = 0), "t", "e", "os"), "no events")
  expect_error(pex_fit_survival(transform(d, g = "a"), "t", "e", "os", group = "g"), "one value")
  expect_error(pex_fit_survival(transform(d, e = c(0, 0, 1, 1)), "t", "e", "os", group = "g"),
               "'a'.*no events")
  expect_error(pex_fit_survival(transform(d, g = c("a", NA, "b", "b")), "t", "e", "os",
                                group = "g"), "row 2")
  expect_error(pex_fit_survival(d, "t", "e", "os", distributions = "weibull_ph"), "weibull_ph")
  expect_error(pex_fit_survival(d, "t", "e", "os", distributions = c("weibull", "weibull")),
               "twice")
  expect_error(pex_fit_survival(d, "t", "e", "1os"), "valid name")
  expect_error(pex_fit_survival(d, "t", "e", "os", unit = "decades"), "'unit'")
})

test_that("a curve that cannot converge is listed without a curve", {
  d <- data.frame(t = rep(2, 20), e = 1)
  fits <- pex_fit_survival(d, "t", "e", "os", distributions = c("exponential", "weibull"))
  expect_named(fits, "exponential")
  expect_equal(fits$exponential$parameters$value, 0.5, tolerance = 1e-10)
  s <- summary(fits)
  expect_equal(s$distribution, c("exponential", "weibull"))
  expect_equal(s$converged, c(TRUE, FALSE))
  expect_match(s$note[2], "did not converge")
  expect_true(is.na(s$aic[2]))
})

test_that("summary sorts the fits by AIC and print shows the data and the best fits", {
  fits <- pex_fit_survival(flexsurv::bc, "recyrs", "censrec", "rfs", group = "group")
  s <- summary(fits)
  expect_equal(names(s), c("distribution", "label", "parameters", "log_likelihood", "aic", "bic",
                           "converged", "note"))
  expect_false(is.unsorted(s$aic))
  expect_equal(s$parameters[s$distribution == "gengamma"], 5L)
  expect_equal(s$label[s$distribution == "loglogistic"], "log-logistic")
  expect_output(print(fits), "686 people, 299 events")
  expect_output(print(fits), "Good, Medium, Poor")
  expect_output(print(fits), paste0("Lowest AIC: ", s$label[1]))
  expect_output(print(fits$weibull), "686 people, 299 events")
})

test_that("plot draws the Kaplan-Meier curves with the fitted curves", {
  fits <- pex_fit_survival(flexsurv::bc, "recyrs", "censrec", "rfs", group = "group",
                           distributions = c("weibull", "lognormal"))
  text <- pex_drawn_text(function() expect_invisible(plot(fits)))
  for (label in c("Good", "Medium", "Poor", "Kaplan-Meier", "Weibull", "lognormal")) {
    expect_match(text, label, fixed = TRUE)
  }
  grDevices::pdf(NULL)
  on.exit(grDevices::dev.off())
  expect_invisible(plot(fits, distributions = "weibull", max_time = 20))
  expect_error(plot(fits, distributions = "gompertz"), "gompertz")
  expect_error(plot(fits, max_time = -1), "max_time")
})

test_that("the hazards of the fitted curves are flexsurv's for each group", {
  fits <- pex_fit_survival(flexsurv::bc, "recyrs", "censrec", "rfs", group = "group")
  t <- c(0.01, 0.5, 2, 6, 15, 40)
  hazard <- list(exponential = \(p) flexsurv::hexp(t, p[["rate"]]),
                 weibull = \(p) flexsurv::hweibull(t, p[["shape"]], p[["scale"]]),
                 gompertz = \(p) flexsurv::hgompertz(t, p[["shape"]], p[["rate"]]),
                 loglogistic = \(p) flexsurv::hllogis(t, p[["shape"]], p[["scale"]]),
                 lognormal = \(p) flexsurv::hlnorm(t, p[["meanlog"]], p[["sdlog"]]),
                 gamma = \(p) flexsurv::hgamma(t, p[["shape"]], p[["rate"]]),
                 gengamma = \(p) flexsurv::hgengamma(t, p[["mu"]], p[["sigma"]], p[["Q"]]))
  location <- c(exponential = "rate", weibull = "scale", gompertz = "rate",
                loglogistic = "scale", lognormal = "meanlog", gamma = "rate", gengamma = "mu")
  for (d in names(hazard)) {
    x <- fits[[d]]
    v <- stats::setNames(x$parameters$value, sub("^rfs_", "", x$parameters$name))
    for (g in 1:3) {
      p <- v
      if (g > 1) {
        effect <- v[[c("groupMedium", "groupPoor")[g - 1]]]
        p[[location[[d]]]] <- if (location[[d]] %in% c("meanlog", "mu")) {
          p[[location[[d]]]] + effect
        } else {
          p[[location[[d]]]] * exp(effect)
        }
      }
      expect_equal(.pex_fit_hazard_values(x, g, t), hazard[[d]](p), tolerance = 1e-8,
                   label = paste(d, g))
    }
  }
  months <- pex_fit_survival(flexsurv::bc, "recyrs", "censrec", "rfs", distributions = "weibull",
                             unit = "months")$weibull
  p <- months$parameters$value
  expect_equal(.pex_fit_hazard_values(months, 1, t / 12), flexsurv::hweibull(t, p[1], p[2]))
})

test_that("the data's hazard is the events over the time at risk in each interval", {
  expect_equal(.pex_data_hazard(c(2, 3, 5, 7, 11), c(1, 0, 1, 1, 0)),
               data.frame(start = 0, end = 11, events = 3L, time_at_risk = 28, hazard = 3 / 28))
  t <- c(1:12, 12, 14:25, 6.5, 30)
  h <- .pex_data_hazard(t, c(rep(1, 25), 0, 0))
  expect_equal(h$start, c(0, 12))
  expect_equal(h$end, c(12, 30))
  expect_equal(h$events, c(13L, 12L))
  expect_equal(h$time_at_risk, c(sum(pmin(t, 12)), sum(pmax(t - 12, 0))))
  expect_equal(h$hazard, c(13 / sum(pmin(t, 12)), 12 / sum(pmax(t - 12, 0))))
  many <- .pex_data_hazard(1:150, rep(1, 150))
  expect_equal(nrow(many), 10L)
  expect_equal(sum(many$events), 150L)
  expect_equal(sum(many$time_at_risk), sum(1:150))
})

test_that("plot draws the hazards and the log cumulative hazards", {
  fits <- pex_fit_survival(flexsurv::bc, "recyrs", "censrec", "rfs", group = "group",
                           distributions = c("weibull", "gompertz"))
  text <- pex_drawn_text(function() expect_invisible(plot(fits, type = "hazard", max_time = 30)))
  for (label in c("Good", "Poor", "Hazard per year", "events / time at risk", "Gompertz")) {
    expect_match(text, label, fixed = TRUE)
  }
  text <- pex_drawn_text(function() expect_invisible(plot(fits, type = "cloglog")))
  for (label in c("Good", "Medium", "Poor", "Cumulative hazard")) {
    expect_match(text, label, fixed = TRUE)
  }
  one <- pex_fit_survival(flexsurv::bc, "recyrs", "censrec", "rfs", distributions = "weibull")
  grDevices::pdf(NULL)
  on.exit(grDevices::dev.off())
  expect_invisible(plot(one, type = "hazard"))
  expect_invisible(plot(one, type = "cloglog"))
  expect_error(plot(fits, type = "density"), "'type' must be")
})

test_that("the Kaplan-Meier curve is survfit's", {
  v <- survival::veteran
  km <- .pex_kaplan_meier(v$time, v$status)
  ref <- survival::survfit(survival::Surv(time, status) ~ 1, data = v)
  ev <- ref$n.event > 0
  expect_equal(km$time, ref$time[ev])
  expect_equal(km$at_risk, ref$n.risk[ev])
  expect_equal(km$events, ref$n.event[ev])
  expect_equal(km$survival, ref$surv[ev])
})
