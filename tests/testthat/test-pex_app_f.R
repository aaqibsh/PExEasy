# Tests for R/pex_app_f.R

test_that("pexeasy_app builds a shiny app object", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  skip_if_not_installed("jsonlite")
  app <- pexeasy_app(pex_example("hiv"))
  expect_s3_class(app, "shiny.appobj")
})

test_that("the page gives each element its own id and the server makes each output once", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  html <- as.character(.pex_ui())
  ids <- regmatches(html, gregexpr('\\sid="[^"]+"', html))[[1L]]
  expect_identical(unique(ids[duplicated(ids)]), character(0))
  files <- list.files(test_path("..", "..", "R"), pattern = "^pex_.*[.]R$", full.names = TRUE)
  skip_if(length(files) == 0, "package sources not available")
  src <- unlist(lapply(files, readLines))
  made <- c(sub(".*output\\$([A-Za-z0-9_.]+)\\s*<-.*", "\\1",
                grep("output\\$[A-Za-z0-9_.]+\\s*<-", src, value = TRUE)),
            sub('.*\\.pex_readout_plot\\(input, output, "([^"]+)".*', "\\1",
                grep('\\.pex_readout_plot\\(input, output, "', src, value = TRUE)))
  expect_identical(unique(made[duplicated(made)]), character(0))
})

test_that("the incremental analysis card shows the efficiency frontier", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  expect_true("res_frontier" %in% unlist(.pex_ui()))
})

test_that("the PSA results show the expected loss curves", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  expect_true("psa_loss" %in% unlist(.pex_ui()))
})

test_that("server applies edits of the correlations between parameters", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  skip_if_not_installed("jsonlite")
  expect_true("grid_correlations" %in% unlist(.pex_ui()))
  shiny::testServer(.pex_server(pex_example("thr")), {
    session$flushReact()
    g <- .pex_grid_get(model(), "correlations")
    session$setInputs(grid_correlations = as.character(jsonlite::toJSON(
      list(rows = g$rows[1, ], context = g$context, nonce = 1),
      auto_unbox = TRUE, digits = NA)))
    expect_equal(model()$correlations, pex_example("thr")$correlations[1, ])
    expect_false(is.null(base_run()$results))
  })
})

test_that("the box under a strategy's select makes an edit in every strategy", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  skip_if_not_installed("jsonlite")
  ui <- as.character(.pex_ui())
  for (id in c("tr_strategy_all", "sv_strategy_all", "np_strategy_all")) {
    expect_match(ui, paste0("id=\"", id, "\""), fixed = TRUE)
  }
  shiny::testServer(.pex_server(pex_test_three_state()), {
    session$flushReact()
    edit <- function() {
      g <- .pex_grid_get(model(), "transitions", "New")
      g$rows$k3[g$rows$from == "Sick"] <- "0.3"
      session$setInputs(grid_transitions = as.character(jsonlite::toJSON(
        list(rows = g$rows, context = g$context, nonce = 1), auto_unbox = TRUE, digits = NA)))
    }
    sick_dead <- function() {
      tr <- model()$transitions
      tr$expression[tr$from == "Sick" & tr$to == "Dead"]
    }
    session$setInputs(tr_strategy = "New", tr_strategy_all = FALSE)
    edit()
    expect_equal(sick_dead(), c("p_SD", "0.3"))
    session$setInputs(undo = 1)
    session$setInputs(tr_strategy_all = TRUE)
    edit()
    expect_equal(sick_dead(), c("0.3", "0.3"))
    session$setInputs(undo = 2)
    expect_equal(sick_dead(), c("p_SD", "p_SD"))
  })
})

test_that("server applies edits of observed survival and keeps the analyses", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  skip_if_not_installed("jsonlite")
  expect_true(all(c("grid_observed", "res_observed") %in% unlist(.pex_ui())))
  shiny::testServer(.pex_server(pex_example("hiv")), {
    session$flushReact()
    session$setInputs(run_dsa = 1)
    g <- .pex_grid_get(model(), "observed")
    rows <- data.frame(strategy = "Monotherapy", curve = "Overall survival", time = c(5, 10),
                       survival = c(0.8, 0.5))
    session$setInputs(grid_observed = as.character(jsonlite::toJSON(
      list(rows = rows, context = g$context, nonce = 1), auto_unbox = TRUE, digits = NA)))
    expect_equal(model()$observed$survival, c(0.8, 0.5))
    expect_match(output$res_observed, "Monotherapy", fixed = TRUE)
    html <- paste(readLines(output$dl_report, encoding = "UTF-8"), collapse = "\n")
    expect_match(html, ">One-way sensitivity analysis</h2>", fixed = TRUE)
    expect_match(html, "<caption>Observed survival", fixed = TRUE)
    short <- paste(readLines(output$dl_report_short, encoding = "UTF-8"), collapse = "\n")
    expect_match(short, ">One-way sensitivity analysis</h2>", fixed = TRUE)
    expect_false(grepl("<caption>Observed survival", short, fixed = TRUE))
    session$setInputs(undo = 1)
    expect_equal(nrow(model()$observed), 0)
  })
})

test_that("server compares the model with its targets, calibrates and uses the values", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  skip_if_not_installed("jsonlite")
  expect_true(all(c("grid_calibration_targets", "grid_calibration_parameters", "res_targets",
                    "res_cal_plot", "cal_method", "run_cal", "cal_text", "cal_use") %in%
                    unlist(.pex_ui())))
  thr <- pex_example("thr")
  ref <- pex_calibrate(thr)
  shiny::testServer(.pex_server(thr), {
    session$flushReact()
    expect_match(output$res_targets, "RevisionTHR", fixed = TRUE)
    session$setInputs(cal_method = "auto", run_cal = 1)
    expect_equal(cal_res()$res$parameters$calibrated, ref$parameters$calibrated)
    expect_match(output$cal_text$html, "Nelder-Mead", fixed = TRUE)
    session$setInputs(cal_use = 1)
    p <- model()$parameters
    expect_equal(p$value[match(ref$parameters$name, p$name)], ref$parameters$calibrated)
    expect_true(cal_current())
    html <- paste(readLines(output$dl_report, encoding = "UTF-8"), collapse = "\n")
    expect_match(html, "<h2>Calibration</h2>", fixed = TRUE)
    expect_match(html, "The base case uses the calibrated values.", fixed = TRUE)
    session$setInputs(undo = 1)
    expect_identical(model(), thr)
    expect_true(cal_current())
    g <- .pex_grid_get(model(), "calibration_targets")
    rows <- g$rows
    rows$share[1] <- "0.003"
    session$setInputs(grid_calibration_targets = as.character(jsonlite::toJSON(
      list(rows = rows, context = g$context, nonce = 1), auto_unbox = TRUE, digits = NA)))
    expect_equal(model()$calibration_targets$share[1], 0.003)
    expect_false(cal_current())
    expect_match(output$cal_text$html, "The model has changed since this calibration was run",
                 fixed = TRUE)
    session$setInputs(cal_method = "Brent", run_cal = 2)
    expect_identical(cal_res()$res$parameters$calibrated, ref$parameters$calibrated)
  })
})

test_that("server shows the budget impact and applies edits of the budget table", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  skip_if_not_installed("jsonlite")
  expect_true(all(c("grid_budget", "res_budget", "res_budget_plot") %in% unlist(.pex_ui())))
  shiny::testServer(.pex_server(pex_test_budget()), {
    session$flushReact()
    expect_match(output$res_budget, "86,400", fixed = TRUE)
    g <- .pex_grid_get(model(), "budget")
    rows <- data.frame(year = 1, strategy = c("A", "B"), current = c(1000, 0), new = c(900, 100))
    session$setInputs(grid_budget = as.character(jsonlite::toJSON(
      list(rows = rows, context = g$context, nonce = 1), auto_unbox = TRUE, digits = NA)))
    expect_equal(nrow(model()$budget), 2)
    expect_match(output$res_budget, "20,000", fixed = TRUE)
    session$setInputs(budget_categories = "drug")
    expect_match(output$res_budget, "19,000", fixed = TRUE)
  })
})

test_that("the budget card offers the cost categories only when there are several", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  skip_if_not_installed("jsonlite")
  expect_match(as.character(.pex_ui()), "data-display-if=\"output.budget_several_categories\"",
               fixed = TRUE)
  shiny::testServer(.pex_server(pex_test_budget()), {
    session$flushReact()
    expect_true(output$budget_several_categories)
    g <- .pex_grid_get(model(), "cost_categories")
    session$setInputs(grid_cost_categories = as.character(jsonlite::toJSON(
      list(rows = g$rows[1, , drop = FALSE], context = g$context, nonce = 1),
      auto_unbox = TRUE, digits = NA)))
    expect_equal(model()$cost_categories$name, "drug")
    expect_false(output$budget_several_categories)
  })
})

test_that("the PSA tab shows the budget impact of the samples", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  skip_if_not_installed("jsonlite")
  expect_true(all(c("psa_budget", "psa_budget_plot") %in% unlist(.pex_ui())))
  expect_match(as.character(.pex_ui()), "data-display-if=\"output.psa_has_budget\"",
               fixed = TRUE)
  m <- pex_test_budget_psa()
  psa_ref <- pex_run_psa(m, n_sim = 50, seed = 3)
  shiny::testServer(.pex_server(m), {
    session$flushReact()
    expect_false(output$psa_has_budget)
    session$setInputs(psa_n = 50, psa_seed = 3, run_psa = 1)
    expect_true(output$psa_has_budget)
    y <- pex_budget_impact(psa_ref)$years
    expect_match(output$psa_budget, .pex_fmt(y$cumulative_impact[3], 0), fixed = TRUE)
    session$setInputs(budget_categories = "drug")
    y <- pex_budget_impact(psa_ref, categories = "drug")$years
    expect_match(output$psa_budget, .pex_fmt(y$cumulative_impact[3], 0), fixed = TRUE)
    # The budget table changes no result, so it can change after the PSA.
    g <- .pex_grid_get(model(), "budget")
    rows <- rbind(m$budget, data.frame(year = 4, strategy = "A", current = 10, new = 10))
    session$setInputs(grid_budget = as.character(jsonlite::toJSON(
      list(rows = rows, context = g$context, nonce = 1), auto_unbox = TRUE, digits = NA)))
    expect_equal(nrow(model()$budget), 7)
    expect_true(output$psa_has_budget)
    expect_error(output$psa_budget, "The PSA kept the costs of the first 3 years", fixed = TRUE)
  })
})

test_that("the Scenarios tab shows the budget impact of each scenario", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  skip_if_not_installed("jsonlite")
  expect_true(all(c("scen_budget", "scen_budget_notes", "scen_budget_plot") %in%
                    unlist(.pex_ui())))
  expect_match(as.character(.pex_ui()), "data-display-if=\"output.scen_has_budget\"",
               fixed = TRUE)
  budget_model <- pex_add_scenarios(pex_test_budget(), data.frame(
    scenario = c("Riskier", "Short"), input = c("p_A", "time_horizon"), value = c("0.3", "2")))
  drug_only <- pex_budget_impact(pex_run_scenarios(budget_model), categories = "drug")
  shiny::testServer(.pex_server(budget_model), {
    session$flushReact()
    expect_false(output$scen_has_budget)
    session$setInputs(scen_intervention = "B", scen_outcome = "inmb", run_scen = 1)
    expect_true(output$scen_has_budget)
    expect_match(output$scen_budget, "89,400", fixed = TRUE)
    expect_match(output$scen_budget_notes$html,
                 "the budget runs for 3 years, longer than the time horizon of 2 years",
                 fixed = TRUE)
    session$setInputs(budget_categories = "drug")
    expect_match(output$scen_budget, .pex_fmt(drug_only$totals$total_impact[2], 0),
                 fixed = TRUE)
    # The budget table changes no result, so it can change after the scenarios.
    g <- .pex_grid_get(model(), "budget")
    rows <- rbind(budget_model$budget, data.frame(year = 4, strategy = "A", current = 10,
                                                  new = 10))
    session$setInputs(grid_budget = as.character(jsonlite::toJSON(
      list(rows = rows, context = g$context, nonce = 1), auto_unbox = TRUE, digits = NA)))
    expect_equal(nrow(model()$budget), 7)
    expect_true(output$scen_has_budget)
    expect_match(output$scen_budget, "Year 4", fixed = TRUE)
    expect_match(output$scen_budget_notes$html, "the budget runs for 4 years", fixed = TRUE)
  })
})

test_that("server applies edits of parameter groups and keeps the PSA", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  skip_if_not_installed("jsonlite")
  expect_true(all(c("grid_parameter_groups", "psa_evppi_note") %in% unlist(.pex_ui())))
  shiny::testServer(.pex_server(pex_example("hiv")), {
    session$flushReact()
    session$setInputs(psa_n = 100, psa_seed = 1, run_psa = 1)
    g <- .pex_grid_get(model(), "parameter_groups")
    rows <- data.frame(group = c("Costs", "Costs", "Big", "Big", "Big"),
                       parameter = c("c_med_A", "c_med_B", "c_med_A", "c_med_B", "c_med_C"))
    session$setInputs(grid_parameter_groups = as.character(jsonlite::toJSON(
      list(rows = rows, context = g$context, nonce = 1), auto_unbox = TRUE, digits = NA)))
    expect_equal(model()$parameter_groups, rows)
    expect_true("Costs" %in% psa_evppi()$parameter)
    expect_false("Big" %in% psa_evppi()$parameter)
    expect_match(output$psa_evppi_note$html, "Big", fixed = TRUE)
    html <- paste(readLines(output$dl_report, encoding = "UTF-8"), collapse = "\n")
    expect_match(html, ">Probabilistic sensitivity analysis</h2>", fixed = TRUE)
    expect_match(html, "<tr><td>Costs</td><td>c_med_A, c_med_B</td>", fixed = TRUE)
    session$setInputs(undo = 1)
    expect_equal(nrow(model()$parameter_groups), 0)
  })
})

test_that("the EVPPI card estimates the EVPPI across thresholds for the report (D246)", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  skip_if_not_installed("jsonlite")
  expect_true(all(c("evppi_curve_run", "psa_evppi_curve") %in% unlist(.pex_ui())))
  shiny::testServer(.pex_server(pex_example("hiv")), {
    session$flushReact()
    session$setInputs(psa_n = 100, psa_seed = 1, run_psa = 1)
    session$setInputs(psa_wtp_max = 20000, evppi_curve_n = 3, evppi_curve_run = 1)
    curve <- evppi_curve_res()
    expect_s3_class(curve, "pex_evppi_curve")
    expect_equal(sort(unique(curve$wtp)), c(0, 10000, 20000))
    expect_setequal(unique(curve$parameter), psa_evppi()$parameter)
    html <- paste(readLines(output$dl_report, encoding = "UTF-8"), collapse = "\n")
    expect_match(html, "Value of information by parameter across thresholds", fixed = TRUE)
    session$setInputs(psa_seed = 2, run_psa = 2)
    expect_null(evppi_curve_res())
  })
})

test_that("server keeps the EVPPI of a PSA run before a parameter was renamed", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  skip_if_not_installed("jsonlite")
  shiny::testServer(.pex_server(pex_example("hiv")), {
    session$flushReact()
    session$setInputs(psa_n = 100, psa_seed = 1, run_psa = 1)
    g <- .pex_grid_get(model(), "parameters")
    rows <- g$rows
    rows$name[rows$name == "rr_comb"] <- "rr_new"
    session$setInputs(grid_parameters = as.character(jsonlite::toJSON(
      list(rows = rows, context = g$context, nonce = 1), auto_unbox = TRUE, digits = NA)))
    expect_true("rr_new" %in% model()$parameters$name)
    expect_true("rr_comb" %in% psa_evppi()$parameter)
  })
})

test_that("server asks for a PSA before the EVPPI note", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  skip_if_not_installed("jsonlite")
  shiny::testServer(.pex_server(pex_example("hiv")), {
    session$flushReact()
    expect_error(output$psa_evppi_note, "Press Run PSA.", fixed = TRUE)
  })
})

test_that(".pex_parse_matrix reads a matrix pasted from a spreadsheet, R or a CSV file", {
  expected <- matrix(c(0.04, -0.006, -0.006, 0.01), 2, 2,
                     dimnames = rep(list(c("hr_new", "base_rate")), 2))
  expect_equal(.pex_parse_matrix("\thr_new\tbase_rate\nhr_new\t0.04\t-0.006\nbase_rate\t-0.006\t0.01"),
               expected)
  expect_equal(.pex_parse_matrix("          hr_new base_rate\nhr_new      4e-02    -0.006\nbase_rate  -0.006   1e-02\n"),
               expected)
  expect_equal(.pex_parse_matrix("\"\",\"hr_new\",\"base_rate\"\r\n\"hr_new\",0.04,-0.006\r\n\"base_rate\",-0.006,0.01"),
               expected)
  expect_equal(.pex_parse_matrix("x;hr_new;base_rate\nbase_rate;-0.006;0.01\nhr_new;0.04;-0.006"),
               expected)
  expect_error(.pex_parse_matrix("hr_new 0.04"), "first row and first column")
  expect_error(.pex_parse_matrix("a b\na 1 2\nb 3"), "row of 'b'")
  expect_error(.pex_parse_matrix("a b\na 1 x\nb 3 4"), "not a number")
  expect_error(.pex_parse_matrix("a b\na 1 2\nc 3 4"), "same parameters")
  expect_equal(.pex_parse_matrix("\thr_new\tbase_rate\nhr_new\t0.04\nbase_rate\t-0.006\t0.01"),
               expected)
  expect_equal(.pex_parse_matrix("hr_new base_rate\nhr_new 0.04\nbase_rate -0.006 0.01"), expected)
  expect_equal(.pex_parse_matrix("\thr_new\tbase_rate\nhr_new\t0.04\t-0.006\nbase_rate\t\t0.01"),
               expected)
  expect_error(.pex_parse_matrix("a\tb\tc\na\t1\nb\t0.2\t1\nc\t\t0.3\t1"), "across the diagonal")
})

test_that(".pex_parse_utilities reads utilities by age, for both sexes or each", {
  expect_equal(.pex_parse_utilities("age\tutility\n18\t0.93\n65\t0.8\n"),
               data.frame(age = c(18, 65), utility = c(0.93, 0.8)))
  expect_equal(.pex_parse_utilities("18, 0.94, 0.92\r\n65; 0.81; 0.79"),
               data.frame(age = c(18, 65), male = c(0.94, 0.81), female = c(0.92, 0.79)))
  expect_error(.pex_parse_utilities("18 0.9\n65"), "a row for each age")
  expect_error(.pex_parse_utilities(""), "a row for each age")
})

test_that("the app merges another person's copy into the model (M29)", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  skip_if_not_installed("jsonlite")
  base <- pex_example("hiv")
  theirs <- base
  theirs$settings$n_cycles <- 25L
  theirs$parameters$se[theirs$parameters$name == "rr_comb"] <- 0.3
  fb <- tempfile(fileext = ".json")
  ft <- tempfile(fileext = ".json")
  pex_write_json(base, fb)
  pex_write_json(theirs, ft)
  file <- \(path, name) data.frame(name = name, size = 1, type = "application/json",
                                   datapath = path)
  expect_match(as.character(.pex_ui()), "Merge two edited copies", fixed = TRUE)
  shiny::testServer(.pex_server(base), {
    session$setInputs(mrg_go = 1)
    expect_match(output$mrg_note$html, "Give the original and their copy.", fixed = TRUE)
    m <- model()
    m$parameters$se[m$parameters$name == "rr_comb"] <- 0.2
    m$parameters$value[m$parameters$name == "c_zido"] <- 2500
    set_model(m)
    session$setInputs(mrg_base = file(fb, "base.json"), mrg_theirs = file(ft, "theirs.json"),
                      mrg_go = 2)
    expect_identical(model()$settings$n_cycles, 25L)
    expect_identical(model()$parameters$value[model()$parameters$name == "c_zido"], 2500)
    expect_identical(model()$parameters$se[model()$parameters$name == "rr_comb"], 0.2)
    expect_match(output$mrg_note$html, "1 change from their copy; 1 conflict", fixed = TRUE)
  })
})

test_that("the app updates parameters from the linked cells of a workbook (D19)", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  skip_if_not_installed("jsonlite")
  raw <- function(x) charToRaw(paste(x, collapse = ""))
  path <- tempfile(fileext = ".xlsx")
  writeBin(.pex_zip_raw(list(
    "xl/workbook.xml" = raw(c("<workbook xmlns:r=\"r\"><sheets><sheet name=\"Inputs\" ",
                              "sheetId=\"1\" r:id=\"rId1\"/></sheets></workbook>")),
    "xl/_rels/workbook.xml.rels" = raw(c("<Relationships><Relationship Id=\"rId1\" ",
                                         "Target=\"worksheets/sheet1.xml\"/></Relationships>")),
    "xl/worksheets/sheet1.xml" = raw(c("<worksheet><sheetData><row r=\"2\"><c r=\"B2\">",
                                       "<v>0.42</v></c></row></sheetData></worksheet>")))), path)
  expect_match(as.character(.pex_ui()), "grid_cell_links", fixed = TRUE)
  shiny::testServer(.pex_server(pex_example("hiv")), {
    g <- .pex_grid_get(model(), "cell_links")
    rows <- data.frame(parameter = "rr_comb", field = "value", cell = "Inputs!B2")
    session$setInputs(grid_cell_links = as.character(jsonlite::toJSON(
      list(rows = rows, context = g$context, nonce = 1), auto_unbox = TRUE, digits = NA)))
    expect_identical(model()$cell_links$cell, "Inputs!B2")
    session$setInputs(cells_file = data.frame(name = "inputs.xlsx", size = 1,
                                              type = "application/octet-stream",
                                              datapath = path))
    expect_identical(model()$parameters$value[model()$parameters$name == "rr_comb"], 0.42)
    expect_match(output$cells_result$html, "Read 1 cell of inputs.xlsx; 1 changed a parameter.",
                 fixed = TRUE)
    session$setInputs(cells_file = data.frame(name = "x.xlsx", size = 1, type = "text/plain",
                                              datapath = tempfile()))
    expect_match(output$cells_result$html, "path of a workbook", fixed = TRUE)
  })
})

test_that("the app keeps the dossier's rows and downloads the dossier (item 256)", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  skip_if_not_installed("jsonlite")
  ui <- as.character(.pex_ui())
  expect_match(ui, "grid_dossier", fixed = TRUE)
  expect_match(ui, "without scripts, so that it opens in any", fixed = TRUE)
  shiny::testServer(.pex_server(pex_example("hiv")), {
    g <- .pex_grid_get(model(), "dossier")
    rows <- data.frame(part = c("disease", "results", "input"), name = c("", "", "rr_comb"),
                       text = c("HIV is **chronic**.", "", "0.4 0.509 0.6"))
    session$setInputs(grid_dossier = as.character(jsonlite::toJSON(
      list(rows = rows, context = g$context, nonce = 1), auto_unbox = TRUE, digits = NA)))
    expect_identical(model()$dossier$part, c("disease", "results", "input"))
    session$setInputs(dossier_link = "https://example.org/app/#present=abc")
    html <- paste(readLines(output$dl_dossier, encoding = "UTF-8"), collapse = "\n")
    expect_match(html, "HIV is <strong>chronic</strong>.", fixed = TRUE)
    expect_match(html, "0.509 (base case)", fixed = TRUE)
    expect_match(html, "href=\"https://example.org/app/#present=abc\"", fixed = TRUE)
    session$setInputs(dossier_link = "not a link")
    html <- paste(readLines(output$dl_dossier, encoding = "UTF-8"), collapse = "\n")
    expect_false(grepl("the model in PExEasy", html, fixed = TRUE))
  })
})

