# The model of the article "Example for a Markov Model": one patient carries
# the cohort's trace and each cycle is an event that sets the rewards of the
# cycle it ends, then moves the trace on.
markov_inputs <- add_item(
  trace = c(1, 0, 0, 0), cycle_time = 0, utility = c(0.9, 0.75, 0.6, 0),
  cost = if (arm == "noint") c(2000, 4000, 7000, 0) else c(1000, 3000, 6000, 0),
  transition = matrix(if (arm == "noint") {
    c(0.4, 0.3, 0.2, 0.1, 0.1, 0.4, 0.3, 0.2, 0.1, 0.1, 0.5, 0.3, 0, 0, 0, 1)
  } else {
    c(0.5, 0.3, 0.1, 0.1, 0.2, 0.4, 0.3, 0.1, 0.1, 0.2, 0.5, 0.2, 0, 0, 0, 1)
  }, 4, byrow = TRUE),
  q_default = trace %*% utility, c_default = trace %*% cost
)
markov_events <- add_tte(arm = c("noint", "int"), evts = c("start", "cycle"), input = {
  start <- 0
  cycle <- 1
})
markov_reactions <- add_reactevt(name_evt = "start", input = {
  new_event(list(cycle = curtime + 1))
}) |>
  add_reactevt(name_evt = "cycle", input = {
    q_default <- trace %*% utility
    c_default <- trace %*% cost
    cycle_time <- cycle_time + 1
    trace <- trace %*% transition
    if (max_n_cycles == cycle_time) {
      curtime <- Inf
    } else {
      new_event(list(cycle = curtime + 1))
    }
  })
markov_run <- function(backwards) {
  res <- NULL
  utils::capture.output(res <- suppressMessages(run_sim(
    npats = 1, n_sim = 1, psa_bool = FALSE, arm_list = c("int", "noint"),
    common_all_inputs = add_item(max_n_cycles = 30), unique_pt_inputs = markov_inputs,
    init_event_list = markov_events, evt_react_list = markov_reactions,
    util_ongoing_list = "q_default", cost_ongoing_list = "c_default",
    accum_backwards = backwards)), type = "message")
  res[[1]][[1]]
}
# Each strategy's QALYs and costs in cycles 1 to 30, from the traces at
# their starts (cycles 0 to 29).
markov_cycles <- function(strategy) {
  P <- matrix(if (strategy == "noint") {
    c(0.4, 0.3, 0.2, 0.1, 0.1, 0.4, 0.3, 0.2, 0.1, 0.1, 0.5, 0.3, 0, 0, 0, 1)
  } else {
    c(0.5, 0.3, 0.1, 0.1, 0.2, 0.4, 0.3, 0.1, 0.1, 0.2, 0.5, 0.2, 0, 0, 0, 1)
  }, 4, byrow = TRUE)
  traces <- do.call(rbind, Reduce(\(tr, k) tr %*% P, 1:29, c(1, 0, 0, 0), accumulate = TRUE))
  cost <- if (strategy == "noint") c(2000, 4000, 7000, 0) else c(1000, 3000, 6000, 0)
  list(qaly = drop(traces %*% c(0.9, 0.75, 0.6, 0)), cost = drop(traces %*% cost))
}

test_that("the Markov article, counting rewards back to the previous event, gives the cohort's sums", {
  skip_on_cran()
  res <- markov_run(backwards = TRUE)
  inside <- (1 - 1 / 1.03) / log(1.03)
  for (s in c("int", "noint")) {
    m <- markov_cycles(s)
    expect_equal(res$total_qalys_undisc[[s]], sum(m$qaly))
    expect_equal(res$total_costs_undisc[[s]], sum(m$cost))
    expect_equal(res$total_qalys[[s]], sum(m$qaly * 1.03^-(0:29) * inside))
  }
})

test_that("the Markov article, counting rewards forward, counts the start twice and drops cycle 30", {
  skip_on_cran()
  res <- markov_run(backwards = FALSE)
  for (s in c("int", "noint")) {
    q <- markov_cycles(s)$qaly
    expect_equal(res$total_qalys_undisc[[s]], sum(q) + q[1] - q[30])
  }
})
