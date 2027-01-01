test_that("outcomes counted in their own units follow the trace and the tree (D255)", {
  m <- pex_model(
    states = data.frame(name = c("Healthy", "Sick", "Dead"), dead = c(FALSE, FALSE, TRUE)),
    strategies = c("A", "B"),
    settings = pex_settings(cycle_length = 0.5, n_cycles = 10, correction = "end"),
    natural_outcomes = data.frame(name = c("strokes", "visits"), unit = c("cycle", "year"),
                                  discount = c(FALSE, TRUE)),
    parameters = data.frame(name = c("p_s", "rr"), value = c(0.1, 0.5)),
    transitions = data.frame(strategy = rep(c("A", "B"), each = 5),
                             from = rep(c("Healthy", "Healthy", "Sick", "Sick", "Dead"), 2),
                             to = rep(c("Healthy", "Sick", "Sick", "Dead", "Dead"), 2),
                             expression = c("C", "p_s", "C", "0.2", "1",
                                            "C", "p_s * rr", "C", "0.2", "1")),
    state_values = data.frame(strategy = "", state = c("Healthy", "Sick", "Healthy"),
                              value = c("utility", "utility", "visits"),
                              expression = c("1", "0.5", "2")),
    entry_values = data.frame(strategy = "", state = "Sick", value = "strokes",
                              expression = "1"))
  res <- pex_run(m)
  tr <- res$trace$A
  no <- res$natural_outcomes
  pick <- \(s, o, col = "value") no[[col]][no$strategy == s & no$outcome == o]
  expect_equal(pick("A", "strokes"), sum(diff(tr[, "Sick"]) + 0.2 * tr[-nrow(tr), "Sick"]))
  expect_equal(pick("A", "visits", "value_undisc"), sum(tr[-1L, "Healthy"]))
  expect_equal(pick("A", "visits"), sum(tr[-1L, "Healthy"] * res$cycles$A$df_effect))
  oc <- pex_outcomes(res)
  expect_identical(oc$status[oc$outcome == "strokes"], c("dominated", "reference"))
  expect_equal(oc$difference[oc$outcome == "strokes" & oc$strategy == "B"],
               pick("B", "strokes") - pick("A", "strokes"))
  expect_true("strokes" %in% .pex_grid_values(m, "entry_values"))
  expect_identical(pex_from_json(pex_to_json(m))$natural_outcomes, m$natural_outcomes)
  bad <- m
  bad$natural_outcomes$better[1L] <- "less"
  expect_match(pex_validate(bad)$message, "better must be", all = FALSE)
  same <- pex_validate(pex_model(cost_categories = "visits", natural_outcomes = "visits"))
  expect_match(same$message, "name of a cost category", all = FALSE)
  expect_error(pex_outcomes(pex_run(pex_example("hiv"))), "counts no outcomes")

  tg <- pex_example("tegaderm_tree")
  tr_res <- pex_run(tg)
  crbsi <- tr_res$natural_outcomes[tr_res$natural_outcomes$outcome == "crbsi", ]
  expect_equal(crbsi$value, 0.0148 * c(1, 0.402))
  psa <- pex_run_psa(tg, n_sim = 20, seed = 1)
  expect_identical(dim(psa$natural_outcomes), c(20L, 2L, 2L))
  expect_named(pex_outcomes(psa), c("outcome", "strategy", "better", "mean", "lower", "upper",
                                    "difference", "difference_lower", "difference_upper"))
})

test_that("pex_nnt gives the absolute risk reduction and number needed to treat (D263)", {
  r <- pex_run(pex_example("hiv"))
  tab <- pex_nnt(r, years = c(5, 10))
  dead <- \(s, y) r$trace[[s]][y + 1, "Death"]
  expect_equal(tab$arr, dead("Monotherapy", c(5, 10)) - dead("Combination", c(5, 10)))
  expect_equal(tab$nnt, 1 / abs(tab$arr))
  expect_identical(tab$effect, c("treat", "treat"))
  expect_match(pex_report(r$model), "Number needed to treat")
  tree <- pex_run(pex_example("tegaderm_tree"))
  expect_equal(pex_nnt(tree, outcome = "crbsi")$arr, 0.0148 - 0.0059496, tolerance = 1e-3)
  expect_error(pex_nnt(tree), "no cohort trace")
})

test_that("pex_implementation gives the value of perfect implementation (D266)", {
  r <- pex_run(pex_example("hiv"))
  v <- pex_implementation(r, c(Monotherapy = 0.6, Combination = 0.4), wtp = 30000,
                          population = 100)
  nmb <- 30000 * r$summary$qaly - r$summary$cost
  expect_equal(v$implementation, 100 * (max(nmb) - sum(c(0.6, 0.4) * nmb)))
  expect_true(is.na(v$evpi))
  psa <- pex_run_psa(r$model, n_sim = 50, seed = 3)
  vp <- pex_implementation(psa, c(Combination = 1), wtp = 30000)
  expect_equal(vp$evpi, pex_evpi(psa, 30000)$evpi)
  expect_error(pex_implementation(r, c(Monotherapy = 0.5)), "adding up")
})

