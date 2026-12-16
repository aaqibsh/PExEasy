# Tests for R/pex_app_samples_f.R

test_that(".pex_samples_columns takes the columns named after parameters", {
  x <- data.frame(draw = 1:2, rr_comb = c(0.5, 0.6), c_zido = c("2000", "2100"))
  out <- .pex_samples_columns(x, 2:3, c("c_lami", "rr_comb", "c_zido"))
  expect_identical(out$samples, cbind(rr_comb = c(0.5, 0.6), c_zido = c(2000, 2100)))
  expect_identical(out$left_out, "draw")
  one <- .pex_samples_columns(x[2L, "rr_comb", drop = FALSE], 3L, "rr_comb")
  expect_identical(one$samples, cbind(rr_comb = 0.6))
  expect_identical(one$left_out, character(0))
  expect_error(.pex_samples_columns(x["draw"], 2:3, c("rr_comb", "c_zido")),
               paste("No column of the file is named after a parameter of the model: name the",
                     "columns after the parameters in the table above, such as 'rr_comb'."),
               fixed = TRUE)
  expect_error(.pex_samples_columns(x["draw"], 2:3, character(0)),
               paste("No column of the file is named after a parameter of the model: the model",
                     "has no parameters yet."), fixed = TRUE)
})

test_that(".pex_samples_columns names the line of the file of a value that is not a number", {
  cols <- function(v, lines = c(2L, 4L, 5L)) {
    .pex_samples_columns(data.frame(a = 1:3, p = v, stringsAsFactors = FALSE), lines, "p")
  }
  expect_error(cols(c(0.5, NA, 0.7)), "Column 'p' of the file has no value on line 4.",
               fixed = TRUE)
  expect_error(cols(c("0.5", "0.6", "0,7")),
               paste("Column 'p' of the file has '0,7' on line 5, which is not a number: write",
                     "numbers with a point for decimals, such as 0.85."), fixed = TRUE)
  expect_error(cols(c(NA, "abc", "1")), "Column 'p' of the file has no value on line 2.",
               fixed = TRUE)
  expect_error(cols(c(TRUE, FALSE, TRUE)), "Column 'p' of the file has 'TRUE' on line 2",
               fixed = TRUE)
  expect_error(cols(c(1, -Inf, 2)),
               "Column 'p' of the file has '-Inf' on line 4, which is not a finite number.",
               fixed = TRUE)
  expect_error(cols(c("1", "Inf", "2")),
               "Column 'p' of the file has 'Inf' on line 4, which is not a finite number.",
               fixed = TRUE)
  expect_error(cols(c(1, NaN, 2)),
               "Column 'p' of the file has 'NaN' on line 4, which is not a finite number.",
               fixed = TRUE)
})

test_that(".pex_samples_columns refuses text that R alone reads as a number", {
  cols <- function(v) {
    .pex_samples_columns(data.frame(a = 1:3, p = v, stringsAsFactors = FALSE), c(2L, 4L, 5L), "p")
  }
  expect_error(cols(c("0.5", "1e", "0.7")),
               paste("Column 'p' of the file has '1e' on line 4, which is not a number: write",
                     "numbers with a point for decimals, such as 0.85."), fixed = TRUE)
  expect_error(cols(c("0x1A", "1", "2")),
               "Column 'p' of the file has '0x1A' on line 2, which is not a number", fixed = TRUE)
  path <- tempfile(fileext = ".csv")
  writeLines(c("p,q", "0.5,1", "0x1A,2"), path)
  x <- .pex_read_data_file(path, min_columns = 1L)
  expect_error(.pex_samples_columns(x, 2:3, c("p", "q")),
               "Column 'p' of the file has '0x1A' on line 3, which is not a number", fixed = TRUE)
})

