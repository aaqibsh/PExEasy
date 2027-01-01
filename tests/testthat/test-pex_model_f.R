# Tests for R/pex_model_f.R

has_check <- function(model, pattern, severity = "error") {
  chk <- pex_validate(model)
  any(chk$severity == severity &
        grepl(pattern, chk$message, ignore.case = TRUE))
}

test_that("pex_settings stores defaults and rejects bad types", {
  s <- pex_settings()
  expect_equal(s$cycle_length, 1)
  expect_equal(s$discount_costs, 0.035)
  expect_equal(s$correction, "trapezoid")
  expect_equal(s$discount_timing, "start")
  expect_error(pex_settings(correction = "midpoint"), "correction")
  expect_equal(pex_settings(correction = "simpson")$correction, "simpson")
  expect_error(pex_settings(discount_timing = "mid"), "discount_timing")
  expect_equal(s$discount_steps, "cycle")
  expect_error(pex_settings(discount_steps = "month"), "discount_steps")
  expect_error(pex_settings(n_cycles = "ten"), "n_cycles")
})

test_that("pex_analysis_settings stores the app's defaults and rejects bad types", {
  a <- pex_analysis_settings()
  expect_named(a, c("psa_samples", "psa_seed", "wtp_max", "threshold_parameter",
                    "threshold_strategy", "threshold_low", "threshold_high", "twoway_x",
                    "twoway_x_low", "twoway_x_high", "twoway_y", "twoway_y_low",
                    "twoway_y_high", "twoway_grid", "population_people", "population_years",
                    "population_discount", "budget_categories", "replicate_runs",
                    "replicate_patients", "psa_scenario", "psa_sampling", "general_qalys",
                    "psa_target_se", "decimal_mark"))
  expect_identical(a[c("psa_samples", "psa_seed", "wtp_max", "twoway_grid", "population_years")],
                   list(psa_samples = 1000L, psa_seed = 12345L, wtp_max = 1e5,
                        twoway_grid = 31L, population_years = 10L))
  expect_identical(a$threshold_parameter, NA_character_)
  expect_identical(a$twoway_y_high, NA_real_)
  expect_identical(a$population_discount, NA_real_)
  expect_null(a$budget_categories)
  b <- pex_analysis_settings(psa_samples = 5000, psa_seed = NA, threshold_parameter = "",
                             threshold_low = 0L, population_people = 2500L,
                             budget_categories = list())
  expect_identical(b$psa_samples, 5000L)
  expect_identical(b$psa_seed, NA_real_)
  expect_identical(b$threshold_parameter, NA_character_)
  expect_identical(b$threshold_low, 0)
  expect_identical(b$population_people, 2500)
  expect_identical(b$budget_categories, character(0))
  expect_identical(pex_analysis_settings(psa_samples = 2.5)$psa_samples, 2.5)
  expect_error(pex_analysis_settings(psa_samples = "many"),
               "pex_analysis_settings(): 'psa_samples' must be a single number or NA.",
               fixed = TRUE)
  expect_error(pex_analysis_settings(wtp_max = c(1, 2)), "'wtp_max'", fixed = TRUE)
  expect_error(pex_analysis_settings(threshold_parameter = 1),
               "'threshold_parameter' must be a single name or NA.", fixed = TRUE)
  expect_error(pex_analysis_settings(budget_categories = c("drug", NA)),
               "'budget_categories' must be the names", fixed = TRUE)
})

test_that(".pex_curves_max reaches past the threshold with a round number", {
  expect_identical(.pex_curves_max(20000), 100000)
  expect_identical(.pex_curves_max(2e5), 4e5)
  expect_identical(.pex_curves_max(123456), 250000)
  expect_identical(.pex_curves_max(30000, 50000), 50000)
  expect_identical(.pex_curves_max(30000, NA_real_), 60000)
  expect_identical(.pex_curves_max(NA_real_), 100000)
})

test_that("pex_analysis_settings keeps the repeated runs' choices and the PSA's scenario", {
  a <- pex_analysis_settings()
  expect_identical(a[c("replicate_runs", "psa_scenario")],
                   list(replicate_runs = 20L, psa_scenario = NA_character_))
  expect_null(a$replicate_patients)
  b <- pex_analysis_settings(replicate_runs = NA, replicate_patients = c(100L, 500L),
                             psa_scenario = "Time horizon 10 years")
  expect_identical(b$replicate_runs, NA_real_)
  expect_identical(b$replicate_patients, c(100, 500))
  expect_identical(b$psa_scenario, "Time horizon 10 years")
  expect_identical(pex_analysis_settings(replicate_patients = list(100, 500))$replicate_patients,
                   c(100, 500))
  expect_null(pex_analysis_settings(replicate_patients = list())$replicate_patients)
  expect_identical(pex_analysis_settings(psa_scenario = "")$psa_scenario, NA_character_)
  for (bad in list("100", c(100, NA), numeric(0), list(100, "a"), list(100, NULL))) {
    expect_error(pex_analysis_settings(replicate_patients = bad), paste(
      "pex_analysis_settings(): 'replicate_patients' must be numbers of patients, or NULL for",
      "the model's number."), fixed = TRUE)
  }
  expect_error(pex_analysis_settings(replicate_runs = "20"), "'replicate_runs'", fixed = TRUE)
  expect_error(pex_analysis_settings(psa_scenario = 1),
               "'psa_scenario' must be a single name or NA.", fixed = TRUE)
})

test_that("pex_model keeps analysis settings, which change no result", {
  m <- pex_test_three_state()
  expect_identical(m$analysis_settings, pex_analysis_settings())
  expect_identical(names(m)[5:6], c("settings", "analysis_settings"))
  a <- pex_analysis_settings(psa_samples = 200, threshold_parameter = "c_new")
  expect_identical(pex_model(states = c("A", "B"), strategies = "S",
                             analysis_settings = a)$analysis_settings, a)
  x <- m
  x$analysis_settings$psa_samples <- 5000
  x$analysis_settings$budget_categories <- "cost"
  expect_true(.pex_same_results(m, x))
  x <- .pex_read_model(x, "test")
  expect_identical(x$analysis_settings$psa_samples, 5000L)
  expect_identical(x$analysis_settings$budget_categories, "cost")
  x$analysis_settings$psa_seed <- NULL
  expect_identical(.pex_read_model(x, "test")$analysis_settings$psa_seed, 12345L)
  expect_warning(y <- pex_model(analysis_settings = list(psa_samples = 10, samples = 5)),
                 "analysis setting 'samples'", fixed = TRUE)
  expect_identical(y$analysis_settings$psa_samples, 10L)
  expect_error(pex_model(analysis_settings = 5), "analysis settings must be a list", fixed = TRUE)
})

test_that("the budget impact uses the saved cost categories that exist, or all of them", {
  cats <- c("drug", "care", "admin")
  expect_identical(.pex_budget_choice(NULL, cats), cats)
  expect_identical(.pex_budget_choice(c("admin", "drug"), cats), c("drug", "admin"))
  expect_identical(.pex_budget_choice(c("admin", "gone"), cats), "admin")
  expect_identical(.pex_budget_choice("gone", cats), cats)
  expect_identical(.pex_budget_choice(character(0), cats), character(0))
  expect_identical(.pex_budget_choice(character(0), "drug"), "drug")
})

test_that("pex_model normalises inputs and expands rows for all strategies", {
  m <- pex_test_two_state()
  expect_s3_class(m, "pex_model")
  expect_equal(m$spec_version, 1L)
  expect_equal(m$type, "markov")
  expect_equal(nrow(m$transitions), 3)
  expect_true(all(m$transitions$strategy == "Base"))
  expect_equal(m$cost_categories$name, "cost")

  m3 <- pex_test_three_state()
  expect_equal(sum(m3$transitions$strategy == "Old"), 7)
  expect_equal(sum(m3$transitions$strategy == "New"), 7)
  expect_equal(
    m3$state_values$expression[m3$state_values$strategy == "New" &
                                 m3$state_values$state == "Sick" &
                                 m3$state_values$value == "cost"],
    "1000 + c_new")
  expect_equal(m3$parameters$dist, c("gamma", "lognormal", "beta", "fixed",
                                      "beta", "beta"))
  expect_equal(m3$parameters$min, rep(NA_real_, 6))

  m4 <- pex_model(states = c("A", "B"), strategies = c("x", "y"))
  expect_equal(m4$states$initial, c(1, 0))
  expect_equal(m4$states$dead, c(FALSE, FALSE))
  expect_equal(nrow(m4$transitions), 0)
})

test_that("functions that take a model read a model edited in R as pex_model() does", {
  m <- pex_test_three_state()
  edited <- m
  edited$strategies <- c("Old", "New")
  edited$parameters$value <- as.character(edited$parameters$value)
  edited$parameters$dist <- toupper(edited$parameters$dist)
  sv <- edited$state_values
  edited$state_values <- rbind(
    sv[!(sv$strategy == "Old" & sv$state == "Sick" & sv$value == "cost"), ],
    data.frame(strategy = "", state = "Sick", value = "cost", expression = "1000"))
  res <- pex_run(edited)
  expect_identical(res$model, m)
  expect_identical(res$summary, pex_run(m)$summary)
  expect_identical(pex_validate(edited), pex_validate(m))
  expect_identical(pex_run_psa(edited, n_sim = 20, seed = 1), pex_run_psa(m, n_sim = 20, seed = 1))
  expect_identical(pex_sample_parameters(edited, n_sim = 5, seed = 2),
                   pex_sample_parameters(m, n_sim = 5, seed = 2))
  expect_identical(pex_run_dsa(edited), pex_run_dsa(m))
  expect_identical(pex_dsa_fill_ranges(edited), pex_dsa_fill_ranges(m))
  expect_identical(pex_threshold(edited, "c_new", "New", range = c(0, 5000)),
                   pex_threshold(m, "c_new", "New", range = c(0, 5000)))
  expect_identical(pex_to_json(edited), pex_to_json(m))
  expect_identical(pex_to_r_script(edited), pex_to_r_script(m))
  expect_identical(pex_diagram_svg(edited, "Old"), pex_diagram_svg(m, "Old"))
  expect_output(print(edited), "Three-state")

  bare <- m
  bare$parameters <- bare$parameters[c("name", "value")]
  bare$states$initial <- NULL
  bare$states$initial <- c(0.9, 0.1, 0)
  res_bare <- pex_run(bare)
  expect_identical(res_bare$summary, res$summary)
  expect_true(all(res_bare$model$parameters$dist == "fixed"))
  expect_identical(.pex_read_model(m, "test"), m)
  for (ex in c("hiv", "thr", "sick_sicker", "sick_sicker_time", "cancer_psm")) {
    expect_identical(.pex_read_model(pex_example(ex), "test"), pex_example(ex), info = ex)
  }
  expect_error(pex_run(unclass(m)), "must be a pex_model")
})

test_that(".pex_as_number and .pex_number read text only in decimal notation", {
  x <- c("1", " -2.5 ", "+.5", "3.", "1e5", "2E-3", "0x1A", "1e", "1e+", "1e-", "2.5e", "1,5",
         "abc", "", NA, "Inf", "-Inf", "NaN", "1e999")
  expect_identical(.pex_as_number(x),
                   c(1, -2.5, 0.5, 3, 1e5, 2e-3, rep(NA, 9), Inf, -Inf, NaN, Inf))
  expect_identical(.pex_number(x), c(1, -2.5, 0.5, 3, 1e5, 2e-3, rep(NA, 11), NaN, NA))
  expect_identical(.pex_as_number(c(2L, NA)), c(2, NA))
  expect_identical(.pex_number(factor(c("0.5", "0x1A"))), c(0.5, NA))
})

test_that("text that R alone reads as a number is not a value of the model", {
  m <- pex_test_three_state()
  for (v in c("1e", "0x1A")) {
    edited <- m
    edited$parameters$value <- as.character(edited$parameters$value)
    edited$parameters$value[4] <- v
    expect_true(is.na(.pex_read_model(edited, "test")$parameters$value[4]), info = v)
    expect_true(has_check(edited, "'c_new': the value is missing or not a number"), info = v)
  }
  sc <- pex_add_scenarios(m, data.frame(scenario = "Cheap", input = "c_new", value = "0x1A"))
  expect_true(has_check(sc, "the value of 'c_new' \\('0x1A'\\) is not a number", "warning"))
})

test_that(".pex_as_number reads as infinite or undefined only R's names and decimal notation", {
  x <- c("Inf", " -inf ", "+Infinity", "nan", "-NaN", "1e999", "-1e999", "0x1p9999", "Inf\f",
         "infinit", "0x1p-9999")
  expect_identical(.pex_as_number(x), c(Inf, -Inf, Inf, NaN, NaN, Inf, -Inf, NA, NA, NA, NA))
  expect_error(.pex_parse_patients("0x1p9999", 1, "people", 1e6),
               "Numbers of people: \"0x1p9999\" is not a number.", fixed = TRUE)
})

test_that("functions that take a model warn once about names they ignore", {
  m <- pex_test_three_state()
  odd <- m
  odd$parameterz <- m$parameters
  odd$settings$horizon <- 20
  names(odd$parameters)[names(odd$parameters) == "se"] <- "SE"
  w <- testthat::capture_warnings(chk <- pex_validate(odd))
  expect_length(w, 1)
  expect_match(w, paste0("pex_validate(): these names are not part of a PExEasy model and are ",
                         "ignored: element 'parameterz'; setting 'horizon'; column 'SE' of ",
                         "'parameters'"), fixed = TRUE)
  expect_true(any(chk$severity == "error"))
  expect_warning(pex_to_json(odd), "pex_to_json(): ", fixed = TRUE)
  expect_warning(pex_diagram_svg(odd, "Old"), "pex_diagram_svg(): ", fixed = TRUE)
  expect_no_warning(pex_validate(m))
  expect_no_warning(pex_run_psa(m, n_sim = 5, seed = 1))
})

test_that("pex_model() warns about the columns and settings it ignores", {
  expect_warning(
    m <- pex_model(states = c("A", "B"), strategies = "S",
                   parameters = data.frame(name = "p", value = 0.1, Dist = "beta"),
                   settings = list(n_cycles = 5, horizon = 10)),
    paste0("pex_model(): these names are not part of a PExEasy model and are ignored: ",
           "setting 'horizon'; column 'Dist' of 'parameters'."), fixed = TRUE)
  expect_identical(m$parameters$dist, "fixed")
  expect_equal(m$settings$n_cycles, 5)
  expect_warning(pex_model(parameters = list(name = "p", value = 0.1, SE = 0.01)),
                 "column 'SE' of 'parameters'", fixed = TRUE)
  expect_no_warning(pex_model(tables = list(t1 = data.frame(x = 1:2, y = 3:4))))
})

test_that("pex_model() says which table of a list it cannot read", {
  expect_error(pex_model(tables = list(lt = data.frame(age = 60:62, q = c(0.01, 0.02, 0.03)))),
               paste("pex_model(): table 'lt' of 'tables' must be a data frame with columns",
                     "'x' and 'y'; it has columns 'age' and 'q'."), fixed = TRUE)
  expect_error(pex_model(tables = list(lt = data.frame(xx = 1:2, yy = 3:4))),
               "it has columns 'xx' and 'yy'.", fixed = TRUE)
  expect_error(pex_model(tables = list(a = data.frame(x = 1, y = 2), lt = c(x = 0.1, y = 0.2))),
               paste0("^pex_model\\(\\): table 'lt' of 'tables' must be a data frame with ",
                      "columns 'x' and 'y'\\.$"))
  expect_error(pex_model(tables = list(lt = list(x = 60:62, y = c(0.01, 0.02)))),
               "pex_model(): table 'lt' of 'tables' has 3 values of 'x' and 2 of 'y'.",
               fixed = TRUE)
  expect_error(pex_model(tables = list(lt = data.frame(x = numeric(), y = numeric()))),
               "pex_model(): table 'lt' of 'tables' has no rows.", fixed = TRUE)
  two <- list(a = data.frame(x = 1, y = 2), a = data.frame(x = 3, y = 4))
  expect_error(pex_model(tables = two),
               "pex_model(): 'tables' given as a list has more than one table named 'a'.",
               fixed = TRUE)
  m <- pex_model(tables = list(lt = cbind(x = 1:2, y = c(0.5, 0.25)), b = list(x = 3, y = 4)))
  expect_equal(m$tables$name, c("lt", "lt", "b"))
  expect_equal(m$tables$x, c(1, 2, 3))
  expect_equal(m$tables$y, c(0.5, 0.25, 4))
})

