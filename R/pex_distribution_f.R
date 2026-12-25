# A parameter's distribution from what is known about it (D256) ------------------

# The distributions the calculator makes: those of the PSA but the fixed and
# Dirichlet ones.
.pex_calc_dists <- c("normal", "lognormal", "beta", "gamma", "truncnormal", "truncgamma",
                     "trunclognormal", "uniform", "triangular", "pert")

#' A parameter's distribution from what is known about it
#'
#' Makes the distribution of a parameter for the probabilistic analysis from
#' what a source reports about it, in PExEasy's terms (`value`, `se`, `min`
#' and `max` of [pex_model()]'s parameters), with its mean, its standard
#' deviation and the quantiles the PSA would draw (D256). `plot()` draws it
#' and [pex_set_distribution()] gives it to a parameter of a model.
#'
#' Give one of these:
#' * `value` and `se`, as a model's parameters take them: for a lognormal
#'   distribution its median and the standard error of its log;
#' * `mean` and `sd`, the mean and standard deviation on the parameter's own
#'   scale (a lognormal's are turned into its median and the standard
#'   deviation of its log, so its value, the base case, is its median);
#' * `lower` and `upper`, a confidence interval at `level`, with `value`
#'   (needed for a beta or gamma distribution, whose standard error is then
#'   fitted to both limits as [pex_se_from_ci()] does; otherwise the middle
#'   of the interval, on the log scale for a lognormal);
#' * `median`, `q1` and `q3`, the median and quartiles (a beta or gamma
#'   distribution is fitted to the three by least squares);
#' * `events` with `n` people (a beta distribution of the share, Beta(events,
#'   n - events)) or with a `time` at risk (a gamma distribution of the rate,
#'   Gamma(events, time)); with a `prior`, a beta or gamma distribution made
#'   by this function, the prior updated with them (D259): Beta(a + events,
#'   b + n - events) or Gamma(k + events, r + time);
#' * for a uniform distribution `min` and `max`, and for a triangular or
#'   beta-PERT distribution also `value`, its most likely value.
#'
#' A truncated normal, gamma or lognormal distribution takes any of the first
#' four, as the distribution it cuts does, and is cut at `min`, `max` or both
#' (D329).
#'
#' @param dist The distribution: `"normal"`, `"lognormal"`, `"beta"`,
#'   `"gamma"`, `"truncnormal"`, `"truncgamma"`, `"trunclognormal"`,
#'   `"uniform"`, `"triangular"` or `"pert"`.
#' @param value,se The value (the base case) and the standard error.
#' @param mean,sd The mean and the standard deviation.
#' @param lower,upper,level The limits of a confidence interval and its
#'   level, 0.95 by default.
#' @param median,q1,q3 The median and the first and third quartiles.
#' @param events,n,time A number of events out of `n` people or in a `time`
#'   at risk.
#' @param prior A beta or gamma `pex_distribution` that the events update.
#' @param min,max The smallest and largest values.
#'
#' @return An object of class `pex_distribution`: a list with `dist`,
#'   `value`, `se`, `min` and `max` (as a model's parameters take them, `NA`
#'   where they are not used), `from` (what it was made from), `mean`, `sd`,
#'   `quantiles` (2.5%, 25%, 50%, 75% and 97.5%) and `note` (a remark, or
#'   `""`).
#' @seealso [pex_set_distribution()], [pex_se_from_ci()]
#' @export
#'
#' @examples
#' d <- pex_distribution("beta", events = 12, n = 100)
#' d
#' plot(d)
#' pex_distribution("lognormal", value = 0.402, lower = 0.186, upper = 0.868)
#' pex_distribution("gamma", median = 1200, q1 = 900, q3 = 1700)
pex_distribution <- function(dist, value = NULL, se = NULL, mean = NULL, sd = NULL,
                             lower = NULL, upper = NULL, level = 0.95, median = NULL,
                             q1 = NULL, q3 = NULL, events = NULL, n = NULL, time = NULL,
                             min = NULL, max = NULL, prior = NULL) {
  refuse <- function(...) stop("pex_distribution(): ", ..., call. = FALSE)
  if (!is.character(dist) || length(dist) != 1L || !dist %in% .pex_calc_dists) {
    refuse("'dist' must be one of ", paste(.pex_q(.pex_calc_dists), collapse = ", "), ".")
  }
  one <- function(x, what) {
    if (is.null(x)) return(NULL)
    if (!is.numeric(x) || length(x) != 1L || !is.finite(x)) {
      refuse("'", what, "' must be one number.")
    }
    x
  }
  value <- one(value, "value")
  se <- one(se, "se")
  mean <- one(mean, "mean")
  sd <- one(sd, "sd")
  lower <- one(lower, "lower")
  upper <- one(upper, "upper")
  level <- one(level, "level")
  median <- one(median, "median")
  q1 <- one(q1, "q1")
  q3 <- one(q3, "q3")
  events <- one(events, "events")
  n <- one(n, "n")
  time <- one(time, "time")
  min <- one(min, "min")
  max <- one(max, "max")
  given <- function(...) !any(vapply(list(...), is.null, TRUE))
  note <- ""
  lo <- hi <- NA_real_
  # A truncated distribution's value and standard error are those of the one
  # it cuts (D209, D329).
  cut <- dist %in% c("truncnormal", "truncgamma", "trunclognormal")
  kind <- if (cut) sub("^trunc", "", dist) else dist
  if (dist %in% c("uniform", "triangular", "pert")) {
    if (!given(min, max)) refuse("a ", dist, " distribution needs 'min' and 'max'.")
    if (!(min < max)) refuse("'min' must be below 'max'.")
    if (is.null(value)) {
      if (dist != "uniform") {
        refuse("a ", dist, " distribution needs 'value', its most likely value.")
      }
      value <- (min + max) / 2
    }
    if (value < min || value > max) refuse("'value' must be between 'min' and 'max'.")
    from <- if (dist == "uniform") "a minimum and a maximum" else
      "a minimum, a most likely value and a maximum"
    se <- NA_real_
    lo <- min
    hi <- max
  } else {
    if (given(lower, upper)) {
      if (!(level > 0 && level < 1)) refuse("'level' must be between 0 and 1, such as 0.95.")
      if (!(lower < upper)) refuse("'lower' must be below 'upper'.")
      if (kind == "lognormal" && lower <= 0) refuse("a lognormal interval needs limits above 0.")
      if (is.null(value)) {
        if (kind %in% c("beta", "gamma")) {
          refuse("a ", kind, " distribution from an interval needs 'value', the estimate ",
                 "the interval is around.")
        }
        value <- if (kind == "lognormal") sqrt(lower * upper) else (lower + upper) / 2
      }
      if (value <= lower || value >= upper) refuse("'value' must be inside the interval.")
      fitted <- kind %in% c("beta", "gamma")
      se <- tryCatch(
        pex_se_from_ci(lower, upper, kind, level,
                       value = if (fitted) value),
        error = function(e) refuse(sub("^pex_se_from_ci\\(\\): ", "", conditionMessage(e))))
      from <- paste0("a ", format(100 * level), "% interval")
    } else if (given(median, q1, q3)) {
      if (!(q1 < median && median < q3)) {
        refuse("'q1', 'median' and 'q3' must be in increasing order.")
      }
      z <- 2 * stats::qnorm(0.75)
      if (kind == "normal") {
        value <- median
        se <- (q3 - q1) / z
      } else if (kind == "lognormal") {
        if (q1 <= 0) refuse("a lognormal distribution needs quartiles above 0.")
        value <- median
        se <- (log(q3) - log(q1)) / z
      } else {
        fit <- .pex_dist_fit_quartiles(kind, q1, median, q3)
        value <- fit$value
        se <- fit$se
        note <- fit$note
      }
      from <- "a median and quartiles"
    } else if (!is.null(prior) && given(events) && (given(n) || given(time))) {
      post <- .pex_dist_update(prior, kind, events, n, time)
      value <- post$value
      se <- post$se
      from <- post$from
    } else if (given(events) && (given(n) || given(time))) {
      if (kind == "beta" && given(n)) {
        if (!(events > 0 && events < n)) refuse("'events' must be above 0 and below 'n'.")
        value <- events / n
        se <- sqrt(value * (1 - value) / (n + 1))
        from <- "events out of a number of people"
      } else if (kind == "gamma" && given(time)) {
        if (!(events > 0 && time > 0)) refuse("'events' and 'time' must be above 0.")
        value <- events / time
        se <- sqrt(events) / time
        from <- "events in a time at risk"
      } else {
        refuse("events give a beta distribution (out of 'n' people) or a gamma distribution ",
               "(in a 'time' at risk).")
      }
    } else if (given(mean, sd)) {
      if (kind == "lognormal") {
        if (mean <= 0) refuse("a lognormal distribution needs a mean above 0.")
        cv2 <- (sd / mean)^2
        value <- mean / sqrt(1 + cv2)
        se <- sqrt(log1p(cv2))
        note <- paste0("PExEasy takes a lognormal's median as its value: the base case is ",
                       format(signif(value, 4)), ", below the mean ", format(signif(mean, 4)),
                       "; a gamma distribution keeps the mean.")
      } else {
        value <- mean
        se <- sd
      }
      from <- "a mean and a standard deviation"
    } else if (given(value, se)) {
      from <- "its value and standard error"
    } else {
      refuse("give 'value' and 'se', 'mean' and 'sd', an interval ('lower' and 'upper'), ",
             "quartiles ('median', 'q1' and 'q3'), or 'events' with 'n' or 'time'.")
    }
    if (!(se > 0)) refuse("the standard error must be above 0.")
    if (kind %in% c("lognormal", "gamma") && !(value > 0)) {
      refuse("a ", kind, " distribution needs a value above 0.")
    }
    if (kind == "beta") {
      if (!(value > 0 && value < 1)) refuse("a beta distribution needs a value between 0 and 1.")
      if (se^2 >= value * (1 - value)) {
        refuse("a beta distribution with mean ", format(signif(value, 4)),
               " needs a standard error below ", format(signif(sqrt(value * (1 - value)), 3)),
               ".")
      }
    }
    if (cut) {
      lo <- if (is.null(min)) NA_real_ else min
      hi <- if (is.null(max)) NA_real_ else max
      if (!is.na(lo) && !is.na(hi) && !(lo < hi)) refuse("'min' must be below 'max'.")
      if ((!is.na(lo) && value < lo) || (!is.na(hi) && value > hi)) {
        refuse("'value' must be between 'min' and 'max'.")
      }
    }
  }
  par <- list(dist = dist, value = value, se = se, min = lo, max = hi)
  moments <- .pex_dist_moments(par)
  q <- .pex_quantile(par, c(0.025, 0.25, 0.5, 0.75, 0.975))
  structure(c(par, list(from = from, mean = moments[[1L]], sd = moments[[2L]],
                        quantiles = stats::setNames(q, c("2.5%", "25%", "50%", "75%", "97.5%")),
                        note = note)),
            class = "pex_distribution")
}

