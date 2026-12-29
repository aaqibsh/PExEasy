test_that("pex_fit_regression matches glm and refuses unsafe formulas (item 214)", {
  set.seed(1)
  d <- data.frame(age = round(runif(300, 40, 80)), sex = sample(c("F", "M"), 300, TRUE))
  d$event <- rbinom(300, 1, plogis(-6 + 0.07 * d$age + 0.4 * (d$sex == "M")))
  fit <- pex_fit_regression(d, "event ~ age + sex", "logistic")
  g <- stats::glm(event ~ age + sex, stats::binomial(), d)
  expect_equal(unname(fit$coefficients), unname(stats::coef(g)))
  expect_equal(unname(fit$vcov), unname(stats::vcov(g)))
  expect_error(pex_fit_regression(d, "event ~ system('x')", "logistic"), "may use only")
  expect_error(pex_fit_regression(d, "age ~ sex", "logistic"), "0 and 1")
  d$t <- runif(300, 0.5, 2)
  d$n <- rpois(300, d$t)
  p <- pex_fit_regression(d, "n ~ age", "poisson", exposure = "t")
  q <- stats::glm(n ~ age + offset(log(t)), stats::poisson(), d)
  expect_equal(unname(p$coefficients), unname(stats::coef(q)))
})

test_that("pex_add_regression writes a risk equation with its covariance (item 214)", {
  set.seed(1)
  d <- data.frame(age = round(runif(300, 40, 80)), sex = sample(c("F", "M"), 300, TRUE))
  d$event <- rbinom(300, 1, plogis(-6 + 0.07 * d$age + 0.4 * (d$sex == "M")))
  fit <- pex_fit_regression(d, "event ~ age + sex", "logistic")
  m <- pex_add_regression(pex_example("hiv"), fit, "p_ev", profile = list(age = 60, sex = "M"))
  expect_true(all(c("eta_p_ev", "p_ev") %in% m$calculations$name))
  expect_equal(m$parameters$value[m$parameters$name == "x_p_ev_sexM"], 1)
  expect_equal(nrow(m$correlations[grepl("^b_p_ev", m$correlations$parameter_1), ]), 3L)
  m2 <- pex_add_regression(pex_example("hiv"), fit, "p_ev",
                           profile = list(age = "40 + time", sex = "F"))
  expect_match(m2$calculations$expression[m2$calculations$name == "eta_p_ev"], "(40 + time)",
               fixed = TRUE)
  expect_error(pex_add_regression(pex_example("hiv"), fit, "p_ev", list(age = 60)), "sex")
})

test_that("pex_describe_data and pex_test_data summarise and test columns (item 228)", {
  d <- data.frame(cost = c(1200, 950, 3100, 2200, 1800, 2600, 900, 3000),
                  arm = rep(c("A", "B"), 4), age = c(60, 65, 70, 58, 62, 71, 55, 68))
  s <- pex_describe_data(d)
  expect_equal(s$mean[s$column == "cost"], mean(d$cost))
  expect_equal(dim(attr(s, "correlations")), c(2L, 2L))
  t <- pex_test_data(d, "cost", "arm")
  expect_equal(t$p_value, stats::t.test(cost ~ arm, d)$p.value)
  expect_equal(pex_test_data(d, "cost", "age")$estimate, stats::cor(d$cost, d$age))
  expect_error(pex_test_data(d, "arm", test = "pearson"), "does not fit")
})
