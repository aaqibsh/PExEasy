test_that("the page offers each language in a list that is not an input", {
  html <- as.character(.pex_language_switch())
  expect_no_match(html, " id=", fixed = TRUE)
  for (code in names(.pex_languages)) {
    expect_match(html, paste0("value=\"", code, "\""), fixed = TRUE)
  }
  ui <- as.character(.pex_ui())
  expect_match(ui, "pex-language", fixed = TRUE)
  expect_lt(regexpr("pex-i18n.js", ui, fixed = TRUE), regexpr("pex-app.js", ui, fixed = TRUE))
})

test_that("the dictionary translates each text into every language, in ASCII", {
  skip_if_not_installed("jsonlite")
  file <- system.file("pexeasy", "www", "pex-i18n.js", package = "PExEasy")
  expect_true(all(readBin(file, "raw", file.size(file)) < as.raw(128)))
  text <- paste(readLines(file, warn = FALSE), collapse = "\n")
  dictionary <- jsonlite::parse_json(sub(";\\s*$", "", sub("^[^{]*", "", text)))
  expect_gt(length(dictionary), 200)
  languages <- setdiff(names(.pex_languages), "en")
  kept <- "\\((\\.[A-Za-z]+|Ctrl\\+[A-Z]|[A-Z0-9 ]+)\\)"
  for (english in names(dictionary)) {
    translations <- unlist(dictionary[[english]])
    expect_setequal(names(translations), languages)
    expect_true(all(nzchar(trimws(translations))), info = english)
    expect_identical(english, trimws(english))
    for (part in regmatches(english, gregexpr(kept, english))[[1]]) {
      expect_true(all(grepl(part, translations, fixed = TRUE)), info = english)
    }
  }
})

test_that("every text of the dictionary is one the app shows", {
  files <- c(list.files(test_path("..", "..", "R"), pattern = "^pex_.*[.]R$",
                        full.names = TRUE),
             list.files(test_path("..", "..", "inst", "pexeasy", "www"),
                        pattern = "^pex-.*[.]js$", full.names = TRUE))
  files <- files[basename(files) != "pex-i18n.js"]
  skip_if(length(files) == 0, "package sources not available")
  skip_if_not_installed("jsonlite")
  sources <- paste(unlist(lapply(files, readLines, warn = FALSE)), collapse = "\n")
  file <- system.file("pexeasy", "www", "pex-i18n.js", package = "PExEasy")
  text <- paste(readLines(file, warn = FALSE), collapse = "\n")
  dictionary <- jsonlite::parse_json(sub(";\\s*$", "", sub("^[^{]*", "", text)))
  for (english in names(dictionary)) {
    expect_true(grepl(paste0("\"", english, "\""), sources, fixed = TRUE), info = english)
  }
})
