# Tests for R/pex_report_f.R

test_that("pex_report writes one self-contained page about the model", {
  skip_if_not_installed("jsonlite")
  m <- pex_test_three_state()
  m$name <- "Three <b>state</b>"
  m$description <- "<script>alert(1)</script> & more"
  m$parameters$description[1] <- "<img src=x onerror=alert(1)>"
  path <- tempfile(fileext = ".html")
  on.exit(unlink(path))
  html <- pex_report(m, file = path)
  expect_identical(readLines(path, encoding = "UTF-8"), strsplit(html, "\n", fixed = TRUE)[[1]])
  expect_match(html, "^<!DOCTYPE html>")
  expect_match(html, "Three &lt;b&gt;state&lt;/b&gt;", fixed = TRUE)
  expect_match(html, "&lt;script&gt;alert(1)&lt;/script&gt; &amp; more", fixed = TRUE)
  expect_false(grepl("<script", html, ignore.case = TRUE))
  expect_false(grepl("<img src=x", html, fixed = TRUE))
  expect_false(grepl("(src|href)=\"https?:", html))
  expect_false(grepl("<link", html, fixed = TRUE))
  for (h in c("Summary", "Settings", "Model structure", "Inputs", "Transitions",
              "Costs and utilities", "Checks", "Results")) {
    expect_match(html, paste0(">", h, "</h2>"), fixed = TRUE)
  }
  for (h in c("One-way sensitivity analysis", "Scenario analysis",
              "Probabilistic sensitivity analysis")) {
    expect_false(grepl(h, html, fixed = TRUE))
  }
  expect_match(html, "data:image/png;base64,", fixed = TRUE)
  expect_match(html, "alt=\"Costs and QALYs of each strategy", fixed = TRUE)
  expect_match(html, "<svg", fixed = TRUE)
  expect_match(html, "rate_to_prob(base_rate * hr_new)", fixed = TRUE)
})

test_that("the report's and the methods' parameter tables show the sources when given", {
  skip_if_not_installed("jsonlite")
  m <- pex_test_three_state()
  expect_false(grepl("<th>Source</th>", pex_report(m), fixed = TRUE))
  m$parameters$source[1] <- "Trial X (2021)"
  html <- pex_report(m)
  expect_match(html, "<th>Source</th>", fixed = TRUE)
  expect_match(html, "Trial X (2021)", fixed = TRUE)
  expect_match(paste(pex_methods(m), collapse = "\n"), "Trial X (2021)", fixed = TRUE)
})

test_that("the report ends with the CHEERS checklist and shows the PSAs of every run and a DCEA", {
  skip_if_not_installed("jsonlite")
  m <- pex_example("hiv")
  all <- pex_run_psa_scenarios(m, n_sim = 20, seed = 1)
  d <- pex_dcea(m, patients = 1000)
  html <- pex_report(m, psa_scenarios = all, dcea = d)
  at <- vapply(c(">PSA of every scenario</h2>", ">Distributional cost-effectiveness analysis</h2>",
                 ">CHEERS 2022 checklist</h2>"), \(h) regexpr(h, html, fixed = TRUE)[[1]], 1)
  expect_true(all(at > 0) && !is.unsorted(at))
  expect_match(html, "Equity-efficiency impact plane", fixed = TRUE)
  expect_false(grepl("CHEERS 2022 checklist</h2>", pex_report(m, short = TRUE), fixed = TRUE))
  expect_error(pex_report(m, psa_scenarios = pex_run_psa(m, n_sim = 10)),
               "'psa_scenarios' must be the result of pex_run_psa_scenarios()", fixed = TRUE)
  other <- m
  other$parameters$value[1] <- other$parameters$value[1] + 1
  expect_error(pex_report(other, psa_scenarios = all), "run on another version of the model")
})

test_that("the report lists the checklist after the checks", {
  skip_if_not_installed("jsonlite")
  html <- pex_report(pex_test_three_state())
  at <- vapply(c(">Checks</h2>", ">Checklist</h2>", ">Results</h2>"),
               \(h) regexpr(h, html, fixed = TRUE)[[1]], 1)
  expect_true(all(at > 0) && !is.unsorted(at))
  expect_match(html, "<td>To do</td><td>Give the source of each parameter</td>", fixed = TRUE)
  expect_match(html, "<td>Build &gt; 5. Parameters</td>", fixed = TRUE)
})

test_that("the report says how to read its warnings", {
  skip_if_not_installed("jsonlite")
  m <- pex_test_three_state()
  extra <- m$parameters[1L, ]
  extra$name <- "p_unused"
  m$parameters <- rbind(m$parameters, extra)
  expect_match(pex_report(m), paste0("<p>", .pex_warnings_note, "</p>"), fixed = TRUE)
})

test_that("pex_report writes a short summary with the key points and the results only", {
  m <- pex_example("hiv")
  html <- pex_report(m, short = TRUE, dsa = pex_run_dsa(m))
  expect_match(html, "<title>HIV: combination versus monotherapy | PExEasy summary</title>",
               fixed = TRUE)
  for (x in c("Short summary written on", "<h2>Key points</h2>", "<h2>Summary</h2>",
              ">One-way sensitivity analysis</h2>")) {
    expect_match(html, x, fixed = TRUE)
  }
  for (x in c("<h2>Checks</h2>", "<h2>Checklist</h2>", "Results without discounting")) {
    expect_false(grepl(x, html, fixed = TRUE))
  }
  expect_error(pex_report(m, short = NA), "'short' must be TRUE or FALSE")
})

test_that("pex_report adds the analyses it is given and refuses others", {
  skip_if_not_installed("jsonlite")
  m <- pex_add_scenarios(pex_test_three_state(), data.frame(
    scenario = "Short horizon", input = "time_horizon", value = "5"))
  dsa <- pex_run_dsa(m)
  sc <- pex_run_scenarios(m)
  psa <- pex_run_psa(m, n_sim = 50, seed = 1)
  html <- pex_report(m, dsa = dsa, scenarios = sc, psa = psa, wtp = seq(0, 50000, 1000))
  for (h in c("One-way sensitivity analysis", "Scenario analysis",
              "Probabilistic sensitivity analysis")) {
    expect_match(html, paste0(">", h, "</h2>"), fixed = TRUE)
  }
  expect_match(html, "Short horizon", fixed = TRUE)
  m2 <- m
  m2$parameters$value[1] <- 0.3
  expect_error(pex_report(m2, dsa = dsa), "'dsa'.*another version")
  expect_error(pex_report(m2, scenarios = sc), "'scenarios'.*another version")
  expect_error(pex_report(m2, psa = psa), "'psa'.*another version")
  expect_error(pex_report(m, psa = dsa), "'psa'")
  expect_error(pex_report(m, psa = psa, wtp = c(-1, 10)), "'wtp'")
  bad <- m
  bad$transitions$expression[1] <- "unknown_name"
  expect_error(pex_report(bad), "error")
})

test_that("pex_report adds the subgroups and refuses those of another version", {
  skip_if_not_installed("jsonlite")
  m <- pex_set_subgroups(pex_test_three_state(), data.frame(hr_new = c(0.5, 0.8)),
                         names = c("Frail", "Fit"), weights = c(1, 3),
                         descriptions = c("Over 80", "Under 80"))
  sg <- pex_run_subgroups(m)
  html <- pex_report(m, subgroups = sg)
  for (x in c(">Subgroups</h2>", "<td>Frail</td><td>Over 80</td><td>25%</td>",
              "<td>Fit</td><td>hr_new</td><td class=\"code\">0.8</td>",
              "<h3>New compared with Old</h3>", "<td>Population</td><td>100%</td>")) {
    expect_match(html, x, fixed = TRUE)
  }
  m2 <- m
  m2$subgroups$weight[1] <- 2
  expect_error(pex_report(m2, subgroups = sg), "'subgroups'.*another version")
  expect_error(pex_report(m, subgroups = pex_run_dsa(m)),
               "'subgroups' must be the result of pex_run_subgroups")
  expect_false(grepl(">Subgroups</h2>", pex_report(m), fixed = TRUE))
})

test_that("pex_report escapes the currency in its paragraphs", {
  skip_if_not_installed("jsonlite")
  m <- pex_set_subgroups(pex_test_three_state(), data.frame(hr_new = c(0.5, 0.8)))
  m$settings$currency <- "<b>"
  html <- pex_report(m, dsa = pex_run_dsa(m), subgroups = pex_run_subgroups(m))
  expect_match(html, "monetary benefits at &lt;b&gt;", fixed = TRUE)
  expect_match(html, "compared with Old at &lt;b&gt;", fixed = TRUE)
  expect_false(grepl(" at <b>", html, fixed = TRUE))
})

