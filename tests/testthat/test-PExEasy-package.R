test_that("the package ships the app and credits WARDEN", {
  expect_true(file.exists(system.file("pexeasy", "app.R", package = "PExEasy")))
  expect_true(file.exists(system.file("COPYRIGHTS", package = "PExEasy")))
  desc <- utils::packageDescription("PExEasy")
  authors <- format(eval(parse(text = desc[["Authors@R"]])),
                    include = c("given", "family", "role"))
  expect_true("Javier Sanchez Alvarez [ctb, cph]" %in% authors)
  cit <- utils::readCitationFile(system.file("CITATION", package = "PExEasy"),
                                 meta = desc)
  expect_length(cit, 2)
  expect_match(format(cit[[2]], style = "text"), "WARDEN", fixed = TRUE)
})

test_that("the code's text has no byte above 127 without the UTF-8 mark", {
  bad <- character(0)
  walk <- function(x, where) {
    if (is.character(x)) {
      high <- vapply(x, \(s) any(charToRaw(s) > as.raw(0x7f)), logical(1))
      if (any(high & Encoding(x) != "UTF-8")) bad <<- c(bad, where)
    } else if (is.function(x)) {
      walk(formals(x), where)
      walk(body(x), where)
    } else if (is.call(x) || is.pairlist(x) || is.list(x)) {
      for (i in seq_along(x)) {
        if (!identical(x[[i]], quote(expr = ))) walk(x[[i]], where)
      }
    }
  }
  ns <- asNamespace("PExEasy")
  for (name in ls(ns, all.names = TRUE)) walk(get(name, envir = ns), name)
  expect_identical(unique(bad), character(0))
})

test_that("no name is defined twice in the package's R files", {
  dir <- test_path("..", "..", "R")
  skip_if_not(dir.exists(dir))
  defs <- unlist(lapply(list.files(dir, "[.]R$", full.names = TRUE), function(f) {
    lines <- readLines(f, warn = FALSE)
    sub(" <- $", "", regmatches(lines, regexpr("^[.A-Za-z_][A-Za-z0-9._]* <- ", lines)))
  }))
  expect_identical(unique(defs[duplicated(defs)]), character(0))
})
