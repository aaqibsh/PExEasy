# Tests for R/pex_io_f.R

test_that("JSON round trip preserves every example", {
  skip_if_not_installed("jsonlite")
  for (ex in c("hiv", "thr", "sick_sicker")) {
    m <- pex_example(ex)
    expect_equal(pex_from_json(pex_to_json(m)), m, info = ex)
  }
  m <- pex_test_three_state()
  expect_equal(pex_from_json(pex_to_json(m)), m)
})

test_that("files are labelled PExEasy models, and those labelled PEx Easy still open (D160)", {
  skip_if_not_installed("jsonlite")
  m <- pex_example("hiv")
  json <- pex_to_json(m)
  expect_identical(jsonlite::parse_json(json)$format, "PExEasy model")
  expect_identical(pex_from_json(sub("PExEasy model", "PEx Easy model", json, fixed = TRUE)), m)
})

test_that("JSON files round trip", {
  skip_if_not_installed("jsonlite")
  path <- tempfile(fileext = ".json")
  on.exit(unlink(path))
  m <- pex_example("thr")
  pex_write_json(m, path)
  expect_true(file.exists(path))
  expect_equal(pex_read_json(path), m)
})

test_that("a file the app saves keeps its part, which the readers of models leave out", {
  skip_if_not_installed("jsonlite")
  m <- pex_example("hiv")
  data <- data.frame(t = c(1.5, 2), d = c(1L, 0L), arm = c("A", NA))
  app <- list(inputs = list(res_trace_strategy = "Combination", evsi_se = TRUE),
              survival = list(file_name = "km.csv", file = data))
  json <- .pex_session_json(m, app)
  expect_no_warning(back <- pex_from_json(json))
  expect_identical(back, m)
  got <- .pex_session_from_json(json)
  expect_identical(got$inputs$res_trace_strategy, "Combination")
  expect_true(got$inputs$evsi_se)
  expect_equal(.pex_session_df(got$survival$file), data)
  expect_identical(.pex_session_json(m), pex_to_json(m))
  expect_null(.pex_session_from_json(pex_to_json(m)))
  expect_null(.pex_session_df(list(t = 1:2, d = 1)))
})

test_that("a cost category's unit is saved, and files without units read as per cycle", {
  skip_if_not_installed("jsonlite")
  m <- pex_test_budget()
  m$cost_categories$unit <- c("year", "cycle")
  expect_identical(pex_from_json(pex_to_json(m))$cost_categories$unit, c("year", "cycle"))
  x <- jsonlite::parse_json(pex_to_json(pex_test_budget()))
  x$cost_categories$unit <- NULL
  old <- pex_from_json(as.character(jsonlite::toJSON(x, auto_unbox = TRUE, null = "null",
                                                        digits = NA)))
  expect_equal(old$cost_categories$unit, c("cycle", "cycle"))
})

test_that("price changes and scenarios of the budget table are saved", {
  skip_if_not_installed("jsonlite")
  m <- pex_test_budget()
  m$price_changes <- data.frame(strategy = "B", category = "drug", year = 2, multiplier = 0.5)
  m$budget_scenarios <- data.frame(scenario = "Faster", year = 1, strategy = "B", current = 0,
                                   new = 500)
  back <- pex_from_json(pex_to_json(m))
  expect_equal(back$price_changes, m$price_changes)
  expect_equal(back$budget_scenarios, m$budget_scenarios)
  expect_match(pex_to_r_script(m), "price_changes = data.frame(", fixed = TRUE)
})

test_that("pex_from_json rejects files that are not PExEasy models", {
  skip_if_not_installed("jsonlite")
  expect_error(pex_from_json('{"a": 1}'), "PExEasy")
  expect_error(pex_from_json('{"spec_version": 99, "type": "markov"}'),
               "version")
  expect_error(pex_from_json('{"spec_version": 1, "type": "tree"}'), "type")
  expect_error(pex_from_json("not json"), "JSON")
})

test_that("pex_from_json warns about names that are not part of a model", {
  skip_if_not_installed("jsonlite")
  m <- pex_example("hiv")
  json <- sub('"spec_version"', '"notes": "draft", "spec_version"', pex_to_json(m), fixed = TRUE)
  expect_warning(read <- pex_from_json(json), "pex_from_json\\(\\): .*element 'notes'")
  expect_identical(read, m)
  expect_no_warning(pex_from_json(pex_to_json(m)))
})

test_that("pex_read_json says plainly why it cannot read a file", {
  skip_if_not_installed("jsonlite")
  for (path in list(NA, NA_character_, "", c("a.json", "b.json"), 1, NULL)) {
    expect_error(pex_read_json(path),
                 "pex_read_json(): 'path' must be the path of a file, as one piece of text.",
                 fixed = TRUE)
  }
  dir <- tempfile()
  dir.create(dir)
  on.exit(unlink(dir, recursive = TRUE))
  expect_error(pex_read_json(dir), paste0("pex_read_json(): '", dir, "' is a folder, not a file."),
               fixed = TRUE)
  none <- file.path(dir, "none.json")
  err <- tryCatch(pex_read_json(none), warning = \(w) w, error = \(e) e)
  expect_s3_class(err, "error")
  expect_identical(conditionMessage(err),
                   paste0("pex_read_json(): there is no file at '", none, "'."))
  empty <- file.path(dir, "empty.json")
  file.create(empty)
  expect_error(pex_read_json(empty), "pex_read_json(): the file is empty, so it holds no model.",
               fixed = TRUE)
  writeLines(c("", "  ", "\t"), empty)
  expect_error(pex_read_json(empty), "pex_read_json(): the file is empty, so it holds no model.",
               fixed = TRUE)
  m <- pex_example("hiv")
  writeLines(sub('"spec_version"', '"notes": "draft", "spec_version"', pex_to_json(m),
                 fixed = TRUE), empty)
  expect_warning(read <- pex_read_json(empty), "pex_read_json\\(\\): .*element 'notes'")
  expect_identical(read, m)
})

test_that("pex_from_json drops a byte order mark at the start of the text", {
  skip_if_not_installed("jsonlite")
  skip_if_not(l10n_info()[["UTF-8"]])
  m <- pex_example("hiv")
  expect_no_warning(read <- pex_from_json(paste0("\ufeff", pex_to_json(m))))
  expect_identical(read, m)
})

test_that("a byte order mark is dropped before text that is not UTF-8 and before nothing", {
  skip_if_not_installed("jsonlite")
  json <- rawToChar(c(as.raw(c(0xef, 0xbb, 0xbf)), charToRaw('{"spec_version": 1, "name": "'),
                      as.raw(0xff), charToRaw('"}')))
  expect_error(pex_from_json(json), "The text is not valid JSON: lexical error:", fixed = TRUE)
  Encoding(json) <- "UTF-8"
  expect_error(pex_from_json(json), "The text is not valid JSON: lexical error:", fixed = TRUE)
  f <- tempfile(fileext = ".json")
  writeBin(as.raw(c(0xef, 0xbb, 0xbf, 0x0a, 0x20, 0x0a)), f)
  expect_error(pex_read_json(f), "pex_read_json(): the file is empty, so it holds no model.",
               fixed = TRUE)
  unlink(f)
})

