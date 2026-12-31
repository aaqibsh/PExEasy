test_that("pex_profile times each formula of a run (item 242)", {
  p <- pex_profile(pex_example("hiv"))
  expect_true(nrow(p$formulas) > 0L)
  expect_true(all(p$formulas$calls >= 1L))
  expect_gte(p$total, sum(p$formulas$seconds) - 1e-9)
  expect_false(isTRUE(PExEasy:::.pex_timer$on))
  expect_error(pex_profile(pex_example("hiv"), psa = -1), "whole number")
})

test_that("pex_profile() reports the memory of the base case and the PSA (survey L52)", {
  p <- pex_profile(pex_example("hiv"), psa = 20)
  expect_identical(p$memory$part, c("Base case", "PSA"))
  expect_true(all(p$memory$peak_mb >= 0) && all(p$memory$result_mb > 0))
  expect_output(print(p), "Memory (R's, in MB)", fixed = TRUE)
  expect_identical(nrow(pex_profile(pex_example("hiv"))$memory), 1L)
})