test_that("pex_health_displaced divides the budget impact by k (D267)", {
  b <- pex_budget_impact(pex_run(pex_example("hiv")))
  d <- pex_health_displaced(b, k = 15000)
  expect_equal(d$displaced, b$years$impact / 15000)
  expect_equal(d$net_health, b$outcomes$qaly_difference - b$years$impact / 15000)
  expect_false(attr(d, "nice_test")$exceeded)
  expect_equal(attr(pex_health_displaced(b), "k"), pex_example("hiv")$settings$wtp)
})

test_that("pex_input_map maps each input to the formulas that use it (D271)", {
  m <- pex_example("hiv")
  map <- pex_input_map(m)
  direct <- map[map$input == "rr_comb" & map$via == "", ]
  expect_gt(nrow(direct), 0)
  expect_true(all(grepl("rr_comb", direct$formula)))
  via <- map[map$via != "", ]
  expect_true(all(mapply(grepl, via$via, via$formula)))
  extra <- m$parameters[1, ]
  extra$name <- "unused_one"
  m$parameters <- rbind(m$parameters, extra)
  expect_true("unused_one" %in% attr(pex_input_map(.pex_as_model(unclass(m))), "unused"))
})

test_that("pex_add_dalys counts disability weights and years after death (D279)", {
  m <- pex_example("hiv")
  m$settings$discount_effects <- 0
  m2 <- pex_add_dalys(m, c(AIDS = 0.5))
  r <- pex_run(m2)
  d <- r$natural_outcomes$value[r$natural_outcomes$outcome == "dalys"]
  ly <- r$summary$ly
  horizon <- m$settings$n_cycles * m$settings$cycle_length
  aids <- r$by_state$ly_undisc[r$by_state$state == "AIDS"]
  expect_equal(d, horizon - ly + 0.5 * aids, tolerance = 1e-8)
  expect_equal(pex_outcomes(r)$better[1L], "fewer")
  expect_error(pex_add_dalys(m, c(Death = 0.5)), "living state")
})

test_that("pex_cost_benefit gives the net benefit, ratio, return and payback (D280)", {
  r <- pex_run(pex_example("hiv"))
  cb <- pex_cost_benefit(r, investment = "drug", value_per_qaly = 20000)
  s <- r$summary
  expect_equal(cb$net_benefit, 20000 * (s$qaly[2L] - s$qaly[1L]) - (s$cost[2L] - s$cost[1L]))
  expect_equal(cb$roi, cb$net_benefit / cb$investment)
  expect_true(cb$payback_year > 0 && cb$payback_year <= 20)
  expect_lt(pex_cost_benefit(r, "drug")$roi, 0)
  expect_error(pex_cost_benefit(r, "travel"), "cost categories")
})

test_that("pex_by_year adds up shorter cycles by year (D291)", {
  m <- pex_example("hiv")
  m$settings$cycle_length <- 1 / 12
  m$settings$n_cycles <- 60
  r <- pex_run(m)
  y <- pex_by_year(r)
  expect_equal(sort(unique(y$year)), 1:5)
  expect_equal(sum(y$cost_disc[y$strategy == "Monotherapy"]),
               r$summary$cost[r$summary$strategy == "Monotherapy"])
  tr <- r$trace[["Combination"]]
  expect_equal(unlist(y[y$strategy == "Combination" & y$year == 2, colnames(tr)]),
               tr[25L, ], ignore_attr = TRUE)
})

test_that("pex_by_year gives each year's start date (item 221)", {
  m <- pex_example("hiv")
  m$settings$start_date <- "2027-03-01"
  y <- pex_by_year(pex_run(m))
  expect_equal(y$date[1:3], c("2027-03-01", "2028-03-01", "2029-03-01"))
  expect_error(pex_settings(start_date = "01/03/2027"), "year-month-day")
})

test_that("the DSA and the scenarios give the cost per outcome avoided (L34)", {
  m <- pex_example("tegaderm_tree")
  dsa <- pex_run_dsa(m)
  expect_equal(dim(dsa$outcomes), c(nrow(dsa$runs), 2L))
  res <- pex_run(m)
  o <- pex_outcomes(res)
  d_out <- o$value[o$outcome == "crbsi"] %*% c(-1, 1)
  d_cost <- res$summary$cost %*% c(-1, 1)
  tor <- pex_tornado(dsa, "Tegaderm", outcome = "cost_per_outcome", natural = "crbsi")
  expect_equal(tor$base_result[1L], c(d_cost / -d_out))
  expect_equal(pex_tornado(dsa, "Tegaderm", outcome = "inc_outcome",
                           natural = "crbsi")$base_result[1L], c(d_out))
  expect_error(pex_tornado(dsa, "Tegaderm", outcome = "inc_outcome"), "give 'natural'")
  m$scenarios <- data.frame(scenario = "dear", input = m$parameters$name[1L],
                            value = as.character(m$parameters$value[1L] * 1.5))
  sc <- pex_compare_scenarios(pex_run_scenarios(m), natural = "crbsi")
  expect_equal(sc$cost_per_outcome[1L], c(d_cost / -d_out))
  expect_true(all(c("inc_outcome", "cost_per_outcome") %in% names(sc)))
})

