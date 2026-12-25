test_that("pex_league_table follows the expansion path and the budget (D315)", {
  d <- data.frame(intervention = c("A", "B", "C low", "C high", "C bad", "D"),
                  cost = c(100, 300, 200, 500, 600, 400), effect = c(10, 15, 10, 20, 15, 5),
                  group = c("A", "B", "C", "C", "C", "D"))
  x <- pex_league_table(d, group = "group", budget = 650)
  expect_identical(x$intervention, c("A", "B", "C low", "C high", "D"))
  expect_equal(x$icer, c(10, 20, 20, 30, 80))
  expect_identical(x$replaces[4], "C low")
  expect_equal(x$cumulative_cost, c(100, 400, 600, 900, 1300))
  expect_equal(x$within_budget, c(TRUE, TRUE, TRUE, FALSE, FALSE))
  expect_identical(attr(x, "chosen"), c("A", "B", "C low"))
  expect_identical(attr(x, "left_out"), "C bad")
})

test_that("pex_mcda weighs the criteria's values and finds the weights' ranges (D316)", {
  p <- data.frame(option = c("X", "Y"), efficacy = c(0.8, 0.9), cost = c(10, 20))
  x <- pex_mcda(p, c(efficacy = 0.6, cost = 0.4), direction = c("higher", "lower"))
  expect_equal(x$total, c(40, 60))
  expect_equal(x$rank, c(2, 1))
  r <- attr(x, "weight_ranges")
  expect_equal(c(r$lower[1], r$upper[1]), c(0.51, 1))
  expect_error(pex_mcda(p, c(0.5, 0.5, 0.1)), "one value per criterion")
  t <- .pex_read_table_text("option, a\nX, 1\nY, 2.5")
  expect_identical(t$a, c(1, 2.5))
})