# A beta prior updated with `events` out of `n` people, or a gamma prior with
# `events` in a `time` at risk (D259): the conjugate posterior's mean and
# standard error, from the prior's shapes by its mean and standard error.
.pex_dist_update <- function(prior, dist, events, n, time) {
  refuse <- function(...) stop("pex_distribution(): ", ..., call. = FALSE)
  if (!inherits(prior, "pex_distribution") || !prior$dist %in% c("beta", "gamma") ||
      prior$dist != dist) {
    refuse("'prior' must be a ", dist, " distribution made by pex_distribution(), and ",
           "only beta and gamma priors can be updated.")
  }
  v <- prior$value
  s2 <- prior$se^2
  if (dist == "beta") {
    if (is.null(n) || !(events >= 0 && events <= n)) {
      refuse("a beta prior is updated with 'events' out of 'n' people, from 0 to 'n'.")
    }
    k <- v * (1 - v) / s2 - 1
    a <- v * k + events
    b <- (1 - v) * k + n - events
    list(value = a / (a + b), se = sqrt(a * b / ((a + b)^2 * (a + b + 1))),
         from = "a prior updated with events out of a number of people")
  } else {
    if (is.null(time) || !(events >= 0 && time > 0)) {
      refuse("a gamma prior is updated with 'events' (0 or more) in a 'time' above 0.")
    }
    shape <- v^2 / s2 + events
    rate <- v / s2 + time
    list(value = shape / rate, se = sqrt(shape) / rate,
         from = "a prior updated with events in a time at risk")
  }
}

