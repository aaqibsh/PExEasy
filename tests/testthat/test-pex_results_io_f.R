test_that("kept results read back exactly for the same model", {
  m <- pex_example("hiv")
  psa <- pex_run_psa(m, 20)
  dsa <- pex_run_dsa(m)
  part <- .pex_results_part(m, list(psa = psa, dsa = dsa, scenarios = NULL))
  expect_setequal(setdiff(names(part), c("fingerprint", "version")), c("psa", "dsa"))
  json <- as.character(jsonlite::toJSON(part, auto_unbox = TRUE, null = "null", digits = NA))
  back <- .pex_results_read(jsonlite::parse_json(json, simplifyVector = FALSE), m)
  expect_equal(back$psa, psa)
  expect_equal(back$dsa, dsa)
  expect_identical(back$psa$cost, psa$cost)
})

test_that("kept results are not shown for another model", {
  m <- pex_example("hiv")
  part <- .pex_results_part(m, list(dsa = pex_run_dsa(m)))
  json <- as.character(jsonlite::toJSON(part, auto_unbox = TRUE, null = "null", digits = NA))
  read <- function(model) .pex_results_read(jsonlite::parse_json(json, simplifyVector = FALSE),
                                            model)
  other <- m
  other$parameters$value[1] <- other$parameters$value[1] + 1
  expect_null(read(other))
  notes <- m
  notes$review_notes <- data.frame(section = "Parameters", row = "rr_comb", note = "Check",
                                   status = "open")
  expect_false(is.null(read(notes)))
})

test_that("the encoder keeps data and leaves code out", {
  x <- list(a = c(1.5, NA, Inf, -0.1), b = c(TRUE, NA), d = c("x", NA),
            m = matrix(1:6, 2, dimnames = list(c("r1", "r2"), NULL)), f = function() 1,
            df = data.frame(p = 1:2, q = c("u", "v")))
  attr(x, "level") <- 0.95
  back <- .pex_results_decode(jsonlite::parse_json(as.character(jsonlite::toJSON(
    .pex_results_encode(x), auto_unbox = TRUE, null = "null", digits = NA)),
    simplifyVector = FALSE))
  expect_identical(back$a, x$a)
  expect_identical(back$b, x$b)
  expect_identical(back$d, x$d)
  expect_identical(back$m, x$m)
  expect_null(back$f)
  expect_equal(back$df, x$df)
  expect_equal(attr(back, "level"), 0.95)
  expect_error(.pex_results_decode(list(t = "function")), "cannot be read")
})

test_that("kept results' other attributes cannot give a value its structure or class (D417)", {
  x <- list(t = "num", v = list("0x1p+0"), a = list(class = list(t = "chr", v = list("html")),
                                                    note = list(t = "chr", v = list("kept"))))
  out <- .pex_results_decode(x)
  expect_identical(class(out), "numeric")
  expect_identical(attr(out, "note"), "kept")
})
