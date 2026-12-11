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