# A beta or gamma distribution whose quartiles are closest to `q1`, `med` and
# `q3` (least squares, relative to the interquartile range): its mean and
# standard error, and a note when the fit misses a quartile by more than a
# twentieth of that range.
.pex_dist_fit_quartiles <- function(dist, q1, med, q3) {
  target <- c(q1, med, q3)
  p <- c(0.25, 0.5, 0.75)
  iqr <- q3 - q1
  sd0 <- iqr / (2 * stats::qnorm(0.75))
  if (dist == "beta") {
    if (q1 <= 0 || q3 >= 1) {
      stop("pex_distribution(): a beta distribution needs quartiles between 0 and 1.",
           call. = FALSE)
    }
    k0 <- max(med * (1 - med) / sd0^2 - 1, 0.5)
    quant <- \(th) stats::qbeta(p, stats::plogis(th[1L]) * exp(th[2L]),
                                (1 - stats::plogis(th[1L])) * exp(th[2L]))
    start <- c(stats::qlogis(med), log(k0))
  } else {
    if (q1 <= 0) {
      stop("pex_distribution(): a gamma distribution needs quartiles above 0.", call. = FALSE)
    }
    quant <- \(th) stats::qgamma(p, exp(th[1L]), exp(th[2L]))
    start <- c(log(med^2 / sd0^2), log(med / sd0^2))
  }
  loss <- function(th) {
    q <- suppressWarnings(quant(th))
    if (any(!is.finite(q))) return(1e10)
    sum(((q - target) / iqr)^2)
  }
  th <- stats::optim(start, loss, control = list(reltol = 1e-12, maxit = 2000))$par
  fitted <- quant(th)
  if (dist == "beta") {
    m <- stats::plogis(th[1L])
    k <- exp(th[2L])
    value <- m
    se <- sqrt(m * (1 - m) / (k + 1))
  } else {
    value <- exp(th[1L]) / exp(th[2L])
    se <- sqrt(exp(th[1L])) / exp(th[2L])
  }
  note <- if (max(abs(fitted - target)) > iqr / 20) {
    paste0("No ", dist, " distribution has these quartiles; the closest has quartiles ",
           paste(format(signif(fitted, 4)), collapse = ", "), ".")
  } else {
    ""
  }
  list(value = value, se = se, note = note)
}