test_that("the EQ-5D tool values states with the chosen value set (D287, D394)", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  skip_if_not_installed("jsonlite")
  expect_match(as.character(.pex_ui()), "value=\"uk_5l\"", fixed = TRUE)
  shiny::testServer(.pex_server(pex_example("hiv")), {
    session$setInputs(eq_states = "21111 55555", eq_set = "uk_5l")
    expect_match(output$eq_result$html, "21111: 0.968; 55555: -0.567", fixed = TRUE)
    session$setInputs(eq_set = "uk_3l")
    expect_match(output$eq_result$html, "levels from 1 to 3", fixed = TRUE)
  })
})

test_that("the EQ-5D tool maps states and means by the DSU's tables (D401)", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  skip_if_not_installed("jsonlite")
  expect_match(as.character(.pex_ui()), "Or map by the NICE DSU", fixed = TRUE)
  shiny::testServer(.pex_server(pex_example("hiv")), {
    session$setInputs(eq_states = "12213 33333", eq_map_from = "3L", eq_map_age = 65,
                      eq_map_sex = "female", eq_map_mean = NA)
    expect_match(output$eq_result$html, "On the UK EQ-5D-5L value set: 12213: 0.459; 33333:",
                 fixed = TRUE)
    session$setInputs(eq_states = "", eq_map_mean = 0.95, eq_map_age = 70, eq_map_sex = "male")
    expect_match(output$eq_result$html, "The mean 0.95 maps to 0.965 on the UK EQ-5D-5L",
                 fixed = TRUE)
    session$setInputs(eq_states = "12213", eq_map_from = "5L")
    expect_match(output$eq_result$html, "On the UK EQ-5D-3L value set: 12213:", fixed = TRUE)
    session$setInputs(eq_map_age = 15)
    expect_match(output$eq_result$html, "from 16 to 100", fixed = TRUE)
  })
})

test_that(".pex_parse_matrix refuses text that R alone reads as a number", {
  expect_error(.pex_parse_matrix("a b\na 1 1e\nb 1e 4"), "'1e' in the row of 'a' is not a number",
               fixed = TRUE)
  expect_error(.pex_parse_matrix("a b\na 0x1 0\nb 0 1"), "'0x1' in the row of 'a' is not a number",
               fixed = TRUE)
})

test_that(".pex_read_subgroups reads a pasted table with names, weights and inputs", {
  x <- .pex_read_subgroups("Name\tWeight\thr_new\tp_HS\nFrail\t1\t0.5\tp_HS * 2\nFit\t3\t0.8\tp_HS\n")
  expect_equal(x$names, c("Frail", "Fit"))
  expect_equal(x$weights, c(1, 3))
  expect_null(x$descriptions)
  expect_equal(names(x$data), c("hr_new", "p_HS"))
  expect_equal(x$data$hr_new, c("0.5", "0.8"))
  m <- pex_set_subgroups(pex_test_three_state(), x$data, x$names, x$weights, x$descriptions)
  expect_equal(m$subgroup_values$value, c("0.5", "p_HS * 2", "0.8", "p_HS"))
  y <- .pex_read_subgroups("\"hr_new\",\"base_rate\",\"description\"\r\n0.5,0.1,young\r\n0.7,0.2,old")
  expect_null(y$names)
  expect_null(y$weights)
  expect_equal(y$descriptions, c("young", "old"))
  expect_equal(names(y$data), c("hr_new", "base_rate"))
  expect_equal(.pex_read_subgroups("subgroup;hr_new\nA;0.5")$names, "A")
  expect_error(.pex_read_subgroups("hr_new\n"), "row per subgroup")
  expect_error(.pex_read_subgroups("hr_new;base_rate\n0.5"), "Line 2 has 1 value")
  expect_error(.pex_read_subgroups("name\tweight\thr_new\nA\tmany\t0.5"),
               "Line 2: the weight 'many' is not a number")
  expect_error(.pex_read_subgroups("name\tweight\nA\t1"), "no column")
})
test_that(".pex_read_subgroups keeps quotes in formulas and columns named after inputs", {
  x <- .pex_read_subgroups(paste0(",Share,weight,p\n",
                                  "\"Women, 50\",1,70,\"ifelse(age > 60, 0.2, 0.1)\"\n",
                                  "Men,3,80,p * has_event(\"death\")"),
                           inputs = c("weight", "p"))
  expect_equal(x$names, c("Women, 50", "Men"))
  expect_equal(x$weights, c(1, 3))
  expect_equal(names(x$data), c("weight", "p"))
  expect_equal(x$data$p, c("ifelse(age > 60, 0.2, 0.1)", "p * has_event(\"death\")"))
  expect_equal(.pex_read_subgroups("name\tp\nA\t\"get_event(\"\"x\"\") + 1\"")$data$p,
               "get_event(\"x\") + 1")
  expect_error(.pex_read_subgroups("Name\tSubgroup\tp\nA\tB\t1"), "Two columns")
  expect_error(.pex_read_subgroups("name\t\tp\nA\t1\t2"), "Column 2 has no name")
})

test_that(".pex_read_subgroups names the line of a subgroup without a name", {
  expect_error(.pex_read_subgroups("name;hr_new\nA;0.5\n\n;0.7"),
               "Line 4: give the subgroup a name")
})

test_that(".pex_read_subgroups finds the separator outside quoted cells", {
  x <- .pex_read_subgroups("name,description,hr_new\nFrail,\"Over 80; frail\",0.5\n")
  expect_equal(x$descriptions, "Over 80; frail")
  expect_equal(x$data$hr_new, "0.5")
  expect_error(.pex_read_subgroups("\tname\thr_new\nA\tB\t0.5"),
               "names (the first column and name)", fixed = TRUE)
})

test_that("server sets standard errors and correlations from a pasted matrix", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  expect_true("mx_open" %in% unlist(.pex_ui()))
  shiny::testServer(.pex_server(pex_example("cancer_psm")), {
    session$flushReact()
    before <- model()
    session$setInputs(mx_open = 1)
    session$setInputs(mx_type = "covariance", mx_text = "pfs_shape pfs_scale\npfs_shape 0.01 0.002",
                      mx_apply = 1)
    expect_identical(model(), before)
    expect_match(mx_error(), "row of 'pfs_shape'")
    session$setInputs(mx_text = "pfs_shape pfs_scale\npfs_shape 0.01 -0.002\npfs_scale -0.002 0.0016",
                      mx_apply = 2)
    p <- model()$parameters
    expect_equal(p$se[p$name %in% c("pfs_shape", "pfs_scale")], c(0.1, 0.04))
    cr <- model()$correlations
    expect_equal(cr$correlation[cr$parameter_1 == "pfs_shape"], -0.5)
    session$setInputs(undo = 1)
    expect_identical(model(), before)
  })
})

test_that("server applies a limit on the time in a state", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  skip_if_not_installed("jsonlite")
  ui <- as.character(.pex_ui())
  expect_match(ui, "cycle_in_state", fixed = TRUE)
  expect_match(ui, "\"sick_sicker_time\"", fixed = TRUE)
  shiny::testServer(.pex_server(pex_example("sick_sicker_time")), {
    session$flushReact()
    cost_before <- base_run()$results$summary$cost
    g <- .pex_grid_get(model(), "states")
    rows <- g$rows
    rows$max_cycle_in_state[2] <- 3
    session$setInputs(grid_states = as.character(jsonlite::toJSON(
      list(rows = rows, context = g$context, nonce = 1),
      auto_unbox = TRUE, digits = NA)))
    expect_equal(model()$states$max_cycle_in_state, c(NA, 3, NA, NA))
    expect_false(isTRUE(all.equal(base_run()$results$summary$cost, cost_before)))
  })
})

test_that("help lists the survival curve helpers", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  ui <- as.character(.pex_ui())
  for (f in .pex_survival_funs) expect_match(ui, paste0(f, "(time, cycle_length"), fixed = TRUE)
  expect_match(ui, "Survival curve", fixed = TRUE)
})

test_that("the app offers partitioned survival models and their survival functions", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  ui <- as.character(.pex_ui())
  for (f in .pex_curve_funs) expect_match(ui, paste0(f, "(time, "), fixed = TRUE)
  expect_match(ui, "\"cancer_psm\"", fixed = TRUE)
  expect_match(ui, "6. Survival curves", fixed = TRUE)
  expect_true(all(c("set_type", "cv_strategy", "grid_curves") %in% unlist(.pex_ui())))
})

test_that("help lists the waning hazard ratio and the curves built cycle by cycle", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  ui <- as.character(.pex_ui())
  expect_match(ui, "waning_hr(base_hr, time_on_tx, start, duration, type)", fixed = TRUE)
  expect_match(ui, "surv_from_tp(p)", fixed = TRUE)
})

test_that("help lists the draws from fitted curves (L42)", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  ui <- as.character(.pex_ui())
  expect_match(ui, paste("qcurve(u, dist, a, b, from = 0, hr = 1, keep = Inf, fade = 0, hazard,",
                         "c, d, cure, mixture = TRUE)"), fixed = TRUE)
  expect_match(ui, "hcurve(from, to, dist, a, b, hr = 1, keep = Inf, fade = 0, c, d, cure,",
               fixed = TRUE)
})

test_that("help lists the helpers of two or more ways out of a state", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  ui <- as.character(.pex_ui())
  expect_match(ui, "competing_prob(prob, ...)", fixed = TRUE)
  expect_match(ui, "competing_prob(p_progress, p_death)", fixed = TRUE)
  expect_match(ui, "rescale_competing(prob, ..., from, to, alone = FALSE)", fixed = TRUE)
  expect_match(ui, "rescale_competing(q_transplant, q_death, from = 3, to = cycle_length)",
               fixed = TRUE)
})

test_that("server edits the curves and switches the model type", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  skip_if_not_installed("jsonlite")
  shiny::testServer(.pex_server(pex_example("cancer_psm")), {
    session$flushReact()
    qaly_before <- base_run()$results$summary$qaly
    session$setInputs(cv_strategy = "New drug")
    g <- .pex_grid_get(model(), "curves", "New drug")
    rows <- g$rows
    rows[[g$context$keys[1]]][2] <- "surv_weibull(time, os_shape, os_scale)^0.5"
    session$setInputs(grid_curves = as.character(jsonlite::toJSON(
      list(rows = rows, context = g$context, nonce = 1), auto_unbox = TRUE, digits = NA)))
    cv <- model()$curves
    expect_equal(cv$expression[cv$strategy == "New drug" & cv$state == "Progressed"],
                 "surv_weibull(time, os_shape, os_scale)^0.5")
    expect_equal(base_run()$results$summary$qaly[1], qaly_before[1])
    expect_gt(base_run()$results$summary$qaly[2], qaly_before[2])
    edited <- model()
    session$setInputs(set_type = "markov")
    expect_equal(model()$type, "markov")
    expect_identical(model()$curves, edited$curves)
    session$setInputs(undo = 1)
    expect_identical(model(), edited)
  })
})

test_that("the transitions page has a grid of the starting shares of the strategy chosen", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  ui <- .pex_ui()
  expect_true("grid_initial_shares" %in% unlist(ui))
  expect_match(as.character(ui), "Starting shares in this strategy", fixed = TRUE)
})

test_that("server edits the starting shares of the strategy chosen for the transitions", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  skip_if_not_installed("jsonlite")
  shiny::testServer(.pex_server(pex_test_three_state()), {
    session$flushReact()
    qaly_before <- base_run()$results$summary$qaly
    sent <- list()
    session$sendInputMessage <- function(inputId, message) sent[[inputId]] <<- message
    session$setInputs(tr_strategy = "New")
    expect_equal(sent$grid_initial_shares$context$strategy, "New")
    g <- .pex_grid_get(model(), "initial_shares", "New")
    rows <- g$rows
    rows[[g$context$keys[1]]] <- c("C", "0.5", "")
    session$setInputs(grid_initial_shares = as.character(jsonlite::toJSON(
      list(rows = rows, context = g$context, nonce = 1), auto_unbox = TRUE, digits = NA)))
    expect_equal(model()$initial_shares$expression, c("C", "0.5"))
    expect_equal(base_run()$results$summary$qaly[1], qaly_before[1])
    expect_lt(base_run()$results$summary$qaly[2], qaly_before[2])
  })
})

test_that("the costs page has a grid of the values at the start of the strategy chosen", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  ui <- .pex_ui()
  expect_true(all(c("grid_start_values", "start_strategy") %in% unlist(ui)))
  expect_match(as.character(ui), "One-off costs and QALYs at the start", fixed = TRUE)
})

test_that("server edits the values at the start of the strategy chosen for them", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  skip_if_not_installed("jsonlite")
  shiny::testServer(.pex_server(pex_test_three_state()), {
    session$flushReact()
    cost_before <- base_run()$results$summary$cost
    sent <- list()
    session$sendInputMessage <- function(inputId, message) sent[[inputId]] <<- message
    session$setInputs(start_strategy = "New")
    expect_equal(sent$grid_start_values$context$strategy, "New")
    g <- .pex_grid_get(model(), "start_values", "New")
    rows <- g$rows
    rows[[g$context$keys[1]]] <- c("1000", "", "")
    session$setInputs(grid_start_values = as.character(jsonlite::toJSON(
      list(rows = rows, context = g$context, nonce = 1), auto_unbox = TRUE, digits = NA)))
    expect_equal(model()$start_values$expression, "1000")
    expect_equal(base_run()$results$summary$cost, cost_before + c(0, 900))
  })
})

test_that("server opens the curves page when undo hides the transitions page", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  shiny::testServer(.pex_server(pex_example("cancer_psm")), {
    session$flushReact()
    selected <- character(0)
    session$sendInputMessage <- function(inputId, message) {
      if (inputId == "build_step") selected <<- c(selected, message$value)
    }
    session$setInputs(set_type = "markov")
    session$setInputs(build_step = "transitions")
    session$setInputs(undo = 1)
    expect_equal(model()$type, "psm")
    expect_identical(selected, "curves")
  })
})

app_ssd <- function(patients = 40L) {
  m <- pex_example("ssd_sim")
  m$settings$patients <- patients
  m
}

test_that("the desktop app and the web version offer simulations", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  ui <- as.character(.pex_ui())
  expect_match(ui, "value=\"des\"", fixed = TRUE)
  expect_match(ui, "value=\"ssd_sim\"", fixed = TRUE)
  expect_true(all(c("grid_events", "grid_items", "grid_reactions", "grid_outcomes", "run_sim",
                    "set_patients", "set_simulation_seed", "set_accumulate", "dl_patients",
                    "res_des_mc", "res_des_events", "res_des_outcomes") %in% unlist(.pex_ui())))
  m <- pex_example("ssd_sim")
  expect_s3_class(pexeasy_app(m), "shiny.appobj")
  old <- options(pexeasy.web = TRUE)
  on.exit(options(old))
  ui <- as.character(.pex_ui())
  expect_match(ui, "value=\"des\"", fixed = TRUE)
  expect_match(ui, "value=\"ssd_sim\"", fixed = TRUE)
})

test_that("both versions' example menus offer the simulation examples", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  ui <- as.character(.pex_ui())
  for (ex in c("markov_sim", "ranges_sim")) {
    expect_match(ui, paste0("value=\"", ex, "\""), fixed = TRUE)
  }
  old <- options(pexeasy.web = TRUE)
  on.exit(options(old))
  expect_match(as.character(.pex_ui()), "markov_sim", fixed = TRUE)
})

test_that("the web version builds simulations: their type, examples and help, but no cores", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  old <- options(pexeasy.web = TRUE)
  on.exit(options(old))
  ui <- as.character(.pex_ui())
  examples <- c("ssd_sim", "markov_sim", "ranges_sim", "ssd_streams_sim",
                "ebc_sim", "ebc_psa_sim", "cycles_sim", "no_cycles_sim",
                "ipd_sim", "colon_sim", "colon_cycles_sim", "beds_sim",
                "scotcvd_sim", "exacerbations")
  for (x in c("value=\"des\"", paste0("value=\"", examples, "\""), "id=\"run_sim\"",
              "<dt>Patient-level simulation</dt>", "<dt>Resource</dt>",
              "The results of a patient-level simulation have one too",
              "Formulas of a patient-level simulation", "they run in R on your computer")) {
    expect_match(ui, x, fixed = TRUE)
  }
  for (x in c("psa_cores", "rep_cores", "a simulation runs when you press Run simulation")) {
    expect_false(grepl(x, ui, fixed = TRUE))
  }
})

test_that("the web version opens a simulation and gives the files to run it on the computer", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  skip_if_not_installed("jsonlite")
  old <- options(pexeasy.web = TRUE)
  on.exit(options(old))
  m <- app_ssd()
  path <- tempfile(fileext = ".json")
  pex_write_json(m, path)
  shiny::testServer(.pex_server(), {
    session$flushReact()
    dialog <- NULL
    session$sendModal <- function(type, message) if (type == "show") dialog <<- message$html
    session$setInputs(open_file = list(datapath = path, name = "ssd.json"))
    expect_identical(model(), m)
    expect_match(output$status$html, "simulations run in R on your computer", fixed = TRUE)
    expect_error(output$res_des_mc, .pex_web_run_note, fixed = TRUE)
    session$setInputs(run_sim = 1)
    expect_match(dialog, "Run this simulation on your computer", fixed = TRUE)
    expect_match(dialog, paste0("pex_read_json(\"", file_stub(), ".json\")"), fixed = TRUE)
    expect_identical(pex_read_json(output$dl_json_run), full_model())
    expect_identical(saved_model(), full_model())
    expect_identical(paste(readLines(output$dl_r_run), collapse = "\n"),
                     pex_to_r_script(full_model()))
    dialog <- NULL
    session$setInputs(run_dsa = 1)
    expect_match(dialog, "Run this simulation on your computer", fixed = TRUE)
    expect_null(dsa_res())
    expect_identical(readLines(output$dl_results), .pex_web_run_note)
    expect_identical(readLines(output$dl_patients), .pex_web_run_note)
    expect_match(paste(readLines(output$dl_report), collapse = "\n"), .pex_web_run_note,
                 fixed = TRUE)
    expect_match(paste(readLines(output$dl_methods_md), collapse = "\n"), .pex_web_run_note,
                 fixed = TRUE)
    expect_null(sim_res())
    session$setInputs(example = "exacerbations", load_example = 1)
    expect_identical(model(), pex_example("exacerbations"))
    session$setInputs(new_model = 1)
    expect_match(dialog, "value=\"des\"", fixed = TRUE)
  })
  shiny::testServer(.pex_server(), {
    session$flushReact()
    session$setInputs(shared_model = sub("^.*#model=", "",
                                         pex_to_link(m, "https://example.org/app/")))
    expect_identical(model(), m)
  })
})

test_that("the web version gives no files for a simulation with errors", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  old <- options(pexeasy.web = TRUE)
  on.exit(options(old))
  m <- app_ssd()
  m$settings$patients <- 0L
  shiny::testServer(.pex_server(m), {
    session$flushReact()
    dialog <- note <- NULL
    session$sendModal <- function(type, message) if (type == "show") dialog <<- message$html
    session$sendNotification <- function(type, message) if (type == "show") note <<- message$html
    session$setInputs(run_sim = 1)
    expect_match(note, "The simulation cannot run: fix the errors", fixed = TRUE)
    note <- NULL
    session$setInputs(run_dsa = 1)
    expect_match(note, "The simulation cannot run: fix the errors", fixed = TRUE)
    expect_null(dialog)
    expect_error(output$res_des_mc, "The model has errors.", fixed = TRUE)
  })
})

test_that("the R script of a simulation with errors says why it cannot be written", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  m <- app_ssd()
  m$settings$patients <- 0L
  shiny::testServer(.pex_server(m), {
    session$flushReact()
    note <- NULL
    session$sendNotification <- function(type, message) if (type == "show") note <<- message$html
    expect_identical(readLines(output$dl_r)[1:3],
                     c("The R script could not be written:", "", "The model has 1 error:"))
    expect_match(note, "The number of patients must be a whole number", fixed = TRUE)
  })
})

test_that("the dialogue to run a simulation names its files and DESCRIPTION's repository", {
  skip_if_not_installed("shiny")
  html <- as.character(.pex_run_elsewhere_dialog("my_model"))
  for (x in c("Run this simulation on your computer", "id=\"dl_json_run\"", "id=\"dl_r_run\"",
              paste0("remotes::install_github(\"", .pex_github_repo, "\")"),
              "run_pexeasy(pex_read_json(\"my_model.json\"))",
              "The script also runs with WARDEN from CRAN",
              "source(\"my_model.R\")")) {
    expect_match(html, x, fixed = TRUE)
  }
  url <- read.dcf(system.file("DESCRIPTION", package = "PExEasy"), fields = "URL")
  expect_match(url, paste0("https://github.com/", .pex_github_repo), fixed = TRUE)
})

test_that("the dialogue to run a simulation installs PExEasy from its owner's R-universe", {
  skip_if_not_installed("shiny")
  owner <- tolower(sub("/.*", "", .pex_github_repo))
  expect_identical(.pex_universe_url, paste0("https://", owner, ".r-universe.dev"))
  html <- as.character(.pex_run_elsewhere_dialog("my_model"))
  for (x in c("install.packages(c(\"PExEasy\", \"shiny\", \"bslib\", \"jsonlite\"), repos = c(",
              paste0("  \"", .pex_universe_url, "\", \"https://cloud.r-project.org\"))"),
              "ready-made copy from R-universe")) {
    expect_match(html, x, fixed = TRUE)
  }
})

test_that("the dialogue to run a simulation says that WARDEN's results differ from PExEasy's", {
  skip_if_not_installed("shiny")
  html <- as.character(.pex_run_elsewhere_dialog("my_model"))
  expect_match(html, "its results differ from PExEasy's", fixed = TRUE)
  expect_match(html, "library(WARDEN) in place of its library(PExEasy)", fixed = TRUE)
})

test_that("the About card gives the version, the data, the warranty, reporting and the licence", {
  skip_if_not_installed("shiny")
  squish <- \(x) gsub("\\s+", " ", as.character(x))
  html <- squish(.pex_about_card())
  for (x in c("About PExEasy", paste0("PExEasy ", .pex_version(), " builds"),
              "runs in R on this computer", "comes with no warranty",
              paste0("https://github.com/", .pex_github_repo, "/issues"),
              paste0(.pex_site_url, "articles/pexeasy_validation.html"),
              "Copyright (C) 2026 the PExEasy authors", "Javier Sanchez Alvarez",
              "https://www.gnu.org/licenses/gpl-3.0.html")) {
    expect_match(html, x, fixed = TRUE)
  }
  expect_no_match(html, "runs in your browser", fixed = TRUE)
  links <- regmatches(html, gregexpr("<a [^>]*>", html))[[1]]
  expect_length(links, 4L)
  expect_true(all(grepl("target=\"_blank\"", links) & grepl("rel=\"noopener\"", links)))
  old <- options(pexeasy.web = TRUE)
  on.exit(options(old))
  web <- squish(.pex_about_card())
  for (x in c("runs in your browser", "after the # sign", "pexeasy_view", "IP address")) {
    expect_match(web, x, fixed = TRUE)
  }
  expect_no_match(web, "runs in R on this computer", fixed = TRUE)
})

test_that("the web version's About card says that Cloudflare serves the website (D161)", {
  skip_if_not_installed("shiny")
  old <- options(pexeasy.web = TRUE)
  on.exit(options(old))
  web <- gsub("\\s+", " ", as.character(.pex_about_card()))
  expect_match(web, "Cloudflare, which serves the website", fixed = TRUE)
  expect_no_match(web, "GitHub Pages", fixed = TRUE)
})

test_that("the Help page holds the About card, and the website's address is DESCRIPTION's", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  expect_match(as.character(.pex_ui()), "About PExEasy", fixed = TRUE)
  url <- read.dcf(system.file("DESCRIPTION", package = "PExEasy"), fields = "URL")
  expect_match(url, .pex_site_url, fixed = TRUE)
})