test_that("JSON nested more than 50 levels outside its strings is refused before it is read", {
  skip_if_not_installed("jsonlite")
  msg <- "This is not a PExEasy model (its JSON is nested more than 50 levels deep)."
  m <- pex_example("hiv")
  m$description <- paste0("\"[{", strrep("[", 60), "\\")
  json <- pex_to_json(m)
  expect_identical(pex_from_json(json), m)
  nest <- function(n) sub('"spec_version"', paste0('"x": ', strrep("[", n), strrep("]", n),
                                                   ', "spec_version"'), json, fixed = TRUE)
  expect_warning(read <- pex_from_json(nest(49L)), "element 'x'")
  expect_identical(read, m)
  expect_error(pex_from_json(nest(50L)), msg, fixed = TRUE)
  expect_error(pex_from_json(nest(1e5)), msg, fixed = TRUE)
  expect_error(pex_from_link(.pex_link_encode(nest(50L))), msg, fixed = TRUE)
})

test_that("in the C locale JSON text keeps its accents, and text that is not UTF-8 is refused", {
  skip_on_os("windows")
  skip_if_not_installed("jsonlite")
  cafe <- intToUtf8(c(67, 97, 102, 233))
  json <- sub("HIV: combination versus monotherapy", cafe, pex_to_json(pex_example("hiv")),
              fixed = TRUE)
  latin1 <- iconv(json, "UTF-8", "latin1")
  ctype <- Sys.getlocale("LC_CTYPE")
  on.exit(Sys.setlocale("LC_CTYPE", ctype), add = TRUE)
  Sys.setlocale("LC_CTYPE", "C")
  expect_identical(pex_from_json(rawToChar(charToRaw(json)))$name, cafe)
  expect_identical(pex_from_json(latin1)$name, cafe)
  expect_error(pex_from_json(rawToChar(charToRaw(latin1))), "invalid bytes in UTF8 string",
               fixed = TRUE)
})

test_that("a Latin-1 session reads JSON in its encoding, unless a byte order mark says UTF-8", {
  skip_on_os("windows")
  skip_if_not_installed("jsonlite")
  ctype <- Sys.getlocale("LC_CTYPE")
  on.exit(Sys.setlocale("LC_CTYPE", ctype), add = TRUE)
  set <- FALSE
  for (l in c("en_US.ISO-8859-1", "en_US.ISO8859-1")) {
    set <- set || nzchar(suppressWarnings(Sys.setlocale("LC_CTYPE", l)))
  }
  skip_if_not(set && isTRUE(l10n_info()[["Latin-1"]]))
  cafe <- intToUtf8(c(67, 97, 102, 233))
  json <- sub("HIV: combination versus monotherapy", cafe, pex_to_json(pex_example("hiv")),
              fixed = TRUE)
  native <- rawToChar(charToRaw(iconv(json, "UTF-8", "latin1")))
  bom <- as.raw(c(0xef, 0xbb, 0xbf))
  expect_identical(pex_from_json(native)$name, cafe)
  expect_identical(pex_from_json(rawToChar(c(bom, charToRaw(json))))$name, cafe)
  expect_error(pex_from_json(rawToChar(c(bom, charToRaw(native)))),
               "invalid bytes in UTF8 string", fixed = TRUE)
})

test_that(".pex_write_csv writes as write.csv does, and in UTF-8 in the C locale", {
  path <- tempfile(fileext = ".csv")
  ref <- tempfile(fileext = ".csv")
  on.exit(unlink(c(path, ref)), add = TRUE)
  bytes <- function(f) readBin(f, "raw", file.size(f))
  x <- data.frame(a = c(1e5, 1 / 3, NaN, NA, Inf, -1e-300),
                  b = c("x", NA, "q\"uote", "", "a,b", "NA"),
                  c = c(TRUE, NA, FALSE, TRUE, TRUE, FALSE),
                  d = c(1L, NA, 3L, 4L, 5L, .Machine$integer.max),
                  e = factor(c("u", "v", NA, "u", "v", "u")), stringsAsFactors = FALSE)
  for (d in list(x, x[0L, ], as.data.frame(matrix(seq_len(250L), 2L)))) {
    utils::write.csv(d, ref, row.names = FALSE)
    .pex_write_csv(d, path)
    expect_identical(bytes(path), bytes(ref))
  }
  skip_on_os("windows")
  ctype <- Sys.getlocale("LC_CTYPE")
  on.exit(Sys.setlocale("LC_CTYPE", ctype), add = TRUE)
  Sys.setlocale("LC_CTYPE", "C")
  .pex_write_csv(data.frame(name = c(intToUtf8(c(67, 97, 102, 233)), intToUtf8(0x4e2d)),
                            cost = c(1.5, 2)), path)
  expect_identical(bytes(path), c(charToRaw("\"name\",\"cost\"\n\"Caf"), as.raw(c(0xc3, 0xa9)),
                                  charToRaw("\",1.5\n\""), as.raw(c(0xe4, 0xb8, 0xad)),
                                  charToRaw("\",2\n")))
})

test_that(".pex_write_csv writes a data frame of no columns as write.csv does", {
  path <- tempfile(fileext = ".csv")
  ref <- tempfile(fileext = ".csv")
  on.exit(unlink(c(path, ref)), add = TRUE)
  bytes <- function(f) readBin(f, "raw", file.size(f))
  for (d in list(data.frame(), data.frame(row.names = 1:3))) {
    utils::write.csv(d, ref, row.names = FALSE)
    .pex_write_csv(d, path)
    expect_identical(bytes(path), bytes(ref))
  }
})

test_that(".pex_write_csv puts ' before text that a spreadsheet would take for a formula", {
  path <- tempfile(fileext = ".csv")
  ref <- tempfile(fileext = ".csv")
  on.exit(unlink(c(path, ref)), add = TRUE)
  bytes <- function(f) readBin(f, "raw", file.size(f))
  x <- data.frame(`=cmd` = c("=HYPERLINK(\"http://x\")", "@SUM(A1)", "+1", "-1", "\tx", "\rx",
                             "x=1", " =1", NA),
                  `-n` = c(-1, 1:8), f = factor(c("=a", "b", "-c", rep("d", 6))),
                  check.names = FALSE, stringsAsFactors = FALSE)
  .pex_write_csv(x, path)
  y <- data.frame(`'=cmd` = c("'=HYPERLINK(\"http://x\")", "'@SUM(A1)", "'+1", "'-1", "'\tx",
                              "'\rx", "x=1", " =1", NA),
                  `'-n` = c(-1, 1:8), f = c("'=a", "b", "'-c", rep("d", 6)),
                  check.names = FALSE, stringsAsFactors = FALSE)
  utils::write.csv(y, ref, row.names = FALSE)
  expect_identical(bytes(path), bytes(ref))
})

test_that("the format's version of a file must be one number", {
  skip_if_not_installed("jsonlite")
  json <- pex_to_json(pex_example("hiv"))
  version <- function(v) sub('"spec_version": 1', paste0('"spec_version": ', v), json, fixed = TRUE)
  for (v in c('"1"', "true", "[1, 1]", "{}", '"newest"')) {
    expect_error(pex_from_json(version(v)), paste0("The model's 'spec_version' must be one ",
                                                   "number, the version of PExEasy's model ",
                                                   "format (1)."), fixed = TRUE, info = v)
  }
  expect_error(pex_from_json(version(2)), "newer PExEasy format (spec_version 2)", fixed = TRUE)
})

