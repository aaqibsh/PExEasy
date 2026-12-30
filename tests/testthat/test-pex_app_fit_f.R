test_that(".pex_read_pasted reads two columns with any separator and an optional header", {
  want <- data.frame(time = c(0, 1.5, 3), survival = c(1, 0.9, 0.75))
  for (text in c("0\t1\n1.5\t0.9\n3\t0.75",
                 "time;survival\n0;1\n\n1.5;0.9\n3;0.75\n",
                 "\"x\",\"Curve1\"\r\n0, 1\r\n1.5 ,0.9\r\n3,0.75,\r\n",
                 "  0   1\n1.5 0.9\n 3 0.75")) {
    expect_equal(.pex_read_pasted(text, "points"), want, ignore_attr = TRUE)
  }
  x <- .pex_read_pasted("Time (months), Survival (%)\n\n0,1\n1.5,0.9\n\n3,0.75", "points")
  expect_equal(attr(x, "lines"), c(3L, 4L, 6L))
  expect_equal(.pex_read_pasted("0 120\n6 98", "at_risk"), data.frame(time = c(0, 6), n = c(120, 98)),
               ignore_attr = TRUE)
})

test_that(".pex_read_pasted names the line it cannot read", {
  read <- function(text) .pex_read_pasted(text, "points")
  expect_error(read(""), "Paste the points: one per line, the time and the survival.", fixed = TRUE)
  expect_error(read("time survival\n"), "Paste the points: one per line, the time and the survival.",
               fixed = TRUE)
  expect_error(.pex_read_pasted(" \n", "at_risk"),
               "Paste the numbers at risk: one per line, the time and the number.", fixed = TRUE)
  expect_error(read("0 1\n\n2 0.9 0.8"),
               "Line 3 of the points has 3 values: give two, the time and the survival.", fixed = TRUE)
  expect_error(.pex_read_pasted("0 120\n6", "at_risk"),
               "Line 2 of the numbers at risk has 1 value: give two, the time and the number.",
               fixed = TRUE)
  number <- paste("is not a number. Write numbers with a decimal point and no thousands",
                  "separators.")
  expect_error(read("0;1\n2;0,9"), paste("Line 2 of the points: '0,9'", number), fixed = TRUE)
  expect_error(read("0 1\n3 0,9"), paste("Line 2 of the points: '0,9'", number), fixed = TRUE)
  expect_error(read("time survival\n0 1\n2 abc"), paste("Line 3 of the points: 'abc'", number),
               fixed = TRUE)
})

test_that(".pex_read_pasted refuses text that R alone reads as a number", {
  number <- paste("is not a number. Write numbers with a decimal point and no thousands",
                  "separators.")
  expect_error(.pex_read_pasted("0 1\n2 1e", "points"),
               paste("Line 2 of the points: '1e'", number), fixed = TRUE)
  expect_error(.pex_read_pasted("1e 1e\n2 0.9", "points"),
               paste("Line 1 of the points: '1e'", number), fixed = TRUE)
  expect_error(.pex_read_pasted("0 120\n0x6 98", "at_risk"),
               paste("Line 2 of the numbers at risk: '0x6'", number), fixed = TRUE)
})

test_that(".pex_read_data_file reads files separated by commas, semicolons or tabs", {
  want <- data.frame(id = 1:3, arm = c("A, high", "B", NA), years = c(1.5, 2, NA),
                     died = c(1L, 0L, 1L))
  files <- list(c("id,arm,years,died", "1,\"A, high\",1.5,1", "2,B,2,0", "3,,NA,1", ""),
                c("id;arm;years;died", "1;A, high;1.5;1", "2;B;2;0", "3;;;1"),
                c("﻿id\tarm\tyears\tdied", "1\tA, high\t1.5\t1", "2\t\"B\"\t2\t0", "3\tNA\t\t1"))
  for (lines in files) {
    path <- tempfile(fileext = ".csv")
    writeLines(enc2utf8(lines), path, useBytes = TRUE)
    expect_equal(.pex_read_data_file(path), want)
  }
  path <- tempfile(fileext = ".txt")
  writeLines(c("time event ", "1 0", "2 1"), path)
  expect_equal(.pex_read_data_file(path), data.frame(time = 1:2, event = 0:1))
  writeLines(c("time,event,", "1,0,", "2,1,"), path)
  expect_equal(.pex_read_data_file(path), data.frame(time = 1:2, event = 0:1))
})

test_that(".pex_read_data_file names what it cannot read", {
  read <- function(lines) {
    path <- tempfile(fileext = ".csv")
    writeLines(lines, path)
    .pex_read_data_file(path)
  }
  expect_error(read(character(0)), "The file is empty.", fixed = TRUE)
  expect_error(read(c("", "  ")), "The file is empty.", fixed = TRUE)
  expect_error(read(c("time,event", "1,0", "2,1,3")),
               "Line 3 of the file has 3 values, but its first line names 2 columns.", fixed = TRUE)
  expect_error(read(c("time,arm", "1,\"A", "2,B")),
               "Line 2 of the file has a quote that does not close on the same line.", fixed = TRUE)
  expect_error(read(c("time", "1", "2")),
               "The file has only one column: separate the columns with commas, semicolons or tabs.",
               fixed = TRUE)
  expect_error(read("time,event"), "The file has no rows below its first line.", fixed = TRUE)
  expect_error(read(c("time,time", "1,0")),
               "Every column needs a name of its own in the first line of the file.", fixed = TRUE)
  expect_error(read(c("time,,event", "1,2,0")),
               "Every column needs a name of its own in the first line of the file.", fixed = TRUE)
})

test_that(".pex_read_data_file reads one column when asked to", {
  path <- tempfile(fileext = ".csv")
  writeLines(c("hr", "0.8", "", "0.9 "), path)
  expect_equal(.pex_read_data_file(path, min_columns = 1L), data.frame(hr = c(0.8, 0.9)))
  expect_error(.pex_read_data_file(path), "The file has only one column", fixed = TRUE)
  writeLines(c("hr,", "0.8,", "0.9,"), path)
  expect_equal(.pex_read_data_file(path, min_columns = 1L), data.frame(hr = c(0.8, 0.9)))
})

test_that(".pex_read_data_file reads Latin-1 and keeps numbers written with commas as text", {
  path <- tempfile(fileext = ".csv")
  writeLines(c("time;event", "1,5;1", "2;0"), path)
  expect_identical(.pex_read_data_file(path)$time, c("1,5", "2"))
  writeBin(c(as.raw(c(0xef, 0xbb, 0xbf)), charToRaw("time,arm\n\n1,A\n2,B"), as.raw(0xe9),
             charToRaw("\n")), path)
  x <- .pex_read_data_file(path)
  expect_named(x, c("time", "arm"))
  expect_identical(charToRaw(x$arm[2]), as.raw(c(0x42, 0xc3, 0xa9)))
})

test_that(".pex_read_data_file reads a Windows spreadsheet's quotes, dashes and euro sign", {
  skip_if(isTRUE(l10n_info()[["Latin-1"]]), "a Latin-1 session reads these bytes as its own")
  path <- tempfile(fileext = ".csv")
  on.exit(unlink(path), add = TRUE)
  writeBin(c(charToRaw("time,arm\n1,"), as.raw(c(0x93, 0x41, 0x94, 0x20, 0x96, 0x20, 0x80, 0x92)),
             charToRaw("\n2,B\n")), path)
  expect_identical(.pex_read_data_file(path)$arm,
                   c(intToUtf8(c(0x201c, 0x41, 0x201d, 0x20, 0x2013, 0x20, 0x20ac, 0x2019)), "B"))
})

test_that(".pex_read_data_file keeps as text a column with a value only R reads as a number", {
  path <- tempfile(fileext = ".csv")
  writeLines(c("time,event,arm,flag,size", "1e,1,0x1A,TRUE,1", "2,0,7,FALSE,2.5",
               "3,1e,8,TRUE,Inf"), path)
  x <- .pex_read_data_file(path)
  expect_identical(x$time, c("1e", "2", "3"))
  expect_identical(x$event, c("1", "0", "1e"))
  expect_identical(x$arm, c("0x1A", "7", "8"))
  expect_identical(x$flag, c(TRUE, FALSE, TRUE))
  expect_identical(x$size, c(1, 2.5, Inf))
})

