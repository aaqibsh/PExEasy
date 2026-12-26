beds_reneging <- function(units = "200", patients = 300L) {
  x <- unclass(pex_example("beds_sim"))
  x$settings$patients <- patients
  x$resources$expression[x$resources$name == "beds"] <- units
  k <- which(x$reactions$event == "death" & x$reactions$target == "time_in_queue")
  new <- x$reactions[k, ]
  new$target <- "left_queue"
  new$expression <- "ifelse(leave_queue(beds), 1, 0)"
  x$reactions <- rbind(x$reactions[seq_len(k), ], new, x$reactions[-seq_len(k), ])
  it <- x$items[x$items$name == "time_in_queue", ]
  it$name <- "left_queue"
  it$expression <- "0"
  x$items <- rbind(x$items, it)
  .pex_as_model(x)
}

test_that("pex_resource_use() gives each period's use of a resource (item 188)", {
  skip_on_cran()
  r <- pex_run(beds_reneging(units = "60"))
  u <- pex_resource_use(r, period = 1)
  expect_named(u, c("strategy", "resource", "from", "to", "mean_in_use", "max_in_use",
                    "mean_queue", "max_queue", "units", "utilization"))
  expect_true(all(u$max_in_use <= 60 & u$mean_in_use <= u$max_in_use + 1e-9))
  expect_equal(u$from[2L] - u$from[1L], 1)
  expect_error(pex_resource_use(pex_run(pex_example("hiv"))), "simulation")
})

test_that("leave_queue() takes a waiting patient out of the queue (item 189)", {
  skip_on_cran()
  r <- pex_run(beds_reneging(units = "40"))
  expect_true(all(r$resources$left_queue > 0))
  expect_true(all(r$patients$left_queue %in% c(0, 1)))
  v <- pex_validate(beds_reneging())
  expect_false(any(v$severity == "error"))
})

test_that("pex_patient_statistics() gives chosen statistics of patients (item 190)", {
  skip_on_cran()
  r <- pex_run(beds_reneging(units = "1000"))
  s <- pex_patient_statistics(r, "ly_undisc", c("mean", "median", "p10", "p90"), above = 5)
  x <- r$patients$ly_undisc[r$patients$strategy == s$strategy[1L]]
  expect_equal(s$median[1L], stats::median(x))
  expect_equal(s$p90[1L], unname(stats::quantile(x, 0.9)))
  expect_equal(s$above_5[1L], mean(x > 5))
  expect_error(pex_patient_statistics(r, "ly_undisc", "mode"), "statistics")
  expect_error(pex_patient_statistics(r, "nothing"), "outcome")
})
