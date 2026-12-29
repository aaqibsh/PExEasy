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
  expect_invisible(pex_plot_expected_loss(pex_expected_loss(psa, seq(0, 50000, 5000))))
  expect_invisible(pex_plot_expected_loss(pex_expected_loss(psa, seq(0, 50000, 5000)),
                                          log_y = FALSE))
})

test_that("pex_plot_ceac draws one panel per scenario, read by its name", {
  all <- pex_run_psa_scenarios(pex_example("hiv"), n_sim = 30, seed = 1)
  ceac <- pex_ceac(all, seq(0, 50000, 5000))
  grDevices::png(tempfile(fileext = ".png"), width = 900, height = 700, res = 96)
  on.exit(grDevices::dev.off())
  panels <- .pex_record_readout(function() pex_plot_ceac(ceac, currency = "GBP"))
  expect_identical(vapply(panels, `[[`, "", "name"), names(all$runs))
})

test_that("acceptability, expected loss and EVPI plots refuse other objects", {
  psa <- pex_run_psa(pex_test_three_state(), n_sim = 20, seed = 1)
  expect_error(pex_plot_ceac(psa), "'ceac' must be a data frame from pex_ceac().",
               fixed = TRUE)
  expect_error(pex_plot_expected_loss(pex_ceac(psa, 0)),
               "'loss' must be a data frame from pex_expected_loss().", fixed = TRUE)
  expect_error(pex_plot_evpi(psa), "'evpi' must be a data frame from pex_evpi().",
               fixed = TRUE)
})

test_that("acceptability, expected loss and EVPI plots refuse empty results", {
  expect_error(pex_plot_evpi(data.frame(wtp = numeric(0), evpi = numeric(0))),
               "'evpi' must be a data frame from pex_evpi().", fixed = TRUE)
  expect_error(pex_plot_ceac(data.frame(wtp = 1, strategy = "A", prob = 1, optimal = TRUE)[0, ]),
               "'ceac' must be a data frame from pex_ceac().", fixed = TRUE)
})

test_that("value of information plots say whether values are per person", {
  drawn_text <- pex_drawn_text
  psa <- pex_run_psa(pex_example("hiv"), n_sim = 300, seed = 1)
  wtp <- seq(0, 50000, 5000)
  expect_match(drawn_text(function() pex_plot_evpi(pex_evpi(psa, wtp))),
               "EVPI per person", fixed = TRUE)
  expect_match(drawn_text(function() pex_plot_evpi(pex_evpi(psa, wtp, population = 1e4))),
               "Population EVPI", fixed = TRUE)
  expect_match(drawn_text(function() pex_plot_evppi(pex_evppi(psa))),
               "EVPPI per person", fixed = TRUE)
  expect_match(drawn_text(function() pex_plot_evppi(pex_evppi(psa, population = 1e4))),
               "Population EVPPI", fixed = TRUE)
  log_loss <- drawn_text(function() pex_plot_expected_loss(pex_expected_loss(psa, wtp)))
  expect_match(log_loss, "Expected loss per person", fixed = TRUE)
  expect_match(log_loss, "log scale", fixed = TRUE)
  expect_match(drawn_text(function() {
    pex_plot_expected_loss(pex_expected_loss(psa, wtp, population = 1e4), log_y = FALSE)
  }), "Population expected loss", fixed = TRUE)
})

test_that("pex_plot_expected_loss draws losses of 0 on a linear scale", {
  grDevices::pdf(NULL)
  on.exit(grDevices::dev.off())
  x <- matrix(c(10, 20, 30), 3, 2)
  psa <- structure(list(strategies = c("A", "B"), cost = x, qaly = x / 10),
                   class = "pex_psa")
  el <- pex_expected_loss(psa, c(0, 1000))
  expect_equal(el$loss, c(0, 0, 0, 0))
  expect_invisible(pex_plot_expected_loss(el))
  expect_false(graphics::par("ylog"))
})

test_that("pex_plot_convergence draws the running mean of each strategy", {
  grDevices::pdf(NULL)
  on.exit(grDevices::dev.off())
  conv <- pex_convergence(pex_run_psa(pex_example("sick_sicker"), n_sim = 200, seed = 1))
  expect_invisible(pex_plot_convergence(conv, currency = "USD"))
  expect_invisible(pex_plot_convergence(conv[0, ]))
  one <- pex_convergence(pex_run_psa(pex_test_three_state(), n_sim = 1, seed = 1))
  expect_invisible(pex_plot_convergence(one))
  expect_error(pex_plot_convergence(data.frame(n = 1)), "pex_convergence")
})

test_that("pex_plot_horizon draws each outcome against the time horizon", {
  grDevices::pdf(NULL)
  on.exit(grDevices::dev.off())
  h <- pex_horizon(pex_run(pex_example("sick_sicker")))
  for (o in c("inmb", "inc_cost", "inc_qaly")) {
    expect_invisible(pex_plot_horizon(h, o, currency = "USD"))
  }
  expect_invisible(pex_plot_horizon(pex_horizon(pex_run(pex_test_two_state()))))
  expect_error(pex_plot_horizon(h, "icer"), "inmb")
  expect_error(pex_plot_horizon(data.frame(cycle = 1)), "pex_horizon")
})

test_that("pex_plot_budget_impact draws the costs of each year with both mixes", {
  bia <- pex_budget_impact(pex_run(pex_test_budget()))
  txt <- pex_drawn_text(function() expect_invisible(pex_plot_budget_impact(bia, "GBP")))
  expect_match(txt, "(Current mix) Tj", fixed = TRUE)
  expect_match(txt, "(New mix) Tj", fixed = TRUE)
  expect_match(txt, "(+20,000) Tj", fixed = TRUE)
  expect_error(pex_plot_budget_impact(data.frame(year = 1)), "pex_budget_impact", fixed = TRUE)
})

test_that("pex_plot_budget_impact draws a PSA's budget impact with its interval", {
  bia <- pex_budget_impact(pex_run_psa(pex_test_budget_psa(), n_sim = 40, seed = 3))
  txt <- pex_drawn_text(function() expect_invisible(pex_plot_budget_impact(bia)))
  expect_match(txt, "(Budget impact of each year: mean and 95% interval) Tj", fixed = TRUE)
  expect_match(txt, "(Budget impact per year \\(GBP\\)) Tj", fixed = TRUE)
  expect_match(txt, paste0("(+", .pex_num_label(bia$years$impact[1], 3), ") Tj"), fixed = TRUE)
  expect_false(grepl("(Current mix) Tj", txt, fixed = TRUE))
})

test_that("pex_plot_budget_impact draws the total budget impact of each scenario", {
  m <- pex_add_scenarios(pex_test_budget(), data.frame(
    scenario = c("Riskier", "Short"), input = c("p_A", "time_horizon"), value = c("0.3", "2")))
  bia <- pex_budget_impact(pex_run_scenarios(m))
  txt <- pex_drawn_text(function() {
    expect_identical(withVisible(pex_plot_budget_impact(bia, "USD"))$visible, FALSE)
  })
  for (x in c("(Total budget impact over 3 years) Tj", "(Total budget impact \\(USD\\)) Tj",
              "(Riskier) Tj", "(Short) Tj", "(not computed) Tj", "(Base case 86.4K) Tj")) {
    expect_match(txt, x, fixed = TRUE, useBytes = TRUE)
  }
  expect_false(grepl("(Current mix) Tj", txt, fixed = TRUE, useBytes = TRUE))
  first <- pex_budget_impact(pex_run_scenarios(m), budget = m$budget[m$budget$year == 1, ])
  txt <- pex_drawn_text(function() pex_plot_budget_impact(first))
  expect_match(txt, "(Total budget impact over 1 year) Tj", fixed = TRUE, useBytes = TRUE)
  expect_match(txt, "(Total budget impact \\(GBP\\)) Tj", fixed = TRUE, useBytes = TRUE)
})