test_that("the website's address is a domain's root, in its settings and the issue forms", {
  settings <- test_path("..", "..", "_pkgdown.yml")
  forms <- test_path("..", "..", ".github", "ISSUE_TEMPLATE", "config.yml")
  skip_if_not(file.exists(settings) && file.exists(forms),
              "the website's settings are not available")
  expect_match(.pex_site_url, "^https://[^/]+/$")
  expect_identical(sub("^url: *", "", grep("^url:", readLines(settings), value = TRUE)),
                   .pex_site_url)
  links <- sub("^ *url: *", "", grep("^ *url:", readLines(forms), value = TRUE))
  expect_length(links, 2L)
  expect_true(all(startsWith(links, .pex_site_url)))
})

test_that("the About card says who made PExEasy", {
  skip_if_not_installed("shiny")
  expect_match(gsub("\\s+", " ", as.character(.pex_about_card())),
               paste("It was made by Claude, under the ideas of the Lab of Pharmacoeconomics",
                     "(Dr. Pradeep Dwivedi), Department of Pharmacology, All India",
                     "Institute of Medical Sciences, Jodhpur."),
               fixed = TRUE)
})

test_that("the About card gives the project's address, which is DESCRIPTION's maintainer's", {
  skip_if_not_installed("shiny")
  card <- gsub("\\s+", " ", as.character(.pex_about_card()))
  expect_match(card, paste0("write to <a href=\"mailto:", .pex_contact,
                            "\" target=\"_blank\" rel=\"noopener\">", .pex_contact, "</a>."),
               fixed = TRUE)
  maintainer <- read.dcf(system.file("DESCRIPTION", package = "PExEasy"),
                         fields = "Maintainer")
  expect_match(maintainer, paste0("<", .pex_contact, ">"), fixed = TRUE)
})

test_that("the web sources check, save and script simulations without the installed package", {
  files <- list.files(test_path("..", "..", "R"), pattern = "^pex_.*[.]R$",
                      full.names = TRUE)
  skip_if(length(files) == 0, "package sources not available")
  skip_if_not_installed("jsonlite")
  web <- new.env(parent = as.environment("package:stats"))
  for (f in files) sys.source(f, envir = web)
  for (helper in c("qbeta_mse", "qgamma_mse")) {
    web[[helper]] <- get(helper, envir = asNamespace("PExEasy"))
    environment(web[[helper]]) <- web
  }
  old <- options(pexeasy.web = TRUE)
  on.exit(options(old))
  for (ex in c("ssd_sim", "ipd_sim", "colon_sim", "beds_sim",
               "exacerbations")) {
    m <- web$pex_example(ex)
    expect_identical(m, pex_example(ex))
    expect_false(any(web$.pex_check_structure(m)$severity == "error"))
    expect_identical(web$pex_from_json(web$pex_to_json(m)), m)
    expect_identical(web$pex_to_r_script(m), pex_to_r_script(m))
  }
  expect_error(web$pex_run(m), web$.pex_des_web_refusal, fixed = TRUE)
})

test_that("the desktop app's example menu offers the random streams example", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  expect_match(as.character(.pex_ui()), "value=\"ssd_streams_sim\"", fixed = TRUE)
})

test_that("server shows the build steps of a simulation and hides the others", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  shiny::testServer(.pex_server(pex_example("hiv")), {
    session$flushReact()
    shown <- list()
    session$sendChangeTabVisibility <- function(inputId, target, type) {
      shown[[target]] <<- type
    }
    session$setInputs(set_type = "des")
    session$flushReact()
    expect_equal(model()$type, "des")
    expect_equal(unlist(shown[c("events", "items", "reactions")]),
                 c(events = "show", items = "show", reactions = "show"))
    expect_equal(unname(unlist(shown[c("states", "transitions", "curves", "values", "fit")])),
                 rep("hide", 5L))
    session$setInputs(set_type = "markov")
    session$flushReact()
    expect_equal(unlist(shown[c("states", "transitions", "events")]),
                 c(states = "show", transitions = "show", events = "hide"))
  })
})

test_that("server runs a simulation on demand and keeps its results while they are current", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  skip_if_not_installed("jsonlite")
  m <- app_ssd()
  ref <- pex_run(m)
  shiny::testServer(.pex_server(m), {
    session$flushReact()
    expect_null(base_run()$results)
    expect_match(output$status$html, "Press Run simulation", fixed = TRUE)
    session$setInputs(run_sim = 1)
    expect_equal(base_run()$results$summary, ref$summary)
    expect_match(output$status$html, "Base case (discounted)", fixed = TRUE)
    expect_match(output$res_des_mc, "Life years", fixed = TRUE)
    expect_match(output$res_des_events, "sicker", fixed = TRUE)
    expect_match(output$res_des_outcomes, "q_default", fixed = TRUE)
    session$setInputs(set_wtp = 30000)
    expect_equal(base_run()$results$summary, ref$summary)
    expect_equal(summary_run()$wtp, 30000)
    g <- .pex_grid_get(model(), "parameters")
    rows <- g$rows
    rows$value[rows$name == "cost.int"] <- 2000
    session$setInputs(grid_parameters = as.character(jsonlite::toJSON(
      list(rows = rows, context = g$context, nonce = 1), auto_unbox = TRUE, digits = NA)))
    expect_null(base_run()$results)
    expect_match(output$status$html, "changed since the simulation ran", fixed = TRUE)
    session$setInputs(undo = 1)
    expect_equal(base_run()$results$summary, ref$summary)
  })
})

test_that("server shows a simulation's survival, results by time horizon and budget impact", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  skip_if_not_installed("jsonlite")
  ui <- as.character(.pex_ui())
  for (x in c(.pex_survival_note_des, .pex_observed_note_des,
              "follow the simulation from its start")) {
    expect_match(ui, x, fixed = TRUE)
  }
  m <- pex_add_observed(pex_test_des(), data.frame(
    strategy = "A", curve = "Alive (overall survival)", time = 2, survival = 0.9))
  m <- pex_add_budget(m, data.frame(year = 1:2, strategy = "B", current = 0, new = 10))
  shiny::testServer(.pex_server(m), {
    session$flushReact()
    session$setInputs(run_sim = 1)
    expect_match(output$res_survival_table, "Alive (overall survival)", fixed = TRUE)
    expect_false(grepl("At the end", output$res_survival_table, fixed = TRUE))
    expect_match(output$res_observed, "10.0", fixed = TRUE)
    expect_equal(res_horizon()$years, rep(1:6, 2L))
    expect_match(output$res_horizon_note$html, .pex_horizon_sentence(res_horizon(), "GBP"),
                 fixed = TRUE)
    expect_true(output$budget_several_categories)
    expect_match(output$res_budget, "2,500", fixed = TRUE)
    session$setInputs(budget_categories = "c_inst")
    expect_match(output$res_budget, "500", fixed = TRUE)
    expect_false(grepl("2,500", output$res_budget, fixed = TRUE))
  })
})

test_that("server shows the errors of a simulation's run in the checks", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  m <- pex_test_des()
  m$items$expression[2] <- "sqrt(-1)"
  shiny::testServer(.pex_server(m), {
    session$flushReact()
    expect_identical(sum(base_run()$checks$severity == "error"), 0L)
    session$setInputs(run_sim = 1)
    expect_null(base_run()$results)
    expect_true(any(base_run()$checks$section == "Run"))
    expect_match(output$status$html, "1 error to fix", fixed = TRUE)
  })
})

test_that("a simulation's downloads and analyses run it when needed, and long analyses ask first", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  shiny::testServer(.pex_server(app_ssd(30L)), {
    session$flushReact()
    csv <- utils::read.csv(output$dl_results)
    expect_equal(csv$strategy, c("int", "noint"))
    expect_false(is.null(base_run()$results))
    patients <- utils::read.csv(output$dl_patients)
    expect_equal(nrow(patients), 60L)
    expect_true(all(c("strategy", "patient", "cost", "qaly", "ly") %in% names(patients)))
    session$setInputs(dsa_intervention = "int", dsa_outcome = "inmb", run_dsa = 1)
    expect_s3_class(dsa_res()$res, "pex_dsa")
    r <- sim_res()
    r$seconds <- 1000
    sim_res(r)
    session$setInputs(psa_n = 10, psa_seed = 1, run_psa = 1)
    expect_null(psa_res())
    expect_false(is.null(pending_analysis()))
    session$setInputs(confirm_analysis = 1)
    expect_s3_class(psa_res()$res, "pex_psa")
    expect_null(pending_analysis())
  })
})

test_that("a simulation's threshold and two-way analyses run in the app, and long ones ask first", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  ui <- .pex_ui()
  panels <- character(0)
  walk <- function(x) {
    if (inherits(x, "shiny.tag")) {
      if (!is.null(shiny::tagGetAttribute(x, "data-display-if"))) {
        panels <<- c(panels, as.character(x))
      }
      lapply(x$children, walk)
    } else if (is.list(x)) {
      lapply(x, walk)
    }
  }
  walk(ui)
  expect_false(any(grepl("id=\"th_parameter\"", panels, fixed = TRUE)))
  expect_match(as.character(ui), "<option value=\"11\">11 x 11</option>", fixed = TRUE)
  shiny::testServer(.pex_server(app_ssd(30L)), {
    session$flushReact()
    session$setInputs(th_parameter = "cost.int", th_intervention = "int", th_low = 500,
                      th_high = 4500, run_th = 1)
    expect_s3_class(th_res()$res, "pex_threshold")
    expect_match(output$th_text$html, "Every run simulated the same 30 patients", fixed = TRUE)
    r <- sim_res()
    r$seconds <- 1000
    sim_res(r)
    session$setInputs(tw_x = "cost.int", tw_y = "HR_int", tw_x_low = 500, tw_x_high = 4500,
                      tw_y_low = 0.5, tw_y_high = 0.9, tw_n = "11", run_tw = 1)
    expect_null(tw_res())
    expect_false(is.null(pending_analysis()))
    session$setInputs(confirm_analysis = 1)
    expect_length(tw_res()$res$x_values, 11L)
    expect_match(output$tw_text$html, "the edges between the strategies would move",
                 fixed = TRUE)
  })
})

test_that("server writes its CSV files in UTF-8 in the C locale", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  skip_on_os("windows")
  cafe <- intToUtf8(c(67, 97, 102, 233))
  m <- pex_test_three_state()
  for (s in names(m)) {
    if (is.data.frame(m[[s]]) && "strategy" %in% names(m[[s]])) {
      m[[s]]$strategy[m[[s]]$strategy %in% "New"] <- cafe
    }
  }
  m$strategies$name[2] <- cafe
  ctype <- Sys.getlocale("LC_CTYPE")
  on.exit(Sys.setlocale("LC_CTYPE", ctype), add = TRUE)
  Sys.setlocale("LC_CTYPE", "C")
  shiny::testServer(.pex_server(m), {
    session$flushReact()
    lines <- readLines(output$dl_results, encoding = "UTF-8")
    expect_true(startsWith(lines[3L], paste0("\"", cafe, "\",")))
    session$setInputs(psa_n = 20, psa_seed = 4, psa_wtp_max = 50000, run_psa = 1)
    header <- readLines(output$dl_psa_samples, n = 1L, encoding = "UTF-8")
    expect_true(grepl(paste0("\"Cost (", cafe, ")\""), header, fixed = TRUE))
  })
})

test_that(".pex_skeleton_des builds the outline of a simulation", {
  m <- .pex_skeleton_des("Screening", c("start", "death"), c("No screening", "Screening"), 500)
  expect_equal(m$type, "des")
  expect_equal(m$settings$patients, 500L)
  expect_equal(m$settings$comparator, "No screening")
  expect_equal(m$events$name, c("start", "death"))
  expect_equal(m$reactions$event, c("", "", "death"))
  expect_equal(m$reactions$action, c("schedule", "schedule", "end"))
  expect_equal(m$reactions$target, c("start", "death", ""))
  expect_equal(m$reactions$expression, c("0", "", ""))
  expect_equal(m$items$name, c("utility", "cost"))
  expect_equal(m$outcomes$variable, c("utility", "cost"))
  expect_equal(m$outcomes$kind, c("qaly", "cost"))
  ch <- pex_validate(m)
  expect_setequal(ch$section[ch$severity == "error"], c("Items", "Reactions"))
  expect_error(.pex_skeleton_des("x", "start", "A", 100), "at least two events")
  expect_error(.pex_skeleton_des("x", c("start", "Death of any cause"), "A", 100),
               "Death of any cause")
  expect_error(.pex_skeleton_des("x", c("start", "start"), "A", 100), "more than once")
  expect_error(.pex_skeleton_des("x", c("start", "death"), "A", 0), "patients")
})

test_that("server starts a new simulation from the dialogue", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  shiny::testServer(.pex_server(pex_example("hiv")), {
    session$flushReact()
    session$setInputs(new_model = 1)
    session$setInputs(nm_name = "Screening", nm_type = "des",
                      nm_states = "start\nDeath of any cause",
                      nm_strategies = "No screening\nScreening", nm_patients = 500,
                      nm_create = 1)
    expect_match(nm_error(), "Death of any cause", fixed = TRUE)
    session$setInputs(nm_states = "start\ndeath", nm_create = 2)
    expect_equal(model()$type, "des")
    expect_equal(model()$events$name, c("start", "death"))
    expect_equal(model()$settings$patients, 500L)
  })
})

test_that("only the web version loads the download helper and links the guide", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  expect_false(any(c("pexeasy/pex-web.js", "../articles/pexeasy.html") %in% unlist(.pex_ui())))
  old <- options(pexeasy.web = TRUE)
  on.exit(options(old))
  expect_true(all(c("pexeasy/pex-web.js", "../articles/pexeasy.html") %in% unlist(.pex_ui())))
})

test_that("the web version runs from the PExEasy sources and two helpers", {
  # tools/build_pexeasy_web.R copies R/pex_*.R, qbeta_mse() and qgamma_mse().
  files <- list.files(test_path("..", "..", "R"), pattern = "^pex_.*[.]R$",
                      full.names = TRUE)
  skip_if(length(files) == 0, "package sources not available")
  web <- new.env(parent = as.environment("package:stats"))
  for (f in files) sys.source(f, envir = web)
  for (helper in c("qbeta_mse", "qgamma_mse")) {
    web[[helper]] <- get(helper, envir = asNamespace("PExEasy"))
    environment(web[[helper]]) <- web
  }
  old <- options(pexeasy.version = "9.9.9")
  on.exit(options(old))
  m <- web$pex_example("thr")
  expect_equal(web$pex_run(m)$summary, pex_run(pex_example("thr"))$summary)
  psa_web <- web$pex_run_psa(m, n_sim = 20, seed = 1)
  psa <- pex_run_psa(pex_example("thr"), n_sim = 20, seed = 1)
  expect_equal(psa_web$cost, psa$cost)
  expect_equal(psa_web$qaly, psa$qaly)
  expect_match(web$pex_to_r_script(m), "# Exported from PExEasy 9.9.9.", fixed = TRUE)
  skip_if_not_installed("jsonlite")
  expect_match(web$pex_report(m), "with PExEasy 9.9.9.", fixed = TRUE)
})

test_that("the web sources name only the packages the web version uses", {
  # tools/build_pexeasy_web.R bundles each package that renv finds named in them.
  files <- list.files(test_path("..", "..", "R"), pattern = "^pex_.*[.]R$",
                      full.names = TRUE)
  skip_if(length(files) == 0, "package sources not available")
  named <- unlist(lapply(files, function(f) {
    tokens <- utils::getParseData(parse(f, keep.source = TRUE))
    tokens <- tokens[tokens$terminal, ]
    tokens <- tokens[order(tokens$line1, tokens$col1), ]
    loader <- which(tokens$token == "SYMBOL_FUNCTION_CALL" &
                      tokens$text %in% c("library", "require", "requireNamespace",
                                         "loadNamespace"))
    first <- tokens[pmin(loader + 2L, nrow(tokens)), ]
    by_name <- first$token == "SYMBOL" & tokens$text[loader] %in% c("library", "require")
    c(tokens$text[tokens$token == "SYMBOL_PACKAGE"],
      gsub("[\"']", "", first$text[first$token == "STR_CONST" | by_name]))
  }))
  expect_true(all(c("shiny", "bslib", "jsonlite") %in% named))
  expect_equal(setdiff(named, c("shiny", "bslib", "jsonlite", "stats", "utils", "graphics",
                                "grDevices", "base")), character(0))
})

test_that("the web sources fit survival curves without the installed package", {
  files <- list.files(test_path("..", "..", "R"), pattern = "^pex_.*[.]R$",
                      full.names = TRUE)
  skip_if(length(files) == 0, "package sources not available")
  web <- new.env(parent = as.environment("package:stats"))
  for (f in files) sys.source(f, envir = web)
  args <- list(flexsurv::bc, "recyrs", "censrec", "rfs", group = "group",
               distributions = c("weibull", "gengamma"))
  fits_web <- do.call(web$pex_fit_survival, args)
  fits <- do.call(pex_fit_survival, args)
  expect_equal(attr(fits_web, "table"), attr(fits, "table"))
  expect_equal(fits_web$gengamma$parameters, fits$gengamma$parameters)
  expect_equal(fits_web$gengamma$correlations, fits$gengamma$correlations)
})

test_that("the web sources rebuild patient data from a published curve without the installed package", {
  files <- list.files(test_path("..", "..", "R"), pattern = "^pex_.*[.]R$",
                      full.names = TRUE)
  skip_if(length(files) == 0, "package sources not available")
  web <- new.env(parent = as.environment("package:stats"))
  for (f in files) sys.source(f, envir = web)
  curve <- data.frame(time = 1:4, survival = c(0.9, 0.8, 0.7, 0.6))
  at_risk <- data.frame(time = c(0, 2), n = c(10, 8))
  expect_equal(web$pex_reconstruct_ipd(curve, at_risk, events = 3),
               pex_reconstruct_ipd(curve, at_risk, events = 3))
})

test_that(paste("the website's workflow checks the built app in Chromium before it publishes",
                "from main, and in three engines only when asked (D157)"), {
  file <- test_path("..", "..", ".github", "workflows", "pkgdown.yaml")
  skip_if_not(file.exists(file), "the website's workflow is not available")
  lines <- readLines(file)
  steps <- vapply(split(lines, cumsum(grepl("^ *- (name|uses):", lines))), paste, "",
                  collapse = "\n", USE.NAMES = FALSE)
  at <- \(text) grep(text, steps, fixed = TRUE)
  condition <- \(step) regmatches(step, regexpr("if: [^\n]+", step))
  quick <- at("node tools/check_pexeasy_live.js docs chromium")
  full <- at("Rscript tools/check_pexeasy_web.R docs/app --browsers=chromium,firefox,webkit")
  deploy <- at("JamesIves/github-pages-deploy-action")
  expect_identical(lengths(list(quick, full, deploy)), c(1L, 1L, 1L))
  expect_lt(at("Rscript tools/build_pexeasy_web.R docs/app"), min(quick, full))
  expect_lt(max(quick, full), deploy)
  expect_identical(condition(steps[quick]), "if: inputs.check != 'full'")
  expect_identical(condition(steps[full]), "if: inputs.check == 'full'")
  expect_identical(condition(steps[deploy]), "if: github.ref == 'refs/heads/main'")
  # Every pull request into main runs the check before it can merge (D379).
  expect_true(any(grepl("^ *pull_request:", lines)))
})

test_that("R CMD check and the live site's check run only when started by hand (D157)", {
  files <- test_path("..", "..", ".github", "workflows",
                     c("R-CMD-check.yaml", "R-CMD-check-macos.yaml", "check-live.yaml"))
  skip_if_not(all(file.exists(files)), "the workflows are not available")
  for (f in files) {
    lines <- readLines(f)
    start <- grep("^on:", lines)
    end <- c(grep("^[^ #]", lines), length(lines) + 1L)
    triggers <- trimws(lines[seq(start + 1L, end[end > start][1L] - 1L)])
    expect_identical(triggers[nzchar(triggers) & !startsWith(triggers, "#")],
                     "workflow_dispatch:", info = basename(f))
  }
})

test_that("server applies grid edits and recomputes the base case", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  skip_if_not_installed("jsonlite")
  shiny::testServer(.pex_server(pex_example("hiv")), {
    session$flushReact()
    expect_equal(model()$name, pex_example("hiv")$name)
    cost_before <- base_run()$results$summary$cost
    g <- .pex_grid_get(model(), "parameters")
    rows <- g$rows
    rows$value[rows$name == "rr_comb"] <- 0.6
    session$setInputs(grid_parameters = as.character(jsonlite::toJSON(
      list(rows = rows, context = g$context, nonce = 1),
      auto_unbox = TRUE, digits = NA)))
    expect_equal(model()$parameters$value[model()$parameters$name == "rr_comb"], 0.6)
    expect_false(identical(base_run()$results$summary$cost, cost_before))
    session$setInputs(set_horizon = 10)
    expect_equal(model()$settings$n_cycles, 10L)
  })
})

test_that("the Changes card lists edits since opening and changes from a saved file", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  skip_if_not_installed("jsonlite")
  expect_true(all(c("chg_file", "chg_table") %in% unlist(.pex_ui())))
  shiny::testServer(.pex_server(pex_example("hiv")), {
    session$flushReact()
    expect_match(output$chg_note$html, "No changes from the model as opened", fixed = TRUE)
    g <- .pex_grid_get(model(), "parameters")
    rows <- g$rows
    rows$value[rows$name == "rr_comb"] <- 0.6
    session$setInputs(grid_parameters = as.character(jsonlite::toJSON(
      list(rows = rows, context = g$context, nonce = 1), auto_unbox = TRUE, digits = I(17))))
    expect_match(output$chg_note$html, "1 change from the model as opened", fixed = TRUE)
    expect_match(output$chg_table, "rr_comb", fixed = TRUE)
    older <- pex_example("hiv")
    older$name <- "Older version"
    path <- tempfile(fileext = ".json")
    on.exit(unlink(path))
    pex_write_json(older, path)
    session$setInputs(chg_file = data.frame(name = "older.json", size = file.size(path),
                                            type = "application/json", datapath = path))
    expect_match(output$chg_note$html, "2 changes from older.json", fixed = TRUE)
    expect_match(output$chg_table, "Older version", fixed = TRUE)
    session$setInputs(chg_opened = 1)
    expect_match(output$chg_note$html, "1 change from the model as opened", fixed = TRUE)
  })
})

test_that("the Status panel lists the next steps and step 8 the whole checklist", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  expect_true("checklist" %in% unlist(.pex_ui()))
  shiny::testServer(.pex_server(pex_test_three_state()), {
    session$flushReact()
    status <- output$status$html
    expect_match(status, "Next steps", fixed = TRUE)
    expect_match(status, "Give the source of each parameter", fixed = TRUE)
    expect_false(grepl("Review the warnings", status, fixed = TRUE))
    expect_false(grepl("Name the model", status, fixed = TRUE))
    for (item in pex_checklist(model())$item) {
      expect_match(output$checklist$html, item, fixed = TRUE)
    }
  })
  shiny::testServer(.pex_server(pex_test_two_state(p = "p_missing")), {
    session$flushReact()
    expect_match(output$status$html, "1 error to fix", fixed = TRUE)
    expect_match(output$status$html, "Compare two or more strategies", fixed = TRUE)
  })
})

test_that("the Status panel names the expert options a model uses, for the guided view", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  skip_if_not_installed("jsonlite")
  shiny::testServer(.pex_server(pex_example("thr")), {
    session$flushReact()
    expect_match(output$status$html, "<div class=\"pex-guided", fixed = TRUE)
    expect_match(output$status$html,
                 "correlations between parameters (Build &gt; 5. Parameters)", fixed = TRUE)
  })
  shiny::testServer(.pex_server(pex_example("hiv")), {
    session$flushReact()
    expect_false(grepl("options of the expert view", output$status$html, fixed = TRUE))
    session$setInputs(voi_people = 1000)
    expect_match(output$status$html, "a population for the value of information", fixed = TRUE)
  })
  shiny::testServer(.pex_server(pex_test_two_state(p = "p_missing")), {
    m <- model()
    m$settings$discount_timing <- "end"
    set_model(m)
    session$flushReact()
    expect_false(grepl("options of the expert view", output$status$html, fixed = TRUE))
  })
})