test_that(".pex_read_data_file leaves out the rows' names when asked to", {
  read <- function(lines, ...) {
    path <- tempfile(fileext = ".csv")
    writeLines(lines, path)
    .pex_read_data_file(path, ...)
  }
  want <- data.frame(A = c(0.5, 0.6), B = c(0.3, 0.4))
  csv <- c("\"\",\"A\",\"B\"", "\"1\",0.5,0.3", "\"2\",0.6,0.4")
  table <- c("\"A\" \"B\"", "\"s1\" 0.5 0.3", "\"s2\" 0.6 0.4")
  pandas <- c(",A,B", "0,0.5,0.3", "1,0.6,0.4")
  for (lines in list(csv, table, pandas)) {
    x <- read(lines, min_columns = 1L, row_names = TRUE)
    expect_identical(attr(x, "row_names"), TRUE)
    attr(x, "row_names") <- NULL
    expect_equal(x, want)
  }
  plain <- read(c("A,B", "0.5,0.3", "0.6,0.4"), row_names = TRUE)
  expect_null(attr(plain, "row_names"))
  expect_equal(plain, want)
  expect_null(attr(read(c(",A,B", ",0.5,0.3", ",0.6,0.4"), row_names = TRUE), "row_names"))
  expect_error(read(c("A,B", "1,2,", "3,4,"), row_names = TRUE),
               "Line 2 of the file has 3 values, but its first line names 2 columns.",
               fixed = TRUE)
  expect_error(read(csv), "Every column needs a name of its own in the first line of the file.",
               fixed = TRUE)
  expect_error(read(table), "Line 2 of the file has 3 values, but its first line names 2 columns.",
               fixed = TRUE)
})

test_that("the page's messages name the line pasted or the line of the file", {
  expect_equal(.pex_fit_message("pex_fit_survival(): row 2 of 'time' is missing.", c(2L, 4L, 5L)),
               "Line 4 of the file: 'time' is missing.")
  expect_equal(.pex_rebuild_message("pex_reconstruct_ipd(): 'curve' needs at least one point after time 0."),
               "The points need at least one point after time 0.")
  expect_equal(.pex_rebuild_message(
    "pex_reconstruct_ipd(): times in 'at_risk' must increase: row 2 has 6 after 6.", 1:3, c(2L, 5L)),
    "Times in the numbers at risk must increase: line 5 has 6 after 6.")
  expect_equal(.pex_rebuild_message(paste(
    "pex_reconstruct_ipd(): 'events' must be one whole number from 0 to the 120 people at the",
    "start, or NULL.")),
    "The total number of events must be one whole number from 0 to the 120 people at the start.")
})

test_that(".pex_place_formula puts a formula into a curve or a transition", {
  m <- pex_example("cancer_psm")
  out <- .pex_place_formula(m, "New drug", "surv_weibull(time, a, b)", state = "Progressed")
  cv <- out$curves
  expect_equal(cv$expression[cv$strategy == "New drug" & cv$state == "Progressed"],
               "surv_weibull(time, a, b)")
  expect_equal(cv[-4L, ], m$curves[-4L, ], ignore_attr = TRUE)
  x <- unclass(m)
  x$curves <- x$curves[x$curves$strategy != "New drug", ]
  out <- .pex_place_formula(.pex_as_model(x), "New drug", "surv_exponential(time, r)",
                            state = "Progression-free")
  expect_equal(out$curves$expression[out$curves$strategy == "New drug"], "surv_exponential(time, r)")
  expect_error(.pex_place_formula(m, "Nope", "1", state = "Progressed"),
               "There is no strategy 'Nope'.", fixed = TRUE)
  expect_error(.pex_place_formula(m, "New drug", "1", state = ""), "Choose the state of the curve.",
               fixed = TRUE)
  expect_error(.pex_place_formula(m, "New drug", "1", state = "Dead"),
               "'Dead' is not an alive state of the model.", fixed = TRUE)

  h <- pex_test_three_state()
  out <- .pex_place_formula(h, "New", "tp_weibull(time_in_state, cycle_length, s, l)",
                            from = "Sick", to = "Dead")
  tr <- out$transitions
  expect_equal(tr$expression[tr$strategy == "New" & tr$from == "Sick" & tr$to == "Dead"],
               "tp_weibull(time_in_state, cycle_length, s, l)")
  expect_equal(tr[tr$strategy == "Old", ], h$transitions[h$transitions$strategy == "Old", ],
               ignore_attr = TRUE)
  out <- .pex_place_formula(h, "Old", "0.05", from = "Dead", to = "Sick")
  expect_equal(nrow(out$transitions), nrow(h$transitions) + 1L)
  expect_error(.pex_place_formula(h, "New", "1", from = "Sick"),
               "Choose the states the transition goes from and to.", fixed = TRUE)
  expect_error(.pex_place_formula(h, "New", "1", from = "Sick", to = "Nowhere"),
               "'Nowhere' is not a state of the model.", fixed = TRUE)
})

test_that("the fit page fits curves to a file and puts one into a partitioned survival model", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  skip_if_not_installed("jsonlite")
  path <- tempfile(fileext = ".csv")
  utils::write.csv(flexsurv::bc[, c("recyrs", "censrec", "group")], path, row.names = FALSE)
  bc <- utils::read.csv(path)
  initial <- pex_example("cancer_psm")
  shiny::testServer(.pex_server(initial), {
    session$flushReact()
    session$setInputs(fit_source = "file", fit_file = list(datapath = path, name = "bc.csv"))
    expect_match(output$fit_file_note$html, "686 rows and 3 columns", fixed = TRUE)
    expect_equal(fit_page$data(), bc)
    session$setInputs(fit_name = "rfs", fit_dists = c("exponential", "weibull"), fit_run = 1)
    expect_null(fit_page$fits())
    expect_match(output$fit_note$html, "Choose the unit of the times.", fixed = TRUE)
    session$setInputs(fit_unit = "years", fit_run = 2)
    expect_match(output$fit_note$html, "Choose the column with the times.", fixed = TRUE)
    session$setInputs(fit_time = "recyrs", fit_run = 3)
    expect_match(output$fit_note$html, "Choose the column with the events.", fixed = TRUE)
    session$setInputs(fit_event = "censrec", fit_group = "group", fit_groups = character(0),
                      fit_run = 4)
    expect_match(output$fit_note$html, "Choose at least one group to fit.", fixed = TRUE)
    session$setInputs(fit_groups = "Poor", fit_run = 5)
    expect_equal(fit_page$fits(),
                 pex_fit_survival(bc[bc$group == "Poor", ], "recyrs", "censrec", "rfs",
                                  distributions = c("exponential", "weibull")))
    session$setInputs(fit_groups = c("Good", "Medium", "Poor"), fit_dists = character(0),
                      fit_run = 6)
    expect_match(output$fit_note$html, "Choose at least one distribution.", fixed = TRUE)
    session$setInputs(fit_dists = c("exponential", "weibull"), fit_run = 7)
    want <- pex_fit_survival(bc, "recyrs", "censrec", "rfs", group = "group",
                             distributions = c("exponential", "weibull"))
    expect_equal(fit_page$fits(), want)
    expect_match(output$fit_table, "Weibull.*exponential")
    expect_no_error(output$fit_plot)

    session$setInputs(fit_use = "weibull", fit_add = 1)
    m <- model()
    expect_true(all(want$weibull$parameters$name %in% m$parameters$name))
    expect_equal(nrow(m$correlations), nrow(initial$correlations) + 6L)
    expect_identical(m$curves, initial$curves)
    expect_match(output$fit_add_note$html, "4 parameters", fixed = TRUE)
    session$setInputs(undo = 1)
    expect_identical(model(), initial)

    session$setInputs(fit_pattern = "Poor", fit_strategy = "New drug", fit_state = "Progressed",
                      fit_place = 1)
    cv <- model()$curves
    formulas <- want$weibull$formulas
    expect_equal(cv$expression[cv$strategy == "New drug" & cv$state == "Progressed"],
                 formulas$survival[formulas$group == "Poor"])
    expect_true(all(want$weibull$parameters$name %in% model()$parameters$name))
    expect_match(output$fit_add_note$html, "is now", fixed = TRUE)
    session$setInputs(undo = 2)
    expect_identical(model(), initial)

    session$setInputs(fit_time = "group", fit_run = 8)
    expect_match(output$fit_note$html, "'group' must hold numbers.", fixed = TRUE)
  })
})

