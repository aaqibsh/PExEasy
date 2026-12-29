test_that("live severity weights and a live DCEA give pex_severity()'s and pex_dcea()'s (D384)", {
  cells <- function(sh) {
    get <- function(k) unlist(lapply(sh$parts, `[[`, k), use.names = FALSE)
    data.frame(row = get("row"), col = get("col"), num = get("num"), txt = get("txt"))
  }
  m <- pex_example("cancer_severity")
  sev <- pex_severity(pex_run(m))
  x <- .pex_xlsx_live(m, character(), .pex_xlsx_settings(m))$sheets
  d <- cells(x[["Live severity"]])
  expect_equal(d$num[d$row == 10L & d$col == 2L], sev$weight)
  expect_equal(d$num[d$col == 7L & !is.na(d$num)], sev$comparison$weighted_inmb)
  h <- pex_example("hiv")
  dc <- pex_dcea(h, patients = 1000)
  x <- .pex_xlsx_live(h, character(), .pex_xlsx_settings(h), dcea = dc)$sheets
  d <- cells(x[["Live DCEA"]])
  net <- d$row[d$txt %in% "Net health benefit" & d$col == 1L]
  expect_equal(d$num[d$row == net & d$col == 2L], dc$summary$net_health)
  expect_null(.pex_xlsx_live(h, character(), .pex_xlsx_settings(h))$sheets[["Live severity"]])
})
