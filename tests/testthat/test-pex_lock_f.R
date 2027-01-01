test_that("the key of a locked file is PBKDF2 with HMAC-SHA-256", {
  k <- function(p, s, c, n) {
    paste(as.character(pex_pbkdf2_sha256_cpp(charToRaw(p), charToRaw(s), c, n)), collapse = "")
  }
  expect_identical(k("passwd", "salt", 1L, 64L), paste0(
    "55ac046e56e3089fec1691c22544b605f94185216dde0465e68b9d57c20dacbc",
    "49ca9cccf179b645991664b39d77ef317c71b845b1e30bd509112041d3a19783"))
  expect_identical(k("password", "salt", 4096L, 32L),
                   "c5e478d59288c841aa530db6845c4c8d962893a001ce4e11a4963873aa98134a")
  expect_error(pex_pbkdf2_sha256_cpp(raw(1), raw(1), 0L, 32L), "iterations")
})

test_that("a model file locked with a password opens only with it", {
  skip_if_not_installed("openssl")
  m <- pex_example("hiv")
  f <- tempfile(fileext = ".json")
  pex_write_json(m, f, password = "a long password")
  text <- paste(readLines(f), collapse = "\n")
  expect_true(.pex_is_locked(text))
  expect_false(grepl("Monotherapy", text))
  expect_identical(pex_to_json(pex_read_json(f, password = "a long password")), pex_to_json(m))
  expect_error(pex_read_json(f), "locked with a password")
  expect_error(pex_read_json(f, password = "another password"), "password is wrong")
  writeLines(sub("\"data\": \"(.)", "\"data\": \"A", text), f)
  expect_error(pex_read_json(f, password = "a long password"), "password is wrong")
  expect_error(pex_write_json(m, f, password = "short"), "at least 8 characters")
  expect_false(.pex_is_locked(pex_to_json(m)))
})

test_that("a locked file cannot ask for more key rounds than PExEasy allows (D417)", {
  text <- .pex_lock(pex_to_json(pex_example("hiv")), "secret pass", "pex_write_json",
                    iterations = 1000L)
  expect_match(.pex_unlock(text, "secret pass", "pex_read_json"), "HIV", fixed = TRUE)
  greedy <- sub("\"iterations\": 1000", "\"iterations\": 100000000", text, fixed = TRUE)
  expect_error(.pex_unlock(greedy, "secret pass", "pex_read_json"), "damaged")
})
