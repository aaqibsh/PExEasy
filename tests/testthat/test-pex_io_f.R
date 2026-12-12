# Tests for R/pex_io_f.R

test_that("JSON round trip preserves every example", {
  skip_if_not_installed("jsonlite")
  for (ex in c("hiv", "thr", "sick_sicker")) {
    m <- pex_example(ex)
    expect_equal(pex_from_json(pex_to_json(m)), m, info = ex)
  }
  m <- pex_test_three_state()
  expect_equal(pex_from_json(pex_to_json(m)), m)
})

test_that("JSON files round trip", {
  skip_if_not_installed("jsonlite")
  path <- tempfile(fileext = ".json")
  on.exit(unlink(path))
  m <- pex_example("thr")
  pex_write_json(m, path)
  expect_true(file.exists(path))
  expect_equal(pex_read_json(path), m)
})

test_that("pex_from_json rejects files that are not PEx Easy models", {
  skip_if_not_installed("jsonlite")
  expect_error(pex_from_json('{"a": 1}'), "PEx Easy")
  expect_error(pex_from_json('{"spec_version": 99, "type": "markov"}'),
               "version")
  expect_error(pex_from_json('{"spec_version": 1, "type": "tree"}'), "type")
  expect_error(pex_from_json("not json"), "JSON")
})

test_that("pex_from_json warns about names that are not part of a model", {
  skip_if_not_installed("jsonlite")
  m <- pex_example("hiv")
  json <- sub('"spec_version"', '"notes": "draft", "spec_version"', pex_to_json(m), fixed = TRUE)
  expect_warning(read <- pex_from_json(json), "pex_from_json\\(\\): .*element 'notes'")
  expect_identical(read, m)
  expect_no_warning(pex_from_json(pex_to_json(m)))
})

test_that("R script export rebuilds the same model", {
  for (ex in c("hiv", "thr", "sick_sicker")) {
    m <- pex_example(ex)
    script <- pex_to_r_script(m)
    expect_match(script, "library(WARDEN)", fixed = TRUE)
    lines <- strsplit(script, "\n", fixed = TRUE)[[1]]
    lines <- lines[!grepl("^library\\(", lines)]
    env <- new.env()
    capture.output(eval(parse(text = lines), envir = env))
    expect_equal(env$model, m, info = ex)
  }
})

test_that("scenarios survive JSON and the R script", {
  skip_if_not_installed("jsonlite")
  m <- pex_add_scenarios(pex_test_three_state(), data.frame(
    scenario = "A", input = c("hr_new", "p_HS"),
    value = c("0.30000000000000004", "rate_to_prob(base_rate / 2)")))
  expect_equal(pex_from_json(pex_to_json(m)), m)
  script <- pex_to_r_script(m)
  expect_match(script, "pex_run_scenarios(model)", fixed = TRUE)
  expect_false(grepl("pex_run_scenarios", pex_to_r_script(pex_test_three_state())))
  lines <- strsplit(script, "\n", fixed = TRUE)[[1]]
  lines <- lines[!grepl("^library\\(", lines)]
  env <- new.env()
  capture.output(eval(parse(text = lines), envir = env))
  expect_equal(env$model, m)
})

test_that("correlations survive JSON and the R script, and older files open", {
  skip_if_not_installed("jsonlite")
  m <- pex_add_correlations(pex_test_three_state(), data.frame(
    parameter_1 = "u_H", parameter_2 = "u_S", correlation = 0.1 + 0.2))
  expect_equal(pex_from_json(pex_to_json(m)), m)
  script <- pex_to_r_script(m)
  expect_match(script, "correlations = data.frame(", fixed = TRUE)
  expect_false(grepl("correlations", pex_to_r_script(pex_test_three_state())))
  lines <- strsplit(script, "\n", fixed = TRUE)[[1]]
  lines <- lines[!grepl("^library\\(", lines)]
  env <- new.env()
  capture.output(eval(parse(text = lines), envir = env))
  expect_equal(env$model, m)

  old <- sub(",\"correlations\":\\{[^}]*\\}", "", pex_to_json(pex_test_three_state(), pretty = FALSE))
  expect_false(grepl("correlations", old))
  expect_equal(pex_from_json(old), pex_test_three_state())
})

test_that("the time limit of a state survives JSON and the R script, and older files open", {
  skip_if_not_installed("jsonlite")
  m <- pex_example("sick_sicker_time")
  m$states$max_cycle_in_state[2] <- 20
  expect_equal(pex_from_json(pex_to_json(m)), m)
  lines <- strsplit(pex_to_r_script(m), "\n", fixed = TRUE)[[1]]
  lines <- lines[!grepl("^library\\(", lines)]
  env <- new.env()
  capture.output(eval(parse(text = lines), envir = env))
  expect_equal(env$model, m)

  old <- sub(",\"max_cycle_in_state\":\\[[^]]*\\]", "",
             pex_to_json(pex_test_three_state(), pretty = FALSE))
  expect_false(grepl("max_cycle_in_state", old))
  expect_equal(pex_from_json(old), pex_test_three_state())
})

