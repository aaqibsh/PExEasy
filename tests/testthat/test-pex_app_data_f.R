test_that("the data panel tests columns and adds a regression (items 214, 228)", {
  shiny::testServer(.pex_server(pex_example("hiv")), {
    session$setInputs(ds_text = paste("age, sex, event", "64, F, 0", "71, M, 1", "55, F, 0",
                                      "80, M, 1", "62, M, 0", "77, F, 1", "58, F, 0", "69, M, 1",
                                      sep = "\n"))
    session$setInputs(ds_x = "age", ds_y = "sex", ds_test = "auto", ds_run_test = 1)
    expect_match(output$ds_test_result$html, "t-test")
    session$setInputs(ds_outcome = "age", ds_covariates = "sex", ds_family = "linear",
                      ds_exposure = "", ds_fit = 1)
    session$setInputs(ds_name = "mean_age", ds_add = 1)
    expect_true("mean_age" %in% model()$calculations$name)
  })
})