# The mean and standard deviation of a parameter's distribution (`par` as
# .pex_quantile() takes it): closed forms, and for a truncated normal the
# moments of many evenly spaced quantiles.
.pex_dist_moments <- function(par) {
  v <- par$value
  s <- par$se
  a <- par$min
  b <- par$max
  switch(par$dist,
         normal = , beta = , gamma = list(v, s),
         lognormal = {
           m <- exp(log(v) + s^2 / 2)
           list(m, m * sqrt(expm1(s^2)))
         },
         uniform = list((a + b) / 2, (b - a) / sqrt(12)),
         triangular = list((a + v + b) / 3,
                           sqrt((a^2 + b^2 + v^2 - a * b - a * v - b * v) / 18)),
         pert = {
           al <- 1 + 4 * (v - a) / (b - a)
           be <- 1 + 4 * (b - v) / (b - a)
           list((a + 4 * v + b) / 6,
                (b - a) * sqrt(al * be / ((al + be)^2 * (al + be + 1))))
         },
         {
           x <- .pex_quantile(par, (seq_len(20000L) - 0.5) / 20000)
           list(base::mean(x), stats::sd(x))
         })
}

.pex_dist_labels <- c(normal = "Normal", lognormal = "Lognormal", beta = "Beta",
                      gamma = "Gamma", truncnormal = "Truncated normal",
                      truncgamma = "Truncated gamma", trunclognormal = "Truncated lognormal",
                      uniform = "Uniform", triangular = "Triangular", pert = "Beta-PERT")

# One sentence on a distribution: what it is, its value and mean, and the
# range of the middle 95% of its draws.
.pex_dist_sentence <- function(x) {
  f <- \(v) format(signif(v, 4), big.mark = ",")
  q <- x$quantiles
  paste0(.pex_dist_labels[[x$dist]], " distribution from ", x$from, ": value (the base case) ",
         f(x$value), if (is.finite(x$se)) paste0(", standard error ", f(x$se),
                                                 if (x$dist == "lognormal") " on the log scale"),
         "; mean ", f(x$mean), ", standard deviation ", f(x$sd),
         "; 95% of the PSA's draws between ", f(q[["2.5%"]]), " and ", f(q[["97.5%"]]), ".")
}