test_that("pex_model() warns about the other columns of a table of a list", {
  expect_warning(m <- pex_model(tables = list(lt = data.frame(x = 1:2, y = 3:4, sex = "F"))),
                 paste0("pex_model(): these names are not part of a PExEasy model and are ",
                        "ignored: column 'sex' of table 'lt'."), fixed = TRUE)
  expect_equal(m$tables$y, c(3, 4))
})

test_that("pex_model() reads tables given as a list of columns as the long form", {
  cols <- list(name = c("lt", "lt", "b"), x = c(1, 2, 3), y = c(0.5, 0.25, 4))
  expect_equal(pex_model(tables = cols)$tables, pex_model(tables = as.data.frame(cols))$tables)
  expect_equal(pex_model(tables = cols)$tables$x, c(1, 2, 3))
  expect_warning(pex_model(tables = c(cols, list(z = 1:3))),
                 "ignored: column 'z' of 'tables'.", fixed = TRUE)
})

test_that("pex_model() refuses a table of a list with two columns x or one that is not a vector", {
  expect_error(pex_model(tables = list(lt = list(x = 1:2, x = 3:4, y = c(0.5, 0.25)))),
               "pex_model(): table 'lt' of 'tables' has more than one column named 'x'.",
               fixed = TRUE)
  expect_error(pex_model(tables = list(lt = cbind(x = 1:2, y = 3:4, y = 5:6))),
               "pex_model(): table 'lt' of 'tables' has more than one column named 'y'.",
               fixed = TRUE)
  expect_error(pex_model(tables = list(lt = list(x = list(1, 2), y = c(0.5, 0.25)))),
               "pex_model(): column 'x' of table 'lt' of 'tables' must hold one value per row.",
               fixed = TRUE)
  expect_error(pex_model(tables = list(lt = data.frame(x = 1:2, y = I(matrix(1:4, 2))))),
               "pex_model(): column 'y' of table 'lt' of 'tables' must hold one value per row.",
               fixed = TRUE)
})

test_that("a table of a list that pex_model() refuses gets no warning about its other columns", {
  expect_no_warning(expect_error(
    pex_model(tables = list(lt = data.frame(x = 1:2, y = 3:4, sex = "F")[0, ])),
    "pex_model(): table 'lt' of 'tables' has no rows.", fixed = TRUE))
  expect_no_warning(expect_error(
    pex_model(tables = list(lt = list(x = 1:3, y = 1:2, sex = "F"))),
    "pex_model(): table 'lt' of 'tables' has 3 values of 'x' and 2 of 'y'.", fixed = TRUE))
})

test_that("pex_model() reads a list of columns by its own columns, one value for all rows", {
  m <- pex_model(parameters = list(name = c("a", "b", "c"), value = 1, dist = NULL))
  expect_equal(m$parameters$value, c(1, 1, 1))
  expect_equal(m$parameters$dist, rep("fixed", 3))
  m <- pex_model(parameters = list(name = c("a", "b"), value = matrix(1:2, 2),
                                   se = tapply(c(0.1, 0.2), c("x", "y"), sum)))
  expect_equal(m$parameters$value, c(1, 2))
  expect_equal(m$parameters$se, c(0.1, 0.2))
  expect_warning(m <- pex_model(parameters = list(name = c("a", "b"), notes = 1:4)),
                 "ignored: column 'notes' of 'parameters'.", fixed = TRUE)
  expect_equal(m$parameters$name, c("a", "b"))
  expect_warning(m <- pex_model(parameters = list(name = c("a", "b"), value = 1:2, extra = NULL)),
                 "ignored: column 'extra' of 'parameters'.", fixed = TRUE)
  expect_equal(m$parameters$value, c(1, 2))
  expect_equal(nrow(pex_model(parameters = list(name = character(), value = numeric()))$parameters),
               0)
})

test_that("pex_model() refuses a list of columns of other lengths, unnamed or with a list column", {
  expect_error(pex_model(parameters = list(name = c("a", "b", "c", "d"), value = c(1, 2))),
               paste0("Columns 'name' and 'value' of 'parameters' have 4 and 2 values: give each ",
                      "column one value per row, or one value for all rows."), fixed = TRUE)
  expect_error(pex_model(parameters = list(name = c("a", "b"), value = numeric())),
               "Columns 'name' and 'value' of 'parameters' have 2 and 0 values", fixed = TRUE)
  expect_error(pex_model(parameters = list(c("a", "b"), c(1, 2))),
               "'parameters' given as a list must name its columns.", fixed = TRUE)
  for (v in list(list(1, 2), cbind(1:2, 3:4), data.frame(v = 1:2))) {
    expect_error(pex_model(parameters = list(name = c("a", "b"), value = v)),
                 "Column 'value' of 'parameters' must hold one value per row.", fixed = TRUE)
  }
})

test_that("pex_model() refuses two columns of one name and a data frame's column of lists", {
  expect_error(pex_model(parameters = list(name = c("a", "b"), value = 1:2, value = 3:4)),
               "'parameters' has more than one column named 'value'.", fixed = TRUE)
  d <- cbind(data.frame(name = c("a", "b"), value = c(1, 2)), value = c(5, 6))
  expect_error(pex_model(parameters = d),
               "'parameters' has more than one column named 'value'.", fixed = TRUE)
  d <- data.frame(name = c("a", "b"))
  d$value <- list(1:2, 3)
  expect_error(pex_model(parameters = d),
               "Column 'value' of 'parameters' must hold one value per row.", fixed = TRUE)
})

test_that("states given as a list of columns keep their initial shares", {
  s <- list(name = c("Alive", "Dead"), initial = c(0.5, 0.5), dead = c(FALSE, TRUE))
  expect_equal(pex_model(states = s)$states$initial, c(0.5, 0.5))
  m <- pex_test_two_state(n_cycles = 2)
  m$states <- as.list(m$states)
  m$states$initial <- c(0.4, 0.6)
  expect_equal(unname(pex_run(m)$trace$Base[1, ]), c(0.4, 0.6))
})

test_that("states and strategies given as a matrix of text are read by its columns", {
  m <- pex_model(states = cbind(name = c("A", "B"), initial = c(0.4, 0.6)),
                 strategies = cbind(name = c("x", "y"), description = c("one", "two")))
  expect_identical(m$states$name, c("A", "B"))
  expect_equal(m$states$initial, c(0.4, 0.6))
  expect_identical(m$strategies$description, c("one", "two"))
  m <- pex_model(states = matrix(c("A", "B")))
  expect_identical(m$states$name, c("A", "B"))
  expect_equal(m$states$initial, c(1, 0))
})

test_that("tables in the long form are told by name, x or y, and a list names all its columns", {
  t <- pex_model(tables = list(name = NULL, x = 1:2, y = c(0.5, 0.7)))$tables
  expect_identical(t$name, c("", ""))
  expect_equal(t$y, c(0.5, 0.7))
  expect_identical(pex_model(tables = list(x = data.frame(x = 1:2, y = 3:4)))$tables$name,
                   c("x", "x"))
  expect_warning(expect_error(pex_model(parameters = list(name = c("a", "b"), c(0.1, 0.2))),
                              "'parameters' given as a list must name its columns.", fixed = TRUE),
                 "column '' of 'parameters'", fixed = TRUE)
})

test_that("a data frame built with a column of one value for two rows is refused", {
  d <- structure(list(name = c("a", "b"), value = 0.5), class = "data.frame", row.names = 1:2)
  expect_error(pex_model(parameters = d),
               "Column 'value' of 'parameters' must hold one value per row.", fixed = TRUE)
})

test_that("pex_model() names the unknown columns of a section given as a matrix", {
  p <- cbind(name = c("a", "b"), value = c(1, 2), SE = c(0.1, 0.2))
  expect_warning(m <- pex_model(parameters = p), "ignored: column 'SE' of 'parameters'.",
                 fixed = TRUE)
  expect_equal(m$parameters$value, c(1, 2))
  expect_warning(pex_model(parameters = matrix(1:4, 2)),
                 "ignored: columns without names of 'parameters'.", fixed = TRUE)
  expect_no_warning(pex_model(states = matrix(c("A", "B"), dimnames = list(NULL, "state"))))
  expect_no_warning(pex_model(states = cbind(name = c("A", "B"), initial = c(1, 0))))
})

test_that("pex_model() names the columns without names of a matrix whose others have names", {
  p <- cbind(name = c("a", "b"), value = c(1, 2), c(0.1, 0.2))
  expect_warning(m <- pex_model(parameters = p),
                 "ignored: columns without names of 'parameters'.", fixed = TRUE)
  expect_equal(m$parameters$value, c(1, 2))
})

test_that("pex_model keeps a budget table without its blank rows and it changes no result", {
  m <- pex_test_budget()
  expect_equal(nrow(m$budget), 6)
  x <- pex_add_budget(m, list(year = c("1", NA), strategy = c("A", ""),
                              current = c("10", NA), new = c(5, NA)))
  expect_equal(x$budget, data.frame(year = 1, strategy = "A", current = 10, new = 5))
  expect_true(.pex_same_results(m, x))
  expect_output(print(m), "Budget table: 3 years", fixed = TRUE)
  expect_false(any(pex_validate(m)$section == "Budget table"))
})

test_that("budget rows that cannot be used are warnings that name them", {
  m <- pex_add_budget(pex_test_budget(), data.frame(
    year = c(NA, 1.5, 1, 1, 2, 2, 12), strategy = c("A", "A", "Z", "B", "A", "A", "B"),
    current = c(1, 1, 1, -1, 1, 1, 1), new = c(1, 1, 1, NA, 1, 2, 1)))
  chk <- pex_validate(m)
  b <- chk[chk$section == "Budget table", ]
  expect_true(all(b$severity == "warning"))
  end <- "; the budget impact cannot be computed until the row is fixed."
  expect_setequal(b$message, c(
    paste0("Budget table row 1: the year is missing", end),
    paste0("Budget table row 2: the year must be a whole number of at least 1", end),
    paste0("Budget table row 3: 'Z' is not a strategy of the model", end),
    paste0("Budget table row 4: the number of people with the current mix cannot be ",
           "negative; the number of people with the new mix is missing (enter 0 if no one ",
           "starts the strategy)", end),
    paste0("Budget table rows 5-6: there is another row for the same year and strategy; ",
           "the budget impact cannot be computed until these rows are fixed."),
    paste0("The budget runs for 12 years, longer than the time horizon of 10 years: ",
           "lengthen the time horizon to compute the budget impact.")))
})

test_that("a model edited in R into a shape it cannot have is refused in plain words", {
  m <- pex_test_three_state()
  bad <- m
  bad$parameters$value <- cbind(bad$parameters$value, bad$parameters$value)
  expect_error(pex_run(bad), "Column 'value' of 'parameters' must hold one value per row",
               fixed = TRUE)
  bad <- m
  bad$settings <- 20
  expect_error(pex_run(bad), "The model's settings must be a list", fixed = TRUE)
})

test_that("sections of a model given in R that are not tables are refused plainly", {
  x <- unclass(pex_example("hiv"))
  odd <- list(function() 1, new.env(), ~x, quote(x), expression(1))
  for (sec in c("states", "parameters", "tables", "transitions", "scenarios", "subgroups",
                "samples", "nodes")) {
    for (v in odd) {
      y <- x
      y[[sec]] <- v
      expect_error(.pex_as_model(y), paste0("'", sec, "' must be a table: a data frame or a ",
                                            "list of columns."), fixed = TRUE, info = sec)
    }
  }
  bad <- pex_example("hiv")
  bad$strategies <- new.env()
  expect_error(pex_run(bad), "'strategies' must be a table", fixed = TRUE)
})

test_that("the version, type, name, description and settings of a model given in R are plain", {
  x <- unclass(pex_example("hiv"))
  refused <- function(y, msg) {
    err <- tryCatch(.pex_as_model(y), warning = \(w) w, error = \(e) e)
    expect_s3_class(err, "error")
    expect_identical(conditionMessage(err), msg)
  }
  version <- paste0("The model's 'spec_version' must be one number, the version of PExEasy's ",
                    "model format (1).")
  for (v in list(NA_real_, NA, "1", c(1, 1), function() 1)) {
    refused(replace(x, "spec_version", list(v)), version)
  }
  type <- paste0("The model's type must be written as text: use 'markov' (Markov cohort), 'psm' ",
                 "(partitioned survival), 'des' (patient-level simulation) or 'decision_tree' ",
                 "(decision tree).")
  for (v in list(function() 1, new.env(), list("markov"))) {
    refused(replace(x, "type", list(v)), type)
  }
  refused(replace(x, "name", list(function() 1)), "The model's name must be text.")
  refused(replace(x, "description", list(new.env())), "The model's description must be text.")
  expect_identical(.pex_as_model(replace(x, "name", list(list())))$name, "")
  setting <- function(nm, v, analysis = FALSE) {
    y <- x
    if (analysis) y$analysis_settings[nm] <- list(v) else y$settings[nm] <- list(v)
    y
  }
  refused(setting("comparator", function() 1),
          "The model's settings: 'comparator' must be a single strategy name or NA.")
  refused(setting("wtp", "abc"), "The model's settings: 'wtp' must be a single number.")
  refused(setting("wtp", quote(abc)), "The model's settings: 'wtp' must be a single number.")
  refused(setting("psa_samples", "abc", analysis = TRUE),
          "The model's analysis settings: 'psa_samples' must be a single number or NA.")
  err <- tryCatch(pex_settings(patient_weight = function() 1), warning = \(w) w, error = \(e) e)
  expect_identical(conditionMessage(err), paste0("pex_settings(): 'patient_weight' must be NA or ",
                                                 "the name of a variable of the patient data."))
  err <- tryCatch(pex_settings(comparator = function() 1), warning = \(w) w, error = \(e) e)
  expect_identical(conditionMessage(err),
                   "pex_settings(): 'comparator' must be a single strategy name or NA.")
})

test_that("a model type that is not text is refused as such, not as an unknown type", {
  x <- unclass(pex_example("hiv"))
  for (v in list(factor("markov"), 1, TRUE)) {
    expect_error(.pex_as_model(replace(x, "type", list(v))),
                 "The model's type must be written as text: use 'markov'", fixed = TRUE)
  }
  expect_error(.pex_as_model(replace(x, "type", list("cohort"))),
               "Model type 'cohort' is not supported; use 'markov'", fixed = TRUE)
})