test_that("pex_report adds threshold analyses", {
  skip_if_not_installed("jsonlite")
  m <- pex_test_three_state()
  for (sec in c("transitions", "state_values")) {
    m[[sec]]$strategy[m[[sec]]$strategy %in% "New"] <- "New <b>"
  }
  m$strategies$name[2] <- "New <b>"
  ths <- list(pex_threshold(m, "hr_new", "New <b>"),
              pex_threshold(m, "c_new", "New <b>", range = c(0, 5000)))
  html <- pex_report(m, threshold = ths)
  expect_match(html, ">Threshold analysis</h2>", fixed = TRUE)
  for (th in ths) expect_match(html, .pex_xml(.pex_threshold_sentence(th)), fixed = TRUE)
  expect_false(grepl("New <b>", html, fixed = TRUE))
  expect_match(pex_report(m, threshold = ths[[1]]), ">Threshold analysis</h2>", fixed = TRUE)
  m2 <- m
  m2$parameters$value[1] <- 0.3
  expect_error(pex_report(m2, threshold = ths), "'threshold'.*another version")
  expect_error(pex_report(m, threshold = list(ths[[1]], pex_run(m))), "'threshold'")
})

test_that("pex_report adds two-way analyses", {
  skip_if_not_installed("jsonlite")
  m <- pex_test_three_state()
  tw <- pex_twoway(m, "hr_new", "c_new", y_range = c(0, 5000), n = 5)
  html <- pex_report(m, twoway = tw)
  expect_match(html, ">Two-way sensitivity analysis</h2>", fixed = TRUE)
  expect_match(html, .pex_xml(.pex_twoway_sentence(tw)), fixed = TRUE)
  m2 <- m
  m2$parameters$value[1] <- 0.3
  expect_error(pex_report(m2, twoway = tw), "'twoway'.*another version")
  expect_error(pex_report(m, twoway = list(tw, pex_run(m))), "'twoway'")
})

test_that("pex_report says that a simulation's threshold and two-way runs had the same patient", {
  skip_if_not_installed("jsonlite")
  m <- pex_test_des()
  th <- pex_threshold(m, "cost_on", "B", range = c(50, 150), n = 3)
  tw <- pex_twoway(m, "cost_on", "cost_check", x_range = c(50, 150), y_range = c(0, 100),
                   n = 3)
  html <- pex_report(m, threshold = th, twoway = tw)
  expect_match(html, ">Threshold analysis</h2>", fixed = TRUE)
  expect_match(html, ">Two-way sensitivity analysis</h2>", fixed = TRUE)
  expect_match(html, paste("Every run simulated the same patient, with the same random numbers:",
                           "with other patients, the thresholds would differ by their Monte",
                           "Carlo error."), fixed = TRUE)
  expect_match(html, "the edges between the strategies would move by their Monte Carlo error.",
               fixed = TRUE)
})

test_that("the report's PSA section ranks the parameters by EVPPI", {
  skip_if_not_installed("jsonlite")
  m <- pex_test_three_state()
  html <- pex_report(m, psa = pex_run_psa(m, n_sim = 100, seed = 1), wtp = c(0, 20000))
  expect_match(html, ">Value of information by parameter</h3>", fixed = TRUE)
  expect_match(html, "<td>hr_new</td>", fixed = TRUE)
  expect_match(html, ">Expected loss</h3>", fixed = TRUE)
})

test_that("the report gives the value of information for a population", {
  skip_if_not_installed("jsonlite")
  m <- pex_test_three_state()
  psa <- pex_run_psa(m, n_sim = 100, seed = 1)
  pop <- pex_population(1000, 10)
  html <- pex_report(m, psa = psa, wtp = c(0, 20000), population = pop)
  expect_match(html, "for a population of 8,608 people", fixed = TRUE)
  expect_match(html, ">Population EVPPI</th>", fixed = TRUE)
  ev <- pex_evppi(psa, 20000, population = pop)
  expect_match(html, paste0(">", .pex_fmt(ev$evppi[1], 0), "</td>"), fixed = TRUE)
  expect_false(grepl("per person", pex_report(m, psa = psa, population = pop), fixed = TRUE))
  expect_error(pex_report(m, psa = psa, population = -1), "population")
})

test_that("the report shows the convergence of the PSA", {
  skip_if_not_installed("jsonlite")
  m <- pex_test_three_state()
  psa <- pex_run_psa(m, n_sim = 100, seed = 1)
  html <- pex_report(m, psa = psa, wtp = c(0, 20000))
  expect_match(html, ">Convergence</h3>", fixed = TRUE)
  expect_match(html, ">Monte Carlo standard error</th>", fixed = TRUE)
  conv <- pex_convergence(psa)
  expect_match(html, paste0(">", .pex_fmt(conv$inmb[100], 0), "</td>"), fixed = TRUE)
})

test_that("the report names the scenario of a PSA, with its changes and warnings", {
  skip_if_not_installed("jsonlite")
  m <- pex_test_three_state()
  m$parameters$dist[m$parameters$name == "c_new"] <- "uniform"
  m$parameters$min[m$parameters$name == "c_new"] <- 300
  m$parameters$max[m$parameters$name == "c_new"] <- 700
  m <- pex_add_scenarios(m, data.frame(scenario = "Price & deaths", input = c("c_new", "p_HD"),
                                       value = c("600", "p_HD * 2")))
  psa <- pex_run_psa(m, n_sim = 50, seed = 1, scenario = "Price & deaths")
  html <- pex_report(m, psa = psa, wtp = c(0, 20000))
  expect_match(html, ">Probabilistic sensitivity analysis of a scenario</h2>", fixed = TRUE)
  expect_match(html, paste0("<p>This analysis is of a scenario, Price &amp; deaths: the base ",
                            "case with the changes listed here."), fixed = TRUE)
  expect_match(html, "<caption>Changes of the scenario</caption>", fixed = TRUE)
  expect_match(html, "<tr><td>p_HD</td><td class=\"code\">p_HD * 2</td></tr>", fixed = TRUE)
  expect_match(html, "<caption>Warnings of the scenario&#39;s model</caption>", fixed = TRUE)
  expect_match(html, "so the PSA does not use the scenario&#39;s value (600).", fixed = TRUE)
  expect_false(grepl("of a scenario</h2>", pex_report(m, psa = pex_run_psa(m, n_sim = 50,
                                                                             seed = 1)),
                     fixed = TRUE))
  other <- m
  other$scenarios$value[1] <- "650"
  expect_error(pex_report(other, psa = psa), "'psa' was run on another version", fixed = TRUE)
})

test_that("the report refuses a PSA made from samples", {
  skip_if_not_installed("jsonlite")
  m <- pex_test_three_state()
  psa <- pex_run_psa(m, n_sim = 20, seed = 1)
  expect_error(pex_report(m, psa = pex_psa(psa$cost, psa$qaly, psa$params)),
               paste("pex_report(): 'psa' was made from samples by pex_psa(); give the PSA of",
                     "this model, from pex_run_psa()."), fixed = TRUE)
})

test_that("the report shows the results by time horizon", {
  skip_if_not_installed("jsonlite")
  m <- pex_test_three_state()
  html <- pex_report(m)
  expect_match(html, ">Results by time horizon</h3>", fixed = TRUE)
  expect_match(html, .pex_horizon_sentence(pex_horizon(pex_run(m)), "GBP"), fixed = TRUE)
  expect_false(grepl("Results by time horizon", pex_report(pex_test_two_state()), fixed = TRUE))
})

test_that("the report shows the results by health state", {
  skip_if_not_installed("jsonlite")
  m <- pex_test_three_state()
  html <- pex_report(m)
  expect_match(html, ">Results by health state</h3>", fixed = TRUE)
  for (caption in c("QALYs by health state", "Life years by health state",
                    "Costs by health state")) {
    expect_match(html, caption, fixed = TRUE)
  }
  bs <- pex_run(m)$by_state
  sick_new <- bs$strategy == "New" & bs$state == "Sick"
  expect_match(html, paste0(">", .pex_fmt(bs$qaly[sick_new], 3), "</td>"), fixed = TRUE)
  expect_match(html, paste0(">", .pex_fmt(bs$cost[sick_new], 0), "</td>"), fixed = TRUE)
})

test_that("the report gives the undiscounted life years by health state", {
  skip_if_not_installed("jsonlite")
  html <- pex_report(pex_test_three_state())
  expect_match(html, "Life years by health state, undiscounted (clinical outcomes)",
               fixed = TRUE)
})