test_that("text written as NA, NaN or Inf comes back as written from files and links", {
  skip_if_not_installed("jsonlite")
  m <- pex_example("hiv")
  m$state_values$expression <- "NA"
  m$parameters$description <- rep(c("NaN", "-Inf"), length.out = nrow(m$parameters))
  m$strategies$description <- "Inf"
  m <- .pex_as_model(m)
  expect_identical(pex_from_json(pex_to_json(m)), m)
  expect_identical(pex_from_link(pex_to_link(m, "https://example.org/app/")), m)
  expect_true(any(grepl("NA is not allowed", pex_validate(pex_from_json(pex_to_json(m)))$message)))
  one <- pex_model(states = c("A", "B"), strategies = "S",
                   state_values = data.frame(state = "A", value = "cost", expression = "NA"))
  expect_identical(pex_from_json(pex_to_json(one))$state_values$expression, "NA")
  json <- paste0('{"spec_version": 1, "type": "markov", "states": {"name": ["A", "B"], ',
                 '"description": [null, "NA"]}}')
  expect_identical(pex_from_json(json)$states$description, c("", "NA"))
})

test_that("budget categories named NA, NaN or Inf come back from files and links", {
  skip_if_not_installed("jsonlite")
  m <- pex_example("hiv")
  for (cats in list("NA", "NaN", "Inf", c("NA", "-Inf"))) {
    m$analysis_settings$budget_categories <- cats
    expect_identical(pex_from_json(pex_to_json(m))$analysis_settings$budget_categories, cats)
    expect_identical(
      pex_from_link(pex_to_link(m, "https://example.org/app/"))$analysis_settings$budget_categories,
      cats)
  }
  json <- pex_to_json(m)
  for (cats in c("[1]", "[null]", "[true]")) {
    expect_error(pex_from_json(sub('"budget_categories": \\[[^]]*\\]',
                                   paste0('"budget_categories": ', cats), json)),
                 "'budget_categories' must be the names of cost categories", fixed = TRUE)
  }
})

test_that("files and links refuse text that is not a number where a blank means not given", {
  skip_if_not_installed("jsonlite")
  m <- pex_example("sick_sicker_time")
  json <- pex_to_json(m)
  se <- sub('"se": [0.01,0.0274,', '"se": [0.01,"1,5",', json, fixed = TRUE)
  msg <- paste("Column 'se' of 'parameters', row 2 ('r_HS1'): '1,5' is not a number. Use a point",
               "for decimals and no thousands separators, for example 1500.5.")
  expect_error(pex_from_json(se), msg, fixed = TRUE)
  expect_error(pex_from_link(.pex_link_encode(se)), msg, fixed = TRUE)
  limit <- function(values) {
    sub('"max_cycle_in_state": [null,null,null,null]',
        paste0('"max_cycle_in_state": [', values, "]"), json, fixed = TRUE)
  }
  expect_error(pex_from_json(limit('null,"three",null,null')),
               "Column 'max_cycle_in_state' of 'states', row 2 ('Sick'): 'three' is not a number.",
               fixed = TRUE)
  expect_identical(pex_from_json(limit('null,"NA"," ",""')), m)
  expect_identical(pex_from_json(limit('null," 3 ",null,null'))$states$max_cycle_in_state,
                   c(NA, 3, NA, NA))
})

test_that("a model file with two columns of one name is refused, and an unnamed one warned of", {
  skip_if_not_installed("jsonlite")
  m <- pex_model(states = c("A", "B"), parameters = data.frame(name = c("a", "b"), value = 1:2))
  json <- pex_to_json(m)
  twice <- sub("\"value\": [1,2],", "\"value\": [1,2], \"value\": [3,4],", json, fixed = TRUE)
  expect_error(pex_from_json(twice), "'parameters' has more than one column named 'value'.",
               fixed = TRUE)
  blank <- sub("\"value\": [1,2],", "\"value\": [1,2], \"\": [3,4],", json, fixed = TRUE)
  expect_warning(read <- pex_from_json(blank), "ignored: column '' of 'parameters'.",
                 fixed = TRUE)
  expect_identical(read, m)
})

test_that("a model survives a link, which holds only URL-safe characters", {
  skip_if_not_installed("jsonlite")
  for (ex in c("hiv", "thr", "sick_sicker", "sick_sicker_time", "cancer_psm")) {
    m <- pex_example(ex)
    link <- pex_to_link(m, "https://example.org/app/")
    expect_match(link, "^https://example\\.org/app/#model=[A-Za-z0-9_-]+$", info = ex)
    expect_identical(pex_from_link(link), m, info = ex)
  }
  expect_identical(pex_to_link(m, "https://example.org/app/#model=older"), link)
  payload <- sub("^.*#model=", "", link)
  expect_identical(pex_from_link(payload), m)
  expect_identical(pex_from_link(paste0("#model=", payload)), m)
  wrapped <- paste0(" ", substr(link, 1, 60), "\n", substring(link, 61), " ")
  expect_identical(pex_from_link(wrapped), m)
})

test_that("pex_from_link explains the links it cannot open", {
  skip_if_not_installed("jsonlite")
  link <- pex_to_link(pex_example("hiv"), "https://example.org/app/")
  expect_error(pex_from_link("https://example.org/app/"), "has no '#model=' part", fixed = TRUE)
  expect_error(pex_from_link("https://example.org/app/#page=2"), "has no '#model=' part",
               fixed = TRUE)
  expect_error(pex_from_link(paste0(link, "*")), "incomplete or was changed", fixed = TRUE)
  expect_error(pex_from_link(substr(link, 1, nchar(link) - 10)), "incomplete or was changed",
               fixed = TRUE)
  expect_error(pex_from_link(.pex_link_encode("not json")), "incomplete or was changed",
               fixed = TRUE)
  expect_error(pex_from_link(.pex_link_encode('{"a": 1}')), "not a PExEasy model", fixed = TRUE)
  expect_error(pex_from_link(strrep("A", 50001)), "longer than a PExEasy link can be",
               fixed = TRUE)
  expect_error(pex_from_link(c(link, link)), "'link' must be one piece of text", fixed = TRUE)
  expect_error(pex_to_link(pex_example("hiv")), "'url'", fixed = TRUE)
})

test_that("pex_from_link ignores spaces written as %20 and pex_to_link needs an address", {
  skip_if_not_installed("jsonlite")
  m <- pex_example("sick_sicker")
  link <- pex_to_link(m, "https://example.org/app/")
  expect_identical(pex_from_link(sub("(.{80})", "\\1%20%0A", link)), m)
  expect_error(pex_to_link(m, ""), "'url'", fixed = TRUE)
})

test_that("a link cut short or changed opens the same model or none", {
  skip_if_not_installed("jsonlite")
  m <- pex_example("cancer_psm")
  link <- pex_to_link(m, "https://example.org/app/")
  opened <- function(x) tryCatch(pex_from_link(x), error = \(e) NULL)
  for (k in 1:40) expect_null(opened(substr(link, 1, nchar(link) - k)))
  for (i in nchar(link) - c(0:12, 100, 1000)) {
    changed <- link
    substr(changed, i, i) <- if (substr(link, i, i) == "A") "B" else "A"
    r <- opened(changed)
    expect_true(is.null(r) || identical(r, m))
  }
  plain <- jsonlite::base64_enc(charToRaw(pex_to_json(m, pretty = FALSE)))
  expect_null(opened(chartr("+/", "-_", gsub("[\n=]", "", plain))))
})