#' @rdname pex_distribution
#' @param x A `pex_distribution` object.
#' @param ... Not used.
#' @export
print.pex_distribution <- function(x, ...) {
  cat(strwrap(.pex_dist_sentence(x), width = 78), sep = "\n")
  if (nzchar(x$note)) cat(strwrap(x$note, width = 78), sep = "\n")
  invisible(x)
}

#' @rdname pex_distribution
#' @export
plot.pex_distribution <- function(x, ...) {
  par <- x[c("dist", "value", "se", "min", "max")]
  u <- seq(0.0005, 0.9995, length.out = 801L)
  q <- .pex_quantile(par, u)
  # The density from the PSA's own quantiles: the change in probability over
  # the change in value between neighbouring quantiles.
  xs <- (q[-1L] + q[-length(q)]) / 2
  dens <- diff(u) / pmax(diff(q), .Machine$double.eps * pmax(1, abs(xs)))
  keep <- is.finite(dens)
  xs <- xs[keep]
  # Relative to its peak: the height of a density has no meaning of its own.
  dens <- dens[keep] / max(dens[keep])
  show_mean <- abs(x$mean - x$value) > 0.002 * diff(range(q))
  labels <- c("Density", "Middle 95% of draws", "Base case", if (show_mean) "Mean")
  lg <- .pex_legend_grid(labels)
  op <- .pex_par(c(4 + 1.2 * lg$nrow, 4.5, 2.5, 1))
  on.exit(graphics::par(op))
  .pex_frame(range(q), c(0, 1.05), paste(.pex_dist_labels[[x$dist]], "distribution"), "Value",
             "Density (peak = 1)")
  mid <- xs >= x$quantiles[["2.5%"]] & xs <= x$quantiles[["97.5%"]]
  graphics::polygon(c(xs[mid][1L], xs[mid], xs[mid][sum(mid)]), c(0, dens[mid], 0),
                    col = grDevices::adjustcolor(.pex_palette()[1L], alpha.f = 0.15), border = NA)
  graphics::lines(xs, dens, col = .pex_palette()[1L], lwd = 2)
  graphics::abline(v = x$value, col = .pex_ink[["primary"]], lwd = 1.5)
  if (show_mean) graphics::abline(v = x$mean, col = .pex_ink[["primary"]], lty = 2, lwd = 1.5)
  k <- seq_along(labels)
  .pex_legend(legend = labels, ncol = lg$ncol,
              col = c(.pex_palette()[1L], grDevices::adjustcolor(.pex_palette()[1L], alpha.f = 0.3),
                      .pex_ink[["primary"]], .pex_ink[["primary"]])[k],
              lty = c(1, NA, 1, 2)[k], pch = c(NA, 15, NA, NA)[k], pt.cex = 2,
              lwd = c(2, NA, 1.5, 1.5)[k])
  .pex_readout_panel(list(list(name = "Density", x = xs, y = dens)),
                     \(v) paste("At", format(signif(v, 4), big.mark = ",")), "number")
  invisible(x)
}

#' Give a parameter a distribution
#'
#' Sets the distribution of a parameter of a model from [pex_distribution()]:
#' its `dist`, `value`, `se`, `min` and `max`, leaving its name,
#' description, source and one-way range as they are.
#'
#' @param model A `pex_model`.
#' @param parameter The name of one of its parameters.
#' @param distribution A `pex_distribution` object.
#'
#' @return The model with the parameter's distribution set.
#' @seealso [pex_distribution()]
#' @export
#'
#' @examples
#' m <- pex_set_distribution(pex_example("hiv"), "rr_comb",
#'                           pex_distribution("lognormal", value = 0.509,
#'                                            lower = 0.365, upper = 0.71))
#' m$parameters[m$parameters$name == "rr_comb", ]
pex_set_distribution <- function(model, parameter, distribution) {
  model <- .pex_read_model(model, "pex_set_distribution")
  if (!inherits(distribution, "pex_distribution")) {
    stop("pex_set_distribution(): 'distribution' must be made by pex_distribution().",
         call. = FALSE)
  }
  j <- if (is.character(parameter) && length(parameter) == 1L) {
    match(parameter, model$parameters$name)
  } else {
    NA_integer_
  }
  if (is.na(j)) {
    stop("pex_set_distribution(): the model has no parameter ", .pex_q(parameter[1L]), ".",
         call. = FALSE)
  }
  x <- unclass(model)
  for (col in c("dist", "value", "se", "min", "max")) x$parameters[[col]][j] <- distribution[[col]]
  .pex_as_model(x)
}