test_that("the report gives small QALYs by health state enough decimals", {
  skip_if_not_installed("jsonlite")
  html <- pex_report(pex_test_two_state(utility = "0.001"))
  expect_match(html, "<td>Alive</td><td class=\"num\">0.0068</td>", fixed = TRUE)
  expect_match(html, "<td>Dead</td><td class=\"num\">0.0000</td>", fixed = TRUE)
})

test_that("report numbers are written in full", {
  expect_identical(.pex_report_num(c(1e5, 0.25, NA)), c("100,000", "0.25", ""))
})

test_that("the report lists the correlations between parameters", {
  skip_if_not_installed("jsonlite")
  html <- pex_report(pex_example("thr"))
  expect_match(html, "Correlations between parameters (probabilistic analysis)", fixed = TRUE)
  expect_match(html, "<td>lngamma</td><td>cons</td>", fixed = TRUE)
  expect_false(grepl("Correlations between parameters", pex_report(pex_test_three_state()),
                     fixed = TRUE))
})

test_that("the report shows the sets of samples and says which the PSA repeated", {
  skip_if_not_installed("jsonlite")
  m <- pex_set_samples(pex_test_three_state(), data.frame(hr_new = c(0.5, 0.6, 0.7),
                                                          u_S = c(0.5, 0.6, 0.64)), "NMA")
  html <- pex_report(m, psa = pex_run_psa(m, n_sim = 5, seed = 1))
  expect_match(html, "<td>samples</td><td>3 samples of set NMA</td>", fixed = TRUE)
  expect_match(html, "<caption>Samples for the PSA</caption>", fixed = TRUE)
  expect_match(html, paste0("<tr><td>NMA</td><td>hr_new</td><td class=\"num\">3</td>",
                            "<td class=\"num\">0.6</td><td class=\"num\">0.505</td>",
                            "<td class=\"num\">0.695</td></tr>"), fixed = TRUE)
  expect_match(html, paste0("Set &#39;NMA&#39; has 3 samples, fewer than the PSA&#39;s 5, so ",
                            "they are drawn with replacement"), fixed = TRUE)
  expect_false(grepl("Samples for the PSA", pex_report(pex_test_three_state()), fixed = TRUE))
})

test_that("the report shows which states track the time in them", {
  skip_if_not_installed("jsonlite")
  html <- pex_report(pex_example("sick_sicker_time"))
  expect_match(html, "<th>Time in state</th>", fixed = TRUE)
  expect_match(html, "tracked for 75 cycles", fixed = TRUE)
  expect_false(grepl("Time in state", pex_report(pex_test_three_state()), fixed = TRUE))
})

test_that("the report shows the starting shares of the strategies that have their own", {
  skip_if_not_installed("jsonlite")
  m <- pex_add_initial_shares(pex_test_three_state(), data.frame(
    strategy = "New", state = c("Healthy", "Sick"), expression = c("C", "p_SD * 2.5")))
  html <- pex_report(m)
  expect_match(html, "<caption>New: starting shares</caption>", fixed = TRUE)
  expect_match(html, "<td class=\"code\">p_SD * 2.5</td>", fixed = TRUE)
  expect_match(html, "The other strategies start with the shares of the health states.",
               fixed = TRUE)
  expect_false(grepl("Old: starting shares", html, fixed = TRUE))
  expect_false(grepl("starting shares", pex_report(pex_test_three_state()), fixed = TRUE))
})

test_that("the report shows the values at the start of the strategies that have them", {
  skip_if_not_installed("jsonlite")
  m <- pex_add_start_values(pex_test_three_state(), data.frame(
    strategy = "New", state = c("Healthy", "Sick"), value = c("cost", "qaly"),
    expression = c("c_new * 4", "-0.1")))
  html <- pex_report(m)
  expect_match(html, "<caption>New: values at the start</caption>", fixed = TRUE)
  expect_match(html, "<td class=\"code\">c_new * 4</td>", fixed = TRUE)
  expect_match(html, "<th>QALYs at the start</th>", fixed = TRUE)
  expect_match(html, "Values at the start are counted once", fixed = TRUE)
  expect_false(grepl("Old: values at the start", html, fixed = TRUE))
  expect_false(grepl("at the start", pex_report(pex_test_three_state()), fixed = TRUE))
})

test_that("the report of a partitioned survival model shows its curves", {
  skip_if_not_installed("jsonlite")
  html <- pex_report(pex_test_psm())
  expect_match(html, "<td>Partitioned survival</td>", fixed = TRUE)
  expect_match(html, "<h2>Survival curves</h2>", fixed = TRUE)
  expect_match(html, "surv_exponential(time, r_pfs * hr)", fixed = TRUE)
  expect_false(grepl("<h2>Transitions</h2>", html, fixed = TRUE))
  expect_false(grepl("Share at start", html, fixed = TRUE))
  expect_match(pex_report(pex_test_three_state()), "<td>Markov</td>", fixed = TRUE)
})

test_that("the report shows observed survival and the comparison with it", {
  skip_if_not_installed("jsonlite")
  m <- pex_add_observed(pex_test_psm(), data.frame(
    strategy = c("A", "B"), curve = c("PF", "Overall survival"), time = c(1, 2),
    survival = c(0.7, 0.85)))
  psa <- pex_run_psa(pex_test_psm(), n_sim = 20, seed = 1)
  html <- pex_report(m, psa = psa)
  expect_match(html, "<caption>Observed survival", fixed = TRUE)
  expect_match(html, paste0("<tr><td>A</td><td>PF</td><td class=\"num\">1</td>",
                            "<td class=\"num\">0.7</td></tr>"), fixed = TRUE)
  expect_match(html, "<caption>The model compared with observed survival", fixed = TRUE)
  expect_match(html, paste0("<tr><td>PF</td><td>A</td><td class=\"num\">1</td>",
                            "<td class=\"num\">1.00</td><td class=\"num\">4.1</td>",
                            "<td class=\"num\">1.00</td></tr>"), fixed = TRUE)
  expect_match(html, ">Probabilistic sensitivity analysis</h2>", fixed = TRUE)
  expect_false(grepl("bserved survival", pex_report(pex_test_psm()), fixed = TRUE))
})

test_that("the report shows the budget table and the budget impact", {
  skip_if_not_installed("jsonlite")
  html <- pex_report(pex_test_budget())
  expect_match(html, "<caption>People starting each strategy each year", fixed = TRUE)
  expect_match(html, "<h3>Budget impact</h3>", fixed = TRUE)
  expect_match(html, "86,400", fixed = TRUE)
  expect_false(grepl("udget", pex_report(pex_test_three_state()), fixed = TRUE))
  bad <- pex_add_budget(pex_test_budget(), data.frame(year = 0, strategy = "A", current = 1,
                                                       new = 1))
  expect_match(pex_report(bad), "The budget table has rows that cannot be used", fixed = TRUE)
})

test_that("the report and the methods show price changes and scenarios of the budget table", {
  skip_if_not_installed("jsonlite")
  m <- pex_test_budget()
  m$price_changes <- data.frame(strategy = "B", category = "drug", year = 2, multiplier = 0.5)
  m$budget_scenarios <- data.frame(scenario = "Faster", year = 1, strategy = c("A", "B"),
                                   current = c(1000, 0), new = c(500, 500))
  html <- pex_report(m)
  expect_match(html, "<caption>Price changes</caption>", fixed = TRUE)
  expect_match(html, "Budget impact of each scenario of the budget table", fixed = TRUE)
  expect_match(html, "142,100", fixed = TRUE)
  methods <- pex_methods(m)
  expect_match(methods, "whichever year people started in", fixed = TRUE)
  expect_match(methods, "Scenarios of the budget table changed the people", fixed = TRUE)
  m$price_changes$strategy <- "Other"
  expect_match(pex_report(m), "The price changes have rows that cannot be used", fixed = TRUE)
})

test_that("the report says why a model without cost categories has no budget impact", {
  skip_if_not_installed("jsonlite")
  m <- pex_test_budget()
  m$cost_categories <- m$cost_categories[0, ]
  m$state_values <- m$state_values[m$state_values$value == "utility", ]
  expect_match(suppressWarnings(pex_report(m)),
               "The model has no cost categories, so the budget impact is not shown.",
               fixed = TRUE)
})

