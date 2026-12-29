test_that("a live workbook's budget impact equals pex_budget_impact()'s (D384)", {
  live <- function(m) {
    sheets <- .pex_xlsx_sheets(m, pex_run(m), NULL, NULL, NULL, NULL)
    .pex_xlsx_live(m, names(sheets), sheets$Settings)$sheets
  }
  m <- pex_example("hiv")
  m$price_changes <- data.frame(strategy = "Combination", category = "drug", year = 3,
                                multiplier = 0.5)
  sh <- live(m)[["Live budget"]]
  get <- function(k) unlist(lapply(sh$parts, `[[`, k), use.names = FALSE)
  d <- data.frame(row = get("row"), col = get("col"), num = get("num"), formula = get("formula"))
  bia <- pex_budget_impact(pex_run(m))
  at <- function(col) d$num[d$col == col & d$row %in% (6L + seq_len(5L))]
  expect_equal(at(2L), bia$years$cost_current)
  expect_equal(at(3L), bia$years$cost_new)
  expect_equal(at(5L), bia$years$cumulative_impact)
  expect_true(any(grepl("SUMPRODUCT((", d$formula, fixed = TRUE) &
                    grepl("'budget'!", d$formula, fixed = TRUE)))
  expect_true(any(grepl("'price_changes'!", d$formula, fixed = TRUE)))
  expect_null(live(pex_example("sick_sicker"))[["Live budget"]])
})