test_that("a link that would unpack to more than 5 MB, or to more than it says, opens nothing", {
  skip_if_not_installed("jsonlite")
  big <- .pex_link_encode(strrep("a", 5e6 + 1))
  expect_lt(nchar(big), .pex_link_max)
  expect_null(.pex_link_decode(big))
  expect_identical(.pex_link_decode(.pex_link_encode(strrep("a", 5e6))), strrep("a", 5e6))
  payload <- .pex_link_encode(strrep("a", 1e6))
  bytes <- jsonlite::base64_dec(paste0(chartr("-_", "+/", payload),
                                       strrep("=", (4L - nchar(payload) %% 4L) %% 4L)))
  bytes[length(bytes) - 3:0] <- as.raw(c(100, 0, 0, 0))
  short <- sub("=+$", "", chartr("+/", "-_", gsub("[\r\n]", "", jsonlite::base64_enc(bytes))))
  expect_null(.pex_link_decode(short))
})

test_that("pex_from_link warns about names that are not part of a model", {
  skip_if_not_installed("jsonlite")
  m <- pex_example("hiv")
  json <- sub('"spec_version"', '"notes": "draft", "spec_version"', pex_to_json(m), fixed = TRUE)
  expect_warning(read <- pex_from_link(.pex_link_encode(json)),
                 "pex_from_link\\(\\): .*element 'notes'")
  expect_identical(read, m)
})

test_that("pex_to_link refuses a model too large for a link", {
  skip_if_not_installed("jsonlite")
  m <- pex_example("hiv")
  set.seed(1)
  m$description <- paste(sample(c(letters, LETTERS, 0:9), 1e5, replace = TRUE), collapse = "")
  expect_error(pex_to_link(m, "https://example.org/app/"),
               "too large for a link", fixed = TRUE)
})

test_that("R script export rebuilds the same model", {
  for (ex in c("hiv", "thr", "sick_sicker")) {
    m <- pex_example(ex)
    script <- pex_to_r_script(m)
    expect_match(script, "library(PExEasy)", fixed = TRUE)
    lines <- strsplit(script, "\n", fixed = TRUE)[[1]]
    lines <- lines[!grepl("^library\\(", lines)]
    env <- new.env()
    capture.output(eval(parse(text = lines), envir = env))
    expect_equal(env$model, m, info = ex)
  }
})

test_that("scenarios survive JSON and the R script", {
  skip_if_not_installed("jsonlite")
  m <- pex_add_scenarios(pex_test_three_state(), data.frame(
    scenario = "A", input = c("hr_new", "p_HS"),
    value = c("0.30000000000000004", "rate_to_prob(base_rate / 2)")))
  expect_equal(pex_from_json(pex_to_json(m)), m)
  script <- pex_to_r_script(m)
  expect_match(script, "pex_run_scenarios(model)", fixed = TRUE)
  expect_false(grepl("pex_run_scenarios", pex_to_r_script(pex_test_three_state())))
  lines <- strsplit(script, "\n", fixed = TRUE)[[1]]
  lines <- lines[!grepl("^library\\(", lines)]
  env <- new.env()
  capture.output(eval(parse(text = lines), envir = env))
  expect_equal(env$model, m)
})

test_that("subgroups survive JSON, links and the R script, and older files open", {
  skip_if_not_installed("jsonlite")
  m <- pex_set_subgroups(pex_test_three_state(),
                         data.frame(hr_new = c(0.1 + 0.2, 0.8), p_HD = c("p_HD * 2", "0.02")),
                         names = c("Frail", "Fit"), weights = c(1, 3),
                         descriptions = c("Twice the background mortality", ""))
  expect_equal(pex_from_json(pex_to_json(m)), m)
  expect_identical(pex_from_link(pex_to_link(m, "https://example.org/app/")), m)
  equal <- pex_set_subgroups(m, data.frame(hr_new = c(0.5, 0.8)))
  expect_equal(pex_from_json(pex_to_json(equal)), equal)
  script <- pex_to_r_script(m)
  expect_match(script, "pex_run_subgroups(model)", fixed = TRUE)
  expect_false(grepl("pex_run_subgroups", pex_to_r_script(pex_test_three_state())))
  lines <- strsplit(script, "\n", fixed = TRUE)[[1]]
  lines <- lines[!grepl("^library\\(", lines)]
  env <- new.env()
  capture.output(eval(parse(text = lines), envir = env))
  expect_equal(env$model, m)
  old <- sub(",\"subgroups\":\\{[^}]*\\},\"subgroup_values\":\\{[^}]*\\}", "",
             pex_to_json(pex_test_three_state(), pretty = FALSE))
  expect_false(grepl("subgroup", old))
  expect_equal(pex_from_json(old), pex_test_three_state())
})

test_that("correlations survive JSON and the R script, and older files open", {
  skip_if_not_installed("jsonlite")
  m <- pex_add_correlations(pex_test_three_state(), data.frame(
    parameter_1 = "u_H", parameter_2 = "u_S", correlation = 0.1 + 0.2))
  expect_equal(pex_from_json(pex_to_json(m)), m)
  script <- pex_to_r_script(m)
  expect_match(script, "correlations = data.frame(", fixed = TRUE)
  expect_false(grepl("correlations", pex_to_r_script(pex_test_three_state())))
  lines <- strsplit(script, "\n", fixed = TRUE)[[1]]
  lines <- lines[!grepl("^library\\(", lines)]
  env <- new.env()
  capture.output(eval(parse(text = lines), envir = env))
  expect_equal(env$model, m)

  old <- sub(",\"correlations\":\\{[^}]*\\}", "", pex_to_json(pex_test_three_state(), pretty = FALSE))
  expect_false(grepl("correlations", old))
  expect_equal(pex_from_json(old), pex_test_three_state())
})

test_that("the time limit of a state survives JSON and the R script, and older files open", {
  skip_if_not_installed("jsonlite")
  m <- pex_example("sick_sicker_time")
  m$states$max_cycle_in_state[2] <- 20
  expect_equal(pex_from_json(pex_to_json(m)), m)
  lines <- strsplit(pex_to_r_script(m), "\n", fixed = TRUE)[[1]]
  lines <- lines[!grepl("^library\\(", lines)]
  env <- new.env()
  capture.output(eval(parse(text = lines), envir = env))
  expect_equal(env$model, m)

  old <- sub(",\"max_cycle_in_state\":\\[[^]]*\\]", "",
             pex_to_json(pex_test_three_state(), pretty = FALSE))
  expect_false(grepl("max_cycle_in_state", old))
  expect_equal(pex_from_json(old), pex_test_three_state())
})

test_that("a partitioned survival model survives JSON and the R script", {
  skip_if_not_installed("jsonlite")
  m <- pex_example("cancer_psm")
  m$transitions <- data.frame(strategy = "Standard care", from = "Progression-free",
                              to = "Death", expression = "0.01")
  m <- .pex_as_model(m)
  expect_equal(pex_from_json(pex_to_json(m)), m)
  lines <- strsplit(pex_to_r_script(m), "\n", fixed = TRUE)[[1]]
  expect_true(any(grepl('type = "psm"', lines, fixed = TRUE)))
  env <- new.env()
  capture.output(eval(parse(text = lines[!grepl("^library\\(", lines)]), envir = env))
  expect_equal(env$model, m)
})

