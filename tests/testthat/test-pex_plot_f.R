# Tests for R/pex_plot_f.R

test_that("plot functions draw without errors", {
  grDevices::pdf(NULL)
  on.exit(grDevices::dev.off())
  m <- pex_test_three_state()
  res <- pex_run(m)
  psa <- pex_run_psa(m, n_sim = 30, seed = 1)
  dsa <- pex_run_dsa(m)
  expect_invisible(pex_plot_trace(res))
  expect_invisible(pex_plot_trace(res, strategy = "New"))
  expect_invisible(pex_plot_tornado(pex_tornado(dsa, "New", wtp = 20000)))
  expect_invisible(pex_plot_ce_plane(psa, "New", wtp = 20000))
  expect_invisible(pex_plot_ceac(pex_ceac(psa, seq(0, 50000, 5000))))
  expect_invisible(pex_plot_evpi(pex_evpi(psa, seq(0, 50000, 5000))))
})

test_that("pex_plot_scenarios draws one strategy and refuses several", {
  grDevices::pdf(NULL)
  on.exit(grDevices::dev.off())
  m <- pex_add_scenarios(pex_example("sick_sicker"), data.frame(
    scenario = "No discounting", input = c("discount_costs", "discount_effects"),
    value = "0"))
  sc <- pex_run_scenarios(m)
  cmp <- pex_compare_scenarios(sc, "B")
  expect_invisible(pex_plot_scenarios(cmp))
  expect_invisible(pex_plot_scenarios(cmp, outcome = "icer", currency = "USD"))
  cmp <- cmp[c(1, 2, 2), ]
  cmp$icer[2] <- NA
  cmp$quadrant[2] <- "dominant (less or equally costly, more effective)"
  cmp$quadrant[3] <- "less costly, less effective"
  expect_invisible(pex_plot_scenarios(cmp, outcome = "icer"))
  expect_error(pex_plot_scenarios(pex_compare_scenarios(sc)), "one strategy")
})

test_that("pex_plot_threshold draws the net benefit curve", {
  grDevices::pdf(NULL)
  on.exit(grDevices::dev.off())
  th <- pex_threshold(pex_example("hiv"), "c_lami", "Combination", range = c(0, 10000))
  expect_invisible(pex_plot_threshold(th))
  expect_error(pex_plot_threshold(th$curve), "pex_threshold")
})

test_that("pex_plot_evppi draws one bar per parameter", {
  grDevices::pdf(NULL)
  on.exit(grDevices::dev.off())
  ev <- pex_evppi(pex_run_psa(pex_example("hiv"), n_sim = 300, seed = 1))
  expect_invisible(pex_plot_evppi(ev, currency = "GBP"))
  expect_invisible(pex_plot_evppi(ev[0, ]))
  expect_error(pex_plot_evppi(data.frame(parameter = "a", evppi = 1)), "pex_evppi")
})

test_that("state diagram SVG lists states and escapes text", {
  m <- pex_test_three_state()
  m$states$name[1] <- "Well <&> fine"
  m$transitions$from[m$transitions$from == "Healthy"] <- "Well <&> fine"
  m$transitions$to[m$transitions$to == "Healthy"] <- "Well <&> fine"
  svg <- pex_diagram_svg(m, strategy = "Old")
  expect_match(svg, "^<svg")
  expect_match(svg, "Well &lt;&amp;&gt; fine", fixed = TRUE)
  expect_match(svg, "Sick", fixed = TRUE)
  expect_false(grepl("<&>", svg, fixed = TRUE))
})