test_that("the report shows the budget impact of the PSA samples", {
  skip_if_not_installed("jsonlite")
  m <- pex_test_budget_psa()
  psa <- pex_run_psa(m, n_sim = 40, seed = 3)
  bia <- pex_budget_impact(psa)
  html <- pex_report(m, psa = psa, wtp = c(0, 20000))
  psa_part <- sub(".*>Probabilistic sensitivity analysis</h2>", "", html)
  expect_match(psa_part, "<h3>Budget impact</h3>", fixed = TRUE)
  expect_match(psa_part, "<caption>Budget impact by year over the samples (GBP)</caption>",
               fixed = TRUE)
  y <- bia$years
  expect_match(psa_part, paste0(.pex_fmt(y$cumulative_impact[3], 0), " (",
                                .pex_fmt(y$cumulative_lower[3], 0), " to ",
                                .pex_fmt(y$cumulative_upper[3], 0), ")"), fixed = TRUE)
  expect_match(psa_part, "alt=\"Budget impact of each year, mean and 95% interval\"",
               fixed = TRUE)
  # The budget table changes no result, so it can change after the PSA.
  longer <- pex_add_budget(m, rbind(m$budget, data.frame(year = 4, strategy = "A",
                                                         current = 10, new = 10)))
  html <- pex_report(longer, psa = psa, wtp = c(0, 20000))
  psa_part <- sub(".*>Probabilistic sensitivity analysis</h2>", "", html)
  expect_match(psa_part, paste0("The PSA kept the costs of the first 3 years after starting, ",
                                "the years of the budget table when it ran, and this budget ",
                                "runs for 4 years."), fixed = TRUE)
  bad <- pex_add_budget(m, data.frame(year = 0, strategy = "A", current = 1, new = 1))
  psa_part <- sub(".*>Probabilistic sensitivity analysis</h2>", "",
                  pex_report(bad, psa = psa, wtp = c(0, 20000)))
  expect_false(grepl("udget", psa_part, fixed = TRUE))
  three <- pex_test_three_state()
  psa_part <- sub(".*>Probabilistic sensitivity analysis</h2>", "",
                  pex_report(three, psa = pex_run_psa(three, n_sim = 30, seed = 1),
                             wtp = c(0, 20000)))
  expect_false(grepl("udget", psa_part, fixed = TRUE))
})

test_that("the report shows the budget impact of each scenario", {
  skip_if_not_installed("jsonlite")
  m <- pex_add_scenarios(pex_test_budget(), data.frame(
    scenario = c("Riskier", "Short"), input = c("p_A", "time_horizon"), value = c("0.3", "2")))
  sc <- pex_run_scenarios(m)
  part <- sub(".*>Scenario analysis</h2>", "", pex_report(m, scenarios = sc))
  num <- function(x) paste0("<td class=\"num\">", x, "</td>", collapse = "")
  for (x in c("<h3>Budget impact</h3>",
              "<caption>Budget impact of each scenario by year (GBP)</caption>",
              paste0("<tr><td>Riskier</td>", num(c("20,000", "30,000", "39,400", "89,400",
                                                    "3,000")), "</tr>"),
              paste0("<tr><td>Short</td>", num(rep("-", 5)), "</tr>"),
              paste0("Scenario &#39;Short&#39;: the budget runs for 3 years, longer than the ",
                     "time horizon of 2 years."),
              "alt=\"Total budget impact of each scenario\"")) {
    expect_match(part, x, fixed = TRUE)
  }
  # The budget table changes no result, so it can change after the scenarios.
  first <- pex_add_budget(m, m$budget[m$budget$year == 1, ])
  part <- sub(".*>Scenario analysis</h2>", "", pex_report(first, scenarios = sc))
  expect_match(part, paste0("<tr><td>Short</td>", num(c("20,000", "20,000", "0")), "</tr>"),
               fixed = TRUE)
  expect_false(grepl("the budget runs for", part, fixed = TRUE))
  bad <- pex_add_budget(m, data.frame(year = 0, strategy = "A", current = 1, new = 1))
  part <- sub(".*>Scenario analysis</h2>", "", pex_report(bad, scenarios = sc))
  expect_false(grepl("udget", part, fixed = TRUE))
  three <- pex_add_scenarios(pex_test_three_state(), data.frame(
    scenario = "Cheap", input = "c_new", value = "250"))
  part <- sub(".*>Scenario analysis</h2>", "",
              pex_report(three, scenarios = pex_run_scenarios(three)))
  expect_false(grepl("udget", part, fixed = TRUE))
})

test_that("the report shows parameter groups and their EVPPI", {
  skip_if_not_installed("jsonlite")
  m <- pex_add_parameter_groups(pex_test_three_state(), data.frame(
    group = c("Utilities", "Utilities", "Rates", "Rates", "Rates"),
    parameter = c("u_H", "u_S", "base_rate", "hr_new", "p_SD")))
  psa <- pex_run_psa(pex_test_three_state(), n_sim = 100, seed = 1)
  html <- pex_report(m, psa = psa)
  expect_match(html, "<caption>Groups of parameters for the EVPPI", fixed = TRUE)
  expect_match(html, "<tr><td>Rates</td><td>hr_new</td></tr>", fixed = TRUE)
  ev <- pex_evppi(psa, parameters = list(Utilities = c("u_H", "u_S")))
  expect_match(html, paste0("<tr><td>Utilities</td><td>u_H, u_S</td><td class=\"num\">",
                            .pex_fmt(ev$evppi, 2), "</td></tr>"), fixed = TRUE)
  expect_match(html, "Group &#39;Rates&#39; (3 parameters) needs at least 250 samples",
               fixed = TRUE)
  expect_false(grepl("Groups of parameters", pex_report(pex_test_three_state()),
                     fixed = TRUE))
})

test_that(".pex_evppi_note flags estimates above the EVPI", {
  none <- data.frame(group = character(), parameters = integer(), samples = numeric())
  ev <- function(x) structure(data.frame(parameter = c("a", "Costs"), evppi = x),
                              evpi = 1.6, population = 1)
  expect_null(.pex_evppi_note(none, 100, ev(c(1.61, 0.2))))
  expect_equal(.pex_evppi_note(none, 100, ev(c(2.1, 0.2))),
               paste("The estimate for 'a' is above the EVPI, the most any information",
                     "can be worth, so it is imprecise, usually because few samples change",
                     "the best strategy: more samples give a more precise estimate."))
  expect_match(.pex_evppi_note(none, 100, ev(c(2.1, 1.7))),
               "^The estimates for 'a' and 'Costs' are above the EVPI")
  left <- data.frame(group = "Big", parameters = 3L, samples = 250)
  expect_match(.pex_evppi_note(left, 100, ev(c(2.1, 0.2))),
               "the PSA has 100. The estimate for 'a' is above", fixed = TRUE)
})

test_that(".pex_evppi_note flags a group estimated below one of its parameters", {
  none <- data.frame(group = character(), parameters = integer(), samples = numeric())
  ev <- structure(data.frame(parameter = c("c_A", "Costs", "c_B"),
                             description = c("Cost in A", "c_A, c_B", "Cost in B"),
                             n_parameters = c(1L, 2L, 1L), evppi = c(1.8, 1.6, 0.1)),
                  evpi = 2, population = 1)
  expect_equal(.pex_evppi_note(none, 100, ev),
               paste("The estimate for group 'Costs' is below that for 'c_A', one of its",
                     "parameters, but a group is worth at least as much as each of its",
                     "parameters: the estimates are imprecise, usually because few samples",
                     "change the best strategy, and more samples give more precise ones."))
  ev$evppi[2] <- 1.79
  expect_null(.pex_evppi_note(none, 100, ev))
})

test_that("the report shows the value of each study from pex_evsi()", {
  skip_if_not_installed("jsonlite")
  m <- pex_example("thr")
  psa <- pex_run_psa(m, n_sim = 200, seed = 1)
  e <- pex_evsi(psa, "u_successP", "normal_known", n = c(10, 100), sd = 0.2, wtp = 2200)
  html <- pex_report(m, psa = psa, evsi = e)
  expect_match(html, "<h3>Value of a study</h3>", fixed = TRUE)
  expect_match(html, paste0("The study: the mean of measurements of &#39;u_successP&#39;, each ",
                            "with a standard deviation of 0.2, at GBP 2,200 per QALY. The EVPPI ",
                            "of its parameter is ", .pex_fmt(attr(e, "evppi"), 2),
                            " per person."), fixed = TRUE)
  expect_match(html, "<th class=\"num\">EVSI per person</th>", fixed = TRUE)
  expect_match(html, paste0("<tr><td class=\"num\">100</td><td class=\"num\">",
                            .pex_fmt(e$evsi[2], 2), "</td>"), fixed = TRUE)
  expect_match(html, "alt=\"Expected value of sample information per person", fixed = TRUE)
  pop <- pex_population(1000, 10)
  html <- pex_report(m, psa = psa, evsi = e, population = pop)
  expect_match(html, "<th class=\"num\">Population EVSI</th>", fixed = TRUE)
  expect_match(html, paste0(">", .pex_fmt(e$evsi[2] * pop, 0), "</td>"), fixed = TRUE)
  per_500 <- pex_evsi(psa, "u_successP", "normal_known", n = c(10, 100), sd = 0.2, wtp = 2200,
                      population = 500)
  expect_match(pex_report(m, psa = psa, evsi = per_500, population = pop),
               paste0(">", .pex_fmt(e$evsi[2] * pop, 0), "</td>"), fixed = TRUE)
  trial <- pex_evsi(psa, c("omrPTHR", "omrRTHR"), "trial_binary", n = c(5, 50), wtp = 2200)
  both <- pex_report(m, psa = psa, evsi = list(e, trial))
  expect_match(both, "<h3>Value of studies</h3>", fixed = TRUE)
  expect_match(both, "<h4>Study 2</h4>", fixed = TRUE)
  expect_match(both, paste0("the numbers of people with an event in two groups of the same size, ",
                            "of probability &#39;omrPTHR&#39; in the first group and ",
                            "&#39;omrRTHR&#39; in the second"), fixed = TRUE)
  expect_match(both, "<th class=\"num\">People per group</th>", fixed = TRUE)
  expect_false(grepl("Value of a study", pex_report(m, psa = psa), fixed = TRUE))
  expect_false(grepl("Value of a study", pex_report(m, psa = psa, evsi = list()), fixed = TRUE))
})