test_that("server copies a strategy under a new name", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  skip_if_not_installed("jsonlite")
  shiny::testServer(.pex_server(pex_example("hiv")), {
    session$flushReact()
    first <- model()
    session$setInputs(copy_from = "Combination", copy_name = "", copy_strategy = 1)
    session$setInputs(copy_strategy = 2)
    expect_equal(model()$strategies$name,
                 c("Monotherapy", "Combination", "Combination (copy)", "Combination (copy 2)"))
    before <- model()
    session$setInputs(copy_name = "Monotherapy", copy_strategy = 3)
    session$setInputs(copy_name = strrep("a", 61), copy_strategy = 4)
    expect_identical(model(), before)
    session$setInputs(copy_from = "Monotherapy", copy_name = " Low dose ", copy_strategy = 5)
    expect_equal(utils::tail(model()$strategies$name, 1), "Low dose")
    session$setInputs(undo = 1)
    expect_identical(model(), before)
    session$setInputs(undo = 2)
    session$setInputs(undo = 3)
    expect_identical(model(), first)
  })
})

test_that("server adds a country's life table to the lookup tables", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  skip_if_not_installed("jsonlite")
  shiny::testServer(.pex_server(pex_example("thr")), {
    session$flushReact()
    first <- model()
    session$setInputs(lt_country = "", add_life_table = 1)
    expect_identical(model(), first)
    session$setInputs(lt_country = "JPN", lt_sex = "both", lt_male_share = 0.5,
                      lt_start_age = 40, lt_name = "lt_jp", add_life_table = 2)
    expect_identical(model(), pex_add_life_table(first, "JPN", "both", start_age = 40,
                                                 name = "lt_jp"))
    session$setInputs(undo = 1)
    expect_identical(model(), first)
  })
})

test_that("server applies the reference case of an HTA body", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  skip_if_not_installed("jsonlite")
  shiny::testServer(.pex_server(pex_example("hiv")), {
    session$flushReact()
    first <- model()
    session$setInputs(set_preset = "", apply_preset = 1)
    expect_identical(model(), first)
    session$setInputs(set_preset = "has", apply_preset = 2)
    expect_identical(model(), pex_apply_preset(first, "has"))
    session$setInputs(undo = 1)
    expect_identical(model(), first)
  })
})

test_that("server shows and downloads the CHEERS 2022 checklist", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  skip_if_not_installed("jsonlite")
  shiny::testServer(.pex_server(pex_example("thr")), {
    session$flushReact()
    expect_match(output$cheers_table, "Give the perspective and why", fixed = TRUE)
    rows <- utils::read.csv(output$dl_cheers)
    expect_equal(rows$topic, pex_cheers(model())$topic)
  })
})

test_that("server adds the discounting scenarios of the rates typed", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  skip_if_not_installed("jsonlite")
  shiny::testServer(.pex_server(pex_example("thr")), {
    session$flushReact()
    first <- model()
    session$setInputs(disc_rates = "1.5, two", add_disc_scen = 1)
    expect_identical(model(), first)
    session$setInputs(disc_rates = "1.5; 0", add_disc_scen = 2)
    expect_identical(model(), pex_add_discount_scenarios(first))
    session$setInputs(undo = 1)
    expect_identical(model(), first)
  })
})

test_that(".pex_lines reads one name per line", {
  expect_equal(.pex_lines(" Healthy \r\n\nSick\nDead \n"), c("Healthy", "Sick", "Dead"))
  expect_equal(.pex_lines(""), character(0))
  expect_equal(.pex_lines(NULL), character(0))
})

test_that(".pex_skeleton_model builds the structure of a new model", {
  m <- .pex_skeleton_model("My model", "markov", c("Well", "Ill", "Dead"),
                           c("Usual care", "Drug"), 1, "months", 20)
  expect_equal(m$name, "My model")
  expect_equal(m$settings$cycle_length, 1 / 12)
  expect_equal(m$settings$n_cycles, 240L)
  expect_equal(m$settings$cycle_unit, "months")
  expect_equal(m$settings$comparator, "Usual care")
  expect_equal(m$states$initial, c(1, 0, 0))
  expect_equal(m$states$dead, c(FALSE, FALSE, TRUE))
  expect_equal(m$strategies$name, c("Usual care", "Drug"))
  tr <- m$transitions[m$transitions$strategy == "Drug", ]
  expect_setequal(paste(tr$from, tr$to, tr$expression), c("Well Well C", "Ill Ill C", "Dead Dead 1"))
  expect_false(any(pex_validate(m)$severity == "error"))
  expect_equal(pex_run(m)$summary$ly_undisc, c(20, 20))
  psm <- .pex_skeleton_model(" ", "psm", c("PF", "PD", "Dead"), "Drug", 1, "years", 10)
  expect_equal(psm$name, "New model")
  expect_equal(psm$type, "psm")
  expect_equal(nrow(psm$curves), 0)
  expect_equal(sum(grepl("has no curve", pex_validate(psm)$message)), 2)
})

test_that(".pex_skeleton_model explains answers it cannot use", {
  make <- function(states = c("A", "Dead"), strategies = "S", cycle = 1, unit = "years",
                   horizon = 10) {
    .pex_skeleton_model("M", "markov", states, strategies, cycle, unit, horizon)
  }
  expect_error(make(states = "Dead"), "at least two health states")
  expect_error(make(states = c("A", "A", "Dead")), "'A' is used more than once")
  expect_error(make(strategies = character(0)), "at least one strategy")
  expect_error(make(strategies = c("S", "S")), "'S' is used more than once")
  expect_error(make(cycle = 0), "cycle length")
  expect_error(make(cycle = NA), "cycle length")
  expect_error(make(horizon = NA), "time horizon")
  expect_error(make(horizon = 0.2), "at least one cycle")
  expect_error(make(unit = "days", horizon = 100), "10,000")
})

test_that("server starts a new model from the dialogue", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  shiny::testServer(.pex_server(pex_example("hiv")), {
    session$flushReact()
    session$setInputs(new_model = 1)
    session$setInputs(nm_name = "Screening", nm_type = "markov", nm_states = "Well",
                      nm_strategies = "No screening\nScreening", nm_cycle_length = 1,
                      nm_cycle_unit = "years", nm_horizon = 30, nm_create = 1)
    expect_equal(model()$name, pex_example("hiv")$name)
    expect_match(nm_error(), "at least two health states")
    session$setInputs(nm_states = "Well\nIll\nDead", nm_create = 2)
    expect_equal(model()$name, "Screening")
    expect_equal(model()$states$name, c("Well", "Ill", "Dead"))
    expect_equal(model()$settings$n_cycles, 30L)
    session$setInputs(new_model = 2)
    expect_null(nm_error())
    session$setInputs(nm_template = 1)
    expect_equal(model()$name, .pex_new_model()$name)
    session$setInputs(new_model = 3, nm_template_kind = "screening_tree", nm_template = 2)
    expect_equal(model()$name, pex_example("screening_tree")$name)
  })
})

test_that("server only asks before replacing a model that was edited", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  skip_if_not_installed("jsonlite")
  shiny::testServer(.pex_server(pex_example("hiv")), {
    session$flushReact()
    s <- model()$settings
    session$setInputs(set_horizon = 20, set_disc_costs = signif(100 * s$discount_costs, 10),
                      set_wtp = s$wtp, set_comparator = .pex_comparator(model()))
    expect_equal(version(), 0L)
    session$setInputs(example = "thr", load_example = 1)
    expect_equal(model()$name, pex_example("thr")$name)
    session$setInputs(set_horizon = 37)
    expect_equal(model()$settings$n_cycles, 37L)
    session$setInputs(example = "sick_sicker", load_example = 2)
    expect_equal(model()$settings$n_cycles, 37L)
    session$setInputs(confirm_replace = 1)
    expect_equal(model()$name, pex_example("sick_sicker")$name)
    session$setInputs(set_cycle_length = 6, set_cycle_unit = "months")
    expect_equal(model()$settings$n_cycles, 150L)
    expect_equal(model()$settings$cycle_length, 0.5)
  })
})

test_that("server shows the saved analysis settings and keeps changes out of the undo steps", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  skip_if_not_installed("jsonlite")
  m <- pex_example("hiv")
  m$analysis_settings <- pex_analysis_settings(
    psa_samples = 200, psa_seed = NA, population_discount = 0.015,
    threshold_parameter = "rr_comb", twoway_grid = 21, budget_categories = "drug")
  path <- tempfile(fileext = ".json")
  on.exit(unlink(path))
  pex_write_json(m, path)
  shiny::testServer(.pex_server(pex_example("thr")), {
    session$flushReact()
    sent <- list()
    session$sendInputMessage <- function(inputId, message) sent[[inputId]] <<- message
    session$setInputs(open_file = list(datapath = path, name = "hiv.json"))
    expect_identical(full_model(), m)
    expect_identical(model()$analysis_settings, pex_analysis_settings())
    expect_equal(lapply(sent[c("psa_n", "psa_seed", "psa_wtp_max", "voi_people", "voi_discount",
                               "th_low", "th_parameter", "th_intervention", "tw_x", "tw_y",
                               "tw_n", "budget_categories")], `[[`, "value"),
                 list(psa_n = "200", psa_seed = "", psa_wtp_max = "100000", voi_people = "",
                      voi_discount = "1.5", th_low = "", th_parameter = "rr_comb",
                      th_intervention = "Combination", tw_x = "n_AA", tw_y = "n_AB",
                      tw_n = "21", budget_categories = "drug"))
    expect_false(unsaved())

    session$setInputs(psa_n = 500, psa_seed = 200, voi_discount = 2.5, th_parameter = "c_lami",
                      tw_x = "n_AA", tw_n = "51", budget_categories = c("medical", "drug"))
    a <- full_model()$analysis_settings
    expect_identical(a[c("psa_samples", "psa_seed", "population_discount", "threshold_parameter",
                         "twoway_x", "twoway_grid")],
                     list(psa_samples = 500L, psa_seed = 200L, population_discount = 0.025,
                          threshold_parameter = "c_lami", twoway_x = NA_character_,
                          twoway_grid = 51L))
    expect_null(a$budget_categories)
    expect_identical(model()$analysis_settings, pex_analysis_settings())
    expect_equal(version(), 1L)
    expect_true(unsaved())
    expect_true("PSA: number of samples" %in% changes()$changes$item)
    session$setInputs(psa_seed = NA, psa_n = 500)
    expect_identical(full_model()$analysis_settings$psa_seed, NA_real_)

    session$setInputs(set_horizon = 10)
    session$setInputs(psa_n = 800)
    session$setInputs(undo = 1)
    expect_equal(model()$settings$n_cycles, 20L)
    expect_identical(full_model()$analysis_settings$psa_samples, 800L)
    session$setInputs(redo = 1)
    expect_equal(model()$settings$n_cycles, 10L)
    expect_identical(full_model()$analysis_settings$psa_samples, 800L)

    g <- .pex_grid_get(model(), "parameters")
    rows <- g$rows
    rows$name[rows$name == "c_lami"] <- "cost_lami"
    session$setInputs(grid_parameters = as.character(jsonlite::toJSON(
      list(rows = rows, context = g$context, nonce = 1), auto_unbox = TRUE, digits = NA)))
    expect_identical(full_model()$analysis_settings$threshold_parameter, "cost_lami")
    expect_equal(sent$th_parameter$value, "cost_lami")
  })
})

test_that("server raises the curves' highest threshold past a threshold set in the app", {
  skip_if_not_installed("bslib")
  skip_if_not_installed("jsonlite")
  shiny::testServer(.pex_server(pex_example("thr")), {
    session$flushReact()
    sent <- list()
    session$sendInputMessage <- function(inputId, message) sent[[inputId]] <<- message
    session$setInputs(set_wtp = 90000)
    expect_equal(analysis()$wtp_max, 100000)
    expect_null(sent$psa_wtp_max)
    session$setInputs(set_wtp = 2e5)
    expect_equal(model()$settings$wtp, 2e5)
    expect_equal(analysis()$wtp_max, 4e5)
    expect_equal(sent$psa_wtp_max$value, "400000")
  })
})

test_that("server keeps the repeated runs' choices and the PSA's scenario with the model", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  skip_if_not_installed("jsonlite")
  m <- pex_example("hiv")
  m$analysis_settings <- pex_analysis_settings(replicate_runs = 50,
                                               replicate_patients = c(100, 500),
                                               psa_scenario = "Time horizon 10 years")
  gone <- m
  gone$analysis_settings$psa_scenario <- "Gone"
  path <- tempfile(fileext = ".json")
  on.exit(unlink(path))
  pex_write_json(gone, path)
  shiny::testServer(.pex_server(m), {
    session$flushReact()
    expect_identical(full_model(), m)
    session$setInputs(rep_n = 50, rep_patients = "100 500", psa_scenario = "Time horizon 10 years")
    expect_false(unsaved())
    session$setInputs(rep_n = 30, rep_patients = "200; 400", psa_scenario = "")
    a <- full_model()$analysis_settings
    expect_identical(a[c("replicate_runs", "replicate_patients", "psa_scenario")],
                     list(replicate_runs = 30L, replicate_patients = c(200, 400),
                          psa_scenario = NA_character_))
    session$setInputs(rep_patients = "1,000")
    expect_identical(full_model()$analysis_settings$replicate_patients, c(200, 400))
    session$setInputs(rep_patients = "")
    expect_null(full_model()$analysis_settings$replicate_patients)
    expect_identical(model()$analysis_settings, pex_analysis_settings())
    expect_equal(version(), 0L)
    expect_true(unsaved())

    session$setInputs(psa_scenario = "Lamivudine for 3 years")
    invisible(output$dl_json)
    session$flushReact()
    expect_false(unsaved())
    sent <- list()
    session$sendInputMessage <- function(inputId, message) sent[[inputId]] <<- message
    session$setInputs(open_file = list(datapath = path, name = "gone.json"))
    expect_identical(full_model(), gone)
    expect_equal(lapply(sent[c("rep_n", "rep_patients", "psa_scenario")], `[[`, "value"),
                 list(rep_n = "50", rep_patients = "100 500", psa_scenario = ""))
    session$setInputs(rep_n = 50, rep_patients = "100 500", psa_scenario = "")
    expect_identical(full_model(), gone)
    expect_false(unsaved())
  })
})

test_that(".pex_input_key() gives the same text for a value shown and the value reported", {
  expect_identical(vapply(list(NULL, character(0), NA, NA_real_, "", Inf), .pex_input_key, ""),
                   rep("", 6))
  expect_identical(.pex_input_key(0.1 + 0.2), .pex_input_key(0.3))
  expect_identical(.pex_input_key(1 / 3), .pex_input_key(0.3333333333))
  expect_false(.pex_input_key(20) == .pex_input_key(20.1))
  expect_identical(.pex_input_key(c("medical", "drug")), .pex_input_key(c("drug", "medical")))
  expect_false(.pex_input_key("drug") == .pex_input_key(c("drug", "medical")))
  expect_identical(.pex_input_key(TRUE), "TRUE")
})

test_that("server takes late reports of the values it put in inputs for its own", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  skip_if_not_installed("jsonlite")
  m <- pex_example("hiv")
  m$analysis_settings <- pex_analysis_settings(psa_samples = 200, threshold_parameter = "rr_comb",
                                               twoway_grid = 21, budget_categories = "drug")
  path <- tempfile(fileext = ".json")
  on.exit(unlink(path))
  pex_write_json(m, path)
  numbers <- c("set_cycle_length", "set_horizon", "set_disc_costs", "set_disc_effects", "set_wtp",
               "set_patients", "set_simulation_seed", "psa_n", "psa_seed", "psa_wtp_max", "th_low",
               "th_high", "tw_x_low", "tw_x_high", "tw_y_low", "tw_y_high", "voi_people",
               "voi_years", "voi_discount")
  others <- c("set_name", "set_description", "set_type", "set_cycle_unit", "set_correction",
              "set_discount_timing", "set_currency", "set_accumulate", "set_constrained",
              "set_patient_rows", "set_patient_weight", "set_comparator", "th_parameter",
              "th_intervention", "tw_x", "tw_y", "tw_n", "budget_categories")
  # The browser's reports of the values the app sent: a number box reports
  # a number, or NA when blank.
  reports <- function(sent) {
    sent <- sent[intersect(names(sent), c(numbers, others))]
    for (id in intersect(names(sent), numbers)) {
      v <- suppressWarnings(as.numeric(sent[[id]]))
      sent[[id]] <- if (is.finite(v)) v else NA_real_
    }
    sent
  }
  shiny::testServer(.pex_server(pex_example("hiv")), {
    session$flushReact()
    sent <- list()
    session$sendInputMessage <- \(inputId, message) sent[[inputId]] <<- message$value
    session$setInputs(example = "thr", load_example = 1)
    from_thr <- reports(sent)
    sent <- list()
    session$setInputs(open_file = list(datapath = path, name = "hiv.json"))
    from_hiv <- reports(sent)
    expect_setequal(names(from_hiv), c(numbers, others))
    do.call(session$setInputs, from_thr)
    do.call(session$setInputs, from_hiv)
    expect_identical(full_model(), m)
    expect_equal(version(), 2L)
    expect_false(unsaved())
  })
})

test_that("server sends the weight box the model's weight when redo comes before the report", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  m <- pex_example("ipd_sim")
  m$settings$patient_weight <- "AGE"
  shiny::testServer(.pex_server(m), {
    session$flushReact()
    sent <- list()
    session$sendInputMessage <- \(inputId, message) sent[[inputId]] <<- message$value
    session$setInputs(set_patient_weight = "AGE")
    session$setInputs(set_patient_weight = "")
    session$setInputs(undo = 1)
    expect_identical(sent$set_patient_weight, "AGE")
    session$setInputs(redo = 1)
    expect_identical(sent$set_patient_weight, "")
    expect_identical(model()$settings$patient_weight, NA_character_)
  })
})

test_that("server takes reports of a name and description with line breaks for its own", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  skip_if_not_installed("jsonlite")
  m <- pex_example("thr")
  m$name <- "Hip\nreplacement"
  m$description <- "First line\r\nSecond line"
  path <- tempfile(fileext = ".json")
  on.exit(unlink(path))
  pex_write_json(m, path)
  shiny::testServer(.pex_server(pex_example("hiv")), {
    session$flushReact()
    session$setInputs(open_file = list(datapath = path, name = "thr.json"))
    session$setInputs(set_name = "Hipreplacement", set_description = "First line\nSecond line")
    expect_identical(model()$name, "Hip\nreplacement")
    expect_equal(version(), 1L)
    expect_false(unsaved())
  })
})

test_that("server takes reports for edits once the user has changed the input", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  skip_if_not_installed("jsonlite")
  shiny::testServer(.pex_server(pex_example("hiv")), {
    session$flushReact()
    session$setInputs(example = "thr", load_example = 1)
    session$setInputs(set_horizon = 30)
    expect_equal(model()$settings$n_cycles, 30L)
    session$setInputs(set_horizon = 60)
    expect_equal(model()$settings$n_cycles, 60L)
  })
})

test_that("server forgets the values it put in inputs once the browser answers their flush", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  skip_if_not_installed("jsonlite")
  thr_first <- pex_example("thr")$parameters$name[1L]
  shiny::testServer(.pex_server(pex_example("hiv")), {
    sync <- integer(0)
    session$sendCustomMessage <- function(type, message) {
      if (type == "pex-sync") sync <<- c(sync, message)
    }
    session$flushReact()
    session$setInputs(example = "thr", load_example = 1)
    expect_identical(sync, 1:2)
    session$setInputs(pex_sync = 1L)
    session$setInputs(th_parameter = thr_first)
    expect_identical(full_model()$analysis_settings$threshold_parameter, NA_character_)
    session$setInputs(set_horizon = 20)
    expect_equal(model()$settings$n_cycles, 20L)
  })
})

test_that("the Save button saves the whole model and clears the unsaved changes", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  skip_if_not_installed("jsonlite")
  ui <- .pex_ui()
  expect_match(as.character(ui), "id=\"dl_json_nav\"", fixed = TRUE)
  expect_true("pexeasy/pex-app.js" %in% unlist(ui))
  shiny::testServer(.pex_server(pex_example("hiv")), {
    session$flushReact()
    marks <- logical(0)
    session$sendCustomMessage <- function(type, message) {
      if (type == "pex-unsaved") marks <<- c(marks, message)
    }
    expect_false(unsaved())
    session$setInputs(psa_n = 300)
    expect_true(unsaved())
    session$setInputs(share_create = 1)
    expect_identical(pex_from_link(share_payload()), full_model())
    session$setInputs(psa_n = 400)
    expect_null(share_payload())
    saved <- pex_read_json(output$dl_json_nav)
    expect_identical(saved, full_model())
    expect_identical(saved$analysis_settings$psa_samples, 400L)
    session$flushReact()
    expect_false(unsaved())
    session$setInputs(set_horizon = 30)
    expect_true(unsaved())
    session$setInputs(example = "thr", load_example = 1)
    expect_equal(model()$name, pex_example("hiv")$name)
    session$setInputs(confirm_replace = 1)
    expect_identical(model(), pex_example("thr"))
    expect_false(unsaved())
    session$setInputs(set_horizon = 25)
    invisible(output$dl_json)
    session$setInputs(example = "sick_sicker", load_example = 2)
    expect_equal(model()$name, pex_example("sick_sicker")$name)
    expect_equal(marks, c(TRUE, FALSE, TRUE, FALSE, TRUE, FALSE))
  })
})

test_that("the app offers the model kept in the browser, and forgets it when asked", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  skip_if_not_installed("jsonlite")
  thr <- pex_example("thr")
  shiny::testServer(.pex_server(pex_example("hiv")), {
    session$flushReact()
    session$setInputs(kept_model = list(json = pex_to_json(thr), time = "24/12/2026, 14:05:00"))
    expect_match(output$kept_offer$html, "kept the model you last worked on", fixed = TRUE)
    expect_match(output$kept_offer$html, "changed 24/12/2026, 14:05:00", fixed = TRUE)
    session$setInputs(kept_open = 1)
    expect_identical(full_model(), thr)
    expect_null(kept())
    session$setInputs(kept_model = list(json = pex_to_json(pex_example("hiv")), time = ""))
    expect_false(is.null(kept()))
    session$setInputs(keep_forget = 1)
    expect_null(kept())
    session$setInputs(kept_model = list(json = "not a model", time = ""))
    expect_null(kept())
  })
})

test_that("server opens a file with names it ignores and keeps the warning in the app", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  skip_if_not_installed("jsonlite")
  path <- tempfile(fileext = ".json")
  on.exit(unlink(path))
  json <- sub('"spec_version"', '"notes": "draft", "spec_version"',
              pex_to_json(pex_example("thr")), fixed = TRUE)
  writeLines(json, path)
  shiny::testServer(.pex_server(pex_example("hiv")), {
    session$flushReact()
    expect_no_warning(session$setInputs(open_file = list(datapath = path, name = "thr.json")))
    expect_identical(model(), pex_example("thr"))
  })
})

test_that("server says plainly why it cannot open a model file and keeps the model", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  skip_if_not_installed("jsonlite")
  path <- tempfile(fileext = ".json")
  on.exit(unlink(path))
  file.create(path)
  shown <- character()
  local_mocked_bindings(showNotification = function(ui, ...) {
    shown <<- c(shown, as.character(ui))
    invisible("note")
  }, .package = "shiny")
  shiny::testServer(.pex_server(pex_example("hiv")), {
    session$flushReact()
    session$setInputs(open_file = list(datapath = path, name = "empty.json"))
    expect_identical(model(), pex_example("hiv"))
  })
  expect_identical(tail(shown, 1),
                   "This file could not be opened: the file is empty, so it holds no model.")
})

