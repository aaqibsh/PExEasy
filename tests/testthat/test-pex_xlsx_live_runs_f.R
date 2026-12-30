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

test_that("a live workbook gives the EVPPI by binning and by a linear regression (D384, stage 8)", {
  m <- pex_example("cancer_psm")
  psa <- pex_run_psa(m, n_sim = 40, seed = 3)
  x <- .pex_xlsx_live(m, "About", .pex_xlsx_settings(m), psa = psa)
  expect_true("Live EVPPI" %in% names(x$sheets))
  d <- do.call(rbind, lapply(x$sheets[["Live EVPPI"]]$parts, as.data.frame))
  head <- d$row[d$col == 1L & d$txt %in% "Parameter or group"]
  rows <- d[d$row > head & d$row <= head + 11L, ]
  lin <- pex_evppi(psa, wtp = m$settings$wtp, method = "linear")
  bin <- pex_evppi(psa, wtp = m$settings$wtp, method = "binning")
  at <- function(col) rows$num[rows$col == col][order(rows$row[rows$col == col])]
  labels <- rows$txt[rows$col == 1L][order(rows$row[rows$col == 1L])]
  expect_setequal(labels, lin$parameter)
  expect_identical(at(4L), lin$evppi[match(labels, lin$parameter)])
  expect_identical(at(3L), bin$evppi[match(labels, bin$parameter)])
  expect_true(any(startsWith(d$formula, "RANK(")) && any(grepl("INDEX(LINEST(", d$formula,
                                                                fixed = TRUE)))
  s <- pex_example("ssd_sim")
  s$settings$patients <- 3L
  sx <- .pex_xlsx_live(s, "About", .pex_xlsx_settings(s), psa = pex_run_psa(s, n_sim = 4, seed = 11))
  expect_true(all(c("Live PSA samples", "Live EVPPI") %in% names(sx$sheets)))
})

test_that("a live workbook gives a study's EVSI by the Gaussian approximation (D384, stage 8)", {
  m <- pex_example("cancer_psm")
  psa <- pex_run_psa(m, n_sim = 40, seed = 3)
  ev <- pex_evsi(psa, "hr_os", "trial_survival", n = c(50, 500), followup = 2, rate = 0.3,
                 method = "gaussian")
  x <- .pex_xlsx_live(m, "About", .pex_xlsx_settings(m), psa = psa, evsi = ev)
  expect_true("Live EVSI" %in% names(x$sheets))
  d <- do.call(rbind, lapply(x$sheets[["Live EVSI"]]$parts, as.data.frame))
  head <- d$row[d$col == 1L & d$txt %in% "Study size"]
  sizes <- d[d$row %in% (head + 1:2), ]
  at <- function(col) sizes$num[sizes$col == col][order(sizes$row[sizes$col == col])]
  expect_identical(at(1L), c(50, 500))
  expect_identical(at(5L), ev$evsi)
  ic <- match(.pex_comparator(m), psa$strategies)
  nmb <- m$settings$wtp * psa$qaly - psa$cost
  want <- .pex_xl_evsi_linear("trial_survival", c(50, 500), psa$params[, "hr_os"],
                              nmb[, -ic, drop = FALSE] - nmb[, ic], NULL, 2, 0.3)
  expect_identical(at(4L), vapply(want$sizes, \(s) s$evsi, 0))
  expect_true(all(diff(at(4L)) >= 0) && any(startsWith(d$formula, "LN(")))
  bad <- ev
  attr(bad, "design") <- "trial_normal"
  x2 <- .pex_xlsx_live(m, "About", .pex_xlsx_settings(m), psa = psa, evsi = bad)
  expect_false("Live EVSI" %in% names(x2$sheets))
  expect_match(x2$about[["Live EVSI"]], "informs more than one parameter")
  expect_error(pex_write_xlsx(m, tempfile(fileext = ".xlsx"), evsi = ev, live = TRUE),
               "'evsi' must be a result of pex_evsi() on 'psa'", fixed = TRUE)
})
