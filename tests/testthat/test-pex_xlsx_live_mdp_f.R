test_that("a live workbook's best policy holds pex_mdp()'s values (D384)", {
  cells <- function(sh) {
    get <- function(k) unlist(lapply(sh$parts, `[[`, k), use.names = FALSE)
    data.frame(row = get("row"), col = get("col"), num = get("num"), txt = get("txt"))
  }
  m <- pex_example("hiv")
  mdp <- pex_mdp(m)
  x <- .pex_xlsx_live(m, character(), .pex_xlsx_settings(m), mdp = mdp)$sheets
  d <- cells(x[["Live MDP"]])
  r0 <- d$row[d$txt %in% "Option" & d$col == 1L]
  expect_equal(d$num[d$row %in% (r0 + 1:3) & d$col == 2L], mdp$values$cost)
  expect_equal(d$num[d$row %in% (r0 + 1:3) & d$col == 3L], mdp$values$qaly)
  expect_null(.pex_xlsx_live(m, character(), .pex_xlsx_settings(m))$sheets[["Live MDP"]])
  expect_error(pex_write_xlsx(m, tempfile(fileext = ".xlsx"), mdp = "x"), "result of pex_mdp")
})
