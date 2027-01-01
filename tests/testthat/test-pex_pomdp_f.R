liv <- c("Healthy", "Sick", "Sicker")

test_that("pex_pomdp is the best policy when the observations show the state (item 262)", {
  ss <- pex_example("sick_sicker")
  shown <- diag(3)
  dimnames(shown) <- list(liv, liv)
  p <- pex_pomdp(ss, shown, beliefs = 30)
  expect_true(p$exact)
  expect_equal(p$values$nmb[1], p$values$nmb[2], tolerance = 1e-9)
  expect_lt(p$check, 1e-6)
})

test_that("pex_pomdp beats every strategy followed throughout (item 262)", {
  ss <- pex_example("sick_sicker")
  blind <- pex_pomdp(ss, matrix(1, 3, 1, dimnames = list(liv, "nothing")), beliefs = 30)
  expect_true(blind$exact)
  expect_gte(blind$values$nmb[1], max(blind$values$nmb[-(1:2)]))
  seen <- rbind(Healthy = c(well = 1, ill = 0, worse = 0),
                Sick = c(well = 0, ill = 0.8, worse = 0.2),
                Sicker = c(well = 0, ill = 0.2, worse = 0.8))
  p <- pex_pomdp(ss, seen, beliefs = 60)
  v <- p$values$nmb
  expect_gte(v[1], blind$values$nmb[1])
  expect_lte(v[1], v[2])
  expect_gte(v[1] + 3 * p$values$se[1], p$bound)
  expect_identical(p$hidden, c("Sick", "Sicker"))
  expect_equal(rowSums(matrix(p$shares$share, ncol = 4)), rep(1, 75))
  expect_silent(plot(p))
  expect_silent(plot(p, "shares"))
})

test_that("pex_pomdp takes a matrix per strategy and refuses unclear chances (item 262)", {
  ss <- pex_example("sick_sicker")
  test <- rbind(Healthy = c(well = 1, ill = 0), Sick = c(well = 0, ill = 1),
                Sicker = c(well = 0, ill = 1))
  none <- matrix(1, 3, 1, dimnames = list(liv, "nothing"))
  p <- pex_pomdp(ss, list(SoC = none, A = test, B = test, AB = test), beliefs = 30)
  expect_identical(p$observations, c("nothing", "well", "ill", "Dead"))
  expect_error(pex_pomdp(ss, list(SoC = none)), "no matrix for")
  expect_error(pex_pomdp(ss, test[1:2, ]), "no row for")
  expect_error(pex_pomdp(ss, test * 0.5), "add up to")
  expect_error(pex_pomdp(ss, test, beliefs = 2), "'beliefs'")
  expect_error(pex_pomdp(pex_example("cancer_psm"), test), "Markov cohort model")
})

test_that("pex_rl learns the best policy when the state is seen (item 262)", {
  r <- pex_rl(pex_example("hiv"), wtp = 20000, episodes = 5000, batch = 500)
  expect_lt(r$regret, 1e-6)
  expect_equal(r$agreement, 1)
  expect_identical(nrow(r$curve), 10L)
  expect_true(all(r$map[, 3:20] == "Monotherapy"))
  expect_named(r$policy, c("state", "cycle", "time", "strategy", "people"))
  expect_silent(plot(r))
  expect_silent(plot(r, "policy"))
  ss <- pex_rl(pex_example("sick_sicker"), episodes = 20000)
  expect_lt(ss$regret, 0.02 * abs(ss$values$nmb[2]))
  expect_error(pex_rl(pex_example("hiv"), explore = 2), "'explore'")
  expect_error(pex_rl(pex_example("hiv"), episodes = 100, batch = 200), "'batch'")
})

test_that("pex_rl() without a seed goes on with the session's random numbers (D417)", {
  m <- pex_example("hiv")
  set.seed(2)
  a <- pex_rl(m, wtp = 20000, episodes = 500, batch = 100, seed = NULL)
  b <- pex_rl(m, wtp = 20000, episodes = 500, batch = 100, seed = NULL)
  expect_false(identical(a, b))
})
