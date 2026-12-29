test_that("a system dynamics model's live sheets hold its solver's values (D384)", {
  cells <- function(sh) {
    get <- function(k) unlist(lapply(sh$parts, `[[`, k), use.names = FALSE)
    data.frame(row = get("row"), col = get("col"), num = get("num"), txt = get("txt"),
               f = get("formula"))
  }
  m <- pex_sd_example("waiting_list")
  x <- .pex_xl_sd_live(m, c("About", "Settings", "parameters", "strategies"))
  expect_named(x$sheets, c("Live SD parameters", "Live Current capacity", "Live More theatres",
                           "Live SD results"))
  d <- cells(x$sheets[["Live SD results"]])
  r <- .pex_sd_solve(m, "More theatres", keep = FALSE)
  expect_equal(d$num[d$row == 6L & d$col %in% c(2L, 4L)], unname(r$outcomes))
  # A stock with no flow out (treated) gains its flow in, and nothing dangles.
  s <- cells(x$sheets[["Live Current capacity"]])
  expect_false(any(grepl("[-+]$", s$f[!is.na(s$f)])))
  f <- tempfile(fileext = ".xlsx")
  pex_write_xlsx(m, f)
  expect_true(file.exists(f))
  expect_error(pex_write_xlsx(m, f, template = TRUE), "takes only 'model', 'file' and 'live'")
})