test_that("the fit page rebuilds published curves and puts a probability into a Markov model", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  skip_if_not_installed("jsonlite")
  new_curve <- data.frame(time = c(3, 3, 7, 7, 10, 10, 15, 15, 21, 21, 26, 26, 30),
                          survival = c(1, .94, .94, .85, .85, .79, .79, .68, .68, .58, .58, .52, .52))
  new_risk <- data.frame(time = c(0, 6, 12, 18, 24), n = c(120, 107, 89, 75, 61))
  old_curve <- data.frame(time = c(2, 2, 5, 5, 9, 9, 14, 14, 20, 20, 25, 25, 30),
                          survival = c(1, .9, .9, .78, .78, .7, .7, .57, .57, .46, .46, .4, .4))
  old_risk <- data.frame(time = c(0, 6, 12, 18, 24), n = c(120, 90, 70, 52, 38))
  text <- function(x) paste(x[[1]], x[[2]], sep = "\t", collapse = "\n")
  shiny::testServer(.pex_server(pex_test_three_state()), {
    session$flushReact()
    session$setInputs(fit_source = "published", fit_unit = "months", fit_run = 1)
    expect_match(output$fit_note$html, "Rebuild at least one published curve first.", fixed = TRUE)
    session$setInputs(rb_name = "New", rb_points = paste0("time\tsurvival\n", text(new_curve)),
                      rb_at_risk = text(new_risk), rb_events = 53, rb_percent = FALSE, rb_add = 1)
    expect_equal(fit_page$rebuilt()$New, pex_reconstruct_ipd(new_curve, new_risk, 53))
    expect_match(output$rb_note$html, "Rebuilt 120 people, 53 with an event, for 'New'.",
                 fixed = TRUE)
    session$setInputs(rb_name = " ", rb_points = text(old_curve), rb_at_risk = text(old_risk),
                      rb_events = NA, rb_add = 2)
    expect_named(fit_page$rebuilt(), c("New", "Curve 2"))
    expect_equal(fit_page$rebuilt()[["Curve 2"]],
                 suppressWarnings(pex_reconstruct_ipd(old_curve, old_risk)))
    expect_match(output$rb_table, "New", fixed = TRUE)

    session$setInputs(rb_name = "Bad", rb_points = "time survival\n0 1\n-1 0.9\n3 0.8", rb_add = 3)
    expect_match(output$rb_note$html, "Times in the points must be 0 or more: line 3 has -1.",
                 fixed = TRUE)
    session$setInputs(rb_points = "0 100\n5 90", rb_add = 4)
    expect_match(output$rb_note$html, "tick Percentages for readings from 0 to 100", fixed = TRUE)
    session$setInputs(rb_points = "0 1\n5 0.9", rb_at_risk = "0 120\n2 130", rb_add = 5)
    expect_match(output$rb_note$html, "Numbers at risk cannot increase: line 2 has 130 after 120.",
                 fixed = TRUE)
    session$setInputs(rb_points = "0 100\n5 90\n10 80", rb_at_risk = "0 50", rb_percent = TRUE,
                      rb_add = 6)
    expect_equal(fit_page$rebuilt()$Bad,
                 pex_reconstruct_ipd(data.frame(time = c(0, 5, 10), survival = c(1, 0.9, 0.8)),
                                     data.frame(time = 0, n = 50)))
    expect_named(fit_page$rebuilt(), c("New", "Curve 2", "Bad"))

    session$setInputs(fit_name = "pfs", fit_groups = c("Curve 2", "New"), fit_dists = "weibull",
                      fit_clock = "time_in_state", fit_run = 2)
    r <- fit_page$rebuilt()
    data <- rbind(data.frame(time = r$New$time, event = r$New$event, arm = "New"),
                  data.frame(time = r[["Curve 2"]]$time, event = r[["Curve 2"]]$event,
                             arm = "Curve 2"))
    want <- pex_fit_survival(data, "time", "event", "pfs", group = "arm", distributions = "weibull",
                             unit = "months", clock = "time_in_state")
    expect_equal(fit_page$fits(), want)

    session$setInputs(fit_use = "weibull", fit_pattern = "New", fit_strategy = "New",
                      fit_from = "Sick", fit_to = "Dead", fit_place = 1)
    tr <- model()$transitions
    formulas <- want$weibull$formulas
    expect_equal(tr$expression[tr$strategy == "New" & tr$from == "Sick" & tr$to == "Dead"],
                 formulas$probability[formulas$arm == "New"])

    session$setInputs(set_type = "psm")
    before <- model()
    session$setInputs(fit_state = "Sick", fit_place = 2)
    expect_identical(model(), before)
    expect_match(output$fit_add_note$html,
                 "This curve uses the time since entering a state, which the curves of a partitioned survival model cannot: fit it again.",
                 fixed = TRUE)

    session$setInputs(rb_clear = 1)
    expect_length(fit_page$rebuilt(), 0L)
  })
})

test_that("a saved file keeps the fit page's data, choices and fits", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  skip_if_not_installed("jsonlite")
  path <- tempfile(fileext = ".csv")
  utils::write.csv(flexsurv::bc[, c("recyrs", "censrec", "group")], path, row.names = FALSE)
  saved <- tempfile(fileext = ".json")
  want <- NULL
  shiny::testServer(.pex_server(pex_example("cancer_psm")), {
    session$flushReact()
    session$setInputs(fit_source = "file", fit_file = list(datapath = path, name = "bc.csv"),
                      fit_unit = "years", fit_time = "recyrs", fit_event = "censrec",
                      fit_name = "rfs", fit_dists = c("exponential", "weibull"), fit_run = 1)
    want <<- fit_page$fits()
    file.copy(output$dl_json, saved, overwrite = TRUE)
  })
  expect_false(is.null(want))
  expect_identical(pex_read_json(saved), pex_example("cancer_psm"))
  shiny::testServer(.pex_server(pex_test_three_state()), {
    session$flushReact()
    session$setInputs(open_file = list(datapath = saved, name = "saved.json"))
    expect_equal(fit_page$data(), utils::read.csv(path))
    expect_equal(fit_page$fits(), want)
    expect_match(output$fit_file_note$html, "kept in the model's file", fixed = TRUE)
  })
})

test_that("the fit page checks percentages and names the lines of a file", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  skip_if_not_installed("jsonlite")
  path <- tempfile(fileext = ".csv")
  writeLines(c("t,d,arm", "1.5,1,A", "", "2,0,", "0,1,B", "3,1,B"), path)
  shiny::testServer(.pex_server(pex_test_three_state()), {
    session$flushReact()
    session$setInputs(fit_source = "published", rb_points = "0 1\n5 0.9", rb_at_risk = "0 50",
                      rb_percent = TRUE, rb_add = 1)
    expect_match(output$rb_note$html,
                 "Percentages is ticked, but every survival reading is 1 or less", fixed = TRUE)
    session$setInputs(rb_points = "0 100\n5 120", rb_add = 2)
    expect_match(output$rb_note$html,
                 "With Percentages ticked, survival readings go from 0 to 100: line 2 has 120.",
                 fixed = TRUE)
    expect_length(fit_page$rebuilt(), 0L)
    session$setInputs(fit_source = "file", fit_file = list(datapath = path, name = "x.csv"),
                      fit_unit = "years", fit_time = "t", fit_event = "d", fit_group = "arm",
                      fit_groups = c("A", "B"), fit_name = "", fit_dists = "exponential",
                      fit_run = 1)
    expect_match(output$fit_note$html, "Line 4 of the file has no group in 'arm'", fixed = TRUE)
    session$setInputs(fit_group = "", fit_run = 2)
    expect_match(output$fit_note$html, "Name the parameters", fixed = TRUE)
    session$setInputs(fit_name = "os", fit_run = 3)
    expect_match(output$fit_note$html,
                 "Line 5 of the file: 't' is 0, but times must be numbers above 0.", fixed = TRUE)
    writeLines(c("t;d", "1,5;1", "2;0"), path)
    session$setInputs(fit_file = list(datapath = path, name = "w.csv"), fit_run = 4)
    expect_match(output$fit_note$html,
                 paste("The column 't' has numbers written with commas (line 2 has '1,5'): write",
                       "numbers with a decimal point and no thousands separators."), fixed = TRUE)
    writeLines(c("t,d", "1.5,1", "2,0", "3,1"), path)
    session$setInputs(fit_file = list(datapath = path, name = "y.csv"), fit_run = 5)
    expect_match(output$fit_note$html, "Fitted to 3 people from the file, with 2 events",
                 fixed = TRUE)
    expect_no_match(output$fit_note$html, "Warning", fixed = TRUE)
    writeLines(c("t", "1", "2"), path)
    session$setInputs(fit_file = list(datapath = path, name = "z.csv"), fit_run = 6)
    expect_match(output$fit_file_note$html, "only one column", fixed = TRUE)
    expect_null(fit_page$data())
    expect_match(output$fit_note$html, "Choose a file with one row per person.", fixed = TRUE)
  })
})

