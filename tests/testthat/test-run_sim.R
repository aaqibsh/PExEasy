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
