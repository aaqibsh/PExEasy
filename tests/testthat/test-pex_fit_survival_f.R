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
  logged <- which(p$dist == "lognormal")
  p$value[logged] <- log(p$value[logged])
  p$value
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
      if (nrow(x$correlations) > 0) {
        expect_lt(max(abs(x$correlations$correlation - ref_curve$correlations$correlation)),
                  1e-4, label = label)
      }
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

test_that("the generalised gamma fits at least as well as the curves nested in it", {
  fits <- pex_fit_survival(survival::veteran, "time", "status", "os", group = "trt",
                           unit = "days")
  ll <- vapply(fits, \(x) x$statistics$log_likelihood, 0)
  expect_gte(ll[["gengamma"]], max(ll[c("weibull", "lognormal", "gamma")]) - 1e-9)
  for (d in c("weibull", "gompertz", "gamma")) expect_gte(ll[[d]], ll[["exponential"]] - 1e-9)
  expect_equal(fits$weibull$formulas$survival[2],
               "surv_weibull(time * 365.25, os_shape, os_scale * exp(os_trt2))")
  # Lognormal data: the generalised gamma's Q ends near 0.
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

test_that("the numerical Hessian keeps 7 digits of a likelihood with rounding errors", {
  A <- matrix(c(400, -150, -150, 100), 2L)
  f <- function(x) {
    800 + sum(x * (A %*% x)) / 2 + 1000 * x[1]^3 * x[2] + 1e4 * x[1]^4 +
      1e-12 * sin(1e7 * (x[1] + 1.7 * x[2]) + 1)
  }
  d <- .pex_num_derivatives(f, c(0, 0), c(1e-3, 1e-3), f(c(0, 0)))
  expect_lt(max(abs(d$hessian - A) / sqrt(diag(A) %o% diag(A))), 1e-7)
  expect_lt(max(abs(d$gradient)), 1e-6)
})

test_that("the generalised gamma's density and survival are exact near Q = 0", {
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
               pweibull(5, p[["os_shape"]], p[["os_scale"]] * exp(p[["os_armGood"]]),
                        lower.tail = FALSE))
})

test_that("pex_fit_survival reads group labels that are not UTF-8, keeping a factor's order", {
  set.seed(3)
  arm <- rawToChar(as.raw(c(66, 114, 97, 115, 32, 0xe9)))
  d <- data.frame(t = rexp(60), e = 1,
                  arm = factor(rep(c("Z", arm), each = 30L), levels = c("Z", arm)))
  fits <- pex_fit_survival(d, "t", "e", "os", group = "arm", distributions = "exponential")
  expect_identical(attr(fits, "data")$levels, c("Z", intToUtf8(c(66, 114, 97, 115, 32, 233))))
  path <- tempfile(fileext = ".png")
  on.exit(unlink(path), add = TRUE)
  grDevices::png(path)
  expect_no_error(plot(fits))
  grDevices::dev.off()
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
                           "bic_events", "converged", "note"))
  expect_false(is.unsorted(s$aic))
  expect_equal(s$parameters[s$distribution == "gengamma"], 5L)
  expect_equal(s$label[s$distribution == "loglogistic"], "log-logistic")
  expect_output(print(fits), "686 people, 299 events")
  expect_output(print(fits), "Good, Medium, Poor")
  expect_output(print(fits), paste0("Lowest AIC: ", s$label[1]))
  expect_output(print(fits$weibull), "686 people, 299 events")
  w <- fits$weibull$statistics
  expect_equal(w$bic_events, -2 * w$log_likelihood + s$parameters[s$distribution == "weibull"] *
                 log(299))
  expect_output(print(fits), "BIC (events)", fixed = TRUE)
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
  expect_error(plot(fits, at_risk = "yes"), "'at_risk' must be TRUE or FALSE")
})

