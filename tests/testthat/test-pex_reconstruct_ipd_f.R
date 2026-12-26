# Guyot et al. (2012), Table 1: the points read off the radiotherapy arm of
# their example (locoregional control in the Bonner trial), 0 to 10 months.
guyot_table1 <- data.frame(
  time = c(0, 0.18, 0.42, 0.91, 1.39, 1.88, 2.6, 2.85, 3.33, 3.34, 3.58, 3.83, 4.07, 4.56, 4.8,
           5.29, 5.54, 5.78, 6.02, 6.51, 6.75, 7.73, 7.97, 8.21, 8.46, 8.7, 8.7, 8.95, 9.43, 9.92,
           10),
  survival = c(1, 0.994, 0.989, 0.979, 0.974, 0.969, 0.964, 0.959, 0.933, 0.923, 0.901, 0.865,
               0.85, 0.828, 0.817, 0.777, 0.767, 0.759, 0.749, 0.716, 0.711, 0.671, 0.661, 0.651,
               0.638, 0.628, 0.626, 0.621, 0.616, 0.61, 0.608)
)

# The patient data Guyot's code builds from the counts at each point: events
# at the point, people censored half way to the next point, the rest at the
# last point.
guyot_data <- function(time, events, censored, n) {
  last <- length(time)
  rest <- n - sum(events) - sum(censored[-last])
  d <- data.frame(time = c(rep(time, events), rep((time[-last] + time[-1]) / 2, censored[-last]),
                           rep(time[last], rest)),
                  event = rep(c(1, 0, 0), c(sum(events), sum(censored[-last]), rest)))
  d[order(d$time, -d$event), ]
}

expect_counts <- function(x, at_risk, events, censored) {
  p <- attr(x, "points")
  expect_equal(p$at_risk, at_risk)
  expect_equal(p$events, events)
  expect_equal(p$censored, censored)
  d <- guyot_data(p$time, events, censored, at_risk[1])
  expect_equal(x$time, d$time)
  expect_equal(x$event, d$event)
}

test_that("pex_reconstruct_ipd rebuilds a small curve as worked out by hand", {
  x <- pex_reconstruct_ipd(data.frame(time = 1:4, survival = c(0.9, 0.8, 0.7, 0.6)),
                           data.frame(time = c(0, 2), n = c(10, 8)))
  # From 0 to 2: with no censoring, the event at 1 (10 x (1 - 0.9)) leaves 9
  # at 2, one more than published; one person censored at 1, half way, is
  # counted at 0 and leaves 9 at 1 and round(0.9) = 1 event. After 2: 1
  # censored in the year to the last point before 2 gives 2 censored from 2
  # to 4, at 2.67 and 3.33; events round(8 (1 - 0.8 / (8/9))) = 1,
  # round(6 (1 - 0.7 / (7/9))) = 1 and round(4 (1 - 0.6 / (35/54))) = 0.
  expect_counts(x, c(10, 9, 8, 6, 4), c(0, 1, 1, 1, 0), c(1, 0, 1, 1, 0))
  p <- attr(x, "points")
  expect_equal(p$time, 0:4)
  expect_equal(p$survival, c(1, 0.9, 0.8, 0.7, 0.6))
  expect_equal(p$rebuilt, c(1, 8 / 9, 7 / 9, 35 / 54, 35 / 54))
  expect_equal(attr(x, "at_risk"),
               data.frame(time = c(0, 2), published = c(10, 8), rebuilt = c(10, 8)))
})

