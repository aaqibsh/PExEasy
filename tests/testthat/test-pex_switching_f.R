test_that("pex_two_stage recovers a known time ratio of switching (L44)", {
  set.seed(11)
  n <- 6000
  d <- data.frame(arm = rep(c("control", "new"), each = n / 2))
  d$progression <- rweibull(n, 1.2, ifelse(d$arm == "new", 2, 1.4))
  d$switched <- d$arm == "control" & runif(n) < 0.5
  after <- rweibull(n, 1.1, 1.5)
  death <- d$progression + after * ifelse(d$switched, 1.6, 1)
  truth <- d$progression + after
  d$followup <- runif(n, 4, 8)
  d$time <- pmin(death, d$followup)
  d$event <- as.numeric(death <= d$followup)
  d$progression[d$progression >= d$time] <- NA
  d$switched <- d$switched & !is.na(d$progression)
  x <- pex_two_stage(d, "time", "event", "arm", "new", "progression", "switched",
                     censor_time = "followup")
  expect_true(x$lower < 1.6 && x$upper > 1.6)
  ctl <- d$arm == "control"
  at_two <- function(t, e) {
    o <- order(t)
    s <- cumprod(1 - e[o] / (length(t):1))
    s[max(which(t[o] <= 2))]
  }
  adjusted <- at_two(x$data$adjusted_time[ctl], x$data$adjusted_event[ctl])
  expect_lt(abs(adjusted - mean(truth[ctl] > 2)), 0.02)
  expect_gt(abs(at_two(d$time[ctl], d$event[ctl]) - mean(truth[ctl] > 2)), 0.04)
  expect_identical(x$data$adjusted_time[!ctl], d$time[!ctl])
  d$switched[which(is.na(d$progression) & ctl)[1L]] <- TRUE
  expect_error(pex_two_stage(d, "time", "event", "arm", "new", "progression", "switched"),
               "must have a time of the secondary baseline")
})