test_that("the note on a file of samples says what is taken and what is left out", {
  x <- data.frame(draw = 1:1500, rr_comb = 0.5, c_zido = 2000, junk = 1)
  expect_identical(.pex_samples_file_note(x, seq_len(1500) + 1L, "nma.csv",
                                          c("rr_comb", "c_zido")),
                   paste("1,500 samples (rows) and 4 columns read from nma.csv. Columns taken:",
                         "rr_comb and c_zido. Left out, as no parameter has these names: draw",
                         "and junk."))
  expect_identical(.pex_samples_file_note(x[1L, 2:3], 2L, "one.txt", c("rr_comb", "c_zido")),
                   paste("1 sample (row) and 2 columns read from one.txt. Columns taken: rr_comb",
                         "and c_zido."))
  expect_identical(.pex_samples_file_note(x[1:2, 1:2], 2:3, "a.csv", "rr_comb"),
                   paste("2 samples (rows) and 2 columns read from a.csv. Column taken:",
                         "rr_comb. Left out, as no parameter has this name: draw."))
  expect_error(.pex_samples_file_note(x[1:2, c(1, 4)], 2:3, "a.csv", "rr_comb"),
               "No column of the file is named after a parameter", fixed = TRUE)
})

test_that(".pex_samples_file gives each row's line and refuses a gap in one column", {
  path <- tempfile(fileext = ".csv")
  writeLines(c("draw,p", "1,0.5", "", "2,0.6"), path)
  x <- .pex_samples_file(path)
  expect_identical(attr(x, "lines"), c(2L, 4L))
  expect_equal(x$p, c(0.5, 0.6))
  writeLines(c("p", "0.5", "", "0.6"), path)
  expect_error(.pex_samples_file(path), "Column 'p' of the file has no value on line 3.",
               fixed = TRUE)
  writeLines(c("\"\",\"p\"", "\"1\",0.5", "\"2\",0.6"), path)
  expect_error(.pex_samples_file(path), "Every column needs a name of its own", fixed = TRUE)
  x <- .pex_samples_file(path, row_names = TRUE)
  expect_identical(names(x), "p")
  expect_identical(attr(x, "row_names"), TRUE)
  expect_identical(attr(x, "lines"), 2:3)
})

test_that("the sentences of the panel name the set, its parameters and their values", {
  expect_identical(.pex_samples_set_name("nma samples.final.csv"), "nma samples.final")
  expect_identical(.pex_samples_set_name("draws"), "draws")
  expect_identical(.pex_samples_set_name(".csv"), "Samples")
  expect_identical(.pex_samples_added("NMA", c("hr_b", "hr_c"), 1000L, "keep", FALSE),
                   paste("Set 'NMA' added: 2 parameters (hr_b and hr_c), 1,000 samples. Their",
                         "distribution is now samples."))
  expect_identical(.pex_samples_added("NMA", "hr_b", 3L, "median", TRUE),
                   paste("Set 'NMA' replaced: 1 parameter (hr_b), 3 samples. Its distribution",
                         "is now samples, and its value the median of its samples."))
  expect_identical(.pex_samples_added("U", c("u_a", "u_b"), 1L, "mean", FALSE),
                   paste("Set 'U' added: 2 parameters (u_a and u_b), 1 sample. Their",
                         "distribution is now samples, and their values the means of their",
                         "samples."))
})

test_that("the samples panel is in the expert view's parameters page", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  marked <- pex_ui_tags(.pex_ui(), pex_has_class("pex-expert"))
  options <- vapply(marked, shiny::tagGetAttribute, "", "data-pex-option")
  ids <- unlist(marked[options == "correlations"])
  expect_true(all(c("smp_table", "smp_file", "smp_file_note", "smp_set", "smp_value", "smp_add",
                    "smp_note", "smp_remove_set", "smp_remove") %in% ids))
})

