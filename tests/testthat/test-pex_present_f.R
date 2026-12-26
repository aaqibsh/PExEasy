test_that("pex_import_inputs() replaces and adds parameters, calculations and tables", {
  m <- pex_example("hiv")
  other <- m
  other$parameters$value[other$parameters$name == "rr_comb"] <- 0.45
  m2 <- pex_import_inputs(m, other, parameters = "rr_comb")
  expect_equal(m2$parameters$value[m2$parameters$name == "rr_comb"], 0.45)
  expect_equal(nrow(m2$parameters), nrow(m$parameters))
  expect_equal(attr(m2, "imported")$parameters, "rr_comb")
  t <- pex_example("thr")
  m3 <- pex_import_inputs(m, t, parameters = t$parameters$name[1:2],
                          tables = unique(t$tables$name)[1])
  expect_true(all(t$parameters$name[1:2] %in% m3$parameters$name))
  expect_true(unique(t$tables$name)[1] %in% m3$tables$name)
  m4 <- pex_import_inputs(m, other, parameters = "rr_comb", replace = FALSE)
  expect_equal(m4$parameters$value[m4$parameters$name == "rr_comb"],
               m$parameters$value[m$parameters$name == "rr_comb"])
  expect_error(pex_import_inputs(m, other, parameters = "nothing"), "not among the parameters")
  clash <- other
  clash$calculations$name[clash$calculations$name == "rr"] <- "rr_x"
  clash$parameters$name[clash$parameters$name == "rr_comb"] <- "rr"
  expect_error(pex_import_inputs(m, clash, parameters = "rr"), "of another kind")
})

test_that("the presenter view's sliders keep a probability between 0 and 1", {
  p <- data.frame(value = 0.9, dsa_low = NA, dsa_high = NA, dist = "beta")
  r <- .pex_present_range(p)
  expect_equal(c(r$min, r$max), c(0.45, 1))
  p0 <- data.frame(value = 0, dsa_low = NA, dsa_high = NA, dist = "fixed")
  expect_equal(unlist(.pex_present_range(p0)[c("min", "max")]), c(min = 0, max = 1))
  pd <- data.frame(value = 2, dsa_low = 1, dsa_high = 3, dist = "gamma")
  expect_equal(unlist(.pex_present_range(pd)[c("min", "max")]), c(min = 1, max = 3))
})

test_that("the presenter view runs the model with the sliders' values and keeps them", {
  shiny::testServer(.pex_server(pex_example("hiv")), {
    session$setInputs(pr_params = "rr_comb")
    session$setInputs(pr_s_1 = 0.7)
    session$elapse(400)
    expect_match(paste(output$pr_table), "Combination")
    session$setInputs(pr_keep = 1)
    expect_equal(model()$parameters$value[model()$parameters$name == "rr_comb"], 0.7)
  })
})

test_that("a designed Present page has its sliders, buttons and questions", {
  m <- pex_example("hiv")
  sc <- unique(m$scenarios$scenario)[1]
  m$present <- data.frame(kind = c("text", "input", "button", "button", "question"),
                          name = c("", "rr_comb", "psa", sc, ""),
                          label = c("Words", "Relative risk", "PSA", "Scenario", "Credible?"),
                          min = c(NA, 0.3, NA, NA, NA), max = c(NA, 0.8, 50, NA, NA),
                          step = NA, choices = c("", "", "", "", "yes; no"))
  m <- .pex_as_model(unclass(m))
  expect_identical(nrow(m$present), 5L)
  v <- pex_validate(m)
  expect_false(any(v$section == "Present page"))
  bad <- m
  bad$present$name[2] <- "nothing"
  v <- pex_validate(bad)
  expect_match(v$message[v$section == "Present page"], "not a parameter")
  shiny::testServer(.pex_server(m), {
    expect_match(output$pr_design_ui$html, "pr_d_2")
    session$setInputs(pr_d_2 = 0.4)
    session$setInputs(pr_d_2 = 0.35)
    session$elapse(400)
    before <- output$pr_table
    session$setInputs(pr_b_4 = 1)
    session$elapse(400)
    expect_false(identical(before, output$pr_table))
    session$setInputs(pr_b_3 = 1)
    expect_match(output$pr_psa_text$html, "50")
    session$setInputs(pr_keep_d = 1)
    expect_equal(model()$parameters$value[model()$parameters$name == "rr_comb"], 0.35)
  })
})
