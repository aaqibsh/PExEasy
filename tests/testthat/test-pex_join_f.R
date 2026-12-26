test_that("pex_join_simulations runs two simulations side by side (item 223)", {
  a <- pex_example("cancer_sim")
  a$settings$patients <- 200
  j <- pex_join_simulations(a, a, prefixes = c("x_", "y_"))
  expect_true(all(c("x_death", "y_death") %in% j$events$name))
  expect_equal(j$outcomes$kind[j$outcomes$variable == "qaly_joint"], "qaly")
  expect_equal(nrow(pex_validate(j)[pex_validate(j)$severity == "error", ]), 0L)
  one <- pex_run(a)$summary
  both <- pex_run(j)$summary
  expect_true(all(both$ly < one$ly))
  b <- a
  b$strategies$name[1L] <- "Other"
  expect_error(pex_join_simulations(a, b), "same strategies")
})