test_that("a partitioned survival model survives JSON and the R script", {
  skip_if_not_installed("jsonlite")
  m <- pex_example("cancer_psm")
  m$transitions <- data.frame(strategy = "Standard care", from = "Progression-free",
                              to = "Death", expression = "0.01")
  m <- .pex_as_model(m)
  expect_equal(pex_from_json(pex_to_json(m)), m)
  lines <- strsplit(pex_to_r_script(m), "\n", fixed = TRUE)[[1]]
  expect_true(any(grepl('type = "psm"', lines, fixed = TRUE)))
  env <- new.env()
  capture.output(eval(parse(text = lines[!grepl("^library\\(", lines)]), envir = env))
  expect_equal(env$model, m)
})

test_that("parameter groups survive JSON and the R script, and older files open", {
  skip_if_not_installed("jsonlite")
  m <- pex_add_parameter_groups(pex_test_three_state(), data.frame(
    group = c("Utilities", "Utilities"), parameter = c("u_H", "u_S")))
  expect_equal(pex_from_json(pex_to_json(m)), m)
  lines <- strsplit(pex_to_r_script(m), "\n", fixed = TRUE)[[1]]
  expect_true(any(grepl("parameter_groups = data.frame(", lines, fixed = TRUE)))
  env <- new.env()
  capture.output(eval(parse(text = lines[!grepl("^library\\(", lines)]), envir = env))
  expect_equal(env$model, m)
  expect_false(grepl("parameter_groups", pex_to_r_script(pex_test_three_state()),
                     fixed = TRUE))
  old <- sub(",\"parameter_groups\":\\{[^}]*\\}", "",
             pex_to_json(pex_test_three_state(), pretty = FALSE))
  expect_false(grepl("parameter_groups", old, fixed = TRUE))
  expect_equal(pex_from_json(old), pex_test_three_state())
})

test_that("observed survival survives JSON and the R script, and older files open", {
  skip_if_not_installed("jsonlite")
  m <- pex_add_observed(pex_test_psm(), data.frame(
    strategy = c("A", "B"), curve = c("PF", "Overall survival"), time = c(0.1 + 0.2, 2),
    survival = c(1 / 3, 0.8)))
  expect_equal(pex_from_json(pex_to_json(m)), m)
  expect_identical(pex_from_json(pex_to_json(m))$observed, m$observed)
  lines <- strsplit(pex_to_r_script(m), "\n", fixed = TRUE)[[1]]
  expect_true(any(grepl("observed = data.frame(", lines, fixed = TRUE)))
  env <- new.env()
  capture.output(eval(parse(text = lines[!grepl("^library\\(", lines)]), envir = env))
  expect_equal(env$model, m)
  expect_identical(env$model$observed, m$observed)
  expect_false(grepl("observed", pex_to_r_script(pex_test_psm()), fixed = TRUE))

  old <- sub(",\"observed\":\\{[^}]*\\}", "", pex_to_json(pex_test_psm(), pretty = FALSE))
  expect_false(grepl("observed", old, fixed = TRUE))
  expect_equal(pex_from_json(old), pex_test_psm())
})

test_that("a budget table survives JSON and the R script, and older files open", {
  skip_if_not_installed("jsonlite")
  m <- pex_test_budget()
  m <- pex_add_budget(m, transform(m$budget, current = current + 1 / 3))
  expect_identical(pex_from_json(pex_to_json(m))$budget, m$budget)
  lines <- strsplit(pex_to_r_script(m), "\n", fixed = TRUE)[[1]]
  expect_true(any(grepl("budget = data.frame(", lines, fixed = TRUE)))
  expect_true(any(grepl("pex_budget_impact(results)", lines, fixed = TRUE)))
  env <- new.env()
  capture.output(eval(parse(text = lines[!grepl("^library\\(", lines)]), envir = env))
  expect_identical(env$model$budget, m$budget)
  expect_false(grepl("budget", pex_to_r_script(pex_test_psm()), fixed = TRUE))

  old <- sub(",\"budget\":\\{[^}]*\\}", "", pex_to_json(pex_test_psm(), pretty = FALSE))
  expect_false(grepl("budget", old, fixed = TRUE))
  expect_equal(pex_from_json(old), pex_test_psm())
})

test_that("pex_example rejects unknown names", {
  expect_error(pex_example("nope"), "arg")
})