test_that("the fit page draws the hazards and the log cumulative hazards", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  skip_if_not_installed("jsonlite")
  expect_match(as.character(.pex_ui()), "id=\"fit_plot_type\"", fixed = TRUE)
  path <- tempfile(fileext = ".csv")
  utils::write.csv(flexsurv::bc[, c("recyrs", "censrec", "group")], path, row.names = FALSE)
  shiny::testServer(.pex_server(pex_example("cancer_psm")), {
    session$flushReact()
    session$setInputs(fit_source = "file", fit_file = list(datapath = path, name = "bc.csv"))
    session$setInputs(fit_unit = "years", fit_time = "recyrs", fit_event = "censrec",
                      fit_group = "group", fit_groups = c("Good", "Poor"), fit_name = "rfs",
                      fit_dists = c("weibull", "gompertz"), fit_run = 1)
    expect_named(fit_page$fits(), c("weibull", "gompertz"))
    plots <- character(0)
    for (type in c("survival", "hazard", "cloglog")) {
      session$setInputs(fit_plot_type = type)
      plots[type] <- output$fit_plot$src
    }
    expect_match(plots, "^data:image/png;base64,")
    expect_length(unique(plots), 3L)
    session$setInputs(fit_plot_type = "hazard_smooth")
    expect_false(output$fit_plot$src %in% plots)
    session$setInputs(fit_plot_type = "cloglog_fit")
    expect_false(output$fit_plot$src %in% plots)
  })
})

test_that("the app has a step to fit survival curves", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  html <- as.character(.pex_ui())
  expect_match(html, "6a. Fit survival curves", fixed = TRUE)
  for (id in c("fit_file", "rb_points", "rb_at_risk", "fit_run", "fit_plot", "fit_place")) {
    expect_match(html, paste0("id=\"", id, "\""), fixed = TRUE)
  }
})

test_that("the fit page offers cure models in both views", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  html <- as.character(.pex_fit_ui())
  expect_match(html, "id=\"fit_cure\"", fixed = TRUE)
  for (choice in c("<option value=\"none\" selected>None</option>",
                   "<option value=\"mixture\">Mixture cure model</option>",
                   "<option value=\"non_mixture\">Non-mixture cure model</option>")) {
    expect_match(html, choice, fixed = TRUE)
  }
  # The guided view hides only the parts marked as expert options.
  expect_false(grepl("pex-expert", html, fixed = TRUE))
  expect_match(paste(.pex_guided_text$fit, collapse = " "), "cure fraction", fixed = TRUE)
})

test_that("the fit page fits cure models and puts in the formula of the group chosen", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  skip_if_not_installed("jsonlite")
  path <- tempfile(fileext = ".csv")
  utils::write.csv(flexsurv::bc[, c("recyrs", "censrec", "group")], path, row.names = FALSE)
  bc <- utils::read.csv(path)
  initial <- pex_example("cancer_psm")
  num <- \(v) formatC(v, digits = 3, format = "fg", flag = "#")
  shiny::testServer(.pex_server(initial), {
    session$flushReact()
    session$setInputs(fit_source = "file", fit_file = list(datapath = path, name = "bc.csv"))
    session$setInputs(fit_unit = "years", fit_time = "recyrs", fit_event = "censrec",
                      fit_group = "group", fit_groups = c("Good", "Medium", "Poor"),
                      fit_name = "rfs", fit_dists = c("weibull", "lognormal"),
                      fit_cure = "mixture", fit_run = 1)
    want <- pex_fit_survival(bc, "recyrs", "censrec", "rfs", group = "group",
                             distributions = c("weibull", "lognormal"), cure = "mixture")
    expect_equal(fit_page$fits(), want)
    expect_match(output$fit_table, "mixture cure, lognormal", fixed = TRUE)
    session$setInputs(fit_use = "weibull")
    expect_match(output$fit_formulas, "Cure fraction (95% interval)", fixed = TRUE)
    cf <- want$weibull$cure_fraction
    expect_match(output$fit_formulas, paste0(num(cf$estimate[2]), " (", num(cf$lower[2]), " to ",
                                             num(cf$upper[2]), ")"), fixed = TRUE)
    session$setInputs(fit_pattern = "Medium", fit_strategy = "New drug",
                      fit_state = "Progressed", fit_place = 1)
    cv <- model()$curves
    expect_equal(cv$expression[cv$strategy == "New drug" & cv$state == "Progressed"],
                 want$weibull$formulas$survival[2])
    session$setInputs(undo = 1)
    expect_identical(model(), initial)

    session$setInputs(fit_group = "", fit_dists = "weibull", fit_cure = "non_mixture",
                      fit_run = 2)
    one <- pex_fit_survival(bc, "recyrs", "censrec", "rfs", distributions = "weibull",
                            cure = "non_mixture")
    expect_equal(fit_page$fits(), one)
    session$setInputs(fit_pattern = "", fit_place = 2)
    cv <- model()$curves
    expect_equal(cv$expression[cv$strategy == "New drug" & cv$state == "Progressed"],
                 one$weibull$formulas$survival)
  })
})

test_that("the fit page offers spline curves in both views", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  html <- as.character(.pex_fit_ui())
  for (id in c("fit_spline_scales", "fit_spline_knots")) {
    expect_match(html, paste0("id=\"", id, "\""), fixed = TRUE)
  }
  for (choice in c("value=\"spline\"", "value=\"spline_odds\"", "value=\"spline_normal\"",
                   "name=\"fit_spline_knots\" value=\"1\" checked=\"checked\"",
                   "name=\"fit_spline_knots\" value=\"2\" checked=\"checked\"",
                   "name=\"fit_spline_knots\" value=\"5\"/>")) {
    expect_match(html, choice, fixed = TRUE)
  }
  expect_false(grepl("name=\"fit_spline_scales\" value=\"spline\" checked", html, fixed = TRUE))
  expect_match(html, "data-display-if=\"input.fit_cure == &#39;none&#39;\"", fixed = TRUE)
  expect_false(grepl("pex-expert", html, fixed = TRUE))
  expect_match(paste(.pex_guided_text$fit, collapse = " "), "spline", fixed = TRUE)
})

test_that("the fit page fits each spline scale with each number of knots chosen", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  skip_if_not_installed("jsonlite")
  path <- tempfile(fileext = ".csv")
  utils::write.csv(flexsurv::bc[, c("recyrs", "censrec", "group")], path, row.names = FALSE)
  bc <- utils::read.csv(path)
  initial <- pex_example("cancer_psm")
  shiny::testServer(.pex_server(initial), {
    session$flushReact()
    session$setInputs(fit_source = "file", fit_file = list(datapath = path, name = "bc.csv"))
    session$setInputs(fit_unit = "years", fit_time = "recyrs", fit_event = "censrec",
                      fit_group = "group", fit_groups = c("Good", "Medium", "Poor"),
                      fit_name = "rfs", fit_dists = "weibull",
                      fit_spline_scales = c("spline_odds", "spline"),
                      fit_spline_knots = c("2", "1"), fit_run = 1)
    want <- pex_fit_survival(bc, "recyrs", "censrec", "rfs", group = "group",
                             distributions = c("weibull", "spline_1", "spline_2", "spline_odds_1",
                                               "spline_odds_2"))
    expect_equal(fit_page$fits(), want)
    expect_match(output$fit_table, "spline, odds scale, 2 internal knots", fixed = TRUE)
    session$setInputs(fit_dists = character(0), fit_spline_knots = character(0), fit_run = 2)
    expect_match(output$fit_note$html,
                 "Choose the number of internal knots of the spline curves.", fixed = TRUE)
    session$setInputs(fit_spline_scales = character(0), fit_run = 3)
    expect_match(output$fit_note$html, "Choose at least one distribution.", fixed = TRUE)
    session$setInputs(fit_dists = "weibull", fit_spline_scales = "spline_normal",
                      fit_spline_knots = "1", fit_cure = "mixture", fit_run = 4)
    expect_equal(names(fit_page$fits()), "weibull")
    expect_equal(attr(fit_page$fits(), "data")$cure, "mixture")
    session$setInputs(fit_dists = character(0), fit_run = 5)
    expect_match(output$fit_note$html, "Choose at least one distribution.", fixed = TRUE)
  })
})

