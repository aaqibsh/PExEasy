test_that("find and replace matches whole names and numbers, or any text", {
  m <- unclass(pex_example("hiv"))
  m$calculations$expression[2] <- "n_AB / tot_A + tot_AB * 0.03 + rescale_prob(0.035, to = 0.03)"
  m <- .pex_as_model(m)
  ch <- .pex_formula_replacements(m, "0.03", "0.04")
  expect_identical(ch$after[ch$where == "p_AB"],
                   "n_AB / tot_A + tot_AB * 0.04 + rescale_prob(0.035, to = 0.04)")
  ch <- .pex_formula_replacements(m, "tot_A", "T_A")
  expect_true(all(grepl("T_A", ch$after)) && !any(grepl("T_AB", ch$after)))
  expect_identical(nrow(.pex_formula_replacements(m, "to", "x")), 0L)
  expect_identical(nrow(.pex_formula_replacements(m, "* 0.03", "* 0.05")), 1L)
  expect_false(all(.pex_formula_replacements(m, "tot_A", "tot_A +")$readable))
})

test_that("pex_replace_in_formulas() changes the model and refuses unreadable formulas", {
  m <- pex_example("hiv")
  m2 <- pex_replace_in_formulas(m, "tot_A", "(tot_A)")
  expect_identical(attr(m2, "replacements")$where, c("p_AB", "p_AC", "p_AD"))
  expect_equal(pex_run(m2)$summary, pex_run(m)$summary)
  expect_error(pex_replace_in_formulas(m, "tot_A", "tot_A +"), "cannot be read")
})

test_that("a whole name is not replaced where it is a function's own argument", {
  x <- unclass(pex_example("hiv"))
  x$functions <- data.frame(name = "adj", arguments = "p, rr", expression = "p * rr",
                            description = "")
  m <- .pex_as_model(x)
  expect_identical(pex_replace_in_formulas(m, "rr", "rr_new")$functions$expression, "p * rr")
  expect_identical(pex_add_waning(m, "rr", 2, 3)$functions$expression, "p * rr")
})
