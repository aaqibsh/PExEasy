test_that("pex_verify passes a sound model and flags what it should", {
  m <- pex_example("hiv")
  v <- pex_verify(m, effects = c(rr_comb = 1), country = "GBR", age = 40)
  expect_s3_class(v, "pex_verify")
  expect_identical(v$status[v$check == "QALYs equal life years when every utility is 1"], "pass")
  expect_identical(v$status[v$check == "Costs are 0 when every cost is 0"], "pass")
  expect_identical(
    v$status[v$check == "Discounted results equal undiscounted ones without discounting"], "pass")
  expect_identical(
    v$status[v$check == "Strategies give the same health with the effects at their null values"],
    "pass")
  expect_false(any(v$status == "fail"))
  expect_identical(attr(v, "model"), m)
  expect_output(print(v), "Verification checks")

  plain <- pex_verify(m)
  expect_identical(plain$status[plain$check == "Life expectancy is below the general population's"],
                   "not run")

  same <- m
  same$transitions <- same$transitions[same$transitions$strategy == "Monotherapy", ]
  same$transitions <- rbind(same$transitions,
                            transform(same$transitions, strategy = "Combination"))
  same$state_values <- same$state_values[same$state_values$strategy == "Monotherapy", ]
  same$state_values <- rbind(same$state_values,
                             transform(same$state_values, strategy = "Combination"))
  w <- pex_verify(same)
  expect_identical(w$status[w$check == "Strategies differ in their results"], "check")

  expect_error(pex_verify(m, effects = c(nope = 1)), "does not have: nope")
  expect_error(pex_verify(m, country = "GBR"), "both 'country' and 'age'")
  expect_identical(.pex_parse_effects("hr = 1, rr=0.5"), c(hr = 1, rr = 0.5))
  expect_null(.pex_parse_effects("  "))
  expect_error(.pex_parse_effects("hr 1"), "equals sign")
})

test_that("pex_verify compares the quality of life with the general population's", {
  m <- pex_example("thr")
  status <- function(v) v$status[v$check == "Quality of life is below the general population's"]
  expect_identical(status(pex_verify(m)), "not run")
  expect_identical(status(pex_verify(m, country = "GBR", age = 60)), "pass")
  high <- m
  high$state_values$expression[high$state_values$value == "utility"] <- "0.99"
  v <- pex_verify(high, country = "GBR", age = 60)
  expect_identical(status(v), "check")
  expect_match(v$message[v$check == "Quality of life is below the general population's"],
               "above the general population's (at age 60, ", fixed = TRUE)
  expect_identical(status(pex_verify(pex_example("hiv"), country = "GBR", age = 40)), "not run")
})