test_that("the web version shares the model as a link and opens the model in a link", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  skip_if_not_installed("jsonlite")
  expect_false(grepl("share_create", as.character(.pex_ui()), fixed = TRUE))
  old <- options(pexeasy.web = TRUE)
  on.exit(options(old))
  ui <- as.character(.pex_ui())
  expect_match(ui, "share_create", fixed = TRUE)
  expect_match(ui, "pex-share-url", fixed = TRUE)
  thr <- pex_example("thr")
  shiny::testServer(.pex_server(pex_example("hiv")), {
    session$flushReact()
    session$setInputs(share_create = 1)
    expect_identical(pex_from_link(share_payload()), model())
    session$setInputs(shared_model = sub("^.*#model=", "",
                                         pex_to_link(thr, "https://example.org/app/")))
    expect_identical(model(), thr)
    expect_null(share_payload())
  })
  shiny::testServer(.pex_server(pex_example("hiv")), {
    session$flushReact()
    session$setInputs(shared_model = "not*a*link")
    expect_identical(model(), pex_example("hiv"))
  })
})

test_that("a link from the website's examples opens the example it names", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  skip_if_not_installed("jsonlite")
  shiny::testServer(.pex_server(pex_example("hiv")), {
    session$flushReact()
    session$setInputs(example_link = "diet_tree")
    expect_identical(model(), pex_example("diet_tree"))
  })
  shiny::testServer(.pex_server(pex_example("hiv")), {
    session$flushReact()
    session$setInputs(example_link = "not_an_example")
    expect_identical(model(), pex_example("hiv"))
  })
})

test_that("find and replace changes every formula in one step that undo takes back", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  skip_if_not_installed("jsonlite")
  shiny::testServer(.pex_server(pex_example("hiv")), {
    session$flushReact()
    session$setInputs(fr_find = "tot_A", fr_replace = "(tot_A)", fr_whole = TRUE)
    expect_identical(nrow(fr_changes()), 3L)
    session$setInputs(fr_apply = 1)
    expect_identical(sum(grepl("(tot_A)", model()$calculations$expression, fixed = TRUE)), 3L)
    session$setInputs(undo = 1)
    expect_identical(model(), pex_example("hiv"))
  })
})

test_that("a simulation's results follow one patient step by step", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  skip_if_not_installed("jsonlite")
  shiny::testServer(.pex_server(pex_example("ssd_sim")), {
    session$flushReact()
    session$setInputs(run_sim = 1)
    session$setInputs(res_hist_strategy = "int", res_follow_patient = 3)
    expect_match(output$res_follow, "Cost so far", fixed = TRUE)
  })
})

test_that("named versions come back from the browser and can be forgotten (D344)", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  skip_if_not_installed("jsonlite")
  thr <- pex_example("thr")
  shiny::testServer(.pex_server(pex_example("hiv")), {
    session$flushReact()
    session$setInputs(stored_versions = list(items = list(
      list(name = "Hip", json = pex_to_json(thr, FALSE), time = "earlier"),
      list(name = "Broken", json = "{not json", time = ""))))
    expect_identical(names(kept_versions()), "Hip")
    session$setInputs(ver_pick = "Hip", ver_restore = 1)
    expect_identical(model(), thr)
    session$setInputs(ver_forget = 1)
    expect_length(kept_versions(), 0L)
    session$setInputs(ver_name = "Version 2", ver_save = 1)
    session$setInputs(ver_name = "", ver_save = 2)
    session$setInputs(ver_save = 3)
    expect_identical(names(kept_versions()), c("Version 2", "Version 1", "Version 3"))
  })
})

test_that("the Pieces dialogue adds an adverse event and death from other causes (D345)", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  skip_if_not_installed("jsonlite")
  shiny::testServer(.pex_server(pex_example("hiv")), {
    session$flushReact()
    session$setInputs(pc_open = 1)
    session$setInputs(pc_kind = "ae", pc_ae_event = "nausea", pc_ae_p_1 = 0.1, pc_ae_p_2 = 0.2,
                      pc_ae_cost = 100, pc_ae_drop = 0.1, pc_ae_weeks = 2, pc_apply = 1)
    expect_true("c_nausea" %in% model()$parameters$name)
    session$setInputs(undo = 1)
    expect_false("c_nausea" %in% model()$parameters$name)
    session$setInputs(pc_kind = "death", pc_dt_country = "GBR", pc_dt_age = 60,
                      pc_dt_sex = "both", pc_apply = 2)
    expect_identical(model()$settings$mortality_table, "life_table")
  })
})

test_that("the tree page makes a strategy of each choice at a decision node (D346)", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  skip_if_not_installed("jsonlite")
  x <- unclass(pex_example("diet_tree"))
  x$nodes <- rbind(x$nodes, data.frame(name = c("Stent", "Bypass"), description = "",
                                       parent = "Failure", link = "", kind = ""))
  shiny::testServer(.pex_server(.pex_as_model(x)), {
    session$flushReact()
    session$setInputs(tree_decisions = "Failure", tree_policies = 1)
    expect_length(model()$strategies$name, 4L)
  })
})

test_that("the web version notes long links and refuses models too large for one", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  skip_if_not_installed("jsonlite")
  long <- pex_example("hiv")
  set.seed(1)
  long$description <- paste(sample(c(letters, " "), 12000, TRUE), collapse = "")
  shiny::testServer(.pex_server(long), {
    session$flushReact()
    session$setInputs(share_create = 1)
    expect_gt(nchar(share_payload()), .pex_link_long)
    expect_match(output$share_note$html, "This link is long", fixed = TRUE)
  })
  long$description <- paste(sample(c(letters, " "), 1e5, TRUE), collapse = "")
  shiny::testServer(.pex_server(long), {
    session$flushReact()
    session$setInputs(share_create = 1)
    expect_null(share_payload())
  })
})

test_that("the web version says who can open a link in the box that shows it", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  old <- options(pexeasy.web = TRUE)
  on.exit(options(old))
  ui <- as.character(.pex_ui())
  box <- regmatches(ui, regexpr('(?s)<div class="pex-share" hidden>.*?</button>', ui,
                                perl = TRUE))
  expect_match(box, paste0(">", .pex_share_warning, "</div>"), fixed = TRUE)
  expect_match(box, "pex-share-url", fixed = TRUE)
  expect_match(box, 'id="pex-share-warning"', fixed = TRUE)
  expect_match(box, 'aria-describedby="pex-share-warning"', fixed = TRUE)
  for (said in c("Anyone who has this link can open the model", "any patient data",
                 "no password", "does not expire", "browser histories")) {
    expect_match(.pex_share_warning, said, fixed = TRUE)
  }
})

test_that("undo and redo step through the changes of a model", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  skip_if_not_installed("jsonlite")
  shiny::testServer(.pex_server(pex_example("hiv")), {
    session$flushReact()
    first <- model()
    session$setInputs(set_name = "Second")
    session$setInputs(set_horizon = 10)
    session$setInputs(undo = 1)
    expect_equal(model()$settings$n_cycles, 20L)
    expect_equal(model()$name, "Second")
    session$setInputs(undo = 2)
    expect_identical(model(), first)
    session$setInputs(undo = 3)
    expect_identical(model(), first)
    session$setInputs(redo = 1)
    expect_equal(model()$name, "Second")
    session$setInputs(set_horizon = 15)
    session$setInputs(redo = 2)
    expect_equal(model()$settings$n_cycles, 15L)
    session$setInputs(example = "thr", load_example = 1)
    session$setInputs(confirm_replace = 1)
    expect_equal(model()$name, pex_example("thr")$name)
    session$setInputs(undo = 4)
    expect_equal(model()$name, pex_example("thr")$name)
  })
})

test_that("server edits and runs the scenarios of the model", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  skip_if_not_installed("jsonlite")
  m <- pex_add_scenarios(pex_example("hiv"), data.frame(
    scenario = "No discounting", input = c("discount_costs", "discount_effects"),
    value = "0"))
  shiny::testServer(.pex_server(m), {
    session$flushReact()
    session$setInputs(scen_intervention = "Combination", scen_outcome = "inmb", run_scen = 1)
    expect_s3_class(scen_res()$res, "pex_scenarios")
    expect_equal(scen_compare()$scenario, c("Base case", "No discounting"))
    g <- .pex_grid_get(model(), "scenarios")
    rows <- g$rows
    rows$value <- "0.015"
    session$setInputs(grid_scenarios = as.character(jsonlite::toJSON(
      list(rows = rows, context = g$context, nonce = 1), auto_unbox = TRUE)))
    expect_equal(model()$scenarios$value, c("0.015", "0.015"))
    expect_false(scen_res()$version == version())
  })
})

test_that("server pastes subgroups, runs them and says when the model has changed", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  skip_if_not_installed("jsonlite")
  expect_true(all(c("grid_subgroups", "grid_subgroup_values", "sg_paste", "run_sg") %in%
                    unlist(.pex_ui())))
  shiny::testServer(.pex_server(pex_test_three_state()), {
    session$flushReact()
    before <- model()
    session$setInputs(sg_paste = 1)
    session$setInputs(sg_text = "name\tweight\thr_new\nFrail\t1\t0.5\nFit\t3\t2,5", sg_apply = 1)
    expect_identical(model(), before)
    expect_match(sg_error(), "Subgroup 'Fit'")
    session$setInputs(sg_text = "name\tweight\thr_new\nFrail\t1\t0.5\nFit\t3\t0.8", sg_apply = 2)
    expect_equal(model()$subgroups$name, c("Frail", "Fit"))
    expect_equal(model()$subgroup_values$value, c("0.5", "0.8"))
    session$setInputs(sg_intervention = "New", sg_outcome = "inmb", run_sg = 1)
    expect_equal(unique(sg_res()$res$runs$subgroup), c("Base case", "Frail", "Fit", "Population"))
    expect_match(output$sg_table, "Population", fixed = TRUE)
    expect_match(output$sg_table, "75%", fixed = TRUE)
    html <- paste(readLines(output$dl_report, encoding = "UTF-8"), collapse = "\n")
    expect_match(html, ">Subgroups</h2>", fixed = TRUE)
    g <- .pex_grid_get(model(), "subgroup_values")
    rows <- g$rows
    rows$value[2] <- "0.9"
    session$setInputs(grid_subgroup_values = as.character(jsonlite::toJSON(
      list(rows = rows, context = g$context, nonce = 1), auto_unbox = TRUE, digits = NA)))
    expect_match(output$sg_note$html, "has changed since this analysis was run", fixed = TRUE)
    html <- paste(readLines(output$dl_report, encoding = "UTF-8"), collapse = "\n")
    expect_false(grepl(">Subgroups</h2>", html, fixed = TRUE))
    session$setInputs(undo = 1)
    expect_equal(model()$subgroup_values$value, c("0.5", "0.8"))
  })
})

test_that("server downloads the samples of the PSA of this version of the model", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  skip_if_not_installed("jsonlite")
  expect_true("dl_psa_samples" %in% unlist(.pex_ui()))
  shiny::testServer(.pex_server(pex_test_three_state()), {
    session$flushReact()
    expect_match(readLines(output$dl_psa_samples), "Run the PSA", fixed = TRUE)
    session$setInputs(psa_n = 20, psa_seed = 4, psa_wtp_max = 50000, run_psa = 1)
    d <- utils::read.csv(output$dl_psa_samples, check.names = FALSE)
    expect_equal(nrow(d), 20)
    expect_equal(d[["Cost (New)"]], unname(psa_res()$res$cost[, 2]))
    session$setInputs(set_horizon = 10)
    expect_match(readLines(output$dl_psa_samples), "has changed", fixed = TRUE)
  })
})

test_that(".pex_psa_seed reads the random seed box", {
  expect_null(.pex_psa_seed(NA))
  expect_null(.pex_psa_seed(NULL))
  expect_null(.pex_psa_seed(Inf))
  expect_identical(.pex_psa_seed(12345), 12345)
  expect_identical(.pex_psa_seed(-3), -3)
  msg <- "Choose a whole number for the random seed, or leave it empty."
  expect_error(.pex_psa_seed(1.5), msg, fixed = TRUE)
  expect_error(.pex_psa_seed(3e9), msg, fixed = TRUE)
})

test_that("the PSA tab runs the PSA of the scenario chosen", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  skip_if_not_installed("jsonlite")
  m <- pex_example("hiv")
  expect_identical(.pex_psa_scenario_choices(m), c(
    "Base case" = "", "Time horizon 10 years" = "Time horizon 10 years",
    "Lamivudine for 3 years" = "Lamivudine for 3 years",
    "Discount rates 3.5%" = "Discount rates 3.5%"))
  expect_identical(.pex_psa_scenario_choices(pex_test_three_state()), c("Base case" = ""))
  expect_identical(.pex_psa_samples_file("HIV", NULL), "HIV_psa_samples.csv")
  expect_identical(.pex_psa_samples_file("HIV", "Discount rates 3.5%"),
                   "HIV_psa_samples_Discount_rates_3_5.csv")
  expect_identical(.pex_psa_samples_file("HIV", "%%"), "HIV_psa_samples_scenario.csv")
  expect_true("psa_scenario" %in% unlist(.pex_ui()))
  shiny::testServer(.pex_server(m), {
    session$flushReact()
    sent <- list()
    session$sendInputMessage <- function(inputId, message) sent[[inputId]] <<- message
    session$setInputs(psa_n = 20, psa_seed = 2, psa_scenario = "Time horizon 10 years",
                      run_psa = 1)
    expect_identical(psa_res()$res$scenario, "Time horizon 10 years")
    expect_identical(psa_res()$res$cost, pex_run_psa(m, n_sim = 20, seed = 2,
                                                     scenario = "Time horizon 10 years")$cost)
    expect_match(output$psa_note$html, "This PSA is of the scenario Time horizon 10 years",
                 fixed = TRUE)
    html <- paste(readLines(output$dl_report, encoding = "UTF-8"), collapse = "\n")
    expect_match(html, ">Probabilistic sensitivity analysis of a scenario</h2>", fixed = TRUE)
    g <- .pex_grid_get(model(), "scenarios")
    rows <- g$rows[g$rows$scenario != "Time horizon 10 years", ]
    rownames(rows) <- NULL
    session$setInputs(grid_scenarios = as.character(jsonlite::toJSON(
      list(rows = rows, context = g$context, nonce = 1), auto_unbox = TRUE, digits = NA)))
    expect_false("Time horizon 10 years" %in% model()$scenarios$scenario)
    expect_identical(sent$psa_scenario$value, "")
    expect_match(output$psa_note$html, "has changed", fixed = TRUE)
    session$setInputs(psa_scenario = "", run_psa = 2)
    expect_null(psa_res()$res$scenario)
    expect_false(any(grepl("This PSA is of the scenario", unlist(output$psa_note), fixed = TRUE)))
  })
})

test_that("server shows the results per person of the subgroups of one strategy", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  skip_if_not_installed("jsonlite")
  x <- unclass(pex_test_three_state())
  x$strategies <- x$strategies[1, , drop = FALSE]
  x$transitions <- x$transitions[x$transitions$strategy != "New", ]
  x$state_values <- x$state_values[x$state_values$strategy != "New", ]
  m <- pex_set_subgroups(.pex_as_model(x), data.frame(base_rate = c(0.1, 0.3)))
  shiny::testServer(.pex_server(m), {
    session$flushReact()
    session$setInputs(sg_outcome = "inmb", run_sg = 1)
    expect_match(output$sg_runs, "Life years", fixed = TRUE)
    expect_match(output$sg_runs, "Population", fixed = TRUE)
    expect_error(output$sg_table, "nothing to compare", fixed = TRUE)
  })
})

test_that("server finds a threshold and marks it out of date after an edit", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  skip_if_not_installed("jsonlite")
  shiny::testServer(.pex_server(pex_example("hiv")), {
    session$flushReact()
    session$setInputs(th_parameter = "c_lami", th_intervention = "Combination",
                      th_low = 0, th_high = 10000, run_th = 1)
    expect_length(th_res()$res$thresholds, 1)
    expect_match(output$th_text$html, "below", fixed = TRUE)
    session$setInputs(set_horizon = 10)
    expect_false(th_res()$version == version())
  })
})

test_that("server runs every strategy over each range and shows one parameter", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  skip_if_not_installed("jsonlite")
  shiny::testServer(.pex_server(pex_example("hiv")), {
    session$flushReact()
    session$setInputs(run_ow = 1)
    expect_s3_class(ow_res()$res, "pex_oneway")
    expect_match(output$ow_text$html, "is optimal in the base case", fixed = TRUE)
    first <- ow_res()$res$parameters$parameter[1L]
    session$setInputs(ow_show = first)
    expect_match(output$ow_text$html, paste("As", first, "goes from"), fixed = TRUE)
  })
})

test_that("the report download holds an up-to-date threshold analysis", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  skip_if_not_installed("jsonlite")
  shiny::testServer(.pex_server(pex_example("hiv")), {
    session$flushReact()
    session$setInputs(th_parameter = "c_lami", th_intervention = "Combination",
                      th_low = 0, th_high = 10000, run_th = 1)
    html <- paste(readLines(output$dl_report, encoding = "UTF-8"), collapse = "\n")
    expect_match(html, ">Threshold analysis</h2>", fixed = TRUE)
    session$setInputs(set_horizon = 10)
    html <- paste(readLines(output$dl_report, encoding = "UTF-8"), collapse = "\n")
    expect_false(grepl("Threshold analysis", html, fixed = TRUE))
  })
})

test_that("the Methods card downloads the methods with the analyses up to date", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  skip_if_not_installed("jsonlite")
  expect_true(all(c("dl_methods_html", "dl_methods_md") %in% unlist(.pex_ui())))
  shiny::testServer(.pex_server(pex_example("hiv")), {
    session$flushReact()
    read <- function(path) paste(readLines(path, encoding = "UTF-8"), collapse = "\n")
    html <- read(output$dl_methods_html)
    expect_match(html, "<h1>Methods: HIV: combination versus monotherapy</h1>", fixed = TRUE)
    md <- read(output$dl_methods_md)
    expect_match(md, "^# Methods: HIV: combination versus monotherapy")
    expect_match(md, "No sensitivity analysis was run.", fixed = TRUE)
    session$setInputs(run_dsa = 1)
    md <- read(output$dl_methods_md)
    expect_match(md, "Each of the 13 parameters with a low and a high value", fixed = TRUE)
    session$setInputs(set_horizon = 10)
    md <- read(output$dl_methods_md)
    expect_match(md, "No sensitivity analysis was run.", fixed = TRUE)
    expect_match(md, "10 cycles of 1 year", fixed = TRUE)
  })
})

test_that("server runs a two-way analysis and reports it while up to date", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  skip_if_not_installed("jsonlite")
  shiny::testServer(.pex_server(pex_example("hiv")), {
    session$flushReact()
    session$setInputs(tw_x = "c_lami", tw_y = "rr_comb", tw_x_low = 0, tw_x_high = 10000,
                      tw_n = "11", run_tw = 1)
    expect_equal(nrow(tw_res()$res$grid), 121)
    expect_equal(tw_res()$res$y_values[c(1, 11)], c(0.3649514, 0.7099055), tolerance = 1e-6)
    expect_match(output$tw_text$html, "optimal", fixed = TRUE)
    html <- paste(readLines(output$dl_report, encoding = "UTF-8"), collapse = "\n")
    expect_match(html, ">Two-way sensitivity analysis</h2>", fixed = TRUE)
    session$setInputs(set_horizon = 10)
    expect_false(tw_res()$version == version())
  })
})

test_that("server asks for a parameter before finding a threshold", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  skip_if_not_installed("jsonlite")
  shiny::testServer(.pex_server(pex_example("hiv")), {
    session$flushReact()
    session$setInputs(th_intervention = "Combination", run_th = 1)
    expect_null(th_res())
  })
})

test_that("server estimates the EVPPI of the PSA", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  skip_if_not_installed("jsonlite")
  shiny::testServer(.pex_server(pex_example("hiv")), {
    session$flushReact()
    session$setInputs(psa_n = 200, psa_seed = 1, run_psa = 1)
    expect_true("rr_comb" %in% psa_evppi()$parameter)
    expect_equal(attr(psa_evppi(), "wtp"), 20000)
  })
})

test_that("server gives the standard errors of the EVPPIs when asked", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  skip_if_not_installed("jsonlite")
  expect_true(all(c("evppi_se", "evppi_table") %in% unlist(.pex_ui())))
  m <- pex_example("hiv")
  m$settings$wtp <- 6000
  shiny::testServer(.pex_server(m), {
    session$flushReact()
    session$setInputs(psa_n = 200, psa_seed = 1, run_psa = 1)
    expect_null(psa_evppi()$se)
    expect_match(output$evppi_table, "EVPPI per person", fixed = TRUE)
    expect_false(grepl("Standard error", output$evppi_table, fixed = TRUE))
    session$setInputs(evppi_se = TRUE)
    ref <- pex_evppi(psa(), parameters = evppi_targets()$targets, se = TRUE)
    expect_identical(psa_evppi(), ref)
    expect_gt(ref$se[1], 0)
    expect_match(output$evppi_table, "Standard error", fixed = TRUE)
    expect_match(output$evppi_table, .pex_fmt(ref$se[1], 2), fixed = TRUE)
    expect_match(output$psa_evppi_note$html,
                 "The lines across the bars span 1.96 standard errors", fixed = TRUE)
    read <- function(path) paste(readLines(path, encoding = "UTF-8"), collapse = "\n")
    expect_match(read(output$dl_report), "<th class=\"num\">Standard error</th>", fixed = TRUE)
    expect_match(read(output$dl_methods_md), "The standard error of each EVPPI", fixed = TRUE)
    session$setInputs(evppi_se = FALSE)
    expect_null(psa_evppi()$se)
  })
})

test_that("server shows the value of information for a population", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  skip_if_not_installed("jsonlite")
  m <- pex_example("hiv")
  m$settings$wtp <- 6000
  shiny::testServer(.pex_server(m), {
    session$flushReact()
    expect_equal(voi_population(), 1)
    session$setInputs(voi_people = 1000, voi_years = 10, voi_discount = NA)
    expect_equal(voi_population(), pex_population(1000, 10, 0.06))
    expect_match(output$voi_note$html, "7,802 people", fixed = TRUE)
    session$setInputs(voi_years = 0)
    expect_equal(voi_population(), 1)
    expect_match(output$voi_note$html, "per person", fixed = TRUE)
    session$setInputs(voi_years = 10, voi_discount = 3.5)
    expect_equal(voi_population(), pex_population(1000, 10, 0.035))
    session$setInputs(psa_n = 200, psa_seed = 1, run_psa = 1)
    evpi <- pex_evpi(psa(), 6000)$evpi
    expect_gt(evpi, 0)
    expect_match(output$voi_note$html, .pex_fmt(evpi * voi_population(), 0), fixed = TRUE)
    expect_equal(voi_evppi()$evppi, psa_evppi()$evppi * voi_population())
    html <- paste(readLines(output$dl_report, encoding = "UTF-8"), collapse = "\n")
    expect_match(html, "for a population of 8,608 people", fixed = TRUE)
  })
})

test_that("the population of a scenario's PSA is discounted at the scenario's rate for costs", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  skip_if_not_installed("jsonlite")
  shiny::testServer(.pex_server(pex_example("hiv")), {
    session$flushReact()
    session$setInputs(voi_people = 1000, voi_years = 10, voi_discount = NA)
    expect_equal(voi_population(), pex_population(1000, 10, 0.06))
    session$setInputs(psa_n = 20, psa_seed = 1, psa_scenario = "Discount rates 3.5%", run_psa = 1)
    expect_equal(voi_population(), pex_population(1000, 10, 0.035))
    expect_match(output$voi_note$html, "discounted at 3.5% a year, the scenario's rate for costs",
                 fixed = TRUE)
    session$setInputs(voi_discount = 5)
    expect_equal(voi_population(), pex_population(1000, 10, 0.05))
    session$setInputs(voi_discount = NA, psa_scenario = "", run_psa = 2)
    expect_equal(voi_population(), pex_population(1000, 10, 0.06))
    expect_match(output$voi_note$html, "discounted at 6% a year, the model's rate for costs",
                 fixed = TRUE)
  })
})