test_that("text that is not a number is refused where a blank means not given, in R too", {
  x0 <- unclass(pex_example("sick_sicker_time"))
  x <- x0
  x$parameters$se <- as.character(x$parameters$se)
  x$parameters$se[2] <- "1,5"
  expect_error(.pex_as_model(x), paste("Column 'se' of 'parameters', row 2 ('r_HS1'): '1,5' is",
                                       "not a number. Use a point for decimals and no thousands",
                                       "separators, for example 1500.5."), fixed = TRUE)
  x$parameters$se[2] <- " NA "
  x$parameters$min <- ""
  read <- .pex_as_model(x)
  expect_identical(read$parameters$se[1:2], c(0.01, NA))
  expect_true(all(is.na(read$parameters$min)))
  x <- x0
  x$states <- list(name = c("A", "B"), max_cycle_in_state = c("3", "three"))
  expect_error(.pex_as_model(x), paste("Column 'max_cycle_in_state' of 'states', row 2 ('B'):",
                                       "'three' is not a number."), fixed = TRUE)
  x <- x0
  x$budget <- data.frame(year = factor(c("1", "x")), strategy = "SoC", current = 1, new = 2)
  expect_error(.pex_as_model(x), "Column 'year' of 'budget', row 2: 'x' is not a number.",
               fixed = TRUE)
})

test_that(".pex_utf8 reads text as UTF-8 whatever its source", {
  cafe <- intToUtf8(c(67, 97, 102, 233))
  out <- .pex_utf8(c(cafe, iconv(cafe, "UTF-8", "latin1"), rawToChar(charToRaw(cafe)),
                     rawToChar(as.raw(c(67, 97, 102, 233))), "plain", NA))
  expect_true(all(out[1:4] == cafe))
  expect_identical(Encoding(out), c(rep("UTF-8", 4L), "unknown", "unknown"))
  expect_identical(out[5:6], c("plain", NA))
  expect_identical(.pex_utf8(character(0)), character(0))
})

test_that("text of a model that is not UTF-8 is read as Windows-1252, and the model works", {
  skip_if(isTRUE(l10n_info()[["Latin-1"]]), "a Latin-1 session reads these bytes as its own")
  bytes <- function(...) rawToChar(as.raw(c(...)))
  cafe <- intToUtf8(c(67, 97, 102, 233))
  m <- pex_example("hiv")
  for (s in names(m)) {
    if (is.data.frame(m[[s]]) && "strategy" %in% names(m[[s]])) {
      m[[s]]$strategy[m[[s]]$strategy %in% "Monotherapy"] <- bytes(67, 97, 102, 0xe9)
    }
  }
  m$strategies$name[1] <- bytes(67, 97, 102, 0xe9)
  m$settings$comparator <- bytes(67, 97, 102, 0xe9)
  m$settings$currency <- bytes(0x80)
  m$name <- bytes(0x93, 0x41, 0x92, 0x94)
  m$parameters$description[1] <- bytes(0x96, 0x20, 0x97)
  x <- pex_from_json(pex_to_json(m))
  expect_identical(x$name, intToUtf8(c(0x201c, 0x41, 0x2019, 0x201d)))
  expect_identical(x$parameters$description[1], intToUtf8(c(0x2013, 0x20, 0x2014)))
  expect_identical(x$settings$currency, intToUtf8(0x20ac))
  expect_identical(c(x$strategies$name[1], x$settings$comparator), c(cafe, cafe))
  expect_identical(pex_run(m)$summary$strategy, c(cafe, "Combination"))
  a <- pex_analysis_settings(budget_categories = bytes(67, 97, 102, 0xe9),
                             threshold_strategy = bytes(67, 97, 102, 0xe9))
  expect_identical(c(a$budget_categories, a$threshold_strategy), c(cafe, cafe))
  expect_identical(pex_settings(patient_weight = bytes(67, 97, 102, 0xe9))$patient_weight, cafe)
})

test_that("in the C locale a model's text typed in R keeps its accents", {
  skip_on_os("windows")
  skip_if_not_installed("jsonlite")
  cafe <- intToUtf8(c(67, 97, 102, 233))
  typed <- rawToChar(charToRaw(cafe))
  m <- pex_example("hiv")
  m$name <- typed
  m$strategies$description[2] <- typed
  m$settings$currency <- typed
  ctype <- Sys.getlocale("LC_CTYPE")
  on.exit(Sys.setlocale("LC_CTYPE", ctype), add = TRUE)
  Sys.setlocale("LC_CTYPE", "C")
  path <- tempfile(fileext = ".json")
  on.exit(unlink(path), add = TRUE)
  pex_write_json(m, path)
  for (x in list(pex_from_json(pex_to_json(m)), pex_read_json(path),
                 pex_from_link(pex_to_link(m, "https://example.org/app/")))) {
    expect_identical(c(x$name, x$strategies$description[2], x$settings$currency),
                     rep(cafe, 3L))
  }
  expect_true(grepl(cafe, pex_report(m), fixed = TRUE))
  expect_true(grepl(cafe, pex_methods(m), fixed = TRUE))
  lines <- strsplit(pex_to_r_script(m), "\n", fixed = TRUE)[[1]]
  env <- new.env()
  capture.output(eval(parse(text = lines[!grepl("^library\\(", lines)]), envir = env))
  expect_identical(env$model$name, cafe)
})

test_that("built-in examples validate without errors", {
  for (ex in c("hiv", "thr", "sick_sicker")) {
    chk <- pex_validate(pex_example(ex))
    expect_s3_class(chk, "pex_checks")
    expect_false(any(chk$severity == "error"), info = ex)
  }
})

test_that("pex_validate flags settings errors", {
  m <- pex_test_two_state()
  m$settings$cycle_length <- 0
  expect_true(has_check(m, "Cycle length"))
  m <- pex_test_two_state()
  m$settings$n_cycles <- 0
  expect_true(has_check(m, "number of cycles"))
  m <- pex_test_two_state()
  m$settings$discount_costs <- -0.01
  expect_true(has_check(m, "discount rate"))
  m <- pex_test_two_state()
  m$settings$comparator <- "Nope"
  expect_true(has_check(m, "Comparator"))
})

test_that("pex_validate flags state and strategy errors", {
  m <- pex_test_two_state()
  m$states$initial <- c(0.5, 0.4)
  expect_true(has_check(m, "sum to 1"))
  m <- pex_test_two_state()
  m$states$name[2] <- "Alive"
  expect_true(has_check(m, "unique"))
  m <- pex_test_two_state()
  m$states$dead <- c(FALSE, FALSE)
  expect_true(has_check(m, "dead", "warning"))
  m <- pex_test_two_state()
  m$strategies <- m$strategies[0, ]
  expect_true(has_check(m, "strategy"))
})

test_that("pex_validate flags parameter and name errors", {
  m <- pex_test_three_state()
  m$parameters$name[1] <- "cycle"
  expect_true(has_check(m, "reserved"))
  m <- pex_test_three_state()
  m$parameters$name[2] <- "base_rate"
  expect_true(has_check(m, "unique"))
  m <- pex_test_three_state()
  m$parameters$name[1] <- "1bad"
  expect_true(has_check(m, "valid name"))
  m <- pex_test_three_state()
  m$parameters$value[3] <- 1.2
  expect_true(has_check(m, "beta"))
  m <- pex_test_three_state()
  m$parameters$se[1] <- NA
  expect_true(has_check(m, "standard error"))
  m <- pex_test_three_state()
  m$parameters$value[1] <- NA
  expect_true(has_check(m, "value"))
  m <- pex_test_three_state()
  m$parameters$dsa_high[1] <- NA
  expect_true(has_check(m, "DSA", "warning"))
  m <- pex_test_three_state()
  m$parameters$dist[1] <- "weibull"
  expect_true(has_check(m, "distribution"))
})

test_that("printed checks with warnings say how to read them", {
  ch <- .pex_checks_df("warning", "Parameters", "p_x", "No formula uses this parameter.")
  expect_output(print(ch), "Read each warning in the light of the model", fixed = TRUE)
  ch$severity <- "error"
  expect_false(any(grepl("Read each warning", capture.output(print(ch)), fixed = TRUE)))
})

test_that("pex_validate warns of moves out of a state whose competing_prob() names other ways", {
  m <- pex_test_three_state()
  tr <- m$transitions
  healthy <- \(to) tr$from == "Healthy" & tr$to == to
  tr$expression[healthy("Sick")] <- "competing_prob(p_HS, p_HD)"
  tr$expression[healthy("Dead")] <- "competing_prob(p_HD, p_HS)"
  m$transitions <- tr
  expect_false(has_check(m, "name different ways out", "warning"))
  first <- "ifelse(cycle == 1, competing_prob(p_SD, 0.1), competing_prob(p_SD, 0.2))"
  tr$expression[tr$from == "Sick" & tr$to == "Dead"] <- first
  tr$expression[tr$from == "Sick" & tr$to == "Healthy"] <-
    "ifelse(cycle == 1, competing_prob(0.1, p_SD), competing_prob(0.2, p_SD))"
  m$transitions <- tr
  expect_false(has_check(m, "name different ways out", "warning"))
  tr$expression[tr$strategy == "New" & healthy("Sick")] <- "competing_prob(p_HS_new, p_HD)"
  m$transitions <- tr
  expect_true(has_check(m, paste0("The moves out of 'Healthy' in strategy 'New' name different ",
                                  "ways out in competing_prob\\(\\): \\(p_HD, p_HS_new\\) and ",
                                  "\\(p_HD, p_HS\\)"), "warning"))
  expect_false(has_check(m, "'Healthy' in strategy 'Old' name different", "warning"))
})

test_that("cost categories are per cycle unless their unit says per year", {
  m <- pex_test_budget()
  expect_equal(m$cost_categories$unit, c("cycle", "cycle"))
  x <- unclass(m)
  x$cost_categories$unit <- c("Year", "")
  expect_equal(.pex_as_model(x)$cost_categories$unit, c("year", "cycle"))
  m$cost_categories$unit <- c("month", "cycle")
  expect_true(has_check(m, "Cost category 'drug': the unit must be"))
})

test_that("pex_validate flags formula and dependency errors", {
  m <- pex_test_three_state()
  m$calculations$expression[1] <- "rate_to_prob(base_rate * hr_neww)"
  expect_true(has_check(m, "hr_neww"))
  m <- pex_test_three_state()
  m$calculations$expression[2] <- 'system("ls")'
  expect_true(has_check(m, "system"))
  m <- pex_test_three_state()
  m$calculations$expression[2] <- "p_HS_new"
  m$calculations$expression[1] <- "p_HS"
  expect_true(has_check(m, "circular"))
  m <- pex_test_three_state()
  m$calculations$expression[3] <- ""
  expect_true(has_check(m, "empty"))
})

test_that("pex_validate flags transition structure errors", {
  m <- pex_test_three_state()
  m$transitions$to[m$transitions$to == "Dead"][1] <- "Gone"
  expect_true(has_check(m, "Gone"))
  m <- pex_test_three_state()
  m$transitions$expression[m$transitions$from == "Healthy" &
                             m$transitions$to == "Dead"] <- "C"
  expect_true(has_check(m, "complement"))
  m <- pex_test_three_state()
  m$transitions <- m$transitions[!(m$transitions$from == "Dead"), ]
  expect_true(has_check(m, "no outgoing"))
  m <- pex_test_three_state()
  m$transitions <- rbind(m$transitions, m$transitions[1, ])
  expect_true(has_check(m, "duplicate"))
})

test_that("pex_apply_preset gives a model an HTA body's reference case", {
  presets <- pex_hta_presets()
  expect_false(anyDuplicated(presets$preset) > 0)
  expect_true(all(presets$discount_costs >= 0 & presets$discount_costs < 0.1))
  expect_true(all(nzchar(presets$source)))
  m <- pex_apply_preset(pex_example("hiv"), "nice")
  expect_equal(m$settings[c("discount_costs", "discount_effects", "currency", "wtp")],
               list(discount_costs = 0.035, discount_effects = 0.035, currency = "GBP",
                    wtp = 25000))
  m <- pex_apply_preset(m, "pbac")
  expect_equal(m$settings[c("discount_costs", "currency", "wtp")],
               list(discount_costs = 0.05, currency = "AUD", wtp = 25000))
  expect_equal(presets$scenario_rates[[which(presets$preset == "pbac")]], c(0.035, 0))
  expect_error(pex_apply_preset(m, "aifa"), "must be one of 'nice'")
})

test_that("pex_apply_preset knows SMC, IQWiG and ZIN (D248)", {
  m <- pex_apply_preset(pex_example("hiv"), "zin")
  expect_equal(m$settings[c("discount_costs", "discount_effects", "currency")],
               list(discount_costs = 0.03, discount_effects = 0.015, currency = "EUR"))
  expect_equal(pex_apply_preset(m, "smc")$settings$wtp, 25000)
  presets <- pex_hta_presets()
  expect_equal(presets$scenario_rates[[which(presets$preset == "iqwig")]], c(0, 0.05))
  expect_identical(nrow(pex_add_discount_scenarios(m, 0)$scenarios) > 0L, TRUE)
})

test_that("pex_apply_preset knows nine more HTA bodies (D328)", {
  m <- pex_apply_preset(pex_example("hiv"), "noma")
  expect_equal(m$settings[c("discount_costs", "discount_after", "discount_costs_after",
                            "discount_effects_after", "currency", "wtp")],
               list(discount_costs = 0.04, discount_after = c(40, 75),
                    discount_costs_after = c(0.03, 0.02), discount_effects_after = c(0.03, 0.02),
                    currency = "NOK", wtp = 275000))
  m <- pex_apply_preset(m, "kce")
  expect_equal(m$settings[c("discount_costs", "discount_effects", "currency", "wtp")],
               list(discount_costs = 0.03, discount_effects = 0.015, currency = "EUR",
                    wtp = 275000))
  expect_true(is.na(m$settings$discount_after))
  presets <- pex_hta_presets()
  expect_true(all(c("hiqa", "htain", "hitap", "conitec", "hira", "aotmit", "iets") %in%
                    presets$preset))
  expect_equal(presets$scenario_rates[[which(presets$preset == "iets")]], c(0, 0.035, 0.07, 0.12))
})

test_that("the reference cases follow the documents checked on 31 December 2026 (D395)", {
  presets <- pex_hta_presets()
  expect_equal(presets$scenario_rates[[which(presets$preset == "c2h")]], c(0, 0.04))
  expect_match(presets$source[presets$preset == "tlv"], "point 28")
  expect_equal(presets$wtp[presets$preset == "aotmit"], pex_thresholds("Poland")$threshold)
})

test_that("pex_validate checks transitions given as yearly rates", {
  expect_error(pex_settings(transitions = "odds"), "transitions")
  m <- pex_test_three_state()
  m$settings$transitions <- "rates"
  expect_true(has_check(m, "itself must be C"))
  m$transitions$expression[m$transitions$from == "Dead"] <- "C"
  expect_false(has_check(m, "rates"))
  expect_true(any(grepl('transitions = "rates"', .pex_model_script(m), fixed = TRUE)))
  bad <- m
  bad$transitions$expression[bad$transitions$from == "Sick" &
                               bad$transitions$to == "Dead"] <- "C"
  expect_true(has_check(bad, "C stands only for staying"))
  bad <- m
  bad$transitions$expression[bad$transitions$from == "Sick" &
                               bad$transitions$to == "Dead"] <- "p_SD * cycle_in_state"
  expect_true(has_check(bad, "'Sick': formulas use the time in the state"))
  bad <- m
  bad$transitions <- bad$transitions[bad$transitions$from != "Dead", ]
  expect_true(has_check(bad, "to itself to C"))
})

test_that("pex_model keeps starting shares by strategy, filling strategies without their own", {
  m <- pex_add_initial_shares(pex_test_three_state(), data.frame(
    strategy = c(NA, "New", "New", NA, "Old"),
    state = c("Healthy", "Sick", "Healthy", "Sick", "Dead"),
    expression = c("0.7", "0.4", "C", "0.3", "")))
  expect_equal(m$initial_shares$strategy, c("Old", "Old", "New", "New"))
  expect_equal(m$initial_shares$state, c("Healthy", "Sick", "Healthy", "Sick"))
  expect_equal(m$initial_shares$expression, c("0.7", "0.3", "C", "0.4"))
  plain <- pex_test_three_state()
  expect_equal(names(plain$initial_shares), c("strategy", "state", "expression"))
  expect_equal(nrow(plain$initial_shares), 0L)
  m2 <- pex_model(states = c("A", "B"), strategies = c("x", "y"),
                  initial_shares = data.frame(strategy = "y", state = "B", expression = "1"))
  expect_equal(m2$initial_shares$strategy, "y")
})

