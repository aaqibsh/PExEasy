test_that("a simulation's base case gives the use of its shared resources", {
  r <- pex_run(pex_example("beds_sim"))
  res <- r$resources
  expect_identical(res$strategy, r$model$strategies$name)
  expect_true(all(res$resource == "beds" & res$units == 650))
  expect_true(all(res$mean_in_use <= res$max_in_use & res$max_in_use <= res$units))
  expect_true(all(res$utilization > 0 & res$utilization <= 1))
  expect_true(all(res$mean_queue <= res$max_queue & res$mean_wait <= res$max_wait))
  expect_null(pex_run(pex_example("ssd_sim"))$resources)
})

test_that("the use of a resource is averaged over time", {
  log <- new.env()
  e <- new.env()
  e$strategy <- "A"
  e$name <- "beds"
  e$units <- 2
  e$n <- 3L
  e$changes <- rbind(c(1, 1, 0, 2), c(2, 2, 1, 2), c(4, 1, 0, 2))
  e$waits <- 1.5
  e$queued <- 1L
  assign("A\rbeds", e, envir = log)
  s <- .pex_res_summary(log, "A")
  expect_equal(s$mean_in_use, (0 * 1 + 1 * 1 + 2 * 2) / 4)
  expect_equal(s$utilization, 1.25 / 2)
  expect_equal(s$mean_queue, 2 / 4)
  expect_identical(c(s$max_in_use, s$max_queue, s$end, s$mean_wait), c(2, 1, 4, 1.5))
})
