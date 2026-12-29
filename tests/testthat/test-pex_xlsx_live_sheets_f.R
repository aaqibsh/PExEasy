# The numbers held by the live sheet `sh` (row, column, number, text).
live_cells <- function(sh) {
  get <- function(k) unlist(lapply(sh$parts, `[[`, k), use.names = FALSE)
  data.frame(row = get("row"), col = get("col"), num = get("num"), txt = get("txt"))
}

test_that("the live sheets hold the engine's totals for each type of model (D384)", {
  for (ex in c("hiv", "cancer_psm", "migraine_tree")) {
    m <- pex_example(ex)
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
  expect_error(pex_write_xlsx(pex_example("sick_sicker_time"), file, live = TRUE),
               "states that track the time spent in them are not written yet")
  m <- pex_example("hiv")
  m$parameters$confidential[1L] <- TRUE
  expect_error(pex_write_xlsx(m, file, live = TRUE), "confidential values")
  expect_error(pex_write_xlsx(pex_example("hiv"), file, template = TRUE, live = TRUE),
               "a template has no live sheets")
})
