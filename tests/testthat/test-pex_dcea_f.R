test_that("pex_dcea() shares the net health benefit as by hand", {
  m <- pex_example("hiv")
  d <- pex_dcea(m, patients = 1000)
  sm <- pex_run(m)$summary
  g <- pex_dcea_england()
  dq <- diff(sm$qaly)
  dc <- diff(sm$cost)
  net <- 200 * dq - g$opportunity_cost / sum(g$opportunity_cost) * 1000 * dc / m$settings$wtp
  expect_equal(d$groups$net_health, net)
  expect_equal(d$summary$net_health, sum(net))
  after <- g$health + net / g$population
  ede <- \(h, e) mean(h^(1 - e))^(1 / (1 - e))
  expect_equal(d$summary$welfare_atkinson,
               sum(g$population) * (ede(after, 10.95) - ede(g$health, 10.95)))
  kolm <- \(h, a) -log(mean(exp(-a * h))) / a
  expect_equal(d$summary$welfare_kolm,
               sum(g$population) * (kolm(after, 0.15) - kolm(g$health, 0.15)))
  r <- seq(0.1, 0.9, by = 0.2)
  sii <- \(h) unname(stats::coef(stats::lm(h ~ r))[2])
  expect_equal(d$summary$sii_reduction, sii(g$health) - sii(after))
  expect_identical(d$summary$quadrant, "More health, more inequality")
})

test_that("pex_dcea() with no aversion weighs every QALY the same", {
  d <- pex_dcea(pex_example("hiv"), patients = 1000, aversion = 0, kolm = 0)
  expect_equal(d$summary$welfare_atkinson, d$summary$net_health)
  expect_equal(d$summary$welfare_kolm, d$summary$net_health)
  expect_equal(.pex_dcea_ede_atkinson(c(1, 4), c(0.5, 0.5), 1), 2)
})

test_that("pex_dcea() finds the aversion where the welfare change turns sign", {
  h <- c(60, 70)
  after <- h + c(0.01, -0.005)
  w <- c(0.5, 0.5)
  e <- .pex_dcea_switch(h, after, w)
  expect_true(is.na(e))
  after <- h + c(-0.001, 0.003)
  e <- .pex_dcea_switch(h, after, w)
  expect_equal(.pex_dcea_ede_atkinson(after, w, e), .pex_dcea_ede_atkinson(h, w, e),
               tolerance = 1e-9)
})

test_that("pex_dcea() refuses what it cannot share", {
  m <- pex_example("hiv")
  expect_error(pex_dcea(m), "'patients'")
  expect_error(pex_dcea(m, patients = 10, threshold = 0), "'threshold'")
  expect_error(pex_dcea(m, patients = 10, aversion = -1), "'aversion'")
  expect_error(pex_dcea(m, patients = 10, use_subgroups = TRUE), "has no subgroup")
  g <- pex_dcea_england()
  g$health[2] <- 0
  expect_error(pex_dcea(m, g, patients = 10), "'health'")
  expect_error(pex_dcea(m, g[1, ], patients = 10), "two or more groups")
  expect_error(pex_dcea(m, patients = 10, intervention = "Monotherapy"), "must differ")
})

test_that("the app's box of groups reads back what it shows", {
  g <- pex_dcea_england()
  expect_equal(.pex_dcea_read(.pex_dcea_text(g)), g)
  expect_equal(.pex_dcea_read("a;10;60;1;2\nb;20;70;3;4")$population, c(10, 20))
  expect_error(.pex_dcea_read("a\t1\t2"), "five cells")
  expect_error(.pex_dcea_read("a\t1\t2\t3\tx\nb\t1\t2\t3\t4"), "must be numbers")
})

test_that("pex_plot_dcea() draws the plane", {
  d <- pex_dcea(pex_example("hiv"), patients = 1000)
  f <- tempfile(fileext = ".png")
  on.exit(unlink(f))
  grDevices::png(f)
  expect_identical(pex_plot_dcea(d), d)
  grDevices::dev.off()
  expect_error(pex_plot_dcea(list()), "pex_dcea object")
})

test_that("pex_dcea_groups builds groups from a life table and ratios (D283)", {
  g <- pex_dcea_groups("Spain", c("Low", "High"), c(1.5, 0.8), c(0.95, 1), utility = 1)
  expect_true(g$health[1L] < g$health[2L])
  one <- pex_dcea_groups("Spain", c("A", "B"), 1, utility = 1)
  lt <- pex_life_table("Spain", "both")
  s <- cumprod(c(1, 1 - lt$q))
  expect_equal(one$health[1L], sum((head(s, -1) + s[-1]) / 2), tolerance = 1e-10)
  expect_equal(g$patients, c(0.5, 0.5))
})

test_that("pex_ecea gives spending and catastrophic cases averted by group (D284)", {
  r <- pex_run(pex_example("hiv"))
  g <- data.frame(group = c("Poorest", "Middle", "Richest"), patients = c(500, 300, 200),
                  income = c(4000, 12000, 40000), oop_comparator = 0.6, oop_strategy = 0.1)
  e <- pex_ecea(r, g, threshold = 0.25)
  cy <- r$cycles_by_category
  c0 <- sum(cy$cost[cy$strategy == "Monotherapy" & cy$time < 1])
  c1 <- sum(cy$cost[cy$strategy == "Combination" & cy$time < 1])
  expect_equal(e$oop_averted[1:3], g$patients * (0.6 * c0 - 0.1 * c1))
  expect_equal(e$catastrophic_comparator[1:3], g$patients * (g$income < 0.6 * c0 / 0.25))
  s <- pex_ecea(r, g, threshold = 0.25, income_sd = 0.5)
  expect_true(all(s$catastrophic_comparator[1:3] > 0 &
                    s$catastrophic_comparator[1:3] < g$patients))
  expect_equal(e$oop_averted[4L], sum(e$oop_averted[1:3]))
})

test_that("pex_dcea_psa repeats the distributional analysis per sample (D285)", {
  m <- pex_example("hiv")
  psa <- pex_run_psa(m, n_sim = 50)
  d <- pex_dcea_psa(psa, patients = 1000)
  expect_equal(nrow(d$samples), 50L)
  expect_equal(sum(d$quadrants$share), 1)
  i <- 7L
  one <- m
  inc_c <- psa$cost[i, 2L] - psa$cost[i, 1L]
  inc_q <- psa$qaly[i, 2L] - psa$qaly[i, 1L]
  g <- pex_dcea_england()
  net <- 1000 * (g$patients / sum(g$patients) * inc_q -
                   g$opportunity_cost / sum(g$opportunity_cost) * inc_c / m$settings$wtp)
  expect_equal(d$samples$net_health[i], sum(net))
})