test_that("starting shares survive JSON, links and the R script, and older files open", {
  skip_if_not_installed("jsonlite")
  m <- pex_add_initial_shares(pex_test_three_state(), data.frame(
    strategy = "New", state = c("Healthy", "Sick"), expression = c("C", "p_SD * 2.5")))
  expect_equal(pex_from_json(pex_to_json(m)), m)
  expect_identical(pex_from_link(pex_to_link(m, "https://example.org/app/")), m)
  expect_match(pex_to_json(m, pretty = FALSE), "\"curves\":\\{[^}]*\\},\"initial_shares\":")
  lines <- strsplit(pex_to_r_script(m), "\n", fixed = TRUE)[[1]]
  expect_true(any(grepl("initial_shares = data.frame(", lines, fixed = TRUE)))
  env <- new.env()
  capture.output(eval(parse(text = lines[!grepl("^library\\(", lines)]), envir = env))
  expect_equal(env$model, m)
  expect_false(grepl("initial_shares", pex_to_r_script(pex_test_three_state()), fixed = TRUE))
  old <- sub(",\"initial_shares\":\\{[^}]*\\}", "",
             pex_to_json(pex_test_three_state(), pretty = FALSE))
  expect_false(grepl("initial_shares", old, fixed = TRUE))
  expect_equal(pex_from_json(old), pex_test_three_state())
})

test_that("values at the start survive JSON, links and the R script, and older files open", {
  skip_if_not_installed("jsonlite")
  m <- pex_add_start_values(pex_test_three_state(), data.frame(
    strategy = c("New", "New", "Old"), state = c("Healthy", "Sick", "Healthy"),
    value = c("cost", "qaly", "cost"), expression = c("c_new * 4", "-0.1", "1234.5")))
  expect_equal(pex_from_json(pex_to_json(m)), m)
  expect_identical(pex_from_link(pex_to_link(m, "https://example.org/app/")), m)
  expect_match(pex_to_json(m, pretty = FALSE),
               "\"entry_values\":\\{[^}]*\\},\"start_values\":")
  lines <- strsplit(pex_to_r_script(m), "\n", fixed = TRUE)[[1]]
  expect_true(any(grepl("start_values = data.frame(", lines, fixed = TRUE)))
  env <- new.env()
  capture.output(eval(parse(text = lines[!grepl("^library\\(", lines)]), envir = env))
  expect_equal(env$model, m)
  expect_false(grepl("start_values", pex_to_r_script(pex_test_three_state()), fixed = TRUE))
  old <- sub(",\"start_values\":\\{[^}]*\\}", "",
             pex_to_json(pex_test_three_state(), pretty = FALSE))
  expect_false(grepl("start_values", old, fixed = TRUE))
  expect_equal(pex_from_json(old), pex_test_three_state())
})

test_that("sets of samples survive JSON, links and the R script, and older files open", {
  skip_if_not_installed("jsonlite")
  m <- pex_set_samples(pex_test_three_state(),
                       data.frame(hr_new = c(0.5, 0.61, 0.7), u_S = c(0.55, 0.6, 2 / 3)),
                       "NMA 2024")
  expect_equal(pex_from_json(pex_to_json(m)), m)
  expect_identical(pex_from_link(pex_to_link(m, "https://example.org/app/")), m)
  expect_match(pex_to_json(m, pretty = FALSE), "\"correlations\":\\{.*\"samples\":\\{")
  lines <- strsplit(pex_to_r_script(m), "\n", fixed = TRUE)[[1]]
  expect_true(any(grepl("samples = data.frame(", lines, fixed = TRUE)))
  env <- new.env()
  capture.output(eval(parse(text = lines[!grepl("^library\\(", lines)]), envir = env))
  expect_equal(env$model, m)
  expect_false(grepl("samples = data.frame(", pex_to_r_script(pex_test_three_state()),
                     fixed = TRUE))
  old <- sub(",\"samples\":\\{[^}]*\\}", "", pex_to_json(pex_test_three_state(), pretty = FALSE))
  expect_false(grepl("\"samples\"", old, fixed = TRUE))
  expect_equal(pex_from_json(old), pex_test_three_state())
})

test_that("Dirichlet groups survive JSON, links and the R script", {
  skip_if_not_installed("jsonlite")
  m <- pex_test_dirichlet()
  expect_equal(pex_from_json(pex_to_json(m)), m)
  expect_identical(pex_from_link(pex_to_link(m, "https://example.org/app/")), m)
  lines <- strsplit(pex_to_r_script(m), "\n", fixed = TRUE)[[1]]
  expect_true(any(grepl("dirichlet = data.frame(", lines, fixed = TRUE)))
  env <- new.env()
  capture.output(eval(parse(text = lines[!grepl("^library\\(", lines)]), envir = env))
  expect_equal(env$model, m)
})

test_that("parameter groups survive JSON and the R script, and older files open", {
  skip_if_not_installed("jsonlite")
  m <- pex_add_parameter_groups(pex_test_three_state(), data.frame(
    group = c("Utilities", "Utilities"), parameter = c("u_H", "u_S")))
  expect_equal(pex_from_json(pex_to_json(m)), m)
  lines <- strsplit(pex_to_r_script(m), "\n", fixed = TRUE)[[1]]
  expect_true(any(grepl("parameter_groups = data.frame(", lines, fixed = TRUE)))
  env <- new.env()
  capture.output(eval(parse(text = lines[!grepl("^library\\(", lines)]), envir = env))
  expect_equal(env$model, m)
  expect_false(grepl("parameter_groups", pex_to_r_script(pex_test_three_state()),
                     fixed = TRUE))
  old <- sub(",\"parameter_groups\":\\{[^}]*\\}", "",
             pex_to_json(pex_test_three_state(), pretty = FALSE))
  expect_false(grepl("parameter_groups", old, fixed = TRUE))
  expect_equal(pex_from_json(old), pex_test_three_state())
})

test_that("observed survival survives JSON and the R script, and older files open", {
  skip_if_not_installed("jsonlite")
  m <- pex_add_observed(pex_test_psm(), data.frame(
    strategy = c("A", "B"), curve = c("PF", "Overall survival"), time = c(0.1 + 0.2, 2),
    survival = c(1 / 3, 0.8)))
  expect_equal(pex_from_json(pex_to_json(m)), m)
  expect_identical(pex_from_json(pex_to_json(m))$observed, m$observed)
  lines <- strsplit(pex_to_r_script(m), "\n", fixed = TRUE)[[1]]
  expect_true(any(grepl("observed = data.frame(", lines, fixed = TRUE)))
  env <- new.env()
  capture.output(eval(parse(text = lines[!grepl("^library\\(", lines)]), envir = env))
  expect_equal(env$model, m)
  expect_identical(env$model$observed, m$observed)
  expect_false(grepl("observed", pex_to_r_script(pex_test_psm()), fixed = TRUE))

  old <- sub(",\"observed\":\\{[^}]*\\}", "", pex_to_json(pex_test_psm(), pretty = FALSE))
  expect_false(grepl("observed", old, fixed = TRUE))
  expect_equal(pex_from_json(old), pex_test_psm())
})