test_that("the report refuses an EVSI that was not estimated from its PSA", {
  skip_if_not_installed("jsonlite")
  m <- pex_example("thr")
  psa <- pex_run_psa(m, n_sim = 200, seed = 1)
  e <- pex_evsi(psa, "omrPTHR", "binary", n = 10, wtp = 2200)
  expect_error(pex_report(m, evsi = e),
               "pex_report(): 'evsi' needs the PSA it was estimated from, given as 'psa'.",
               fixed = TRUE)
  expect_error(pex_report(m, psa = pex_run_psa(m, n_sim = 200, seed = 2), evsi = e),
               paste("pex_report(): 'evsi' was estimated from another PSA; estimate it",
                     "again from this one."), fixed = TRUE)
  moved <- e
  attr(moved, "parameters") <- "omrRTHR_old"
  expect_error(pex_report(m, psa = psa, evsi = moved), "another PSA", fixed = TRUE)
  expect_error(pex_report(m, psa = psa, evsi = data.frame(n = 10, evsi = 1)),
               "pex_report(): 'evsi' must be the result of pex_evsi() or a list of them.",
               fixed = TRUE)
  expect_error(pex_report(m, psa = psa, evsi = list(e, pex_evpi(psa, 2200))),
               "'evsi' must be the result of pex_evsi()", fixed = TRUE)
  expect_error(pex_report(m, psa = psa, evsi = pex_evsi(psa, "omrPTHR", "binary", n = 10,
                                                         wtp = 2200, population = 0)),
               paste("pex_report(): 'evsi' was estimated for a population of 0, which keeps",
                     "no values per person; estimate it again with population = 1."),
               fixed = TRUE)
})

test_that(".pex_evsi_note flags estimates above the EVPPI or below that of a smaller study", {
  ev <- function(x, evppi = 1, design = "binary", population = 1) {
    structure(data.frame(n = c(10, 100, 1000), evsi = x), wtp = 100, evpi = 2, evppi = evppi,
              population = population, design = design, parameters = "p", sd = NULL, seed = 1)
  }
  expect_null(.pex_evsi_note(ev(c(0.2, 0.6, 1.014))))
  expect_equal(.pex_evsi_note(ev(c(0.2, 0.6, 1.2))),
               paste("The estimate for 1,000 people is above the EVPPI, the most a study of",
                     "these parameters can be worth, so it is imprecise, usually because few",
                     "samples change the best strategy: more samples give a more precise",
                     "estimate."))
  expect_match(.pex_evsi_note(ev(c(0.2, 1.1, 1.2))),
               "^The estimates for 100 and 1,000 people are above the EVPPI, the most a study")
  expect_equal(.pex_evsi_note(ev(c(0.6, 0.4, 0.7))),
               paste("The estimate for 100 people is below that of a smaller study, but a",
                     "larger study is worth at least as much as a smaller one: the estimates",
                     "are imprecise, usually because few samples change the best strategy, and",
                     "more samples give more precise ones."))
  expect_match(.pex_evsi_note(ev(c(0.6, 0.4, 0.5), design = "trial_binary")),
               "^The estimates for 100 and 1,000 people per group are below that of a smaller")
  expect_null(.pex_evsi_note(ev(c(0.6, 0.59, 0.7))))
  expect_null(.pex_evsi_note(ev(c(20, 60, 105), evppi = 100, population = 1000)))
  expect_match(.pex_evsi_note(ev(c(20, 60, 107), evppi = 100, population = 1000)),
               "^The estimate for 1,000 people is above the EVPPI")
  expect_equal(.pex_evsi_note(ev(c(0, 0.01, 0), evppi = 0)),
               paste("The EVPPI of the study's parameters is 0: at this threshold no study of",
                     "them can change the decision, so its EVSI is 0, and estimates above 0",
                     "come from the noise of the samples."))
})

test_that(".pex_evsi_table gives the EVSI of each size and its share of the EVPPI", {
  ev <- structure(data.frame(n = c(10, 1000), evsi = c(0.3, 1.5)), wtp = 100, evpi = 3,
                  evppi = 2, population = 1, design = "trial_binary", parameters = c("a", "b"),
                  sd = NULL, seed = 1)
  expect_identical(.pex_evsi_table(ev), data.frame(
    `People per group` = c("10", "1,000"), `EVSI per person` = c("0.30", "1.50"),
    `Share of the EVPPI` = c("15%", "75%"), check.names = FALSE))
  pop <- .pex_voi_population(ev, "evsi", 1000)
  attr(pop, "design") <- "binary"
  attr(pop, "evppi") <- 0
  expect_identical(.pex_evsi_table(pop), data.frame(
    People = c("10", "1,000"), `Population EVSI` = c("300", "1,500"),
    `Share of the EVPPI` = c("-", "-"), check.names = FALSE))
})

test_that(".pex_evppi_table gives each EVPPI and, when it has one, its standard error", {
  ev <- structure(data.frame(parameter = c("a", "Both"), description = c("Rate", "a, b"),
                             n_parameters = c(1L, 2L), evppi = c(1.5, 2.25)),
                  wtp = 100, evpi = 3, population = 1)
  expect_identical(.pex_evppi_table(ev), data.frame(
    `Parameter or group` = c("a", "Both"), `Description or parameters` = c("Rate", "a, b"),
    `EVPPI per person` = c("1.50", "2.25"), check.names = FALSE))
  ev$se <- c(0.25, NA)
  expect_identical(.pex_evppi_table(ev), data.frame(
    `Parameter or group` = c("a", "Both"), `Description or parameters` = c("Rate", "a, b"),
    `EVPPI per person` = c("1.50", "2.25"), `Standard error` = c("0.25", "-"),
    check.names = FALSE))
  one <- ev
  one$n_parameters <- 1L
  expect_identical(.pex_evppi_table(.pex_voi_population(one, "evppi", 1000)), data.frame(
    Parameter = c("a", "Both"), Description = c("Rate", "a, b"),
    `Population EVPPI` = c("1,500", "2,250"), `Standard error` = c("250", "-"),
    check.names = FALSE))
})

test_that(".pex_evsi_table gives the standard error of each size after its EVSI", {
  ev <- structure(data.frame(n = c(10, 1000), evsi = c(0.3, 1.5), se = c(0.25, NA)),
                  wtp = 100, evpi = 3, evppi = 2, population = 1, design = "binary",
                  parameters = "a", sd = NULL, seed = 1)
  expect_identical(.pex_evsi_table(ev), data.frame(
    People = c("10", "1,000"), `EVSI per person` = c("0.30", "1.50"),
    `Standard error` = c("0.25", "-"), `Share of the EVPPI` = c("15%", "75%"),
    check.names = FALSE))
  expect_identical(.pex_evsi_table(.pex_voi_population(ev, "evsi", 1000))[["Standard error"]],
                   c("250", "-"))
})