test_that("pex_reconstruct_ipd gives the counts of Guyot's code for the points of his paper", {
  at5 <- data.frame(time = c(0, 5), n = c(213, 170))
  x <- pex_reconstruct_ipd(guyot_table1, at5)
  # The point added at 5 months has the survival of the step there.
  expect_equal(attr(x, "points")$survival[15:17], c(0.817, 0.817, 0.777))
  expect_counts(x,
    c(213, 213, 212, 210, 208, 205, 203, 202, 201, 195, 193, 188, 181, 177, 172, 170, 170, 161,
      159, 157, 155, 147, 145, 137, 135, 132, 129, 127, 126, 124, 123, 122),
    c(0, 1, 1, 2, 2, 1, 1, 1, 5, 2, 5, 7, 3, 5, 2, 0, 9, 2, 1, 2, 7, 1, 8, 2, 2, 3, 2, 1, 1, 1, 1, 0),
    c(0, 0, 1, 0, 1, 1, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0, 0, 0, 1, 0, 1, 1, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0))
  x <- pex_reconstruct_ipd(guyot_table1, at5, events = 80)
  expect_counts(x,
    c(213, 213, 212, 210, 208, 205, 203, 202, 201, 195, 193, 188, 181, 177, 172, 170, 170, 160,
      158, 156, 153, 145, 142, 133, 131, 128, 125, 123, 122, 120, 118, 117),
    c(0, 1, 1, 2, 2, 1, 1, 1, 5, 2, 5, 7, 3, 5, 2, 0, 9, 2, 1, 2, 7, 1, 8, 2, 2, 3, 2, 0, 1, 1, 1, 0),
    c(0, 0, 1, 0, 1, 1, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1, 0, 1, 1, 1, 2, 1, 0, 1, 0, 0, 1, 1, 1, 0, 0))
  x <- pex_reconstruct_ipd(guyot_table1, 213, events = 80)
  expect_counts(x,
    c(213, 213, 212, 210, 208, 205, 203, 202, 200, 195, 192, 187, 180, 176, 171, 168, 160, 157,
      155, 152, 145, 143, 134, 132, 130, 127, 125, 124, 122, 121, 120),
    c(0, 1, 1, 2, 2, 1, 1, 1, 5, 2, 5, 7, 3, 5, 2, 8, 2, 2, 2, 7, 1, 8, 2, 2, 2, 2, 1, 1, 1, 1, 0),
    c(0, 0, 1, 0, 1, 1, 0, 1, 0, 1, 0, 0, 1, 0, 1, 0, 1, 0, 1, 0, 1, 1, 0, 0, 1, 0, 0, 1, 0, 0, 0))
  x <- pex_reconstruct_ipd(guyot_table1, 213)
  expect_counts(x,
    c(213, 213, 212, 211, 209, 207, 206, 205, 204, 199, 197, 192, 184, 181, 176, 174, 166, 163,
      162, 160, 153, 151, 143, 141, 139, 136, 134, 133, 132, 131, 130),
    c(0, 1, 1, 2, 2, 1, 1, 1, 5, 2, 5, 8, 3, 5, 2, 8, 3, 1, 2, 7, 2, 8, 2, 2, 3, 2, 1, 1, 1, 1, 0),
    rep(0, 31))
})

test_that("a number at risk the curve cannot reach is lowered, with a warning", {
  # 39 events by 4.8 months leave at most 174 people; Guyot's code also
  # lowers the number, without saying so.
  expect_warning(
    x <- pex_reconstruct_ipd(guyot_table1, data.frame(time = c(0, 5), n = c(213, 175))),
    "174 instead of 175 at time 5")
  expect_equal(attr(x, "at_risk")$rebuilt, c(213, 174))
  expect_equal(attr(x, "points")$censored, rep(0, 32))
})

test_that("events are never below 0, even after an exact half rounded up", {
  # 300 (1 - 0.985) is 4.500000000000004 in floating point, so 5 events; the
  # next point at 0.985 then gives 295 (1 - 0.985 / (295 / 300)) =
  # -0.50000000000002, which Guyot's code rounds to -1 event.
  x <- pex_reconstruct_ipd(data.frame(time = c(0.5, 1, 2), survival = c(0.985, 0.985, 0.9)), 300)
  expect_counts(x, c(300, 300, 295, 295), c(0, 5, 0, 25), c(0, 0, 0, 0))
})

test_that("there are no events after a curve falls to 0", {
  # Guyot's code divides 0 by 0 at the point after the fall and at an
  # at-risk time where the curve is at 0.
  x <- pex_reconstruct_ipd(data.frame(time = c(1, 1.5, 2), survival = 0),
                           data.frame(time = c(0, 2), n = c(10, 0)))
  expect_counts(x, c(10, 10, 0, 0), c(0, 10, 0, 0), c(0, 0, 0, 0))
  x <- pex_reconstruct_ipd(data.frame(time = c(1, 3), survival = 0),
                           data.frame(time = c(0, 2, 3), n = c(10, 0, 0)))
  expect_counts(x, c(10, 10, 0, 0), c(0, 10, 0, 0), c(0, 0, 0, 0))
})

test_that("an interval that would end with fewer than 0 people at risk is redone with no censoring", {
  # From 3 to 8, the first guess censors the one person at risk, who also has
  # the event at 3 (round(1 - 0.3) = 1); Guyot's code keeps that pass and
  # starts the next interval with -1 people.
  x <- pex_reconstruct_ipd(data.frame(time = c(3, 8), survival = c(0.3, 0.2)),
                           data.frame(time = c(0, 3, 8), n = c(2, 1, 0)))
  expect_counts(x, c(2, 1, 0), c(0, 1, 0), c(1, 0, 0))
})

