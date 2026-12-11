# Tests for R/pex_app_f.R

test_that("pexeasy_app builds a shiny app object", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  skip_if_not_installed("jsonlite")
  app <- pexeasy_app(pex_example("hiv"))
  expect_s3_class(app, "shiny.appobj")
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

test_that("run_pexeasy explains a missing shiny installation", {
  skip_if(requireNamespace("shiny", quietly = TRUE))
  expect_error(run_pexeasy(), "shiny")
})
