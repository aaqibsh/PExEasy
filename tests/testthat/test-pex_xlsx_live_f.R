test_that("formulas become Excel formulas that keep R's precedence and arguments (D384)", {
  ctx <- list(ref = function(nm) nm,
              table = function(nm) list(keys = "life_keys", values = "life_values", n = 3))
  tr <- function(f) .pex_xl_formula(.pex_parse(f, "a formula"), ctx)
  expect_equal(tr("-2^2"), "-(2^2)")
  expect_equal(tr("2^3^2"), "2^(3^2)")
  expect_equal(tr("a - (b - c)"), "a-(b-c)")
  expect_equal(tr("rate_to_prob(r, 0.5)"), "1-EXP(-r*0.5)")
  expect_equal(tr("pgamma(x, 2, scale = 3)"), "GAMMA.DIST(x,2,3,TRUE)")
  expect_equal(tr("pnorm(q, lower.tail = FALSE)"), "NORM.S.DIST(-((q-0)/1),TRUE)")
  expect_equal(tr("lookup(life, age + time)"), "INDEX(life_values,MATCH((age+time),life_keys,1))")
  expect_equal(tr("surv_weibull(time, 1.5, 8)"), "EXP(-((time/8)^1.5))")
  expect_error(tr("digamma(x)"), "digamma\\(\\) has no Excel formula")
})

test_that("Excel names mark names that read as cells and differ whatever their case", {
  namer <- .pex_xl_namer("cycle_length")
  expect_equal(namer("c1"), "_c1")
  expect_equal(namer("p_death"), "p_death")
  expect_equal(namer("P_death"), "P_death_")
  expect_equal(namer("Cycle_length"), "Cycle_length_")
})

test_that("numbers in formulas read back as the same double", {
  for (x in c(0.1, 1 / 3, 0.975, 123456.789, 1e-20, 2.5e15)) {
    expect_identical(as.numeric(.pex_xl_num(x)), x)
  }
  expect_equal(.pex_xl_num(0.975), "0.975")
})