test_that("a total of events passed at the last time at risk gives no events or censoring after it", {
  curve <- data.frame(time = 1:3, survival = c(0.9, 0.6, 0.5))
  at_risk <- data.frame(time = c(0, 2), n = c(10, 8))
  x <- pex_reconstruct_ipd(curve, at_risk)
  expect_counts(x, c(10, 9, 8, 4), c(0, 1, 3, 0), c(1, 0, 1, 0))
  # 1 event before 2 and 3 at 2 pass a total of 2, which Guyot's code then
  # chases for ever by censoring more; a total of 1, reached before 2, has its
  # own rule in the code.
  expect_warning(x <- pex_reconstruct_ipd(curve, at_risk, events = 2), "1 event, not the 2 given")
  expect_counts(x, c(10, 9, 8, 8), c(0, 1, 0, 0), c(1, 0, 0, 0))
  expect_no_warning(y <- pex_reconstruct_ipd(curve, at_risk, events = 1))
  expect_equal(y, x)
})

test_that("a last interval of one point keeps the censoring before it", {
  # Guyot's code writes 0 over the censoring at 2 that the published 5 at 3
  # needs, and so leaves 6 people at 3.
  x <- pex_reconstruct_ipd(data.frame(time = 1:3, survival = c(0.9, 0.8, 0.7)),
                           data.frame(time = c(0, 3), n = c(10, 5)))
  expect_counts(x, c(10, 9, 7, 5), c(0, 1, 1, 0), c(1, 1, 1, 0))
})

test_that("with no point between 0 and the last time at risk, the censoring rate is measured to that time", {
  # 1 censored in the 2 years before the at-risk time 2 gives 1 from 2 to 4;
  # Guyot's code divides by the 0 years between the points before 2.
  curve <- data.frame(time = c(2.5, 4), survival = c(0.8, 0.6))
  x <- pex_reconstruct_ipd(curve, data.frame(time = c(0, 2), n = c(10, 9)))
  expect_counts(x, c(10, 9, 9, 6), c(0, 0, 2, 1), c(1, 0, 1, 0))
  x <- pex_reconstruct_ipd(curve, data.frame(time = c(0, 2), n = c(10, 10)))
  expect_counts(x, c(10, 10, 10, 8), c(0, 0, 2, 2), c(0, 0, 0, 0))
})

test_that("the search for a number censored stops when it would repeat a count or after the pass limit", {
  runs <- 0
  run <- function(count) {
    runs <<- runs + 1
    list(gap = if (count == 5) 1 else -1)
  }
  # 5 -> 6 -> 5 would go on for ever; both are 1 from the target, so the
  # smaller count is kept.
  expect_equal(.pex_guyot_search(5, run, next_count = TRUE), list(gap = 1, count = 5))
  expect_equal(runs, 2)
  runs <- 0
  run <- function(count) {
    runs <<- runs + 1
    list(gap = 2)
  }
  expect_equal(.pex_guyot_search(0, run, next_count = FALSE, max_passes = 10)$count, 0)
  expect_equal(runs, 10)
  # Below the target, Guyot's intervals stop when the next count would be 0
  # or less, the total of events only once the count is 0.
  run <- function(count) list(gap = if (count == 2) -5 else -1)
  expect_equal(.pex_guyot_search(2, run, next_count = TRUE)$count, 2)
  expect_equal(.pex_guyot_search(2, run, next_count = FALSE)$count, 0)
  run <- function(count) list(gap = 3 - count)
  expect_equal(.pex_guyot_search(0, run, next_count = TRUE)$count, 3)
})

test_that("the points are put in order, made non-increasing and given the times at risk", {
  curve <- data.frame(time = c(2, 1, 3, 4, 2), survival = c(0.75, 0.9, 0.82, 0.7, 0.8))
  expect_warning(
    x <- pex_reconstruct_ipd(curve, data.frame(time = c(0, 1.5), n = c(20, 15))),
    "1 survival reading was above an earlier one and was lowered to it \\(by 0.07\\)")
  p <- attr(x, "points")
  expect_equal(p$time, c(0, 1, 1.5, 2, 2, 3, 4))
  expect_equal(p$survival, c(1, 0.9, 0.9, 0.8, 0.75, 0.75, 0.7))
  curve <- data.frame(time = 1:3, survival = c(0.9, 0.8, 0.7))
  expect_no_warning(x <- pex_reconstruct_ipd(curve, data.frame(time = c(0, 2, 4), n = c(10, 8, 0))))
  expect_equal(attr(x, "at_risk")$time, c(0, 2))
  expect_warning(pex_reconstruct_ipd(curve, data.frame(time = c(0, 2, 4, 5), n = c(10, 8, 3, 0))),
                 "after the curve's last time \\(3\\) are not used: 3 at time 4")
})

