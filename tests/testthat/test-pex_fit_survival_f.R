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

test_that("pex_fit_survival fits mixture and non-mixture cure models as flexsurvcure does", {
  bc <- flexsurv::bc
  # flexsurvcure 1.3.3 at reltol = 1e-14, with the group on theta and on the
  # location (anc), refitted from PEx Easy's estimates: theta, the base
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