test_that("calibration targets and parameters survive JSON, links and the R script", {
  skip_if_not_installed("jsonlite")
  m <- pex_add_calibration(
    pex_test_three_state(),
    targets = data.frame(strategy = c("Old", "New"), state = "Dead", time = c(1 / 3, 5),
                         share = c(0.1, 0.4), weight = c(NA, 2)),
    parameters = data.frame(parameter = c("base_rate", "hr_new"), lower = c(0.1, NA),
                            upper = c(0.4, NA), start = c("0.15; 0.3", "")))
  back <- pex_from_json(pex_to_json(m))
  expect_identical(back$calibration_targets, m$calibration_targets)
  expect_identical(back$calibration_parameters, m$calibration_parameters)
  expect_identical(pex_from_link(pex_to_link(m, "https://example.org/app/")), m)
  lines <- strsplit(pex_to_r_script(m), "\n", fixed = TRUE)[[1]]
  expect_true(any(grepl("calibration_targets = data.frame(", lines, fixed = TRUE)))
  expect_true(all(c("# calibration <- pex_calibrate(model)", "# print(calibration)",
                    "# pex_plot_calibration(calibration)") %in% lines))
  env <- new.env()
  capture.output(eval(parse(text = lines[!grepl("^library\\(", lines)]), envir = env))
  expect_identical(env$model$calibration_targets, m$calibration_targets)
  expect_identical(env$model$calibration_parameters, m$calibration_parameters)
  expect_false(grepl("calibrat", pex_to_r_script(pex_test_three_state()), fixed = TRUE))
  only_targets <- pex_add_calibration(pex_test_three_state(), targets = m$calibration_targets)
  expect_false(grepl("pex_calibrate", pex_to_r_script(only_targets), fixed = TRUE))

  old <- pex_to_json(pex_test_three_state(), pretty = FALSE)
  old <- sub(",\"calibration_targets\":\\{[^}]*\\}", "", old)
  old <- sub(",\"calibration_parameters\":\\{[^}]*\\}", "", old)
  expect_false(grepl("calibration", old, fixed = TRUE))
  expect_equal(pex_from_json(old), pex_test_three_state())
  thr <- pex_example("thr")
  expect_identical(pex_from_json(pex_to_json(thr)), thr)
  expect_equal(thr$calibration_targets$share, c(2.5, 0.8) / 1000)
  expect_equal(thr$calibration_parameters$parameter, c("lngamma", "lnrrNP1"))
})

test_that("a budget table survives JSON and the R script, and older files open", {
  skip_if_not_installed("jsonlite")
  m <- pex_test_budget()
  m <- pex_add_budget(m, transform(m$budget, current = current + 1 / 3))
  expect_identical(pex_from_json(pex_to_json(m))$budget, m$budget)
  lines <- strsplit(pex_to_r_script(m), "\n", fixed = TRUE)[[1]]
  expect_true(any(grepl("budget = data.frame(", lines, fixed = TRUE)))
  expect_true(any(grepl("pex_budget_impact(results)", lines, fixed = TRUE)))
  env <- new.env()
  capture.output(eval(parse(text = lines[!grepl("^library\\(", lines)]), envir = env))
  expect_equal(env$model$budget, m$budget, tolerance = 1e-12)
  expect_false(grepl("budget", pex_to_r_script(pex_test_psm()), fixed = TRUE))

  old <- sub(",\"budget\":\\{[^}]*\\}", "", pex_to_json(pex_test_psm(), pretty = FALSE))
  expect_false(grepl("\"budget\":", old, fixed = TRUE))
  expect_equal(pex_from_json(old), pex_test_psm())
})

test_that("analysis settings survive JSON, links and the R script, and older files open", {
  skip_if_not_installed("jsonlite")
  m <- pex_example("hiv")
  m$analysis_settings <- pex_analysis_settings(
    psa_samples = 5000, psa_seed = NA, wtp_max = 50000, threshold_parameter = "c_lami",
    threshold_strategy = "Combination", threshold_low = 0, threshold_high = 0.1 + 0.2,
    twoway_x = "c_lami", twoway_x_high = 10000, twoway_y = "rr_comb", twoway_grid = 21,
    population_people = 1500, population_years = 5, population_discount = 0.015,
    budget_categories = "drug")
  expect_identical(pex_from_json(pex_to_json(m)), m)
  expect_identical(pex_from_link(pex_to_link(m, "https://example.org/app/")), m)
  for (cats in list(NULL, character(0), c("medical", "drug"))) {
    m$analysis_settings["budget_categories"] <- list(cats)
    expect_identical(pex_from_json(pex_to_json(m))$analysis_settings$budget_categories, cats)
  }
  lines <- strsplit(pex_to_r_script(m), "\n", fixed = TRUE)[[1]]
  expect_true(any(grepl("analysis_settings = pex_analysis_settings(", lines, fixed = TRUE)))
  env <- new.env()
  capture.output(eval(parse(text = lines[!grepl("^library\\(", lines)]), envir = env))
  expect_equal(env$model, m, tolerance = 1e-12)
  hiv <- pex_example("hiv")
  expect_false(grepl("analysis_settings", pex_to_r_script(hiv), fixed = TRUE))
  old <- sub(",\"analysis_settings\":\\{[^}]*\\}", "", pex_to_json(m, pretty = FALSE))
  expect_false(grepl("analysis_settings", old, fixed = TRUE))
  expect_identical(pex_from_json(old), hiv)
})

test_that("files, links and R scripts keep the repeated runs' choices and the PSA's scenario", {
  skip_if_not_installed("jsonlite")
  m <- pex_example("hiv")
  m$analysis_settings <- pex_analysis_settings(replicate_runs = 50, replicate_patients = 1000,
                                               psa_scenario = "Time horizon 10 years")
  json <- pex_to_json(m)
  expect_match(json, "\"replicate_patients\": [1000]", fixed = TRUE)
  expect_identical(pex_from_json(json), m)
  m$analysis_settings$replicate_patients <- c(100, 500)
  m$analysis_settings$replicate_runs <- NA_real_
  expect_identical(pex_from_json(pex_to_json(m)), m)
  expect_identical(pex_from_link(pex_to_link(m, "https://example.org/app/")), m)
  lines <- strsplit(pex_to_r_script(m), "\n", fixed = TRUE)[[1]]
  expect_true(paste("# psa <- pex_run_psa(model, n_sim = 1000, seed = 12345, scenario =",
                    "\"Time horizon 10 years\")") %in% lines)
  env <- new.env()
  capture.output(eval(parse(text = lines[!grepl("^library\\(", lines)]), envir = env))
  expect_equal(env$model, m, tolerance = 1e-12)
  m$analysis_settings$psa_scenario <- "Gone"
  expect_true("# psa <- pex_run_psa(model, n_sim = 1000, seed = 12345)" %in%
                strsplit(pex_to_r_script(m), "\n", fixed = TRUE)[[1]])
})

