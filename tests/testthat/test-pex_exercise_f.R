test_that("exercises check each step and refuse files that are not exercises (D310)", {
  expect_identical(pex_exercises()$id, c("discounting", "correction", "first_model"))
  ex <- pex_exercise("discounting")
  m <- pex_example("hiv")
  expect_false(pex_check_step(m, ex, 1)$pass)
  m$settings$discount_costs <- 0.035
  m$settings$discount_effects <- 0.035
  expect_true(pex_check_step(m, ex, 1)$pass)
  expect_true(pex_check_step(m, ex, 2)$pass)
  s <- pex_run(m)$summary
  icer <- (s$cost[2] - s$cost[1]) / (s$qaly[2] - s$qaly[1])
  expect_true(pex_check_step(m, ex, 3, icer * 1.005)$pass)
  wrong <- pex_check_step(m, ex, 3, icer * 1.5)
  expect_false(wrong$pass)
  expect_false(grepl(format(signif(icer, 6), big.mark = ","), wrong$feedback, fixed = TRUE))
  f <- tempfile(fileext = ".json")
  on.exit(unlink(f), add = TRUE)
  writeLines(paste0('{"id": "x", "title": "X", "example": "hiv", "steps": [{"text": "Run it",',
                    ' "check": {"type": "runs"}}]}'), f)
  expect_true(pex_check_step(m, pex_exercise(file = f), 1)$pass)
  writeLines(paste0('{"id": "x", "title": "X", "steps": [{"text": "Bad",',
                    ' "check": {"type": "eval", "code": "1"}}]}'), f)
  expect_error(pex_exercise(file = f), "'check' needs a 'type'")
})