test_that("pex_validate flags starting shares it cannot use", {
  add <- function(strategy, state, expression) {
    pex_add_initial_shares(pex_test_three_state(), data.frame(strategy = strategy, state = state,
                                                              expression = expression))
  }
  found <- function(model, text, severity = "error", section = NULL) {
    chk <- pex_validate(model)
    any(chk$severity == severity & grepl(text, chk$message, fixed = TRUE) &
          (is.null(section) | chk$section %in% section))
  }
  expect_false(any(pex_validate(add("New", c("Healthy", "Sick"),
                                    c("C", "p_SD * 2.5")))$severity == "error"))
  x <- unclass(pex_test_three_state())
  x$parameters <- rbind(x$parameters, data.frame(
    name = "p_start", description = "", value = 0.25, dist = "fixed", se = NA, min = NA,
    max = NA, dsa_low = NA, dsa_high = NA, source = "", unit = "", confidential = FALSE))
  only <- pex_add_initial_shares(.pex_as_model(x), data.frame(
    strategy = "New", state = c("Healthy", "Sick"), expression = c("C", "p_start")))
  chk <- pex_validate(only)
  expect_false(any(chk$severity == "error"))
  expect_false(any(grepl("p_start", chk$message, fixed = TRUE)))
  expect_true(found(add("Newer", "Sick", "1"), "Starting shares row 1: unknown strategy 'Newer'."))
  expect_true(found(add("New", "Ill", "1"), "Starting shares row 1: unknown state 'Ill'."))
  expect_true(found(add("New", c("Sick", "Sick"), c("0.5", "0.5")),
                    "State 'Sick' has more than one starting share in strategy 'New'."))
  expect_true(found(add("New", c("Healthy", "Sick"), c("C", "#")),
                    "Strategy 'New' has more than one complement ('C') among its starting shares"))
  expect_true(found(add("New", "Sick", "1 +"), "Starting share of 'Sick' (strategy 'New')",
                    section = "Starting shares"))
  expect_true(found(add("New", "Sick", "q_unknown"), "q_unknown", section = "Starting shares"))
  for (f in c("0.1 * cycle", "time", "1 - exp(-cycle_in_state)", "p_HD * 20",
              "0 * time_in_state")) {
    expect_true(found(add("New", c("Healthy", "Sick"), c("C", f)),
                      "cannot use cycle, time, cycle_in_state or time_in_state",
                      section = "Starting shares"), info = f)
  }
  expect_false(any(pex_validate(add("New", c("Healthy", "Sick"),
                                    c("C", "cycle_length / 10")))$severity == "error"))
  expect_true(found(add("New", c("Healthy", "Sick"), c("C", "p_SD * 12")), paste0(
    "Strategy 'New', starting shares: the share starting in 'Sick' is 1.2, which is not between ",
    "0 and 1 (base case).")))
  expect_true(found(add("New", c("Healthy", "Sick"), c("0.5", "0.4")), paste0(
    "Strategy 'New', starting shares: the shares must sum to 1 but sum to 0.9; correct them or ",
    "use C for one of them (base case).")))
  expect_true(found(add("New", c("Healthy", "Sick", "Dead"), c("C", "0.6", "0.5")), paste0(
    "Strategy 'New', starting shares: the shares sum to 1.1, which is more than 1, so the ",
    "complement (C) would be negative (base case).")))
  psm <- pex_add_initial_shares(pex_test_psm(), data.frame(strategy = "A", state = "Nowhere",
                                                           expression = "x"))
  expect_false(any(pex_validate(psm)$severity == "error"))
  expect_true(found(psm, "not used", "warning", "Starting shares"))
  des <- pex_example("ssd_sim")
  des$settings$patients <- 20L
  des <- pex_add_initial_shares(des, data.frame(strategy = "", state = "S", expression = "1"))
  expect_false(any(pex_validate(des)$severity == "error"))
  expect_true(found(des, "not used", "warning", "Starting shares"))
})

test_that("pex_model keeps values at the start by strategy, filling strategies without their own", {
  m <- pex_add_start_values(pex_test_three_state(), data.frame(
    strategy = c(NA, "New", NA, "Old"), state = c("Healthy", "Healthy", "Sick", "Sick"),
    value = c("cost", "cost", "qaly", "cost"), expression = c("200", "c_new", "-0.1", "")))
  expect_equal(m$start_values$strategy, c("Old", "Old", "New", "New"))
  expect_equal(m$start_values$state, c("Healthy", "Sick", "Healthy", "Sick"))
  expect_equal(m$start_values$value, c("cost", "qaly", "cost", "qaly"))
  expect_equal(m$start_values$expression, c("200", "-0.1", "c_new", "-0.1"))
  plain <- pex_test_three_state()
  expect_equal(names(plain$start_values), c("strategy", "state", "value", "expression"))
  expect_equal(nrow(plain$start_values), 0L)
  m2 <- pex_model(states = c("A", "B"), strategies = c("x", "y"),
                  start_values = data.frame(strategy = "y", state = "B", value = "cost",
                                            expression = "10"))
  expect_equal(m2$start_values$strategy, "y")
})

test_that("pex_validate flags values at the start it cannot use", {
  add <- function(strategy, state, value, expression) {
    pex_add_start_values(pex_test_three_state(), data.frame(
      strategy = strategy, state = state, value = value, expression = expression))
  }
  found <- function(model, text, severity = "error", section = NULL) {
    chk <- pex_validate(model)
    any(chk$severity == severity & grepl(text, chk$message, fixed = TRUE) &
          (is.null(section) | chk$section %in% section))
  }
  expect_false(any(pex_validate(add("New", c("Healthy", "Sick"), c("cost", "qaly"),
                                    c("c_new * 2", "-0.05")))$severity == "error"))
  x <- unclass(pex_test_three_state())
  x$parameters <- rbind(x$parameters, data.frame(
    name = "c_test", description = "", value = 250, dist = "fixed", se = NA, min = NA,
    max = NA, dsa_low = NA, dsa_high = NA, source = "", unit = "", confidential = FALSE))
  only <- pex_add_start_values(.pex_as_model(x), data.frame(
    strategy = "New", state = "Healthy", value = "cost", expression = "c_test"))
  chk <- pex_validate(only)
  expect_false(any(chk$severity == "error"))
  expect_false(any(grepl("c_test", chk$message, fixed = TRUE)))
  expect_true(found(add("Newer", "Sick", "cost", "1"),
                    "Values at the start row 1: unknown strategy 'Newer'."))
  expect_true(found(add("New", "Ill", "cost", "1"),
                    "Values at the start row 1: unknown state 'Ill'."))
  expect_true(found(add("New", "Sick", "utility", "1"), paste0(
    "Values at the start row 1: 'utility' is not a valid value here; use 'qaly', 'cost'.")))
  expect_true(found(add("New", c("Sick", "Sick"), "cost", c("1", "2")),
                    "There is a duplicate value 'cost' for state 'Sick' in strategy 'New'.",
                    section = "Values at the start"))
  expect_true(found(add("New", "Sick", "cost", "1 +"),
                    "Cost 'cost' at the start in 'Sick' (strategy 'New')",
                    section = "Values at the start"))
  expect_true(found(add("New", "Sick", "qaly", "q_unknown"), "q_unknown",
                    section = "Values at the start"))
  for (f in c("10 * cycle", "time", "1 - exp(-cycle_in_state)", "p_HD * 20",
              "0 * time_in_state")) {
    expect_true(found(add("New", "Sick", "qaly", f),
                      "QALYs at the start in 'Sick' (strategy 'New'): the values at the start ",
                      section = "Values at the start"), info = f)
    expect_true(found(add("New", "Sick", "qaly", f),
                      "cannot use cycle, time, cycle_in_state or time_in_state",
                      section = "Values at the start"), info = f)
  }
  expect_false(any(pex_validate(add("New", "Sick", "cost",
                                    "cycle_length * 10"))$severity == "error"))
  psm <- pex_add_start_values(pex_test_psm(), data.frame(strategy = "A", state = "PF",
                                                         value = "cost", expression = "100"))
  expect_false(any(pex_validate(psm)$section == "Values at the start"))
  des <- pex_example("ssd_sim")
  des$settings$patients <- 20L
  des <- pex_add_start_values(des, data.frame(strategy = "", state = "S", value = "cost",
                                              expression = "1"))
  expect_false(any(pex_validate(des)$severity == "error"))
  expect_true(found(des, "not used", "warning", "Values at the start"))
})

test_that("pex_checklist counts costs at the start as costs", {
  one <- pex_test_two_state()
  one$state_values <- one$state_values[one$state_values$value != "cost", ]
  start <- pex_add_start_values(one, data.frame(strategy = "", state = "Alive", value = "cost",
                                                expression = "500"))
  cl <- pex_checklist(start)
  expect_equal(cl$status[cl$item == "Add costs"], "done")
})

test_that("a partitioned survival model keeps its type and both kinds of formulas", {
  m <- pex_test_psm()
  expect_equal(m$type, "psm")
  expect_equal(nrow(m$curves), 4L)
  expect_equal(m$curves$strategy, c("A", "A", "B", "B"))
  expect_equal(m$curves$state, c("PF", "PD", "PF", "PD"))
  expect_false(any(pex_validate(m)$severity == "error"))
  m$transitions <- data.frame(strategy = "A", from = "PF", to = "Nowhere", expression = "x")
  m$states$initial <- c(0.3, 0, 0)
  m <- .pex_as_model(m)
  expect_equal(nrow(m$transitions), 1L)
  expect_false(any(pex_validate(m)$severity == "error"))
  mk <- pex_test_three_state()
  mk$curves <- data.frame(strategy = "Old", state = "Nowhere", expression = "x")
  mk <- .pex_as_model(mk)
  expect_equal(mk$type, "markov")
  expect_equal(nrow(mk$curves), 1L)
  expect_false(any(pex_validate(mk)$severity == "error"))
  expect_error(pex_model(type = "tree"), "type")
})

test_that("pex_validate flags partitioned survival structure errors", {
  m <- pex_test_psm()
  m$states$dead <- FALSE
  expect_true(has_check(m, "one dead state"))
  m <- pex_test_psm()
  m$states <- rbind(m$states, m$states[3, ])
  m$states$name[4] <- "Dead 2"
  expect_true(has_check(m, "one dead state"))
  m <- pex_test_psm()
  m$curves <- m$curves[!(m$curves$strategy == "B" & m$curves$state == "PD"), ]
  expect_true(has_check(m, "'PD' has no curve in strategy 'B'"))
  m <- pex_test_psm()
  m$curves <- rbind(m$curves, data.frame(strategy = "A", state = "Dead", expression = "0.5"))
  expect_true(has_check(m, "dead state 'Dead' has no curve"))
  m <- pex_test_psm()
  m$curves$state[1] <- "Gone"
  expect_true(has_check(m, "Gone"))
  m <- pex_test_psm()
  m$entry_values <- rbind(m$entry_values,
                          data.frame(strategy = "A", state = "PD", value = "cost",
                                     expression = "100"))
  expect_true(has_check(m, "only for the dead state"))
  m <- pex_test_psm()
  m$state_values$expression[1] <- "0.8 - 0.01 * time_in_state"
  expect_true(has_check(m, "time_in_state"))
  m <- pex_test_psm()
  m$curves$expression[1] <- "surv_exponential(time_in_state, r_os)"
  expect_true(has_check(m, "time_in_state"))
})

test_that("pex_validate refuses surv_from_tp() outside the curves of a partitioned survival model", {
  only <- paste("surv_from_tp\\(\\) builds a survival curve cycle by cycle, so it can only",
                "be used in the survival curves of a partitioned survival model")
  m <- pex_test_psm()
  m$curves$expression[1] <- "surv_from_tp(rate_to_prob(r_pfs, cycle_length))"
  expect_false(any(pex_validate(m)$severity == "error"))
  m$calculations <- data.frame(name = "s", description = "", expression = "surv_from_tp(0.1)")
  m <- .pex_as_model(m)
  expect_true(has_check(m, paste0("Calculation 's': ", only)))
  m <- pex_test_psm()
  pf_utility <- m$state_values$state == "PF" & m$state_values$value == "utility"
  m$state_values$expression[pf_utility] <- "0.8 * surv_from_tp(0.1)"
  expect_true(has_check(m, paste0("Utility of 'PF' \\(strategy 'A'\\): ", only)))
  expect_true(has_check(pex_test_two_state(p = "1 - surv_from_tp(0.1)"),
                        paste0("Transition 'Alive' -> 'Dead' \\(strategy 'Base'\\): ", only)))
})

test_that("pex_validate flags invalid probabilities at run time", {
  m <- pex_test_two_state(p = "1.2")
  expect_true(has_check(m, "between 0 and 1"))
  m <- pex_test_two_state(p = "-0.1")
  expect_true(has_check(m, "between 0 and 1"))
  m <- pex_test_two_state()
  m$transitions$expression[1] <- "0.95"
  expect_true(has_check(m, "sum to 1"))
  m <- pex_test_two_state(p = "ifelse(cycle == 3, 1.5, 0.1)")
  expect_true(has_check(m, "cycle 3"))
  m <- pex_test_two_state(p = "0.1 + 0 / (cycle - 3)")
  expect_true(has_check(m, "cycle 3"))
})

test_that("errors in a state that tracks time name the cycle in the state", {
  m <- pex_test_two_state(p = "ifelse(cycle_in_state == 3, 1.5, 0.1)")
  expect_true(has_check(m, "between 0 and 1.*cycle 3 in 'Alive'"))
  m <- pex_test_two_state(cost = "100 / (cycle_in_state - 3)")
  expect_true(has_check(m, "not a finite number.*cycle 3 in 'Alive'"))
})

test_that("pex_validate checks the time in a state", {
  m <- pex_example("sick_sicker_time")
  expect_false(any(pex_validate(m)$severity == "error"))
  expect_output(print(m), "Time in state: tracked for 'Sick' \\(75 cycles\\)")
  m2 <- m
  sick_cost <- m2$entry_values$state == "Sick" & m2$entry_values$value == "cost"
  m2$entry_values$expression[sick_cost] <- "ic_HS1 * (1 + time_in_state)"
  expect_true(has_check(m2, "cycle_in_state or time_in_state"))
  m3 <- m
  m3$calculations <- rbind(m3$calculations, data.frame(
    name = "late", description = "", expression = "cycle_in_state > 2"))
  dead_cost <- m3$entry_values$state == "Dead"
  m3$entry_values$expression[dead_cost] <- "ic_D * (1 + late)"
  expect_true(has_check(m3, "cycle_in_state or time_in_state"))
  for (bad in c(0, 2.5)) {
    m4 <- m
    m4$states$max_cycle_in_state[2] <- bad
    expect_true(has_check(m4, "whole number"), info = bad)
  }
  m5 <- m
  m5$states$max_cycle_in_state[1] <- 10
  expect_true(has_check(m5, "no effect", "warning"))
  m6 <- pex_test_three_state()
  m6$parameters$name[1] <- "cycle_in_state"
  expect_true(has_check(m6, "reserved"))
})

