test_that("levels, times to a level and means agree for each law", {
  expect_equal(time_to_level(60, -3, 15), 15)
  expect_equal(level_at(60, -3, 5), 45)
  expect_equal(mean_level(60, -3, 5), 52.5)
  for (law in c("exponential", "logistic")) {
    t <- time_to_level(2, 0.3, 5, law, top = 10)
    expect_equal(level_at(2, 0.3, t, law, top = 10), 5)
    num <- stats::integrate(\(s) level_at(2, 0.3, s, law, top = 10), 0, 4)$value / 4
    expect_equal(mean_level(2, 0.3, 4, law, top = 10), num, tolerance = 1e-7)
  }
  expect_equal(time_to_level(60, 1, 15), Inf)
  expect_equal(time_to_level(c(60, 20), -3, 15), c(15, 5 / 3))
  expect_error(level_at(1, 1, 1, "cubic"), "law must be")
})

test_that("the kidney example brings dialysis forward and the drug delays it", {
  m <- pex_example("ckd_sim")
  m$settings$patients <- 300L
  r <- pex_run(m)
  ev <- r$events[r$events$event == "dialysis", ]
  expect_lt(ev$count[ev$strategy == "new_drug"], ev$count[ev$strategy == "standard_care"])
})

test_that("a stock's flow is exact and its time to a level reaches it (survey C41)", {
  expect_equal(.pex_stock_path(10, 15, 0.1, 1.7), 150 + (10 - 150) * exp(-0.17))
  expect_equal(.pex_stock_path(10, 3, 0, 2), 16)
  expect_equal(.pex_stock_path(10, 0, -0.5, 1), 10 * exp(0.5))
  t <- .pex_stock_time_to(10, 15, 0.1, 20)
  expect_equal(.pex_stock_path(10, 15, 0.1, t), 20)
  expect_identical(.pex_stock_time_to(10, 15, 0.1, 200), Inf)
  expect_identical(.pex_stock_time_to(10, 0, 0, 0), Inf)
  expect_identical(.pex_stock_time_to(10, -2, 0, 0), 5)
  expect_identical(.pex_stock_time_to(10, 5, 0.5, 10), 0)
})

test_that("patients share a stock that its flow changes between their events (survey C41)", {
  stock_model <- function(schedule) {
    pex_model(
      type = "des", name = "stock", strategies = c("A", "B"),
      settings = pex_settings(patients = 30, simulation_seed = 5, constrained = TRUE,
                              arrival = "runif(1, 0, 2)"),
      parameters = data.frame(name = c("c", "start"), value = c(20, 10)),
      items = data.frame(name = c("got", "seen", "cost", "q"), level = "patient_strategy",
                         expression = c("0", "0", "0", "0"), output = c(TRUE, TRUE, FALSE, FALSE)),
      events = data.frame(name = c("arrive", "leave")),
      outcomes = data.frame(variable = c("cost", "q"), kind = c("cost", "qaly"),
                            accrual = c("instant", "ongoing")),
      resources = data.frame(name = "doses", kind = "stock", expression = "start",
                             schedule = schedule),
      reactions = data.frame(
        event = c("", "arrive", "arrive", "arrive", "arrive", "leave"),
        action = c("schedule", "set", "set", "set", "schedule", "end"),
        target = c("arrive", "seen", "got", "cost", "leave", ""),
        expression = c("0", "stock_level(doses)", "ifelse(stock_level(doses) >= 1, 1, 0)",
                       "ifelse(got == 1, stock_add(doses, -1) * 0 + c, 0)", "time + 0.5", "")))
  }
  m <- stock_model("15; 0.1")
  expect_identical(pex_validate(m)$section, character(0))
  p <- pex_run(m)$patients
  p <- p[p$strategy == "A", ]
  p <- p[order(p$arrival), ]
  x <- 10
  at <- 0
  for (k in seq_len(nrow(p))) {
    level <- .pex_stock_path(x, 15, 0.1, p$arrival[k] - at)
    expect_equal(p$seen[k], level)
    if (level >= 1) {
      x <- level - 1
      at <- p$arrival[k]
    }
  }
  none <- pex_run(stock_model(""))$patients
  none <- none[none$strategy == "A", ]
  expect_identical(sort(none$seen, decreasing = TRUE)[1:10], as.numeric(10:1))
  bad <- stock_model("15")
  expect_match(pex_validate(bad)$message, "its flow cannot be read", fixed = TRUE, all = FALSE)
  bad <- m
  bad$settings$constrained <- FALSE
  expect_match(pex_validate(bad)$message, "a stock needs the patients to share it",
               fixed = TRUE, all = FALSE)
  bad <- m
  bad$items$expression[2L] <- "stock_add(doses, 1)"
  expect_match(pex_validate(bad)$message, "stock_add() can only be used in reactions",
               fixed = TRUE, all = FALSE)
})
