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
  e$changes <- rbind(c(1, 1, 0, 2, 0), c(2, 2, 1, 2, 0), c(4, 1, 0, 2, 0))
  e$waits <- 1.5
  e$queued <- 1L
  assign("A\rbeds", e, envir = log)
  s <- .pex_res_summary(log, "A")
  expect_equal(s$mean_in_use, (0 * 1 + 1 * 1 + 2 * 2) / 4)
  expect_equal(s$utilization, 1.25 / 2)
  expect_equal(s$mean_queue, 2 / 4)
  expect_identical(c(s$max_in_use, s$max_queue, s$end, s$mean_wait), c(2, 1, 4, 1.5))
})

test_that("a resource's units change at set times without taking units in use (D347)", {
  q4 <- function(units, schedule) {
    m <- unclass(pex_example("beds_sim"))
    m$settings$patients <- 4
    m$items <- data.frame(name = c("dur", "acquired", "q_default", "c_default"), description = "",
                          level = c("patient", rep("patient_strategy", 3)),
                          expression = c("patient + 1", "FALSE", "1", "0"))
    m$events <- data.frame(name = c("need", "done", "death"), description = "")
    m$resources <- data.frame(name = "beds", description = "", kind = "units",
                              expression = as.character(units), schedule = schedule)
    rx <- \(event, action, target, expression = "", condition = "") data.frame(
      strategy = "", event = event, action = action, target = target, expression = expression,
      condition = condition)
    m$reactions <- rbind(rx("", "schedule", "need", "0"), rx("", "schedule", "death", "50"),
                         rx("need", "set", "acquired", "seize(beds)"),
                         rx("need", "schedule", "done", "time + dur", "acquired"),
                         rx("done", "release", "beds", "need"), rx("done", "end", ""),
                         rx("death", "end", ""))
    m$parameters <- m$parameters[0, ]
    m$calculations <- m$calculations[0, ]
    .pex_as_model(m)
  }
  done <- function(m) {
    h <- pex_run(m)$histories
    h <- h[h$strategy == "int" & h$event == "done", ]
    h$time[order(h$patient)]
  }
  expect_equal(done(q4(3, "")), c(2, 3, 4, 7))
  expect_equal(done(q4(3, "1: 1")), c(2, 3, 4, 9))
  expect_equal(done(q4(1, "1: 3")), c(2, 4, 5, 7))
  expect_equal(done(q4(3, "1: 1; 2.5: 3")), c(2, 3, 4, 7.5))
  expect_equal(done(q4(1, "0.5: 0; 3: 1")), c(2, 6, 10, 15))
  v <- pex_validate(q4(1, "2: 1; 1: 3"))
  expect_true(any(grepl("increasing", v$message[v$severity == "error"])))
  expect_equal(pex_run(q4(1, "100: 1"))$resources, pex_run(q4(1, ""))$resources)
  u <- unclass(q4(1, "1: 3"))
  u$settings$constrained <- FALSE
  v <- pex_validate(.pex_as_model(u))
  expect_true(any(grepl("need the patients to share", v$message[v$severity == "error"])))
  # Without a schedule too, resources need the patients to share them (D392).
  u$resources$schedule <- ""
  expect_error(pex_run(.pex_as_model(u)), "the model is not constrained")
})