test_that("the report shows the net benefit of each study from pex_enbs()", {
  skip_if_not_installed("jsonlite")
  m <- pex_example("thr")
  psa <- pex_run_psa(m, n_sim = 200, seed = 1)
  e <- pex_evsi(psa, "u_successP", "normal_known", n = c(10, 100), sd = 0.2, wtp = 2200)
  pop <- pex_population(1000, 10)
  en <- pex_enbs(e, setup_cost = 5000, cost_per_person = 12.5, population = pop)
  html <- pex_report(m, psa = psa, population = pop, evsi = e, enbs = en)
  expect_match(html, "<h3>Net benefit of a study</h3>", fixed = TRUE)
  expect_lt(regexpr("<h3>Value of a study</h3>", html, fixed = TRUE),
            regexpr("<h3>Net benefit of a study</h3>", html, fixed = TRUE))
  expect_match(html, paste0("<p>The expected net benefit of sampling (ENBS) for a population of ",
                            .pex_fmt(pop, 0), " people: the EVSI of each number of people in a ",
                            "study, for the population, less what the study costs (Ades, Lu and ",
                            "Claxton, 2004)."), fixed = TRUE)
  expect_match(html, paste("<p>The study: the mean of measurements of &#39;u_successP&#39;, each",
                           "with a standard deviation of 0.2, at GBP 2,200 per QALY. It costs",
                           "GBP 5,000 to set up and GBP 12.50 per person.</p>"), fixed = TRUE)
  best <- which.max(en$enbs)
  expect_match(html, paste0("<p>The best of these sizes is ", en$n[best], " people (ENBS GBP ",
                            .pex_fmt(en$enbs[best], 0), ")."), fixed = TRUE)
  expect_match(html, "<th class=\"num\">Study cost</th>", fixed = TRUE)
  expect_match(html, paste0("<td class=\"num\">", .pex_fmt(en$enbs[2], 0), "</td></tr>"),
               fixed = TRUE)
  expect_match(html, "alt=\"Expected net benefit of sampling", fixed = TRUE)
  ev <- structure(data.frame(n = c(10, 100), evsi = c(0.2, 5)), wtp = 2200,
                  evpi = pex_evpi(psa, 2200)$evpi, evppi = 1, population = 1, design = "binary",
                  parameters = "omrPTHR", seed = 1)
  costly <- pex_enbs(ev, setup_cost = 1e6, cost_per_person = 0, population = pop)
  html <- pex_report(m, psa = psa, population = pop, enbs = costly)
  expect_match(html, paste0("<p>No size is worth its cost: the highest ENBS, at 100 people, is ",
                            "GBP ", .pex_fmt(5 * pop - 1e6, 0), ".</p>"), fixed = TRUE)
  expect_match(html, "<p>The estimate for 100 people is above the EVPPI", fixed = TRUE)
  trial <- pex_evsi(psa, c("omrPTHR", "omrRTHR"), "trial_binary", n = c(5, 50), wtp = 2200)
  both <- pex_report(m, psa = psa, population = pop,
                     enbs = list(en, pex_enbs(trial, 1000, 20, population = pop)))
  expect_match(both, "<h3>Net benefit of studies</h3>", fixed = TRUE)
  expect_match(both, "<h4>Study 2</h4>", fixed = TRUE)
  expect_match(both, "It costs GBP 1,000 to set up and GBP 20 per person, in both groups.</p>",
               fixed = TRUE)
  expect_match(both, "<th class=\"num\">People per group</th>", fixed = TRUE)
  expect_false(grepl("Value of a study", both, fixed = TRUE))
  expect_false(grepl("Net benefit of", pex_report(m, psa = psa, population = pop, enbs = list()),
                     fixed = TRUE))
})

test_that("the report refuses an ENBS that is not of its PSA and population", {
  skip_if_not_installed("jsonlite")
  m <- pex_example("thr")
  psa <- pex_run_psa(m, n_sim = 200, seed = 1)
  e <- pex_evsi(psa, "omrPTHR", "binary", n = c(10, 20), wtp = 2200)
  en <- pex_enbs(e, 100, 1, population = 1000)
  expect_error(pex_report(m, population = 1000, enbs = en),
               "pex_report(): 'enbs' needs the PSA its EVSI was estimated from, given as 'psa'.",
               fixed = TRUE)
  expect_error(pex_report(m, psa = psa, enbs = en),
               paste("pex_report(): 'enbs' is for a population of 1,000, but 'population' is 1;",
                     "give both the same."), fixed = TRUE)
  expect_error(pex_report(m, psa = pex_run_psa(m, n_sim = 200, seed = 2), population = 1000,
                          enbs = en),
               paste("pex_report(): 'enbs' was estimated from another PSA; estimate its EVSI",
                     "again from this one."), fixed = TRUE)
  moved <- en
  attr(moved, "parameters") <- "omrPTHR_old"
  expect_error(pex_report(m, psa = psa, population = 1000, enbs = moved), "another PSA",
               fixed = TRUE)
  old <- en
  attr(old, "evpi") <- NULL
  for (bad in list(e, en[1:2, ], data.frame(n = 10, enbs = 1), list(en, e), old)) {
    expect_error(pex_report(m, psa = psa, population = 1000, enbs = bad),
                 "pex_report(): 'enbs' must be the result of pex_enbs() or a list of them.",
                 fixed = TRUE)
  }
  expect_match(pex_report(m, psa = psa, population = 1000 * (1 + 1e-12), enbs = en),
               "<h3>Net benefit of a study</h3>", fixed = TRUE)
  zero <- e
  zero$n[1] <- 0
  missing <- e
  missing$evsi[2] <- NA
  for (bad in list(zero, missing, e[0, ])) {
    expect_error(pex_report(m, psa = psa, evsi = bad),
                 "pex_report(): 'evsi' must be the result of pex_evsi() or a list of them.",
                 fixed = TRUE)
  }
})

test_that("the report gives the standard errors of the EVPPIs with evppi_se", {
  skip_if_not_installed("jsonlite")
  m <- pex_example("thr")
  psa <- pex_run_psa(m, n_sim = 200, seed = 1)
  html <- pex_report(m, psa = psa, evppi_se = TRUE)
  ev <- pex_evppi(psa, se = TRUE)
  i <- which(ev$parameter == "omrPTHR")
  expect_match(html, paste0("<th class=\"num\">EVPPI per person</th><th class=\"num\">",
                            "Standard error</th>"), fixed = TRUE)
  expect_match(html, paste0("<td class=\"num\">", .pex_fmt(ev$evppi[i], 2), "</td><td ",
                            "class=\"num\">", .pex_fmt(ev$se[i], 2), "</td></tr>"), fixed = TRUE)
  expect_match(html, paste("The standard errors (Strong, Oakley and Brennan, 2014) and the lines",
                           "across the bars, 1.96 standard errors either side of each estimate,",
                           "show how precisely the samples determine the estimates, not how far",
                           "an estimate may be from the true value."), fixed = TRUE)
  expect_false(grepl("Gaussian process", html, fixed = TRUE))
  plain <- pex_report(m, psa = psa)
  expect_false(grepl(">Standard error</th>", plain, fixed = TRUE))
  expect_false(grepl("either side of each estimate", plain, fixed = TRUE))
  for (bad in list(NA, "yes", c(TRUE, TRUE), 1)) {
    expect_error(pex_report(m, psa = psa, evppi_se = bad),
                 "pex_report(): 'evppi_se' must be TRUE or FALSE.", fixed = TRUE)
  }
  two <- pex_add_parameter_groups(m, data.frame(group = "Rates",
                                                parameter = c("omrPTHR", "omrRTHR")))
  html <- pex_report(two, psa = pex_run_psa(two, n_sim = 200, seed = 1), evppi_se = TRUE)
  expect_match(html, paste0("<td>Rates</td><td>omrPTHR, omrRTHR</td><td class=\"num\">",
                            "[0-9.,]+</td><td class=\"num\">[0-9.,]+</td></tr>"))
})

test_that("the report names a Gaussian process only for five parameters whose samples vary", {
  skip_if_not_installed("jsonlite")
  m <- pex_add_parameter_groups(pex_example("thr"), data.frame(
    group = "Survival", parameter = c("lngamma", "cons", "ageC", "maleC", "lnrrNP1")))
  psa <- pex_run_psa(m, n_sim = 600, seed = 1)
  gp <- ", Gaussian process regression for a group of five or more parameters,"
  expect_match(pex_report(m, psa = psa), gp, fixed = TRUE)
  psa$params[, "maleC"] <- psa$params[1, "maleC"]
  expect_false(grepl(gp, pex_report(m, psa = psa), fixed = TRUE))
})

