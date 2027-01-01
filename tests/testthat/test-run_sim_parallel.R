test_that("run_sim_parallel() gives run_sim()'s results whatever the chunks of its runs", {
  plan_before <- future::plan()
  on.exit(future::plan(plan_before), add = TRUE)
  arms <- c("a", "b")
  chunked <- stream_draws(stream_model(arms, n_pat = 5L, n_run = 3L, cores = 1L))
  expect_equal(chunked, stream_draws(stream_model(arms, n_pat = 5L, n_run = 3L)))
  expect_equal(chunked, replay_streams(arms, 5L, 3L))
})

test_that("run_sim_parallel() gives run_sim()'s results for one run and more cores than runs (T7)", {
  plan_before <- future::plan()
  on.exit(future::plan(plan_before), add = TRUE)
  future::plan("sequential")
  arms <- c("a", "b")
  for (n_run in 1:2) {
    expect_equal(stream_draws(stream_model(arms, n_pat = 3L, n_run = n_run, cores = 3L,
                                           use_plan = TRUE)),
                 stream_draws(stream_model(arms, n_pat = 3L, n_run = n_run)))
  }
})