# Expert elicitation (D260) ------------------------------------------------------

# The distribution of family `dist` whose quantiles at probabilities `p` are
# closest to the values `v` (least squares, relative to their range): in the
# parameters' terms, its value and standard error. A normal or lognormal is a
# straight line of the values (or their logs) on the normal quantiles of `p`.
.pex_dist_fit_quantiles <- function(dist, p, v) {
  refuse <- function(...) stop("pex_elicit(): ", ..., call. = FALSE)
  o <- order(p)
  p <- p[o]
  v <- v[o]
  span <- diff(range(v))
  if (length(unique(p)) < 2L || !(span > 0)) {
    refuse("each expert needs two or more judgments with different probabilities and values.")
  }
  if (is.unsorted(v)) refuse("the values must rise with the probabilities.")
  if (dist %in% c("normal", "lognormal")) {
    if (dist == "lognormal" && any(v <= 0)) refuse("a lognormal distribution needs values above 0.")
    y <- if (dist == "lognormal") log(v) else v
    cf <- stats::lm.fit(cbind(1, stats::qnorm(p)), y)$coefficients
    if (!(cf[[2L]] > 0)) refuse("the values must rise with the probabilities.")
    return(list(value = if (dist == "lognormal") exp(cf[[1L]]) else cf[[1L]], se = cf[[2L]]))
  }
  mid <- stats::approx(p, v, 0.5, rule = 2)$y
  sd0 <- span / max(diff(range(stats::qnorm(p))), 0.5)
  if (dist == "beta") {
    if (any(v <= 0 | v >= 1)) refuse("a beta distribution needs values between 0 and 1.")
    k0 <- max(mid * (1 - mid) / sd0^2 - 1, 0.5)
    quant <- \(th) stats::qbeta(p, stats::plogis(th[1L]) * exp(th[2L]),
                                (1 - stats::plogis(th[1L])) * exp(th[2L]))
    start <- c(stats::qlogis(mid), log(k0))
  } else {
    if (any(v <= 0)) refuse("a gamma distribution needs values above 0.")
    quant <- \(th) stats::qgamma(p, exp(th[1L]), exp(th[2L]))
    start <- c(log(mid^2 / sd0^2), log(mid / sd0^2))
  }
  loss <- function(th) {
    q <- suppressWarnings(quant(th))
    if (any(!is.finite(q))) return(1e10)
    sum(((q - v) / span)^2)
  }
  th <- stats::optim(start, loss, control = list(reltol = 1e-12, maxit = 4000))$par
  if (dist == "beta") {
    m <- stats::plogis(th[1L])
    list(value = m, se = sqrt(m * (1 - m) / (exp(th[2L]) + 1)))
  } else {
    list(value = exp(th[1L] - th[2L]), se = sqrt(exp(th[1L])) / exp(th[2L]))
  }
}

# The distribution function of a parameter's distribution (normal, lognormal,
# beta or gamma, as .pex_quantile() takes it).
.pex_dist_cdf <- function(par, x) {
  v <- par$value
  s <- par$se
  switch(par$dist,
         normal = stats::pnorm(x, v, s),
         lognormal = stats::plnorm(x, log(v), s),
         beta = {
           k <- v * (1 - v) / s^2 - 1
           stats::pbeta(x, v * k, (1 - v) * k)
         },
         gamma = stats::pgamma(x, v^2 / s^2, v / s^2))
}