test_that("pex_validate flags value errors and suspicious values", {
  m <- pex_test_two_state(utility = "1.3")
  expect_true(has_check(m, "utility", "warning"))
  m <- pex_test_two_state(cost = "-5")
  expect_true(has_check(m, "negative", "warning"))
  m <- pex_test_two_state()
  m$state_values$value[1] <- "qaly"
  expect_true(has_check(m, "qaly"))
  m <- pex_test_two_state(n_cycles = 2)
  expect_true(has_check(m, "still alive", "warning"))
})

test_that("pex_validate warns about inputs that do not change the results", {
  m <- pex_test_three_state()
  expect_false(has_check(m, "change the results", "warning"))
  spare <- m$parameters[m$parameters$name %in% c("hr_new", "c_new"), ]
  spare$name <- c("hr_spare", "c_spare")
  m$parameters <- rbind(m$parameters, spare)
  m$calculations <- rbind(m$calculations,
                          data.frame(name = "p_spare", description = "",
                                     expression = "hr_spare * 2"))
  m$tables <- data.frame(name = "tbl", x = c(0, 10), y = c(1, 2))
  chk <- pex_validate(m)
  msg <- chk$message[chk$severity == "warning"]
  expect_true(any(grepl("Parameters 'hr_spare', 'c_spare' do not change the results",
                        msg, fixed = TRUE)))
  expect_true(any(grepl("Calculation 'p_spare' does not change the results", msg,
                        fixed = TRUE)))
  expect_true(any(grepl("Table 'tbl' does not change the results", msg, fixed = TRUE)))
  expect_equal(chk$item[grepl("Parameters 'hr_spare'", chk$message)], "hr_spare, c_spare")
  # A scenario's formula for a calculation uses what it names.
  m <- pex_add_scenarios(m, data.frame(scenario = "Spare", input = "p_HS",
                                       value = "p_HS * (1 + c_spare / 1000)"))
  m$state_values$expression[m$state_values$expression == "1000"] <- "1000 * lookup(tbl, cycle)"
  chk <- pex_validate(m)
  expect_true(any(grepl("Parameter 'hr_spare' does not change the results", chk$message,
                        fixed = TRUE)))
  expect_false(any(grepl("c_spare|'tbl'", chk$message)))
  m$transitions$expression[m$transitions$expression == "p_HS"] <- "p_HS +"
  chk <- pex_validate(m)
  expect_true(any(chk$severity == "error"))
  expect_false(any(grepl("change the results", chk$message)))
})

test_that("pex_validate warns about values each cycle in a dead state", {
  m <- pex_test_three_state()
  expect_false(has_check(m, "marked as dead but has", "warning"))
  dead_cost <- data.frame(strategy = c("Old", "New"), state = "Dead", value = "cost",
                          expression = "50")
  m$state_values <- rbind(m$state_values, dead_cost)
  expect_true(has_check(m, "'Dead' is marked as dead but has a cost per cycle in every strategy",
                        "warning"))
  m <- pex_test_three_state()
  m$state_values <- rbind(m$state_values, data.frame(strategy = "New", state = "Dead",
                                                     value = "utility", expression = "0.1"))
  expect_true(has_check(m, "'Dead' is marked as dead but has a utility per cycle in strategy 'New'",
                        "warning"))
})

test_that("pex_validate warns about a state that people stay in without QALYs", {
  m <- pex_test_three_state()
  expect_false(has_check(m, "utility of 0", "warning"))
  m$state_values$expression[m$state_values$strategy == "New" &
                              m$state_values$state == "Sick" &
                              m$state_values$value == "utility"] <- "0"
  expect_true(has_check(m, paste("'Sick' counts towards life years but has a utility of 0",
                                 "in strategy 'New'"), "warning"))
  m <- pex_test_three_state()
  m$states$dead <- FALSE
  expect_true(has_check(m, paste("'Dead' counts towards life years but has a utility of 0",
                                 "in every strategy"), "warning"))
  # Everyone leaves the starting state of the hip replacement model in the
  # first cycle, so its utility of 0 is no mistake.
  expect_false(has_check(pex_example("thr"), "utility of 0", "warning"))
})

test_that("pex_validate warns about a state no one is ever in", {
  m <- pex_test_three_state()
  expect_false(has_check(m, "No one is ever in", "warning"))
  m$transitions$expression[m$transitions$from == "Sick" & m$transitions$to == "Dead"] <- "0"
  m$transitions$expression[m$transitions$from == "Healthy" &
                             m$transitions$to == "Dead"] <- "0"
  expect_true(has_check(m, paste("No one is ever in state 'Dead', in any strategy: check",
                                 "the transitions into it"), "warning"))
  m <- pex_test_psm()
  m$curves$expression[m$curves$state == "PF"] <- "surv_exponential(time, r_os)"
  expect_true(has_check(m, paste("No one is ever in state 'PD', in any strategy: check",
                                 "the survival curves"), "warning"))
})

test_that("pex_validate warns about strategies with the same results", {
  m <- pex_test_three_state()
  expect_false(has_check(m, "same costs", "warning"))
  m$parameters$value[m$parameters$name == "hr_new"] <- 1
  m$parameters$value[m$parameters$name == "c_new"] <- 0
  chk <- pex_validate(m)
  expect_true(any(grepl("Strategies 'Old', 'New' give the same costs, QALYs and life years",
                        chk$message, fixed = TRUE)))
  expect_equal(chk$item[grepl("same costs", chk$message)], "Old, New")
  m <- .pex_copy_strategy(pex_test_three_state(), "New", "Copy")
  expect_true(has_check(m, "'New', 'Copy' give the same costs", "warning"))
  expect_false(has_check(m, "'Old', 'New' give", "warning"))
})

test_that("pex_validate warns about normal distributions below 0", {
  m <- pex_test_three_state()
  expect_false(has_check(m, "below 0", "warning"))
  m$parameters$dist[m$parameters$name == "u_S"] <- "normal"
  m$parameters$se[m$parameters$name == "u_S"] <- 0.3
  expect_true(has_check(m, paste("'u_S': its normal distribution gives values below 0 in",
                                 "2.3% of PSA samples"), "warning"))
  m$parameters$se[m$parameters$name == "u_S"] <- 0.1
  expect_false(has_check(m, "below 0", "warning"))
  m$parameters$dist[m$parameters$name == "hr_new"] <- "normal"
  m$parameters$value[m$parameters$name == "hr_new"] <- 0
  m$parameters$se[m$parameters$name == "hr_new"] <- 1
  expect_false(has_check(m, "below 0", "warning"))
})

test_that("pex_validate does not warn about normal coefficients of spline curves", {
  m <- pex_model(
    name = "Spline", type = "psm", settings = pex_settings(n_cycles = 5),
    states = data.frame(name = c("Alive", "Dead"), dead = c(FALSE, TRUE)),
    strategies = c("A", "B"),
    parameters = data.frame(name = c("g0", "g2", "b", "u"), value = c(0.12, 0.0018, 0.2, 0.7),
                            dist = "normal", se = c(0.2, 0.0023, 0.3, 0.3)),
    calculations = data.frame(name = "g0_b", expression = "g0 + b"),
    curves = data.frame(strategy = c("A", "B"), state = "Alive",
                        expression = c("surv_spline(time, c(g0, 1.06, g2), c(-6.68, -0.24, 2.28))",
                                       "surv_spline(time, c(g0_b, 1.06, g2), c(-6.68, -0.24, 2.28))")),
    state_values = data.frame(state = "Alive", value = "utility", expression = "u"))
  chk <- pex_validate(m)
  expect_equal(chk$item[grepl("below 0", chk$message)], "u")
})

test_that("pex_validate does not warn about normal parameters in arguments that can be negative", {
  m <- pex_model(
    name = "Signed", type = "psm", settings = pex_settings(n_cycles = 5),
    states = data.frame(name = c("PF", "PD", "Dead"), dead = c(FALSE, FALSE, TRUE)),
    strategies = c("A", "B"),
    parameters = data.frame(
      name = c("g_shape", "g_rate", "b", "m_log", "s_log", "mu", "q", "c_pd"),
      value = c(0.1, 0.2, 0.2, 1.5, 0.8, 1.2, 0.3, 500),
      dist = c("normal", "lognormal", "normal", "normal", "lognormal", "normal", "normal", "normal"),
      se = c(0.2, 0.1, 0.3, 1, 0.1, 1, 0.5, 400)),
    calculations = data.frame(name = "hr", expression = "exp(b)"),
    curves = data.frame(strategy = rep(c("A", "B"), each = 2), state = c("PF", "PD", "PF", "PD"),
                        expression = c("surv_gompertz(time, g_shape, g_rate)",
                                       "surv_lognormal(time, m_log, s_log)",
                                       "surv_gompertz(time, g_shape, g_rate)^hr",
                                       "surv_gengamma(time, mu, 0.5, q)")),
    state_values = data.frame(state = "PD", value = "cost", expression = "c_pd"))
  chk <- pex_validate(m)
  expect_equal(chk$item[grepl("below 0", chk$message)], "c_pd")
})

test_that("pex_validate does not warn about normal parameters inside plogis() and pnorm()", {
  m <- pex_model(
    name = "Cure", type = "psm", settings = pex_settings(n_cycles = 5),
    states = data.frame(name = c("Alive", "Dead"), dead = c(FALSE, TRUE)),
    strategies = c("A", "B"),
    parameters = data.frame(name = c("logit_cure", "probit_cure", "b", "shape", "scale", "u"),
                            value = c(0.3, 0.25, 0.2, 1.2, 3, 0.7),
                            dist = c("normal", "normal", "normal", "lognormal", "lognormal",
                                     "normal"),
                            se = c(0.5, 0.4, 0.3, 0.1, 0.1, 0.3)),
    calculations = data.frame(name = "cure_b", expression = "pnorm(probit_cure + b)"),
    curves = data.frame(strategy = c("A", "B"), state = "Alive",
                        expression = c(paste("plogis(logit_cure) + (1 - plogis(logit_cure)) *",
                                             "surv_weibull(time, shape, scale)"),
                                       "cure_b + (1 - cure_b) * surv_weibull(time, shape, scale)")),
    state_values = data.frame(state = "Alive", value = "utility", expression = "u"))
  chk <- pex_validate(m)
  expect_false(any(chk$severity == "error"))
  expect_equal(chk$item[grepl("below 0", chk$message)], "u")
})

test_that("pex_validate does not warn about normal parameters as waning_hr()'s start or time", {
  m <- pex_model(
    name = "Waning", type = "psm", settings = pex_settings(n_cycles = 5),
    states = data.frame(name = c("Alive", "Dead"), dead = c(FALSE, TRUE)),
    strategies = c("A", "B"),
    parameters = data.frame(name = c("hr_new", "lag", "wane_start", "wane_years", "u"),
                            value = c(0.7, 0.1, 0.5, 2, 0.7), dist = "normal",
                            se = c(0.4, 0.2, 0.5, 1.5, 0.3)),
    calculations = data.frame(name = "hr_t",
                              expression = "waning_hr(hr_new, time + lag, wane_start, wane_years)"),
    curves = data.frame(strategy = c("A", "B"), state = "Alive",
                        expression = c("surv_weibull(time, 1.2, 3)",
                                       paste("surv_from_tp(apply_hr(tp_weibull(time, cycle_length,",
                                             "1.2, 3), hr_t))"))),
    state_values = data.frame(state = "Alive", value = "utility", expression = "u"))
  below <- \(chk) sort(chk$item[grepl("below 0", chk$message)])
  expect_equal(below(pex_validate(m)), c("hr_new", "u", "wane_years"))
  # The web version runs the PExEasy sources alone, without WARDEN's waning_hr().
  files <- list.files(test_path("..", "..", "R"), pattern = "^pex_.*[.]R$", full.names = TRUE)
  skip_if(length(files) == 0, "package sources not available")
  web <- new.env(parent = as.environment("package:stats"))
  for (f in files) sys.source(f, envir = web)
  expect_false(exists("waning_hr", envir = web, mode = "function"))
  expect_equal(below(web$pex_validate(m)), c("hr_new", "u", "wane_years"))
})

test_that("pex_validate does not warn about normal parameters where simulations take any number", {
  pars <- c("lsh", "lsc", "mu_n", "sd_n", "m_q", "s_q", "g_sh", "g_rt", "cg_sh", "gg_mu", "gg_q",
            "z", "s_p", "p_b", "p_lr", "qt_m", "qt_s")
  m <- pex_model(
    type = "des", name = "Signed", settings = pex_settings(patients = 10L),
    strategies = c("A", "B"),
    parameters = data.frame(name = pars, value = 0.5, dist = "normal", se = 1),
    items = data.frame(
      name = c("b_item", "lr", "t_w", "t_n", "u_q", "g_t", "c_x"), level = "patient_strategy",
      expression = c("p_b", "1", "draw_tte(1, \"weibull\", lsh, lsc)",
                     "draw_tte(1, \"norm\", mu_n, sd_n, beta_tx = 0)", "qnorm(0.5, m_q, s_q)",
                     "qgompertz(0.5, g_sh, g_rt) + qcond_gompertz(0.5, cg_sh, 1)", "0")),
    events = data.frame(name = c("progression", "death")),
    reactions = data.frame(
      event = c("", "", "progression", "progression", "death"),
      action = c("schedule", "schedule", "set", "change_time", "end"),
      target = c("progression", "death", "lr", "death", ""),
      expression = c("t_w + rlnorm(1, b_item, 0.5)",
                     "5 + t_n + u_q + g_t + qgengamma(0.5, gg_mu, 1, gg_q)", "p_lr",
                     paste("time + draw_tte(1, \"exp\", lr) +",
                           "qtimecov(0.5, a = qt_m, b = qt_s, dist = \"norm\")"), ""),
      condition = c("", "", "pnorm(z, 0, s_p) > 0.5", "", "")),
    outcomes = data.frame(variable = "c_x", kind = "cost", accrual = "instant"))
  chk <- pex_validate(m)
  expect_false(any(chk$severity == "error"))
  expect_equal(sort(chk$item[grepl("below 0", chk$message)]),
               c("g_rt", "qt_s", "s_p", "s_q", "sd_n"))
})

test_that("the examples have none of the warnings about common mistakes", {
  pattern <- paste("change the results", "marked as dead but has", "utility of 0",
                   "No one is ever in", "same costs", "below 0", sep = "|")
  for (ex in c("hiv", "thr", "sick_sicker", "sick_sicker_time", "cancer_psm")) {
    expect_false(has_check(pex_example(ex), pattern, "warning"), info = ex)
  }
})

test_that("pex_validate flags table errors", {
  m <- pex_example("thr")
  m$tables$x[m$tables$name == "mr_female"][2] <- 30
  expect_true(has_check(m, "increasing"))
  m <- pex_example("thr")
  m$calculations$expression[m$calculations$name == "mr"] <-
    "lookup(mr_unknown, age)"
  expect_true(has_check(m, "mr_unknown"))
})

test_that("pex_model stores scenarios as exact text and drops blank rows", {
  m <- pex_add_scenarios(pex_test_three_state(), data.frame(
    scenario = c("Cheap", "", "Cheap"), input = c("c_new", "", "discount_costs"),
    value = c(0.1 + 0.2, NA, 0)))
  expect_equal(m$scenarios$scenario, c("Cheap", "Cheap"))
  expect_equal(m$scenarios$value, c("0.30000000000000004", "0"))
  expect_equal(nrow(pex_test_three_state()$scenarios), 0)
  expect_output(print(m), "Scenarios: +Cheap")
})

test_that("pex_model keeps correlations and drops blank rows", {
  m <- pex_add_correlations(pex_test_three_state(), data.frame(
    parameter_1 = c("u_H", "", "base_rate"), parameter_2 = c("u_S", "", "hr_new"),
    correlation = c(0.5, NA, -0.3)))
  expect_equal(m$correlations, data.frame(parameter_1 = c("u_H", "base_rate"),
                                          parameter_2 = c("u_S", "hr_new"),
                                          correlation = c(0.5, -0.3),
                                          kind = c("normal", "normal")))
  expect_false(any(pex_validate(m)$severity == "error"))
  expect_output(print(m), "Correlations: 2 pairs of parameters")
  expect_equal(nrow(pex_test_three_state()$correlations), 0)
  expect_equal(pex_model(correlations = m$correlations)$correlations, m$correlations)
})