test_that("the samples panel adds, replaces and removes sets, each a change Undo takes back", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  skip_if_not_installed("jsonlite")
  path <- tempfile(fileext = ".csv")
  writeLines(c("draw,rr_comb,c_zido", "1,0.5,2000", "", "2,0.6,2100", "3,0.4,1900"), path)
  draws <- cbind(rr_comb = c(0.5, 0.6, 0.4), c_zido = c(2000, 2100, 1900))
  hiv <- pex_add_correlations(pex_example("hiv"), data.frame(
    parameter_1 = "rr_comb", parameter_2 = "c_med_A", correlation = 0.2))
  shiny::testServer(.pex_server(hiv), {
    session$flushReact()
    sent <- list()
    session$sendInputMessage <- function(inputId, message) sent[[inputId]] <<- message
    session$setInputs(smp_add = 1)
    expect_match(output$smp_note$html, "Choose a file of samples first.", fixed = TRUE)
    expect_identical(model(), hiv)
    session$setInputs(smp_file = list(datapath = path, name = "nma.csv"))
    expect_match(output$smp_file_note$html,
                 paste("3 samples (rows) and 3 columns read from nma.csv. Columns taken:",
                       "rr_comb and c_zido. Left out, as no parameter has this name: draw."),
                 fixed = TRUE)
    expect_false(grepl("Choose a file", output$smp_note$html %||% "", fixed = TRUE))
    session$setInputs(smp_set = " ", smp_value = "median", smp_add = 2)
    expect_identical(model(), pex_set_samples(hiv, draws, "nma", "median"))
    expect_identical(nrow(model()$correlations), 0L)
    expect_match(output$smp_note$html, "Set 'nma' added: 2 parameters (rr_comb and c_zido)",
                 fixed = TRUE)
    expect_match(output$smp_table$html, "nma", fixed = TRUE)
    expect_true(grepl("nma", sent$smp_remove_set$options, fixed = TRUE))
    session$setInputs(smp_set = "nma", smp_value = "keep", smp_add = 3)
    expect_match(output$smp_note$html, "Set 'nma' replaced", fixed = TRUE)
    session$setInputs(smp_set = "Other", smp_add = 4)
    expect_match(output$smp_note$html,
                 "'rr_comb' is in the set 'nma': remove it from that set first.", fixed = TRUE)
    session$setInputs(psa_n = 10, psa_seed = 1, run_psa = 1)
    expect_match(output$psa_note$html, "Samples for the PSA:", fixed = TRUE)
    expect_match(output$psa_note$html, "Set 'nma' has 3 samples, fewer than the PSA's 10",
                 fixed = TRUE)
    expect_false(grepl("scenario", output$psa_note$html, fixed = TRUE))
    session$setInputs(psa_scenario = "Time horizon 10 years", run_psa = 2)
    html <- output$psa_note$html
    expect_match(html, "This PSA is of the scenario Time horizon 10 years", fixed = TRUE)
    expect_match(html, "Samples for the PSA:", fixed = TRUE)
    expect_length(gregexpr("Set 'nma' has 3 samples", html, fixed = TRUE)[[1]], 1L)
    with_set <- model()
    session$setInputs(smp_remove_set = "nma", smp_remove = 1)
    expect_identical(model(), pex_set_samples(with_set, NULL, "nma"))
    expect_match(output$smp_note$html,
                 "Set 'nma' removed: its parameters (rr_comb and c_zido) are now fixed.",
                 fixed = TRUE)
    session$setInputs(undo = 1)
    expect_identical(model(), with_set)
    expect_false(grepl("removed", output$smp_note$html %||% "", fixed = TRUE))
    session$setInputs(smp_remove_set = "", smp_remove = 2)
    expect_match(output$smp_note$html, "Choose a set.", fixed = TRUE)
  })
})

test_that("the samples panel names the line of a file it cannot take", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  skip_if_not_installed("jsonlite")
  path <- tempfile(fileext = ".csv")
  writeLines(c("rr_comb", "0.5", "abc"), path)
  hiv <- pex_example("hiv")
  shiny::testServer(.pex_server(hiv), {
    session$flushReact()
    session$setInputs(smp_file = list(datapath = path, name = "bad.csv"))
    expect_match(output$smp_file_note$html,
                 "Column 'rr_comb' of the file has 'abc' on line 3, which is not a number",
                 fixed = TRUE)
    session$setInputs(smp_add = 1)
    expect_match(output$smp_note$html, "Column 'rr_comb' of the file has 'abc' on line 3",
                 fixed = TRUE)
    expect_identical(model(), hiv)
    writeLines("rr_comb", path)
    session$setInputs(smp_file = list(datapath = path, name = "empty.csv"))
    expect_match(output$smp_file_note$html, "The file has no rows below its first line.",
                 fixed = TRUE)
    expect_false(grepl("abc", output$smp_note$html %||% "", fixed = TRUE))
  })
})
