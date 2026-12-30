cells_of <- function(sh) do.call(rbind, lapply(sh$parts, as.data.frame))

test_that("access to care's live sheets compute straight lines by formulas (D384, stage 10a)", {
  ex <- pex_access_example()
  a <- pex_access(ex$people, ex$facilities, threshold = 45)
  x <- .pex_access_live(a, "About")
  expect_null(x$vba)
  expect_true(all(c("acc_speed", "acc_detour", "acc_per_km", "acc_threshold") %in% x$names$name))
  d <- cells_of(x$sheets[["Live access"]])
  expect_true(any(startsWith(d$formula, "SQRT(('Live places'!$B$"), na.rm = TRUE))
  expect_true(any(startsWith(d$formula, "IF(COUNT("), na.rm = TRUE))
  overall <- d[d$row == d$row[which(d$txt == "Overall")] & d$col == 2L, ]
  expect_equal(overall$num, a$overall$people)
})

test_that("roads and capacities make the live workbook an .xlsm with PEX_RunAccess (D384, 10a)", {
  ex <- pex_access_example()
  a <- pex_access(ex$people, ex$facilities, network = ex$network, threshold = 45,
                  capacity = TRUE)
  x <- .pex_access_live(a, "About")
  expect_true(all(c("Public Sub PEX_RunAccess()", "Private Const ACC_NETWORK As Boolean = True",
                    "Private Const ACC_CAPACITY As Boolean = True") %in% x$vba))
  file <- tempfile(fileext = ".xlsx")
  out <- suppressMessages(pex_write_xlsx(a, file, live = TRUE))
  expect_match(out, "\\.xlsm$")
  old <- a
  old$speed <- NULL
  expect_error(.pex_access_live(old, "About"), "compute it again")
})