test_that("a rank correlation gives the parameters exactly that rank correlation", {
  m <- pex_add_correlations(pex_test_three_state(), data.frame(
    parameter_1 = c("u_H", "p_SD"), parameter_2 = c("base_rate", "hr_new"),
    correlation = c(0.6, -0.4), kind = c("Rank", "")))
  expect_equal(m$correlations$kind, c("rank", "normal"))
  expect_false(any(pex_validate(m)$severity == "error"))
  expect_equal(.pex_correlation_matrix(m)["u_H", "base_rate"], 2 * sin(pi * 0.6 / 6))
  s <- pex_sample_parameters(m, 20000, seed = 3)
  expect_equal(stats::cor(s[, "u_H"], s[, "base_rate"], method = "spearman"), 0.6, tolerance = 0.02)
  m$correlations$kind[1] <- "pearson"
  expect_match(paste(pex_validate(m)$message, collapse = " "), "the kind must be")
})

test_that("pex_model keeps observed survival and drops blank rows", {
  m <- pex_add_observed(pex_test_psm(), data.frame(
    strategy = c("A", "", "B"), curve = c("", NA, "PF"), time = c(0.5, NA, 1),
    survival = c(0.9, NA, 0.8)))
  expect_equal(m$observed, data.frame(strategy = c("A", "B"),
                                      curve = c("Overall survival", "PF"),
                                      time = c(0.5, 1), survival = c(0.9, 0.8)))
  expect_false(any(pex_validate(m)$section == "Observed survival"))
  expect_output(print(m), "Observed survival: 2 points")
  expect_equal(pex_model(observed = m$observed)$observed, m$observed)
  none <- pex_test_psm()
  expect_named(none$observed, c("strategy", "curve", "time", "survival"))
  expect_equal(nrow(none$observed), 0)
  expect_false(any(grepl("Observed", capture.output(print(none)))))
})

test_that("pex_model keeps calibration targets and parameters and drops blank rows", {
  m <- pex_add_calibration(
    pex_test_three_state(),
    targets = data.frame(strategy = c("Old", "", "New"), state = c("Dead", NA, "Sick"),
                         time = c(5, NA, 2.5), share = c(0.3, NA, 0.2), weight = c(NA, NA, 2)),
    parameters = data.frame(parameter = c("hr_new", "", "p_SD"), lower = c(0.1, NA, NA),
                            upper = c(1, NA, NA), start = c("0.5 0.8", "", "")))
  expect_equal(m$calibration_targets,
               data.frame(strategy = c("Old", "New"), state = c("Dead", "Sick"),
                          time = c(5, 2.5), share = c(0.3, 0.2), weight = c(NA, 2),
                          n = c(NA_real_, NA_real_)))
  expect_equal(m$calibration_parameters,
               data.frame(parameter = c("hr_new", "p_SD"), lower = c(0.1, NA),
                          upper = c(1, NA), start = c("0.5 0.8", "")))
  expect_false(any(pex_validate(m)$section %in% c("Calibration targets",
                                                  "Parameters to calibrate")))
  expect_output(print(m), "Calibration: 2 targets, 2 parameters to calibrate")
  expect_true(.pex_same_results(m, pex_test_three_state()))
  expect_equal(pex_run(m)$summary, pex_run(pex_test_three_state())$summary)
  direct <- pex_model(calibration_targets = m$calibration_targets,
                      calibration_parameters = m$calibration_parameters)
  expect_identical(direct$calibration_targets, m$calibration_targets)
  expect_identical(direct$calibration_parameters, m$calibration_parameters)
  none <- pex_test_three_state()
  expect_named(none$calibration_targets, c("strategy", "state", "time", "share", "weight", "n"))
  expect_named(none$calibration_parameters, c("parameter", "lower", "upper", "start"))
  expect_equal(nrow(none$calibration_targets), 0)
  expect_equal(nrow(none$calibration_parameters), 0)
  expect_false(any(grepl("Calibration", capture.output(print(none)))))
})

test_that("pex_validate flags calibration rows that cannot be used", {
  m <- pex_add_calibration(
    pex_test_three_state(),
    targets = data.frame(strategy = c("Old", "Gone", "New", "New", ""),
                         state = c("Dead", "Dead", "Nowhere", "Sick", "Dead"),
                         time = c(5, 5, 5, 16, -1), share = c(0.3, 0.3, 0.3, 30, 0.1),
                         weight = c(1, 1, NA, -1, 1)),
    parameters = data.frame(
      parameter = c("hr_new", "hr_new", "p_HS", "gone", "", "base_rate", "p_SD", "u_S", "u_H"),
      lower = c(NA, NA, NA, NA, 0, 1, NA, 0, NA),
      upper = c(NA, NA, NA, NA, 1, 0.5, NA, 0.5, NA),
      start = c("0.5 0.7 0.9", "", "", "", "", "", "0.1,0.2", "0.6", "0.8 0.9")))
  chk <- pex_validate(m)
  tg <- chk[chk$section == "Calibration targets", ]
  expect_equal(tg$severity, rep("warning", 4))
  expect_equal(tg$item, paste("row", 2:5))
  expect_match(tg$message[1], paste0(
    "Calibration targets row 2: 'Gone' is not a strategy of the model; the row is left out ",
    "of the comparison with the targets, and the calibration cannot run until it is fixed."),
    fixed = TRUE)
  expect_match(tg$message[2], "'Nowhere' is not a state of the model", fixed = TRUE)
  expect_match(tg$message[3], paste(
    "the time is after the time horizon (15 years); the share must be between 0 and 1",
    "(0.85 for 85%); the weight must be a number of at least 0"), fixed = TRUE)
  expect_match(tg$message[4], "the strategy is missing; the time cannot be negative",
               fixed = TRUE)
  pr <- chk[chk$section == "Parameters to calibrate", ]
  expect_equal(pr$severity, rep("warning", 8))
  expect_equal(pr$item, paste("row", 2:9))
  expect_match(pr$message[1], paste0("Parameters to calibrate row 2: 'hr_new' is named in an ",
                                     "earlier row; the calibration cannot run until the row ",
                                     "is fixed."), fixed = TRUE)
  expect_match(pr$message[2], "'p_HS' is a calculation: calibrate the parameters it uses",
               fixed = TRUE)
  expect_match(pr$message[3], "'gone' is not a parameter of the model", fixed = TRUE)
  expect_match(pr$message[4], "the parameter is missing", fixed = TRUE)
  expect_match(pr$message[5], "the lower bound must be below the upper bound", fixed = TRUE)
  expect_match(pr$message[6], "the starts must be numbers separated by spaces or semicolons",
               fixed = TRUE)
  expect_match(pr$message[7], "the start 0.6 is outside the bounds (0 to 0.5)", fixed = TRUE)
  expect_match(pr$message[8], "it has 2 starts where another row has 3", fixed = TRUE)
  d <- pex_add_calibration(pex_test_des(), targets = data.frame(strategy = "X", state = "Y",
                                                                  time = 1, share = 2))
  expect_false(any(pex_validate(d)$section == "Calibration targets"))
})

test_that("pex_validate flags correlations that cannot be used", {
  correlation_errors <- function(p1, p2, r) {
    m <- pex_add_correlations(pex_test_three_state(), data.frame(
      parameter_1 = p1, parameter_2 = p2, correlation = r))
    chk <- pex_validate(m)
    chk$message[chk$severity == "error" & chk$section == "Parameters"]
  }
  expect_match(correlation_errors("u_H", "u_X", 0.5), "'u_X' is not a parameter")
  expect_match(correlation_errors("", "u_S", 0.5), "choose two parameters")
  expect_match(correlation_errors("u_H", "u_H", 0.5), "two different parameters")
  expect_match(correlation_errors("u_H", "c_new", 0.5), "'c_new' has no PSA distribution")
  expect_match(correlation_errors("u_H", "u_S", 1), "between -1 and 1")
  expect_match(correlation_errors("u_H", "u_S", NA), "between -1 and 1")
  expect_match(correlation_errors(c("u_H", "u_S"), c("u_S", "u_H"), c(0.5, 0.4)),
               "more than once")
  expect_length(correlation_errors("u_H", "u_S", -0.99), 0)

  msg <- correlation_errors(c("u_H", "u_S", "u_H", "base_rate"),
                            c("u_S", "p_SD", "p_SD", "hr_new"), c(0.9, 0.9, -0.9, 0.5))
  expect_length(msg, 1)
  expect_match(msg, "'p_SD', 'u_H' and 'u_S' are not consistent", fixed = TRUE)
  expect_false(grepl("base_rate", msg))
})

test_that("pex_set_covariance sets standard errors and correlations from a matrix", {
  m <- pex_add_correlations(pex_test_three_state(), data.frame(
    parameter_1 = c("u_H", "base_rate"), parameter_2 = c("u_S", "hr_new"),
    correlation = c(0.5, -0.3)))
  V <- matrix(c(0.04, -0.006, -0.006, 0.01), 2, 2,
              dimnames = rep(list(c("hr_new", "base_rate")), 2))
  m2 <- pex_set_covariance(m, V)
  expect_equal(pex_set_covariance(m, as.data.frame(V)), m2)
  se <- stats::setNames(m2$parameters$se, m2$parameters$name)
  expect_equal(unname(se[c("hr_new", "base_rate", "u_H")]), c(0.2, 0.1, 0.03))
  expect_equal(m2$correlations, data.frame(parameter_1 = c("u_H", "hr_new"),
                                           parameter_2 = c("u_S", "base_rate"),
                                           correlation = c(0.5, -0.3),
                                           kind = c("normal", "normal")))
  m3 <- pex_set_covariance(m, matrix(c(1, 0.2, 0.2, 1), 2, 2), parameters = c("u_H", "u_S"),
                           type = "correlation")
  expect_equal(m3$parameters, m$parameters)
  expect_equal(m3$correlations$correlation, c(-0.3, 0.2))
  m4 <- pex_set_covariance(m, diag(c(0.01, 0.0009)), parameters = c("u_H", "u_S"))
  expect_equal(m4$correlations, m$correlations[2, ], ignore_attr = TRUE)
  expect_equal(m4$parameters$se[m4$parameters$name %in% c("u_H", "u_S")], c(0.1, 0.03))
  thr <- pex_example("thr")
  V <- pex_thr_vcov()
  expect_equal(pex_set_covariance(thr, V)$correlations, thr$correlations)
  expect_equal(pex_set_covariance(thr, V)$parameters, thr$parameters)
})

test_that("pex_set_covariance explains matrices it cannot use", {
  m <- pex_test_three_state()
  V <- matrix(c(0.04, 0.01, 0.01, 0.01), 2, 2, dimnames = rep(list(c("hr_new", "base_rate")), 2))
  expect_error(pex_set_covariance(m, "a"), "square numeric matrix")
  expect_error(pex_set_covariance(m, V[, 1, drop = FALSE]), "square numeric matrix")
  W <- V
  W[1, 1] <- NA
  expect_error(pex_set_covariance(m, W), "square numeric matrix")
  expect_error(pex_set_covariance(m, unname(V)), "parameter names")
  expect_error(pex_set_covariance(m, V, parameters = "hr_new"), "one per row")
  expect_error(pex_set_covariance(m, V, parameters = c("hr_new", "hr_new")), "more than once")
  expect_error(pex_set_covariance(m, V, parameters = c("hr_new", "nope")),
               "'nope' is not a parameter")
  expect_error(pex_set_covariance(m, V, parameters = c("hr_new", "c_new")),
               "'c_new' has no PSA distribution")
  u <- m
  u$parameters$dist[2] <- "uniform"
  expect_error(pex_set_covariance(u, V), "'hr_new' has a uniform distribution")
  W <- V
  W[1, 2] <- 0.02
  expect_error(pex_set_covariance(m, W), "not symmetric")
  W <- V
  W[2, 2] <- 0
  expect_error(pex_set_covariance(m, W), "variance of 'base_rate'")
  expect_error(pex_set_covariance(m, V, type = "correlation"), "diagonal")
  expect_error(pex_set_covariance(m, matrix(1, 2, 2, dimnames = dimnames(V)), type = "correlation"),
               "between -1 and 1")
  R3 <- matrix(c(1, 0.9, -0.9, 0.9, 1, 0.9, -0.9, 0.9, 1), 3, 3,
               dimnames = rep(list(c("base_rate", "hr_new", "p_SD")), 2))
  expect_error(pex_set_covariance(m, R3, type = "correlation"), "positive definite")
  expect_error(pex_set_covariance(list(), V), "pex_model")
})

test_that("pex_set_samples adds, replaces and removes a set of samples", {
  m <- pex_add_correlations(pex_test_three_state(), data.frame(
    parameter_1 = c("hr_new", "u_H"), parameter_2 = c("base_rate", "u_S"),
    correlation = c(0.3, 0.5)))
  draws <- data.frame(hr_new = c(0.5, 0.6, 0.8), p_SD = c(0.1, 0.12, 0.08))
  m1 <- pex_set_samples(m, draws, "NMA")
  expect_equal(m1$samples, data.frame(set = "NMA", sample = rep(1:3, 2),
                                      parameter = rep(c("hr_new", "p_SD"), each = 3),
                                      value = c(0.5, 0.6, 0.8, 0.1, 0.12, 0.08)))
  expect_equal(m1$parameters$dist, c("gamma", "samples", "samples", "fixed", "beta", "beta"))
  cols <- c("value", "se", "dsa_low", "dsa_high")
  expect_equal(m1$parameters[cols], m$parameters[cols])
  expect_equal(m1$correlations, m$correlations[2, ], ignore_attr = TRUE)
  expect_equal(pex_validate(m1)$message, pex_validate(m)$message)
  expect_equal(pex_set_samples(m, as.matrix(draws), "NMA"), m1)
  expect_equal(pex_set_samples(m, draws)$samples$set, rep("Samples", 6))
  expect_equal(pex_set_samples(m, draws, "NMA", value = "mean")$parameters$value[2:3],
               unname(colMeans(draws)))
  expect_equal(pex_set_samples(m, draws, "NMA", value = "median")$parameters$value[2:3],
               c(0.6, 0.1))

  m2 <- pex_set_samples(m1, data.frame(u_S = c(0.5, 0.7)), "Utility")
  expect_equal(nrow(m2$correlations), 0)
  m3 <- pex_set_samples(m2, data.frame(hr_new = c(0.55, 0.65)), "NMA")
  expect_equal(m3$samples$set, c("NMA", "NMA", "Utility", "Utility"))
  expect_equal(m3$samples$value, c(0.55, 0.65, 0.5, 0.7))
  expect_equal(m3$parameters$dist, c("gamma", "samples", "fixed", "fixed", "beta", "samples"))
  m4 <- pex_set_samples(m3, NULL, "NMA")
  expect_equal(m4$samples$set, c("Utility", "Utility"))
  expect_equal(m4$parameters$dist, c("gamma", "fixed", "fixed", "fixed", "beta", "samples"))
  expect_equal(m4$parameters$value, m$parameters$value)
  expect_equal(nrow(pex_set_samples(m4, NULL, "Utility")$samples), 0)
})