test_that("the R script runs its commented analyses with the saved choices", {
  m <- pex_example("hiv")
  plain <- strsplit(pex_to_r_script(m), "\n", fixed = TRUE)[[1]]
  expect_true("# psa <- pex_run_psa(model, n_sim = 1000, seed = 12345)" %in% plain)
  expect_true("# pex_plot_ceac(pex_ceac(psa, wtp = seq(0, 100000, length.out = 101)))" %in% plain)
  expect_false(any(grepl("pex_threshold|pex_twoway|pex_population", plain)))
  m$analysis_settings <- pex_analysis_settings(
    psa_samples = 50, psa_seed = 7, wtp_max = 50000, threshold_parameter = "rr_comb",
    threshold_high = 0.9, twoway_x = "c_lami", twoway_x_low = 0, twoway_x_high = 10000,
    twoway_y = "rr_comb", twoway_grid = 11, population_people = 1500, population_years = 5)
  lines <- strsplit(pex_to_r_script(m), "\n", fixed = TRUE)[[1]]
  expect_true(all(c(
    "# psa <- pex_run_psa(model, n_sim = 50, seed = 7)",
    "# pex_plot_ceac(pex_ceac(psa, wtp = seq(0, 50000, length.out = 101)))",
    "# pex_plot_threshold(threshold)", "# pex_plot_twoway(twoway)",
    "# population <- pex_population(1500, 5, model$settings$discount_costs)",
    "# print(pex_evpi(psa, model$settings$wtp, population = population))") %in% lines))
  run <- sub("^# ", "", grep("^# (psa|threshold|twoway|population) <- ", lines, value = TRUE))
  expect_length(run, 4)
  env <- new.env()
  capture.output(eval(parse(text = c(lines[!grepl("^library\\(", lines)], run)), envir = env))
  low <- m$parameters$dsa_low[m$parameters$name == "rr_comb"]
  expect_equal(env$psa, pex_run_psa(m, n_sim = 50, seed = 7))
  expect_equal(env$threshold, pex_threshold(m, "rr_comb", "Combination", range = c(low, 0.9)))
  expect_equal(env$twoway, pex_twoway(m, "c_lami", "rr_comb", x_range = c(0, 10000), n = 11))
  expect_identical(env$population, pex_population(1500, 5, 0.06))

  m$analysis_settings <- pex_analysis_settings(psa_samples = NA, psa_seed = NA, wtp_max = NA,
                                               threshold_parameter = "gone", twoway_x = "c_lami",
                                               twoway_y = "c_lami", population_discount = 0.02)
  lines <- strsplit(pex_to_r_script(m), "\n", fixed = TRUE)[[1]]
  expect_true("# psa <- pex_run_psa(model, seed = NULL)" %in% lines)
  expect_true("# pex_plot_ceac(pex_ceac(psa, wtp = seq(0, 100000, length.out = 101)))" %in% lines)
  expect_false(any(grepl("pex_threshold|pex_twoway|pex_population", lines)))

  b <- pex_test_budget()
  b$analysis_settings$budget_categories <- "drug"
  expect_true("# budget <- pex_budget_impact(results, categories = \"drug\")" %in%
                strsplit(pex_to_r_script(b), "\n", fixed = TRUE)[[1]])
  for (cats in list(c("care", "drug"), character(0), "gone")) {
    b$analysis_settings$budget_categories <- cats
    expect_true("# budget <- pex_budget_impact(results)" %in%
                  strsplit(pex_to_r_script(b), "\n", fixed = TRUE)[[1]])
  }
})

test_that("parameter sources are saved, and the R script writes them only when given", {
  skip_if_not_installed("jsonlite")
  m <- pex_test_three_state()
  expect_false(any(grepl("source = ", strsplit(pex_to_r_script(m), "\n", fixed = TRUE)[[1]],
                         fixed = TRUE)))
  m$parameters$source[1] <- "Trial X (2021)"
  f <- tempfile(fileext = ".json")
  on.exit(unlink(f))
  pex_write_json(m, f)
  expect_identical(pex_read_json(f)$parameters$source, m$parameters$source)
  lines <- strsplit(pex_to_r_script(m), "\n", fixed = TRUE)[[1]]
  expect_true(any(grepl("source = c(\"Trial X (2021)\"", lines, fixed = TRUE)))
  old <- as.data.frame(m$parameters)[setdiff(names(m$parameters), "source")]
  expect_identical(.pex_df(old, "parameters")$source, rep("", nrow(old)))
})

test_that("the R script gives the budget impact of the PSA samples", {
  script_lines <- function(m) strsplit(pex_to_r_script(m), "\n", fixed = TRUE)[[1]]
  b <- pex_test_budget()
  lines <- script_lines(b)
  expect_true("# print(pex_budget_impact(psa))" %in% lines)
  expect_gt(match("# print(pex_budget_impact(psa))", lines),
            grep("^# psa <- pex_run_psa", lines)[1])
  b$analysis_settings$budget_categories <- "drug"
  expect_true("# print(pex_budget_impact(psa, categories = \"drug\"))" %in% script_lines(b))
  expect_false(any(grepl("pex_budget_impact(psa", script_lines(pex_example("thr")), fixed = TRUE)))
})

test_that("the R script runs the PSA of every scenario and subgroup and a DCEA", {
  lines <- strsplit(pex_to_r_script(pex_example("hiv")), "\n", fixed = TRUE)[[1]]
  expect_true(any(startsWith(lines, "# psa_all <- pex_run_psa_scenarios(model, ")))
  expect_true(any(startsWith(lines, "# dcea <- pex_dcea(model, groups = pex_dcea_england()")))
  expect_false(any(grepl("pex_run_psa_subgroups", lines, fixed = TRUE)))
})

test_that("the R script gives the budget impact of each scenario", {
  script_lines <- function(m) strsplit(pex_to_r_script(m), "\n", fixed = TRUE)[[1]]
  b <- pex_add_scenarios(pex_test_budget(), data.frame(scenario = "Riskier", input = "p_A",
                                                       value = "0.3"))
  lines <- script_lines(b)
  expect_true("# print(pex_budget_impact(scenarios))" %in% lines)
  expect_gt(match("# print(pex_budget_impact(scenarios))", lines),
            match("# scenarios <- pex_run_scenarios(model)", lines))
  b$analysis_settings$budget_categories <- "drug"
  expect_true("# print(pex_budget_impact(scenarios, categories = \"drug\"))" %in%
                script_lines(b))
  for (m in list(pex_test_budget(), pex_example("thr"))) {
    expect_false(any(grepl("pex_budget_impact(scenarios", script_lines(m), fixed = TRUE)))
  }
})

test_that("unfinished models survive JSON and links unchanged", {
  skip_if_not_installed("jsonlite")
  bare <- pex_model(name = "Draft", states = c("Well", "Dead"), strategies = "Care")
  m <- pex_example("hiv")
  m$settings$n_cycles <- NA_real_
  m$settings$discount_costs <- NA_real_
  m$settings$wtp <- NA_real_
  m$parameters$value[1] <- NA
  m$parameters$dist[2] <- ""
  m$transitions$expression[1:2] <- c("1 +", "")
  m$state_values$expression[1] <- "unknown_name * 2"
  m <- .pex_read_model(m, "test")
  expect_true(any(pex_validate(m)$severity == "error"))
  for (x in list(bare, m)) {
    expect_identical(pex_from_json(pex_to_json(x)), x)
    expect_identical(pex_from_link(pex_to_link(x, "https://example.org/app/")), x)
  }
  expect_identical(pex_from_json(pex_to_json(m))$settings$n_cycles, NA_real_)
})

