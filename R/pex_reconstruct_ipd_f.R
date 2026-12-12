# Patient data rebuilt from published Kaplan-Meier curves (Guyot et al. 2012)

#' Patient data from a published Kaplan-Meier curve
#'
#' Rebuilds the time of each person's event or censoring from a published
#' Kaplan-Meier curve with the algorithm of Guyot et al. (2012), the usual
#' way to fit survival curves to a trial whose patient data are not
#' published. It takes the points read off the curve with a digitizer, the
#' numbers at risk printed under it and, if published, the total number of
#' events. The rebuilt data can then be fitted with [pex_fit_survival()] like
#' patient data from the trial (NICE DSU TSD 14).
#'
#' The points are first cleaned as Guyot et al. ask their users to do by
#' hand. They are put in order of time, with the higher survival first at
#' equal times, and a reading above an earlier one is lowered to it, with a
#' warning, since a Kaplan-Meier curve never rises. The point (0, 1) is added
#' if missing, and a point is added at each time with a number at risk, with
#' the survival of the curve's step at that time.
#'
#' Between two times with a number at risk, the algorithm looks for the
#' number of people censored that, spread evenly over the interval, makes
#' the events read off the curve leave the published number at risk at its
#' end. After the last time with a number at risk, people are censored at
#' the average rate before it; with a total of events, this censoring is
#' changed until the events add up to the total. Events are at the points'
#' times and censored people half way between two points; the people still
#' at risk after the last point are censored at its time.
#'
#' The counts at each point are those of the authors' published R code
#' wherever that code finishes with valid numbers (see the validation
#' article). Where it does not, `pex_reconstruct_ipd()` keeps the events at 0
#' or more, with none once the rebuilt curve is at 0. It redoes without
#' censoring an interval that would end with fewer than 0 people at risk,
#' and censors no one in a last interval of one point. The censoring rate is
#' measured up to the last time at risk when every point before that time is
#' at time 0. When the events at the last time at risk already pass the
#' total, there are no events or censoring after it, as the code does when
#' the events before that time pass the total. A search for a number
#' censored that would repeat itself, or that runs 1,000 times, keeps the
#' number that comes nearest.
#'
#' The more points, the closer the rebuilt data: read both ends of each drop
#' where the figure allows. A rebuilt number at risk lower than the
#' published one, with a warning, means that the curve drops more than the
#' numbers at risk allow, often because of a misread point.
#'
#' @param curve A data frame with the columns `time` and `survival`: the
#'   points read off the curve, in any order. Survival is a proportion (from 0
#'   to 1); a point at time 0 must have survival 1.
#' @param at_risk A data frame with the columns `time` and `n`: the numbers at
#'   risk printed under the curve, with times increasing from 0 and in the
#'   unit of the curve's times. Or one number, the people at the start, when
#'   no others are published. Numbers at risk after the curve's last time are
#'   not used.
#' @param events The total number of events, if published, or `NULL`.
#'
#' @return A data frame with a row per person: the `time` of the event or
#'   censoring, in the unit of the curve, and `event` (1 for the event, 0 for
#'   censored), in order of time with events first at equal times. Two
#'   attributes show how the data were built:
#'   \describe{
#'     \item{`points`}{A data frame with a row per cleaned point: its `time`
#'       and `survival`, the people `at_risk` there, the `events` at it, the
#'       people `censored` between it and the next point, and `rebuilt`, the
#'       Kaplan-Meier estimate of the rebuilt data at its time.}
#'     \item{`at_risk`}{A data frame with the `published` and `rebuilt`
#'       number at risk at each `time` used.}
#'   }
#' @seealso [pex_fit_survival()] to fit curves to the rebuilt data.
#' @references
#' Guyot P, Ades AE, Ouwens MJNM, Welton NJ. Enhanced secondary analysis of
#' survival data: reconstructing the data from published Kaplan-Meier
#' survival curves. *BMC Medical Research Methodology*. 2012;12:9.
#' \doi{10.1186/1471-2288-12-9}
#'
#' Latimer N. *NICE DSU Technical Support Document 14: survival analysis for
#' economic evaluations alongside clinical trials - extrapolation with
#' patient-level data*. 2011 (updated 2013).
#' @export
#'
#' @examples
#' # Points read off a curve of overall survival, in months: both ends of
#' # each drop
#' curve <- data.frame(
#'   time = c(3, 3, 7, 7, 10, 10, 15, 15, 21, 21, 26, 26, 30),
#'   survival = c(1, 0.94, 0.94, 0.85, 0.85, 0.79, 0.79, 0.68, 0.68, 0.58,
#'                0.58, 0.52, 0.52)
#' )
#' at_risk <- data.frame(time = c(0, 6, 12, 18, 24),
#'                       n = c(120, 107, 89, 75, 61))
#' ipd <- pex_reconstruct_ipd(curve, at_risk, events = 53)
#' attr(ipd, "at_risk")
#' head(attr(ipd, "points"))
#' fits <- pex_fit_survival(ipd, "time", "event", "os", unit = "months",
#'                          distributions = c("weibull", "lognormal"))
#' plot(fits, max_time = 60)
pex_reconstruct_ipd <- function(curve, at_risk, events = NULL) {
  refuse <- function(...) stop("pex_reconstruct_ipd(): ", ..., call. = FALSE)
  num <- function(x) format(x, big.mark = ",", scientific = FALSE, trim = TRUE)
  numbers <- function(table, x, column, label) {
    v <- x[[column]]
    if (!is.numeric(v)) {
      refuse("the column ", .pex_q(column), " of ", .pex_q(table), " must hold numbers.")
    }
    if (anyNA(v)) refuse("row ", which(is.na(v))[1L], " of ", .pex_q(table), " has no ", label, ".")
    if (any(is.infinite(v))) {
      refuse("row ", which(is.infinite(v))[1L], " of ", .pex_q(table), " has an infinite ", label, ".")
    }
    as.numeric(v)
  }

  if (!is.data.frame(curve) || !all(c("time", "survival") %in% names(curve))) {
    refuse("'curve' must be a data frame with the columns 'time' and 'survival'.")
  }
  time <- numbers("curve", curve, "time", "time")
  survival <- numbers("curve", curve, "survival", "survival")
  bad <- which(time < 0)
  if (length(bad) > 0L) {
    refuse("times in 'curve' must be 0 or more: row ", bad[1L], " has ", num(time[bad[1L]]), ".")
  }
  bad <- which(survival < 0 | survival > 1)
  if (length(bad) > 0L) {
    refuse("survival in 'curve' must be from 0 to 1",
           if (max(survival) > 1) " (divide percentages by 100)", ": row ", bad[1L], " has ",
           num(survival[bad[1L]]), ".")
  }
  bad <- which(time == 0 & survival < 1)
  if (length(bad) > 0L) {
    refuse("a Kaplan-Meier curve starts at 1, so a point at time 0 must have survival 1: row ",
           bad[1L], " has ", num(survival[bad[1L]]), ".")
  }
  if (!any(time > 0)) refuse("'curve' needs at least one point after time 0.")

  if (is.numeric(at_risk) && length(at_risk) == 1L) at_risk <- data.frame(time = 0, n = at_risk)
  if (!is.data.frame(at_risk) || !all(c("time", "n") %in% names(at_risk))) {
    refuse("'at_risk' must be a data frame with the columns 'time' and 'n', or one number: ",
           "the people at the start.")
  }
  if (nrow(at_risk) == 0L) refuse("'at_risk' has no rows.")
  risk_time <- numbers("at_risk", at_risk, "time", "time")
  n <- numbers("at_risk", at_risk, "n", "number at risk")
  if (risk_time[1L] != 0) refuse("the first number at risk must be at time 0: the people at the start.")
  bad <- which(diff(risk_time) <= 0) + 1L
  if (length(bad) > 0L) {
    refuse("times in 'at_risk' must increase: row ", bad[1L], " has ", num(risk_time[bad[1L]]),
           " after ", num(risk_time[bad[1L] - 1L]), ".")
  }
  bad <- which(n != round(n) | n < 0)
  if (length(bad) > 0L) {
    refuse("numbers at risk must be whole numbers of 0 or more: row ", bad[1L], " has ",
           num(n[bad[1L]]), ".")
  }
  bad <- which(diff(n) > 0) + 1L
  if (length(bad) > 0L) {
    refuse("numbers at risk cannot increase: row ", bad[1L], " has ", num(n[bad[1L]]), " after ",
           num(n[bad[1L] - 1L]), ".")
  }
  if (n[1L] < 1) refuse("the number at risk at the start must be at least 1.")
  if (!is.null(events) && (!is.numeric(events) || length(events) != 1L || !is.finite(events) ||
                           events != round(events) || events < 0 || events > n[1L])) {
    refuse("'events' must be one whole number from 0 to the ", num(n[1L]),
           " people at the start, or NULL.")
  }

  o <- order(time, -survival)
  time <- time[o]
  survival <- survival[o]
  rise <- survival - cummin(survival)
  if (any(rise > 0)) {
    k <- sum(rise > 0)
    warning("pex_reconstruct_ipd(): ", k,
            if (k == 1L) {
              " survival reading was above an earlier one and was lowered to it (by "
            } else {
              " survival readings were above an earlier one and were lowered to it (by up to "
            },
            num(signif(max(rise), 3)), "), since a Kaplan-Meier curve never rises.", call. = FALSE)
    survival <- cummin(survival)
  }
  if (time[1L] > 0) {
    time <- c(0, time)
    survival <- c(1, survival)
  }

  end <- time[length(time)]
  after <- risk_time > end
  shown <- after & n > 0
  if (any(shown)) {
    warning("pex_reconstruct_ipd(): numbers at risk after the curve's last time (", num(end),
            ") are not used: ",
            paste(num(n[shown]), "at time", num(risk_time[shown]), collapse = ", "), ".",
            call. = FALSE)
  }
  risk_time <- risk_time[!after]
  n <- n[!after]
  missing <- risk_time[!risk_time %in% time]
  if (length(missing) > 0L) {
    step <- survival[findInterval(missing, time)]
    time <- c(time, missing)
    survival <- c(survival, step)
    o <- order(time, -survival)
    time <- time[o]
    survival <- survival[o]
  }
  lower <- match(risk_time, time)
  upper <- c(lower[-1L] - 1L, length(time))

  fit <- .pex_guyot(time, survival, lower, upper, n, events)

  last <- length(time)
  n_events <- sum(fit$events)
  n_censored <- sum(fit$censored[-last])
  rest <- n[1L] - n_events - n_censored
  t <- c(rep(time, fit$events), rep((time[-last] + time[-1L]) / 2, fit$censored[-last]),
         rep(time[last], rest))
  e <- rep(c(1L, 0L, 0L), c(n_events, n_censored, rest))
  o <- order(t, -e)
  out <- data.frame(time = t[o], event = e[o])
  km <- .pex_kaplan_meier(out$time, out$event)
  attr(out, "points") <- data.frame(
    time = time, survival = survival, at_risk = fit$at_risk, events = fit$events,
    censored = fit$censored, rebuilt = c(1, km$survival)[findInterval(time, km$time) + 1L]
  )
  attr(out, "at_risk") <- data.frame(time = risk_time, published = n, rebuilt = fit$n_risk)

  differ <- fit$n_risk != n
  if (any(differ)) {
    warning("pex_reconstruct_ipd(): the rebuilt numbers at risk differ from those published: ",
            paste(num(fit$n_risk[differ]), "instead of", num(n[differ]), "at time",
                  num(risk_time[differ]), collapse = ", "), ".", call. = FALSE)
  }
  if (!is.null(events) && n_events != events) {
    warning("pex_reconstruct_ipd(): the rebuilt data have ", num(n_events),
            if (n_events == 1) " event" else " events", ", not the ", num(events), " given.",
            call. = FALSE)
  }
  out
}