test_that("pex_set_samples explains tables it cannot use", {
  m <- pex_set_samples(pex_test_three_state(), data.frame(u_S = c(0.5, 0.7)), "Utility")
  draws <- data.frame(hr_new = c(0.5, 0.6), p_SD = c(0.1, 0.12))
  for (bad in list("", NA_character_, c("A", "B"), 1)) {
    expect_error(pex_set_samples(m, draws, bad), "'set' must be the name of the set",
                 fixed = TRUE)
  }
  for (bad in list("a", list(hr_new = 1), matrix("a", 1, 1, dimnames = list(NULL, "hr_new")))) {
    expect_error(pex_set_samples(m, bad), "'samples' must be a data frame or matrix of numbers",
                 fixed = TRUE)
  }
  expect_error(pex_set_samples(m, data.frame(hr_new = c("a", "b"))),
               "Column 'hr_new' of 'samples' must hold numbers.", fixed = TRUE)
  expect_error(pex_set_samples(m, unname(as.matrix(draws))), "'samples' needs column names",
               fixed = TRUE)
  expect_error(pex_set_samples(m, draws[0, ]), "'samples' has no samples", fixed = TRUE)
  expect_error(pex_set_samples(m, draws[, 0]), "'samples' has no samples", fixed = TRUE)
  expect_error(pex_set_samples(m, cbind(draws, hr_new = 0.4)),
               "'hr_new' is given more than once.", fixed = TRUE)
  expect_error(pex_set_samples(m, data.frame(nope = 1)), "'nope' is not a parameter of the model.",
               fixed = TRUE)
  bad <- draws
  for (v in c(NA, -Inf)) {
    bad$p_SD[2] <- v
    expect_error(pex_set_samples(m, bad), paste0("Column 'p_SD' of 'samples' has a value that ",
                                                 "is not a finite number (row 2)."), fixed = TRUE)
  }
  expect_error(pex_set_samples(m, data.frame(u_S = 0.6), "Other"),
               "'u_S' is in the set 'Utility': remove it from that set first.", fixed = TRUE)
  expect_error(pex_set_samples(m, NULL, "NMA"), "The model has no set 'NMA' to remove.",
               fixed = TRUE)
  expect_error(pex_set_samples(m, draws, value = "mode"), "should be one of")
  expect_error(pex_set_samples(list(), draws), "pex_model")
})

test_that("pex_set_covariance refuses a parameter drawn from samples", {
  m <- pex_set_samples(pex_test_three_state(), data.frame(hr_new = c(0.5, 0.7)), "NMA")
  V <- diag(c(0.01, 0.0016))
  dimnames(V) <- rep(list(c("hr_new", "base_rate")), 2)
  expect_error(pex_set_covariance(m, V),
               paste0("'hr_new' is drawn from its samples, which give its spread and ",
                      "correlations: give it another distribution first."), fixed = TRUE)
})

test_that("pex_validate checks the sets of samples and the parameters drawn from them", {
  m <- pex_set_samples(pex_test_three_state(),
                       data.frame(hr_new = c(0.5, 0.6, 0.8), p_SD = c(0.1, 0.12, 0.08)), "NMA")
  base <- pex_validate(m)$message
  problems <- function(model) {
    chk <- pex_validate(model)
    chk <- chk[!chk$message %in% base & chk$section != "Settings", ]
    paste(chk$severity, chk$section, chk$message, sep = " | ")
  }
  rows <- function(samples) {
    x <- unclass(m)
    x$samples <- samples
    .pex_as_model(x)
  }
  s <- m$samples
  t <- s
  t$set[c(2, 5)] <- ""
  expect_equal(problems(rows(t)),
               "error | Samples | Samples row 2 (and 1 more row): give the name of its set.")
  t <- s
  t$sample[3:5] <- c(0.5, NA, 0)
  expect_equal(problems(rows(t)), paste0("error | Samples | Samples row 3 (and 2 more rows): ",
                                         "the sample must be a whole number of 1 or more."))
  t <- s
  t$parameter[c(1, 4, 5)] <- c("nope", "", "nope")
  expect_equal(problems(rows(t)),
               c("error | Samples | Samples row 4: choose a parameter.",
                 paste0("error | Samples | Samples row 1 (and 1 more row): 'nope' is not a ",
                        "parameter of the model.")))
  t <- s
  t$value[6] <- Inf
  expect_equal(problems(rows(t)),
               "error | Samples | Samples row 6: the value must be a finite number.")
  t <- rbind(s, data.frame(set = "B", sample = 1:3, parameter = "hr_new", value = 0.6))
  expect_equal(problems(rows(t)), paste0("error | Samples | Samples: 'hr_new' is in more than ",
                                         "one set ('NMA' and 'B'): a parameter can be in one ",
                                         "set only."))
  expect_equal(problems(rows(s[-2, ])),
               "error | Samples | Samples: set 'NMA' has no value of 'hr_new' for sample 2.")
  expect_equal(problems(rows(rbind(s, s[3, ]))),
               paste0("error | Samples | Samples: set 'NMA' gives sample 3 of 'hr_new' more ",
                      "than once (rows 3 and 7)."))
  t <- s
  t$sample[6] <- 4
  expect_equal(problems(rows(t)),
               c("error | Samples | Samples: set 'NMA' has no value of 'hr_new' for sample 4.",
                 "error | Samples | Samples: set 'NMA' has no value of 'p_SD' for sample 3."))

  t <- m
  t$parameters$dist[1] <- "samples"
  expect_equal(problems(t), paste0("error | Parameters | Parameter 'base_rate': a samples ",
                                   "distribution needs its samples in the samples table."))
  t <- m
  t$parameters$dist[2] <- "lognormal"
  expect_equal(problems(t), paste0("warning | Samples | Samples: set 'NMA' has samples of ",
                                   "'hr_new', whose distribution is lognormal, so the PSA does ",
                                   "not use them."))
  t <- m
  t$parameters$value[2] <- 0.4
  expect_equal(problems(t), paste0("warning | Parameters | Parameter 'hr_new': the value (0.4) ",
                                   "is outside the range of its samples (0.5 to 0.8)."))
  t <- m
  t$parameters[2, c("se", "min", "max")] <- list(NA, 3, 1)
  expect_equal(problems(t), character())
  t <- pex_add_correlations(m, data.frame(parameter_1 = "u_H", parameter_2 = "hr_new",
                                          correlation = 0.2))
  expect_equal(problems(t), paste0("error | Parameters | Correlation of 'u_H' and 'hr_new': ",
                                   "'hr_new' is drawn from its samples, which give its ",
                                   "correlations, so it cannot be correlated here."))
  t <- m
  t$parameters$dist[1] <- "weibull"
  expect_match(problems(t), paste0("Use one of: fixed, normal, beta, gamma, lognormal, ",
                                   "uniform, triangular, pert, truncnormal, truncgamma, ",
                                   "trunclognormal, shiftedgamma, shiftedlognormal, dirichlet, ",
                                   "samples."), fixed = TRUE)
  for (ex in c("migraine_tree", "ssd_sim")) {
    t <- pex_example(ex)
    t$parameters$dist[1] <- "samples"
    expect_match(pex_validate(t)$message, "a samples distribution needs its samples",
                 all = FALSE, info = ex)
  }
})

test_that("Dirichlet groups are checked", {
  m <- pex_test_dirichlet()
  problems <- function(model, severity = "error") {
    chk <- pex_validate(model)
    chk$message[chk$severity == severity]
  }
  expect_length(problems(m), 0L)
  # The model keeps 10.9% alive at the end, which the horizon's check warns of.
  expect_length(grep("still alive at the end of the time horizon", problems(m, "warning"),
                     value = TRUE, invert = TRUE, fixed = TRUE), 0L)
  has <- function(model, msg, severity = "error") {
    expect_true(msg %in% problems(model, severity), info = msg)
  }
  t <- m
  t$dirichlet <- t$dirichlet[1:2, ]
  has(t, paste0("Parameter 'p_HD': a Dirichlet distribution needs the parameter in a group of ",
                "the Dirichlet table, with its count."))
  t <- m
  t$dirichlet$parameter[3] <- "p_XX"
  has(t, "Dirichlet row 3: 'p_XX' is not a parameter of the model.")
  t <- m
  t$dirichlet$parameter[3] <- "p_HH"
  has(t, "Dirichlet row 3: 'p_HH' is in more than one row: a parameter can be in one group only.")
  t <- m
  t$dirichlet$count[1] <- 0
  has(t, "Dirichlet row 1: the count must be a number greater than 0.")
  t <- m
  t$dirichlet$group[3] <- "other"
  has(t, paste0("Dirichlet group 'other': a group needs two or more parameters with the ",
                "distribution dirichlet, such as the probabilities of all the ways out of a ",
                "state."))
  t <- pex_test_dirichlet(values = c(0.7, 0.2, 0.2))
  has(t, paste0("Dirichlet group 'from_healthy': the values of 'p_HH', 'p_HS' and 'p_HD' add up ",
                "to 1.1, not 1: a group holds probabilities that add up to 1, such as those of ",
                "all the ways out of a state."))
  t <- pex_test_dirichlet(values = c(1, 0.2, 0.1))
  has(t, paste0("Parameter 'p_HH': a Dirichlet distribution needs a value strictly between 0 ",
                "and 1 (where an analysis, scenario or subgroup sets other probabilities of its ",
                "group, it takes what they leave of 1)."))
  has(pex_test_dirichlet(counts = c(60, 30, 10)),
      paste0("Dirichlet group 'from_healthy': the value of 'p_HH' (0.7) is not its count's share ",
             "of the group's total (60 of 100, 0.6). The PSA draws the group around the values, ",
             "with the total of the counts as its weight of evidence."), "warning")
  t <- m
  t$dirichlet <- rbind(t$dirichlet, data.frame(group = "g", parameter = "p_SD", count = 5))
  has(t, "Dirichlet row 4: 'p_SD' has the distribution beta, so the PSA does not use this row.",
      "warning")
  t <- pex_add_correlations(m, data.frame(parameter_1 = "p_HH", parameter_2 = "p_SD",
                                          correlation = 0.2))
  has(t, paste0("Correlation of 'p_HH' and 'p_SD': 'p_HH' is drawn with its Dirichlet group, ",
                "which gives its correlations, so it cannot be correlated here."))
})

test_that("pex_validate reports scenario rows that cannot be used as warnings", {
  scenario_warnings <- function(model) {
    chk <- pex_validate(model)
    expect_false(any(chk$severity == "error"))
    chk$message[chk$section == "Scenarios" & chk$severity == "warning"]
  }
  m <- pex_test_three_state()
  bad <- list(c("", "hr_new", "0.5", "name"),
              c("Base case", "hr_new", "0.5", "Base case"),
              c("S", "", "0.5", "choose"),
              c("S", "nothing", "0.5", "nothing"),
              c("S", "hr_new", "", "value"),
              c("S", "hr_new", "half", "number"),
              c("S", "discount_costs", "1.5", "0.015"),
              c("S", "time_horizon", "0.2", "horizon"),
              c("S", "correction", "midpoint", "midpoint"),
              c("S", "p_HS", "rate_to_prob(base_ratee)", "base_ratee"),
              c("S", "p_HS", "system('ls')", "system"))
  for (b in bad) {
    ms <- pex_add_scenarios(m, data.frame(scenario = b[1], input = b[2], value = b[3]))
    expect_match(scenario_warnings(ms), b[4], all = FALSE, info = b[4])
  }
  twice <- pex_add_scenarios(m, data.frame(scenario = "S", input = "hr_new",
                                           value = c("0.5", "0.7")))
  expect_match(scenario_warnings(twice), "more than once", all = FALSE)
  both <- m
  both$calculations <- rbind(both$calculations,
                             data.frame(name = "correction", description = "", expression = "1"))
  both <- pex_add_scenarios(both, data.frame(scenario = "S", input = "correction",
                                             value = "start"))
  expect_match(scenario_warnings(both), "both", all = FALSE)
  ok <- pex_add_scenarios(m, data.frame(
    scenario = "S", input = c("hr_new", "time_horizon", "correction", "p_HS"),
    value = c("0.5", "10", "start", "rate_to_prob(base_rate * 2)")))
  expect_length(scenario_warnings(ok), 0)
  no_cycle <- unclass(ok)
  no_cycle$settings$cycle_length <- NA_real_
  chk <- pex_validate(.pex_as_model(no_cycle))
  expect_match(chk$message[chk$section == "Scenarios"], "cycle length", all = FALSE)
})

test_that("pex_model keeps subgroups and their values as exact text and drops blank rows", {
  m <- pex_model(
    subgroups = data.frame(name = c("Young", "", "Old"), description = c("Under 60", "", ""),
                           weight = c(0.25, NA, 0.75)),
    subgroup_values = data.frame(subgroup = c("Young", "", "Old"), input = c("u_H", "", "p"),
                                 value = c("0.5", NA, "p * 2")))
  expect_equal(m$subgroups, data.frame(name = c("Young", "Old"),
                                       description = c("Under 60", ""), weight = c(0.25, 0.75)))
  expect_equal(m$subgroup_values, data.frame(subgroup = c("Young", "Old"),
                                             input = c("u_H", "p"), value = c("0.5", "p * 2")))
  exact <- pex_model(subgroup_values = data.frame(subgroup = "Young", input = "u_H",
                                                  value = 0.1 + 0.2))
  expect_equal(exact$subgroup_values$value, "0.30000000000000004")
  expect_equal(nrow(pex_test_three_state()$subgroups), 0)
  expect_equal(nrow(pex_test_three_state()$subgroup_values), 0)
  expect_output(print(m), "Subgroups: +2 \\(weighted\\)")
  m$subgroups$weight <- NA
  expect_output(print(m), "Subgroups: +2 \\(equal weights\\)")
})

test_that("pex_validate reports subgroup rows that cannot be used as warnings", {
  subgroup_warnings <- function(subgroups, values) {
    x <- unclass(pex_test_three_state())
    x$subgroups <- subgroups
    x$subgroup_values <- values
    chk <- pex_validate(.pex_as_model(x))
    expect_false(any(chk$severity == "error"))
    chk$message[chk$section == "Subgroups" & chk$severity == "warning"]
  }
  sub <- function(name = "S", weight = NA) data.frame(name = name, description = "d",
                                                     weight = weight)
  val <- function(input = "hr_new", value = "0.5", subgroup = "S") {
    data.frame(subgroup = subgroup, input = input, value = value)
  }
  expect_length(subgroup_warnings(sub(), val()), 0)
  expect_length(subgroup_warnings(sub(c("S", "T"), c(0, 2)),
                                  val(c("hr_new", "p_HS"), c("0.5", "p_HS * 2"),
                                      c("S", "T"))), 0)
  bad <- list(list(sub(""), val(), "Subgroups row 1: give the subgroup a name"),
              list(sub("Population"), val(subgroup = "Population"), "'Population' names"),
              list(sub("base case"), val(subgroup = "base case"), "'Base case' names"),
              list(sub(strrep("a", 61)), val(subgroup = strrep("a", 61)), "60 characters"),
              list(sub(c("S", "S")), val(), "Subgroup 'S' is listed more than once"),
              list(sub(c("S", "T"), c(1, NA)), val(c("hr_new", "p_SD"), "0.5", c("S", "T")),
                   "give every subgroup a weight, or none"),
              list(sub(weight = -1), val(), "Subgroup 'S': the weight must be a number of at least 0"),
              list(sub(weight = Inf), val(), "at least 0"),
              list(sub(c("S", "T"), c(0, 0)), val(c("hr_new", "p_SD"), "0.5", c("S", "T")),
                   "at least one weight above 0"),
              list(sub(c("S", "T")), val(), "Subgroup 'T' changes no input"),
              list(sub(), val(subgroup = c("S", "")), "Subgroup values row 2: choose the subgroup"),
              list(sub(), val(subgroup = c("S", "X")), "'X' is not one of the subgroups"),
              list(sub(), val(""), "Subgroup 'S': choose what the subgroup changes"),
              list(sub(), val("discount_costs", "0"), "'discount_costs' is a setting"),
              list(sub(), val("nothing"), "'nothing' is not a parameter or calculation"),
              list(sub(), val(c("hr_new", "hr_new")), "it changes 'hr_new' more than once"),
              list(sub(), val(value = ""), "give the value of 'hr_new'"),
              list(sub(), val(value = "half"), "'half'\\) is not a number"),
              list(sub(), val("p_HS", "rate_to_prob(base_ratee)"), "base_ratee"),
              list(sub(), val("p_HS", "system('ls')"), "system"))
  for (b in bad) {
    expect_match(subgroup_warnings(b[[1]], b[[2]]), b[[3]], all = FALSE, info = b[[3]])
  }
})

