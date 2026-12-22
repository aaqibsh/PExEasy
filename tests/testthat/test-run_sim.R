test_that("each run and patient draws from a random number stream of its own", {
  arms <- c("a", "b")
  expected <- replay_streams(arms, n_pat = 4L, n_run = 2L)
  expect_equal(stream_draws(stream_model(arms, 4L, 2L)), expected)
  expect_equal(stream_draws(stream_model(arms, 4L, 2L, constrained = TRUE)), expected)
  expect_equal(stream_draws(stream_model(arms, 4L, 2L, seed = 7L)),
               replay_streams(arms, 4L, 2L, seed = 7L))
})

test_that("consecutive patients and runs draw unrelated numbers", {
  skip_on_cran()
  n <- 1000L
  d <- stream_draws(stream_model("a", n_pat = n, n_run = 2L))
  draws <- c(paste0("u", 1:12), "v", "d1", "d2")
  expect_lt(sum(duplicated(unlist(d[draws]))), 4)
  for (k in 1:2) {
    run <- d[d$simulation == k, ]
    lag <- vapply(draws, \(v) cor(run[[v]][-n], run[[v]][-1]), 0)
    expect_lt(max(abs(lag)), 4 / sqrt(n))
    expect_lt(max(abs(colMeans(run[draws]) - 0.5)), 4 * sqrt(1 / 12 / n))
  }
})

test_that("the strategies share each patient's inputs and events and draw inputs of their own", {
  d <- stream_draws(stream_model(c("a", "b"), n_pat = 20L, n_run = 1L))
  a <- d[d$arm == "a", ]
  b <- d[d$arm == "b", ]
  for (v in c(paste0("u", 1:12), "d1", "d2")) expect_identical(a[[v]], b[[v]])
  expect_false(any(a$v == b$v))
})

test_that("a strategy added at the end leaves the other strategies' results as they were", {
  two <- stream_model(c("a", "b"), n_pat = 20L, n_run = 2L)
  three <- stream_model(c("a", "b", "c"), n_pat = 20L, n_run = 2L)
  d <- stream_draws(three)
  d <- d[d$arm != "c", ]
  rownames(d) <- NULL
  expect_identical(d, stream_draws(two))
  for (k in 1:2) {
    expect_identical(three[[1]][[k]]$total_costs[c("a", "b")], two[[1]][[k]]$total_costs)
  }
})

test_that("patients who share nothing get the plain engine's results in the constrained engine", {
  plain <- stream_model(c("a", "b"), n_pat = 30L, n_run = 2L)
  constrained <- stream_model(c("a", "b"), n_pat = 30L, n_run = 2L, constrained = TRUE)
  expect_identical(stream_draws(constrained), stream_draws(plain))
  for (k in 1:2) {
    for (f in c("total_costs", "total_qalys", "total_lys")) {
      expect_identical(constrained[[1]][[k]][[f]], plain[[1]][[k]][[f]])
    }
  }
})

test_that("a run's seed can be any integer that set.seed() takes", {
  arms <- c("a", "b")
  expect_equal(stream_draws(stream_model(arms, 3L, 2L, seed = .Machine$integer.max)),
               replay_streams(arms, 3L, 2L, seed = .Machine$integer.max))
  expect_identical(stream_draws(stream_model(arms, 3L, 2L, seed = 1L)),
                   stream_draws(stream_model(arms, 3L, 2L)))
})

test_that("a patient's streams are found at once, as nextRNGStream() finds them one by one", {
  walk <- function(state, n) {
    for (i in seq_len(n)) state <- parallel::nextRNGStream(state)
    state
  }
  states <- list(c(10407L, 1L, 2L, 3L, 4L, 5L, 6L),
                 c(10407L, NA_integer_, -5L, 6L, 7L, NA_integer_, -9L),
                 c(10407L, -210L, -210L, 0L, -22854L, 1L, -22854L))
  for (s in states) {
    for (n in c(0L, 1L, 2L, 1000L)) {
      expect_identical(rng_jump(s, rng_jump_matrices(n)), walk(s, n))
    }
  }
})

test_that("a patient's events stop the run past the most that a strategy allows", {
  local_mocked_bindings(.max_events = 50L)
  ticks <- function(n, constrained) {
    react <- eval(bquote(
      add_reactevt(name_evt = "start", input = {}) |>
        add_reactevt(name_evt = "tick", input = {
          n_ticks <- n_ticks + 1
          if (n_ticks < .(n)) new_event(c(tick = curtime))
        })))
    utils::capture.output(res <- suppressMessages(run_sim(
      arm_list = "a", init_event_list = add_tte(arm = "a", evts = c("start", "tick"), input = {
        start <- 0
        tick <- 1
      }), evt_react_list = react,
      unique_pt_inputs = add_item(n_ticks = 0, q_default = 1, c_default = 0),
      util_ongoing_list = "q_default", cost_ongoing_list = "c_default", npats = 1L, n_sim = 1L,
      psa_bool = FALSE, ipd = 0L, constrained = constrained)), type = "message")
    res
  }
  msg <- paste("The patient has had more than 50 events in this strategy: a reaction may",
               "schedule events again and again, or no event may end the simulation, as death",
               "does.")
  for (constrained in c(FALSE, TRUE)) {
    expect_no_error(ticks(49, constrained))
    expect_error(ticks(50, constrained), msg, fixed = TRUE)
    expect_error(ticks(Inf, constrained), msg, fixed = TRUE)
  }
})
