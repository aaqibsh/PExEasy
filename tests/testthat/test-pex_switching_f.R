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

test_that(".pex_cox matches survival's coxph with weights, entry times and clusters (L44)", {
  skip_if_not_installed("survival")
  set.seed(4)
  n <- 400
  st <- runif(n)
  en <- round(st + rexp(n), 2) + 0.005
  ev <- rbinom(n, 1, 0.7)
  x <- cbind(a = rbinom(n, 1, 0.5), b = rnorm(n))
  w <- runif(n, 0.3, 3)
  cl <- sample.int(150, n, replace = TRUE)
  ours <- .pex_cox(en, ev, x, start = st, weights = w, cluster = cl)
  ref <- survival::coxph(survival::Surv(st, en, ev) ~ x, weights = w, cluster = cl,
                         ties = "breslow")
  expect_equal(unname(ours$coefficients), unname(coef(ref)), tolerance = 1e-9)
  expect_equal(unname(ours$robust_var), unname(vcov(ref)), tolerance = 1e-8)
  expect_false(.pex_cox(c(1, 2, 3, 4), c(1, 1, 0, 0), cbind(c(1, 1, 0, 0)))$converged)
})

ipcw_trial <- function(n, seed, at_visit = FALSE) {
  set.seed(seed)
  d <- data.frame(pid = seq_len(n), arm = rep(c("control", "new"), each = n / 2),
                  frail = rbinom(n, 1, 0.4))
  hr <- ifelse(d$arm == "new", 0.6, 1)
  prog <- rexp(n, 0.6)
  pre <- rexp(n, 0.1 * hr * exp(0.5 * d$frail))
  post <- rexp(n, 0.5 * exp(0.9 * d$frail) * hr)
  cf <- ifelse(pre < prog, pre, prog + post)
  sw <- if (at_visit) {
    ifelse(runif(n) < plogis(-0.5 + 1.2 * d$frail), prog, Inf)
  } else {
    prog + rexp(n, 0.4 * exp(1.0 * d$frail))
  }
  gone <- d$arm == "control" & pre >= prog & sw < cf
  death <- cf
  death[gone] <- sw[gone] + (cf[gone] - sw[gone]) / 0.6
  d$time <- pmin(death, 6)
  d$event <- as.numeric(death <= 6)
  d$prog <- ifelse(pre >= prog & prog < d$time, prog, NA)
  d$switch <- ifelse(gone & sw < d$time, sw, NA)
  truth <- .pex_cox(pmin(cf, 6), as.numeric(cf <= 6), cbind(d$arm == "new"))$coefficients
  visits <- rbind(data.frame(pid = d$pid, time = 0, frail_now = 0),
                  data.frame(pid = d$pid, time = d$prog, frail_now = d$frail)[!is.na(d$prog), ])
  list(d = d, truth = truth, visits = visits)
}

test_that("pex_ipcw recovers the hazard ratio without switching (L44)", {
  s <- ipcw_trial(10000, 5)
  itt <- .pex_cox(s$d$time, s$d$event, cbind(s$d$arm == "new"))$coefficients
  x <- pex_ipcw(s$d, "time", "event", "arm", "new", "switch", visits = s$visits, id = "pid",
                interval = 0.05, eligible_time = "prog")
  expect_lt(abs(log(x$hazard_ratio) - s$truth), 0.07)
  expect_gt(abs(itt - s$truth), 0.1)
  expect_true(x$lower < x$hazard_ratio && x$upper > x$hazard_ratio)
  s <- ipcw_trial(10000, 6, at_visit = TRUE)
  x <- pex_ipcw(s$d, "time", "event", "arm", "new", "switch", visits = s$visits, id = "pid",
                interval = 0.05, eligible_time = "prog")
  expect_lt(abs(log(x$hazard_ratio) - s$truth), 0.07)
  expect_named(x$switch_model, "at eligibility")
  ctl <- x$data$arm == "control"
  expect_equal(sum(x$data$ipcw_event[ctl]), sum(s$d$event[s$d$arm == "control" & is.na(s$d$switch)]))
  expect_true(all(x$data$ipcw_weight[!ctl] == 1))
})

test_that("pex_ipcw refuses data it cannot weight (L44)", {
  s <- ipcw_trial(400, 7)
  expect_error(pex_ipcw(s$d, "time", "event", "arm", "new", "switch"), "give 'visits' or 'interval'")
  v <- s$visits[!(s$visits$pid == 1 & s$visits$time == 0), ]
  expect_error(pex_ipcw(s$d, "time", "event", "arm", "new", "switch", visits = v, id = "pid"),
               "has no measurement in 'visits' at time 0")
  late <- s$d
  late$switch[which(!is.na(late$switch))[1L]] <- 99
  expect_error(pex_ipcw(late, "time", "event", "arm", "new", "switch", interval = 0.1),
               "at most the patient's time")
})

test_that("pex_switching_bootstrap repeats each method on resampled patients (L44)", {
  s <- ipcw_trial(600, 8)
  d <- s$d
  d$on <- ifelse(d$arm == "new", d$time, ifelse(is.na(d$switch), 0, d$time - d$switch))
  d$switched <- !is.na(d$switch)
  d$secondary <- ifelse(d$switched, d$switch, d$prog)
  runs <- list(pex_rpsftm(d, "time", "event", "arm", "new", "on"),
               pex_two_stage(d, "time", "event", "arm", "new", "secondary", "switched"),
               pex_ipcw(d, "time", "event", "arm", "new", "switch", visits = s$visits, id = "pid",
                        interval = 0.1, eligible_time = "prog"))
  for (x in runs) {
    set.seed(3)
    before <- runif(1)
    set.seed(3)
    b <- pex_switching_bootstrap(x, n = 20, seed = 1)
    expect_identical(runif(1), before)
    expect_identical(b$table$estimate[1L], x$hazard_ratio)
    expect_true(all(b$table$lower < b$table$upper))
    expect_equal(b$failed, 0L)
  }
  expect_error(pex_switching_bootstrap(list()), "must be the result of")
})
