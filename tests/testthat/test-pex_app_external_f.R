# Tests for R/pex_app_external_f.R

test_that(".pex_external_file leaves out a first column that names or numbers the rows", {
  file <- function(lines) {
    path <- tempfile(fileext = ".csv")
    writeLines(lines, path)
    .pex_external_file(path)
  }
  want <- cbind(A = c(10, 12, 11), B = c(20, 21, 25))
  plain <- file(c("A,B", "10,20", "12,21", "11,25"))
  expect_identical(plain$values, want)
  expect_identical(plain$left, character(0))
  rows <- file(c("\"\",\"A\",\"B\"", "\"1\",10,20", "\"2\",12,21", "\"3\",11,25"))
  expect_identical(rows$values, want)
  expect_identical(rows$left, NA_character_)
  tabs <- file(c("A\tB", "s1\t10\t20", "s2\t12\t21", "s3\t11\t25"))
  expect_identical(tabs$values, want)
  expect_identical(tabs$left, NA_character_)
  iteration <- file(c("Iteration;A;B", "1;10;20", "2;12;21", "3;11;25"))
  expect_identical(iteration$values, want)
  expect_identical(iteration$left, "Iteration")
  both <- file(c(",run,A,B", "a,0,10,20", "b,1,12,21", "c,2,11,25"))
  expect_identical(both$values, want)
  expect_identical(both$left, c(NA, "run"))
  expect_identical(file(c("A,B", "2,20", "1,21", "3,25"))$left, character(0))
  expect_identical(file(c("p", "1", "2", "3"))$values, cbind(p = c(1, 2, 3)))
  expect_error(file(c("A,B", "10,20", "12,x")),
               "Column 'B' of the file has 'x' on line 3, which is not a number", fixed = TRUE)
  expect_error(file(c("id,A", "a,10", "b,12")),
               "Column 'id' of the file has 'a' on line 2, which is not a number", fixed = TRUE)
  expect_error(file(c("p", "0.5", "", "0.6")), "Column 'p' of the file has no value on line 3.",
               fixed = TRUE)
})

test_that("the note on a file of a PSA made elsewhere says what it gives and leaves out", {
  f <- list(values = cbind(A = c(10, 12), B = c(20, 21)), left = character(0), name = "costs.csv")
  expect_identical(.pex_external_file_note(f, "Costs"),
                   "Costs: 2 samples (rows) and 2 columns read from costs.csv: A and B.")
  f$left <- c(NA, "Iteration")
  expect_identical(.pex_external_file_note(f, "Costs"),
                   paste("Costs: 2 samples (rows) and 2 columns read from costs.csv: A and B.",
                         "Left out: the first column, without a name (the rows' names) and",
                         "'Iteration' (the samples' numbers)."))
  f <- list(values = matrix(1, 1L, 12L, dimnames = list(NULL, paste0("p", 1:12))), left = "run",
            name = "p.txt")
  expect_identical(.pex_external_file_note(f, "Parameters"),
                   paste("Parameters: 1 sample (row) and 12 columns read from p.txt: p1, p2, p3,",
                         "p4, p5, p6, p7, p8, p9, p10 and 2 more. Left out: 'run' (the samples'",
                         "numbers)."))
  f <- list(values = cbind(p = c(1, 2)), left = NA_character_, name = "p.csv")
  expect_identical(.pex_external_file_note(f, "Parameters"),
                   paste("Parameters: 2 samples (rows) and 1 column read from p.csv: p. Left",
                         "out: the first column, without a name (the rows' names)."))
})

