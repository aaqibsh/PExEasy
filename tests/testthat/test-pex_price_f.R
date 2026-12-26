test_that("pex_price_curve prices a strategy from its PSA (D264)", {
  m <- pex_example("hiv")
  psa <- pex_run_psa(m, n_sim = 100, seed = 2)
  x <- pex_price_curve(psa, "c_lami", prices = c(0, 2086.5, 6000), wtp = 30000)
  nmb <- 30000 * psa$qaly - psa$cost
  expect_equal(x$curve$probability[2], mean(nmb[, 2] >= nmb[, 1]))
  m2 <- m
  m2$parameters$value[m2$parameters$name == "c_lami"] <- 2 * 2086.5
  psa2 <- pex_run_psa(m2, n_sim = 100, seed = 2)
  b <- mean((psa2$cost[, 2] - psa2$cost[, 1]) - (psa$cost[, 2] - psa$cost[, 1])) / 2086.5
  expect_equal(x$vbp$value_based_price, 2086.5 + mean(nmb[, 2] - nmb[, 1]) / b)
  expect_identical(x$strategy, "Combination")
  expect_error(pex_price_curve(psa, "rr_comb"), "QALYs change")
})

test_that("pex_headroom gives the value-based price and the headroom (D265)", {
  m <- pex_example("hiv")
  h <- pex_headroom(m, "c_lami", best = c(rr_comb = 0.2), wtp = 30000)
  nmb <- function(model, price) {
    model$parameters$value[model$parameters$name == "c_lami"] <- price
    s <- pex_run(model)$summary
    30000 * s$qaly - s$cost
  }
  at_vbp <- nmb(m, h$value_based_price)
  expect_equal(at_vbp[2], at_vbp[1], tolerance = 1e-8)
  best <- m
  best$parameters$value[best$parameters$name == "rr_comb"] <- 0.2
  at_head <- nmb(best, h$headroom)
  expect_equal(at_head[2], at_head[1], tolerance = 1e-8)
  expect_gt(h$headroom, h$value_based_price)
})

test_that("prices, headroom and implementation go into the report, methods and workbook (L36)", {
  m <- pex_example("hiv")
  psa <- pex_run_psa(m, n_sim = 30, seed = 1)
  pc <- pex_price_curve(psa, "c_lami", wtp = 30000)
  hr <- pex_headroom(m, "c_lami", best = c(rr_comb = 0), wtp = 30000)
  vi <- pex_implementation(psa, c(Monotherapy = 0.6, Combination = 0.4), wtp = 30000)
  expect_identical(attr(hr, "best"), c(rr_comb = 0))
  expect_identical(attr(vi, "n_sim"), 30L)
  h <- pex_report(m, psa = psa, price_curve = pc, headroom = hr, implementation = vi)
  expect_match(h, "Headroom of Combination", fixed = TRUE)
  expect_match(h, "Monotherapy 60% and Combination 40%", fixed = TRUE)
  md <- pex_methods(m, price_curve = pc, headroom = hr, implementation = vi)
  expect_match(md, "## Prices and implementation", fixed = TRUE)
  expect_match(md, "Fenwick E, Claxton K, Sculpher M", fixed = TRUE)
  sheets <- names(.pex_xlsx_sheets(m, pex_run(m), NULL, NULL, NULL, NULL,
                                   extra = list(price_curve = pc, headroom = hr,
                                                implementation = vi)))
  expect_true(all(c("Prices", "Headroom", "Implementation") %in% sheets))
  expect_error(pex_methods(m, headroom = data.frame(a = 1)), "result of pex_headroom")
})