test_that("the fit page has a card that makes a curve from its parameters, in both views", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  html <- as.character(.pex_fit_ui())
  expect_match(html, "A curve from its parameters", fixed = TRUE)
  expect_match(html, "or make a curve from its published parameters", fixed = TRUE)
  ids <- c("pc_name", "pc_dist", "pc_unit", "pc_clock", "pc_cure", "pc_link", "pc_theta",
           "pc_exponential_rate", "pc_weibull_shape", "pc_weibull_scale", "pc_weibull_ph_shape",
           "pc_weibull_ph_scale", "pc_gompertz_shape", "pc_gompertz_rate",
           "pc_loglogistic_shape", "pc_loglogistic_scale", "pc_lognormal_meanlog",
           "pc_lognormal_sdlog", "pc_gamma_shape", "pc_gamma_rate", "pc_gengamma_mu",
           "pc_gengamma_sigma", "pc_gengamma_Q", "pc_spline_knots", "pc_spline_gammas", "pc_cov",
           "pc_make", "pc_note", "pc_plot")
  for (id in ids) expect_match(html, paste0("id=\"", id, "\""), fixed = TRUE)
  for (choice in c("<option value=\"weibull\" selected>Weibull</option>",
                   "<option value=\"spline_normal\">spline, normal scale</option>",
                   "<option value=\"\" selected>Choose the unit</option>",
                   "<option value=\"identity\">Identity</option>")) {
    expect_match(html, choice, fixed = TRUE)
  }
  for (s in c("S(t) = exp(-rate * t)", "S(t) = exp(-(t / scale)^shape)",
              "S(t) = exp(-scale * t^shape)", "S(t) = 1 / (1 + (t / scale)^shape)",
              "S(t) = 1 - Phi((log(t) - meanlog) / sdlog)", "S(t) = exp(-exp(s(x)))",
              "S(t) = 1 / (1 + exp(s(x)))", "S(t) = Phi(-s(x))")) {
    expect_match(html, s, fixed = TRUE)
  }
  conds <- regmatches(html, gregexpr("data-display-if=\"[^\"]*\"", html))[[1L]]
  conds <- sub("^data-display-if=\"(.*)\"$", "\\1", conds)
  entities <- c("&#39;" = "'", "&gt;" = ">", "&lt;" = "<", "&quot;" = "\"", "&amp;" = "&")
  for (k in names(entities)) conds <- gsub(k, entities[[k]], conds, fixed = TRUE)
  splines <- "['spline', 'spline_odds', 'spline_normal']"
  for (cond in c("input.pc_dist == 'weibull'", "input.pc_dist == 'gengamma'",
                 "input.pc_dist == 'spline_odds'", paste0(splines, ".indexOf(input.pc_dist) >= 0"),
                 paste0(splines, ".indexOf(input.pc_dist) < 0"), "input.pc_cure != 'none'",
                 "input.fit_use != 'parameters'")) {
    expect_true(cond %in% conds, label = cond)
  }
  expect_false(grepl("pex-expert", html, fixed = TRUE))
  expect_match(paste(.pex_guided_text$fit, collapse = " "), "A curve from its parameters",
               fixed = TRUE)
})

test_that(".pex_read_number and .pex_read_numbers read numbers as typed or copied", {
  expect_identical(.pex_read_number(" 1.2 ", "the value of shape"), 1.2)
  expect_identical(.pex_read_number("-2.5e-3", "the value of shape"), -0.0025)
  expect_identical(.pex_read_number(".5", "the value of shape"), 0.5)
  expect_identical(.pex_read_number("−0.25", "the value of shape"), -0.25)
  expect_error(.pex_read_number("", "the value of shape"), "Type the value of shape.",
               fixed = TRUE)
  expect_error(.pex_read_number(NULL, "the cure fraction"), "Type the cure fraction.",
               fixed = TRUE)
  expect_error(.pex_read_number("1,2", "the value of shape"),
               paste("The value of shape, '1,2', is not a number: write numbers with a decimal",
                     "point and no thousands separators."), fixed = TRUE)
  expect_error(.pex_read_number("0x1A", "the value of shape"),
               "The value of shape, '0x1A', is not a number.", fixed = TRUE)
  expect_error(.pex_read_number("1.2 1.3", "the cure fraction"),
               "The cure fraction, '1.2 1.3', is not a number.", fixed = TRUE)
  expect_identical(.pex_read_numbers("-1 1;3", "the knots"), c(-1, 1, 3))
  expect_identical(.pex_read_numbers(" -1, 1, 3 ", "the knots"), c(-1, 1, 3))
  expect_identical(.pex_read_numbers("−1 1\t3\n", "the knots"), c(-1, 1, 3))
  expect_error(.pex_read_numbers(" ", "the knots"), "Type the knots, separated by spaces.",
               fixed = TRUE)
  expect_error(.pex_read_numbers("-1 1,5 3", "the knots"),
               paste("'1,5' in the knots is not a number: write numbers with a decimal point,",
                     "separated by spaces."), fixed = TRUE)
  expect_error(.pex_read_numbers("-2 x 0.1", "the coefficients"),
               "'x' in the coefficients is not a number.", fixed = TRUE)
})

test_that(".pex_curve_message gives the messages of pex_survival_curve in the page's words", {
  msg <- \(...) .pex_curve_message(tryCatch(pex_survival_curve(...), error = conditionMessage))
  expect_identical(msg("os", "weibull", shape = 1.2, scale = 18, theta = 0, cure = "mixture"),
                   paste("The cure fraction must be between 0 and 1, and not 0 or 1 with the",
                         "logistic link."))
  expect_identical(msg("os", "spline", gamma0 = -2, gamma1 = 1, knots = c(1, -1)),
                   "The knots must be at least two finite numbers in increasing order.")
  named <- \(v, n) matrix(v, 2, 2, dimnames = list(n, n))
  expect_identical(msg("os", "weibull", shape = 1.2, scale = 18,
                       cov = named(c(1, 0, 0, 1), c("a", "b"))),
                   paste("Name the rows and columns of the covariance matrix alike, after the",
                         "curve's parameters ('shape' and 'scale')."))
  expect_identical(msg("os", "weibull", shape = 1.2, scale = 18,
                       cov = named(c(1, 2, 2, 1), c("shape", "scale"))),
                   paste("The covariance matrix is not positive definite: no parameters can have",
                         "all of these variances and covariances at once."))
  expect_identical(.pex_curve_message("pex_survival_curve(): 'shape' must be above 0."),
                   "'shape' must be above 0.")
})

test_that(".pex_curve_landmarks gives the median and the survival at the end of the horizon", {
  x <- pex_survival_curve("os", "weibull", shape = 1.2, scale = 60, unit = "months")
  got <- .pex_curve_landmarks(x, 15)
  expect_equal(got$median, 60 * log(2)^(1 / 1.2), tolerance = 1e-9)
  expect_equal(got$end, exp(-(180 / 60)^1.2), tolerance = 1e-12)
  y <- pex_survival_curve("os", "weibull", shape = 1.2, scale = 18, theta = 0.6,
                          cure = "mixture", unit = "months", clock = "time_in_state")
  got <- .pex_curve_landmarks(y, 15)
  expect_identical(got$median, NA_real_)
  expect_equal(got$end, 0.6 + 0.4 * exp(-(180 / 18)^1.2), tolerance = 1e-12)
})

