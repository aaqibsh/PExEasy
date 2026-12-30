cells_of <- function(sh) do.call(rbind, lapply(sh$parts, as.data.frame))

test_that("scenarios reach Live scenarios, each change following scen_run (D384, stage 9d)", {
  m <- pex_example("hiv")
  sc <- pex_run_scenarios(m)
  x <- .pex_xlsx_live(m, "About", .pex_xlsx_settings(m), scenarios = sc)
  expect_true(all(c("scen_run", "pex_n_cycles") %in% x$names$name))
  sh <- x$sheets[["Live scenarios"]]
  expect_length(sh$tables, 4L)
  d <- cells_of(sh)
  expect_true(all(unique(sc$runs$scenario) %in% d$txt))
  expect_equal(d$num[d$col == 4L & is.na(d$formula) & !is.na(d$num)],
               sc$runs$cost[sc$runs$strategy == "Monotherapy"])
  calc <- cells_of(x$sheets[["Live cycles"]])
  expect_true(any(grepl("IF('Live scenarios'!$B$5=2,", calc$formula, fixed = TRUE)))
  par <- cells_of(x$sheets[["Live parameters"]])
  expect_true(any(grepl("'Live scenarios'!$E$", par$formula, fixed = TRUE)))
  strat <- cells_of(x$sheets[["Live Monotherapy"]])
  expect_true(any(grepl("pex_n_cycles+1", strat$formula, fixed = TRUE)))
})

test_that("a longer time horizon writes its cycles; Simpson's weights follow the run (D384, 9d)", {
  m <- pex_example("hiv")
  x <- unclass(m)
  x$settings$correction <- "simpson"
  x$scenarios <- data.frame(scenario = "Long", input = "time_horizon", value = "31")
  m <- .pex_as_model(x)
  sc <- pex_run_scenarios(m)
  prep <- .pex_xl_prepare(m, .pex_xl_scen_plan(m, sc))
  expect_equal(c(prep$N, prep$N_base), c(31L, m$settings$n_cycles))
  out <- .pex_xlsx_live(m, "About", .pex_xlsx_settings(m), scenarios = sc)
  cyc <- cells_of(out$sheets[["Live cycles"]])
  expect_true(any(grepl("CHOOSE(A", cyc$formula, fixed = TRUE) &
                    grepl("pex_n_cycles", cyc$formula, fixed = TRUE)))
  expect_equal(max(cyc$num[cyc$col == 1L], na.rm = TRUE), 31)
  scen <- cells_of(out$sheets[["Live scenarios"]])
  expect_true(any(grepl("ROUND(E8/cycle_length,0)", scen$formula, fixed = TRUE)))
})

test_that("subgroups reach Live subgroups with their shares and the population (D384, 9d)", {
  m <- pex_example("lines_psm")
  sg <- pex_run_subgroups(m)
  x <- .pex_xlsx_live(m, "About", .pex_xlsx_settings(m), subgroups = sg)
  expect_true("sub_run" %in% x$names$name)
  d <- cells_of(x$sheets[["Live subgroups"]])
  expect_true(any(grepl("^IF\\(COUNT\\(", d$formula)))
  expect_true(any(grepl("^SUMPRODUCT\\(", d$formula)))
  expect_true(.pex_population_label %in% d$txt)
})

test_that("a simulation's scenarios are run by its macro, with no data table (D384, 9d)", {
  m <- pex_example("ssd_sim")
  m$settings$patients <- 3L
  sc <- pex_run_scenarios(m)
  x <- .pex_xlsx_live(m, "About", .pex_xlsx_settings(m), scenarios = sc)
  expect_length(x$sheets[["Live scenarios"]]$tables, 0L)
  code <- x$vba$PExEasySim
  expect_true(all(c("Public Sub PEX_RunScenarios()", "Public Sub PEX_RunSubgroups()",
                    "    nRuns = 0", paste0("    nRuns = ", length(unique(sc$runs$scenario)) - 1L))
                  %in% code))
})

test_that("a scenario of the correction or the discount timing follows scen_run (D384, 9e)", {
  m <- pex_example("cancer_psm")
  x <- unclass(m)
  x$scenarios <- rbind(x$scenarios, data.frame(scenario = c("Simpson", "Mid-cycle"),
                                               input = c("correction", "discount_timing"),
                                               value = c("simpson", "middle")))
  m <- .pex_as_model(x)
  sc <- pex_run_scenarios(m)
  out <- .pex_xlsx_live(m, "About", .pex_xlsx_settings(m), scenarios = sc)
  cyc <- cells_of(out$sheets[["Live cycles"]])
  expect_true("Weight at the start" %in% cyc$txt)
  expect_true(any(startsWith(cyc$formula, "IF('Live scenarios'!$B$5=5,"), na.rm = TRUE))
  strat <- cells_of(out$sheets[["Live Standard care"]])
  expect_true(any(startsWith(strat$formula, "IF('Live scenarios'!$B$5=4,"), na.rm = TRUE))
})