# Guyot et al.'s algorithm on cleaned points, as the authors' R code (survHE's
# digitise()) computes it, in the same order of operations, with the guards
# of pex_reconstruct_ipd()'s help. lower and upper are the first and last
# point of each interval that starts at a time with a number at risk, n_risk
# the published numbers. Returns the people at risk at each point, the events
# at it and the people censored between it and the next, and the numbers at
# risk as rebuilt.
.pex_guyot <- function(time, survival, lower, upper, n_risk, events = NULL) {
  n_int <- length(n_risk)
  d <- censored <- at_risk <- numeric(length(time))
  km <- 1
  # The people censored in each interval as the code keeps them, for the
  # censoring rate after the last time at risk.
  kept <- numeric(n_int)

  # `count` censored times spread evenly from time[from] to time[to], counted
  # by the points from:to with hist(), as the code does.
  spread <- function(count, from, to) {
    if (count == 0) return(numeric(to - from))
    if (time[to] == time[from]) return(c(count, numeric(to - from - 1L)))
    times <- time[from] + seq_len(count) * (time[to] - time[from]) / (count + 1)
    graphics::hist(times, breaks = time[from:to], plot = FALSE)$counts
  }
  # The events at the points k, which start with n_start people at risk,
  # given the people censored after each; the estimate km changes only at a
  # point with events. In the last interval, no more people are censored at a
  # point than are left.
  pass <- function(k, n_start, km, cens, last = FALSE) {
    m <- length(k)
    dk <- numeric(m)
    n <- c(n_start, numeric(m))
    for (j in seq_len(m)) {
      if (km > 0) {
        dj <- round(n[j] * (1 - (survival[k[j]] / km)))
        if (dj > 0) {
          dk[j] <- dj
          km <- km * (1 - (dj / n[j]))
        }
      }
      n[j + 1L] <- n[j] - dk[j] - cens[j]
      if (last && n[j + 1L] < 0) {
        cens[j] <- n[j] - dk[j]
        n[j + 1L] <- 0
      }
    }
    list(d = dk, censored = cens, n = n, km = km)
  }
  keep <- function(k, p) {
    d[k] <<- p$d
    censored[k] <<- p$censored
    at_risk[k] <<- p$n[seq_along(k)]
  }

  for (i in seq_len(n_int - 1L)) {
    k <- lower[i]:upper[i]
    end <- length(k) + 1L
    target <- n_risk[i + 1L]
    run <- function(count) {
      p <- pass(k, n_risk[i], km, spread(count, lower[i], lower[i + 1L]))
      p$gap <- p$n[end] - target
      p
    }
    first <- if (survival[lower[i]] > 0) {
      round(n_risk[i] * survival[lower[i + 1L]] / survival[lower[i]] - target)
    } else {
      -target
    }
    p <- .pex_guyot_search(first, run, next_count = TRUE)
    if (p$n[end] < 0) p <- c(run(0), count = 0)
    kept[i] <- p$count + p$gap
    n_risk[i + 1L] <- p$n[end]
    keep(k, p)
    km <- p$km
  }

  i <- n_int
  k <- lower[i]:upper[i]
  m <- length(k)
  run <- function(count) {
    cens <- if (m == 1L) 0 else c(spread(count, lower[i], upper[i]), 0)
    pass(k, n_risk[i], km, cens, last = TRUE)
  }
  first <- 0
  if (n_int > 1L && m > 1L) {
    span <- time[upper[i - 1L]] - time[1L]
    if (span == 0) span <- time[lower[i]] - time[1L]
    first <- min(round(sum(kept[-i]) * (time[upper[i]] - time[lower[i]]) / span), n_risk[i])
  }
  p <- run(max(first, 0))
  if (!is.null(events)) {
    before <- sum(d[seq_len(lower[i] - 1L)])
    # The events at the interval's first point do not depend on the censoring.
    if ((n_int > 1L && before >= events) || before + p$d[1L] > events) {
      p <- list(d = numeric(m), censored = numeric(m), n = rep(n_risk[i], m + 1L))
    } else {
      total <- function(count) {
        p <- run(count)
        p$gap <- before + sum(p$d) - events
        p
      }
      p <- .pex_guyot_search(first, total, next_count = FALSE)
    }
  }
  keep(k, p)
  list(at_risk = at_risk, events = d, censored = censored, n_risk = n_risk)
}

# Guyot's search for a number censored. run(count) returns a list whose `gap`
# is above 0 when more people should be censored and below 0 when fewer; the
# next count is count + gap, and a count below 0 is 0. Below the target, the
# code stops when the next count would be 0 or less (intervals, next_count =
# TRUE) or once the count is 0 (the total of events). A search that would
# repeat a count, which the code would do for ever, or that has run
# max_passes times keeps the result nearest its target (the smaller count at
# a tie). Returns run()'s list with the count added.
.pex_guyot_search <- function(count, run, next_count, max_passes = 1000L) {
  tried <- numeric(0)
  best <- NULL
  repeat {
    count <- max(count, 0)
    result <- run(count)
    result$count <- count
    gap <- result$gap
    if (gap == 0 || (gap < 0 && (if (next_count) count + gap else count) <= 0)) return(result)
    if (is.null(best) || abs(gap) < abs(best$gap) ||
        (abs(gap) == abs(best$gap) && count < best$count)) {
      best <- result
    }
    tried <- c(tried, count)
    count <- max(count + gap, 0)
    if (count %in% tried || length(tried) >= max_passes) return(best)
  }
}
