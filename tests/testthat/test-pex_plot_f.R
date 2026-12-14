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