test_that("pex_psa()'s messages are put in the panel's words", {
  msg <- function(...) .pex_external_message(tryCatch(pex_psa(...), error = conditionMessage))
  cost <- cbind(A = c(1, 2), B = c(3, 4))
  expect_identical(msg(cost[1L, , drop = FALSE], cost[1L, , drop = FALSE]),
                   "A PSA needs two or more samples; the file of costs has 1.")
  expect_identical(msg(cost[, 1L, drop = FALSE], cost[, 1L, drop = FALSE]),
                   "A PSA compares two or more strategies; the file of costs has 1 column.")
  expect_identical(msg(cost, cost[, 1L, drop = FALSE]),
                   paste("The file of effects must have a row per sample and a column per",
                         "strategy, as the file of costs (2 x 2); it has 2 x 1."))
  expect_identical(msg(cost, cost, cbind(p = 1)),
                   paste("The file of parameters must have a row per sample, as the file of",
                         "costs (2); it has 1."))
  expect_identical(msg(cost, cost, cbind(p = 1:2, p = 3:4)),
                   "'p' names more than one column of the file of parameters.")
  expect_identical(msg(cbind(A = 1:2, A = 3:4), cost),
                   paste("The columns of the file of costs must have different names, the",
                         "strategies'; or give them under Names of the strategies."))
  expect_identical(msg(cost, cbind(A = 1:2, C = 3:4)),
                   paste("Column 2 of the file of costs is 'B' but column 2 of the file of",
                         "effects is 'C': give the strategies' names under Names of the",
                         "strategies to take the columns in their order."))
  expect_identical(msg(cost, cost, strategies = "A"),
                   paste("Names of the strategies must give the 2 strategies, one per column",
                         "of the file of costs, each once."))
  expect_identical(msg(cost, cbind(B = 1:2, A = 3:4), strategies = c("A", "B")),
                   paste("The columns of the file of effects are the strategies in another",
                         "order (column 1 is 'B'): put them in the order of the names under",
                         "Names of the strategies."))
  expect_identical(msg(cost, cost, wtp = NA_real_),
                   "The willingness to pay must be a number of at least 0.")
  expect_identical(msg(cost, cost, comparator = "C"),
                   "The comparator 'C' is not one of the strategies.")
  expect_identical(msg(cost, cost, seed = 1.5),
                   paste("The random seed must be blank or a whole number between -2147483647",
                         "and 2147483647."))
})

test_that("the panel of a PSA made elsewhere is on the PSA page in both views", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  ui <- .pex_ui()
  ids <- unlist(ui)
  panel <- c("ext_files", "ext_files_note", "ext_strategies", "ext_comparator", "ext_wtp",
             "ext_currency", "ext_use", "ext_clear", "ext_note")
  expect_true(all(panel %in% ids))
  at <- \(id) match(id, ids)
  expect_true(at("run_psa") < at("ext_files") && at("ext_note") < at("psa_note"))
  expert <- character(0)
  walk <- function(x) {
    if (inherits(x, "shiny.tag")) {
      if ("pex-expert" %in% strsplit(shiny::tagGetAttribute(x, "class") %||% "", " ")[[1L]]) {
        expert <<- c(expert, unlist(x))
      } else {
        lapply(x$children, walk)
      }
    } else if (is.list(x)) {
      lapply(x, walk)
    }
  }
  walk(ui)
  expect_true("voi_people" %in% expert)
  expect_false(any(panel %in% expert))
})

test_that("the panel says what its Random seed is the seed of, and when to change it", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  html <- gsub("\\s+", " ", as.character(.pex_external_panel()))
  expect_match(html, paste("The Random seed above is the seed of the standard errors of the value",
                           "of information and of the study's data in the EVSI."), fixed = TRUE)
  expect_match(html, "If the samples were drawn in R, give it a value other than the seed that",
               fixed = TRUE)
})

test_that("the panel's note says to set the Random seed before Use these samples", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  html <- gsub("\\s+", " ", as.character(.pex_external_panel()))
  expect_match(html, "other than the seed that drew them before clicking Use these samples:",
               fixed = TRUE)
})