#' Pool experts' judgments into a distribution
#'
#' Fits a distribution to each expert's judgments, pools the experts with a
#' linear opinion pool (each with the same weight, unless `weights` are given)
#' and fits one distribution of the same family to the pool, for the
#' probabilistic analysis (D260), as the Sheffield Elicitation Framework
#' (SHELF) does with its quantile method. Each judgment is a value that the
#' expert believes the parameter is below with the given probability, such as
#' a median (0.5) and the 5th and 95th percentiles. Chips placed in bins
#' (the roulette method) are read as the same: each bin's upper edge with the
#' share of the expert's chips at or below it (edges with none or all of the
#' chips left out).
#'
#' @param judgments A data frame with a row per judgment: `expert`,
#'   `probability` (between 0 and 1) and `value`; two or more per expert. Or,
#'   for chips in bins, a row per bin: `expert`, `upper` (the bin's upper edge)
#'   and `chips`.
#' @param dist The family: `"normal"`, `"lognormal"`, `"beta"` or `"gamma"`.
#' @param weights Optional weights of the experts, in the order they first
#'   appear (made to add up to 1).
#'
#' @return An object of class `pex_elicitation`: `experts` (each expert's
#'   fitted `value` and `se`, in the parameters' terms), `pooled` (the
#'   `pex_distribution` fitted to the pool, which [pex_set_distribution()]
#'   gives to a parameter), `quantiles` (the pool's quantiles it was fitted
#'   to), `dist`, `weights` and `judgments`.
#' @seealso [pex_distribution()], [pex_set_distribution()]
#' @references Oakley JE, O'Hagan A (2019). SHELF: the Sheffield Elicitation
#'   Framework (version 4). School of Mathematics and Statistics, University
#'   of Sheffield.
#' @export
#'
#' @examples
#' j <- data.frame(expert = rep(c("A", "B"), each = 3),
#'                 probability = rep(c(0.05, 0.5, 0.95), 2),
#'                 value = c(0.10, 0.20, 0.35, 0.15, 0.30, 0.45))
#' e <- pex_elicit(j, "beta")
#' e
#' plot(e)
pex_elicit <- function(judgments, dist = "beta", weights = NULL) {
  refuse <- function(...) stop("pex_elicit(): ", ..., call. = FALSE)
  if (is.data.frame(judgments) && all(c("expert", "upper", "chips") %in% names(judgments))) {
    judgments <- .pex_chips_to_judgments(judgments)
  }
  cols <- c("expert", "probability", "value")
  if (!is.data.frame(judgments) || !all(cols %in% names(judgments))) {
    refuse("'judgments' must be a data frame with columns expert, probability and value ",
           "(or expert, upper and chips).")
  }
  if (!is.character(dist) || length(dist) != 1L ||
      !dist %in% c("normal", "lognormal", "beta", "gamma")) {
    refuse("'dist' must be \"normal\", \"lognormal\", \"beta\" or \"gamma\".")
  }
  ex <- as.character(judgments$expert)
  p <- judgments$probability
  v <- judgments$value
  if (!is.numeric(p) || !is.numeric(v) || anyNA(ex) || any(!is.finite(p) | !is.finite(v)) ||
      any(p <= 0 | p >= 1)) {
    refuse("each judgment needs an expert, a probability between 0 and 1 and a value.")
  }
  experts <- unique(ex)
  w <- if (is.null(weights)) rep(1, length(experts)) else weights
  if (!is.numeric(w) || length(w) != length(experts) || any(!is.finite(w) | w < 0) ||
      sum(w) <= 0) {
    refuse("'weights' must be a number of at least 0 for each expert, not all 0.")
  }
  w <- w / sum(w)
  fits <- lapply(experts, function(e) {
    k <- ex == e
    c(list(dist = dist, min = NA_real_, max = NA_real_), .pex_dist_fit_quantiles(dist, p[k], v[k]))
  })
  # The pool's quantiles: where the weighted sum of the experts' distribution
  # functions reaches each probability.
  probs <- c(0.05, 0.25, 0.5, 0.75, 0.95)
  pool_cdf <- function(x) sum(w * vapply(fits, \(f) .pex_dist_cdf(f, x), numeric(1)))
  ends <- range(unlist(lapply(fits, \(f) .pex_quantile(f, c(1e-4, 1 - 1e-4)))))
  q <- vapply(probs, function(pr) {
    stats::uniroot(\(x) pool_cdf(x) - pr, ends, tol = 1e-10 * max(1, abs(ends)))$root
  }, numeric(1))
  fit <- .pex_dist_fit_quantiles(dist, probs, q)
  pooled <- pex_distribution(dist, value = fit$value, se = fit$se)
  pooled$from <- paste0("the pooled judgments of ", length(experts),
                        if (length(experts) == 1L) " expert" else " experts")
  structure(list(experts = data.frame(expert = experts, weight = w,
                                      value = vapply(fits, `[[`, 0, "value"),
                                      se = vapply(fits, `[[`, 0, "se"), stringsAsFactors = FALSE),
                 pooled = pooled, quantiles = stats::setNames(q, paste0(100 * probs, "%")),
                 dist = dist, weights = w, judgments = judgments),
            class = "pex_elicitation")
}