test_that(".pex_evsi_choices lists the parameters each study can inform", {
  psa <- list(params = cbind(p = c(0.1, 0.2), c = c(500, 500), u = c(0.5, 1), r = c(-1, 2)))
  expect_identical(.pex_evsi_choices(psa, "binary"), c("p", "u"))
  expect_identical(.pex_evsi_choices(psa, "trial_binary"), c("p", "u"))
  expect_identical(.pex_evsi_choices(psa, "normal_known"), c("p", "u", "r"))
  expect_identical(.pex_evsi_choices(list(params = cbind(c = c(1, 1))), "normal_known"),
                   character(0))
})

test_that("server estimates the value of a study from the PSA shown", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  skip_if_not_installed("jsonlite")
  expect_true(all(c("evsi_design", "evsi_parameter", "evsi_parameter2", "evsi_sd", "evsi_n",
                    "run_evsi", "evsi_note", "psa_evsi", "evsi_table") %in% unlist(.pex_ui())))
  m <- pex_example("thr")
  m$settings$wtp <- 2200
  shiny::testServer(.pex_server(m), {
    session$flushReact()
    sent <- list()
    session$sendInputMessage <- function(inputId, message) sent[[inputId]] <<- message
    session$setInputs(evsi_design = "normal_known", evsi_sd = 0.2, evsi_n = "10, 100",
                      run_evsi = 1)
    expect_null(evsi_res())
    session$setInputs(psa_n = 200, psa_seed = 1, run_psa = 1)
    expect_match(sent$evsi_parameter$options, "c_revisionTHR", fixed = TRUE)
    expect_identical(sent$evsi_parameter$value, "omrPTHR")
    expect_identical(sent$evsi_parameter2$value, "omrRTHR")
    session$setInputs(evsi_parameter = "u_successP", run_evsi = 2)
    ref <- pex_evsi(psa(), "u_successP", "normal_known", n = c(10, 100), sd = 0.2)
    expect_identical(evsi_current(), ref)
    expect_match(output$evsi_note$html,
                 paste("EVSI at GBP 2,200 per QALY of a study of the mean of measurements of",
                       "'u_successP'"), fixed = TRUE)
    expect_match(output$evsi_table, .pex_fmt(ref$evsi[2], 2), fixed = TRUE)
    session$setInputs(voi_people = 1000, voi_years = 10, voi_discount = NA)
    expect_match(output$evsi_table, "Population EVSI", fixed = TRUE)
    expect_match(output$evsi_table, .pex_fmt(ref$evsi[2] * voi_population(), 0), fixed = TRUE)
    html <- paste(readLines(output$dl_report, encoding = "UTF-8"), collapse = "\n")
    expect_match(html, "<h3>Value of a study</h3>", fixed = TRUE)
    session$setInputs(evsi_n = "1,000", run_evsi = 3)
    expect_identical(evsi_current(), ref)
    session$setInputs(evsi_design = "binary")
    expect_false(grepl("c_revisionTHR", sent$evsi_parameter$options, fixed = TRUE))
    expect_identical(sent$evsi_parameter$value, "u_successP")
    session$setInputs(psa_seed = 2, run_psa = 2)
    expect_null(evsi_current())
    expect_error(output$psa_evsi, "Press Estimate.", fixed = TRUE)
    html <- paste(readLines(output$dl_report, encoding = "UTF-8"), collapse = "\n")
    expect_false(grepl("Value of a study", html, fixed = TRUE))
  })
})

test_that("server weighs the value of a study against its costs", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  skip_if_not_installed("jsonlite")
  expect_true(all(c("enbs_setup", "enbs_per_person", "enbs_note", "psa_enbs", "enbs_table") %in%
                    unlist(.pex_ui())))
  m <- pex_example("thr")
  m$settings$wtp <- 2200
  shiny::testServer(.pex_server(m), {
    session$flushReact()
    expect_error(output$psa_enbs, "Press Run PSA.", fixed = TRUE)
    session$setInputs(psa_n = 200, psa_seed = 1, run_psa = 1)
    expect_error(output$psa_enbs, "Estimate the value of a study first (Value of a study).",
                 fixed = TRUE)
    session$setInputs(evsi_design = "normal_known", evsi_parameter = "u_successP",
                      evsi_sd = 0.2, evsi_n = "10, 100", run_evsi = 1)
    expect_error(output$psa_enbs,
                 paste("Give the people treated a year under Value of information: a study's",
                       "cost is weighed against its value for everyone the decision affects."),
                 fixed = TRUE)
    session$setInputs(voi_people = 0, voi_years = 10, voi_discount = NA)
    expect_error(output$psa_enbs,
                 paste("With a population of 0 under Value of information, no study is worth",
                       "more than its cost."), fixed = TRUE)
    session$setInputs(voi_people = 1000)
    expect_error(output$psa_enbs, "Give the study's costs: to set it up and per person.",
                 fixed = TRUE)
    session$setInputs(enbs_setup = 5000, enbs_per_person = -1)
    expect_error(output$psa_enbs, "The costs must be 0 or more.", fixed = TRUE)
    session$setInputs(enbs_per_person = 12.5)
    ref <- pex_enbs(evsi_current(), 5000, 12.5, population = voi_population())
    expect_identical(enbs_state()$res, ref)
    expect_match(output$enbs_note$html, "It costs GBP 5,000 to set up and GBP 12.50 per person.",
                 fixed = TRUE)
    expect_match(output$enbs_table, "Study cost", fixed = TRUE)
    expect_match(output$enbs_table, .pex_fmt(ref$enbs[2], 0), fixed = TRUE)
    html <- paste(readLines(output$dl_report, encoding = "UTF-8"), collapse = "\n")
    expect_match(html, "<h3>Net benefit of a study</h3>", fixed = TRUE)
    md <- paste(readLines(output$dl_methods_md, encoding = "UTF-8"), collapse = "\n")
    expect_match(md, "Table: Costs of the studies", fixed = TRUE)
    session$setInputs(psa_seed = 2, run_psa = 2)
    expect_error(output$psa_enbs, "Estimate the value of a study first (Value of a study).",
                 fixed = TRUE)
    html <- paste(readLines(output$dl_report, encoding = "UTF-8"), collapse = "\n")
    expect_false(grepl("Net benefit of", html, fixed = TRUE))
  })
})

test_that("server gives the standard errors of a study's values when asked", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  skip_if_not_installed("jsonlite")
  expect_true("evsi_se" %in% unlist(.pex_ui()))
  m <- pex_example("thr")
  m$settings$wtp <- 2200
  shiny::testServer(.pex_server(m), {
    session$flushReact()
    session$setInputs(psa_n = 200, psa_seed = 1, run_psa = 1)
    session$setInputs(evsi_design = "normal_known", evsi_parameter = "u_successP",
                      evsi_sd = 0.2, evsi_n = "10, 100", evsi_se = TRUE, run_evsi = 1)
    ref <- pex_evsi(psa(), "u_successP", "normal_known", n = c(10, 100), sd = 0.2, se = TRUE)
    expect_identical(evsi_current(), ref)
    expect_match(output$evsi_table, "Standard error", fixed = TRUE)
    expect_match(output$evsi_note$html, "The band around the line spans 1.96 standard errors",
                 fixed = TRUE)
    session$setInputs(voi_people = 1000, voi_years = 10, voi_discount = NA, enbs_setup = 5000,
                      enbs_per_person = 12.5)
    expect_match(output$enbs_table, "Standard error", fixed = TRUE)
    expect_match(output$enbs_note$html, "The band around the ENBS spans 1.96 standard errors",
                 fixed = TRUE)
    session$setInputs(evsi_se = FALSE)
    expect_identical(evsi_current(), ref)
    session$setInputs(run_evsi = 2)
    expect_null(evsi_current()$se)
  })
})

test_that("server takes the 95% intervals of a study's costs", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  skip_if_not_installed("jsonlite")
  boxes <- c("enbs_setup_low", "enbs_setup_high", "enbs_per_person_low", "enbs_per_person_high")
  expect_true(all(boxes %in% unlist(.pex_ui())))
  m <- pex_example("thr")
  m$settings$wtp <- 2200
  shiny::testServer(.pex_server(m), {
    session$flushReact()
    session$setInputs(psa_n = 200, psa_seed = 1, run_psa = 1)
    session$setInputs(evsi_design = "normal_known", evsi_parameter = "u_successP",
                      evsi_sd = 0.2, evsi_n = "10, 100", run_evsi = 1)
    session$setInputs(voi_people = 1000, voi_years = 10, voi_discount = NA, enbs_setup = 5000,
                      enbs_per_person = 12.5, enbs_setup_low = 4000)
    expect_error(output$psa_enbs,
                 "Give both ends of the 95% interval of the setup cost, or neither.", fixed = TRUE)
    session$setInputs(enbs_setup_high = 4500)
    expect_error(output$psa_enbs,
                 paste("The 95% interval of the setup cost must run from a cost of 0 or more to",
                       "one at least as high, and hold the setup cost."), fixed = TRUE)
    session$setInputs(enbs_setup_low = -1, enbs_setup_high = 7000)
    expect_error(output$psa_enbs, "The 95% interval of the setup cost must run", fixed = TRUE)
    session$setInputs(enbs_setup_low = 4000, enbs_per_person_high = 20)
    expect_error(output$psa_enbs,
                 "Give both ends of the 95% interval of the cost per person, or neither.",
                 fixed = TRUE)
    session$setInputs(enbs_per_person_low = 25)
    expect_error(output$psa_enbs,
                 paste("The 95% interval of the cost per person must run from a cost of 0 or",
                       "more to one at least as high, and hold the cost per person."),
                 fixed = TRUE)
    session$setInputs(enbs_per_person_low = 10)
    ref <- pex_enbs(evsi_current(), 5000, 12.5, population = voi_population(),
                    setup_cost_range = c(4000, 7000), cost_per_person_range = c(10, 20))
    expect_identical(enbs_state()$res, ref)
    note <- output$enbs_note$html
    expect_match(note, paste("It costs GBP 5,000 (95% interval GBP 4,000 to GBP 7,000) to set up",
                             "and GBP 12.50 (95% interval GBP 10 to GBP 20) per person."),
                 fixed = TRUE)
    expect_match(note, "The probability that a study of", fixed = TRUE)
    expect_match(note, paste("The bands span 1.96 standard deviations either side of the cost",
                             "and of the ENBS"), fixed = TRUE)
    expect_match(output$enbs_table, "Probability worth its cost", fixed = TRUE)
    expect_match(output$enbs_table, "Standard deviation of the ENBS", fixed = TRUE)
    html <- paste(readLines(output$dl_report, encoding = "UTF-8"), collapse = "\n")
    expect_match(html, "(95% interval GBP 4,000 to GBP 7,000)", fixed = TRUE)
    md <- paste(readLines(output$dl_methods_md, encoding = "UTF-8"), collapse = "\n")
    expect_match(md, "| GBP 4,000 to GBP 7,000 | GBP 10 to GBP 20 |", fixed = TRUE)
    session$setInputs(enbs_setup_low = NA, enbs_setup_high = NA, enbs_per_person_low = NA,
                      enbs_per_person_high = NA)
    expect_identical(enbs_state()$res,
                     pex_enbs(evsi_current(), 5000, 12.5, population = voi_population()))
  })
})

test_that("server shows the convergence of the PSA", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  skip_if_not_installed("jsonlite")
  shiny::testServer(.pex_server(pex_example("hiv")), {
    session$flushReact()
    session$setInputs(psa_n = 200, psa_seed = 1, run_psa = 1)
    conv <- psa_conv()
    expect_equal(nrow(conv), 200)
    note <- output$psa_conv_note$html
    expect_match(note, "Combination", fixed = TRUE)
    expect_match(note, .pex_money(conv$inmb[200], "GBP"), fixed = TRUE)
  })
})

test_that("server shows the results by time horizon", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  skip_if_not_installed("jsonlite")
  shiny::testServer(.pex_server(pex_example("hiv")), {
    session$flushReact()
    h <- res_horizon()
    expect_equal(nrow(h), 40)
    expect_match(output$res_horizon_note$html, .pex_horizon_sentence(h, "GBP"), fixed = TRUE)
  })
})

test_that("server shows the results by health state", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  skip_if_not_installed("jsonlite")
  shiny::testServer(.pex_server(pex_example("hiv")), {
    session$flushReact()
    s <- base_run()$results$summary
    session$setInputs(res_state_outcome = "qaly", res_state_discounted = TRUE)
    expect_match(output$res_by_state, .pex_fmt(s$qaly[2], 3), fixed = TRUE)
    session$setInputs(res_state_outcome = "cost", res_state_discounted = FALSE)
    expect_match(output$res_by_state, .pex_fmt(s$cost_undisc[2], 0), fixed = TRUE)
  })
})

test_that("the app shows the survival curves on the results and curves pages", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  ui <- .pex_ui()
  expect_true(all(c("res_survival", "res_survival_table", "cv_plot") %in% unlist(ui)))
  expect_match(as.character(ui), "Cohort trace", fixed = TRUE)
  expect_false(grepl("Markov trace", as.character(ui), fixed = TRUE))
})

test_that("server shows the medians and means of the survival curves", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  skip_if_not_installed("jsonlite")
  shiny::testServer(.pex_server(pex_example("cancer_psm")), {
    session$flushReact()
    s <- pex_survival_summary(base_run()$results)
    expect_match(output$res_survival_table, "Progression-free", fixed = TRUE)
    expect_match(output$res_survival_table, .pex_fmt(s$median[4], 2), fixed = TRUE)
    expect_match(output$res_survival_table, .pex_fmt(s$mean[3], 2), fixed = TRUE)
  })
})

test_that("the confidence interval note gives the standard error and its interval", {
  rr <- list(name = "rr", value = 0.509, dist = "lognormal")
  x <- .pex_ci_note(rr, 0.365, 0.710, 0.95)
  expect_equal(x$se, pex_se_from_ci(0.365, 0.710, "lognormal"))
  expect_match(x$text, "on the log scale: 0.1697", fixed = TRUE)
  expect_match(x$text, "median 0.509 has a 95% interval of 0.365 to 0.71.", fixed = TRUE)
  wide <- .pex_ci_note(list(name = "p", value = 0.05, dist = "beta"), 0.01, 0.9, 0.95)
  expect_match(wide$text, "too large for a beta distribution", fixed = TRUE)
  expect_true(is.na(wide$se))
  fixed <- .pex_ci_note(list(name = "c", value = 100, dist = "fixed"), 50, 150, 0.95)
  expect_true(is.na(fixed$se))
  expect_match(fixed$text, "normal, beta, gamma or lognormal", fixed = TRUE)
  outside <- .pex_ci_note(list(name = "c", value = 100, dist = "gamma"), 150, 250, 0.95)
  expect_match(outside$text, "outside the interval", fixed = TRUE)
  bad <- .pex_ci_note(rr, 0.7, 0.3, 0.95)
  expect_true(is.na(bad$se))
})

test_that("the confidence interval note fits a gamma or beta to both limits when asked", {
  par <- list(name = "c_drug", value = 2756, dist = "gamma")
  fit <- .pex_ci_note(par, 1500, 4500, 0.95, "fit")
  width <- .pex_ci_note(par, 1500, 4500, 0.95, "width")
  expect_equal(fit$se, pex_se_from_ci(1500, 4500, "gamma", value = 2756))
  expect_equal(width$se, pex_se_from_ci(1500, 4500, "gamma"))
  expect_match(fit$text, "^Standard error fitted to both limits: 776\\..*width alone: 765\\.3\\.")
  expect_match(width$text, "^Standard error: 765\\.3\\..*fitted to both limits: 776\\.")
  noted <- "Drug cost; 95% CI 1500 to 4500, standard error fitted to both limits"
  expect_identical(.pex_ci_description("Drug cost", 1500, 4500, 0.95, "gamma", "fit"), noted)
  expect_identical(.pex_ci_description(noted, 1500, 4500, 0.95, "gamma", "fit"), noted)
  expect_identical(.pex_ci_description(NA, 0.365, 0.71, 0.95, "lognormal", "fit"),
                   "95% CI 0.365 to 0.71")
})

test_that("server sets a standard error from a confidence interval", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  skip_if_not_installed("jsonlite")
  shiny::testServer(.pex_server(pex_example("hiv")), {
    session$flushReact()
    session$setInputs(ci_param = "rr_comb", ci_lower = 0.3, ci_upper = 0.8, ci_level = 95,
                      ci_dsa = TRUE)
    expect_match(output$ci_note$html, "on the log scale", fixed = TRUE)
    session$setInputs(ci_apply = 1)
    p <- model()$parameters
    j <- match("rr_comb", p$name)
    expect_equal(p$se[j], pex_se_from_ci(0.3, 0.8, "lognormal"))
    expect_equal(c(p$dsa_low[j], p$dsa_high[j]), c(0.3, 0.8))
    before <- model()
    session$setInputs(ci_param = "c_zido", ci_lower = 2000, ci_upper = 2500, ci_apply = 2)
    expect_identical(model(), before)
    session$setInputs(ci_param = character(0), ci_apply = 3)
    expect_identical(model(), before)
  })
})

test_that("the report download holds the analyses that are up to date", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  skip_if_not_installed("jsonlite")
  m <- pex_add_scenarios(pex_example("hiv"), data.frame(
    scenario = "No discounting", input = c("discount_costs", "discount_effects"),
    value = "0"))
  shiny::testServer(.pex_server(m), {
    session$flushReact()
    session$setInputs(run_dsa = 1)
    session$setInputs(scen_intervention = "Combination", scen_outcome = "inmb", run_scen = 1)
    html <- paste(readLines(output$dl_report, encoding = "UTF-8"), collapse = "\n")
    expect_match(html, ">One-way sensitivity analysis</h2>", fixed = TRUE)
    expect_match(html, ">Scenario analysis</h2>", fixed = TRUE)
    session$setInputs(set_name = "Changed name")
    html <- paste(readLines(output$dl_report, encoding = "UTF-8"), collapse = "\n")
    expect_match(html, "Changed name", fixed = TRUE)
    expect_false(grepl("One-way sensitivity analysis", html, fixed = TRUE))
  })
})

test_that("run_pexeasy explains a missing shiny installation", {
  skip_if(requireNamespace("shiny", quietly = TRUE))
  expect_error(run_pexeasy(), "shiny")
})

test_that(".pex_parse_patients reads numbers of patients and refuses thousands separators", {
  expect_identical(.pex_parse_patients("", 500L), 500L)
  expect_identical(.pex_parse_patients(" 100, 500;1000  2000 ", 500L), c(100, 500, 1000, 2000))
  expect_error(.pex_parse_patients("1,000", 500L), "1000, not 1,000", fixed = TRUE)
  expect_error(.pex_parse_patients("100 many", 500L), "\"many\" is not a number", fixed = TRUE)
})

test_that(".pex_parse_patients reads the numbers of people of a study", {
  expect_identical(.pex_parse_patients("", c(10, 25), "people", 1e6), c(10, 25))
  expect_identical(.pex_parse_patients("10 100, 1000000", 1, "people", 1e6), c(10, 100, 1e6))
  expect_error(.pex_parse_patients("1,000", 1, "people", 1e6),
               "Numbers of people: write whole numbers without separators", fixed = TRUE)
  expect_error(.pex_parse_patients("2000000", 1, "people", 1e6),
               "Numbers of people: each must be a whole number from 1 to 1,000,000.",
               fixed = TRUE)
  expect_error(.pex_parse_patients("0", 1, "people", 1e6), "from 1 to 1,000,000", fixed = TRUE)
})

test_that(".pex_parse_patients refuses text that R alone reads as a number", {
  expect_error(.pex_parse_patients("100 0x10", 1, "people", 1e6),
               "Numbers of people: \"0x10\" is not a number.", fixed = TRUE)
  expect_error(.pex_parse_patients("1e", 1, "people", 1e6),
               "Numbers of people: \"1e\" is not a number.", fixed = TRUE)
})

test_that(".pex_parse_patients refuses text of separators only, and repeated runs say so", {
  for (text in c(",", " ; , ", ",;")) {
    expect_error(.pex_parse_patients(text, 500L),
                 "Numbers of patients: write at least one number, or leave the box blank.",
                 fixed = TRUE)
  }
  expect_error(.pex_parse_patients(",", 1, "people", 1e6),
               "Numbers of people: write at least one number, or leave the box blank.",
               fixed = TRUE)
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  skip_if_not_installed("jsonlite")
  shiny::testServer(.pex_server(app_ssd(20L)), {
    session$flushReact()
    session$setInputs(rep_n = 2, rep_patients = ",", run_rep = 1)
    expect_null(rep_res())
    session$setInputs(rep_patients = "10", run_rep = 2)
    expect_identical(rep_res()$res$patients, 10L)
  })
})

test_that("server makes repeated runs of a simulation and puts them in the report", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  skip_if_not_installed("jsonlite")
  expect_true(all(c("rep_n", "rep_patients", "run_rep", "res_rep_table", "rep_outcome",
                    "rep_strategy", "res_rep_plot") %in% unlist(.pex_ui())))
  shiny::testServer(.pex_server(app_ssd(20L)), {
    session$flushReact()
    session$setInputs(rep_n = 2, rep_patients = "10 20", run_rep = 1)
    r <- rep_res()$res
    expect_s3_class(r, "pex_replicate")
    expect_identical(r$patients, c(10L, 20L))
    expect_equal(r$runs, pex_replicate(model(), n = 2, patients = c(10, 20))$runs)
    expect_match(output$res_rep_table, "CV (%)", fixed = TRUE)
    session$setInputs(rep_outcome = "cost", rep_strategy = "noint")
    expect_false(is.null(output$res_rep_plot))
    session$setInputs(rep_patients = "1,000", run_rep = 2)
    expect_identical(rep_res()$res, r)
    html <- paste(readLines(output$dl_report, warn = FALSE), collapse = "\n")
    expect_match(html, "<h2>Monte Carlo error</h2>", fixed = TRUE)
  })
})

test_that("the desktop app's simulation cards offer several cores, and the web version's do not", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  ui <- as.character(.pex_ui())
  expect_match(ui, "id=\"psa_cores\"", fixed = TRUE)
  expect_match(ui, "id=\"rep_cores\"", fixed = TRUE)
  shiny::testServer(.pex_server(pex_example("hiv")), {
    session$flushReact()
    session$setInputs(psa_cores = 1000, psa_n = 20, psa_seed = 1, run_psa = 1)
    expect_s3_class(psa_res()$res, "pex_psa")
  })
  shiny::testServer(.pex_server(app_ssd(20L)), {
    session$flushReact()
    session$setInputs(rep_cores = 1, rep_n = 2, rep_patients = "10", run_rep = 1)
    expect_s3_class(rep_res()$res, "pex_replicate")
    session$setInputs(rep_cores = 0, rep_patients = "20", run_rep = 2)
    expect_identical(rep_res()$res$patients, 10L)
  })
  old <- options(pexeasy.web = TRUE)
  on.exit(options(old))
  ui <- as.character(.pex_ui())
  expect_false(grepl("psa_cores", ui, fixed = TRUE))
  expect_false(grepl("rep_cores", ui, fixed = TRUE))
})

test_that("Start lists the colon cancer examples in both versions", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  ui <- as.character(.pex_ui())
  expect_match(ui, "value=\"colon_sim\"", fixed = TRUE)
  expect_match(ui, "value=\"colon_cycles_sim\"", fixed = TRUE)
  old <- options(pexeasy.web = TRUE)
  on.exit(options(old))
  expect_match(as.character(.pex_ui()), "colon_sim", fixed = TRUE)
})