test_that("pex_reconstruct_ipd refuses points, numbers at risk and totals it cannot use", {
  rec <- function(curve = data.frame(time = 1:3, survival = c(0.9, 0.8, 0.7)), at_risk = 10,
                  events = NULL) {
    pex_reconstruct_ipd(curve, at_risk, events)
  }
  cols <- "'curve' must be a data frame with the columns 'time' and 'survival'"
  expect_error(rec(curve = list(time = 1, survival = 0.9)), cols)
  expect_error(rec(curve = data.frame(time = 1:2, surv = 0.9)), cols)
  expect_error(rec(curve = data.frame(time = c("1", "2"), survival = 0.9)), "must hold numbers")
  expect_error(rec(curve = data.frame(time = c(1, NA), survival = 0.9)), "row 2 of 'curve' has no time")
  expect_error(rec(curve = data.frame(time = c(-0.5, 1), survival = 0.9)), "0 or more")
  expect_error(rec(curve = data.frame(time = 1:2, survival = c(98, 90))), "divide percentages by 100")
  expect_error(rec(curve = data.frame(time = 1:2, survival = c(0.9, -0.1))), "from 0 to 1")
  expect_error(rec(curve = data.frame(time = 0:1, survival = c(0.98, 0.9))), "starts at 1")
  expect_error(rec(curve = data.frame(time = 0, survival = 1)), "at least one point after time 0")
  cols <- "'at_risk' must be a data frame with the columns 'time' and 'n'"
  expect_error(rec(at_risk = data.frame(t = 0, n = 10)), cols)
  expect_error(rec(at_risk = c(10, 8)), cols)
  expect_error(rec(at_risk = data.frame(time = c(0, NA), n = c(10, 8))), "row 2 of 'at_risk' has no time")
  expect_error(rec(at_risk = data.frame(time = c(1, 2), n = c(10, 8))), "must be at time 0")
  expect_error(rec(at_risk = data.frame(time = c(0, 2, 2), n = c(10, 8, 7))), "must increase")
  expect_error(rec(at_risk = data.frame(time = c(0, 2), n = c(10, 7.5))), "whole numbers")
  expect_error(rec(at_risk = data.frame(time = c(0, 2), n = c(10, 12))), "cannot increase")
  expect_error(rec(at_risk = 0), "at least 1")
  events <- "'events' must be one whole number from 0 to the 10 people at the start"
  expect_error(rec(events = 11), events)
  expect_error(rec(events = 2.5), events)
  expect_error(rec(events = c(1, 2)), events)
})

test_that("data rebuilt from bc's Kaplan-Meier curves give back its curves and fits", {
  bc <- flexsurv::bc
  at <- function(km, t) c(1, km$survival)[findInterval(t, km$time) + 1]
  for (g in levels(bc$group)) {
    d <- bc[bc$group == g, ]
    km <- .pex_kaplan_meier(d$recyrs, d$censrec)
    # The corners of each step, read to 3 decimals, and the end of the curve.
    curve <- data.frame(time = c(rep(km$time, each = 2), max(d$recyrs)),
                        survival = round(c(rbind(c(1, head(km$survival, -1)), km$survival),
                                           min(km$survival)), 3))
    at_risk <- data.frame(time = 0:7, n = vapply(0:7, \(u) sum(d$recyrs >= u), 1))
    expect_no_warning(x <- pex_reconstruct_ipd(curve, at_risk))
    expect_equal(nrow(x), nrow(d))
    expect_lt(max(abs(at(.pex_kaplan_meier(x$time, x$event), 1:6) - at(km, 1:6))), 0.01,
              label = g)
    w0 <- pex_fit_survival(d, "recyrs", "censrec", "rfs", distributions = "weibull")$weibull
    w1 <- pex_fit_survival(x, "time", "event", "rfs", distributions = "weibull")$weibull
    expect_lt(max(abs(w1$parameters$value / w0$parameters$value - 1)), 0.02, label = g)
  }
})

test_that("pex_ipd_accuracy compares the rebuilt curve with the points read off (item 120)", {
  curve <- data.frame(time = c(0, 1, 2, 3, 4, 5), survival = c(1, 0.85, 0.7, 0.58, 0.49, 0.41))
  ipd <- pex_reconstruct_ipd(curve, data.frame(time = c(0, 2, 4), n = c(100, 66, 44)))
  acc <- pex_ipd_accuracy(ipd, events = 50)
  pts <- attr(ipd, "points")
  v <- stats::setNames(acc$summary$value, acc$summary$measure)
  expect_equal(v[["Largest difference in survival"]], max(abs(pts$rebuilt - pts$survival)))
  expect_equal(v[["Median read off the curve"]], 4)
  expect_equal(v[["Events, published"]], 50)
  expect_output(print(acc), "Largest difference in survival")
  expect_error(pex_ipd_accuracy(data.frame(time = 1, event = 1)), "pex_reconstruct_ipd")
})
