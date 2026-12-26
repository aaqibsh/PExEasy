test_that("pex_profile times each formula of a run (item 242)", {
  p <- pex_profile(pex_example("hiv"))
  expect_true(nrow(p$formulas) > 0L)
  expect_true(all(p$formulas$calls >= 1L))
  expect_gte(p$total, sum(p$formulas$seconds) - 1e-9)
  expect_false(isTRUE(PExEasy:::.pex_timer$on))
  expect_error(pex_profile(pex_example("hiv"), psa = -1), "whole number")
})
