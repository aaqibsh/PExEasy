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