test_that(".pex_curve_choices puts the curve made first, then the fitted curves by AIC", {
  curve <- pex_survival_curve("os", "weibull", shape = 1.2, scale = 60, unit = "months")
  fits <- pex_fit_survival(flexsurv::bc, "recyrs", "censrec", "rfs",
                           distributions = c("exponential", "weibull"))
  expect_identical(.pex_curve_choices(NULL, curve),
                   c("Weibull, from its parameters" = "parameters"))
  expect_identical(.pex_curve_choices(fits, NULL),
                   c(Weibull = "weibull", exponential = "exponential"))
  expect_identical(.pex_curve_choices(fits, curve),
                   c("Weibull, from its parameters" = "parameters", Weibull = "weibull",
                     exponential = "exponential"))
  expect_identical(.pex_curve_choices(NULL, NULL), character(0))
})

test_that("the fit page makes a curve from Stata's estimates", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  skip_if_not_installed("jsonlite")
  html <- as.character(.pex_fit_ui())
  for (id in c("pc_software", "pc_stata_ph_weibull_cons", "pc_stata_ph_weibull_ln_p",
               "pc_survreg_lognormal_log_scale", "pc_stata_aft_gengamma_kappa")) {
    expect_match(html, paste0("id=\"", id, "\""), fixed = TRUE)
  }
  expect_match(html, "S(t) = exp(-exp(cons) * t^exp(ln_p))", fixed = TRUE)
  shiny::testServer(.pex_server(pex_test_three_state()), {
    session$flushReact()
    session$setInputs(pc_name = "os", pc_software = "stata_ph", pc_dist = "weibull",
                      pc_unit = "months", pc_stata_ph_weibull_cons = "-3.9",
                      pc_stata_ph_weibull_ln_p = "0.26", pc_cov = "", pc_se = "", pc_make = 1)
    want <- pex_survival_curve("os", "weibull", cons = -3.9, ln_p = 0.26, unit = "months",
                               software = "stata_ph")
    expect_equal(fit_page$curve(), want)
    expect_match(output$pc_note$html, paste("converted from Stata's streg, proportional hazards",
                                            "metric to os_shape = 1.30 and os_scale = 0.0202."),
                 fixed = TRUE)
    session$setInputs(pc_dist = "gamma", pc_make = 2)
    expect_match(output$pc_note$html, "Choose the distribution.", fixed = TRUE)
  })
})
test_that(".pex_place_hr gives another strategy the curve with a hazard ratio", {
  h <- pex_test_three_state()
  out <- .pex_place_hr(h, "Old", "New", "tp_weibull(time, cycle_length, s, l)", 0.7, c(0.55, 0.89),
                       from = "Sick", to = "Dead")
  expect_equal(out$name, "hr_new_sick_dead")
  tr <- out$model$transitions
  expect_equal(tr$expression[tr$strategy == "New" & tr$from == "Sick" & tr$to == "Dead"],
               "apply_hr(tp_weibull(time, cycle_length, s, l), hr_new_sick_dead)")
  p <- out$model$parameters[out$model$parameters$name == "hr_new_sick_dead", ]
  expect_equal(p$dist, "lognormal")
  expect_equal(p$se, (log(0.89) - log(0.55)) / (2 * qnorm(0.975)))
  expect_equal(c(p$value, p$dsa_low, p$dsa_high), c(0.7, 0.55, 0.89))
  again <- .pex_place_hr(out$model, "Old", "New", "0.1", 0.8, from = "Sick", to = "Dead")
  p <- again$model$parameters[again$model$parameters$name == "hr_new_sick_dead", ]
  expect_equal(c(nrow(p), p$value), c(1, 0.8))
  expect_equal(p$dist, "fixed")
  expect_error(.pex_place_hr(h, "Old", "Old", "0.1", 0.7, from = "Sick", to = "Dead"),
               "other than the curve's own", fixed = TRUE)
  expect_error(.pex_place_hr(h, "Old", "New", "0.1", 0.95, c(0.55, 0.89), from = "Sick",
                             to = "Dead"), "is not inside its 95% interval", fixed = TRUE)
  expect_error(.pex_place_hr(h, "Old", "New", "0.1", 0, from = "Sick", to = "Dead"),
               "a number above 0", fixed = TRUE)

  m <- pex_example("cancer_psm")
  s <- m$strategies$name
  os <- m$curves$expression[m$curves$strategy == s[1] & m$curves$state == "Progressed"]
  psm <- .pex_place_hr(m, s[1], s[2], os, 0.5, state = "Progressed")
  cv <- psm$model$curves
  expect_equal(cv$expression[cv$strategy == s[2] & cv$state == "Progressed"],
               .pex_hr_formula(os, psm$name, TRUE))
  expect_equal(.pex_hr_formula("surv_weibull(time, a, b)", "hr", TRUE),
               "surv_weibull(time, a, b)^hr")
  expect_equal(.pex_hr_formula("0.5 * surv_exponential(time, r)", "hr", TRUE),
               "(0.5 * surv_exponential(time, r))^hr")
  named <- list(strategies = data.frame(name = c(s[1], "\u4e2d")), states = m$states)
  expect_equal(.pex_hr_name(named, "\u4e2d", "Progressed"), "hr_strategy2_progressed")
})

test_that("the fit page makes a curve from its parameters and puts it into a Markov model", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  skip_if_not_installed("jsonlite")
  initial <- pex_test_three_state()
  shiny::testServer(.pex_server(initial), {
    session$flushReact()
    session$setInputs(fit_add = 1)
    expect_match(output$fit_add_note$html,
                 "Fit the curves, or make a curve from its parameters, first.", fixed = TRUE)
    session$setInputs(pc_name = " ", pc_dist = "", pc_unit = "", pc_cure = "none",
                      pc_weibull_shape = "1.2", pc_weibull_scale = "", pc_cov = "", pc_make = 1)
    expect_match(output$pc_note$html, "Name the parameters, for example os for overall survival.",
                 fixed = TRUE)
    session$setInputs(pc_name = "os", pc_make = 2)
    expect_match(output$pc_note$html, "Choose the distribution.", fixed = TRUE)
    session$setInputs(pc_dist = "weibull", pc_make = 3)
    expect_match(output$pc_note$html, "Choose the unit of time of the parameters.", fixed = TRUE)
    session$setInputs(pc_unit = "months", pc_make = 4)
    expect_match(output$pc_note$html, "Type the value of scale.", fixed = TRUE)
    session$setInputs(pc_weibull_scale = "60,5", pc_make = 5)
    expect_match(output$pc_note$html, paste("The value of scale, '60,5', is not a number: write",
                                            "numbers with a decimal point"), fixed = TRUE)
    session$setInputs(pc_weibull_scale = "6O", pc_make = 6)
    expect_match(output$pc_note$html, "The value of scale, '6O', is not a number.", fixed = TRUE)
    expect_null(fit_page$curve())

    session$setInputs(pc_weibull_scale = "60", pc_make = 7)
    want <- pex_survival_curve("os", "weibull", shape = 1.2, scale = 60, unit = "months")
    expect_equal(fit_page$curve(), want)
    note <- output$pc_note$html
    expect_match(note, "Made the curve os: Weibull, parameters in months.", fixed = TRUE)
    expect_match(note, paste("Its survival falls to 50% at 44.2 months (3.68 years) and is 2.4%",
                             "at the end of the time horizon (15 years)."), fixed = TRUE)
    expect_match(note, paste("Without a covariance matrix, its parameters are fixed in the",
                             "probabilistic analysis."), fixed = TRUE)
    expect_no_error(output$pc_plot)

    session$setInputs(fit_use = "weibull", fit_add = 2)
    expect_match(output$fit_add_note$html, "Choose a curve.", fixed = TRUE)
    session$setInputs(fit_use = "parameters")
    expect_match(output$fit_params, "os_scale", fixed = TRUE)
    expect_match(output$fit_params, "fixed", fixed = TRUE)
    expect_false(grepl("NA", output$fit_params, fixed = TRUE))
    expect_match(output$fit_formulas, want$formulas$probability, fixed = TRUE)
    session$setInputs(fit_add = 3)
    m <- model()
    expect_equal(m$parameters$value[match(c("os_shape", "os_scale"), m$parameters$name)],
                 c(1.2, 60))
    expect_match(output$fit_add_note$html,
                 "The model now has the curve's 2 parameters (os_shape, os_scale).", fixed = TRUE)
    session$setInputs(undo = 1)
    expect_identical(model(), initial)

    session$setInputs(pc_clock = "time_in_state", pc_make = 8)
    in_state <- pex_survival_curve("os", "weibull", shape = 1.2, scale = 60, unit = "months",
                                   clock = "time_in_state")
    expect_equal(fit_page$curve(), in_state)
    session$setInputs(fit_strategy = "New", fit_from = "Healthy", fit_to = "Sick", fit_place = 1)
    tr <- model()$transitions
    expect_equal(tr$expression[tr$strategy %in% "New" & tr$from == "Healthy" & tr$to == "Sick"],
                 in_state$formulas$probability)
    session$setInputs(undo = 2)
    expect_identical(model(), initial)

    session$setInputs(pc_clock = "time",
                      pc_cov = "shape scale\nshape 0.004 -0.001\nscale -0.001 0.006", pc_make = 9)
    v <- matrix(c(0.004, -0.001, -0.001, 0.006), 2, 2,
                dimnames = list(c("shape", "scale"), c("shape", "scale")))
    expect_equal(fit_page$curve(),
                 pex_survival_curve("os", "weibull", shape = 1.2, scale = 60, unit = "months",
                                    cov = v))
    expect_equal(fit_page$curve()$parameters$dist, c("lognormal", "lognormal"))
    expect_false(grepl("Without a covariance matrix", output$pc_note$html, fixed = TRUE))
    session$setInputs(pc_cov = "shape scale\nshape 0.004 0.006\nscale 0.006 0.004", pc_make = 10)
    expect_match(output$pc_note$html, "The covariance matrix is not positive definite",
                 fixed = TRUE)
    expect_equal(fit_page$curve()$parameters$dist, c("lognormal", "lognormal"))

    session$setInputs(pc_clock = "time_in_state", pc_cov = "", pc_make = 11)
    session$setInputs(set_type = "psm")
    session$setInputs(fit_state = "Sick", fit_place = 2)
    expect_match(output$fit_add_note$html,
                 paste("This curve uses the time since entering a state, which the curves of a",
                       "partitioned survival model cannot: make it again."), fixed = TRUE)
  })
})

