summary_sim <- function(costs, qalys, lys, arms = c("A", "B", "C"), name = "base") {
  list(sensitivity_name = name, arm_list = arms,
       total_lys = setNames(lys, arms), total_qalys = setNames(qalys, arms),
       total_costs = setNames(costs, arms),
       total_lys_undisc = setNames(lys * 1.1, arms),
       total_qalys_undisc = setNames(qalys * 1.1, arms),
       total_costs_undisc = setNames(costs * 1.2, arms),
       c_drug = setNames(costs / 2, arms), label = arms,
       merged_df = list(simulation = 1L, sensitivity = 1L))
}

summary_two <- function(cost_b, qaly_b, cost_a = 1000) {
  summary_sim(c(cost_a, cost_b), c(5, qaly_b), c(8, 8), arms = c("A", "B"))
}

summary_psa <- function() {
  list(list(summary_two(3000, 5.5), summary_two(2500, 5.01), summary_two(2800, 4.98),
            summary_two(50000, 5.3, cost_a = 40000)))
}

test_that("summary_results_det gives each arm's results and the reference's increments over it", {
  s <- summary_sim(c(1000, 3000, 6000), c(5, 5.5, 5.6), c(8, 8.4, 8.5))
  d <- summary_results_det(s)
  expect_identical(names(d), c("A", "B", "C"))
  expect_identical(rownames(d),
                   c("costs", "dcosts", "lys", "dlys", "qalys", "dqalys", "ICER", "ICUR", "INMB",
                     paste0(c("costs", "dcosts", "lys", "dlys", "qalys", "dqalys", "ICER", "ICUR",
                              "INMB"), "_undisc"),
                     "c_drug", "dc_drug"))
  expect_equal(unlist(d["costs", ]), c(A = 1000, B = 3000, C = 6000))
  expect_equal(unlist(d["dcosts", ]), c(A = 0, B = -2000, C = -5000))
  expect_equal(unlist(d["dqalys", ]), c(A = 0, B = -0.5, C = -0.6))
  expect_equal(unlist(d["ICER", ]), c(A = NA, B = 5000, C = 10000))
  expect_equal(unlist(d["ICUR", ]), c(A = NA, B = 4000, C = 8333.33))
  expect_equal(unlist(d["INMB", ]), c(A = NA, B = -23000, C = -25000))
  expect_equal(unlist(d["ICUR_undisc", ]), c(A = NA, B = 4363.64, C = 9090.91))
  expect_equal(unlist(d["dc_drug", ]), c(A = 0, B = -1000, C = -2500))
  d_b <- summary_results_det(s, arm = "B", wtp = 20000)
  expect_equal(unlist(d_b["dcosts", ]), c(A = 2000, B = 0, C = -3000))
  expect_equal(unlist(d_b["ICUR", ]), c(A = 4000, B = NA, C = 30000))
  expect_equal(unlist(d_b["INMB", ]), c(A = 8000, B = NA, C = 1000))
})

test_that("summary_results_det picks the analysis and simulation of a list of results", {
  sim <- \(k) summary_sim(c(1000, 3000, 6000) + k, c(5, 5.5, 5.6), c(8, 8.4, 8.5))
  res <- list(list(sim(1), sim(2)), list(sim(3), sim(4)))
  expect_identical(summary_results_det(res), summary_results_det(sim(1)))
  expect_identical(summary_results_det(res, sens = 2, sim = 2), summary_results_det(sim(4)))
  expect_identical(summary_results_det(res[[2]], sim = 1), summary_results_det(sim(3)))
  expect_error(summary_results_det(list(1, 2)), "cannot detect results structure")
})