test_that("the report gives the standard errors of a study and of its net benefit", {
  skip_if_not_installed("jsonlite")
  m <- pex_example("thr")
  psa <- pex_run_psa(m, n_sim = 200, seed = 1)
  e <- pex_evsi(psa, "u_successP", "normal_known", n = c(10, 100), sd = 0.2, wtp = 2200,
                se = TRUE)
  pop <- pex_population(1000, 10)
  en <- pex_enbs(e, setup_cost = 5000, cost_per_person = 12.5, population = pop)
  html <- pex_report(m, psa = psa, population = pop, evsi = e, enbs = en)
  expect_match(html, paste0("<th class=\"num\">Population EVSI</th><th class=\"num\">Standard ",
                            "error</th><th class=\"num\">Share of the EVPPI</th>"), fixed = TRUE)
  expect_match(html, paste0(">", .pex_fmt(e$se[2] * pop, 0), "</td>"), fixed = TRUE)
  expect_match(html, paste("Where given, the standard errors and the band around the line, 1.96",
                           "standard errors either side of each estimate, show how precisely the",
                           "samples determine the estimates, not how far an estimate may be from",
                           "the true value."), fixed = TRUE)
  expect_match(html, "<th class=\"num\">ENBS</th><th class=\"num\">Standard error</th>",
               fixed = TRUE)
  expect_match(html, paste("The standard errors are those of the population EVSI, as the costs",
                           "are known; the band around the ENBS spans 1.96 of them either side."),
               fixed = TRUE)
  plain <- pex_evsi(psa, "u_successP", "normal_known", n = c(10, 100), sd = 0.2, wtp = 2200)
  html <- pex_report(m, psa = psa, population = pop, evsi = plain,
                     enbs = pex_enbs(plain, 5000, 12.5, population = pop))
  expect_false(grepl("Where given", html, fixed = TRUE))
  expect_false(grepl("The standard errors are those of the population EVSI", html, fixed = TRUE))
  expect_false(grepl(">Standard error</th>", html, fixed = TRUE))
})

test_that("the report gives the costs' intervals and the probability a study is worth its cost", {
  skip_if_not_installed("jsonlite")
  m <- pex_example("thr")
  psa <- pex_run_psa(m, n_sim = 200, seed = 1)
  e <- pex_evsi(psa, "u_successP", "normal_known", n = c(10, 100), sd = 0.2, wtp = 2200)
  pop <- pex_population(1000, 10)
  en <- pex_enbs(e, setup_cost = 5000, cost_per_person = 12.5, population = pop,
                 setup_cost_range = c(4000, 7000), cost_per_person_range = c(10, 20))
  html <- pex_report(m, psa = psa, population = pop, evsi = e, enbs = en)
  expect_match(html, paste("It costs GBP 5,000 (95% interval GBP 4,000 to GBP 7,000) to set up",
                           "and GBP 12.50 (95% interval GBP 10 to GBP 20) per person.</p>"),
               fixed = TRUE)
  expect_match(html, paste("Where a cost is uncertain, its 95% interval gives it a standard",
                           "deviation of the interval's width over 3.92, as for a normal",
                           "distribution. The standard deviation of the ENBS of a size is the",
                           "square root of the sum of the squares of those of the setup cost, of",
                           "the cost of its people and, where given, of the population EVSI (its",
                           "standard error); the probability that the size is worth its cost is",
                           "that of an ENBS above 0 under a normal distribution with that",
                           "standard deviation, as voi's enbs() works it out. The bands around",
                           "the cost and the ENBS span 1.96 standard deviations either side."),
               fixed = TRUE)
  expect_match(html, paste0("<th class=\"num\">ENBS</th><th class=\"num\">Standard deviation of ",
                            "the ENBS</th><th class=\"num\">Probability worth its cost</th>"),
               fixed = TRUE)
  best <- which.max(en$enbs)
  expect_match(html, paste0("The probability that a study of ", en$n[best], " people is worth ",
                            "its cost is ", .pex_xml(.pex_pct(en$p_worth[best])), ".</p>"),
               fixed = TRUE)
  expect_false(grepl("as the costs are known", html, fixed = TRUE))
  ev <- structure(data.frame(n = c(10, 100), evsi = c(0.2, 5), se = c(0.1, 0.5)), wtp = 2200,
                  evpi = pex_evpi(psa, 2200)$evpi, evppi = 6, population = 1, design = "binary",
                  parameters = "omrPTHR", seed = 1)
  ranged <- pex_enbs(ev, 1000, 0, population = pop, setup_cost_range = c(500, 3000))
  html <- pex_report(m, psa = psa, population = pop, enbs = ranged)
  expect_match(html, "<td class=\"num\">&gt;99%</td></tr>", fixed = TRUE)
  expect_match(html, "The probability that a study of 100 people is worth its cost is &gt;99%.",
               fixed = TRUE)
  expect_false(grepl("as the costs are known", html, fixed = TRUE))
  both <- pex_report(m, psa = psa, population = pop,
                     enbs = list(pex_enbs(ev, 1000, 0, population = pop), ranged))
  expect_match(both, paste("Where the costs are known, the standard errors are those of the",
                           "population EVSI and of the ENBS, and the band around the ENBS spans",
                           "1.96 of them either side. Where a cost is uncertain"), fixed = TRUE)
  expect_false(grepl("as the costs are known", both, fixed = TRUE))
})

test_that(".pex_pct shows a probability near 1 or 0 as uncertain unless it is certain", {
  expect_equal(.pex_pct(c(0, 0.004, 0.01, 0.5, 0.837, 0.99, 0.994, 1, NA)),
               c("<1%", "<1%", "1%", "50%", "84%", "99%", ">99%", ">99%", "-"))
  expect_equal(.pex_pct(c(0, 1, 1, 0.5), certain = c(TRUE, TRUE, FALSE, TRUE)),
               c("0%", "100%", ">99%", "50%"))
})

test_that("the report shows the survival curves and their medians", {
  skip_if_not_installed("jsonlite")
  m <- pex_test_psm()
  html <- pex_report(m)
  expect_match(html, ">Survival</h3>", fixed = TRUE)
  s <- pex_survival_summary(pex_run(m))
  expect_match(html, paste0(">", .pex_fmt(s$mean[4], 2), "</td>"), fixed = TRUE)
  expect_match(html, "Alive (overall survival)", fixed = TRUE)
  expect_match(html, ">Not reached</td>", fixed = TRUE)
})

test_that("a simulation's report shows its survival, results by time horizon and budget impact", {
  skip_if_not_installed("jsonlite")
  m <- pex_add_observed(pex_test_des(), data.frame(
    strategy = "A", curve = "Alive (overall survival)", time = 2, survival = 0.9))
  m <- pex_add_budget(m, data.frame(year = 1:2, strategy = "B", current = 0, new = 10))
  html <- pex_report(m)
  for (x in c(">Survival</h3>", .pex_xml(.pex_survival_note_des), "<caption>Observed survival",
              .pex_xml(.pex_observed_note_des), "The model compared with observed survival",
              ">Results by time horizon</h3>",
              paste("The results the model gives when it stops after each year, with the",
                    "same discounting."),
              "<caption>People starting each strategy each year", "<h3>Budget impact</h3>",
              .pex_xml(.pex_budget_des_note), "<caption>Budget impact by cost category")) {
    expect_match(html, x, fixed = TRUE)
  }
  expect_false(grepl("At the end of the time horizon", html, fixed = TRUE))
  expect_false(grepl("after each cycle", html, fixed = TRUE))
})

test_that("the report summarises each variable of the patient data", {
  skip_if_not_installed("jsonlite")
  m <- pex_example("ipd_sim")
  m$settings$patients <- 20L
  html <- pex_report(m)
  expect_match(html, "<caption>Patient data", fixed = TRUE)
  age <- m$patient_data$value[m$patient_data$variable == "AGE"]
  expect_match(html, paste0("<tr><td>AGE</td><td class=\"num\">500</td><td class=\"num\">",
                            .pex_fmt(mean(age), 2), "</td>"), fixed = TRUE)
  expect_false(grepl("Patient data", pex_report(pex_test_des()), fixed = TRUE))
})

test_that("the report says how the simulated patients were drawn from the patient data", {
  skip_if_not_installed("jsonlite")
  m <- pex_example("ipd_sim")
  m$settings$patients <- 20L
  expect_false(grepl("drawn from the", pex_report(m), fixed = TRUE))
  m$settings$patient_rows <- "with_replacement"
  expect_match(pex_report(m), paste0("The simulated patients are drawn from the 500 patients ",
                                     "of the patient data with replacement, with equal weights"),
               fixed = TRUE)
})

test_that("the report lists the resources the patients share and whether they are constrained", {
  skip_if_not_installed("jsonlite")
  m <- pex_example("beds_sim")
  m$settings$patients <- 20L
  html <- pex_report(m)
  expect_match(html, "<h2>Resources</h2>", fixed = TRUE)
  expect_match(html, paste0("<tr><td class=\"code\">beds</td><td>Units</td>",
                            "<td class=\"code\">650</td>"), fixed = TRUE)
  expect_match(html, "<td>Shared by the patients of each strategy (constrained)</td>",
               fixed = TRUE)
  expect_match(html, "<td>Release a unit of</td><td class=\"code\">beds</td>", fixed = TRUE)
  expect_match(html, "the constrained simulation engine", fixed = TRUE)
  # Resources in a model that is not constrained are refused (D392).
  m$settings$constrained <- FALSE
  expect_error(pex_report(m), "the model is not constrained")
  expect_false(grepl("Resources", pex_report(pex_example("ssd_sim")), fixed = TRUE))
})