test_that("the fit page gives another strategy the curve with a hazard ratio", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  skip_if_not_installed("jsonlite")
  initial <- pex_test_three_state()
  shiny::testServer(.pex_server(initial), {
    session$flushReact()
    session$setInputs(pc_name = "os", pc_dist = "weibull", pc_unit = "months", pc_cure = "none",
                      pc_weibull_shape = "1.2", pc_weibull_scale = "60", pc_cov = "",
                      pc_clock = "time", pc_make = 1)
    session$setInputs(fit_use = "parameters", fit_strategy = "Old", fit_from = "Sick",
                      fit_to = "Dead", fit_hr_strategy = "New", fit_hr = "", fit_place = 1)
    expect_match(output$fit_add_note$html, "Type the hazard ratio.", fixed = TRUE)
    expect_identical(model(), initial)
    session$setInputs(fit_hr = "0.7", fit_hr_ci = "0.55 0.89", fit_place = 2)
    tr <- model()$transitions
    want <- fit_page$curve()$formulas$probability
    expect_equal(tr$expression[tr$strategy == "New" & tr$from == "Sick" & tr$to == "Dead"],
                 paste0("apply_hr(", want, ", hr_new_sick_dead)"))
    expect_equal(model()$parameters$dist[model()$parameters$name == "hr_new_sick_dead"],
                 "lognormal")
    expect_match(output$fit_add_note$html, "with the hazard ratio hr_new_sick_dead (lognormal",
                 fixed = TRUE)
    session$setInputs(undo = 1)
    expect_identical(model(), initial)
  })
})

test_that("the curve card reads standard errors as names and numbers", {
  expect_equal(.pex_read_named_numbers("shape 0.08, scale = 0.05", "x"),
               c(shape = 0.08, scale = 0.05))
  expect_equal(.pex_read_named_numbers("theta: 0.2\nshape 0.1", "x"), c(theta = 0.2, shape = 0.1))
  expect_error(.pex_read_named_numbers("shape", "the standard errors"), "'shape' is not")
  expect_error(.pex_read_named_numbers("shape 0,08", "x"), "decimal point")
})

test_that("the curve card refuses a curve it cannot draw and keeps the one made before", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  skip_if_not_installed("jsonlite")
  shiny::testServer(.pex_server(pex_test_three_state()), {
    session$flushReact()
    session$setInputs(pc_name = "os", pc_dist = "weibull", pc_unit = "months", pc_cure = "none",
                      pc_weibull_shape = "1.2", pc_weibull_scale = "60", pc_cov = "", pc_make = 1)
    made <- fit_page$curve()
    session$setInputs(pc_dist = "gengamma", pc_gengamma_mu = "0", pc_gengamma_sigma = "1",
                      pc_gengamma_Q = "1e-300", pc_make = 2)
    expect_match(output$pc_note$html,
                 paste("The curve's survival is not a number at some times before the end of the",
                       "time horizon: check its parameters."), fixed = TRUE)
    expect_identical(fit_page$curve(), made)
    session$setInputs(set_horizon = NA)
    session$setInputs(pc_dist = "weibull", pc_make = 3)
    expect_match(output$pc_note$html,
                 paste("Set the time horizon of the model first: the note and the plot of the",
                       "curve run to its end."), fixed = TRUE)
    expect_identical(fit_page$curve(), made)
    session$setInputs(set_horizon = 15)
    session$setInputs(pc_dist = "spline", pc_spline_knots = "-1 3", pc_spline_gammas = "-2",
                      pc_make = 4)
    expect_match(output$pc_note$html, paste("There are 2 knots, so the curve has 2 coefficients,",
                                            "gamma0 and gamma1; 1 is given."), fixed = TRUE)
  })
})

test_that("the curve card's note gives a large median in its unit and follows the horizon", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  skip_if_not_installed("jsonlite")
  shiny::testServer(.pex_server(pex_test_three_state()), {
    session$flushReact()
    session$setInputs(pc_name = "os", pc_dist = "exponential", pc_unit = "days", pc_cure = "none",
                      pc_exponential_rate = "0.0005", pc_cov = "", pc_make = 1)
    expect_match(output$pc_note$html, "falls to 50% at 1390 days (3.80 years)", fixed = TRUE)
    made <- fit_page$curve()
    session$setInputs(pc_dist = "spline", pc_spline_knots = "-1 1", pc_spline_gammas = "-2 0",
                      pc_make = 2)
    expect_match(output$pc_note$html,
                 "Gamma1, the second coefficient, must be above 0 for the curve to start at 1.",
                 fixed = TRUE)
    expect_identical(fit_page$curve(), made)
    session$setInputs(pc_dist = "weibull", pc_unit = "months", pc_weibull_shape = "1.2",
                      pc_weibull_scale = "60", pc_make = 3)
    session$setInputs(set_horizon = 30)
    expect_match(output$pc_note$html, "is 0.019% at the end of the time horizon (30 years)",
                 fixed = TRUE)
    session$setInputs(set_horizon = NA)
    expect_match(output$pc_note$html, "pex-check-error", fixed = TRUE)
    expect_match(output$pc_note$html,
                 paste("Set the time horizon of the model first: the note and the plot of the",
                       "curve run to its end."), fixed = TRUE)
  })
})