test_that("plot writes the number at risk under each group's Kaplan-Meier curve", {
  fits <- pex_fit_survival(flexsurv::bc, "recyrs", "censrec", "rfs", group = "group",
                           distributions = "weibull")
  text <- pex_drawn_text(function() plot(fits, max_time = 6))
  expect_match(text, "At risk", fixed = TRUE)
  good <- flexsurv::bc$recyrs[flexsurv::bc$group == "Good"]
  for (n in c(length(good), sum(good >= 4))) expect_match(text, paste0("(", n, ")"), fixed = TRUE)
  expect_no_match(pex_drawn_text(function() plot(fits, at_risk = FALSE)), "At risk", fixed = TRUE)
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

test_that("the data's smoothed hazard follows a constant hazard up to both ends", {
  for (q in c(0, 0.3, 0.7, 1)) {
    k <- \(z) .pex_boundary_kernel(matrix(z, 1), q)[1, ]
    expect_equal(stats::integrate(k, -1, q)$value, 1, tolerance = 1e-8)
    expect_equal(stats::integrate(\(z) z * k(z), -1, q)$value, 0, tolerance = 1e-8)
  }
  expect_equal(.pex_boundary_kernel(matrix(c(-0.5, 0, 0.5, 1.2), 1), 1)[1, ],
               c(0.75 * (1 - 0.25), 0.75, 0.75 * (1 - 0.25), 0))
  set.seed(5)
  time <- stats::rexp(4000, 0.5)
  cut <- pmin(time, 4)
  at <- seq(0, 3, by = 0.25)
  h <- .pex_smooth_hazard(cut, as.integer(time <= 4), at)
  expect_equal(h, rep(0.5, length(at)), tolerance = 0.15)
  expect_equal(mean(h), 0.5, tolerance = 0.05)
  narrow <- .pex_smooth_hazard(cut, as.integer(time <= 4), at, bandwidth = 0.2)
  expect_gt(stats::sd(narrow), stats::sd(h))

  fits <- pex_fit_survival(flexsurv::bc, "recyrs", "censrec", "rfs", distributions = "weibull")
  text <- pex_drawn_text(function() expect_invisible(plot(fits, type = "hazard", smooth = TRUE)))
  expect_match(text, "smoothed", fixed = TRUE)
  expect_error(plot(fits, type = "hazard", smooth = TRUE, bandwidth = 0),
               "'bandwidth' must be NULL or a number above 0.", fixed = TRUE)
})

test_that("the log cumulative hazard plot draws the fitted curves of each group", {
  fits <- pex_fit_survival(flexsurv::bc, "recyrs", "censrec", "rfs", group = "group",
                           distributions = c("weibull", "lognormal"))
  text <- pex_drawn_text(function() {
    expect_invisible(plot(fits, type = "cloglog", fitted = TRUE, max_time = 20))
  })
  for (label in c("Good", "Poor", "Kaplan-Meier", "Weibull", "log scale")) {
    expect_match(text, label, fixed = TRUE)
  }
  grDevices::png(tempfile(fileext = ".png"), width = 600, height = 400, res = 72)
  on.exit(grDevices::dev.off())
  p <- .pex_record_readout(function() {
    plot(fits, type = "cloglog", fitted = TRUE, distributions = "weibull", max_time = 20)
  })
  expect_length(p, 3L)
  expect_true(p[[1]]$series[[1]]$step)
  wb <- p[[1]]$series[[2]]
  H <- -log(.pex_fit_survival_values(fits$weibull, 1L, wb$x))
  expect_equal(wb$y, H)
  # A Weibull curve is a straight line on log scales.
  slope <- diff(log(wb$y)) / diff(log(wb$x))
  expect_equal(slope, rep(fits$weibull$parameters$value[1], length(slope)), tolerance = 1e-6)
  expect_error(plot(fits, type = "cloglog", fitted = NA), "'fitted' must be TRUE or FALSE.",
               fixed = TRUE)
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

test_that("pex_fit_survival fits mixture and non-mixture cure models as flexsurvcure does", {
  bc <- flexsurv::bc
  # flexsurvcure 1.3.3 at reltol = 1e-14, with the group on theta and on the
  # location (anc), refitted from PExEasy's estimates: theta, the base
  # parameters, the coefficients on theta, then those on the location.
  ref <- list(
    mixture = list(dist = "weibull", loglik = -805.5807573433,
                   est = c(-0.133793643, 0.4671860715, 1.801209663, -0.6555055992, -1.301760468,
                           -0.420197221, -0.8953758965),
                   se = c(0.8690236129, 0.05745280741, 0.3699647085, 0.9109753399, 0.8878884645,
                          0.376434418, 0.3720359835)),
    non_mixture = list(dist = "lognormal", loglik = -788.7326786673,
                       est = c(-0.7536689337, 2.122286013, -0.05944642424, -0.4364261106,
                               -1.309742557, -0.5137747082, -0.8671437547),
                       se = c(0.7279945024, 0.3533383994, 0.09567067954, 0.6696078173,
                              0.6682368363, 0.2775553609, 0.2670031324)))
  for (cure in names(ref)) {
    r <- ref[[cure]]
    x <- pex_fit_survival(bc, "recyrs", "censrec", "rfs", group = "group",
                          distributions = r$dist, cure = cure)[[r$dist]]
    expect_lt(max(abs(estimation_scale(x) - r$est)), 1e-5, label = cure)
    expect_lt(max(abs(x$parameters$se / r$se - 1)), 1e-4, label = cure)
    st <- x$statistics
    expect_lt(abs(st$log_likelihood - r$loglik), 1e-6, label = cure)
    expect_gt(st$log_likelihood - r$loglik, -1e-9, label = cure)
    expect_equal(st[c("n", "events")], list(n = 686L, events = 299L), label = cure)
    expect_equal(st$aic, -2 * st$log_likelihood + 14, label = cure)
    expect_equal(st$bic, -2 * st$log_likelihood + 7 * log(686), label = cure)
  }
})

test_that("a cure curve's log-likelihood is that of its own survival formula", {
  bc <- flexsurv::bc
  gi <- as.integer(bc$group)
  for (cure in c("mixture", "non_mixture")) {
    fits <- pex_fit_survival(bc, "recyrs", "censrec", "rfs", group = "group",
                             distributions = c("weibull", "lognormal"), cure = cure)
    for (d in names(fits)) {
      x <- fits[[d]]
      ll <- 0
      for (g in 1:3) {
        t <- bc$recyrs[gi == g]
        e <- bc$censrec[gi == g] == 1
        h <- 1e-5 * t[e]
        # The density -dS/dt by central differences.
        f <- (.pex_fit_survival_values(x, g, t[e] - h) - .pex_fit_survival_values(x, g, t[e] + h)) /
          (2 * h)
        ll <- ll + sum(log(f)) + sum(log(.pex_fit_survival_values(x, g, t[!e])))
      }
      expect_lt(abs(ll - x$statistics$log_likelihood), 1e-6, label = paste(cure, d))
    }
  }
})

test_that("a cure curve fits at least as well as the cure curves it contains", {
  colon <- survival::colon[survival::colon$etype == 2, ]
  colon$years <- colon$time / 365.25
  for (cure in c("mixture", "non_mixture")) {
    fits <- pex_fit_survival(colon, "years", "status", "os", group = "rx", cure = cure)
    expect_true(all(summary(fits)$converged), label = cure)
    ll <- vapply(fits, \(x) x$statistics$log_likelihood, 0)
    expect_gte(ll[["gengamma"]], max(ll[c("weibull", "lognormal", "gamma")]) - 1e-9, label = cure)
    for (d in c("weibull", "gompertz", "gamma")) {
      expect_gte(ll[[d]], ll[["exponential"]] - 1e-9, label = paste(cure, d))
    }
  }
})

test_that("a cure curve has the names, descriptions and formulas of the same flexsurvcure fit", {
  bc <- flexsurv::bc
  fits <- pex_fit_survival(bc, "recyrs", "censrec", "rfs", group = "group",
                           distributions = "weibull", cure = "mixture")
  expect_named(fits, "weibull")
  expect_equal(attr(fits, "data")$cure, "mixture")
  x <- fits$weibull
  p <- x$parameters
  expect_equal(p$name, c("rfs_logit_theta", "rfs_shape", "rfs_scale", "rfs_groupMedium",
                         "rfs_groupPoor", "rfs_scale_groupMedium", "rfs_scale_groupPoor"))
  expect_equal(p$description,
               paste("rfs (mixture cure, Weibull):",
                     c("theta, the cure fraction, on the logit scale", "shape", "scale",
                       "coefficient of groupMedium on logit(theta)",
                       "coefficient of groupPoor on logit(theta)",
                       "coefficient of groupMedium on log(scale)",
                       "coefficient of groupPoor on log(scale)")))
  expect_equal(p$dist, c("normal", "lognormal", "lognormal", rep("normal", 4)))
  expect_equal(nrow(x$correlations), 21L)
  expect_equal(x$formulas$group, c("Good", "Medium", "Poor"))
  expect_equal(x$formulas$survival[2],
               paste("plogis(rfs_logit_theta + rfs_groupMedium) +",
                     "(1 - plogis(rfs_logit_theta + rfs_groupMedium)) *",
                     "surv_weibull(time, rfs_shape, rfs_scale * exp(rfs_scale_groupMedium))"))
  expect_equal(x$formulas$cure_fraction,
               c("plogis(rfs_logit_theta)", "plogis(rfs_logit_theta + rfs_groupMedium)",
                 "plogis(rfs_logit_theta + rfs_groupPoor)"))
  expect_equal(x$curve, list(name = "rfs", distribution = "weibull",
                             label = "mixture cure, Weibull", unit = "years", clock = "time",
                             cure = "mixture", link = "logistic"))
  s <- summary(fits)
  expect_equal(s$label, "mixture cure, Weibull")
  expect_equal(s$parameters, 7L)

  y <- pex_fit_survival(bc, "recyrs", "censrec", "pfs", group = "group",
                        distributions = "lognormal", unit = "months",
                        cure = "non_mixture")$lognormal
  expect_equal(y$parameters$name[c(2, 3, 7)],
               c("pfs_meanlog", "pfs_sdlog", "pfs_meanlog_groupPoor"))
  expect_equal(y$parameters$description[7],
               "pfs (non-mixture cure, lognormal): coefficient of groupPoor on meanlog")
  expect_equal(y$formulas$survival[3],
               paste0("plogis(pfs_logit_theta + pfs_groupPoor)^(1 - surv_lognormal(time * 12, ",
                      "pfs_meanlog + pfs_meanlog_groupPoor, pfs_sdlog))"))
  expect_equal(y$curve[c("label", "cure", "link")],
               list(label = "non-mixture cure, lognormal", cure = "non_mixture",
                    link = "logistic"))
})

test_that("a cure fit whose cure fraction falls towards 0 is stopped and listed as not converged", {
  fits <- pex_fit_survival(flexsurv::bc, "recyrs", "censrec", "rfs", group = "group",
                           distributions = c("exponential", "weibull", "gengamma"),
                           cure = "mixture")
  expect_named(fits, "weibull")
  s <- summary(fits)
  note <- stats::setNames(s$note, s$distribution)
  expect_equal(note[["gengamma"]], paste("did not converge: the likelihood keeps rising as the",
                                         "cure fraction of 'Poor' falls towards 0"))
  expect_match(note[["exponential"]],
               "^did not converge: the likelihood keeps rising as the cure fraction")
  expect_equal(s$converged, c(TRUE, FALSE, FALSE))
  vet <- pex_fit_survival(survival::veteran, "time", "status", "os", unit = "days",
                          cure = "mixture")
  expect_length(vet, 0L)
  expect_equal(summary(vet)$note,
               rep(paste("did not converge: the likelihood keeps rising as the cure fraction",
                         "falls towards 0"), 7))
  expect_output(print(vet), "Mixture cure curves fitted to 137 people, 128 events, times in days",
                fixed = TRUE)
  expect_equal(.pex_cure_floor_note(c("Good", "Medium", "Poor"), 2:3),
               paste("did not converge: the likelihood keeps rising as the cure fractions of",
                     "'Medium' and 'Poor' fall towards 0"))
})

test_that("a cure curve gives each group's cure fraction with its 95% interval", {
  bc <- flexsurv::bc
  x <- pex_fit_survival(bc, "recyrs", "censrec", "rfs", group = "group",
                        distributions = "weibull", cure = "mixture")$weibull
  cf <- x$cure_fraction
  expect_named(cf, c("group", "estimate", "lower", "upper"))
  expect_equal(cf$group, c("Good", "Medium", "Poor"))
  p <- stats::setNames(x$parameters$value, x$parameters$name)
  se <- stats::setNames(x$parameters$se, x$parameters$name)
  r <- x$correlations
  z <- stats::qnorm(0.975)
  for (g in 1:3) {
    lp <- p[["rfs_logit_theta"]]
    v <- se[["rfs_logit_theta"]]^2
    if (g > 1) {
      b <- c("rfs_groupMedium", "rfs_groupPoor")[g - 1]
      rho <- r$correlation[r$parameter_1 == "rfs_logit_theta" & r$parameter_2 == b]
      lp <- lp + p[[b]]
      v <- v + se[[b]]^2 + 2 * rho * se[["rfs_logit_theta"]] * se[[b]]
    }
    expect_equal(unlist(cf[g, c("estimate", "lower", "upper")]),
                 stats::plogis(lp + c(estimate = 0, lower = -z, upper = z) * sqrt(v)), label = g)
  }
  expect_output(print(x), paste0("cure fraction: plogis(rfs_logit_theta + rfs_groupPoor) = ",
                                 signif(cf$estimate[3], 4), " (95% interval ",
                                 signif(cf$lower[3], 4), " to ", signif(cf$upper[3], 4), ")"),
                fixed = TRUE)
  standard <- pex_fit_survival(bc, "recyrs", "censrec", "rfs", distributions = "weibull")
  expect_null(standard$weibull$cure_fraction)
})

test_that("the hazard of a cure curve is that of its survival formula", {
  bc <- flexsurv::bc
  t <- c(0.5, 2, 6, 15)
  h <- 1e-5 * t
  for (cure in c("mixture", "non_mixture")) {
    fits <- pex_fit_survival(bc, "recyrs", "censrec", "rfs", group = "group",
                             distributions = c("weibull", "lognormal"), cure = cure)
    for (d in names(fits)) {
      log_s <- \(u, g) log(.pex_fit_survival_values(fits[[d]], g, u))
      for (g in 1:3) {
        expect_equal(.pex_fit_hazard_values(fits[[d]], g, t),
                     (log_s(t - h, g) - log_s(t + h, g)) / (2 * h), tolerance = 1e-6,
                     label = paste(cure, d, g))
      }
    }
  }
})

test_that("pex_fit_survival refuses an unknown cure model and group columns named as formulas", {
  bc <- flexsurv::bc
  for (cure in list("yes", c("mixture", "non_mixture"), NA_character_, 1)) {
    expect_error(pex_fit_survival(bc, "recyrs", "censrec", "rfs", cure = cure),
                 "'cure' must be \"none\", \"mixture\" or \"non_mixture\".", fixed = TRUE)
  }
  for (column in c("survival", "probability", "cure_fraction")) {
    d <- bc
    d[[column]] <- d$group
    for (cure in c("none", "mixture")) {
      expect_error(pex_fit_survival(d, "recyrs", "censrec", "rfs", group = column,
                                    distributions = "exponential", cure = cure),
                   paste0("the group column '", column, "' has the name of a column that holds ",
                          "the formulas: rename it in the data."), fixed = TRUE)
    }
  }
})

test_that("print shows the kind of cure curves and what a group changes", {
  bc <- flexsurv::bc
  fits <- pex_fit_survival(bc, "recyrs", "censrec", "rfs", group = "group",
                           distributions = "weibull", cure = "mixture")
  expect_output(print(fits), "Mixture cure curves fitted to 686 people, 299 events, times in years",
                fixed = TRUE)
  expect_output(print(fits), paste("Groups (group): Good, Medium, Poor; a group changes each",
                                   "curve's cure fraction and location parameter"), fixed = TRUE)
  one <- pex_fit_survival(bc, "recyrs", "censrec", "rfs", distributions = "weibull",
                          cure = "non_mixture")
  expect_output(print(one), "Non-mixture cure curves fitted to 686 people", fixed = TRUE)
  expect_output(print(one$weibull), "cure fraction: plogis(rfs_logit_theta) = ", fixed = TRUE)
  expect_output(print(pex_fit_survival(bc, "recyrs", "censrec", "rfs", distributions = "weibull")),
                "Survival curves fitted to 686 people", fixed = TRUE)
})

test_that("pex_fit_survival fits spline curves as flexsurvspline does", {
  bc <- flexsurv::bc
  # flexsurvspline(Surv(recyrs, censrec) ~ group, k, scale) at reltol = 1e-14 from PExEasy's
  # estimates; its standard errors on the hazard and odds scales (analytic Hessian), and on the
  # normal scale those of numDeriv's Hessian of its log-likelihood in scaled coordinates.
  ref <- list(
    spline_1 = list(
      knots = c(-1.62323123456644, 0.57090215020011, 1.90639193568454),
      est = c(-3.09063016334, 2.77410375946, 0.218473243155, 0.834498052395, 1.61208992884),
      se = c(0.1713856801, 0.2680826276, 0.03779979124, 0.171275833, 0.1641745159),
      ll = -792.8637978067),
    spline_odds_2 = list(
      knots = c(-1.62323123456644, 0.319366116245241, 0.872026365968617, 1.90639193568454),
      est = c(-3.16899754297, 3.44785479376, 0.487046495159, -0.314453955459, 1.05156163944,
              2.16252158426),
      se = c(0.2892522964, 0.5217336654, 0.2951926999, 0.3132821327, 0.2063289472, 0.2094291527),
      ll = -788.2528512784),
    spline_normal_1 = list(
      knots = c(-1.62323123456644, 0.57090215020011, 1.90639193568454),
      est = c(-2.08124385585, 1.43784049293, 0.0717899062024, 0.649297649747, 1.30969575321),
      se = c(0.1122701809, 0.1416980203, 0.02259430341, 0.1189638119, 0.1193457148),
      ll = -785.6232567572))
  fits <- pex_fit_survival(bc, "recyrs", "censrec", "rfs", group = "group",
                           distributions = names(ref))
  expect_named(fits, names(ref))
  for (d in names(ref)) {
    x <- fits[[d]]
    expect_equal(x$curve$knots, ref[[d]]$knots, tolerance = 1e-12, label = d)
    expect_lt(max(abs(x$parameters$value - ref[[d]]$est)), 1e-6, label = d)
    expect_lt(max(abs(x$parameters$se / ref[[d]]$se - 1)), 1e-5, label = d)
    expect_lt(abs(x$statistics$log_likelihood - ref[[d]]$ll), 1e-6, label = d)
  }
})

test_that("a spline curve's log-likelihood is that of its own survival formula", {
  bc <- flexsurv::bc
  gi <- as.integer(bc$group)
  fits <- pex_fit_survival(bc, "recyrs", "censrec", "rfs", group = "group",
                           distributions = c("spline_2", "spline_odds_2", "spline_normal_2"))
  for (d in names(fits)) {
    x <- fits[[d]]
    ll <- 0
    for (g in 1:3) {
      t <- bc$recyrs[gi == g]
      e <- bc$censrec[gi == g] == 1
      h <- 1e-5 * t[e]
      f <- (.pex_fit_survival_values(x, g, t[e] - h) - .pex_fit_survival_values(x, g, t[e] + h)) /
        (2 * h)
      ll <- ll + sum(log(f)) + sum(log(.pex_fit_survival_values(x, g, t[!e])))
    }
    expect_lt(abs(ll - x$statistics$log_likelihood), 1e-6, label = d)
  }
})

test_that("pex_fit_survival places the knots and names a spline curve as flexsurvspline", {
  vet <- survival::veteran
  x <- pex_fit_survival(vet, "time", "status", "os", distributions = "spline_3",
                        unit = "days")$spline_3
  lt <- log(vet$time[vet$status == 1])
  knots <- c(min(lt), stats::quantile(lt, c(0.25, 0.5, 0.75), names = FALSE), max(lt))
  expect_equal(x$curve$knots, knots, tolerance = 1e-14)
  k <- paste(.pex_num_text(x$curve$knots), collapse = ", ")
  expect_equal(x$formulas, data.frame(
    survival = paste0("surv_spline(time * 365.25, c(os_gamma0, os_gamma1, os_gamma2, os_gamma3, ",
                      "os_gamma4), c(", k, "))"),
    probability = paste0("tp_spline(time * 365.25, cycle_length * 365.25, c(os_gamma0, ",
                         "os_gamma1, os_gamma2, os_gamma3, os_gamma4), c(", k, "))")))
  expect_equal(x$curve$label, "spline, hazard scale, 3 internal knots")

  bc <- flexsurv::bc
  fits <- pex_fit_survival(bc, "recyrs", "censrec", "rfs", group = "group",
                           distributions = c("spline_normal_1", "weibull", "spline_odds_2"))
  expect_named(fits, c("weibull", "spline_odds_2", "spline_normal_1"))
  tab <- attr(fits, "table")
  expect_equal(tab$distribution, c("weibull", "spline_odds_2", "spline_normal_1"))
  expect_equal(tab$label, c("Weibull", "spline, odds scale, 2 internal knots",
                            "spline, normal scale, 1 internal knot"))
  expect_equal(tab$parameters, c(4, 6, 5))
  x <- fits$spline_odds_2
  expect_equal(x$parameters$name, c("rfs_gamma0", "rfs_gamma1", "rfs_gamma2", "rfs_gamma3",
                                    "rfs_groupMedium", "rfs_groupPoor"))
  expect_equal(x$parameters$description[c(1, 4, 5)],
               paste0("rfs (spline, odds scale, 2 internal knots): ",
                      c("gamma0", "gamma3", "coefficient of groupMedium on gamma0")))
  expect_equal(x$parameters$dist, rep("normal", 6))
  expect_equal(nrow(x$correlations), 15)
  k <- paste(.pex_num_text(x$curve$knots), collapse = ", ")
  expect_equal(x$formulas$survival[2],
               paste0("surv_spline_odds(time, c(rfs_gamma0 + rfs_groupMedium, rfs_gamma1, ",
                      "rfs_gamma2, rfs_gamma3), c(", k, "))"))
  expect_equal(x$curve[c("distribution", "label")],
               list(distribution = "spline_odds", label = "spline, odds scale, 2 internal knots"))
})

test_that("the gradient and Hessian of a spline's likelihood are those of its value", {
  bc <- flexsurv::bc
  t <- bc$recyrs
  dat <- list(t = t, lt = log(t), ev = which(bc$censrec == 1), ce = which(bc$censrec == 0))
  lt <- dat$lt[dat$ev]
  knots <- c(min(lt), stats::quantile(lt, c(1, 2) / 3, names = FALSE), max(lt))
  b <- .pex_spline_basis(dat$lt, knots)
  X <- outer(as.integer(bc$group), 2:3, "==") * 1
  theta <- c(-3.1, 3.3, 0.4, -0.3, 1, 2.1)
  for (scale in c("hazard", "odds", "normal")) {
    lik <- .pex_spline_nll(scale, b$B, b$D, X, dat)
    h <- 1e-6
    num_g <- vapply(seq_along(theta), \(i) (lik$value(theta + h * (seq_along(theta) == i)) -
                                              lik$value(theta - h * (seq_along(theta) == i))) / (2 * h), 1)
    expect_equal(lik$gradient(theta), num_g, tolerance = 1e-6, label = scale)
    num_h <- vapply(seq_along(theta), \(i) (lik$gradient(theta + h * (seq_along(theta) == i)) -
                                              lik$gradient(theta - h * (seq_along(theta) == i))) / (2 * h),
                    numeric(length(theta)))
    expect_equal(lik$hessian(theta), num_h, tolerance = 1e-6, label = scale)
  }
  # Where s' is not above 0 at an event, the value is infinite.
  lik <- .pex_spline_nll("hazard", b$B, b$D, X, dat)
  expect_identical(lik$value(c(-3, -1, 0, 0, 0, 0)), Inf)
})

test_that("pex_fit_survival lists a spline that rises or whose knots coincide as not converged", {
  ovarian <- survival::ovarian
  fits <- pex_fit_survival(ovarian, "futime", "fustat", "os",
                           distributions = c("spline_1", "spline_5"), unit = "days")
  expect_named(fits, "spline_1")
  tab <- summary(fits)
  expect_equal(tab$converged, c(TRUE, FALSE))
  expect_equal(tab$note[2], paste("is not a survival curve at its best values: it rises between",
                                  "148 and 307 days; fewer internal knots may suit the data"))
  expect_true(is.na(tab$aic[2]))

  ties <- data.frame(t = c(1, 1, 1, 1, 2, 2, 2, 2, 3, 5), e = 1)
  fits <- pex_fit_survival(ties, "t", "e", "x", distributions = c("weibull", "spline_5"))
  expect_named(fits, "weibull")
  tab <- attr(fits, "table")
  expect_equal(tab$note[2], paste("cannot be fitted: two of its knots coincide, as the data have",
                                  "too few distinct event times for 5 internal knots"))
})

test_that("pex_fit_survival refuses unknown spline curves and spline curves with a cure model", {
  bc <- flexsurv::bc
  for (d in c("spline_0", "spline_6", "spline", "spline_hazard_1", "spline_odds_1.5")) {
    expect_error(pex_fit_survival(bc, "recyrs", "censrec", "rfs", distributions = d),
                 paste0("'", d, "' is not a distribution pex_fit_survival() fits: use ",
                        "'exponential', 'weibull', 'gompertz', 'loglogistic', 'lognormal', ",
                        "'gamma', 'gengamma', 'genf', 'polyweibull', or a spline curve such as ",
                        "'spline_2', ",
                        "'spline_odds_2' or 'spline_normal_2' (1 to 5 internal knots)."),
                 fixed = TRUE)
  }
  for (cure in c("mixture", "non_mixture")) {
    expect_error(pex_fit_survival(bc, "recyrs", "censrec", "rfs",
                                  distributions = c("weibull", "spline_1"), cure = cure),
                 "spline curves have no cure model: fit them with cure = \"none\".", fixed = TRUE)
  }
})

test_that("the hazard of a spline curve is that of its survival formula", {
  bc <- flexsurv::bc
  t <- c(0.05, 0.5, 2, 6, 15)
  h <- 1e-5 * t
  fits <- pex_fit_survival(bc, "recyrs", "censrec", "rfs", group = "group",
                           distributions = c("spline_2", "spline_odds_1", "spline_normal_3"))
  for (d in names(fits)) {
    log_s <- \(u, g) log(.pex_fit_survival_values(fits[[d]], g, u))
    for (g in 1:3) {
      expect_equal(.pex_fit_hazard_values(fits[[d]], g, t),
                   (log_s(t - h, g) - log_s(t + h, g)) / (2 * h), tolerance = 1e-6,
                   label = paste(d, g))
    }
  }
})

test_that("plot draws spline curves, with dashed and dotted lines past eight curves", {
  bc <- flexsurv::bc
  fits <- pex_fit_survival(bc, "recyrs", "censrec", "rfs", group = "group",
                           distributions = c(names(.pex_mle_dists), "spline_1", "spline_odds_1",
                                             "spline_normal_1"))
  for (type in c("survival", "hazard")) {
    text <- pex_drawn_text(function() expect_invisible(plot(fits, max_time = 20, type = type)))
    for (label in c("spline, hazard scale, 1 internal knot", "spline, odds scale, 1 internal knot",
                    "spline, normal scale, 1 internal knot")) {
      expect_match(text, label, fixed = TRUE)
    }
    expect_match(text, "\\[ [0-9.]+ [0-9.]+\\] 0 d")
  }
})

test_that("plots of fitted curves record their panels for the app, with the data as steps", {
  bc <- flexsurv::bc
  fits <- pex_fit_survival(bc, "recyrs", "censrec", "rfs", group = "group",
                           distributions = c("weibull", "lognormal"))
  labels <- vapply(fits, \(cv) cv$curve$label, "")
  grDevices::png(tempfile(fileext = ".png"), width = 600, height = 400, res = 72)
  on.exit(grDevices::dev.off())
  panels <- .pex_record_readout(function() plot(fits, max_time = 10))
  expect_equal(vapply(panels, `[[`, "", "name"), c("Good", "Medium", "Poor"))
  p <- panels[[3]]
  expect_equal(vapply(p$series, `[[`, "", "name"), c("Kaplan-Meier", unname(labels)))
  expect_equal(vapply(p$series, \(s) isTRUE(s$step), TRUE), c(TRUE, FALSE, FALSE))
  expect_equal(p$format, "percent")
  expect_equal(c(p$x_text(5), p$x_text(1)), c("At 5 years", "At 1 year"))
  times <- seq(0, 10, length.out = 201)
  expect_equal(p$series[[2]]$x, times)
  expect_equal(p$series[[2]]$y, .pex_fit_survival_values(fits$weibull, 3L, times))
  poor <- bc[bc$group == "Poor", ]
  km <- .pex_kaplan_meier(poor$recyrs, poor$censrec)
  t5 <- times[101]
  pct <- \(v) .pex_readout_value(v, "percent")
  km_5 <- km$survival[max(which(km$time <= t5))]
  expect_equal(.pex_readout_text(panels, .pex_readout_position(p, 5.01)),
               paste0("Poor, at 5 years: Kaplan-Meier ", pct(km_5),
                      "; ", labels[["weibull"]], " ",
                      pct(.pex_fit_survival_values(fits$weibull, 3L, t5)), "; ",
                      labels[["lognormal"]], " ",
                      pct(.pex_fit_survival_values(fits$lognormal, 3L, t5))))
  p <- .pex_record_readout(function() plot(fits, max_time = 10, type = "hazard"))[[1]]
  expect_equal(p$series[[1]]$name, "Data (events / time at risk)")
  expect_true(p$series[[1]]$step)
  expect_equal(p$format, "number")
  log_log <- .pex_record_readout(function() plot(fits, type = "cloglog"))
  expect_length(log_log, 1)
  expect_equal(log_log[[1]]$log, c(x = TRUE, y = TRUE))
  expect_equal(vapply(log_log[[1]]$series, `[[`, "", "name"), c("Good", "Medium", "Poor"))
  expect_true(all(vapply(log_log[[1]]$series, \(s) isTRUE(s$step), TRUE)))
  one <- pex_fit_survival(bc, "recyrs", "censrec", "rfs", distributions = "weibull")
  p <- .pex_record_readout(function() plot(one, type = "cloglog"))[[1]]
  expect_equal(p$series[[1]]$name, "Cumulative hazard")
  expect_equal(p$x_text(2), "At 2 years")
})

test_that("pex_average_curves averages fitted curves with AIC weights (D253)", {
  skip_if_not_installed("flexsurv")
  fits <- pex_fit_survival(flexsurv::bc, "recyrs", "censrec", "rfs", group = "group",
                           distributions = c("weibull", "lognormal", "loglogistic"))
  avg <- pex_average_curves(fits)
  aic <- vapply(fits, \(x) x$statistics$aic, 0)
  w <- exp(-(aic - min(aic)) / 2)
  expect_equal(avg$weights$weight, unname(w / sum(w)))
  expect_false(anyDuplicated(avg$parameters$name) > 0)
  times <- c(0.5, 2, 6)
  each <- vapply(names(fits), \(d) .pex_fit_survival_values(fits[[d]], 2L, times),
                 numeric(3))
  expect_equal(.pex_fit_survival_values(avg, 2L, times), drop(each %*% (w / sum(w))))
  m <- pex_add_survival_fit(pex_example("cancer_psm"), avg)
  expect_true(all(avg$parameters$name %in% m$parameters$name))
  expect_identical(pex_average_curves(fits, c("weibull", "loglogistic"), c(1, 3))$weights$weight,
                   c(0.25, 0.75))
  expect_error(pex_average_curves(fits, "weibull"), "two or more")
  pdf(NULL)
  on.exit(grDevices::dev.off(), add = TRUE)
  expect_invisible(plot(fits, average = avg, max_time = 15))
  expect_invisible(plot(fits, average = avg, type = "hazard", max_time = 15))
})

test_that("pex_add_curve_scenarios adds a scenario of each curve alone (D254)", {
  skip_if_not_installed("flexsurv")
  fits <- pex_fit_survival(flexsurv::bc, "recyrs", "censrec", "pfs",
                           distributions = c("weibull", "lognormal", "gompertz"))
  best <- pex_average_curves(fits, weights = "best")
  aic <- vapply(fits, \(x) x$statistics$aic, 0)
  expect_identical(best$weights$weight, as.numeric(seq_along(aic) == which.min(aic)))
  expect_error(pex_add_curve_scenarios(pex_example("cancer_psm"), best),
               "add the curve with pex_add_survival_fit")
  m <- pex_add_curve_scenarios(pex_add_survival_fit(pex_example("cancer_psm"), best), best)
  sc <- m$scenarios[startsWith(m$scenarios$scenario, "pfs: "), ]
  expect_identical(length(unique(sc$scenario)), 2L)
  one <- sc[sc$scenario == unique(sc$scenario)[1L], ]
  expect_identical(sum(one$value == "1"), 1L)
  expect_identical(nrow(pex_validate(m)[grepl("Scenario", pex_validate(m)$section), ]), 0L)
})

test_that("pex_fit_piecewise fits constant hazards and pex_ph_test tests them (D269)", {
  expect_equal(surv_pwexp(3, c(0, 2), c(0.1, 0.3)), exp(-0.5))
  expect_equal(tp_pwexp(1, 2, c(0, 2), c(0.1, 0.3)), 1 - exp(-0.4))
  set.seed(4)
  d <- data.frame(time = c(rexp(150, 0.2), rexp(150, 0.1)), event = rbinom(300, 1, 0.9),
                  arm = rep(c("A", "B"), each = 150))
  fit <- pex_fit_piecewise(d, "time", "event", "os", cuts = c(2, 5), group = "arm")
  a <- d[d$arm == "A", ]
  expect_equal(fit$parameters$value[1], sum(a$event == 1 & a$time <= 2) / sum(pmin(a$time, 2)))
  m <- pex_add_survival_fit(pex_example("hiv"), fit)
  m$calculations <- rbind(m$calculations, data.frame(name = "s_os", description = "",
                                                     expression = fit$formulas$survival[1]))
  expect_false(any(pex_validate(m)$severity == "error"))
  expect_identical(fit$ph_test$df, 2L)
  expect_gte(fit$ph_test$statistic, 0)
})

test_that("pex_survival_report gives survival at chosen years and the mean (D272)", {
  set.seed(1)
  d <- data.frame(time = rexp(200, 0.2), event = 1)
  fits <- pex_fit_survival(d, "time", "event", "os", distributions = c("exponential", "weibull"))
  r <- pex_survival_report(fits, times = c(1, 5))
  tab <- attr(r, "table")
  ex <- tab[tab$distribution == fits$exponential$curve$label, ]
  rate <- fits$exponential$parameters$value[1]
  expect_equal(ex$survival_5, exp(-5 * rate), tolerance = 1e-6)
  expect_equal(ex$mean, 1 / rate, tolerance = 1e-3)
  expect_match(r, "Fit statistics")
  f <- tempfile(fileext = ".docx")
  pex_survival_report(fits, f)
  expect_gt(file.size(f), 1000)
})

test_that("pex_psm_to_stm fits the three moves and matches exponential life years (D293)", {
  set.seed(2)
  n <- 2000
  arm <- rep(c("A", "B"), each = n)
  lp <- ifelse(arm == "A", 0.5, 0.3)
  t_prog <- rexp(2 * n, lp)
  t_pre <- rexp(2 * n, 0.05)
  death <- ifelse(t_prog < t_pre, t_prog + rexp(2 * n, 0.4), t_pre)
  d <- data.frame(arm = arm, pfs_time = pmin(t_prog, t_pre, 30),
                  pfs_event = as.integer(pmin(t_prog, t_pre) <= 30),
                  os_time = pmin(death, 30), os_event = as.integer(death <= 30))
  m <- pex_psm_to_stm(d, "arm", "pfs_time", "pfs_event", "os_time", "os_event",
                      distribution = "exponential", cycle_length = 1 / 6, n_cycles = 240)
  r <- pex_run(m)
  truth <- c(A = 1 / 0.55 + (0.5 / 0.55) / 0.4, B = 1 / 0.35 + (0.3 / 0.35) / 0.4)
  expect_equal(r$summary$ly_undisc, unname(truth), tolerance = 0.06)
  cmp <- pex_compare_psm(r, r)
  expect_true(all(cmp$difference == 0))
})

test_that("pex_fit_survival adjusts for covariates as flexsurv does (D300)", {
  skip_if_not_installed("flexsurv")
  set.seed(30)
  n <- 400
  df <- data.frame(arm = rep(c("A", "B"), each = n / 2), age = round(rnorm(n, 62, 9)),
                   sex = sample(c("female", "male"), n, TRUE))
  rate <- 0.2 * exp(0.03 * (df$age - 62) + 0.4 * (df$sex == "male") - 0.5 * (df$arm == "B"))
  tt <- rweibull(n, 1.3, (1 / rate)^(1 / 1.3) / gamma(1 + 1 / 1.3))
  df$time <- pmin(tt, 6)
  df$event <- as.numeric(tt <= 6)
  fits <- pex_fit_survival(df, "time", "event", "os", group = "arm",
                           distributions = c("weibull", "lognormal", "spline_1"),
                           covariates = c("age", "sex"))
  tab <- attr(fits, "table")
  for (dist in c("weibull", "lognormal")) {
    fs <- flexsurv::flexsurvreg(survival::Surv(time, event) ~ arm + age + sex, data = df,
                                dist = dist)
    expect_equal(tab$log_likelihood[tab$distribution == dist], fs$loglik, tolerance = 1e-5)
    p <- fits[[dist]]$parameters
    expect_equal(p$value[p$name == "os_age"], unname(coef(fs)["age"]), tolerance = 1e-3)
  }
  sp <- flexsurv::flexsurvspline(survival::Surv(time, event) ~ arm + age + sex, data = df, k = 1)
  expect_equal(tab$log_likelihood[tab$distribution == "spline_1"], sp$loglik, tolerance = 1e-5)
  at <- pex_fit_survival(df, "time", "event", "os", distributions = "weibull",
                         covariates = "sex", at = list(sex = "male"))
  expect_match(at$weibull$formulas$survival, "os_sexmale", fixed = TRUE)
  expect_error(pex_fit_survival(df, "time", "event", "os", covariates = "sex",
                                at = list(sex = "other")), "one of its values")
})

test_that("pex_fit_survival keeps fits near external survival, and surv_blend blends (D301)", {
  set.seed(31)
  tt <- rweibull(300, 1.1, 4)
  df <- data.frame(time = pmin(tt, 3), event = as.numeric(tt <= 3))
  free <- pex_fit_survival(df, "time", "event", "os", distributions = "weibull")
  ext <- data.frame(time = 10, survival = 0.25, se = 0.01)
  held <- pex_fit_survival(df, "time", "event", "os", distributions = "weibull", external = ext)
  s10 <- \(f) .pex_fit_survival_values(f$weibull, 1L, 10)
  expect_true(abs(s10(held) - 0.25) < abs(s10(free) - 0.25))
  expect_true(abs(s10(held) - 0.25) < 0.03)
  expect_lt(attr(held, "table")$log_likelihood, attr(free, "table")$log_likelihood)
  expect_error(pex_fit_survival(df, "time", "event", "os", distributions = "spline_1",
                                external = ext), "spline curves take no external")
  s <- surv_blend(c(0.8, 0.5, 0.2), c(0.9, 0.6, 0.4), c(1, 5, 10), from = 2, to = 8)
  expect_equal(s, c(0.8, 0.5^0.5 * 0.6^0.5, 0.4))
  expect_equal(blend_weight(c(0, 5, 10), 2, 8, 2, 2), pbeta(c(0, 0.5, 1), 2, 2))
})

test_that("pex_fit_survival fits relative survival as flexsurv's bhazard (D302)", {
  skip_if_not_installed("flexsurv")
  set.seed(32)
  n <- 500
  u <- runif(n)
  t_pop <- log(1 - 0.09 / 0.01 * log(u)) / 0.09
  t_ex <- rweibull(n, 0.8, 3)
  tt <- pmin(t_pop, t_ex)
  df <- data.frame(time = pmin(tt, 8), event = as.numeric(tt <= 8))
  df$bh <- 0.01 * exp(0.09 * df$time)
  fits <- pex_fit_survival(df, "time", "event", "rs", distributions = "weibull",
                           background = "bh")
  fs <- flexsurv::flexsurvreg(survival::Surv(time, event) ~ 1, data = df, dist = "weibull",
                              bhazard = bh)
  expect_equal(attr(fits, "table")$log_likelihood, fs$loglik, tolerance = 1e-5)
  expect_equal(fits$weibull$parameters$value[1:2], unname(fs$res[, "est"]), tolerance = 1e-3)
  expect_true(isTRUE(fits$weibull$curve$relative))
  skip_if_not_installed("flexsurvcure")
  cure <- pex_fit_survival(df, "time", "event", "rs", distributions = "weibull",
                           background = "bh", cure = "mixture")
  flexsurvcure <- getExportedValue("flexsurvcure", "flexsurvcure")
  fc <- flexsurvcure(survival::Surv(time, event) ~ 1, data = df, dist = "weibull",
                     mixture = TRUE, bhazard = bh)
  expect_equal(attr(cure, "table")$log_likelihood, fc$loglik, tolerance = 1e-4)
})

test_that("pex_bootstrap_fit resamples patients for a curve's parameters (D303)", {
  set.seed(33)
  tt <- rweibull(300, 1.2, 4)
  df <- data.frame(time = pmin(tt, 5), event = as.numeric(tt <= 5),
                   arm = rep(c("A", "B"), 150))
  boot <- pex_bootstrap_fit(df, "time", "event", "os", "weibull", group = "arm", n_boot = 60)
  expect_equal(dim(boot$samples), c(60L, nrow(boot$curve$parameters)))
  ratio <- boot$table$sd_bootstrap / boot$table$se_normal
  expect_true(all(ratio > 0.6 & ratio < 1.6))
  m <- pex_add_survival_fit(pex_model(states = c("Alive", "Dead")), boot$curve)
  m <- pex_set_samples(m, boot$samples, "Bootstrap")
  drawn <- pex_sample_parameters(m, 20, seed = 1)
  expect_true(all(drawn[, "os_shape"] %in% boot$samples[, "os_shape"]))
  expect_identical(boot$samples, pex_bootstrap_fit(df, "time", "event", "os", "weibull",
                                                   group = "arm", n_boot = 60)$samples)
})

test_that("pex_rpsftm recovers the effect of a treatment the control arm switched to (D304)", {
  set.seed(34)
  n <- 800
  psi <- -0.5
  arm <- rep(c("new", "old"), each = n / 2)
  u <- rexp(n, 0.35)
  s <- runif(n, 0.5, 2)
  switch_on <- arm == "old" & runif(n) < 0.6
  t_true <- ifelse(arm == "new", u * exp(-psi),
                   ifelse(switch_on & u > s, s + (u - s) * exp(-psi), u))
  cens <- runif(n, 2, 5)
  df <- data.frame(arm = arm, time = pmin(t_true, cens), event = as.numeric(t_true <= cens),
                   cens = cens)
  df$on <- ifelse(df$arm == "new", df$time,
                  ifelse(switch_on & df$time > s, df$time - s, 0))
  fit <- pex_rpsftm(df, "time", "event", "arm", "new", "on", censor_time = "cens")
  expect_lt(abs(fit$psi - psi), 0.2)
  expect_true(fit$lower < psi && psi < fit$upper)
  old <- fit$data$arm == "old"
  expect_true(all(fit$data$adjusted_time[old] <= df$time[old] + 1e-12))
  expect_identical(fit$data$adjusted_time[!old], df$time[!old])
  skip_if_not_installed("survival")
  lr <- survival::survdiff(survival::Surv(time, event) ~ arm, data = df)
  expect_equal(.pex_logrank_z(df$time, df$event, df$arm == "new")^2, unname(lr$chisq),
               tolerance = 1e-8)
})

test_that("pex_fit_survival standardises curves over the people's covariates (L42)", {
  set.seed(2)
  n <- 400
  d <- data.frame(arm = rep(c("A", "B"), each = n / 2),
                  sex = sample(c("F", "M"), n, TRUE, c(0.3, 0.7)))
  t <- rweibull(n, 1.2, exp(log(5) + 0.4 * (d$arm == "B") - 0.5 * (d$sex == "M")))
  d$event <- t < 6
  d$years <- pmin(t, 6)
  fit <- function(...) {
    pex_fit_survival(d, "years", "event", group = "arm", distributions = "weibull",
                     covariates = "sex", name = "os", ...)[["weibull"]]
  }
  x <- fit(standardize = TRUE)
  ev <- function(x, f, t) {
    p <- stats::setNames(x$parameters$value, x$parameters$name)
    eval(str2lang(f), list2env(c(as.list(p), list(time = t)), parent = asNamespace("PExEasy")))
  }
  f_w <- fit(at = list(sex = "F"))
  m_w <- fit(at = list(sex = "M"))
  w <- mean(d$sex == "M")
  for (g in 1:2) {
    expect_equal(ev(x, x$formulas$survival[g], c(0.5, 3, 8)),
                 (1 - w) * ev(f_w, f_w$formulas$survival[g], c(0.5, 3, 8)) +
                   w * ev(m_w, m_w$formulas$survival[g], c(0.5, 3, 8)))
  }
  expect_identical(x$curve$standardized, 400L)
  expect_error(fit(standardize = TRUE, at = list(sex = "F")), "leave out 'at'")
})

test_that("spline knots can be placed at chosen times (item 134)", {
  skip_if_not_installed("flexsurv")
  f <- pex_fit_survival(flexsurv::bc, "recyrs", "censrec", "rfs",
                        distributions = "spline_2", knots = c(1.5, 4))
  expect_equal(f$spline_2$curve$knots[2:3], log(c(1.5, 4)))
  expect_error(pex_fit_survival(flexsurv::bc, "recyrs", "censrec", "rfs",
                                distributions = "spline_1", knots = c(1.5, 4)),
               "has 1 internal knot")
  expect_error(pex_fit_survival(flexsurv::bc, "recyrs", "censrec", "rfs",
                                distributions = "weibull", knots = 2), "spline curves")
  expect_error(pex_fit_survival(flexsurv::bc, "recyrs", "censrec", "rfs",
                                distributions = "spline_1", knots = 100), "between")
})

test_that("weights and delayed entry give flexsurv's likelihood (item 122)", {
  skip_if_not_installed("flexsurv")
  set.seed(11)
  d <- data.frame(t = rweibull(300, 1.3, 5), arm = rep(c("A", "B"), each = 150))
  d$cens <- runif(300, 2, 12)
  d$status <- as.integer(d$t <= d$cens)
  d$time <- pmin(d$t, d$cens)
  d$entry <- runif(300, 0, 1)
  d <- d[d$entry < d$time, ]
  d$w <- runif(nrow(d), 0.2, 2)
  for (dist in c("weibull", "lognormal")) {
    fs <- flexsurv::flexsurvreg(survival::Surv(entry, time, status) ~ arm, data = d, dist = dist,
                                weights = w)
    px <- pex_fit_survival(d, "time", "status", "os", group = "arm", distributions = dist,
                           weights = "w", entry = "entry")[[dist]]
    expect_equal(px$statistics$log_likelihood, fs$loglik, tolerance = 1e-6)
  }
  sp <- flexsurv::flexsurvspline(survival::Surv(time, status) ~ arm, data = d, k = 1, weights = w)
  px <- pex_fit_survival(d, "time", "status", "os", group = "arm", distributions = "spline_1",
                         weights = "w")$spline_1
  expect_equal(px$statistics$log_likelihood, sp$loglik, tolerance = 1e-6)
  expect_equal(px$curve$knots, unname(sp$knots), tolerance = 1e-10)
  d1 <- transform(d, w = 1)
  robust <- pex_fit_survival(d1, "time", "status", "os", distributions = "weibull",
                             weights = "w")$weibull
  plain <- pex_fit_survival(d1, "time", "status", "os", distributions = "weibull")$weibull
  expect_equal(robust$parameters$value, plain$parameters$value, tolerance = 1e-6)
  expect_false(isTRUE(all.equal(robust$parameters$se, plain$parameters$se)))
  expect_error(pex_fit_survival(transform(d, entry = time), "time", "status", "os",
                                entry = "entry"), "not before")
  expect_error(pex_fit_survival(transform(d, w = -1), "time", "status", "os", weights = "w"),
               "at least 0")
})

test_that("the generalised F is fitted as flexsurv fits it (item 141)", {
  skip_if_not_installed("flexsurv")
  set.seed(5)
  x <- flexsurv::rgenf(600, 1.2, 0.6, 0.4, 1.5)
  g <- rep(c("a", "b"), each = 300)
  x[g == "b"] <- x[g == "b"] * 1.6
  cens <- runif(600, 1, 25)
  d <- data.frame(time = pmin(x, cens), event = as.integer(x <= cens), g = g)
  fs <- flexsurv::flexsurvreg(survival::Surv(time, event) ~ g, data = d, dist = "genf")
  px <- pex_fit_survival(d, "time", "event", "os", group = "g", distributions = "genf")$genf
  expect_equal(px$statistics$log_likelihood, fs$loglik, tolerance = 1e-6)
  expect_equal(px$parameters$value, unname(fs$res[, "est"]), tolerance = 1e-3)
  expect_false("genf" %in% names(pex_fit_survival(d, "time", "event", "os")))
  bc <- pex_fit_survival(flexsurv::bc, "recyrs", "censrec", "rfs", group = "group",
                         distributions = "genf")
  expect_match(attr(bc, "table")$note, "generalised gamma")
})

test_that("on_shape puts the group or covariates on the shape as flexsurv's anc (E19)", {
  skip_if_not_installed("flexsurv")
  bc <- flexsurv::bc
  px <- pex_fit_survival(bc, "recyrs", "censrec", "rfs", group = "group",
                         distributions = c("weibull", "lognormal", "gengamma"), on_shape = "group")
  anc <- list(weibull = list(shape = ~group), lnorm = list(sdlog = ~group),
              gengamma = list(sigma = ~group))
  for (i in seq_along(anc)) {
    fs <- flexsurv::flexsurvreg(survival::Surv(recyrs, censrec) ~ group, anc = anc[[i]],
                                data = bc, dist = names(anc)[i])
    expect_equal(px[[c("weibull", "lognormal", "gengamma")[i]]]$statistics$log_likelihood,
                 fs$loglik, tolerance = 1e-6)
  }
  expect_true("rfs_shape_groupPoor" %in% px$weibull$parameters$name)
  set.seed(1)
  bc$age <- round(rnorm(nrow(bc), 60, 8))
  px <- pex_fit_survival(bc, "recyrs", "censrec", "rfs", distributions = "weibull",
                         covariates = "group", on_shape = "age")$weibull
  fs <- flexsurv::flexsurvreg(survival::Surv(recyrs, censrec) ~ group, anc = list(shape = ~age),
                              data = bc, dist = "weibull")
  expect_equal(px$statistics$log_likelihood, fs$loglik, tolerance = 1e-6)
  expect_equal(log(px$parameters$value[1L]), unname(fs$res.t["shape", "est"]), tolerance = 1e-4)
  expect_error(pex_fit_survival(bc, "recyrs", "censrec", "rfs", group = "group",
                                distributions = "spline_1", on_shape = "group"), "gamma0 only")
})

test_that("cure fractions take other links and covariates as flexsurvcure's (E16)", {
  skip_if_not_installed("flexsurvcure")
  set.seed(3)
  n <- 800
  x <- rnorm(n)
  arm <- rep(c("A", "B"), each = n / 2)
  cured <- runif(n) < stats::plogis(-0.5 + 0.8 * x + 0.5 * (arm == "B"))
  tt <- ifelse(cured, Inf, rweibull(n, 1.3, 2 * ifelse(arm == "B", 1.4, 1)))
  cens <- runif(n, 3, 10)
  d <- data.frame(time = pmin(tt, cens), event = as.integer(tt <= cens), x = x, arm = arm)
  flexsurvcure <- getExportedValue("flexsurvcure", "flexsurvcure")
  for (link in c("logistic", "probit")) {
    px <- pex_fit_survival(d, "time", "event", "os", group = "arm", distributions = "weibull",
                           cure = "mixture", cure_covariates = "x", link = link)$weibull
    fc <- flexsurvcure(survival::Surv(time, event) ~ arm + x, data = d, dist = "weibull",
                       link = link, anc = list(scale = ~arm), mixture = TRUE)
    expect_equal(px$statistics$log_likelihood, fc$loglik, tolerance = 1e-6)
  }
  expect_equal(px$parameters$name[1L], "os_probit_theta")
  expect_equal(px$parameters$value[1L], unname(fc$res.t["theta", "est"]), tolerance = 1e-4)
  px <- pex_fit_survival(d, "time", "event", "os", group = "arm", distributions = "weibull",
                         cure = "non_mixture", cure_covariates = "x")$weibull
  fc <- flexsurvcure(survival::Surv(time, event) ~ arm + x, data = d, dist = "weibull",
                     anc = list(scale = ~arm), mixture = FALSE)
  expect_equal(px$statistics$log_likelihood, fc$loglik, tolerance = 1e-6)
  expect_error(pex_fit_survival(d, "time", "event", "os", link = "probit"), "choose a cure model")
  expect_error(pex_fit_survival(d, "time", "event", "os", cure_covariates = "x"),
               "choose a cure model")
  expect_error(pex_fit_survival(d, "time", "event", "os", cure = "mixture", link = "logit"),
               "'link' must be")
})

test_that("fixed holds estimates and start gives starting values (E24)", {
  skip_if_not_installed("flexsurv")
  bc <- flexsurv::bc
  px <- pex_fit_survival(bc, "recyrs", "censrec", "rfs", group = "group",
                         distributions = "weibull", fixed = list(shape = 1.2))
  fs <- flexsurv::flexsurvreg(survival::Surv(recyrs, censrec) ~ group, data = bc,
                              dist = "weibull", inits = c(1.2, 5, 0, 0), fixedpars = 1)
  expect_equal(px$weibull$statistics$log_likelihood, fs$loglik, tolerance = 1e-6)
  expect_equal(summary(px)$parameters, 3)
  expect_equal(px$weibull$parameters$dist[1L], "fixed")
  expect_equal(px$weibull$parameters$value[1L], 1.2)
  started <- pex_fit_survival(bc, "recyrs", "censrec", "rfs", group = "group",
                              distributions = "weibull", start = list(shape = 2, scale = 3))
  plain <- pex_fit_survival(bc, "recyrs", "censrec", "rfs", group = "group",
                            distributions = "weibull")
  expect_equal(started$weibull$parameters$value, plain$weibull$parameters$value, tolerance = 1e-5)
  expect_error(pex_fit_survival(bc, "recyrs", "censrec", "rfs", distributions = "weibull",
                                fixed = list(sdlog = 1)), "not an estimate of the weibull")
  expect_error(pex_fit_survival(bc, "recyrs", "censrec", "rfs", distributions = "weibull",
                                fixed = list(shape = -1)), "above 0")
  expect_error(pex_fit_survival(bc, "recyrs", "censrec", "rfs", distributions = "weibull",
                                covariates = "group", fixed = list(scale = 5)),
               "while covariates act on it")
  expect_error(pex_fit_survival(bc, "recyrs", "censrec", "rfs", distributions = "weibull",
                                fixed = list(1)), "named list")
})

test_that("interval-censored events give flexsurv's likelihood (E21)", {
  skip_if_not_installed("flexsurv")
  ic <- flexsurv::bc
  ev <- which(ic$censrec == 1)
  ic$lo <- ic$recyrs
  ic$hi <- NA
  ic$lo[ev] <- floor(ic$recyrs[ev])
  ic$hi[ev] <- ic$lo[ev] + 1
  px <- pex_fit_survival(ic, "lo", "censrec", "rfs", group = "group",
                         distributions = c("weibull", "lognormal"), time_upper = "hi")
  ic$R <- ifelse(ic$censrec == 1, ic$hi, Inf)
  for (dist in c("weibull", "lognormal")) {
    fs <- flexsurv::flexsurvreg(survival::Surv(lo, R, type = "interval2") ~ group, data = ic,
                                dist = c(weibull = "weibull", lognormal = "lnorm")[[dist]])
    expect_equal(px[[dist]]$statistics$log_likelihood, fs$loglik, tolerance = 1e-6)
  }
  expect_error(pex_fit_survival(transform(ic, hi = lo - 0.5), "lo", "censrec", "rfs",
                                time_upper = "hi"), "is not after")
  expect_error(pex_fit_survival(transform(ic, recyrs = 0), "recyrs", "censrec", "rfs"),
               "above 0")
  expect_error(pex_fit_survival(ic, "lo", "censrec", "rfs", distributions = "spline_1",
                                time_upper = "hi"), "interval-censored")
})

test_that("right-truncated data give flexsurv's likelihood (item 211)", {
  skip_if_not_installed("flexsurv")
  set.seed(3)
  tt <- rweibull(2000, 1.5, 4)
  rr <- runif(2000, 0.5, 8)
  d <- data.frame(time = tt, status = 1, trunc = rr)[tt <= rr, ]
  px <- pex_fit_survival(d, "time", "status", "w", distributions = "weibull",
                         truncation = "trunc")
  fs <- flexsurv::flexsurvreg(survival::Surv(time, status) ~ 1, data = d, dist = "weibull",
                              rtrunc = d$trunc)
  expect_equal(px$weibull$statistics$log_likelihood, fs$loglik, tolerance = 1e-6)
  expect_error(pex_fit_survival(transform(d, trunc = time / 2), "time", "status", "w",
                                truncation = "trunc"), "before")
  expect_error(pex_fit_survival(d, "time", "status", "w", distributions = "spline_1",
                                truncation = "trunc"), "right-truncated")
})

test_that("poly-Weibull curves add two Weibull hazards (item 209)", {
  set.seed(11)
  t1 <- rweibull(3000, 0.5, 30)
  t2 <- rweibull(3000, 4, 6)
  cens <- runif(3000, 2, 10)
  d <- data.frame(time = pmin(t1, t2, cens), status = as.integer(pmin(t1, t2) <= cens))
  f <- pex_fit_survival(d, "time", "status", "pw", distributions = c("weibull", "polyweibull"))
  p <- f$polyweibull$parameters
  expect_equal(p$name, paste0("pw_", c("shape1", "scale1", "shape2", "scale2")))
  expect_equal(p$value[c(1, 3, 4)], c(0.5, 4, 6), tolerance = 0.1)
  expect_lt(f$polyweibull$statistics$aic, f$weibull$statistics$aic)
  expect_equal(f$polyweibull$formulas$survival,
               "surv_polyweibull(time, pw_shape1, pw_scale1, pw_shape2, pw_scale2)")
  d$arm <- rep(c("A", "B"), 1500)
  g <- pex_fit_survival(d, "time", "status", "pw", group = "arm",
                        distributions = c("weibull", "polyweibull"))
  expect_match(summary(g)$note[summary(g)$distribution == "polyweibull"], "no 'group'")
})

test_that("a distribution of one's own fits as the built-in one it writes out (item 210)", {
  skip_if_not_installed("flexsurv")
  own <- pex_survival_distribution("own_weibull", "(t / b)^a", start = c(a = 1, b = 5),
                                   location = "b")
  f <- pex_fit_survival(flexsurv::bc, "recyrs", "censrec", "rfs", group = "group",
                        distributions = "weibull", custom = own)
  expect_equal(f$own_weibull$statistics$log_likelihood, f$weibull$statistics$log_likelihood,
               tolerance = 1e-8)
  expect_equal(f$own_weibull$parameters$value, f$weibull$parameters$value, tolerance = 1e-5)
  expect_equal(f$own_weibull$parameters$se, f$weibull$parameters$se, tolerance = 1e-4)
  numeric_d <- pex_survival_distribution("own_ll", "log(1 + pmax(t, 0)^a / b)",
                                         start = c(a = 1.2, b = 20))
  expect_true(is.na(numeric_d$hazard))
  g <- pex_fit_survival(flexsurv::bc, "recyrs", "censrec", "rfs", distributions = NULL,
                        custom = numeric_d)
  expect_named(g, "own_ll")
  expect_error(pex_survival_distribution("weibull", "(t / b)^a", c(a = 1, b = 5)), "has")
  expect_error(pex_survival_distribution("x", "(t / b)^a", c(a = 1, t = 5)), "cannot name")
  expect_error(pex_survival_distribution("x", "system(t)", c(a = 1)), "not allowed")
})

test_that("Bayesian fits give posterior draws that become a set of samples (item 147)", {
  skip_if_not_installed("flexsurv")
  f <- pex_fit_survival(flexsurv::bc, "recyrs", "censrec", "rfs", distributions = "weibull",
                        bayes = list(draws = 1000, burn = 500))
  mle <- pex_fit_survival(flexsurv::bc, "recyrs", "censrec", "rfs", distributions = "weibull")
  w <- f$weibull
  expect_equal(w$parameters$value, mle$weibull$parameters$value, tolerance = 0.03)
  expect_equal(dim(w$bayes$chains), c(1000L, 2L, 2L))
  expect_named(w$samples, c("rfs_shape", "rfs_scale"))
  expect_true(all(c("dic", "rhat", "ess") %in% names(summary(f))))
  expect_lt(max(pex_mcmc_diagnostics(w)$rhat), 1.1)
  m <- pex_add_survival_fit(pex_example("hiv"), w)
  expect_equal(m$parameters$dist[m$parameters$name %in% c("rfs_shape", "rfs_scale")],
               c("samples", "samples"))
  expect_error(pex_fit_survival(transform(flexsurv::bc, w = 1), "recyrs", "censrec", "rfs",
                                weights = "w", bayes = TRUE), "no 'weights'")
  expect_error(pex_fit_survival(flexsurv::bc, "recyrs", "censrec", "rfs",
                                bayes = list(draw = 10)), "not a setting")
})

test_that("pex_add_curve_scenarios adds every combination of several averages (item 167)", {
  skip_if_not_installed("flexsurv")
  f1 <- pex_fit_survival(flexsurv::bc, "recyrs", "censrec", "pfs",
                         distributions = c("weibull", "lognormal"))
  f2 <- pex_fit_survival(flexsurv::bc, "recyrs", "censrec", "os",
                         distributions = c("weibull", "lognormal", "gompertz"))
  b1 <- pex_average_curves(f1, weights = "best")
  b2 <- pex_average_curves(f2, weights = "best")
  m <- pex_add_survival_fit(pex_add_survival_fit(pex_example("cancer_psm"), b1), b2)
  m <- pex_add_curve_scenarios(m, b1, b2)
  added <- setdiff(unique(m$scenarios$scenario), pex_example("cancer_psm")$scenarios$scenario)
  expect_length(added, 5)
  expect_true("pfs: Weibull; os: Gompertz" %in% added)
  one <- m$scenarios[m$scenarios$scenario == "pfs: Weibull; os: Gompertz", ]
  expect_equal(sum(as.numeric(one$value)), 2)
})

test_that("pex_bootstrap_fit refits several endpoints on the same resamples (item 179)", {
  set.seed(1)
  n <- 150
  pfs <- rweibull(n, 1.2, 3)
  os <- pfs + rweibull(n, 1.1, 2)
  d <- data.frame(pfs = pmin(pfs, 5), pfs_e = as.numeric(pfs <= 5), os = pmin(os, 5),
                  os_e = as.numeric(os <= 5))
  b <- pex_bootstrap_fit(d, "pfs", "pfs_e", "pfs", "weibull", n_boot = 20,
                         also = list(list(time = "os", event = "os_e", name = "os",
                                          distribution = "weibull")))
  expect_equal(colnames(b$samples), c("pfs_shape", "pfs_scale", "os_shape", "os_scale"))
  expect_length(b$curves, 2L)
  expect_error(pex_bootstrap_fit(d, "pfs", "pfs_e", "pfs", "weibull", n_boot = 5,
                                 also = list(list(time = "os"))), "time, event, name")
})

test_that("pex_rpsftm() gives an end of its interval outside the search as NA on its side (D417)", {
  set.seed(3)
  n <- 400
  d <- data.frame(arm = rep(c("control", "new"), each = n / 2))
  t_true <- stats::rexp(n, ifelse(d$arm == "new", 0.5, 0.8))
  d$time <- pmin(t_true, 4)
  d$event <- as.numeric(t_true <= 4)
  d$on <- ifelse(d$arm == "new", d$time, pmax(d$time - 1, 0) * (stats::runif(n) < 0.4))
  full <- pex_rpsftm(d, "time", "event", "arm", "new", "on", interval = c(-3, 3))
  cut <- pex_rpsftm(d, "time", "event", "arm", "new", "on",
                    interval = c(full$psi - 0.6 * (full$psi - full$lower), full$upper + 0.5))
  expect_true(is.na(cut$lower))
  expect_equal(cut$upper, full$upper, tolerance = 1e-6)
  expect_output(print(cut), "interval below")
})
