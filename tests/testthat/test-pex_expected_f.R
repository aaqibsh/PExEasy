test_that("pex_set_expected() keeps the results and pex_check_expected() checks them", {
  m <- pex_set_expected(pex_example("hiv"))
  expect_equal(nrow(m$expected), 6L)
  x <- pex_check_expected(m)
  expect_s3_class(x, "pex_expected")
  expect_true(all(x$holds))
  m2 <- m
  m2$parameters$value[1] <- m2$parameters$value[1] * 1.1
  expect_false(all(pex_check_expected(m2)$holds))
  expect_output(print(pex_check_expected(m2)), "of 6 expected results hold")
})

test_that("tolerances and outcomes of the expected results", {
  m <- pex_example("hiv")
  m <- pex_set_expected(m, outcomes = c("cost", m$cost_categories$name[1]), tolerance = 1)
  x <- pex_check_expected(m)
  expect_true(all(x$tolerance == 1))
  m$expected$value[1] <- m$expected$value[1] + 0.5
  expect_true(pex_check_expected(m)$holds[1])
  m$expected$value[1] <- m$expected$value[1] + 1
  expect_false(pex_check_expected(m)$holds[1])
  expect_error(pex_check_expected(pex_example("hiv")), "no expected results")
  expect_error(pex_set_expected(pex_example("hiv"), outcomes = "nonsense"), "outcomes")
})

test_that("the checks point out expected rows that cannot hold", {
  m <- pex_example("hiv")
  m$expected <- data.frame(strategy = c("Nobody", "Monotherapy"), outcome = c("cost", "money"),
                           value = c(1, 2), tolerance = NA, note = "")
  v <- pex_validate(m)
  expect_true(any(grepl("Expected results row 1 is not for a strategy", v$message)))
  expect_true(any(grepl("Expected results row 2 has an outcome", v$message)))
  expect_equal(v$severity[grepl("Expected results", v$message)], c("warning", "warning"))
})

test_that("expected results go into model files and the R script", {
  m <- pex_set_expected(pex_example("hiv"))
  back <- pex_from_json(pex_to_json(m))
  expect_equal(back$expected, m$expected)
  expect_match(pex_to_r_script(m), "pex_check_expected(model, results)", fixed = TRUE)
})