test_that("the patient data panel sets how the simulated patients take its rows", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  ui <- as.character(.pex_ui())
  expect_match(ui, "id=\"set_patient_rows\"", fixed = TRUE)
  expect_match(ui, "id=\"set_patient_weight\"", fixed = TRUE)
  m <- pex_example("ipd_sim")
  m$patient_data <- rbind(m$patient_data, data.frame(patient = 1:500, variable = "wt", value = 1))
  expect_identical(.pex_weight_choices(m$patient_data),
                   c("Equal weights" = "", SEX = "SEX", AGE = "AGE", wt = "wt"))
  shiny::testServer(.pex_server(m), {
    session$flushReact()
    session$setInputs(set_patient_rows = "with_replacement")
    expect_identical(model()$settings$patient_rows, "with_replacement")
    session$setInputs(set_patient_weight = "wt")
    expect_identical(model()$settings$patient_weight, "wt")
    session$setInputs(set_patient_weight = "")
    expect_identical(model()$settings$patient_weight, NA_character_)
  })
})

test_that("the results of a simulation plot its patients in each health state", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  html <- as.character(.pex_ui())
  expect_match(html, "res_state_trace_strategy", fixed = TRUE)
  expect_match(html, "Patients in each health state", fixed = TRUE)
})

test_that("the results of a simulation give each year's results", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  m <- pex_example("thr_sim")
  m$settings$patients <- 50L
  shiny::testServer(.pex_server(m), {
    session$flushReact()
    session$setInputs(run_sim = 1, res_years_strategy = "NP1", res_state_trace_strategy = "NP1")
    expect_match(output$res_years, "Discounted QALYs", fixed = TRUE)
    expect_match(output$res_years, "Dead", fixed = TRUE)
    expect_true(is.list(output$res_state_trace))
  })
})

test_that("the simulation settings choose the item that holds each patient's health state", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  expect_match(as.character(.pex_ui()), "id=\"set_state_item\"", fixed = TRUE)
  m <- pex_example("thr_sim")
  ch <- .pex_state_item_choices(m)
  expect_identical(ch[[1L]], "")
  expect_true("state" %in% ch)
  expect_false(any(c(m$outcomes$variable, m$items$name[m$items$level == "run"]) %in% ch))
  expect_identical(tail(.pex_state_item_choices(m, "gone"), 1L), c(gone = "gone"))
  shiny::testServer(.pex_server(m), {
    session$flushReact()
    session$setInputs(set_state_item = "state")
    expect_identical(model()$settings$state_item, "state")
    session$setInputs(set_state_item = "")
    expect_identical(model()$settings$state_item, NA_character_)
  })
})

test_that("the weights of a draw leave out rows without a variable and keep a weight that is not one", {
  pd <- data.frame(patient = c(1, 2, 1), variable = c("age", "age", ""), value = c(50, 60, 1))
  expect_identical(.pex_weight_choices(pd), c("Equal weights" = "", age = "age"))
  expect_identical(.pex_weight_choices(pd, "gone"),
                   c("Equal weights" = "", age = "age", gone = "gone"))
})

test_that("server draws what each event changes in the strategy chosen", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  skip_if_not_installed("jsonlite")
  expect_true(all(c("rx_strategy", "event_diagram", "event_table") %in% unlist(.pex_ui())))
  labels <- \(html) lengths(regmatches(html, gregexpr("changes time</text>", html, fixed = TRUE)))
  shiny::testServer(.pex_server(pex_example("ipd_sim")), {
    session$flushReact()
    session$setInputs(rx_strategy = "int")
    expect_identical(labels(output$event_diagram$html), 2L)
    expect_match(output$event_table, "Changes the time of", fixed = TRUE)
    expect_match(output$event_table, "<td> TxDisc </td>", fixed = TRUE)
    session$setInputs(rx_strategy = "ref")
    expect_identical(labels(output$event_diagram$html), 1L)
  })
})

test_that("the app shows a diagram between 80% and 125% of its size", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  svg <- pex_diagram_svg(pex_example("thr"))
  w <- as.numeric(sub("^<svg[^>]* width=\"([0-9.]+)\".*$", "\\1", svg))
  html <- as.character(.pex_diagram_html(svg))
  expect_match(html, paste0("class=\"pex-diagram-box\" style=\"min-width:", round(0.8 * w),
                            "px;max-width:", round(1.25 * w), "px\""), fixed = TRUE)
  expect_match(html, svg, fixed = TRUE)
  plain <- "<svg xmlns=\"http://www.w3.org/2000/svg\" viewBox=\"0 0 10 10\"></svg>"
  expect_identical(as.character(.pex_diagram_html(plain)), plain)
  shiny::testServer(.pex_server(pex_example("thr")), {
    session$flushReact()
    expect_match(output$diagram$html, "class=\"pex-diagram-box\"", fixed = TRUE)
  })
})

test_that("the app lists the resources, the constrained setting and the example", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  expect_true(all(c("grid_resources", "set_constrained") %in% unlist(.pex_ui())))
  ui <- as.character(.pex_ui())
  expect_match(ui, "value=\"beds_sim\"", fixed = TRUE)
  for (f in c("seize(r)", "n_free(r)", "queue_time(r)", "shared_add(s, x)")) {
    expect_match(ui, f, fixed = TRUE)
  }
  old <- options(pexeasy.web = TRUE)
  on.exit(options(old))
  expect_match(as.character(.pex_ui()), "beds_sim", fixed = TRUE)
})

test_that("Start lists the Scottish CVD example in both versions", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  ui <- as.character(.pex_ui())
  expect_match(ui, "value=\"scotcvd_sim\"", fixed = TRUE)
  expect_match(ui, "vectorized", fixed = TRUE)
  old <- options(pexeasy.web = TRUE)
  on.exit(options(old))
  expect_match(as.character(.pex_ui()), "scotcvd_sim", fixed = TRUE)
})

test_that("Start lists the example of exacerbations in both versions", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  expect_match(as.character(.pex_ui()), "value=\"exacerbations\"", fixed = TRUE)
  old <- options(pexeasy.web = TRUE)
  on.exit(options(old))
  expect_match(as.character(.pex_ui()), "value=\"exacerbations\"", fixed = TRUE)
})

test_that("server sets each event's own random numbers (D397)", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  skip_if_not_installed("jsonlite")
  expect_match(as.character(.pex_ui()), "id=\"set_event_streams\"", fixed = TRUE)
  m <- pex_example("thr_sim")
  m$settings$patients <- 20L
  shiny::testServer(.pex_server(m), {
    session$flushReact()
    session$setInputs(set_event_streams = TRUE)
    expect_true(model()$settings$event_streams)
    session$setInputs(undo = 1)
    expect_false(isTRUE(model()$settings$event_streams))
  })
})

test_that("server sets whether the patients share the resources and renames a resource", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  skip_if_not_installed("jsonlite")
  m <- pex_example("beds_sim")
  m$settings$patients <- 30L
  shiny::testServer(.pex_server(m), {
    session$flushReact()
    session$setInputs(run_sim = 1)
    expect_true(base_run()$ran)
    session$setInputs(set_constrained = FALSE)
    expect_false(model()$settings$constrained)
    expect_true(base_run()$stale)
    session$setInputs(undo = 1)
    expect_true(model()$settings$constrained)
    expect_true(base_run()$ran)
    g <- .pex_grid_get(model(), "resources")
    rows <- g$rows
    rows$name[1] <- "wards"
    session$setInputs(grid_resources = as.character(jsonlite::toJSON(
      list(rows = rows, context = g$context, nonce = 1), auto_unbox = TRUE, digits = NA)))
    expect_equal(model()$resources$name, c("wards", "shared_accumulator"))
    expect_equal(model()$reactions$target[18], "wards")
    expect_equal(model()$reactions$expression[8], "seize(wards)")
    expect_true(base_run()$stale)
  })
})

test_that("the app offers decision trees, their steps and their paths in both versions", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  m <- pex_example("migraine_tree")
  old <- options(pexeasy.web = FALSE)
  on.exit(options(old))
  for (web in c(FALSE, TRUE)) {
    options(pexeasy.web = web)
    ui <- .pex_ui()
    html <- as.character(ui)
    for (x in c("value=\"decision_tree\"", "value=\"migraine_tree\"", "data-value=\"tree\"",
                "data-value=\"probabilities\"", "3. Tree", "6. Probabilities",
                "7. Costs and effects", "7. Costs and utilities", "In a decision tree",
                .pex_paths_note)) {
      expect_match(html, x, fixed = TRUE)
    }
    expect_true(all(c("grid_nodes", "tree_strategy", "tree_diagram", "np_strategy",
                      "grid_node_probabilities", "np_diagram", "nv_strategy", "grid_node_payoffs",
                      "res_paths_strategy", "res_paths") %in% unlist(ui)))
    expect_s3_class(pexeasy_app(m), "shiny.appobj")
  }
})

test_that("the parts of the app that need time or states are shown for models with cycles", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  panels <- list()
  walk <- function(x) {
    if (inherits(x, "shiny.tag")) {
      cond <- shiny::tagGetAttribute(x, "data-display-if")
      if (!is.null(cond)) panels[[length(panels) + 1L]] <<- c(cond, as.character(x))
      lapply(x$children, walk)
    } else if (is.list(x)) {
      lapply(x, walk)
    }
  }
  walk(.pex_ui())
  inside <- function(cond, text) {
    any(vapply(panels, \(p) p[1] == cond && grepl(text, p[2], fixed = TRUE), logical(1)))
  }
  cycles <- "input.set_type == 'markov' || input.set_type == 'psm'"
  tree <- "input.set_type == 'decision_tree'"
  not_tree <- "input.set_type != 'decision_tree'"
  for (id in c("set_cycle_length", "set_horizon", "set_correction", "set_discount_timing",
               "grid_state_values", "grid_entry_values", "grid_start_values", "res_trace",
               "res_cycles")) {
    expect_true(inside(cycles, paste0("id=\"", id, "\"")), label = id)
  }
  for (id in c("set_disc_costs", "set_disc_effects", "res_survival", "res_horizon",
               "res_by_state", "grid_calibration_targets")) {
    expect_true(inside(not_tree, paste0("id=\"", id, "\"")), label = id)
  }
  for (id in c("nv_strategy", "grid_node_payoffs", "res_paths")) {
    expect_true(inside(tree, paste0("id=\"", id, "\"")), label = id)
  }
  expect_true(inside(tree, "7. Costs and effects"))
  expect_true(inside(cycles, "7. Costs and utilities"))
  expect_true(inside(tree, "Decision rule"))
  expect_true(inside(not_tree, "Discounting and decision rule"))
  expect_true(inside(cycles, "Each year's people follow the model from its start"))
  expect_true(inside(tree, "A decision tree has no time, so its costs count in the year"))
})

test_that(".pex_skeleton_tree builds the outline of a tree and explains answers it cannot use", {
  m <- .pex_skeleton_tree("Migraine", c("Attack", "Relief", "No relief"), c("Triptan", "Ergot"))
  expect_equal(m$type, "decision_tree")
  expect_equal(m$name, "Migraine")
  expect_equal(m$nodes$name, c("Attack", "Relief", "No relief"))
  expect_equal(m$nodes$parent, c("", "Attack", "Attack"))
  expect_equal(m$strategies$name, c("Triptan", "Ergot"))
  expect_equal(m$settings$comparator, "Triptan")
  nv <- m$node_values
  expect_setequal(nv$strategy, c("Triptan", "Ergot"))
  expect_equal(unique(paste(nv$node, nv$value, nv$expression)), "No relief probability C")
  expect_match(m$description, "3. Tree", fixed = TRUE)
  v <- pex_validate(m)
  expect_false(any(v$severity == "error"))
  expect_true(any(grepl("'Relief' has no probability", v$message, fixed = TRUE)))
  expect_equal(.pex_skeleton_tree(" ", c("A", "B"), "S")$name, "New tree")
  expect_error(.pex_skeleton_tree("T", "A", "S"), "at least two nodes")
  expect_error(.pex_skeleton_tree("T", c("A", "A"), "S"), "'A' is used more than once")
  expect_error(.pex_skeleton_tree("T", c("A", "B"), character(0)), "at least one strategy")
  expect_error(.pex_skeleton_tree("T", c("A", "B"), c("S", "S")), "'S' is used more than once")
})

test_that("server runs a tree and shows its summary, paths and diagrams", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  skip_if_not_installed("jsonlite")
  m <- pex_example("migraine_tree")
  ref <- pex_run(m)
  shiny::testServer(.pex_server(m), {
    session$flushReact()
    expect_equal(base_run()$results$summary, ref$summary)
    expect_match(output$res_summary, .pex_fmt(ref$summary$cost[1], 0), fixed = TRUE)
    expect_false(grepl("undiscounted", output$res_summary, fixed = TRUE))
    expect_match(output$res_paths, "0.4066", fixed = TRUE)
    session$setInputs(res_paths_strategy = "Caffeine-Ergotamine")
    expect_match(output$res_paths, "0.5713", fixed = TRUE)
    session$setInputs(tree_strategy = "Caffeine-Ergotamine", np_strategy = "Sumatriptan")
    expect_match(output$tree_diagram$html, "Decision tree for strategy Caffeine-Ergotamine",
                 fixed = TRUE)
    expect_match(output$np_diagram$html, "Decision tree for strategy Sumatriptan", fixed = TRUE)
  })
  shiny::testServer(.pex_server(pex_example("hiv")), {
    session$flushReact()
    expect_match(output$res_summary, "undiscounted", fixed = TRUE)
  })
})

test_that("server gives a tree's small QALYs enough decimals", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  skip_if_not_installed("jsonlite")
  shiny::testServer(.pex_server(pex_example("migraine_tree")), {
    session$flushReact()
    expect_match(output$status$html, "<td>0.00114</td>", fixed = TRUE)
    for (x in c("0.00114", "0.00055")) expect_match(output$res_summary, x, fixed = TRUE)
    expect_match(output$res_pairwise, "0.00059", fixed = TRUE)
    expect_match(output$res_incremental, "0.00059", fixed = TRUE)
    expect_match(output$res_text$html, "gives 0.00059 more QALYs", fixed = TRUE)
    session$setInputs(dsa_intervention = "Sumatriptan", dsa_outcome = "inc_qaly", run_dsa = 1)
    for (x in c("0.00029", "0.00089", "0.00059")) expect_match(output$dsa_table, x, fixed = TRUE)
  })
})

test_that("server applies edits of a tree's nodes, probabilities and values", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  skip_if_not_installed("jsonlite")
  send <- function(g, rows, nonce) {
    as.character(jsonlite::toJSON(list(rows = rows, context = g$context, nonce = nonce),
                                  auto_unbox = TRUE, digits = NA))
  }
  shiny::testServer(.pex_server(pex_example("migraine_tree")), {
    session$flushReact()
    cost <- base_run()$results$summary$cost
    sent <- list()
    session$sendInputMessage <- function(inputId, message) sent[[inputId]] <<- message
    session$setInputs(np_strategy = "Caffeine-Ergotamine")
    expect_equal(sent$grid_node_probabilities$context$strategy, "Caffeine-Ergotamine")
    g <- .pex_grid_get(model(), "node_probabilities", "Sumatriptan")
    rows <- g$rows
    rows[[g$context$keys]][1] <- "0.6"
    session$setInputs(grid_node_probabilities = send(g, rows, 1))
    nv <- model()$node_values
    expect_equal(nv$expression[nv$strategy == "Sumatriptan" & nv$node == "Relief" &
                                 nv$value == "probability"], "0.6")
    session$setInputs(nv_strategy = "Caffeine-Ergotamine")
    expect_equal(sent$grid_node_payoffs$context$strategy, "Caffeine-Ergotamine")
    g <- .pex_grid_get(model(), "node_payoffs", "Caffeine-Ergotamine")
    rows <- g$rows
    rows[[g$context$keys[1]]][1] <- "c_caffeine + 10"
    session$setInputs(grid_node_payoffs = send(g, rows, 2))
    expect_equal(base_run()$results$summary$cost[2], cost[2] + 10)

    sent <- list()
    g <- .pex_grid_get(model(), "nodes")
    rows <- g$rows
    rows$name[rows$name == "Emergency room"] <- "ER visit"
    session$setInputs(grid_nodes = send(g, rows, 3))
    expect_true("ER visit" %in% model()$node_values$node)
    expect_true(all(c("grid_nodes", "grid_node_probabilities", "grid_node_payoffs") %in%
                      names(sent)))
    sent <- list()
    g <- .pex_grid_get(model(), "nodes")
    rows <- g$rows
    rows$description[3] <- "No second attack"
    session$setInputs(grid_nodes = send(g, rows, 4))
    expect_equal(model()$nodes$description[3], "No second attack")
    expect_false("grid_nodes" %in% names(sent))
    g <- .pex_grid_get(model(), "nodes")
    rows <- rbind(g$rows, data.frame(.id = "", name = "Death", description = "",
                                     parent = "Hospitalisation", link = "", kind = ""))
    session$setInputs(grid_nodes = send(g, rows, 5))
    expect_equal(model()$nodes$name[10], "Death")
    expect_equal(model()$nodes$parent[10], "Hospitalisation")
  })
})

test_that("server numbers the rows it pushes to a grid and refuses edits of replaced rows", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  skip_if_not_installed("jsonlite")
  send <- function(rows, nonce, version = NULL) {
    x <- list(rows = rows, nonce = nonce, version = version)
    as.character(jsonlite::toJSON(x[lengths(x) > 0L], auto_unbox = TRUE, digits = NA))
  }
  shiny::testServer(.pex_server(pex_example("migraine_tree")), {
    session$flushReact()
    sent <- list()
    session$sendInputMessage <- \(inputId, message) sent[[inputId]] <<- message
    v <- versions$nodes
    rows <- .pex_grid_get(model(), "nodes")$rows
    rows$description[3] <- "No second attack"
    session$setInputs(grid_nodes = send(rows, 1, v))
    expect_equal(model()$nodes$description[3], "No second attack")
    session$setInputs(undo = 1)
    expect_equal(sent$grid_nodes$version, v + 1)
    sent <- list()
    rows <- .pex_grid_get(model(), "nodes")$rows
    rows$name[rows$name == "Emergency room"] <- "ER visit"
    session$setInputs(grid_nodes = send(rows, 7, v + 1))
    expect_identical(names(sent$grid_nodes), c("columns", "echo"))
    expect_equal(sent$grid_nodes$echo, 7)
    expect_identical(ids$nodes, stats::setNames(rows$name, rows$.id))
    expect_equal(versions$nodes, v + 1)
    before <- model()
    rows$description[1] <- "A migraine attack"
    session$setInputs(grid_nodes = send(rows, 8, v))
    expect_identical(model(), before)
    session$setInputs(grid_nodes = send(rows, 9))
    expect_equal(model()$nodes$description[1], "A migraine attack")
    rows$name[2] <- rows$name[1]
    session$setInputs(grid_nodes = send(rows, 10, v + 1))
    expect_equal(model()$nodes$description[1], "A migraine attack")
    expect_equal(sent$grid_nodes$version, v + 2)
    expect_equal(sent$grid_nodes$n, nrow(rows))
  })
})

test_that("server shows a tree's build steps when the model becomes a decision tree", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  shiny::testServer(.pex_server(pex_example("hiv")), {
    session$flushReact()
    shown <- list()
    session$sendChangeTabVisibility <- function(inputId, target, type) {
      shown[[target]] <<- type
    }
    states <- model()$states
    session$setInputs(set_type = "decision_tree")
    session$flushReact()
    expect_equal(model()$type, "decision_tree")
    expect_identical(model()$states, states)
    expect_equal(unlist(shown[c("tree", "probabilities", "values")]),
                 c(tree = "show", probabilities = "show", values = "show"))
    expect_equal(unname(unlist(shown[c("states", "transitions", "curves", "fit", "events",
                                       "items", "reactions")])), rep("hide", 7L))
    v <- pex_validate(model())
    expect_true(any(v$section == "Tree" & v$severity == "error"))
    session$setInputs(set_type = "markov")
    session$flushReact()
    expect_equal(unlist(shown[c("states", "transitions", "tree", "probabilities")]),
                 c(states = "show", transitions = "show", tree = "hide", probabilities = "hide"))
  })
})

test_that("server starts a new tree from the dialogue", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  shiny::testServer(.pex_server(pex_example("hiv")), {
    session$flushReact()
    dialog <- NULL
    session$sendModal <- function(type, message) if (type == "show") dialog <<- message$html
    sent <- list()
    session$sendInputMessage <- function(inputId, message) sent[[inputId]] <<- message
    session$setInputs(new_model = 1)
    expect_match(dialog, "value=\"decision_tree\"", fixed = TRUE)
    session$setInputs(nm_states = "Healthy\nSick\nDead")
    session$setInputs(nm_type = "decision_tree")
    expect_equal(sent$nm_states$value, "Treatment\nResponse\nNo response")
    expect_match(paste(unlist(sent$nm_states$label), collapse = ""), "Nodes, one per line",
                 fixed = TRUE)
    session$setInputs(nm_name = "Migraine", nm_states = "Attack",
                      nm_strategies = "Triptan\nErgot", nm_create = 1)
    expect_equal(model()$name, pex_example("hiv")$name)
    expect_match(nm_error(), "at least two nodes")
    session$setInputs(nm_states = "Attack\nRelief\nNo relief", nm_create = 2)
    expect_equal(model()$type, "decision_tree")
    expect_equal(model()$name, "Migraine")
    expect_equal(model()$nodes$name, c("Attack", "Relief", "No relief"))
    expect_equal(model()$strategies$name, c("Triptan", "Ergot"))
  })
})

test_that("plots of curves have a line under them that reads them at the pointer", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  html <- as.character(.pex_ui())
  ids <- c("res_trace", "cv_plot", "res_survival", "res_horizon", "th_plot", "psa_ceac",
           "psa_loss", "psa_evpi", "psa_evsi", "psa_enbs", "psa_conv", "fit_plot", "pc_plot")
  for (id in ids) {
    expect_match(html, paste0("data-hover-id=\"", id, "_hover\" data-hover-delay=\"100\" ",
                              "data-hover-delay-type=\"throttle\""), fixed = TRUE, label = id)
    expect_match(html, paste0("<div class=\"pex-readout shiny-text-output\" id=\"", id,
                              "_readout\"></div>"), fixed = TRUE, label = id)
  }
  expect_match(html, paste0("id=\"res_trace\" class=\"shiny-plot-output\" ",
                            "style=\"width:100%;height:380px;\""), fixed = TRUE)
})

test_that("server reads the cohort trace and the CEAC at the pointer", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  skip_if_not_installed("jsonlite")
  # The panels of a plot drawn as the test session draws it: 600 by 400 pixels.
  panels_of <- function(draw) {
    out <- new.env()
    shiny::plotPNG(function() out$panels <- .pex_record_readout(draw), width = 600, height = 400,
                   res = 96)
    out$panels
  }
  idle <- "Point at the plot to read its values."
  shiny::testServer(.pex_server(pex_example("hiv")), {
    session$flushReact()
    session$setInputs(res_trace_strategy = "Combination")
    expect_no_error(output$res_trace)
    expect_equal(output$res_trace_readout, idle)
    res <- base_run()$results
    panels <- panels_of(function() pex_plot_trace(res, "Combination"))
    at <- .pex_readout_position(panels[[1]], 10)
    session$setInputs(res_trace_hover = at)
    expect_equal(output$res_trace_readout, .pex_readout_text(panels, at))
    expect_match(output$res_trace_readout, "^At 10 years: ")
    session$setInputs(res_trace_hover = NULL)
    expect_equal(output$res_trace_readout, idle)
    session$setInputs(res_trace_strategy = "Nope")
    expect_error(output$res_trace, "Choose a strategy.", fixed = TRUE)
    expect_equal(output$res_trace_readout, "")

    session$setInputs(psa_n = 100, psa_seed = 1, run_psa = 1)
    expect_no_error(output$psa_ceac)
    ceac <- pex_ceac(psa(), wtp_grid())
    panels <- panels_of(function() pex_plot_ceac(ceac, currency = "GBP"))
    at <- .pex_readout_position(panels[[1]], 20000)
    session$setInputs(psa_ceac_hover = at)
    expect_equal(output$psa_ceac_readout, .pex_readout_text(panels, at))
    expect_match(output$psa_ceac_readout,
                 "^At GBP 20,000 per QALY: Monotherapy [0-9.]+%.*; Combination [0-9.]+%")
  })
})