test_that("the fit page makes cure and spline curves for a partitioned survival model", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  skip_if_not_installed("jsonlite")
  path <- tempfile(fileext = ".csv")
  utils::write.csv(flexsurv::bc[, c("recyrs", "censrec", "group")], path, row.names = FALSE)
  initial <- pex_example("cancer_psm")
  shiny::testServer(.pex_server(initial), {
    session$flushReact()
    session$setInputs(pc_name = "pfs", pc_dist = "weibull", pc_unit = "years",
                      pc_cure = "mixture", pc_link = "logistic", pc_theta = "",
                      pc_weibull_shape = "1.2", pc_weibull_scale = "3", pc_cov = "", pc_make = 1)
    expect_match(output$pc_note$html, "Type the cure fraction.", fixed = TRUE)
    session$setInputs(pc_theta = "0", pc_make = 2)
    expect_match(output$pc_note$html,
                 "The cure fraction must be between 0 and 1, and not 0 or 1 with the logistic link.",
                 fixed = TRUE)
    session$setInputs(pc_theta = "0.2", pc_make = 3)
    expect_equal(fit_page$curve(),
                 pex_survival_curve("pfs", "weibull", shape = 1.2, scale = 3, theta = 0.2,
                                    cure = "mixture", unit = "years"))
    expect_match(output$pc_note$html,
                 "Made the curve pfs: mixture cure, Weibull, parameters in years.", fixed = TRUE)
    expect_match(output$pc_note$html, paste("Its survival falls to 50% at 2.95 years and is 20% at",
                                            "the end of the time horizon (20 years)."), fixed = TRUE)
    session$setInputs(fit_use = "parameters")
    expect_match(output$fit_formulas, "Cure fraction", fixed = TRUE)
    expect_match(output$fit_formulas, "0.200", fixed = TRUE)
    expect_false(grepl("95% interval", output$fit_formulas, fixed = TRUE))

    session$setInputs(pc_cov = "theta shape scale\ntheta 0.04 0 0\nshape 0 0.01 0\nscale 0 0 0.01",
                      pc_make = 4)
    expect_equal(fit_page$curve()$parameters$dist, c("normal", "lognormal", "lognormal"))
    expect_match(output$fit_formulas, "Cure fraction (95% interval)", fixed = TRUE)
    expect_match(output$fit_formulas, "0.200 (0.145 to 0.270)", fixed = TRUE)

    session$setInputs(pc_theta = "0.6", pc_cov = "", pc_make = 5)
    expect_match(output$pc_note$html,
                 paste("Its survival does not fall below 50% by the end of the time horizon",
                       "(20 years), where it is 60%."), fixed = TRUE)

    session$setInputs(pc_link = "identity", pc_theta = "0.05",
                      pc_cov = "theta shape scale\ntheta 0.0009 0 0\nshape 0 0.01 0\nscale 0 0 0.01",
                      pc_make = 6)
    expect_equal(fit_page$curve()$curve$link, "identity")
    expect_match(output$pc_note$html,
                 paste("With the identity link, the normal distribution of the cure fraction would",
                       "give values outside 0 to 1, whose curves are not survival curves, in 4.8%",
                       "of PSA samples"), fixed = TRUE)

    session$setInputs(pc_dist = "spline", pc_clock = "time_in_state", pc_spline_knots = "-1 1 3",
                      pc_spline_gammas = "-2 0.2", pc_cov = "", pc_make = 7)
    expect_match(output$pc_note$html,
                 paste("There are 3 knots, so the curve has 3 coefficients, gamma0 to gamma2;",
                       "2 are given."),
                 fixed = TRUE)
    session$setInputs(pc_spline_gammas = "-2; 1.1; 0.1", pc_make = 8)
    expect_equal(fit_page$curve(),
                 suppressWarnings(pex_survival_curve("pfs", "spline", gamma0 = -2, gamma1 = 1.1,
                                                     gamma2 = 0.1, knots = c(-1, 1, 3),
                                                     unit = "years")))
    expect_match(output$pc_note$html, "The curve's survival rises between 2.72 and 20.1 years",
                 fixed = TRUE)

    session$setInputs(fit_source = "file", fit_file = list(datapath = path, name = "bc.csv"))
    session$setInputs(fit_unit = "years", fit_time = "recyrs", fit_event = "censrec",
                      fit_group = "", fit_name = "rfs", fit_dists = "exponential", fit_cure = "none",
                      fit_run = 1)
    session$setInputs(fit_use = "exponential")
    expect_match(output$fit_params, "rfs_rate", fixed = TRUE)
    session$setInputs(fit_use = "parameters")
    expect_match(output$fit_params, "pfs_gamma0", fixed = TRUE)
  })
})

test_that("the fit page reads its plots at the pointer", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  skip_if_not_installed("jsonlite")
  path <- tempfile(fileext = ".csv")
  utils::write.csv(flexsurv::bc[, c("recyrs", "censrec", "group")], path, row.names = FALSE)
  shiny::testServer(.pex_server(pex_example("cancer_psm")), {
    session$flushReact()
    session$setInputs(fit_source = "file", fit_file = list(datapath = path, name = "bc.csv"))
    session$setInputs(fit_name = "rfs", fit_unit = "years", fit_time = "recyrs",
                      fit_event = "censrec", fit_group = "group", fit_groups = "Poor",
                      fit_dists = c("exponential", "weibull"), fit_run = 1)
    f <- fit_page$fits()
    expect_no_error(output$fit_plot)
    expect_equal(output$fit_plot_readout, "Point at the plot to read its values.")
    s <- model()$settings
    max_time <- max(s$n_cycles * s$cycle_length, attr(f, "data")$time)
    out <- new.env()
    shiny::plotPNG(function() {
      out$panels <- .pex_record_readout(function() plot(f, max_time = max_time))
    }, width = 600, height = 400, res = 72)
    at <- .pex_readout_position(out$panels[[1]], 5)
    session$setInputs(fit_plot_hover = at)
    expect_equal(output$fit_plot_readout, .pex_readout_text(out$panels, at))
    expect_match(output$fit_plot_readout, "^At 5 years: Kaplan-Meier [0-9.]+%; ")

    session$setInputs(pc_name = "os", pc_dist = "weibull", pc_unit = "months", pc_cure = "none",
                      pc_weibull_shape = "1.2", pc_weibull_scale = "60", pc_cov = "",
                      pc_make = 1)
    expect_no_error(output$pc_plot)
    session$setInputs(pc_plot_hover = list(x = 0.5, y = 0.5))
    line <- output$pc_plot_readout
    expect_match(line, "^At [0-9.,]+ months: Survival [0-9.]+%$")
    t <- as.numeric(gsub(",", "", sub("^At ([0-9.,]+) months.*", "\\1", line)))
    survival <- .pex_fit_survival_values(fit_page$curve(), 1L, t / 12)
    expect_equal(line, paste0("At ", .pex_num_label(t, 4), " months: Survival ",
                              .pex_readout_value(survival, "percent")))
  })
})

test_that("the fit page keeps its link, cure covariates, shape and upper time inputs (E16-E21)", {
  expect_true(all(c("fit_upper", "fit_link", "fit_cure_covariates", "fit_group_shape") %in%
                    names(.pex_fit_session_inputs)))
})

test_that("the fit page adjusts for treatment switching by IPCW and bootstraps it (L44)", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  skip_if_not_installed("jsonlite")
  set.seed(2)
  n <- 400
  d <- data.frame(arm = rep(c("control", "new"), each = n / 2), frail = rbinom(n, 1, 0.4))
  death <- rexp(n, 0.3 * exp(0.8 * d$frail) * ifelse(d$arm == "new", 0.6, 1))
  sw <- rexp(n, 0.4 * exp(1.2 * d$frail))
  gone <- d$arm == "control" & sw < death
  death[gone] <- sw[gone] + (death[gone] - sw[gone]) / 0.6
  d$time <- pmin(death, 5)
  d$event <- as.numeric(death <= 5)
  d$switched_at <- ifelse(gone & sw < d$time, sw, NA)
  path <- tempfile(fileext = ".csv")
  utils::write.csv(d, path, row.names = FALSE)
  shiny::testServer(.pex_server(pex_example("cancer_psm")), {
    session$flushReact()
    session$setInputs(fit_source = "file", fit_file = list(datapath = path, name = "trial.csv"))
    session$setInputs(fit_time = "time", fit_event = "event", sw_method = "ipcw", sw_arm = "arm",
                      sw_experimental = "new", sw_switch_time = "switched_at",
                      sw_covs = "frail", sw_interval = 0.1, sw_eligible = "", sw_run = 1)
    expect_match(output$sw_result$html, "control patients switched and are censored then",
                 fixed = TRUE)
    session$setInputs(sw_boot_n = 10, sw_boot = 1)
    expect_match(output$sw_boot_result$html, "From 10 resamples: hazard ratio", fixed = TRUE)
    session$setInputs(sw_use = 1)
    expect_true(all(c("ipcw_start", "ipcw_weight") %in% names(fit_page$data())))
    expect_gt(nrow(fit_page$data()), n)
    session$setInputs(sw_method = "rpsftm", sw_treated = "", sw_run = 2)
    expect_match(output$sw_result$html, "the time on treatment", fixed = TRUE)
  })
})
