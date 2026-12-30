# The numbers held by the live sheet `sh` (row, column, number, text).
live_cells <- function(sh) {
  get <- function(k) unlist(lapply(sh$parts, `[[`, k), use.names = FALSE)
  data.frame(row = get("row"), col = get("col"), num = get("num"), txt = get("txt"))
}

test_that("the live sheets hold the engine's totals for each type of model (D384)", {
  # Transitions as rates, with the exact time in each state and the general
  # population's risk of death.
  rates <- unclass(pex_example("hiv"))
  rates$transitions$expression[rates$transitions$from == rates$transitions$to] <- "C"
  rates$tables <- rbind(rates$tables, data.frame(name = "gp", x = c(0, 60, 80),
                                                 y = c(0.001, 0.02, 0.1), by = NA))
  rates$settings[c("transitions", "correction", "mortality_table", "start_age")] <-
    list("rates", "exact", "gp", "70")
  models <- list(hiv = pex_example("hiv"), cancer_psm = pex_example("cancer_psm"),
                 migraine_tree = pex_example("migraine_tree"),
                 sick_sicker_time = pex_example("sick_sicker_time"), rates = .pex_as_model(rates))
  for (m in models) {
    res <- pex_run(m)
    sheets <- .pex_xlsx_sheets(m, res, NULL, NULL, NULL, NULL)
    x <- .pex_xlsx_live(m, names(sheets), sheets$Settings)
    cells <- live_cells(x$sheets[["Live results"]])
    for (k in seq_len(nrow(res$summary))) {
      r <- min(cells$row[cells$col == 1L & cells$txt %in% res$summary$strategy[k]])
      got <- vapply(2:4, function(cl) cells$num[cells$row == r & cells$col == cl], 0)
      expect_equal(got, unlist(res$summary[k, c("cost", "qaly", "ly")], use.names = FALSE),
                   tolerance = 1e-12)
    }
    expect_true(all(c("Live parameters", "Live results") %in% names(x$sheets)))
  }
})

test_that("a live workbook keeps its inputs for pex_read_xlsx() and refuses what it cannot write", {
  file <- tempfile(fileext = ".xlsx")
  pex_write_xlsx(pex_example("hiv"), file, live = TRUE)
  expect_equal(pex_run(pex_read_xlsx(file))$summary$cost, pex_run(pex_example("hiv"))$summary$cost)
  clinic <- pex_example("clinic_sim")
  clinic$settings$constrained <- FALSE
  expect_error(pex_write_xlsx(clinic, file, live = TRUE),
               paste0("has resources its patients do not share (constrained is off), which the ",
                      "workbook's macro does not run yet"), fixed = TRUE)
  m <- pex_example("hiv")
  m$parameters$confidential[1L] <- TRUE
  expect_error(pex_write_xlsx(m, file, live = TRUE), "confidential values")
  expect_error(pex_write_xlsx(pex_example("hiv"), file, template = TRUE, live = TRUE),
               "a template has no live sheets")
})
