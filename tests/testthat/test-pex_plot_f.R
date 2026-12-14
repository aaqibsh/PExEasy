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

test_that("pex_plot_evppi draws one bar per parameter", {
  grDevices::pdf(NULL)
  on.exit(grDevices::dev.off())
  ev <- pex_evppi(pex_run_psa(pex_example("hiv"), n_sim = 300, seed = 1))
  expect_invisible(pex_plot_evppi(ev, currency = "GBP"))
  expect_invisible(pex_plot_evppi(ev[0, ]))
  expect_error(pex_plot_evppi(data.frame(parameter = "a", evppi = 1)), "pex_evppi")
})

test_that("pex_plot_evppi shows groups of parameters in their own color", {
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
  ssd <- pex_diagram_svg(pex_example("warden_ssd"))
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
    v <- as.numeric(regmatches(h, gregexpr("-?[0-9.]+", h))[[1]])
    aim <- v[3:4] - v[1:2]
    beyond <- v[5:6] - v[3:4]
    expect_equal(sqrt(sum(beyond^2)), 8, tolerance = 0.2, scale = 1)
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
  m <- pex_example("warden_ssd")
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