test_that("a simulation compares its outcomes of kind other in their own units (L34)", {
  m <- pex_example("exacerbations")
  item <- m$items[m$items$name == "c_event", ]
  item$name <- "exac"
  item$expression <- "0"
  m$items <- rbind(m$items, item)
  r <- m$reactions[m$reactions$target == "c_event", ]
  r$target <- "exac"
  r$expression <- "1"
  m$reactions <- rbind(m$reactions, r)
  oc <- m$outcomes[m$outcomes$variable == "c_event", ]
  oc$variable <- "exac"
  oc$kind <- "other"
  oc$better <- "fewer"
  m$outcomes <- rbind(m$outcomes, oc)
  res <- pex_run(m)
  o <- pex_outcomes(res)
  v <- res$outcomes$value[res$outcomes$variable == "exac"]
  expect_equal(o$value, v)
  expect_equal(o$icer[2L], (res$summary$cost[2L] - res$summary$cost[1L]) / (v[1L] - v[2L]))
  expect_match(paste(.pex_report_outcomes(res), collapse = ""), "fewer are better")
  m$outcomes$better[m$outcomes$variable == "exac"] <- "less"
  v <- pex_validate(m)
  expect_true(any(grepl("'better' must be", v$message[v$severity == "error"])))
  m$outcomes$better <- ""
  expect_error(pex_outcomes(res <- pex_run(pex_example("exacerbations"))), "set 'better'")
})
test_that("a simulation's PSA, DSA and scenarios keep its outcomes in their own units (L34)", {
  m <- pex_example("exacerbations")
  item <- m$items[m$items$name == "c_event", ]
  item$name <- "exac"
  item$expression <- "0"
  m$items <- rbind(m$items, item)
  r <- m$reactions[m$reactions$target == "c_event", ]
  r$target <- "exac"
  r$expression <- "1"
  m$reactions <- rbind(m$reactions, r)
  oc <- m$outcomes[m$outcomes$variable == "c_event", ]
  oc$variable <- "exac"
  oc$kind <- "other"
  oc$better <- "fewer"
  m$outcomes <- rbind(m$outcomes, oc)
  m$settings$patients <- 100L
  psa <- pex_run_psa(m, n_sim = 6, seed = 7)
  expect_equal(dim(psa$natural_outcomes), c(6L, 1L, 2L))
  o <- pex_outcomes(psa)
  expect_equal(o$mean, colMeans(psa$natural_outcomes[, 1L, ]), ignore_attr = TRUE)
  st <- .pex_psa_start(m, .pex_psa_begin(m), 6, 7)
  jobs <- lapply(list(4:6, 1:3), \(rows) {
    .pex_des_worker_job(list(prep = st$prep, pm = st$pm, rows = rows))
  })
  merged <- .pex_psa_end(st, list(.pex_des_merge_jobs(jobs, 6, st$prep$strategies)))
  expect_identical(merged$natural_outcomes, psa$natural_outcomes)
  base <- pex_run(m)
  v <- base$outcomes$value[base$outcomes$variable == "exac"]
  dsa <- pex_run_dsa(m)
  expect_equal(unname(dsa$base_outcomes[, "exac"]), v)
  tor <- pex_tornado(dsa, "new_treatment", outcome = "cost_per_outcome", natural = "exac")
  expect_equal(tor$base_result[1L], diff(base$summary$cost) / (v[1L] - v[2L]))
  m$scenarios <- data.frame(scenario = "Cheaper", input = "c_exac", value = "500")
  sc <- pex_compare_scenarios(pex_run_scenarios(m), natural = "exac")
  expect_equal(sc$cost_per_outcome[sc$scenario == "Base case"], tor$base_result[1L])
  expect_false(isTRUE(all.equal(sc$cost_per_outcome[1L], sc$cost_per_outcome[2L])))
})


test_that("pex_nnt() treats an outcome of which more are better the other way round (D417)", {
  m <- pex_example("tegaderm_tree")
  fewer <- pex_nnt(pex_run(m), outcome = "crbsi")
  x <- unclass(m)
  x$natural_outcomes$better <- "more"
  more <- pex_nnt(pex_run(.pex_as_model(x)), outcome = "crbsi")
  expect_identical(c(fewer$effect, more$effect), c("treat", "harm"))
  expect_equal(more$arr, -fewer$arr)
  expect_identical(names(.pex_nnt_table(more))[5], "Absolute increase")
})