# Chips in bins (the roulette method) as judgments: at each bin's upper edge,
# the share of the expert's chips at or below it, between 0 and 1 only.
.pex_chips_to_judgments <- function(bins) {
  chips <- bins$chips
  if (!is.numeric(chips) || !is.numeric(bins$upper) || any(!is.finite(chips) | chips < 0) ||
      any(!is.finite(bins$upper))) {
    stop("pex_elicit(): each bin needs an upper edge and a number of chips of at least 0.",
         call. = FALSE)
  }
  ex <- as.character(bins$expert)
  out <- lapply(unique(ex), function(e) {
    k <- which(ex == e)
    k <- k[order(bins$upper[k])]
    p <- cumsum(chips[k]) / sum(chips[k])
    keep <- p > 0 & p < 1 - 1e-12
    data.frame(expert = rep(e, sum(keep)), probability = p[keep], value = bins$upper[k][keep],
               stringsAsFactors = FALSE)
  })
  do.call(rbind, out)
}

#' @rdname pex_elicit
#' @param x A `pex_elicitation` object.
#' @param ... Not used.
#' @export
print.pex_elicitation <- function(x, ...) {
  f <- \(v) format(signif(v, 4), big.mark = ",")
  e <- x$experts
  cat("Experts' ", .pex_dist_labels[[x$dist]], " distributions (value, standard error):\n",
      sep = "")
  cat(paste0("  ", e$expert, ": ", f(e$value), ", ", f(e$se), collapse = "\n"), "\n", sep = "")
  print(x$pooled)
  invisible(x)
}

#' @rdname pex_elicit
#' @export
plot.pex_elicitation <- function(x, ...) {
  fits <- lapply(seq_len(nrow(x$experts)), function(i) {
    list(dist = x$dist, value = x$experts$value[i], se = x$experts$se[i], min = NA_real_,
         max = NA_real_)
  })
  pooled <- x$pooled[c("dist", "value", "se", "min", "max")]
  lims <- range(unlist(lapply(c(fits, list(pooled)), \(f) .pex_quantile(f, c(0.002, 0.998)))))
  xs <- seq(lims[1L], lims[2L], length.out = 400L)
  dens <- function(f) {
    cdf <- .pex_dist_cdf(f, xs)
    c(diff(cdf) / diff(xs), NA)
  }
  ys <- lapply(fits, dens)
  mix <- Reduce(`+`, Map(`*`, ys, x$weights))
  fitted <- dens(pooled)
  top <- max(unlist(ys), mix, fitted, na.rm = TRUE)
  labels <- c(x$experts$expert, "Pool of the experts", "Distribution for the PSA")
  lg <- .pex_legend_grid(labels)
  op <- .pex_par(c(4 + 1.2 * lg$nrow, 4.5, 2.5, 1))
  on.exit(graphics::par(op))
  .pex_frame(lims, c(0, 1.05), "Experts' judgments", "Value", "Density (peak = 1)")
  k <- seq_along(fits)
  for (i in k) graphics::lines(xs, ys[[i]] / top, col = .pex_series_col(i + 1L), lwd = 1.5)
  graphics::lines(xs, mix / top, col = .pex_ink[["primary"]], lwd = 2)
  graphics::lines(xs, fitted / top, col = .pex_palette()[1L], lwd = 2.5, lty = 2)
  .pex_legend(legend = labels, ncol = lg$ncol,
              col = c(.pex_series_col(k + 1L), .pex_ink[["primary"]], .pex_palette()[1L]),
              lty = c(rep(1, length(k)), 1, 2), lwd = c(rep(1.5, length(k)), 2, 2.5))
  ok <- is.finite(mix)
  .pex_readout_panel(list(list(name = "Pool of the experts", x = xs[ok], y = mix[ok] / top),
                          list(name = "Distribution for the PSA", x = xs[ok],
                               y = fitted[ok] / top)),
                     \(v) paste("At", format(signif(v, 4), big.mark = ",")), "number")
  invisible(x)
}