test_that("pex_plot_survival draws each curve and returns them", {
  grDevices::pdf(NULL)
  on.exit(grDevices::dev.off())
  res <- pex_run(pex_example("cancer_psm"))
  expect_invisible(curves <- pex_plot_survival(res))
  expect_named(curves, c("Standard care", "New drug"))
  expect_named(curves[[2]], c("time", "Progression-free", "Alive (overall survival)"))
  expect_equal(curves[[2]]$time, (0:240) / 12)
  expect_equal(curves[[2]][["Alive (overall survival)"]], 1 - res$trace[["New drug"]][, "Death"])
  expect_named(pex_plot_survival(res, "New drug"), "New drug")
  expect_invisible(pex_plot_survival(pex_run(pex_test_three_state())))
  expect_error(pex_plot_survival(res, "Nope"), "Nope")
  expect_error(pex_plot_survival(pex_example("hiv")), "pex_run")
})

test_that("pex_plot_survival draws the observed survival over the curves", {
  m <- pex_add_observed(pex_test_psm(), data.frame(
    strategy = c("A", "B"), curve = c("PF", ""), time = c(1, 8), survival = c(0.7, 0.4)))
  res <- pex_run(m)
  both <- pex_drawn_text(function() pex_plot_survival(res))
  expect_match(both, "(Observed) Tj", fixed = TRUE)
  expect_match(both, "(8) Tj", fixed = TRUE)
  expect_match(pex_drawn_text(function() pex_plot_survival(res, "A")), "(Observed) Tj",
               fixed = TRUE)
  without <- pex_drawn_text(function() pex_plot_survival(pex_run(pex_test_psm())))
  expect_false(grepl("Observed", without, fixed = TRUE))
  expect_false(grepl("(8) Tj", without, fixed = TRUE))
})