test_that("a subgroup's formula for a calculation uses what it names", {
  x <- unclass(pex_test_three_state())
  spare <- x$parameters[x$parameters$name == "c_new", ]
  spare$name <- "frailty"
  x$parameters <- rbind(x$parameters, spare)
  chk <- pex_validate(.pex_as_model(x))
  expect_true(any(grepl("Parameter 'frailty' does not change the results", chk$message,
                        fixed = TRUE)))
  x$subgroups <- data.frame(name = "Frail")
  x$subgroup_values <- data.frame(subgroup = "Frail", input = "p_HD",
                                  value = "p_HD * (1 + frailty / 1000)")
  chk <- pex_validate(.pex_as_model(x))
  expect_false(any(grepl("frailty", chk$message)))
})

test_that("pex_validate reports observed survival it cannot use as warnings", {
  observed_warnings <- function(model, observed) {
    chk <- pex_validate(pex_add_observed(model, observed))
    expect_false(any(chk$severity == "error"))
    chk$message[chk$section == "Observed survival"]
  }
  m <- pex_test_psm()
  ok <- data.frame(strategy = c("A", "A", "B", "B"), curve = c("PF", "", "PD", "Overall survival"),
                   time = c(0, 1, 2, 10), survival = c(1, 0.9, 0.8, 0))
  expect_length(observed_warnings(m, ok), 0)
  bad <- list(c("C", "PF", "1", "0.5", "'C' is not a strategy of the model"),
              c("", "PF", "1", "0.5", "the strategy is missing"),
              c("A", "Dead", "1", "0.5", "'Dead' is not a curve of the model"),
              c("A", "PF", "", "0.5", "the time is missing"),
              c("A", "PF", "-1", "0.5", "the time cannot be negative"),
              c("A", "PF", "1", "", "the survival is missing"),
              c("A", "PF", "1", "-0.1", "the survival must be between 0 and 1; the row"),
              c("A", "PF", "1", "50", "the survival must be between 0 and 1 (0.85 for 85%)"))
  for (b in bad) {
    w <- observed_warnings(m, data.frame(strategy = b[1], curve = b[2], time = b[3],
                                         survival = b[4]))
    expect_match(w, "^Observed survival row 1: .*; the row is left out\\.$", info = b[5])
    expect_match(w, b[5], fixed = TRUE)
  }
  expect_equal(observed_warnings(m, data.frame(strategy = "C", curve = "PF", time = -1,
                                               survival = 0.5)),
               paste("Observed survival row 1: 'C' is not a strategy of the model; the time",
                     "cannot be negative; the row is left out."))
  expect_equal(observed_warnings(m, data.frame(strategy = "A", curve = "", time = c(1:3, 5:6),
                                               survival = c(90, 80, 0.7, 60, 50))),
               paste("Observed survival rows 1-2, 4-5: the survival must be between 0 and 1",
                     "(0.85 for 85%); these rows are left out."))
  expect_match(observed_warnings(pex_test_three_state(), data.frame(
    strategy = "New", curve = "Healthy", time = 1, survival = 0.9)),
    "a Markov model has overall survival only", fixed = TRUE)
})

test_that("pex_model keeps parameter groups and drops blank rows", {
  m <- pex_add_parameter_groups(pex_test_three_state(), data.frame(
    group = c("Utilities", NA, "Utilities"), parameter = c("u_H", "", "u_S")))
  expect_equal(m$parameter_groups, data.frame(group = "Utilities", parameter = c("u_H", "u_S")))
  expect_false(any(pex_validate(m)$section == "Parameter groups"))
  expect_equal(.pex_parameter_groups(m)$groups, list(Utilities = c("u_H", "u_S")))
  expect_output(print(m), "Parameter groups: 1 for the EVPPI", fixed = TRUE)
  expect_equal(pex_model(parameter_groups = m$parameter_groups)$parameter_groups,
               m$parameter_groups)
  none <- pex_test_three_state()
  expect_named(none$parameter_groups, c("group", "parameter"))
  expect_equal(nrow(none$parameter_groups), 0)
  expect_false(any(grepl("Parameter groups", capture.output(print(none)))))
})

test_that("pex_validate reports parameter groups it cannot use as warnings", {
  m <- pex_add_parameter_groups(pex_test_three_state(), data.frame(
    group = c("Utilities", "Utilities", "", "Bad", "Bad", "Fixed", "Fixed", rep("Big", 5),
              "u_S", "u_S", "One", "Utilities"),
    parameter = c("u_H", "u_S", "u_H", "u_H", "nope", "c_new", "u_S", "base_rate",
                  "hr_new", "p_SD", "u_H", "u_S", "u_H", "hr_new", "u_H", "")))
  chk <- pex_validate(m)
  expect_false(any(chk$severity == "error"))
  fewer <- paste("has fewer than two parameters with a PSA distribution: a single",
                 "parameter's EVPPI is shown on its own, so the group is left out.")
  expect_equal(chk$message[chk$section == "Parameter groups"], c(
    "Parameter groups row 3: the group has no name; the row is left out.",
    "Parameter groups row 5: 'nope' is not a parameter of the model; the row is left out.",
    "Parameter groups row 16: the parameter is missing; the row is left out.",
    paste("Parameter group 'Bad'", fewer),
    paste("Parameter group 'Fixed': 'c_new' has no PSA distribution (it is fixed), so it",
          "is left out of the group."),
    paste("Parameter group 'Fixed'", fewer),
    paste("Parameter group 'u_S' has the name of a parameter: rename it so the results",
          "are not confused; the group is left out."),
    paste("Parameter group 'One'", fewer)))
  expect_equal(.pex_parameter_groups(m)$groups,
               list(Utilities = c("u_H", "u_S"),
                    Big = c("base_rate", "hr_new", "p_SD", "u_H", "u_S")))
})

test_that("pex_validate leaves out a parameter group of more than 100 parameters", {
  m <- pex_test_three_state()
  extra <- m$parameters[rep(match("u_H", m$parameters$name), 101L), ]
  extra$name <- paste0("x", seq_len(101L))
  m$parameters <- rbind(m$parameters, extra)
  m <- pex_add_parameter_groups(m, data.frame(group = "Huge", parameter = extra$name))
  expect_true(paste("Parameter group 'Huge' has 101 parameters with a PSA distribution: the",
                    "EVPPI of a group is estimated for up to 100, so the group is left out.") %in%
                pex_validate(m)$message)
  expect_length(.pex_parameter_groups(m)$groups, 0L)
})

test_that("pex_checklist lists what a model has and what it still needs", {
  m <- pex_test_three_state()
  cl <- pex_checklist(m)
  expect_s3_class(cl, "pex_checklist")
  expect_named(cl, c("item", "status", "message", "step"))
  expect_equal(cl$item, c("Name the model", "Compare two or more strategies",
                          "Give the source of each parameter",
                          "Give uncertain parameters a distribution",
                          "Give each alive state a utility", "Add costs", "Fix the errors",
                          "Review the warnings"))
  expect_equal(cl$status, c("done", "done", "to do", "check", "done", "done", "done", "check"))
  expect_equal(cl$step[c(1, 3, 5, 8)], c("Build > 1. Start", "Build > 5. Parameters",
                                         "Build > 7. Costs and utilities", "Build > 8. Check"))
  expect_equal(cl$message[c(1, 2, 6)], c("The model is called 'Three-state'.",
                                         "The model compares 2 strategies.",
                                         "2 states have costs."))
  expect_match(cl$message[3], paste("6 parameters have no source: 'base_rate', 'hr_new',",
                                    "'p_SD', 'c_new', 'u_H' and 1 more."), fixed = TRUE)
  expect_match(cl$message[4], "1 parameter is fixed in the PSA: 'c_new'.", fixed = TRUE)
  expect_match(cl$message[8], "2 warnings", fixed = TRUE)
  expect_output(print(cl), "Checklist: 1 to do, 2 to check, 5 done")

  m$name <- "Untitled model"
  m$parameters$source <- paste("Source of", m$parameters$name)
  m$parameters$dist[m$parameters$name == "c_new"] <- "gamma"
  m$parameters$se[m$parameters$name == "c_new"] <- 50
  sv <- m$state_values
  m$state_values <- sv[!(sv$strategy == "New" & sv$state == "Sick" & sv$value == "utility"), ]
  cl <- pex_checklist(m)
  expect_equal(cl$status[1:5], c("to do", "done", "done", "done", "to do"))
  expect_equal(cl$message[5],
               "Alive states without a utility, which counts as 0: 'Sick' (in 'New').")
  m$state_values <- sv[sv$value != "utility", ]
  expect_match(pex_checklist(m)$message[5], ": 'Healthy' and 'Sick'.", fixed = TRUE)
})

test_that("parameters keep a source, and a source changes no result", {
  m <- pex_test_three_state()
  expect_identical(m$parameters$source, rep("", nrow(m$parameters)))
  x <- m
  x$parameters$source[1] <- "Smith et al. (2020), Table 2"
  expect_identical(x$parameters$source[1], "Smith et al. (2020), Table 2")
  expect_true(.pex_same_results(m, x))
  y <- x
  y$parameters$value[1] <- 2 * y$parameters$value[1]
  expect_false(.pex_same_results(x, y))
  expect_identical(pex_example("hiv")$parameters$source[1],
                   unname(.pex_example_sources["hiv"]))
  expect_true(all(!nzchar(pex_example("vaccination")$parameters$source)))
})

test_that("pex_checklist flags one strategy, no costs and errors, and leaves out the rest", {
  one <- pex_test_two_state()
  one$state_values <- one$state_values[one$state_values$value != "cost", ]
  cl <- pex_checklist(one)
  expect_equal(cl$item, c("Name the model", "Compare two or more strategies",
                          "Give each alive state a utility", "Add costs", "Fix the errors",
                          "Review the warnings"))
  expect_equal(cl$status[c(2, 4)], c("to do", "to do"))
  expect_match(cl$message[2], "one strategy", fixed = TRUE)
  broken <- pex_test_two_state(p = "p_missing")
  expect_equal(pex_checklist(broken)$status[5], "to do")
  expect_equal(pex_checklist(broken)$message[5], "1 error stops the model from running.")
  expect_equal(pex_checklist(one, checks = pex_validate(broken))$status[5], "to do")
  expect_error(pex_checklist(one, checks = "none"),
               "'checks' must be the result of pex_validate()", fixed = TRUE)
})

test_that("pex_checklist asks for observed survival in models with survival curves", {
  psm <- pex_test_psm()
  cl <- pex_checklist(psm)
  expect_equal(cl$item[9], "Compare the survival with observed data")
  expect_equal(cl$step[9], "Results > Survival")
  expect_equal(cl$status[9], "check")
  psm$observed <- data.frame(strategy = "Z", curve = "Overall survival", time = 1,
                             survival = 0.8)
  expect_equal(pex_checklist(psm)$status[9], "check")
  psm$observed$strategy <- "A"
  expect_equal(pex_checklist(psm)$status[9], "done")
  markov <- pex_test_two_state(p = "tp_exponential(time, cycle_length, 0.1)")
  expect_equal(pex_checklist(markov)$item[7], "Compare the survival with observed data")
  expect_false("Compare the survival with observed data" %in%
                 pex_checklist(pex_example("hiv"))$item)
})

test_that("print methods run", {
  expect_output(print(pex_test_three_state()), "Three-state")
  expect_output(print(pex_validate(pex_test_three_state())), "No problems|error|warning")
})

test_that("checks printed with some of their columns show their rows", {
  ch <- pex_validate(pex_test_des())
  expect_output(print(ch[, c("section", "message")]), "the first event of 1 of 1 patients",
                fixed = TRUE)
  expect_false(any(grepl("0 errors", capture.output(print(ch[, c("section", "message")])))))
})

test_that("pex_thresholds lists thresholds by country with sources (D273)", {
  th <- pex_thresholds()
  expect_true(all(nzchar(th$source)))
  expect_equal(pex_thresholds("Netherlands")$threshold, c(20000, 50000, 80000))
  expect_equal(pex_thresholds("Poland")$threshold, 270624)
  expect_error(pex_thresholds("Atlantis"), "must be among")
})

test_that("functions written once expand in formulas, checked as written out (item 99)", {
  m <- pex_example("hiv")
  base <- pex_run(m)$summary
  k <- grep("rr_comb", m$calculations$expression, fixed = TRUE)[1L]
  f <- m
  f$functions <- data.frame(name = c("times_rr", "twice"), arguments = c("p, rr", "x"),
                            expression = c("p * rr", "x * 2"), description = "")
  f$calculations$expression[k] <- sub("rr_comb", "times_rr(1, rr_comb)",
                                      m$calculations$expression[k], fixed = TRUE)
  f <- .pex_as_model(unclass(f))
  expect_match(f$calculations$expression[k], "times_rr(1, rr_comb)", fixed = TRUE)
  expect_false(any(pex_validate(f)$severity == "error"))
  expect_equal(pex_run(f)$summary, base)
  expect_identical(pex_from_json(pex_to_json(f))$functions, f$functions)
  expect_match(pex_to_r_script(f), "times_rr")
  e <- .pex_expand_functions(quote(twice(times_rr(a, b))), .pex_function_defs(f), "f")
  expect_identical(deparse(e), "((a) * (b)) * 2")
  loop <- f
  loop$functions$expression[2] <- "twice(x)"
  expect_match(paste(pex_validate(loop)$message, collapse = " "), "calls itself")
  bad <- f
  bad$calculations$expression[k] <- sub("times_rr(1, rr_comb)", "times_rr(rr_comb)",
                                        f$calculations$expression[k], fixed = TRUE)
  expect_match(paste(pex_validate(bad)$message, collapse = " "), "takes 2 arguments")
  clash <- f
  clash$functions$name[2] <- "rr_comb"
  expect_match(paste(pex_validate(clash)$message, collapse = " "), "is taken by")
})

test_that("a strategy left out of the analyses is dropped from them (item 126)", {
  m <- pex_example("sick_sicker")
  x <- unclass(m)
  x$strategies$excluded[x$strategies$name == "AB"] <- TRUE
  m2 <- .pex_as_model(x)
  expect_identical(pex_run(m2)$summary$strategy, c("SoC", "A", "B"))
  expect_identical(nrow(m2$strategies), 4L)
  x$strategies$excluded <- x$strategies$name == "SoC"
  expect_error(pex_run(.pex_as_model(x)), "comparator")
})

test_that("the decimal mark of the tables", {
  expect_equal(pex_analysis_settings(decimal_mark = ",")$decimal_mark, ",")
  expect_error(pex_analysis_settings(decimal_mark = ";"), "decimal_mark")
  expect_equal(.pex_decimal_text(c("0,5", "1.5", "2", "1.234,5", ""), ","),
               c("0.5", "1.5", "2", "not a number", ""))
  expect_equal(.pex_decimal_text(c("0,5"), "."), "0,5")
  expect_equal(.pex_decimal_text(c("1.500", "-12.345.678", "0.125", "1.5e3"), ","),
               c("not a number", "not a number", "0.125", "1.5e3"))
})
