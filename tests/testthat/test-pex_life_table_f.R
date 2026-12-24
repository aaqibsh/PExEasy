test_that("pex_life_table gives a country's yearly probabilities of death", {
  male <- pex_life_table("BDI", "male")
  expect_identical(male$age, 0:100)
  expect_equal(male$q[1:3], c(0.03871192, 0.0033834, 0.00362605))
  expect_identical(pex_life_table("burundi", "male"), male)
  expect_true(all(male$q > 0 & male$q < 1))
  female <- pex_life_table("BDI", "female", start_age = 50)
  expect_identical(female$age, 50:100)
  male50 <- male$q[male$age >= 50]
  both <- pex_life_table("BDI", "both", male_share = 0.4, start_age = 50)
  expect_equal(both$q[1], 0.4 * male50[1] + 0.6 * female$q[1])
  alive_male <- 0.4 * (1 - male50[1])
  alive_female <- 0.6 * (1 - female$q[1])
  expect_equal(both$q[2], (alive_male * male50[2] + alive_female * female$q[2]) /
                 (alive_male + alive_female))
  expect_equal(pex_life_table("BDI", "both", male_share = 1)$q, male$q)
  expect_identical(nrow(pex_life_table_countries()), 237L)
  expect_error(pex_life_table("Engand"), "no life table of 'Engand'")
  expect_error(pex_life_table("GBR", start_age = 40.5), "whole number from 0 to 100")
  expect_error(pex_life_table("GBR", male_share = 2), "number from 0 to 1")
})

test_that("pex_add_life_table adds a life table to a model's lookup tables", {
  m <- pex_add_life_table(pex_example("thr"), "GBR", "female", start_age = 30,
                          name = "uk_female")
  rows <- m$tables$name == "uk_female"
  expect_equal(m$tables$x[rows], 30:100)
  expect_equal(m$tables$y[rows], pex_life_table("GBR", "female", start_age = 30)$q)
  m <- pex_add_life_table(m, "GBR", "male", start_age = 40, name = "uk_female")
  expect_equal(sum(m$tables$name == "uk_female"), 61)
  expect_equal(sum(m$tables$name == "mr_male"), 6)
  expect_error(pex_add_life_table(m, "GBR", name = "1table"), "must start with a letter")
})

test_that("a Gompertz curve fitted to a life table keeps its years lived", {
  lt <- pex_life_table("JPN", "female", start_age = 60)
  fit <- .pex_gompertz_from_life_table(lt)
  expect_equal(fit$years, sum(fit$alive_table[-41] + fit$alive_table[-1]) / 2)
  t <- seq(0, 40, by = 0.001)
  s <- exp(-fit$h0 / fit$shape * expm1(fit$shape * t))
  expect_equal(sum(diff(t) * (s[-1] + s[-length(s)]) / 2), fit$years, tolerance = 1e-6)
  expect_equal(fit$doubling, log(2) / fit$shape)
  expect_true(fit$doubling > 5 && fit$doubling < 9)
  expect_lt(max(abs(fit$alive_curve - fit$alive_table)), 0.05)
  expect_null(.pex_gompertz_from_life_table(lt[1, ]))
})