test_that("summary_results_sim gives the mean and 95% interval of each result over simulations", {
  sims <- list(summary_sim(c(1000, 3000, 6000), c(5, 5.5, 5.6), c(8, 8.4, 8.5)),
               summary_sim(c(1200, 3500, 5800), c(5.1, 5.4, 5.8), c(8.1, 8.3, 8.6)))
  s <- summary_results_sim(sims)
  expect_identical(names(s), c("A", "B", "C"))
  expect_identical(s["costs", "B"], "3,250 (3,000; 3,500)")
  expect_identical(s["dcosts", "B"], "-2,150 (-2,300; -2,000)")
  expect_identical(s["qalys", "C"], "5.7 (5.6; 5.8)")
  expect_identical(s["dqalys", "C"], "-0.65 (-0.7; -0.6)")
  expect_identical(s["INMB", "B"], "-17,850 (-23,000; -12,700)")
  expect_identical(s["costs_undisc", "A"], "1,320 (1,200; 1,440)")
  expect_identical(s["dc_drug", "C"], "-2,400 (-2,500; -2,300)")
  expect_identical(summary_results_sim(list(sims, sims[1]), sens = 2),
                   summary_results_sim(sims[1]))
  expect_error(summary_results_sim(sims[[1]]), "received a single simulation result")
})

test_that("summary_results_sens gives each analysis's results in long format", {
  base <- list(summary_sim(c(1000, 3000, 6000), c(5, 5.5, 5.6), c(8, 8.4, 8.5)),
               summary_sim(c(1200, 3500, 5800), c(5.1, 5.4, 5.8), c(8.1, 8.3, 8.6)))
  high <- list(summary_sim(c(900, 2000, 7000), c(5, 5.6, 5.7), c(8, 8.5, 8.6), name = "high"),
               summary_sim(c(1100, 2500, 6500), c(5.2, 5.7, 5.9), c(8.2, 8.6, 8.8), name = "high"))
  s <- as.data.frame(summary_results_sens(list(base, high)))
  expect_identical(names(s), c("arm", "analysis", "analysis_name", "variable", "value"))
  expect_identical(nrow(s), 2L * 3L * 20L)
  cell <- \(a, arm, v) s$value[s$analysis == a & s$arm == arm & s$variable == v]
  expect_identical(cell(2, "B", "costs"), "2,250 (2,000; 2,500)")
  expect_identical(unique(s$analysis_name[s$analysis == 2]), "high")
  for (v in c("costs", "dqalys", "INMB")) {
    expect_identical(cell(1, "B", v), summary_results_sim(base)[v, "B"])
    expect_identical(cell(2, "C", v), summary_results_sim(high)[v, "C"])
  }
  expect_error(summary_results_sens(base), "received a simulation list")
  expect_error(summary_results_sens(base[[1]]), "received a single simulation result")
})

test_that("extract_psa_result gives one row per simulation, with a column per arm", {
  e <- extract_psa_result(summary_psa()[[1]], "total_costs")
  expect_identical(names(e), c("A", "B", "simulation", "element"))
  expect_equal(e$A, c(1000, 1000, 1000, 40000))
  expect_equal(e$B, c(3000, 2500, 2800, 50000))
  expect_identical(e$simulation, 1:4)
  expect_identical(unique(e$element), "total_costs")
})

test_that("ceac_des gives the share of samples in which each arm has the largest net benefit", {
  ceac <- as.data.frame(ceac_des(c(10000, 100000), summary_psa()))
  expect_equal(ceac, data.frame(wtp = c(10000, 10000, 100000, 100000),
                                comparator = c("A", "B", "A", "B"),
                                prob_best = c(0.75, 0.25, 0.5, 0.5)))
  res <- list(list(summary_sim(c(1000, 3000, 6000), c(5, 5.5, 5.6), c(8, 8.4, 8.5))),
              list(summary_sim(c(900, 2000, 7000), c(5, 5.6, 5.7), c(8, 8.5, 8.6)),
                   summary_sim(c(1100, 2500, 6500), c(5.2, 5.7, 5.9), c(8.2, 8.6, 8.8))))
  ceac <- as.data.frame(ceac_des(c(10000, 30000), res, sensitivity_used = 2))
  expect_equal(ceac$prob_best, c(0, 1, 0, 0, 0.5, 0.5))
  ceac <- as.data.frame(ceac_des(c(10000, 80000), res, c("A", "B"), sensitivity_used = 2))
  expect_equal(ceac$prob_best, c(0, 1, 0, 1))
})

