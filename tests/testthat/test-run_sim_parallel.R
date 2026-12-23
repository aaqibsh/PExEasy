test_that("run_sim_parallel() gives run_sim()'s results whatever the chunks of its runs", {
  plan_before <- future::plan()
  on.exit(future::plan(plan_before), add = TRUE)
  arms <- c("a", "b")
  chunked <- stream_draws(stream_model(arms, n_pat = 5L, n_run = 3L, cores = 1L))
  expect_equal(chunked, stream_draws(stream_model(arms, n_pat = 5L, n_run = 3L)))
  expect_equal(chunked, replay_streams(arms, 5L, 3L))
})
