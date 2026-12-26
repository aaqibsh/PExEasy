test_that("units carried through formulas find a cost added to a probability", {
  m <- pex_example("hiv")
  m$parameters$unit[startsWith(m$parameters$name, "n_")] <- "count"
  m$parameters$unit[m$parameters$name %in% c("c_zido", "c_lami")] <- "cost"
  m$parameters$unit[m$parameters$name == "rr_comb"] <- "ratio"
  ok <- pex_check_units(m)
  expect_equal(nrow(ok), 0L)
  expect_identical(attr(ok, "calculations")[["p_AB"]], "no unit")
  expect_identical(attr(ok, "calculations")[["c_lami_t"]], "cost")
  bad <- m
  bad$transitions$expression[2] <- paste(bad$transitions$expression[2], "+ c_zido")
  found <- pex_check_units(bad)
  expect_match(found$problem, "adds no unit and cost")
  expect_true(any(pex_validate(bad)$section == "Units"))
  s <- pex_example("sick_sicker")
  s$parameters$unit[s$parameters$name %in% c("r_HD", "r_HS1", "r_S1H", "r_S1S2")] <- "per year"
  s$parameters$unit[startsWith(s$parameters$name, "hr_")] <- "ratio"
  s$parameters$unit[startsWith(s$parameters$name, "c_")] <- "cost"
  s$parameters$unit[startsWith(s$parameters$name, "u_")] <- "utility"
  expect_equal(nrow(pex_check_units(s)), 0L)
  s2 <- s
  s2$calculations$expression[1] <- "exp(r_HD)"
  expect_match(pex_check_units(s2)$problem[1], "exp\\(\\) takes a value without a unit")
  expect_error(pex_check_units(pex_example("ssd_sim")), "simulations")
})