test_that("evpi_des gives the expected value of perfect information at each threshold", {
  evpi <- unique(as.data.frame(evpi_des(c(0, 10000, 100000), summary_psa())))
  expect_equal(evpi$wtp, c(0, 10000, 100000))
  expect_equal(evpi$evpi, c(0, 750, 1075))
})

test_that("print.warden_results describes the analyses, simulations and arms", {
  res <- structure(c(summary_psa(), summary_psa()), class = c("warden_results", "list"))
  out <- capture.output(shown <- print(res))
  expect_identical(shown, res)
  expect_true(all(c("  Analyses (sensitivities): 2 ", "  Simulations per analysis: 4 ",
                    "  Arms: A, B ") %in% out))
})

test_that("ceac_des counts the arm with the largest net benefit, above 0 or not", {
  ceac <- as.data.frame(ceac_des(c(0, 5000), summary_psa()))
  expect_equal(ceac$prob_best, c(1, 0, 0.75, 0.25))
})

test_that("the PSA summaries give the ratio of the mean increments as the ICER and ICUR", {
  sims <- list(summary_sim(c(1000, 3000, 6000), c(5, 5.5, 5.6), c(8, 8.4, 8.5)),
               summary_sim(c(1200, 3500, 5800), c(5.1, 5.4, 5.8), c(8.1, 8.3, 8.6)))
  s <- summary_results_sim(sims)
  expect_identical(c(s["ICER", "B"], s["ICUR", "B"], s["ICUR", "C"]),
                   c("7,167", "5,375", "7,385"))
  sens <- as.data.frame(summary_results_sens(list(sims)))
  expect_identical(sens$value[sens$arm == "B" & sens$variable == "ICUR"], "5,375")
})

test_that("ceac_des() and evpi_des() say that they need dplyr", {
  expect_error(.need_dplyr("ceac_des", has = FALSE),
               "ceac_des\\(\\) needs the package dplyr: install.packages\\(\"dplyr\"\\)")
  expect_silent(.need_dplyr("evpi_des", has = TRUE))
})

test_that("the summaries name an arm that is not in the results", {
  sims <- list(summary_sim(c(1000, 3000, 6000), c(5, 5.5, 5.6), c(8, 8.4, 8.5)))
  expect_error(summary_results_det(sims[[1]], arm = "Z"), "\\bZ\\b")
  expect_error(summary_results_sim(sims, arm = "Z"), "\\bZ\\b")
  expect_error(summary_results_sens(list(sims), arm = "Z"), "\\bZ\\b")
})

test_that("the summaries keep the simulations that ran when one failed", {
  sims <- summary_psa()[[1]]
  gap <- list(sims[[1]], NULL, sims[[3]])
  expect_identical(extract_psa_result(gap, "total_costs")$simulation, c(1L, 3L))
  first <- list(NULL, sims[[2]], sims[[3]])
  expect_identical(summary_results_sim(first), summary_results_sim(sims[2:3]))
  expect_identical(summary_results_sens(list(first)), summary_results_sens(list(sims[2:3])))
  expect_equal(as.data.frame(ceac_des(c(10000, 100000), list(first)))$prob_best,
               as.data.frame(ceac_des(c(10000, 100000), list(sims[2:3])))$prob_best)
})

test_that("ceac_des and evpi_des take a single threshold, and evpi_des gives one row for each", {
  expect_equal(as.data.frame(ceac_des(10000, summary_psa()))$prob_best, c(0.75, 0.25))
  expect_equal(as.data.frame(evpi_des(10000, summary_psa()))$evpi, 750)
  expect_identical(nrow(evpi_des(c(0, 10000, 100000), summary_psa())), 3L)
})