test_that("the panel reads a PSA made elsewhere from files and shows it in the PSA's cards", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  skip_if_not_installed("jsonlite")
  hiv <- pex_example("hiv")
  made <- pex_run_psa(hiv, n_sim = 100, seed = 3)
  dir <- tempfile()
  dir.create(dir)
  path <- \(f) file.path(dir, f)
  utils::write.csv(made$cost, path("costs.csv"))
  utils::write.csv(made$qaly, path("effects.csv"), row.names = FALSE)
  utils::write.table(made$params, path("parameters.txt"), sep = "\t")
  cost <- as.matrix(utils::read.csv(path("costs.csv"), row.names = 1L, check.names = FALSE))
  qaly <- as.matrix(utils::read.csv(path("effects.csv"), check.names = FALSE))
  params <- as.matrix(utils::read.delim(path("parameters.txt"), check.names = FALSE))
  want <- pex_psa(cost, qaly, params, wtp = 25000, comparator = "Combination", currency = "USD",
                  seed = 7)
  upload <- \(f) list(datapath = path(f), name = f)
  shiny::testServer(.pex_server(hiv), {
    session$flushReact()
    sent <- list()
    session$sendInputMessage <- function(inputId, message) sent[[inputId]] <<- message
    session$setInputs(ext_use = 1)
    expect_match(output$ext_note$html, "Choose the file of costs and the file of effects first.",
                 fixed = TRUE)
    session$setInputs(ext_cost = upload("costs.csv"))
    expect_match(output$ext_files_note$html,
                 paste("Costs: 100 samples (rows) and 2 columns read from costs.csv: Monotherapy",
                       "and Combination. Left out: the first column, without a name (the rows'",
                       "names)."), fixed = TRUE)
    expect_true(grepl("Combination", sent$ext_comparator$options, fixed = TRUE))
    session$setInputs(ext_effect = upload("effects.csv"),
                      ext_parameters = upload("parameters.txt"))
    expect_match(output$ext_files_note$html,
                 "Parameters: 100 samples (rows) and 15 columns read from parameters.txt: n_AA",
                 fixed = TRUE)
    session$setInputs(ext_wtp = 25000, ext_currency = "USD", ext_comparator = "Combination",
                      psa_seed = 7, ext_use = 2)
    expect_identical(psa_res()$res, want)
    expect_identical(psa_res()$version, NA_integer_)
    expect_match(output$ext_note$html,
                 paste("A PSA of 100 samples of 2 strategies (Monotherapy and Combination) and",
                       "15 parameters, 2 of them fixed (one value in every sample), at USD",
                       "25,000 per QALY: its results are below."), fixed = TRUE)
    html <- output$psa_note$html
    expect_match(html, paste("This PSA was made elsewhere: its samples were read from costs.csv,",
                             "effects.csv and parameters.txt (A PSA made elsewhere). The report",
                             "and the methods describe the model, so they leave it out."),
                 fixed = TRUE)
    expect_match(output$psa_summary, "Combination", fixed = TRUE)
    expect_true(grepl("Monotherapy", sent$psa_intervention$options, fixed = TRUE))
    expect_false(grepl("Combination", sent$psa_intervention$options, fixed = TRUE))
    expect_false(output$psa_has_budget)
    session$setInputs(voi_people = 1000, voi_years = 10, voi_discount = NA)
    expect_equal(voi_population(), pex_population(1000, 10, 0))
    expect_match(output$voi_note$html,
                 paste("discounted at 0% a year: a PSA made elsewhere has no rate for costs, so",
                       "give one under Discount rate)."), fixed = TRUE)
    expect_identical(unlist(evppi_targets()$targets, use.names = FALSE),
                     setdiff(colnames(params), c("c_zido", "c_lami")))
    expect_equal(psa_evppi(), pex_evppi(want))
    file <- output$dl_psa_samples
    expect_identical(basename(file), "psa_made_elsewhere_samples.csv")
    d <- utils::read.csv(file, check.names = FALSE)
    expect_equal(d[["Cost (Combination)"]], unname(cost[, "Combination"]))
    expect_equal(d[["rr_comb"]], unname(params[, "rr_comb"]))
    session$setInputs(set_horizon = 10)
    expect_null(stale_note(psa_res()))
    expect_null(fresh(psa_res()))
    expect_false(grepl("has changed", output$psa_note$html, fixed = TRUE))
    report <- paste(readLines(output$dl_report, encoding = "UTF-8"), collapse = "\n")
    expect_false(grepl("Probabilistic sensitivity analysis", report, fixed = TRUE))
    session$setInputs(psa_n = 20, psa_seed = 1, run_psa = 1)
    expect_s3_class(psa_res()$res$model, "pex_model")
    expect_false(grepl("made elsewhere", output$psa_note$html %||% "", fixed = TRUE))
    expect_false(grepl("A PSA of", output$ext_note$html %||% "", fixed = TRUE))
    expect_true(grepl("Combination", sent$psa_intervention$options, fixed = TRUE))
    expect_true(output$psa_has_budget)
  })
})