test_that("plots of points and bars have a line under them that reads them at the pointer", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  html <- as.character(.pex_ui())
  ids <- c("res_frontier", "res_cal_plot", "res_budget_plot", "dsa_plot", "tw_plot", "scen_plot",
           "scen_budget_plot", "sg_plot", "psa_budget_plot", "psa_evppi", "res_rep_plot",
           "psa_ce")
  for (id in ids) {
    expect_match(html, paste0("data-hover-id=\"", id, "_hover\" data-hover-delay=\"100\" ",
                              "data-hover-delay-type=\"throttle\""), fixed = TRUE, label = id)
    expect_match(html, paste0("<div class=\"pex-readout shiny-text-output\" id=\"", id,
                              "_readout\"></div>"), fixed = TRUE, label = id)
  }
  for (id in c("sg_plot", "scen_budget_plot")) {
    expect_match(html, paste0("id=\"", id, "\" class=\"shiny-plot-output\" ",
                              "style=\"width:100%;height:auto;\""), fixed = TRUE, label = id)
  }
  expect_match(html, paste0("id=\"dsa_plot\" class=\"shiny-plot-output\" ",
                            "style=\"width:100%;height:480px;\""), fixed = TRUE)
})

test_that("server reads the frontier and the tornado diagram at the pointer", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  skip_if_not_installed("jsonlite")
  panels_of <- function(draw) {
    out <- new.env()
    shiny::plotPNG(function() out$panels <- .pex_record_readout(draw), width = 600, height = 400,
                   res = 96)
    out$panels
  }
  shiny::testServer(.pex_server(pex_example("sick_sicker")), {
    session$flushReact()
    expect_no_error(output$res_frontier)
    expect_equal(output$res_frontier_readout, "Point at the plot to read its values.")
    res <- base_run()$results
    fr <- pex_icer(res$summary$cost, res$summary$qaly, res$summary$strategy)
    panels <- panels_of(function() pex_plot_frontier(res))
    at <- .pex_readout_position(panels[[1]], fr$effect[fr$strategy == "A"],
                                fr$cost[fr$strategy == "A"])
    session$setInputs(res_frontier_hover = at)
    expect_equal(output$res_frontier_readout, .pex_readout_text(panels, at))
    expect_match(output$res_frontier_readout, "^A: QALYs [0-9.]+; cost [0-9,]+; dominated by B: ")

    session$setInputs(dsa_intervention = "B", dsa_outcome = "inmb", run_dsa = 1)
    expect_no_error(output$dsa_plot)
    t <- dsa_tornado()
    panels <- panels_of(function() pex_plot_tornado(t, currency = model()$settings$currency))
    k <- nrow(utils::head(t[is.finite(t$low_result) | is.finite(t$high_result), ], 15))
    at <- .pex_readout_position(panels[[1]], y = k)
    session$setInputs(dsa_plot_hover = at)
    expect_equal(output$dsa_plot_readout, .pex_readout_text(panels, at))
    expect_match(output$dsa_plot_readout, paste0("^", t$parameter[1], ": INMB "))
    session$setInputs(dsa_plot_hover = NULL)
    expect_equal(output$dsa_plot_readout, "Point at the plot to read its values.")
  })
})

test_that("the card of who gains and who loses shares the net health benefit", {
  shiny::testServer(.pex_server(pex_example("hiv")), {
    session$flushReact()
    session$setInputs(dcea_strategy = "Combination", dcea_patients = 1000, dcea_threshold = NA,
                      dcea_groups = .pex_dcea_text(pex_dcea_england()), dcea_aversion = 10.95,
                      dcea_kolm = 0.15, dcea_subgroups = FALSE)
    session$setInputs(dcea_run = 1)
    expect_equal(fresh(dcea_res())$summary$net_health,
                 pex_dcea(model(), patients = 1000)$summary$net_health)
    expect_match(as.character(output$dcea_text$html), "more health, more inequality",
                 fixed = TRUE)
    expect_match(output$dcea_table, "IMD 1 (most deprived)", fixed = TRUE)
    session$setInputs(dcea_groups = "a\t1\t2")
    session$setInputs(dcea_run = 2)
    expect_match(as.character(output$dcea_text$html), "five cells", fixed = TRUE)
  })
})

test_that("the dialogue Build treatment sequences opens the model it builds", {
  shiny::testServer(.pex_server(pex_example("hiv")), {
    session$flushReact()
    d <- .pex_sequence_defaults
    session$setInputs(seq_open = 1)
    session$setInputs(seq_name = "Sequences", seq_treatments = d$treatments,
                      seq_orders = d$sequences, seq_all = FALSE, seq_lines = 2, seq_death = 0.02,
                      seq_death_after = 0.1, seq_cost_after = 3000, seq_utility_after = 0.6,
                      seq_cycle = "3 months", seq_horizon = 30)
    session$setInputs(seq_create = 1)
    expect_identical(model()$name, "Sequences")
    expect_identical(model()$settings$n_cycles, 120L)
    session$setInputs(seq_all = TRUE, seq_create = 2)
    expect_identical(nrow(model()$strategies), 6L)
    session$setInputs(seq_death = 1, seq_create = 3)
    expect_match(as.character(output$seq_error$html), "probability of death on treatment",
                 fixed = TRUE)
  })
})

test_that("every plot of the app has a text for screen readers", {
  expect_true(all(nzchar(unlist(.pex_plot_alt))))
  expect_true(all(c("psa_ceac", "res_trace", "dsa_plot", "fit_plot") %in% names(.pex_plot_alt)))
})

test_that("a pasted matrix's names are guessed and mapped to the model's parameters", {
  pars <- c("os_weibull_shape", "os_weibull_scale", "pfs_weibull_scale", "rr")
  expect_identical(.pex_matrix_guess(c("shape", "scale", "RR", "other"), pars),
                   c("os_weibull_shape", "", "rr", ""))
  expect_identical(.pex_matrix_map_id("log(scale)"), "mx_map_log_scale_")
})


test_that("changes made outside the tables send the tables again (D417)", {
  skip_if_not_installed("shiny")
  # Otherwise the browser's old rows, still of the current version, undo them
  # at the next edit of a table.
  shiny::testServer(.pex_server(pex_example("sick_sicker")), {
    session$flushReact()
    session$setInputs(tr_strategy = model()$strategies$name[1])
    v <- versions[["transitions"]]
    session$setInputs(diagram_click = list(kind = "edge", from = "Healthy", to = "Sick", at = 1))
    session$setInputs(dg_expr = "0.5", dg_all = FALSE, dg_save = 1)
    expect_false(identical(versions[["transitions"]], v))
  })
  shiny::testServer(.pex_server(pex_example("tkr")), {
    session$flushReact()
    v <- versions[["entry_values"]]
    session$setInputs(pt_param = "c_CAS", pt_discount = 20, pt_apply = 1)
    expect_false(identical(versions[["entry_values"]], v))
  })
  shiny::testServer(.pex_server(pex_example("hiv")), {
    session$flushReact()
    session$setInputs(ver_name = "V1", ver_save = 1)
    m <- model()
    m$parameters$value[m$parameters$name == "c_lami"] <- 9999
    set_model(m)
    show_model()
    v <- versions[["parameters"]]
    session$setInputs(ver_pick = "V1", ver_restore = 1)
    expect_false(identical(versions[["parameters"]], v))
    expect_false(9999 %in% model()$parameters$value)
  })
})

test_that("a file that leaves confidential values out keeps no results made with them (D417)", {
  skip_if_not_installed("shiny")
  m0 <- pex_example("hiv")
  m0$parameters$confidential <- m0$parameters$name == "c_lami"
  shiny::testServer(.pex_server(m0), {
    session$flushReact()
    session$setInputs(psa_n = 50, psa_seed = 1, run_psa = 1)
    session$setInputs(hide_confidential = TRUE, keep_results = TRUE)
    txt <- paste(readLines(output$dl_json, warn = FALSE), collapse = "\n")
    expect_true(is.na(pex_from_json(txt)$parameters$value[m0$parameters$confidential]))
    expect_null(.pex_session_from_json(txt)$results)
    session$setInputs(hide_confidential = FALSE)
    txt <- paste(readLines(output$dl_json, warn = FALSE), collapse = "\n")
    expect_false(is.null(.pex_session_from_json(txt)$results$psa))
  })
})

test_that("the headroom says when the model has changed since, and goes with another model (D417)", {
  skip_if_not_installed("shiny")
  shiny::testServer(.pex_server(pex_example("hiv")), {
    session$flushReact()
    session$setInputs(hr_param = "c_lami", hr_best = "", hr_wtp = "20000", hr_run = 1)
    expect_no_match(output$hr_result$html, "The model has changed")
    m <- model()
    m$parameters$value[m$parameters$name == "c_zido"] <- 3000
    set_model(m)
    session$flushReact()
    expect_match(output$hr_result$html, "The model has changed since this analysis was run")
    load_model(pex_example("thr"))
    expect_null(hr_res())
  })
})

test_that("the grid reads a cell's number as R does, with a point or a comma (T7)", {
  node <- Sys.which("node")
  skip_if(!nzchar(node), "Node.js is not installed")
  js <- readLines(system.file("pexeasy", "www", "pex-grid.js", package = "PExEasy"))
  # The grid's own definitions, taken from its file: the pattern, asDot() and
  # trimR(), each to the closing brace at its indentation.
  take <- function(start) {
    i <- grep(start, js, fixed = TRUE)[1L]
    j <- if (endsWith(js[i], ";")) i else i - 1L + which(js[i:length(js)] == "  }")[1L]
    js[i:j]
  }
  script <- tempfile(fileext = ".js")
  on.exit(unlink(script))
  writeLines(c("var DECIMAL = process.argv[2];", take("var NUMBER = "),
               take("function asDot(t) {"), take("function trimR(t) {"),
               "var x = JSON.parse(require('fs').readFileSync(0, 'utf8'));",
               "console.log(JSON.stringify(x.map(function (raw) {",
               "  var t = trimR(raw), d = asDot(t);",
               "  return t === '' ? 'empty' : NUMBER.test(d) && isFinite(Number(d)) ?",
               "    String(Number(d)) : 'bad';", "})));"), script)
  cells <- c("0.05", "1500", "3e-05", " 7 ", "+.5", "-2", "1,5", "-2,25", "1.500", "1,500",
             "12.345,6", "1.5", "1.234.567", "1,2,3", "1e999", "0x1A", "abc", "", "5.", ".5e2")
  for (mark in c(".", ",")) {
    out <- jsonlite::fromJSON(system2(node, c(script, shQuote(mark)), stdout = TRUE,
                                      input = jsonlite::toJSON(cells)))
    r <- .pex_as_number(.pex_decimal_text(trimws(cells), mark))
    expect_identical(out == "bad", !is.finite(r) & nzchar(trimws(cells)), info = mark)
    ok <- !out %in% c("bad", "empty")
    expect_equal(as.numeric(out[ok]), r[ok], info = mark)
  }
})

test_that("the converter calls only a conversion it offers (D417)", {
  skip_if_not_installed("shiny")
  shiny::testServer(.pex_server(pex_example("hiv")), {
    session$setInputs(cv_kind = "rate_to_prob", cv_a = 0.1, cv_b = 1)
    expect_match(output$cv_result$html, "0.0951626")
    session$setInputs(cv_kind = "Sys.time")
    expect_null(output$cv_result)
  })
})

test_that("every plot can be downloaded as PNG, SVG or PDF (D257)", {
  ui <- as.character(.pex_plot_output("cv_plot", 300, readout = TRUE))
  expect_match(ui, "cv_plot_png", fixed = TRUE)
  expect_match(ui, "cv_plot_pdf", fixed = TRUE)
  draw <- function() plot(1:10)
  for (ext in c("png", "pdf", if (.pex_cairo()) "svg")) {
    file <- tempfile(fileext = paste0(".", ext))
    .pex_plot_file(draw, file, ext, 600, 400)
    expect_gt(file.size(file), 500)
  }
  png_file <- tempfile(fileext = ".png")
  .pex_plot_file(function() stop("Run the PSA first."), png_file, "png", 600, 400)
  expect_gt(file.size(png_file), 500)
  # Where cairo graphics do not load (macOS without XQuartz, D417): R's pdf(),
  # and no SVG.
  loads <- .pex_cairo_state$loads
  on.exit(.pex_cairo_state$loads <- loads)
  .pex_cairo_state$loads <- FALSE
  pdf_file <- tempfile(fileext = ".pdf")
  .pex_plot_file(draw, pdf_file, "pdf", 600, 400)
  expect_identical(readBin(pdf_file, "raw", 4L), charToRaw("%PDF"))
  expect_error(.pex_plot_file(draw, tempfile(fileext = ".svg"), "svg", 600, 400), "XQuartz")
  expect_no_match(as.character(.pex_plot_output("cv_plot", 300)), "cv_plot_svg")
})

test_that("glossary terms have sources and \"i\" buttons show them (D309)", {
  terms <- names(c(.pex_glossary, .pex_des_glossary))
  expect_setequal(setdiff(terms, names(.pex_glossary_sources)), "Complement (C)")
  expect_true(all(names(.pex_glossary_sources) %in% terms))
  expect_true(all(.pex_glossary_sources %in% names(.pex_term_sources)))
  html <- as.character(.pex_term("Cycle length", "Cycle"))
  expect_match(html, "pex-info", fixed = TRUE)
  expect_match(html, "Siebert U", fixed = TRUE)
  expect_match(html, "https://doi.org/10.1016/j.jval.2012.06.014", fixed = TRUE)
  expect_null(.pex_term_source("Complement (C)"))
})

test_that("the model runs only when asked, and the watch window shows values (items 197, 198)", {
  shiny::testServer(.pex_server(pex_example("hiv")), {
    session$setInputs(run_on_demand = TRUE)
    expect_null(base_run()$results)
    expect_true(isTRUE(base_run()$on_demand))
    session$setInputs(run_cohort = 1)
    expect_false(is.null(base_run()$results))
    session$setInputs(watch_items = "c_zido")
    expect_match(paste(output$watch_table), "2,278", fixed = TRUE)
  })
})

test_that("a link to the Present page opens its model, and kept versions show who kept them", {
  shiny::testServer(.pex_server(pex_example("hiv")), {
    session$setInputs(present_model = .pex_link_payload(pex_example("sick_sicker")))
    expect_identical(model()$name, pex_example("sick_sicker")$name)
    session$setInputs(ver_author = "Ann", ver_name = "V1")
    session$setInputs(ver_save = 1)
    expect_match(output$ver_list, "Ann")
  })
})

test_that("the best policy card finds policies by test results and learns them (item 262)", {
  shiny::testServer(.pex_server(pex_example("sick_sicker")), {
    session$setInputs(mdp_strategies = c("SoC", "A", "B", "AB"), mdp_default = "SoC",
                      mdp_seen = "tests", mdp_beliefs = 30, mdp_episodes = 2000,
                      mdp_observe = paste("state,well,ill", "Healthy,1,0", "Sick,0,1",
                                          "Sicker,0,1", sep = "\n"))
    session$setInputs(mdp_run = 1)
    expect_match(output$mdp_text, "partially observable")
    session$setInputs(mdp_learn = 1)
    expect_match(output$mdp_text, "reinforcement learning")
    session$setInputs(mdp_observe = "nonsense")
    session$setInputs(mdp_run = 2)
    expect_match(output$mdp_text, "could not be read")
  })
})


test_that("the card Run step by step starts, steps, changes and keeps changes (item 258)", {
  skip_if_not_installed("shiny")
  m <- pex_example("clinic_sim")
  m$settings$patients <- 40L
  shiny::testServer(.pex_server(m), {
    session$flushReact()
    session$setInputs(step_clock = "model", step_patients = 30, step_start = 1)
    expect_true(step_run()$shared)
    session$setInputs(step_10 = 1)
    expect_equal(step_state()$status$events, 10)
    session$setInputs(step_input = "c_visit", step_value = "c_visit * 2", step_change = 1)
    session$setInputs(step_keep = 1)
    expect_equal(nrow(model()$timed_changes), 1L)
    session$setInputs(step_end = 1)
    expect_true(step_state()$status$finished)
  })
})

test_that("the card Run step by step stops at a breakpoint (M14)", {
  skip_if_not_installed("shiny")
  m <- pex_example("ssd_sim")
  m$settings$patients <- 40L
  shiny::testServer(.pex_server(m), {
    session$flushReact()
    session$setInputs(step_clock = "model", step_patients = 30, step_start = 1)
    session$setInputs(step_at = "death", step_when = "time < 5", step_break = 1)
    expect_true(step_run()$breakpoint)
    expect_identical(step_run()$state$last$event, "death")
    session$setInputs(step_at = character(0), step_when = "", step_break = 2)
    expect_true(step_run()$breakpoint)
  })
})

test_that("the Networks page solves an influence diagram (item 144)", {
  skip_if_not_installed("shiny")
  shiny::testServer(.pex_server(pex_example("hiv")), {
    net <- pex_network_example("test_treat")
    session$setInputs(net_nodes = .pex_net_csv(net$nodes[c("name", "kind", "states",
                                                           "parents", "reveals")]),
                      net_probs = .pex_net_csv(net$probabilities),
                      net_values = .pex_net_csv(net$values), net_restrictions = "")
    session$setInputs(net_wtp = 20000, net_solve = 1)
    expect_match(output$net_solution, "net benefit 195021")
  })
})

test_that("the System dynamics page runs a model and its PSA (item 145)", {
  skip_if_not_installed("shiny")
  shiny::testServer(.pex_server(pex_example("hiv")), {
    m <- pex_sd_example("waiting_list")
    session$setInputs(sd_stocks = .pex_net_csv(m$stocks), sd_flows = .pex_net_csv(m$flows),
                      sd_variables = "", sd_parameters = .pex_net_csv(m$parameters),
                      sd_outcomes = .pex_net_csv(m$outcomes),
                      sd_strategies = .pex_net_csv(m$strategies), sd_dimensions = "",
                      sd_tables = "", sd_horizon = 10, sd_dt = 0.125, sd_method = "rk4",
                      sd_discount = 0.035, sd_wtp = 20000)
    session$setInputs(sd_run = 1)
    expect_match(output$sd_info, "Ran 2 strategies over 10 years")
    cost <- pex_sd_run(m)$summary$cost
    expect_true(all(vapply(sprintf("%.2f", cost), grepl, TRUE, x = output$sd_summary,
                           fixed = TRUE)))
    session$setInputs(sd_psa_n = 5, sd_psa = 1)
    expect_match(output$sd_psa_info, "Samples: 5")
  })
})

test_that("the Access to care page computes access and chooses a site (item 145)", {
  skip_if_not_installed("shiny")
  shiny::testServer(.pex_server(pex_example("hiv")), {
    ex <- pex_access_example()
    session$setInputs(acc_people = .pex_net_csv(ex$people),
                      acc_facilities = .pex_net_csv(ex$facilities),
                      acc_edges = .pex_net_csv(ex$edges), acc_nodes = .pex_net_csv(ex$nodes),
                      acc_speed = 50, acc_detour = 1.3, acc_threshold = 30,
                      acc_capacity = FALSE)
    session$setInputs(acc_run = 1)
    expect_match(output$acc_info, "mean travel time")
    session$setInputs(acc_p = 1, acc_objective = "time", acc_locate = 1)
    expect_match(output$acc_sites, "Sites to open: Site")
    # The sites' sentence keeps the minutes they were chosen with (D417).
    session$setInputs(acc_threshold = 90)
    expect_match(output$acc_sites, "within 30 minutes")
  })
})

test_that("the Access to care page puts the facilities' travel times in a table (survey C38)", {
  skip_if_not_installed("shiny")
  shiny::testServer(.pex_server(pex_example("ssd_sim")), {
    ex <- pex_access_example()
    session$setInputs(acc_people = .pex_net_csv(ex$people),
                      acc_facilities = .pex_net_csv(ex$facilities[1:3, ]),
                      acc_edges = .pex_net_csv(ex$edges), acc_nodes = .pex_net_csv(ex$nodes),
                      acc_speed = 50, acc_detour = 1.3)
    session$setInputs(acc_to_table = 1)
    tab <- model()$tables
    tab <- tab[tab$name == "travel", ]
    expect_identical(nrow(tab), 9L)
    fac <- ex$facilities[1:3, ]
    expect_equal(tab$y[tab$x == 1 & tab$by == 2],
                 pex_travel_times(fac[1, ], fac[2, ], ex$network)[1, 1])
  })
})

test_that("the app opens linked subtrees level by level and puts a tree in front (survey L13)", {
  skip_if_not_installed("shiny")
  x <- unclass(pex_example("migraine_tree"))
  x$nodes$link[x$nodes$name == "Recurrence"] <- "Emergency room"
  shiny::testServer(.pex_server(.pex_as_model(x)), {
    session$setInputs(tree_strategy = "Sumatriptan", tree_open = "0")
    expect_match(output$tree_diagram$html, "&#8618;", fixed = TRUE)
    session$setInputs(tree_open = "Inf")
    expect_false(grepl("&#8618;", output$tree_diagram$html, fixed = TRUE))
  })
  s <- pex_example("sick_sicker")
  tree <- pex_model(
    type = "decision_tree", name = "Test first",
    strategies = s$strategies[, c("name", "description")],
    parameters = data.frame(name = "p_pos", value = 0.3),
    nodes = data.frame(name = c("Test", "Positive", "Negative"), parent = c("", "Test", "Test")),
    node_values = data.frame(strategy = "", node = c("Positive", "Negative"),
                             value = "probability", expression = c("p_pos", "C")))
  f <- tempfile(fileext = ".json")
  pex_write_json(tree, f)
  shiny::testServer(.pex_server(s), {
    session$setInputs(front_file = data.frame(name = "tree.json", size = 1,
                                              type = "application/json", datapath = f))
    expect_match(as.character(output$front_leaves$html), "Negative", fixed = TRUE)
    session$setInputs(front_leaf_1 = "Sick", front_leaf_2 = "Healthy", front_join = 1)
    expect_identical(unique(model()$front$state[nzchar(model()$front$state)]),
                     c("Sick", "Healthy"))
    expect_match(output$front_note$html, "The tree is in front", fixed = TRUE)
    expect_match(as.character(output$dg_front_choice$html), "dg_front", fixed = TRUE)
    session$setInputs(tr_strategy = "A", dg_front = TRUE)
    expect_match(output$diagram$html, "Tree in front of the states", fixed = TRUE)
  })
})

test_that("the app learns a simulation's decisions (survey F08)", {
  skip_if_not_installed("shiny")
  shiny::testServer(.pex_server(pex_test_switch_sim()), {
    session$setInputs(rl_episodes = 800, rl_batch = 400, rl_check = 400, rl_run = 1)
    expect_match(output$rl_text, "Learned policy", fixed = TRUE)
    expect_match(output$rl_text, "Always option 2", fixed = TRUE)
  })
})

test_that("the EQ-5D tool offers every built-in value set, India's among them (D414)", {
  skip_if_not_installed("shiny")
  expect_match(as.character(.pex_ui()), "value=\"india_5l\"", fixed = TRUE)
  shiny::testServer(.pex_server(pex_example("hiv")), {
    session$setInputs(eq_states = "12121 55555", eq_set = "india_5l")
    expect_match(output$eq_result$html, "12121: 0.897; 55555: -0.923", fixed = TRUE)
  })
})

test_that("the EQ-5D tool offers other countries' EQ-5D-3L sets (D416)", {
  skip_if_not_installed("shiny")
  expect_match(as.character(.pex_ui()), "value=\"usa_3l\"", fixed = TRUE)
  shiny::testServer(.pex_server(pex_example("hiv")), {
    session$setInputs(eq_states = "22112 33333", eq_set = "usa_3l")
    expect_match(output$eq_result$html, "22112: 0.759; 33333: -0.109", fixed = TRUE)
  })
})