test_that("pex_example rejects unknown names", {
  expect_error(pex_example("nope"), "arg")
})

test_that("the examples' old names give the models of their new names", {
  new <- c(warden_ssd = "ssd_sim", warden_markov = "markov_sim", warden_inputs = "ranges_sim",
           warden_ssd_stream = "ssd_streams_sim", warden_ebc = "ebc_sim",
           warden_uncertainty = "ebc_psa_sim", warden_cycles = "cycles_sim",
           warden_no_cycles = "no_cycles_sim", warden_ipd = "ipd_sim",
           warden_colon = "colon_sim", warden_colon_cycles = "colon_cycles_sim",
           warden_ssd_constrained = "beds_sim", warden_scotcvd = "scotcvd_sim")
  for (old in names(new)) {
    expect_identical(pex_example(old), pex_example(new[[old]]), info = old)
  }
})

test_that("the heart valve example gives the QALYs of rdecision's vignette", {
  m <- pex_example("heart_valve")
  expect_false(any(pex_validate(m)$severity == "error"))
  expect_equal(pex_run(m)$summary$qaly, 2.37496837130457)
})

test_that("the knee replacement example gives the costs and QALYs of rdecision's vignette", {
  m <- pex_example("tkr")
  expect_false(any(pex_validate(m)$severity == "error"))
  s <- pex_run(m)$summary
  expect_identical(s$strategy, c("Conventional", "Computer-assisted"))
  expect_equal(s$cost, c(7693.63425206389, 7133.74664576036))
  # rdecision discounts each cycle's QALYs half a month less.
  expect_equal(s$qaly * 1.035^(1 / 24), c(5.30898293579666, 5.32329162123058))
})

test_that("the severity example weighs the cancer model's QALYs by 1.2 (D334)", {
  m <- pex_example("cancer_severity")
  expect_equal(pex_run(m)$summary$qaly, pex_run(pex_example("cancer_psm"))$summary$qaly)
  expect_equal(m$analysis_settings$general_qalys, 11.7552)
  expect_equal(unname(pex_general_qalys("United Kingdom", 65, pex_utility_norms())), 11.7552,
               tolerance = 1e-5)
  expect_output(print(pex_severity(pex_run(m))), "QALY weight +1.2")
  expect_identical(nrow(pex_dcea(m)$summary), 1L)
})

test_that("the two lines example gives hesim's QALYs and life years for its patients (D333)", {
  m <- pex_example("lines_psm")
  expect_false(any(pex_validate(m)$severity == "error"))
  expect_identical(m$subgroups$name, paste("Patient", 1:3))
  m$settings$discount_costs <- m$settings$discount_effects <- 0
  r <- pex_run_subgroups(m)$runs
  r <- r[startsWith(r$subgroup, "Patient"), ]
  r <- r[order(r$strategy, r$subgroup), ]
  # hesim's vignette, without uncertainty and undiscounted: strategies 1 to 3, patients 1 to 3.
  expect_equal(r$qaly, c(2.056502, 1.944686, 1.986113, 2.454005, 2.321409, 2.370669,
                         2.672180, 2.528765, 2.582092), tolerance = 1e-6)
  expect_equal(r$ly, c(2.702665, 2.553718, 2.604575, 3.218534, 3.042393, 3.102599,
                       3.501751, 3.311567, 3.376636), tolerance = 1e-6)
})

test_that("the knee replacement example draws each row of its moves from a Dirichlet group", {
  m <- pex_example("tkr")
  expect_identical(length(unique(m$dirichlet$group)), 8L)
  v <- pex_validate(m)
  expect_false(any(grepl("not change the results", v$message, fixed = TRUE)))
  s <- pex_sample_parameters(m, 50, seed = 1)
  row_b <- m$dirichlet$parameter[m$dirichlet$group == "Moves from B"]
  expect_equal(unname(rowSums(s[, row_b])), rep(1, 50))
})

test_that("the simulation template is a builder's simulation with ranges and no sources", {
  m <- pex_example("chronic_sim")
  expect_identical(m$type, "des")
  expect_false(any(pex_validate(m)$severity == "error"))
  expect_true(any(m$parameters$dist == "pert"))
  expect_false(any(nzchar(m$parameters$source)))
  expect_true("chronic_sim" %in% .pex_templates)
})

test_that("the vaccination template prevents illness, deaths and long-term effects", {
  m <- pex_example("vaccination")
  expect_false(any(pex_validate(m)$severity == "error"))
  r <- pex_run(m)
  expect_identical(r$summary$strategy, c("No vaccination", "Vaccination"))
  expect_true(all(diff(r$summary$qaly) > 0 & diff(r$summary$ly) > 0))
  lt <- vapply(r$trace, \(x) sum(x[, "Long-term effects"]), numeric(1))
  expect_lt(lt[["Vaccination"]], lt[["No vaccination"]])
})

test_that("pex_redact leaves confidential values out of files, links and reports (D277)", {
  m <- pex_example("hiv")
  k <- m$parameters$name == "c_lami"
  m$parameters$confidential[k] <- TRUE
  r <- pex_redact(m)
  expect_true(is.na(r$parameters$value[k]))
  expect_equal(r$parameters$value[!k], m$parameters$value[!k])
  expect_equal(pex_redact(m, c(c_lami = 3000))$parameters$value[k], 3000)
  expect_false(grepl("2086.5", pex_to_json(r), fixed = TRUE))
  expect_identical(.pex_parameter_table(m)$Value[k], "Confidential")
  expect_true(pex_from_json(pex_to_json(m))$parameters$confidential[k])
})

test_that("the script of every result runs the analyses and writes their outputs", {
  m <- pex_example("hiv")
  s <- pex_to_r_script(m, all = TRUE)
  expect_match(s, "\ndsa <- pex_run_dsa(model)", fixed = TRUE)
  expect_match(s, "\npsa <- pex_run_psa(model", fixed = TRUE)
  expect_match(s, "pex_report(model, file.path(out, \"report.html\"), dsa = dsa, psa = psa",
               fixed = TRUE)
  expect_match(s, "pex_write_xlsx(model, file.path(out, \"results.xlsx\")", fixed = TRUE)
  expect_match(s, "grDevices::pdf(file.path(out, \"figures.pdf\")", fixed = TRUE)
  # The price's lines need the user's choice and stay commented.
  expect_match(s, "# price <- pex_price_curve(psa", fixed = TRUE)
  expect_match(pex_to_r_script(m), "# dsa <- pex_run_dsa(model)", fixed = TRUE)
  expect_error(pex_to_r_script(m, all = NA), "'all' must be TRUE or FALSE")
  expect_match(pex_to_r_script(m), "pex_dcea(model, groups = pex_dcea_england(), patients = 1000)",
               fixed = TRUE)
})

test_that("the new settings and sections go into model files", {
  m <- pex_example("hiv")
  m$settings$cycle_after <- c(5, 10)
  m$settings$cycle_length_after <- c(1, 1)
  m$analysis_settings$decimal_mark <- ","
  back <- pex_from_json(pex_to_json(m))
  expect_equal(back$settings$cycle_after, c(5, 10))
  expect_equal(back$settings$cycle_length_after, c(1, 1))
  expect_equal(back$analysis_settings$decimal_mark, ",")
  expect_match(pex_to_r_script(m), "cycle_after = c(5, 10)", fixed = TRUE)
})
