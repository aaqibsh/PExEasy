test_that("pex_philips and pex_advishe fill in their items from the model (D319)", {
  m <- pex_example("hiv")
  ph <- pex_philips(m)
  expect_s3_class(ph, "pex_quality_checklist")
  expect_identical(ph$item, c(paste0("S", 1:9), "D1", "D2a", "D2b", "D2c", "D3", "D4a", "D4b",
                              "D4c", "D4d", "C1", "C2"))
  expect_match(ph$note[ph$item == "S5"], "Monotherapy", fixed = TRUE)
  expect_true(all(ph$source %in% c("model", "partly", "results", "authors")))
  ad <- pex_advishe(m)
  expect_equal(nrow(ad), 13L)
  expect_identical(ad$item[c(1, 13)], c("A1", "E1"))
  expect_match(ad$note[ad$item == "C2"], "pex_verify()", fixed = TRUE)
  expect_output(print(ad), "AdViSHE")
})