test_that("pex_plot_frontier marks the strategies on the efficiency frontier", {
  grDevices::pdf(NULL)
  on.exit(grDevices::dev.off())
  res <- pex_run(pex_example("sick_sicker"))
  fr <- expect_invisible(pex_plot_frontier(res))
  expect_equal(fr$status[match(c("SoC", "B", "A", "AB"), fr$strategy)],
               c("reference", "frontier", "dominated", "frontier"))
  expect_invisible(pex_plot_frontier(pex_run(pex_example("hiv"))))
  one <- res
  one$summary <- res$summary[1, ]
  expect_equal(pex_plot_frontier(one)$status, "reference")
  many <- res
  many$summary <- res$summary[rep(1:4, 3), ]
  many$summary$strategy <- paste("Strategy", 1:12)
  many$summary$qaly <- many$summary$qaly + 1:12 / 10
  many$summary[12, c("cost", "qaly")] <- many$summary[11, c("cost", "qaly")]
  fr <- pex_plot_frontier(many)
  expect_equal(nrow(fr), 12)
  expect_true("identical" %in% fr$status)
  expect_error(pex_plot_frontier(res$summary), "pex_results")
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

test_that("pex_plot_subgroups draws a bar per subgroup, or their spread above 30", {
  grDevices::pdf(NULL)
  on.exit(grDevices::dev.off())
  m <- pex_set_subgroups(pex_test_three_state(), data.frame(hr_new = c(0.5, 0.8)),
                         names = c("Frail", "Fit"), weights = c(1, 3))
  cmp <- pex_compare_subgroups(pex_run_subgroups(m))
  expect_invisible(pex_plot_subgroups(cmp))
  expect_gt(graphics::par("usr")[4], 2.5)
  expect_invisible(pex_plot_subgroups(cmp, outcome = "icer", currency = "USD"))
  many <- pex_set_subgroups(pex_test_three_state(),
                            data.frame(hr_new = seq(0.3, 1.2, length.out = 31)))
  cmp_many <- pex_compare_subgroups(pex_run_subgroups(many))
  expect_invisible(pex_plot_subgroups(cmp_many))
  expect_lt(graphics::par("usr")[4], 1.5)
  expect_invisible(pex_plot_subgroups(cmp_many, outcome = "inc_qaly"))
  two <- rbind(cmp, transform(cmp, strategy = "Other"))
  expect_error(pex_plot_subgroups(two), "one strategy")
  expect_error(pex_plot_subgroups(cmp[, 1:4]), "pex_compare_subgroups")
})

test_that("pex_plot_subgroups draws the spread of many subgroups without the population row", {
  grDevices::pdf(NULL)
  on.exit(grDevices::dev.off())
  many <- pex_set_subgroups(pex_test_three_state(),
                            data.frame(hr_new = seq(0.3, 1.2, length.out = 31)))
  cmp <- pex_compare_subgroups(pex_run_subgroups(many))
  expect_invisible(pex_plot_subgroups(cmp[cmp$subgroup != "Population", ], outcome = "icer"))
  expect_invisible(pex_plot_subgroups(cmp[cmp$subgroup != "Population", ]))
})

test_that("pex_plot_threshold draws the net benefit curve", {
  grDevices::pdf(NULL)
  on.exit(grDevices::dev.off())
  th <- pex_threshold(pex_example("hiv"), "c_lami", "Combination", range = c(0, 10000))
  expect_invisible(pex_plot_threshold(th))
  expect_error(pex_plot_threshold(th$curve), "pex_threshold")
})

test_that("pex_plot_twoway maps the optimal strategy", {
  grDevices::pdf(NULL)
  on.exit(grDevices::dev.off())
  ss <- pex_twoway(pex_example("sick_sicker"), "c_trtA", "c_trtB",
                   x_range = c(0, 30000), y_range = c(0, 30000), n = 11)
  expect_setequal(unique(ss$grid$optimal), c("SoC", "A", "B", "AB"))
  expect_invisible(pex_plot_twoway(ss))
  hiv <- pex_example("hiv")
  expect_invisible(pex_plot_twoway(pex_twoway(hiv, "rr_comb", "c_med_A")))
  one <- pex_twoway(hiv, "rr_comb", "c_med_A", wtp = 1e6, n = 5)
  expect_equal(unique(one$grid$optimal), "Combination")
  expect_invisible(pex_plot_twoway(one))
  expect_error(pex_plot_twoway(ss$grid), "pex_twoway")
})

test_that("pex_plot_twoway maps the incremental net benefit and the probability", {
  grDevices::pdf(NULL)
  on.exit(grDevices::dev.off())
  hiv <- pex_example("hiv")
  tw <- pex_twoway(hiv, "c_lami", "rr_comb", x_range = c(0, 10000), n = 5)
  expect_invisible(pex_plot_twoway(tw, "inmb"))
  expect_error(pex_plot_twoway(tw, "probability"), "two-way PSA")
  expect_error(pex_plot_twoway(tw, "inmb", strategy = .pex_comparator(hiv)), "comparator")
  psa <- pex_twoway(hiv, "c_lami", "rr_comb", x_range = c(0, 10000), n = 3, n_sim = 10)
  expect_invisible(pex_plot_twoway(psa, "probability"))
  expect_invisible(pex_plot_twoway(psa))
})

test_that("pex_plot_evppi draws one bar per parameter", {
  grDevices::pdf(NULL)
  on.exit(grDevices::dev.off())
  ev <- pex_evppi(pex_run_psa(pex_example("hiv"), n_sim = 300, seed = 1))
  expect_invisible(pex_plot_evppi(ev, currency = "GBP"))
  expect_invisible(pex_plot_evppi(ev[0, ]))
  expect_error(pex_plot_evppi(data.frame(parameter = "a", evppi = 1)), "pex_evppi")
})

test_that("pex_plot_evppi shows groups of parameters in their own colour", {
  psa <- pex_run_psa(pex_example("hiv"), n_sim = 300, seed = 1)
  ev <- pex_evppi(psa, parameters = list("rr_comb", Costs = c("c_med_A", "c_med_B")))
  grouped <- pex_drawn_text(function() pex_plot_evppi(ev))
  expect_match(grouped, "(Group of parameters) Tj", fixed = TRUE)
  expect_match(grouped, "(One parameter) Tj", fixed = TRUE)
  single <- pex_drawn_text(function() pex_plot_evppi(pex_evppi(psa)))
  expect_false(grepl("Group of parameters", single, fixed = TRUE))
})

test_that("pex_plot_evsi draws the EVSI by sample size under its EVPPI", {
  m <- pex_test_three_state()
  k <- m$parameters$name == "c_new"
  m$parameters$value[k] <- pex_threshold(m, "c_new", "New", range = c(-1e4, 1e5))$thresholds
  psa <- pex_run_psa(m, n_sim = 300, seed = 1)
  ev <- pex_evsi(psa, "p_SD")
  grDevices::pdf(NULL)
  on.exit(grDevices::dev.off())
  expect_invisible(pex_plot_evsi(ev, currency = "GBP"))
  drawn <- pex_drawn_text(function() pex_plot_evsi(ev))
  expect_match(drawn, "(EVSI per person) Tj", fixed = TRUE)
  expect_match(drawn, "(People in the study) Tj", fixed = TRUE)
  expect_match(drawn, "(EVPPI ", fixed = TRUE)
  trial <- pex_drawn_text(function() {
    pex_plot_evsi(pex_evsi(psa, c("p_SD", "u_S"), "trial_binary", population = 1e4))
  })
  expect_match(trial, "(Population EVSI) Tj", fixed = TRUE)
  expect_match(trial, "(People per group) Tj", fixed = TRUE)
  none <- pex_evsi(pex_run_psa(pex_test_three_state(), n_sim = 300, seed = 1), "p_SD")
  expect_equal(none$evsi, rep(0, 7))
  expect_match(pex_drawn_text(function() pex_plot_evsi(none)), "cannot change the decision",
               fixed = TRUE)
  expect_error(pex_plot_evsi(data.frame(n = 1, evsi = 1)),
               "'evsi' must be a data frame from pex_evsi().", fixed = TRUE)
})

test_that("pex_plot_enbs draws the population EVSI, the study's cost and the ENBS", {
  ev <- structure(data.frame(n = c(10, 20, 40), evsi = c(1, 2, 2.5)), wtp = 2200, evpi = 5,
                  evppi = 3, population = 1, design = "binary", parameters = "p", seed = 1)
  en <- pex_enbs(ev, 10, 1, 100)
  grDevices::pdf(NULL)
  on.exit(grDevices::dev.off())
  expect_invisible(pex_plot_enbs(en, currency = "GBP"))
  drawn <- pex_drawn_text(function() pex_plot_enbs(en))
  for (x in c("(ENBS at 2,200 per QALY) Tj", "(Population EVSI) Tj", "(Study cost) Tj",
              "(ENBS) Tj", "(People in the study) Tj", "(Best: 40) Tj")) {
    expect_match(drawn, x, fixed = TRUE)
  }
  loss <- pex_drawn_text(function() pex_plot_enbs(pex_enbs(ev, 1000, 1, 100)))
  expect_false(grepl("Best:", loss, fixed = TRUE))
  attr(ev, "design") <- "trial_binary"
  attr(ev, "parameters") <- c("p1", "p2")
  trial <- pex_drawn_text(function() pex_plot_enbs(pex_enbs(ev, 10, 1, 100)))
  expect_match(trial, "(People per group) Tj", fixed = TRUE)
  expect_error(pex_plot_enbs(data.frame(n = 1, enbs = 1)),
               "'enbs' must be a data frame from pex_enbs().", fixed = TRUE)
})

test_that("pex_plot_enbs refuses rows taken from a result and changed values", {
  ev <- structure(data.frame(n = c(10, 20, 40), evsi = c(1, 2, 2.5)), wtp = 2200, evpi = 5,
                  evppi = 3, population = 1, design = "binary", parameters = "p", seed = 1)
  en <- pex_enbs(ev, 10, 1, 100)
  changed <- en
  changed$evsi[1] <- Inf
  for (bad in list(en[1:2, ], changed)) {
    expect_error(pex_plot_enbs(bad), "'enbs' must be a data frame from pex_enbs().",
                 fixed = TRUE)
  }
})

test_that("pex_plot_enbs draws the bands of a study's uncertain costs", {
  grDevices::pdf(NULL)
  on.exit(grDevices::dev.off())
  ev <- structure(data.frame(n = c(10, 100, 1000), evsi = c(0.5, 1, 1.2)), wtp = 100, evpi = 2,
                  evppi = 1.5, population = 1, design = "binary", parameters = "a")
  en <- pex_enbs(ev, 100, 1, population = 1000, cost_per_person_range = c(0.5, 3.5))
  expect_invisible(pex_plot_enbs(en))
  expect_gte(graphics::par("usr")[4], en$cost[3] + 1.96 * en$cost_sd[3])
  expect_lte(graphics::par("usr")[3], en$enbs[3] - 1.96 * en$enbs_sd[3])
  pex_plot_enbs(pex_enbs(ev, 100, 1, population = 1000))
  expect_lt(graphics::par("usr")[4], en$cost[3] + 1.96 * en$cost_sd[3])
})

test_that("value of information plots draw the standard errors of their estimates", {
  grDevices::pdf(NULL)
  on.exit(grDevices::dev.off())
  ev <- structure(data.frame(parameter = c("a", "b", "All"), evppi = c(2, 1.5, 1),
                             n_parameters = c(1, 1, 5), se = c(5, 0.1, NA)),
                  wtp = 100, evpi = 3, population = 1)
  expect_invisible(pex_plot_evppi(ev))
  expect_gte(graphics::par("usr")[2], 2 + 1.96 * 5)
  ev$se <- NULL
  pex_plot_evppi(ev)
  expect_lt(graphics::par("usr")[2], 2 + 1.96 * 5)
  evsi <- structure(data.frame(n = c(10, 100, 1000), evsi = c(0.5, 1, 1.2), se = c(1, NA, 0.2)),
                    wtp = 100, evpi = 2, evppi = 1.5, population = 1, design = "binary",
                    parameters = "a")
  expect_invisible(pex_plot_evsi(evsi))
  expect_gte(graphics::par("usr")[4], 0.5 + 1.96)
  en <- pex_enbs(evsi, 100, 1, population = 1000)
  expect_invisible(pex_plot_enbs(en))
  expect_lte(graphics::par("usr")[3], 390 - 1960)
  expect_gte(graphics::par("usr")[4], 390 + 1960)
  en$se <- NULL
  evsi$se <- NULL
  pex_plot_enbs(en)
  expect_lt(graphics::par("usr")[4], 390 + 1960)
  pex_plot_evsi(evsi)
  expect_lt(graphics::par("usr")[4], 0.5 + 1.96)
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

test_that("state diagram marks the states that track the time in them", {
  expect_match(pex_diagram_svg(pex_example("sick_sicker_time")), "time in state", fixed = TRUE)
  expect_false(grepl("time in state", pex_diagram_svg(pex_test_three_state()), fixed = TRUE))
})

test_that("state diagram of a partitioned survival model joins the states in order", {
  svg <- pex_diagram_svg(pex_test_psm())
  expect_equal(lengths(regmatches(svg, gregexpr("class=\"e\"", svg))), 3L)
  expect_false(grepl("surv_exponential", svg, fixed = TRUE))
})

test_that("event diagram draws the start, the events and the end of a strategy", {
  count <- function(svg, pattern) lengths(regmatches(svg, gregexpr(pattern, svg, fixed = TRUE)))
  m <- pex_test_des()
  m$events$description[1] <- "Check <&> see"
  a <- pex_diagram_svg(m, "A")
  b <- pex_diagram_svg(m, "B")
  expect_match(a, "^<svg")
  expect_match(a, "aria-label=\"Event diagram for strategy A\"", fixed = TRUE)
  expect_identical(count(a, "<rect"), 5L)
  expect_match(a, ">At the start</text>", fixed = TRUE)
  expect_match(a, ">End</text>", fixed = TRUE)
  expect_identical(count(a, "class=\"e\""), 5L)
  expect_identical(count(b, "class=\"e\""), 5L)
  expect_match(a, "removes</text>", fixed = TRUE)
  expect_false(grepl("removes</text>", b, fixed = TRUE))
  expect_match(b, "changes time</text>", fixed = TRUE)
  expect_false(grepl("changes time</text>", a, fixed = TRUE))
  expect_match(b, "check: changes the time of death to 4", fixed = TRUE)
  expect_match(a, "At the start: schedules check at 1", fixed = TRUE)
  expect_match(a, "Check &lt;&amp;&gt; see", fixed = TRUE)
  expect_false(grepl("<&>", a, fixed = TRUE))
  m$reactions$condition[6] <- "time > 3"
  b <- pex_diagram_svg(m, "B")
  expect_identical(count(b, "class=\"ec\""), 1L)
  expect_match(b, "to 4 if time &gt; 3", fixed = TRUE)
  no_end <- m
  no_end$reactions <- no_end$reactions[-11, ]
  svg <- pex_diagram_svg(no_end, "A")
  expect_identical(count(svg, "<rect"), 4L)
  expect_false(grepl(">End</text>", svg, fixed = TRUE))
  ssd <- pex_diagram_svg(pex_example("ssd_sim"))
  expect_match(ssd, "aria-label=\"Event diagram\"", fixed = TRUE)
  none <- m
  none$events <- none$events[0, ]
  none$reactions <- none$reactions[0, ]
  expect_match(pex_diagram_svg(none), "Add events to see the diagram.", fixed = TRUE)
})

test_that("a state diagram states its size, with larger text and an arrowhead per arrow", {
  m <- pex_test_three_state()
  long <- "p_HS * 1 + 0 * u_H * u_S"
  m$transitions$expression[m$transitions$expression == "p_HS"] <- long
  svg <- pex_diagram_svg(m, strategy = "Old")
  attr_of <- function(name) as.numeric(sub(paste0("^<svg[^>]* ", name, "=\"([0-9.]+)\".*$"), "\\1", svg))
  box <- as.numeric(strsplit(sub("^<svg[^>]* viewBox=\"([^\"]+)\".*$", "\\1", svg), " ")[[1]])
  expect_equal(c(attr_of("width"), attr_of("height")), round(box[3:4]))
  for (x in c(".sl{font:15px", ".el{font:13px", ".st{font:12px")) expect_match(svg, x, fixed = TRUE)
  count <- function(pattern) lengths(regmatches(svg, gregexpr(pattern, svg)))
  expect_identical(count("class=\"ah\""), count("class=\"ec?\""))
  expect_identical(count("class=\"e\""), 6L)
  expect_false(grepl("marker", svg, fixed = TRUE))
  expect_match(svg, paste0(">", substr(long, 1, 17), "&#8230;</text>"), fixed = TRUE)
  expect_match(svg, paste0("<title>", long, "</title>"), fixed = TRUE)
})

test_that("an arrowhead's tip is where its arrow was aimed, and the margins are tight", {
  svg <- pex_diagram_svg(pex_example("thr"))
  hits <- regmatches(svg, gregexpr(paste0("<line x1=\"[-0-9.]+\" y1=\"[-0-9.]+\" x2=\"[-0-9.]+\" ",
                                          "y2=\"[-0-9.]+\" class=\"ec?\"/><path d=\"M [-0-9.]+ ",
                                          "[-0-9.]+ "), svg))[[1]]
  expect_gt(length(hits), 3L)
  for (h in hits) {
    v <- as.numeric(regmatches(h, gregexpr("(?<=[\" ])-?[0-9.]+(?=[\" ])", h, perl = TRUE))[[1]])
    aim <- v[3:4] - v[1:2]
    beyond <- v[5:6] - v[3:4]
    expect_lt(abs(sqrt(sum(beyond^2)) - 8), 0.2)
    expect_lt(abs(beyond[1] * aim[2] - beyond[2] * aim[1]) / sqrt(sum(aim^2)), 0.2)
    expect_gt(sum(beyond * aim), 0)
  }
  x <- as.numeric(sub("^<rect x=\"([-0-9.]+)\".*$", "\\1",
                      regmatches(svg, gregexpr("<rect x=\"[-0-9.]+\"", svg))[[1]]))
  expect_match(svg, "<rect x=\"[-0-9.]+\" y=\"[-0-9.]+\" width=\"152\" height=\"50\"")
  box <- as.numeric(strsplit(sub("^<svg[^>]* viewBox=\"([^\"]+)\".*$", "\\1", svg), " ")[[1]])
  expect_equal(box[1], min(x) - 24)
  expect_equal(box[1] + box[3], max(x) + 152 + 24)
})

test_that("an event diagram has an arrowhead per arrow and round-ended start and end boxes", {
  count <- function(svg, pattern) lengths(regmatches(svg, gregexpr(pattern, svg)))
  a <- pex_diagram_svg(pex_test_des(), "A")
  expect_identical(count(a, "class=\"ah\""), count(a, "class=\"ec?\""))
  expect_identical(count(a, "rx=\"25\""), 2L)
  expect_false(grepl("marker", a, fixed = TRUE))
  note <- pex_diagram_svg(pex_model(name = "Empty"))
  expect_match(note, "width=\"300\" height=\"60\"", fixed = TRUE)
})

test_that("pex_plot_replicate draws each run of each number of patients", {
  grDevices::pdf(NULL)
  on.exit(grDevices::dev.off())
  m <- pex_example("ssd_sim")
  r <- pex_replicate(m, n = 3, patients = c(10, 20))
  of <- function(s, col) r$runs[[col]][r$runs$strategy == s]
  dc <- of("int", "cost") - of("noint", "cost")
  dq <- of("int", "qaly") - of("noint", "qaly")
  expect_invisible(out <- pex_plot_replicate(r))
  expect_identical(out$patients, rep(c(10L, 20L), each = 3L))
  expect_identical(out$run, rep(1:3, 2L))
  expect_equal(out$value, dc / dq)
  expect_equal(pex_plot_replicate(r, "inmb", wtp = 1000)$value, 1000 * dq - dc)
  expect_equal(pex_plot_replicate(r, "qaly", strategy = "noint")$value, of("noint", "qaly"))
  for (o in c("inc_cost", "inc_qaly", "cost", "ly")) expect_invisible(pex_plot_replicate(r, o))
  expect_error(pex_plot_replicate(r, "icer", strategy = "noint"), "comparator")
  expect_error(pex_plot_replicate(r, "nmb"), "outcome")
  expect_error(pex_plot_replicate(r, strategy = "other"), "other")
  expect_error(pex_plot_replicate(pex_run(m)), "pex_replicate")
})

test_that("plot functions record their panels only while the app draws them", {
  res <- pex_run(pex_test_three_state())
  tr <- res$trace$New
  grDevices::png(tempfile(fileext = ".png"), width = 600, height = 400, res = 96)
  on.exit(grDevices::dev.off())
  pex_plot_trace(res)
  expect_null(.pex_readout$panels)
  panels <- .pex_record_readout(function() pex_plot_trace(res))
  expect_null(.pex_readout$panels)
  expect_equal(vapply(panels, `[[`, "", "name"), c("Old", "New"))
  p <- panels[[2]]
  expect_equal(vapply(p$series, `[[`, "", "name"), c("Healthy", "Sick", "Dead"))
  expect_equal(p$series[[2]]$x, 0:15)
  expect_equal(p$series[[2]]$y, tr[, "Sick"])
  expect_equal(p$format, "percent")
  expect_equal(c(p$x_text(12), p$x_text(1)), c("At 12 years", "At 1 year"))
  expect_equal(p$log, c(x = FALSE, y = FALSE))
  expect_true(panels[[1]]$region[2] < p$region[1])
  expect_true(all(p$region > 0 & p$region < 1))
  expect_equal(graphics::par("usr"), c(0, 1, 0, 1))
  expect_equal(graphics::grconvertX(0:1, "user", "ndc"), c(0, 1))
  expect_equal(graphics::grconvertY(0:1, "user", "ndc"), c(0, 1))
  expect_error(.pex_record_readout(function() {
    pex_plot_trace(res)
    stop("Drawing failed.")
  }), "Drawing failed.")
  expect_null(.pex_readout$panels)
  expect_equal(.pex_record_readout(function() graphics::plot.new()), list())
})

test_that(".pex_readout_text reads each curve at the computed point nearest the pointer", {
  res <- pex_run(pex_test_three_state())
  tr <- res$trace$Old
  grDevices::png(tempfile(fileext = ".png"), width = 600, height = 400, res = 96)
  on.exit(grDevices::dev.off())
  one <- .pex_record_readout(function() pex_plot_trace(res, "Old"))
  at <- function(x) .pex_readout_position(one[[1]], x)
  pct <- function(v) paste0(.pex_fmt(100 * v, 1), "%")
  year_12 <- paste0("At 12 years: Healthy ", pct(tr[13, 1]), "; Sick ", pct(tr[13, 2]),
                    "; Dead ", pct(tr[13, 3]))
  expect_equal(.pex_readout_text(one, at(12)), year_12)
  expect_equal(.pex_readout_text(one, at(12.4)), year_12)
  expect_match(.pex_readout_text(one, at(12.6)), "^At 13 years: Healthy ")
  expect_equal(.pex_readout_text(one, at(-0.5)),
               "At 0 years: Healthy 90.0%; Sick 10.0%; Dead 0.0%")
  idle <- "Point at the plot to read its values."
  expect_equal(.pex_readout_text(one, NULL), idle)
  expect_equal(.pex_readout_text(one, list(x = 0.01, y = 0.5)), idle)
  expect_equal(.pex_readout_text(one, list(x = "a", y = 0.5)), idle)
  expect_equal(.pex_readout_text(list(), list(x = 0.5, y = 0.5)), "")
  expect_equal(.pex_readout_text(NULL, NULL), "")
  two <- .pex_record_readout(function() pex_plot_trace(res))
  expect_match(.pex_readout_text(two, .pex_readout_position(two[[2]], 1)),
               "^New, at 1 year: Healthy [0-9.]+%; Sick [0-9.]+%; Dead [0-9.]+%$")
  gap <- list(x = mean(c(two[[1]]$region[2], two[[2]]$region[1])), y = 0.5)
  expect_equal(.pex_readout_text(two, gap), idle)
})

test_that(".pex_readout_text reads steps, lines between points, marks and log axes", {
  panel <- list(region = c(0.1, 0.9, 0.2, 0.8), usr = c(0, 10, 0, 1),
                log = c(x = FALSE, y = FALSE), name = "", x_text = \(x) paste("At", x),
                format = "number", mark_text = "best", series = list(
                  list(name = "Line", x = c(0, 5, 10), y = c(1, 2, 3),
                       mark = c(FALSE, TRUE, FALSE)),
                  list(name = "Short", x = c(0, 4), y = c(5, 6)),
                  list(name = "Steps", x = c(0, 3, 6), y = c(1, 0.5, 0.25), step = TRUE),
                  list(name = "Gap", x = c(0, 5, 10), y = c(1, NA, 3))))
  read <- \(p, x) .pex_readout_text(list(p), .pex_readout_position(p, x))
  expect_equal(read(panel, 4.6), "At 5: Line 2 (best); Steps 0.5")
  expect_equal(read(panel, 4.4), "At 4: Line 1.8; Short 6; Steps 0.5")
  expect_equal(read(panel, 0.2), "At 0: Line 1; Short 5; Steps 1; Gap 1")
  steps <- panel
  steps$series <- list(list(name = "S1", x = c(1, 4), y = c(0.1, 0.2), step = TRUE),
                       list(name = "S2", x = c(2, 8), y = c(0.3, 0.4), step = TRUE))
  expect_equal(read(steps, 3.2), "At 4: S1 0.2; S2 0.3")
  expect_equal(read(steps, 0.5), "At 1: S1 0.1")
  empty <- panel
  empty$series <- list(list(name = "None", x = c(0, 5, 10), y = c(NA, NA, NA)))
  expect_equal(read(empty, 5), "At 5: no values")
  logged <- panel
  logged$usr <- c(0, 3, 0, 1)
  logged$log <- c(x = TRUE, y = FALSE)
  logged$series <- list(list(name = "A", x = c(10, 100, 1000), y = c(1, 2, 3)))
  expect_equal(read(logged, 150), "At 100: A 2")
  expect_equal(read(logged, 400), "At 1000: A 3")
})

test_that("values read off the plots are formatted by kind", {
  expect_equal(.pex_readout_value(0.4512, "percent"), "45.1%")
  expect_equal(.pex_readout_value(0.00012, "percent"), "0.012%")
  expect_equal(.pex_readout_value(0, "percent"), "0.0%")
  expect_equal(.pex_readout_value(1, "percent"), "100.0%")
  expect_equal(.pex_readout_value(123456.7, "money"), "123,457")
  expect_equal(.pex_readout_value(-1234.4, "money"), "-1,234")
  expect_equal(.pex_readout_value(12.345, "money"), "12.3")
  expect_equal(.pex_readout_value(0.004, "money"), "0.004")
  expect_equal(.pex_readout_value(1.2341, "qaly"), "1.234")
  expect_equal(.pex_readout_value(0.00042, "qaly"), "0.00042")
  expect_equal(.pex_readout_value(0.0123456, "number"), "0.01235")
  expect_equal(.pex_readout_value(12345.6, "number"), "12,350")
  expect_equal(.pex_readout_value(1e-60, "percent"), "0.0%")
  expect_equal(.pex_readout_value(-1e-12, "money"), "0")
  expect_equal(.pex_readout_value(1.2e-9, "percent"), "0.00000012%")
  expect_equal(.pex_readout_n(0.99996, "year", "years"), "1 year")
  expect_equal(.pex_wtp_label(0.5, "GBP"), "GBP 0.5")
  expect_equal(.pex_wtp_label(33333.3, "EUR"), "EUR 33,333.3")
  expect_equal(.pex_readout_value(0.0025, "percent"), "0.25%")
  expect_equal(.pex_readout_value(0.0095, "percent"), "0.95%")
  expect_equal(.pex_readout_value(0.00999, "percent"), "1.0%")
})

test_that("the CEAC, expected loss curves and EVPI are read at a willingness to pay", {
  psa <- pex_run_psa(pex_test_three_state(), n_sim = 50, seed = 1)
  grid <- seq(0, 50000, 5000)
  ceac <- pex_ceac(psa, grid)
  loss <- pex_expected_loss(psa, grid)
  evpi <- pex_evpi(psa, grid)
  grDevices::png(tempfile(fileext = ".png"), width = 600, height = 400, res = 96)
  on.exit(grDevices::dev.off())
  read <- function(draw, wtp) {
    panels <- .pex_record_readout(draw)
    .pex_readout_text(panels, .pex_readout_position(panels[[1]], wtp))
  }
  rows <- ceac[ceac$wtp == 20000, ]
  expect_equal(read(function() pex_plot_ceac(ceac, currency = "GBP"), 21000),
               paste0("At GBP 20,000 per QALY: ",
                      paste0(rows$strategy, " ", .pex_fmt(100 * rows$prob, 1), "%",
                             ifelse(rows$optimal, " (optimal on average)", ""), collapse = "; ")))
  expect_match(read(function() pex_plot_ceac(ceac), 21000), "^At 20,000 per QALY: Old ")
  rows <- loss[loss$wtp == 0, ]
  expect_equal(rows$loss[1], 0)
  expect_equal(read(function() pex_plot_expected_loss(loss), 0),
               paste0("At 0 per QALY: Old 0 (optimal on average); New ",
                      .pex_fmt(rows$loss[2], 0)))
  expect_equal(read(function() pex_plot_evpi(evpi), 30000),
               paste("At 30,000 per QALY: EVPI per person",
                     .pex_readout_value(evpi$evpi[evpi$wtp == 30000], "money")))
})

test_that("survival, horizon, threshold, convergence, EVSI and ENBS plots record their curves", {
  grDevices::png(tempfile(fileext = ".png"), width = 600, height = 400, res = 96)
  on.exit(grDevices::dev.off())
  res <- pex_run(pex_example("cancer_psm"))
  curves <- pex_plot_survival(res)
  panels <- .pex_record_readout(function() pex_plot_survival(res))
  expect_equal(vapply(panels, `[[`, "", "name"), c("Progression-free", "Alive (overall survival)"))
  os <- vapply(curves, \(cv) cv[["Alive (overall survival)"]][61], 0)
  expect_equal(.pex_readout_text(panels, .pex_readout_position(panels[[2]], 5)),
               paste0("Alive (overall survival), at 5 years: Standard care ",
                      .pex_readout_value(os[[1]], "percent"), "; New drug ",
                      .pex_readout_value(os[[2]], "percent")))
  m <- pex_test_three_state()
  h <- pex_horizon(pex_run(m))
  p <- .pex_record_readout(function() pex_plot_horizon(h, "inc_qaly"))[[1]]
  expect_equal(vapply(p$series, `[[`, "", "name"), "New")
  expect_equal(p$series[[1]]$y, h$inc_qaly[h$strategy == "New"])
  expect_equal(p$format, "qaly")
  expect_equal(c(p$x_text(10), p$x_text(1)), c("Over 10 years", "Over 1 year"))
  expect_equal(.pex_record_readout(function() pex_plot_horizon(h))[[1]]$format, "money")
  th <- pex_threshold(m, "c_new", "New", range = c(-1e4, 1e5))
  p <- .pex_record_readout(function() pex_plot_threshold(th))[[1]]
  expect_equal(p$series[[1]][c("name", "x", "y")],
               list(name = "INMB", x = th$curve$value, y = th$curve$inmb))
  expect_equal(p$x_text(0.25), "When c_new is 0.25")
  psa <- pex_run_psa(m, n_sim = 300, seed = 1)
  p <- .pex_record_readout(function() pex_plot_convergence(pex_convergence(psa)))[[1]]
  expect_equal(vapply(p$series, `[[`, "", "name"), "New")
  expect_equal(c(p$x_text(500), p$x_text(1)), c("After 500 samples", "After 1 sample"))
  ev <- pex_evsi(psa, "p_SD")
  panels <- .pex_record_readout(function() pex_plot_evsi(ev))
  expect_equal(panels[[1]]$log, c(x = TRUE, y = FALSE))
  expect_equal(.pex_readout_text(panels, .pex_readout_position(panels[[1]], 120)),
               paste("With 100 people in the study: EVSI per person",
                     .pex_readout_value(ev$evsi[ev$n == 100], "money")))
  expect_equal(panels[[1]]$x_text(1), "With 1 person in the study")
  trial <- pex_evsi(psa, c("p_SD", "u_S"), "trial_binary", population = 1e4)
  p <- .pex_record_readout(function() pex_plot_evsi(trial))[[1]]
  expect_equal(p$series[[1]]$name, "Population EVSI")
  expect_equal(p$x_text(2500), "With 2,500 people per group")
  en <- pex_enbs(structure(data.frame(n = c(10, 20, 40), evsi = c(1, 2, 2.5)), wtp = 2200,
                           evpi = 5, evppi = 3, population = 1, design = "binary",
                           parameters = "p", seed = 1), 10, 1, 100)
  p <- .pex_record_readout(function() pex_plot_enbs(en))[[1]]
  expect_equal(vapply(p$series, `[[`, "", "name"), c("Population EVSI", "Study cost", "ENBS"))
  expect_equal(p$series[[3]]$y, en$enbs[order(en$n)])
  expect_equal(p$x_text(20), "With 20 people in the study")
})

test_that("plots of points and bars record their items only while the app draws them", {
  grDevices::png(tempfile(fileext = ".png"), width = 600, height = 400, res = 96)
  on.exit(grDevices::dev.off())
  draw <- function(...) {
    graphics::par(mar = c(0, 0, 0, 0))
    graphics::plot.new()
    graphics::plot.window(c(0, 10), c(0, 10), xaxs = "i", yaxs = "i")
    .pex_readout_items(...)
  }
  expect_null(draw(stop("not evaluated")))
  expect_null(.pex_readout$panels)
  calls <- 0L
  text <- function(i) {
    calls <<- calls + 1L
    paste("Item", i)
  }
  panels <- .pex_record_readout(function() {
    draw(text, x = c(2, 6, 6), y = c(2, 5, 5), radius = 0.3, idle = "Point at an item.")
  })
  expect_null(.pex_readout$panels)
  expect_equal(panels[[1]]$din, c(6.25, 400 / 96), tolerance = 1e-6)
  read <- \(x, y) .pex_readout_text(panels, .pex_readout_position(panels[[1]], x, y))
  expect_equal(read(2.2, 2.3), "Item 1")
  expect_equal(calls, 1L)
  expect_equal(read(6, 5), "Item 2")
  expect_equal(read(6.4, 5), "Item 2")
  expect_equal(read(6.6, 5), "Point at an item.")
  expect_equal(read(6, 5.6), "Item 2")
  expect_equal(read(6, 5.8), "Point at an item.")
  expect_equal(read(6.3, 5.4), "Item 2")
  expect_equal(read(6.4, 5.5), "Point at an item.")
  expect_equal(.pex_readout_text(panels, list(x = 0.5, y = 1.2)),
               "Point at the plot to read its values.")
  rows <- .pex_record_readout(function() draw(text, y = c(9, 6, 3)))
  expect_equal(.pex_readout_position(rows[[1]], y = 7)$x, 0.5)
  expect_equal(.pex_readout_text(rows, .pex_readout_position(rows[[1]], y = 7)), "Item 2")
  expect_equal(.pex_readout_text(rows, .pex_readout_position(rows[[1]], 0.1, 4.4)), "Item 3")
  columns <- .pex_record_readout(function() draw(text, x = 1:4))
  expect_equal(.pex_readout_text(columns, .pex_readout_position(columns[[1]], 2.4, 9)), "Item 2")
  expect_equal(.pex_readout_text(columns, .pex_readout_position(columns[[1]], 3.6)), "Item 4")
})

test_that("a panel drawn later is read first, and a curve can have values only at its points", {
  grDevices::png(tempfile(fileext = ".png"), width = 600, height = 400, res = 96)
  on.exit(grDevices::dev.off())
  frame <- function() {
    graphics::par(mar = c(0, 0, 0, 0))
    graphics::plot.new()
    graphics::plot.window(c(0, 10), c(0, 10), xaxs = "i", yaxs = "i")
  }
  panels <- .pex_record_readout(function() {
    frame()
    .pex_readout_items(\(i) paste("Under", i), x = c(2, 5), y = c(2, 5))
    .pex_readout_items(\(i) paste("Over", i), x = 5, y = 5, radius = 0.2)
  })
  read <- \(p, x, y) .pex_readout_text(p, .pex_readout_position(p[[1]], x, y))
  expect_equal(read(panels, 5, 5), "Over 1")
  expect_equal(read(panels, 5.5, 5), "Under 2")
  expect_equal(read(panels, 2, 2), "Under 1")
  idle <- function(under, over) {
    .pex_record_readout(function() {
      frame()
      .pex_readout_items(\(i) "Under", x = 2, y = 2, radius = 0.1, idle = under)
      .pex_readout_items(\(i) "Over", x = 5, y = 5, radius = 0.1, idle = over)
    })
  }
  expect_equal(read(idle("A", "B"), 8, 8), "B")
  expect_equal(read(idle("A", NULL), 8, 8), "A")
  expect_equal(read(idle(NULL, NULL), 8, 8), "Point at the plot to read its values.")
  curves <- list(list(region = c(0.1, 0.9, 0.2, 0.8), usr = c(0, 10, 0, 1),
                      log = c(x = FALSE, y = FALSE), name = "", x_text = \(x) paste("At", x),
                      format = "number", mark_text = "", series = list(
                        list(name = "Line", x = c(0, 4, 8), y = c(1, 2, 3)),
                        list(name = "Target", x = 5, y = 7, exact = TRUE))))
  expect_equal(read(curves, 5.2), "At 5: Line 2.25; Target 7")
  expect_equal(read(curves, 4.2), "At 4: Line 2")
  for (format in c("percent", "money", "qaly", "number")) {
    for (v in c(NA, NaN, Inf)) {
      expect_equal(.pex_readout_value(v, format), "not defined", label = format)
    }
  }
})

test_that("the plane, the frontier and the two-way analysis are read at their points", {
  grDevices::png(tempfile(fileext = ".png"), width = 600, height = 400, res = 96)
  on.exit(grDevices::dev.off())
  m <- pex_test_three_state()
  psa <- pex_run_psa(m, n_sim = 50, seed = 1)
  panels <- .pex_record_readout(function() pex_plot_ce_plane(psa, "New", wtp = 20000))
  expect_length(panels, 2)
  dq <- psa$qaly[, "New"] - psa$qaly[, "Old"]
  dc <- psa$cost[, "New"] - psa$cost[, "Old"]
  values <- function(q, c) {
    paste0("incremental QALYs ", .pex_readout_value(q, "qaly"), "; incremental cost ",
           .pex_readout_value(c, "money"), "; INMB ", .pex_readout_value(20000 * q - c, "money"))
  }
  expect_equal(.pex_readout_text(panels, .pex_readout_position(panels[[2]], mean(dq), mean(dc))),
               paste0("Mean of 50 samples: ", values(mean(dq), mean(dc))))
  pos <- .pex_readout_position(panels[[1]], dq, dc)
  din <- graphics::par("din")
  far <- which.max(((pos$x - mean(pos$x)) * din[1])^2 + ((pos$y - mean(pos$y)) * din[2])^2)
  expect_equal(.pex_readout_text(panels, list(x = pos$x[far], y = pos$y[far])),
               paste0("Sample ", far, ": ", values(dq[far], dc[far])))
  r <- panels[[1]]$region
  corners <- expand.grid(x = r[1:2], y = r[3:4])
  gap <- vapply(1:4, function(j) {
    min(sqrt(((pos$x - corners$x[j]) * din[1])^2 + ((pos$y - corners$y[j]) * din[2])^2))
  }, 0)
  j <- which.max(gap)
  expect_gt(gap[j], 0.15)
  expect_equal(.pex_readout_text(panels, list(x = corners$x[j], y = corners$y[j])),
               "Point at a sample or at the mean to read its values.")

  res <- pex_run(pex_example("sick_sicker"))
  panels <- .pex_record_readout(function() pex_plot_frontier(res))
  fr <- pex_icer(res$summary$cost, res$summary$qaly, res$summary$strategy)
  read <- function(p, s, fr, dx = 0) {
    k <- match(s, fr$strategy)
    .pex_readout_text(p, .pex_readout_position(p[[1]], fr$effect[k] + dx, fr$cost[k]))
  }
  head_of <- function(s, fr) {
    k <- match(s, fr$strategy)
    paste0(s, ": QALYs ", .pex_readout_value(fr$effect[k], "qaly"), "; cost ",
           .pex_readout_value(fr$cost[k], "money"), "; ")
  }
  expect_equal(read(panels, "SoC", fr), paste0(head_of("SoC", fr), "lowest cost on the frontier"))
  expect_equal(read(panels, "AB", fr, -0.01),
               paste0(head_of("AB", fr), "on the frontier, ICER ",
                      .pex_readout_value(fr$icer[fr$strategy == "AB"], "money"), " against B"))
  expect_equal(read(panels, "A", fr), paste0(head_of("A", fr), "dominated by B: it costs at ",
                                             "least as much and is no more effective"))
  mixed <- res
  mixed$summary <- data.frame(strategy = c("A", "B", "C", "D", "E", "F"),
                              cost = c(0, 10000, 30000, 25000, 35000, 10000),
                              qaly = c(0, 1, 1.5, 1.2, 1.4, 1))
  panels <- .pex_record_readout(function() pex_plot_frontier(mixed))
  fr <- pex_icer(mixed$summary$cost, mixed$summary$qaly, mixed$summary$strategy)
  expect_equal(read(panels, "B", fr),
               "B, F: QALYs 1.000; cost 10,000; on the frontier, ICER 10,000 against A")
  expect_equal(read(panels, "D", fr),
               "D: QALYs 1.200; cost 25,000; extendedly dominated by a mix of B and C")

  tw <- pex_twoway(m, "c_new", "hr_new", x_range = c(0, 20000), y_range = c(0.5, 1), n = 5)
  panels <- .pex_record_readout(function() pex_plot_twoway(tw))
  nmb <- tw$wtp * tw$qaly - tw$cost
  best <- which.max(nmb[7, ])
  expect_equal(.pex_readout_text(panels, .pex_readout_position(panels[[1]], 5000 + 1500,
                                                               0.625 - 0.0375)),
               paste0("Net monetary benefit when c_new is 5,000 and hr_new is 0.625: ",
                      paste0(c("Old", "New"), " ", vapply(nmb[7, ], .pex_readout_value, "",
                                                          format = "money"),
                             ifelse(1:2 == best, " (optimal)", ""), collapse = "; ")))
})

test_that("the tornado diagram, the EVPPI, the scenarios and the subgroups are read at bars", {
  grDevices::png(tempfile(fileext = ".png"), width = 600, height = 400, res = 96)
  on.exit(grDevices::dev.off())
  row <- \(p, k, i) .pex_readout_text(p, .pex_readout_position(p[[1]], y = k - i + 1))
  money <- \(v) .pex_readout_value(v, "money")
  m <- pex_test_three_state()
  dsa <- pex_run_dsa(m)
  t <- pex_tornado(dsa, "New", wtp = 20000)
  panels <- .pex_record_readout(function() pex_plot_tornado(t))
  d <- t[is.finite(t$low_result) | is.finite(t$high_result), ]
  expect_equal(row(panels, nrow(d), 2),
               paste0(d$parameter[2], ": INMB ", money(d$low_result[2]), " at ",
                      .pex_num_label(d$low_value[2], 6), " and ", money(d$high_result[2]), " at ",
                      .pex_num_label(d$high_value[2], 6), " (base case ", money(d$base_result[2]),
                      ")"))
  icer <- pex_tornado(dsa, "New", outcome = "icer")
  icer$low_result[1] <- NA
  panels <- .pex_record_readout(function() pex_plot_tornado(icer))
  expect_match(row(panels, nrow(icer), 1),
               paste0("^", icer$parameter[1], ": ICER not defined at [0-9.]+ and [0-9,.-]+ at ",
                      "[0-9.]+ \\(base case [0-9,.-]+\\)$"))
  qaly <- pex_tornado(dsa, "New", outcome = "inc_qaly")
  panels <- .pex_record_readout(function() pex_plot_tornado(qaly))
  expect_match(row(panels, nrow(qaly), 1), "^[a-zA-Z_]+: incremental QALYs [0-9.-]+ at ")

  psa <- pex_run_psa(pex_example("hiv"), n_sim = 300, seed = 1)
  ev <- pex_evppi(psa, parameters = list("rr_comb", Costs = c("c_med_A", "c_med_B")), se = TRUE)
  panels <- .pex_record_readout(function() pex_plot_evppi(ev))
  texts <- vapply(1:2, \(i) row(panels, 2, i), "")
  expected <- paste0(ifelse(ev$n_parameters > 1, "Costs (group of 2 parameters)", "rr_comb"),
                     ": EVPPI per person ", vapply(ev$evppi, money, ""), " (standard error ",
                     vapply(ev$se, money, ""), ")")
  expect_equal(texts, expected)
  population <- pex_evppi(psa, parameters = "rr_comb", population = 1e4)
  panels <- .pex_record_readout(function() pex_plot_evppi(population))
  expect_equal(row(panels, 1, 1), paste("rr_comb: Population EVPPI", money(population$evppi)))

  sc <- pex_add_scenarios(pex_example("sick_sicker"), data.frame(
    scenario = "No discounting", input = c("discount_costs", "discount_effects"), value = "0"))
  cmp <- pex_compare_scenarios(pex_run_scenarios(sc), "B")
  panels <- .pex_record_readout(function() pex_plot_scenarios(cmp))
  expect_equal(row(panels, 2, 1), paste("Base case: INMB", money(cmp$inmb[1])))
  expect_equal(row(panels, 2, 2), paste("No discounting: INMB", money(cmp$inmb[2])))
  odd <- cmp[c(1, 2, 2), ]
  odd$icer[2] <- NA
  odd$quadrant[2] <- "dominant (less or equally costly, more effective)"
  odd$quadrant[3] <- "less costly, less effective"
  panels <- .pex_record_readout(function() pex_plot_scenarios(odd, outcome = "icer"))
  expect_equal(row(panels, 3, 2), "No discounting: ICER not defined (dominant)")
  expect_equal(row(panels, 3, 3),
               paste0("No discounting: ICER ", money(odd$icer[3]), " (saving per QALY lost)"))

  few <- pex_set_subgroups(m, data.frame(hr_new = c(0.5, 0.8)), names = c("Frail", "Fit"),
                           weights = c(1, 3))
  cmp <- pex_compare_subgroups(pex_run_subgroups(few))
  panels <- .pex_record_readout(function() pex_plot_subgroups(cmp))
  d <- cmp[cmp$subgroup != "Base case", ]
  expect_equal(row(panels, 3, 1), paste0("Frail (25% of the population): INMB ", money(d$inmb[1])))
  expect_equal(row(panels, 3, 3), paste("Population: INMB", money(d$inmb[3])))
  many <- pex_set_subgroups(m, data.frame(hr_new = seq(0.3, 1.2, length.out = 31)))
  cmp <- pex_compare_subgroups(pex_run_subgroups(many))
  panels <- .pex_record_readout(function() pex_plot_subgroups(cmp))
  d <- cmp[!cmp$subgroup %in% c("Base case", "Population"), ]
  v <- stats::median(d$inmb)
  text <- .pex_readout_text(panels, .pex_readout_position(panels[[1]], v))
  expect_match(text, paste0("^INMB from [0-9,.-]+ to [0-9,.-]+: [0-9]+ subgroups?, [0-9.]+% ",
                           "of the population$"))
  n <- as.numeric(gsub(",", "", regmatches(text, gregexpr("-?[0-9][0-9,.]*", text))[[1]]))
  inside <- d$inmb >= n[1] & d$inmb < n[2]
  expect_true(n[1] <= v && v <= n[2])
  expect_equal(n[3], sum(inside))
  expect_equal(sub(".*, ", "", sub(" of the population$", "", text)),
               .pex_share(sum(d$weight[inside])))
})

test_that("the budget impact and the repeated runs are read at their years and groups", {
  grDevices::png(tempfile(fileext = ".png"), width = 600, height = 400, res = 96)
  on.exit(grDevices::dev.off())
  money <- \(v) .pex_readout_value(v, "money")
  read <- \(p, x) .pex_readout_text(p, .pex_readout_position(p[[1]], x))
  bia <- pex_budget_impact(pex_run(pex_test_budget()))
  panels <- .pex_record_readout(function() pex_plot_budget_impact(bia))
  y <- bia$years
  expect_equal(read(panels, 2.3), paste0("Year 2: current mix ", money(y$cost_current[2]),
                                         "; new mix ", money(y$cost_new[2]), "; budget impact ",
                                         money(y$impact[2])))
  psa <- pex_budget_impact(pex_run_psa(pex_test_budget_psa(), n_sim = 40, seed = 3))
  panels <- .pex_record_readout(function() pex_plot_budget_impact(psa))
  y <- psa$years
  expect_equal(read(panels, 0.8), paste0("Year 1: mean budget impact ", money(y$impact[1]),
                                         " (95% interval ", money(y$impact_lower[1]), " to ",
                                         money(y$impact_upper[1]), ")"))
  m <- pex_add_scenarios(pex_test_budget(), data.frame(
    scenario = c("Riskier", "Short"), input = c("p_A", "time_horizon"), value = c("0.3", "2")))
  sc <- pex_budget_impact(pex_run_scenarios(m))
  panels <- .pex_record_readout(function() pex_plot_budget_impact(sc))
  v <- sc$totals$total_impact
  k <- length(v)
  texts <- vapply(seq_len(k), \(i) .pex_readout_text(panels, .pex_readout_position(
    panels[[1]], y = k - i + 1)), "")
  expect_equal(texts, paste0(sc$totals$scenario, ": ", ifelse(is.na(v), "not computed", paste(
    "total budget impact", vapply(v, \(x) if (is.na(x)) "" else money(x), "")))))
  expect_true("Short: not computed" %in% texts)

  r <- pex_replicate(pex_example("ssd_sim"), n = 3, patients = c(10, 20))
  panels <- .pex_record_readout(function() pex_plot_replicate(r, "inc_cost"))
  s <- summary(r)
  s <- s[s$strategy == "int" & s$measure == "inc_cost", ]
  expect_equal(read(panels, 2.2), paste0("20 patients per run (3 runs): mean ", money(s$mean[2]),
                                         "; SD ", money(s$sd[2]), "; CV ",
                                         .pex_readout_value(s$cv[2] / 100, "percent")))
  panels <- .pex_record_readout(function() pex_plot_replicate(r, "ly", strategy = "noint"))
  s <- summary(r)
  s <- s[s$strategy == "noint" & s$measure == "ly", ]
  expect_match(read(panels, 0.9), paste0("^10 patients per run \\(3 runs\\): mean ",
                                         .pex_readout_value(s$mean[1], "qaly"), "; SD "))
})

test_that("pex_plot_style sets the colours of the plots (D306)", {
  old <- pex_plot_style("colorblind")
  on.exit(pex_plot_style(old), add = TRUE)
  expect_identical(.pex_palette(), .pex_palettes$colorblind)
  expect_identical(.pex_series_col(2L), .pex_palettes$colorblind[2L])
  pex_plot_style(c("red", "#00ff00"))
  expect_identical(.pex_series_col(3L), "red")
  expect_error(pex_plot_style("rainbow"), "'palette' must be")
  expect_error(pex_plot_style(c("red", "notacolour")), "'palette' must be")
  pex_plot_style(old)
  expect_identical(.pex_palette(), .pex_pal)
})

test_that("the diagram marks states and arrows, and the model is drawn with the mouse (D312)", {
  m <- pex_example("sick_sicker")
  svg <- pex_diagram_svg(m, "SoC", interactive = TRUE)
  expect_match(svg, "data-state=\"Healthy\"", fixed = TRUE)
  expect_match(svg, "class=\"pex-edge\" data-from=\"Healthy\" data-to=\"Sick\"", fixed = TRUE)
  expect_match(svg, "class=\"hit\"", fixed = TRUE)
  expect_false(grepl("data-state", pex_diagram_svg(m, "SoC"), fixed = TRUE))
  m2 <- .pex_set_transition(m, "Sicker", "Healthy", m$strategies$name, "0.01")
  tr <- m2$transitions
  expect_true(all(tr$expression[tr$from == "Sicker" & tr$to == "Healthy"] == "0.01"))
  expect_equal(sum(tr$from == "Sicker" & tr$to == "Healthy"), nrow(m$strategies))
  m3 <- .pex_add_state(m, "Remission")
  expect_identical(utils::tail(m3$states$name, 1L), "Remission")
  expect_error(.pex_add_state(m, "Healthy"), "unique")
})

test_that("pex_plot_frame gives the plots a title and axis ranges of one's own (L45)", {
  old <- pex_plot_frame(title = "Figure 1", xlim = c(0, 50000), ylim = c(0, 1))
  on.exit(do.call(pex_plot_frame, old))
  expect_identical(getOption("pexeasy.plot_frame")$title, "Figure 1")
  psa <- pex_run_psa(pex_example("hiv"), n_sim = 30, seed = 1)
  grDevices::pdf(NULL)
  pex_plot_ceac(pex_ceac(psa, seq(0, 100000, 5000)))
  usr <- graphics::par("usr")
  grDevices::dev.off()
  expect_equal(usr[1:2], c(0, 50000) + c(-1, 1) * 0.04 * 50000)
  expect_error(pex_plot_frame(xlim = c(5, 1)), "two numbers from lower to upper")
  do.call(pex_plot_frame, old)
  expect_null(getOption("pexeasy.plot_frame"))
})

test_that("pex_plot_summary() draws the four panels (item 133)", {
  m <- pex_example("hiv")
  f <- tempfile(fileext = ".png")
  grDevices::png(f, 1400, 1000)
  expect_null(pex_plot_summary(pex_run_psa(m, n_sim = 100, seed = 1), pex_run_dsa(m)))
  grDevices::dev.off()
  expect_true(file.exists(f))
})

test_that("the state diagram shows each state's share of the cohort (item 196)", {
  m <- pex_example("hiv")
  tr <- pex_run(m)$trace$Monotherapy
  svg <- pex_diagram_svg(m, "Monotherapy", shares = tr[3L, ])
  expect_match(svg, "class=\"sf\"", fixed = TRUE)
  expect_match(svg, paste0(format(round(100 * tr[3L, 1L], 1), nsmall = 1), "%"), fixed = TRUE)
  expect_error(pex_diagram_svg(m, shares = 1), "named by state")
})

test_that("event diagrams show rules and states their shares (items 240, 243)", {
  s <- pex_diagram_svg(pex_example("ipd_sim"), "int", rules = TRUE)
  expect_match(s, "Rules:", fixed = TRUE)
  expect_false(grepl("Rules:", pex_diagram_svg(pex_example("ipd_sim"), "int"), fixed = TRUE))
  sh <- PExEasy:::.pex_state_shares_svg(c(Well = 0.75, Dead = 0.25), 2, "A")
  expect_match(sh, "75.0%", fixed = TRUE)
})
