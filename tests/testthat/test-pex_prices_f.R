test_that("pex_inflate() uses the ratio of the index's years", {
  idx <- c(`2018` = 100, `2020` = 104, `2023` = 125)
  expect_equal(pex_inflate(c(500, 800), c(2018, 2020), 2023, index = idx),
               c(625, 800 * 125 / 104))
  expect_equal(pex_inflate(10, 2020, 2018, index = data.frame(year = c(2018, 2020),
                                                              index = c(50, 100))), 5)
  expect_error(pex_inflate(1, 2019, 2023, index = idx), "no value for 2019")
  expect_error(pex_inflate(1, 2018, 2023), "either 'country'")
  expect_error(pex_inflate(1, 2018, 2023, country = "GBR", index = idx), "either 'country'")
  expect_error(pex_inflate(1, 2018.5, 2023, index = idx), "whole number")
  expect_error(pex_inflate(1, 2018, 2023, index = c(`2018` = 0, `2023` = 1)), "above 0")
})

test_that("the World Bank's figures give ratios of their values", {
  gbr <- pex_price_index("gbr")
  v <- stats::setNames(gbr$value, gbr$year)
  expect_equal(pex_inflate(100, 2015, 2020, country = "United Kingdom"),
               100 * v[["2020"]] / v[["2015"]])
  cpi <- pex_price_index("GBR", "cpi")
  expect_equal(cpi$value[cpi$year == 2010], 100)
  ppp <- pex_price_index("GBR", "ppp")
  usa <- pex_price_index("USA", "deflator")
  expect_equal(pex_convert_currency(100, "USA", "GBR", 2015, 2020),
               100 * usa$value[usa$year == 2020] / usa$value[usa$year == 2015] *
                 ppp$value[ppp$year == 2020])
  expect_equal(pex_convert_currency(100, "GBR", "GBR", 2020), 100)
  expect_true(all(c("iso3", "country") %in% names(pex_price_index_countries())))
  expect_error(pex_inflate(1, 1950, 2020, country = "GBR"), "no value for 1950")
  expect_error(pex_inflate(1, 2015, 2020, country = "Atlantis"), "no country 'Atlantis'")
  expect_equal(pex_inflate(1, 2015, 2020, country = "venezuela"),
               pex_inflate(1, 2015, 2020, country = "VEN"))
  expect_error(pex_inflate(1, 2015, 2020, country = "Congo"), "could be Congo")
})

test_that("a cost parameter is converted with its ranges", {
  p <- data.frame(name = c("c_drug", "c_log", "p_x"), description = c("", "Old", ""),
                  value = c(100, 100, 0.2), dist = c("gamma", "lognormal", "beta"),
                  se = c(10, 0.1, 0.01), min = NA_real_, max = NA_real_,
                  dsa_low = c(80, 80, NA), dsa_high = c(120, 120, NA))
  out <- .pex_convert_parameter(p, 1L, 2, "converted from 100")
  expect_equal(unlist(out[1L, c("value", "se", "dsa_low", "dsa_high")]),
               c(value = 200, se = 20, dsa_low = 160, dsa_high = 240))
  expect_equal(out$source[1L], "Converted from 100")
  expect_equal(out$description, p$description)
  p$source <- c("", "Study A", "")
  out <- .pex_convert_parameter(p, 2L, 2, "converted from 100")
  expect_equal(out$se[2L], 0.1)
  expect_equal(out$source[2L], "Study A; converted from 100")
  x <- .pex_price_conversion(p[1L, ], "USA", "GBR", 2015, 2020, "ppp", "deflator")
  expect_equal(x$factor, pex_convert_currency(1, "USA", "GBR", 2015, 2020))
  expect_match(x$text, "(United Kingdom, 2020 prices)", fixed = TRUE)
  expect_match(.pex_price_conversion(p[3L, ], "USA", "GBR", 2015, 2020, "ppp",
                                     "deflator")$error, "not for costs")
})

test_that("pex_unit_costs brings a table to one price year and pex_add_unit_costs adds it (D317)", {
  u <- data.frame(item = c("Clinic visit", "Bed day"), cost = c(100, 400), year = c(2015, 2018),
                  country = "GBR", unit = c("per visit", "per day"), source = "My list",
                  license = "OGL v3")
  x <- pex_unit_costs(u, to_year = 2020)
  expect_equal(x$value[1], pex_inflate(100, 2015, 2020, country = "GBR"))
  expect_match(x$note[2], "2018, inflated to 2020", fixed = TRUE)
  m <- pex_add_unit_costs(pex_example("hiv"), u, to_year = 2020)
  p <- m$parameters[m$parameters$name == "c_clinic_visit", ]
  expect_equal(p$value, x$value[1])
  expect_match(p$source, "My list; GBR prices of 2015", fixed = TRUE)
  expect_match(p$source, "license: OGL v3", fixed = TRUE)
  expect_error(pex_add_unit_costs(m, u, to_year = 2020), "already has")
})