test_that("summary_results_sens summarizes each analysis over its own simulations", {
  sims <- summary_psa()[[1]]
  values <- function(out, k) {
    s <- as.data.frame(summary_results_sens(out))
    s$value[s$analysis == k]
  }
  expect_identical(values(list(sims[1:2], sims), 2), values(list(sims), 1))
  expect_identical(values(list(sims, sims[1:2]), 2), values(list(sims[1:2]), 1))
})

test_that("the PSA summaries show NA as the reference arm's ICER, ICUR and INMB", {
  sims <- list(summary_sim(c(1000, 3000, 6000), c(5, 5.5, 5.6), c(8, 8.4, 8.5)),
               summary_sim(c(1200, 3500, 5800), c(5.1, 5.4, 5.8), c(8.1, 8.3, 8.6)))
  rows <- paste0(c("ICER", "ICUR", "INMB"), rep(c("", "_undisc"), each = 3))
  expect_identical(summary_results_sim(sims)[rows, "A"], rep(NA_character_, 6))
  sens <- as.data.frame(summary_results_sens(list(sims)))
  expect_identical(sens$value[sens$arm == "A" & sens$variable %in% rows], rep(NA_character_, 6))
})

test_that("ceac_des gives NA where a net benefit is missing and keeps the thresholds as given", {
  psa <- summary_psa()
  psa[[1]][[2]]$total_costs["B"] <- NA
  expect_identical(as.data.frame(ceac_des(c(10000, 100000), psa))$prob_best, rep(NA_real_, 4))
  ceac <- as.data.frame(ceac_des(c(1234.5678, 5000), summary_psa()))
  expect_identical(unique(ceac$wtp), c(1234.5678, 5000))
})

test_that("ceac_des and evpi_des name interventions that are not in the results", {
  expect_error(ceac_des(c(10000, 20000), summary_psa(), c("A", "Z")),
               "ceac_des(): interventions must be arms of the results (A, B), not Z.",
               fixed = TRUE)
  expect_error(evpi_des(c(10000, 20000), summary_psa(), "Z"),
               "evpi_des(): interventions must be arms of the results (A, B), not Z.",
               fixed = TRUE)
})

test_that("summary_results_det names a simulation that did not run; summaries take one arm", {
  sims <- summary_psa()[[1]]
  expect_error(summary_results_det(list(list(NULL, sims[[2]]))),
               "summary_results_det(): simulation 1 of analysis 1 did not run.", fixed = TRUE)
  expect_error(summary_results_det(list(sims[[1]], NULL), sim = 2),
               "summary_results_det(): simulation 2 did not run.", fixed = TRUE)
  expect_error(summary_results_sim(sims, arm = c("A", "B")),
               paste0("summary_results_sim(): arm must be one of the arms in the results (A, B), ",
                      "not c(\"A\", \"B\")."), fixed = TRUE)
})

test_that("print.warden_results names the arms of the first simulation that ran", {
  res <- structure(list(list(NULL, summary_psa()[[1]][[2]])), class = c("warden_results", "list"))
  expect_true("  Arms: A, B " %in% capture.output(print(res)))
})

test_that("summary_results_sim, ceac_des and evpi_des say that no simulation of an analysis ran", {
  res <- list(summary_psa()[[1]], list(NULL, NULL))
  expect_error(summary_results_sim(res, sens = 2),
               "summary_results_sim(): no simulation of analysis 2 ran.", fixed = TRUE)
  expect_error(ceac_des(10000, res, sensitivity_used = 2),
               "ceac_des(): no simulation of analysis 2 ran.", fixed = TRUE)
  expect_error(evpi_des(10000, res, sensitivity_used = 2),
               "evpi_des(): no simulation of analysis 2 ran.", fixed = TRUE)
})