test_that("the report says a simulation without resources is constrained", {
  skip_if_not_installed("jsonlite")
  m <- pex_example("ssd_sim")
  m$settings$patients <- 20L
  m$settings$constrained <- TRUE
  expect_match(pex_report(m), paste("<td>None; the events of all the patients of a strategy",
                                    "are processed in time order (constrained)</td>"),
               fixed = TRUE)
})

test_that("a simulation's report draws its event diagram, for each strategy when they differ", {
  skip_if_not_installed("jsonlite")
  m <- pex_example("ssd_sim")
  m$settings$patients <- 20L
  html <- pex_report(m)
  expect_identical(lengths(regmatches(html, gregexpr("<h3>Event diagram", html))), 1L)
  expect_match(html, "<h3>Event diagram</h3>", fixed = TRUE)
  expect_match(html, "aria-label=\"Event diagram\"", fixed = TRUE)
  html <- pex_report(pex_test_des())
  expect_match(html, "<h3>Event diagram: A</h3>", fixed = TRUE)
  expect_match(html, "<h3>Event diagram: B</h3>", fixed = TRUE)
  expect_true(regexpr("<caption>Reactions", html) < regexpr("<h3>Event diagram: A", html))
})

test_that("the report shows the repeated runs of a simulation", {
  skip_if_not_installed("jsonlite")
  m <- pex_example("ssd_sim")
  m$settings$patients <- 20L
  r <- pex_replicate(m, n = 2, patients = c(10, 20))
  html <- pex_report(m, replicate = r)
  expect_match(html, "<h2>Monte Carlo error</h2>", fixed = TRUE)
  expect_match(html, "<th class=\"num\">CV (%)</th>", fixed = TRUE)
  expect_match(html, "alt=\"ICER of int", fixed = TRUE)
  expect_false(grepl("Monte Carlo error</h2>", pex_report(m), fixed = TRUE))
  other <- m
  other$settings$wtp <- 1000
  expect_error(pex_report(other, replicate = r), "another version", fixed = TRUE)
  expect_error(pex_report(m, replicate = pex_run(m)), "pex_replicate()", fixed = TRUE)
})

test_that("the report shows the calibration targets, the comparison with them and a calibration", {
  skip_if_not_installed("jsonlite")
  m <- pex_example("thr")
  html <- pex_report(m)
  expect_match(html, "<caption>Calibration targets (they change no result)", fixed = TRUE)
  expect_match(html, "<caption>Parameters to calibrate (they change no result)", fixed = TRUE)
  expect_match(html, "<caption>The model compared with the calibration targets", fixed = TRUE)
  expect_match(html, "Sum of squared differences:", fixed = TRUE)
  expect_false(grepl("<h2>Calibration</h2>", html, fixed = TRUE))
  expect_false(grepl("calibration targets", pex_report(pex_example("hiv")), fixed = TRUE))
  cal <- pex_calibrate(m)
  before <- pex_report(m, calibration = cal)
  expect_match(before, "<h2>Calibration</h2>", fixed = TRUE)
  expect_match(before, "The base case does not use the calibrated values", fixed = TRUE)
  expect_match(before, "alt=\"Calibration targets", fixed = TRUE)
  after <- pex_report(cal$model, calibration = cal)
  expect_match(after, "The base case uses the calibrated values.", fixed = TRUE)
  other <- m
  other$parameters$value[other$parameters$name == "c_revisionTHR"] <- 6000
  expect_error(pex_report(other, calibration = cal), "'calibration' was run on another version",
               fixed = TRUE)
  expect_error(pex_report(m, calibration = pex_run(m)), "pex_calibrate()", fixed = TRUE)
})

test_that(".pex_paths_table lays out a strategy's paths, the first strategy's by default", {
  skip_if_not_installed("jsonlite")
  m <- pex_example("migraine_tree")
  res <- pex_run(m)
  p <- .pex_paths_table(res, "Caffeine-Ergotamine")
  expect_equal(names(p), c("Path", "Probability", "Cost", "QALYs", "Life years"))
  q <- res$paths[res$paths$strategy == "Caffeine-Ergotamine", ]
  expect_equal(p$Path, q$path)
  expect_equal(p$Probability, .pex_fmt(q$probability, 4))
  expect_equal(p$Cost, .pex_fmt(q$cost, 2))
  expect_equal(p$QALYs, .pex_fmt_small(q$qaly, 4))
  expect_equal(p$`Life years`, .pex_fmt_small(q$ly, 4))
  first <- .pex_paths_table(res, "Sumatriptan")
  expect_identical(.pex_paths_table(res, NULL), first)
  expect_identical(.pex_paths_table(res, "Unknown"), first)
  expect_match(pex_report(m), paste0("<p>", .pex_paths_note, "</p>"), fixed = TRUE)
})

test_that("the report gives a tree's small QALYs enough decimals", {
  skip_if_not_installed("jsonlite")
  m <- pex_example("migraine_tree")
  psa <- pex_run_psa(m, n_sim = 100, seed = 1)
  html <- pex_report(m, psa = psa)
  for (x in c("<td class=\"num\">0.00114</td>", "<td class=\"num\">0.00055</td>",
              "<td class=\"num\">0.00059</td>", "gives 0.00059 more QALYs")) {
    expect_match(html, x, fixed = TRUE)
  }
  r <- summary(psa)$results
  expect_match(html, paste0(.pex_fmt(r$qaly_mean[1], 5), " (", .pex_fmt(r$qaly_lower[1], 5),
                            " to ", .pex_fmt(r$qaly_upper[1], 5), ")"), fixed = TRUE)
})

test_that("pex_report() draws the EVPPI across thresholds of its PSA (D246)", {
  m <- pex_example("hiv")
  psa <- pex_run_psa(m, n_sim = 300, seed = 1)
  curve <- pex_evppi_curve(psa, wtp = c(0, 5000, 10000), parameters = c("rr_comb", "c_med_A"))
  html <- pex_report(m, psa = psa, evppi_curve = curve)
  expect_match(html, "Value of information by parameter across thresholds", fixed = TRUE)
  expect_match(html, "or group per person at 3 thresholds from", fixed = TRUE)
  best <- which.max(curve$evppi)
  expect_match(html, paste0("The largest is that of ", curve$parameter[best]), fixed = TRUE)
  html <- pex_report(m, psa = psa, evppi_curve = curve, population = 1000)
  expect_match(html, "or group for a population of 1,000 people at 3", fixed = TRUE)
  expect_error(pex_report(m, psa = pex_run_psa(m, n_sim = 300, seed = 2), evppi_curve = curve),
               "another PSA")
  expect_error(pex_report(m, evppi_curve = curve), "needs the PSA")
  expect_error(pex_report(m, psa = psa, evppi_curve = data.frame(wtp = 0)), "pex_evppi_curve")
})

test_that("the report escapes every name and hides confidential DSA values (D417)", {
  m <- pex_example("hiv")
  bad <- "prod<img src=x>"
  m$cost_categories <- rbind(m$cost_categories, data.frame(name = bad, description = "",
                                                           unit = "cycle",
                                                           perspective = "societal"))
  m$state_values <- rbind(m$state_values, data.frame(strategy = c("Monotherapy", "Combination"),
                                                     state = "AIDS", value = bad,
                                                     expression = "10"))
  i <- m$parameters$name == "c_lami"
  m$parameters$confidential[i] <- TRUE
  m$parameters$dsa_low[i] <- 1800.777
  m$parameters$dsa_high[i] <- 2300.999
  f <- tempfile(fileext = ".html")
  on.exit(unlink(f))
  suppressWarnings(pex_report(m, dsa = pex_run_dsa(m), file = f))
  h <- paste(readLines(f, warn = FALSE), collapse = "\n")
  expect_false(grepl("<img src=x>", h, fixed = TRUE))
  expect_true(grepl("&lt;img src=x&gt;", h, fixed = TRUE))
  expect_false(grepl("1,800.777|1800.777|2,300.999|2300.999", h))
  expect_identical(.pex_docx_text("a\uFFFEb\uFFFFc\u0001d"), "abcd")
  expect_identical(.pex_docx_text("plain\u0001 & text"), "plain &amp; text")
})