test_that("the panel names what is wrong, takes names given and clears its files", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  skip_if_not_installed("jsonlite")
  dir <- tempfile()
  dir.create(dir)
  path <- \(f) file.path(dir, f)
  writeLines(c("A,B", "10,20", "12,21"), path("costs.csv"))
  writeLines(c("A,C", "0.5,0.6", "0.7,0.8"), path("effects.csv"))
  writeLines(c("A,B", "10,20", "12,x"), path("bad.csv"))
  upload <- \(f) list(datapath = path(f), name = f)
  shiny::testServer(.pex_server(pex_example("hiv")), {
    session$flushReact()
    sent <- list()
    session$sendInputMessage <- function(inputId, message) sent[[inputId]] <<- message
    session$setInputs(ext_wtp = 20000, ext_currency = "GBP", psa_seed = 12345)
    session$setInputs(ext_cost = upload("bad.csv"))
    expect_match(output$ext_files_note$html, "Costs: Column 'B' of the file has 'x' on line 3",
                 fixed = TRUE)
    session$setInputs(ext_effect = upload("effects.csv"), ext_use = 1)
    expect_match(output$ext_note$html, "Costs: Column 'B' of the file has 'x' on line 3",
                 fixed = TRUE)
    expect_null(psa_res())
    session$setInputs(ext_cost = upload("costs.csv"), ext_use = 2)
    expect_match(output$ext_note$html,
                 paste("Column 2 of the file of costs is 'B' but column 2 of the file of",
                       "effects is 'C': give the strategies' names under Names of the"),
                 fixed = TRUE)
    expect_null(psa_res())
    session$setInputs(ext_strategies = " Old \n\nNew", ext_comparator = "", ext_use = 3)
    expect_true(grepl("Old", sent$ext_comparator$options, fixed = TRUE))
    expect_identical(psa_res()$res,
                     pex_psa(cbind(Old = c(10, 12), New = c(20, 21)),
                             cbind(Old = c(0.5, 0.7), New = c(0.6, 0.8)), wtp = 20000,
                             currency = "GBP", seed = 12345))
    expect_match(output$ext_note$html,
                 paste("A PSA of 2 samples of 2 strategies (Old and New) and no parameters, at",
                       "GBP 20,000 per QALY: its results are below."), fixed = TRUE)
    expect_match(output$psa_note$html, "read from costs.csv and effects.csv (A PSA made",
                 fixed = TRUE)
    session$setInputs(psa_seed = 1.5, ext_use = 4)
    expect_match(output$ext_note$html,
                 "Choose a whole number for the random seed, or leave it empty.", fixed = TRUE)
    session$setInputs(ext_clear = 1)
    expect_false(grepl("Costs:", output$ext_files_note$html %||% "", fixed = TRUE))
    expect_false(grepl("random seed", output$ext_note$html %||% "", fixed = TRUE))
    expect_match(output$ext_files$html, "id=\"ext_cost\"", fixed = TRUE)
    expect_identical(psa_res()$res$strategies, c("Old", "New"))
    session$setInputs(ext_use = 5)
    expect_match(output$ext_note$html, "Choose the file of costs and the file of effects first.",
                 fixed = TRUE)
  })
})

test_that("the PSA's summary and value of information cards name the PSA's threshold", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  skip_if_not_installed("jsonlite")
  html <- gsub("\\s+", " ", as.character(.pex_ui()))
  expect_false(grepl("the model's willingness-to-pay", html, fixed = TRUE))
  expect_match(html, "would be worth (EVPPI) at the PSA's willingness-to-pay threshold.",
               fixed = TRUE)
  expect_match(html, "for each number of people in it, at the PSA's willingness-to-pay threshold:",
               fixed = TRUE)
  dir <- tempfile()
  dir.create(dir)
  writeLines(c("A,B", "10,20", "12,21"), file.path(dir, "costs.csv"))
  writeLines(c("A,B", "0.5,0.6", "0.7,0.8"), file.path(dir, "effects.csv"))
  upload <- \(f) list(datapath = file.path(dir, f), name = f)
  shiny::testServer(.pex_server(pex_example("hiv")), {
    session$flushReact()
    session$setInputs(ext_cost = upload("costs.csv"), ext_effect = upload("effects.csv"),
                      ext_wtp = 30000, ext_currency = "GBP", ext_comparator = "A")
    session$setInputs(ext_use = 1)
    expect_identical(psa_res()$res$model$settings$wtp, 30000)
    expect_match(output$psa_summary, "At the PSA's willingness-to-pay threshold", fixed = TRUE)
  })
})

test_that("choosing a file forgets the note of the last Use these samples", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  skip_if_not_installed("jsonlite")
  dir <- tempfile()
  dir.create(dir)
  writeLines(c("A,B", "10,20", "12,21"), file.path(dir, "costs.csv"))
  writeLines(c("A,B", "0.5,0.6", "0.7,0.8"), file.path(dir, "effects.csv"))
  upload <- \(f) list(datapath = file.path(dir, f), name = f)
  shiny::testServer(.pex_server(pex_example("hiv")), {
    session$flushReact()
    session$setInputs(ext_wtp = 20000, ext_currency = "GBP", ext_use = 1)
    expect_match(output$ext_note$html, "Choose the file of costs and the file of effects first.",
                 fixed = TRUE)
    session$setInputs(ext_cost = upload("costs.csv"))
    expect_false(grepl("Choose the file", output$ext_note$html %||% "", fixed = TRUE))
    session$setInputs(ext_effect = upload("effects.csv"), ext_comparator = "A", ext_use = 2)
    expect_match(output$ext_note$html, "A PSA of 2 samples of 2 strategies", fixed = TRUE)
    session$setInputs(ext_effect = upload("costs.csv"))
    expect_false(grepl("A PSA of", output$ext_note$html %||% "", fixed = TRUE))
    expect_identical(psa_res()$res$strategies, c("A", "B"))
  })
})
