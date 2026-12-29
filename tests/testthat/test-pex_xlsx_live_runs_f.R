test_that("a live workbook re-runs PExEasy's DSA and PSA by data tables (D384)", {
  m <- pex_example("hiv")
  dsa <- pex_run_dsa(m)
  psa <- pex_run_psa(m, n_sim = 5, seed = 1)
  sheets <- .pex_xlsx_sheets(m, pex_run(m), dsa, NULL, psa, NULL)
  x <- .pex_xlsx_live(m, names(sheets), sheets$Settings, dsa, psa)
  expect_true(all(c("Live DSA", "Live PSA", "Live PSA samples") %in% names(x$sheets)))
  cells <- function(sh) {
    get <- function(k) unlist(lapply(sh$parts, `[[`, k), use.names = FALSE)
    data.frame(row = get("row"), col = get("col"), num = get("num"), formula = get("formula"))
  }
  # A data table per strategy from run 0 (the base case), holding PExEasy's results.
  tabs <- x$sheets[["Live PSA"]]$tables
  expect_length(tabs, 2L)
  psa_cells <- cells(x$sheets[["Live PSA"]])
  first <- tabs[[1L]]
  got <- psa_cells$num[psa_cells$col == first$col & psa_cells$row >= first$row &
                         psa_cells$row <= first$row + 5L]
  expect_equal(got, c(pex_run(m)$summary$cost[1L], unname(psa$cost[, 1L])))
  # A sampled parameter's value in a run picks its sample, or its DSA value.
  par <- cells(x$sheets[["Live parameters"]])
  f <- par$formula[par$col == 4L & grepl("INDEX", par$formula)]
  expect_true(length(f) > 0L && all(grepl("Live PSA", f) & grepl("Live DSA", f)))
  file <- tempfile(fileext = ".xlsx")
  pex_write_xlsx(m, file, dsa = dsa, psa = psa, live = TRUE)
  dir <- tempfile()
  utils::unzip(file, files = "xl/workbook.xml", exdir = dir)
  expect_match(paste(readLines(file.path(dir, "xl/workbook.xml"), warn = FALSE), collapse = ""),
               'calcMode="autoNoTable"', fixed = TRUE)
})
