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

test_that("pex_general_qalys sums the years lived at each age times its utility", {
  years <- function(sex) {
    q <- pex_life_table("GBR", sex, start_age = 60)$q
    alive <- cumprod(c(1, 1 - c(q, rep(q[length(q)], 90 - length(q)))))
    (alive[-1] + alive[-91]) / 2
  }
  ym <- years("male")
  yf <- years("female")
  expect_equal(pex_general_qalys("GBR", 60, 1, discount = 0), sum(ym) / 2 + sum(yf) / 2)
  u <- data.frame(age = c(50, 70, 80), male = c(0.9, 0.8, 0.7), female = c(0.85, 0.75, 0.65))
  d <- 1.035^-(0:89)
  expect_equal(pex_general_qalys("GBR", 60, u, male_share = 0.4),
               0.4 * sum(ym * rep(u$male, c(10, 10, 70)) * d) +
                 0.6 * sum(yf * rep(u$female, c(10, 10, 70)) * d))
  expect_equal(pex_general_qalys("GBR", 60, 0.8, timing = "end"),
               pex_general_qalys("GBR", 60, 0.8) / 1.035)
  expect_error(pex_general_qalys("GBR", 60, data.frame(age = 65, utility = 0.8)),
               "start at age 65")
  expect_error(pex_general_qalys("GBR", 60.5, 0.8), "whole number")
  expect_error(pex_general_qalys("GBR", 60, 1.2), "from 0 to 1")
  expect_error(pex_general_qalys("Atlantis", 60, 0.8), "pex_general_qalys\\(\\): there is no")
})

test_that("a cause-deleted life table removes the cause's share of the hazard (D286)", {
  a <- pex_life_table("Japan", "female", start_age = 50)
  b <- pex_life_table("Japan", "female", start_age = 50, cause_share = 0.3)
  i <- a$q < 1
  expect_equal(-log(1 - b$q[i]), 0.7 * -log(1 - a$q[i]))
  s <- data.frame(age = c(0, 70), share = c(0.1, 0.4))
  d <- pex_life_table("Japan", "female", start_age = 50, cause_share = s)
  expect_equal(-log(1 - d$q[d$age == 80]), 0.6 * -log(1 - a$q[a$age == 80]))
  expect_error(pex_life_table("Japan", cause_share = 1), "cause_share")
})
