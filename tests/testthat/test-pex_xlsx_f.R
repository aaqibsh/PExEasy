xlsx_part <- function(file, part) {
  dir <- tempfile()
  on.exit(unlink(dir, recursive = TRUE))
  utils::unzip(file, files = part, exdir = dir)
  paste(readLines(file.path(dir, part), encoding = "UTF-8", warn = FALSE), collapse = "")
}

# A sheet's numbers as the file holds them, decimal text that spreadsheets
# read as the same number (R's as.numeric() does not on every system, such as
# macOS on Apple's processors, D417).
xlsx_numbers <- function(xml) {
  regmatches(xml, gregexpr("(?<=<v>)[^<]+(?=</v>)", xml, perl = TRUE))[[1]]
}

test_that(".pex_xlsx_columns() names columns as spreadsheets do", {
  expect_identical(.pex_xlsx_columns(c(1, 26, 27, 52, 53, 702, 703, 16384)),
                   c("A", "Z", "AA", "AZ", "BA", "ZZ", "AAA", "XFD"))
})

test_that(".pex_xlsx() writes numbers in full, text escaped and missing values blank", {
  file <- tempfile(fileext = ".xlsx")
  on.exit(unlink(file))
  df <- data.frame(a = c(0.1, NA, Inf, NaN), b = c("x<y & \"z\"", NA, "=1+1", "\u00e9"),
                   c = c(TRUE, FALSE, NA, TRUE))
  writeBin(.pex_xlsx(list(Odd = df)), file)
  parts <- utils::unzip(file, list = TRUE)$Name
  expect_true(all(c("[Content_Types].xml", "xl/workbook.xml", "xl/styles.xml",
                    "xl/worksheets/sheet1.xml") %in% parts))
  xml <- xlsx_part(file, "xl/worksheets/sheet1.xml")
  expect_match(xml, "<c r=\"A2\"><v>0.10000000000000001</v></c>", fixed = TRUE)
  expect_match(xml, "x&lt;y &amp; &quot;z&quot;", fixed = TRUE)
  expect_match(xml, "<t xml:space=\"preserve\">=1+1</t>", fixed = TRUE)
  expect_match(xml, "<t xml:space=\"preserve\">Inf</t>", fixed = TRUE)
  expect_match(xml, "<t xml:space=\"preserve\">NaN</t>", fixed = TRUE)
  expect_match(xml, "<c r=\"C3\" t=\"b\"><v>0</v></c>", fixed = TRUE)
  expect_false(grepl("r=\"A3\"", xml, fixed = TRUE))
  expect_false(grepl("r=\"C4\"", xml, fixed = TRUE))
  expect_match(xml, "<c r=\"A1\" t=\"inlineStr\" s=\"1\">", fixed = TRUE)
  expect_match(xlsx_part(file, "xl/workbook.xml"), "<sheet name=\"Odd\"", fixed = TRUE)
})

test_that(".pex_xlsx() refuses sheet names that Excel refuses", {
  df <- data.frame(a = 1)
  expect_error(.pex_xlsx(list(`a/b` = df)), "names of 1 to 31 characters")
  expect_error(.pex_xlsx(stats::setNames(list(df), strrep("a", 32))), "1 to 31")
  expect_error(.pex_xlsx(list(Results = df, results = df)), "unique")
})

test_that(".pex_xlsx_fits() knows the size of a sheet", {
  expect_true(.pex_xlsx_fits(data.frame(x = seq_len(1048575L))))
  expect_false(.pex_xlsx_fits(data.frame(x = seq_len(1048576L))))
  expect_false(.pex_xlsx_fits(as.data.frame(matrix(0, 1, 16385))))
})

test_that("pex_write_xlsx() writes the inputs, results and analyses of a model", {
  file <- tempfile(fileext = ".xlsx")
  on.exit(unlink(file))
  m <- pex_example("hiv")
  psa <- pex_run_psa(m, n_sim = 5)
  expect_identical(pex_write_xlsx(m, file, psa = psa), file)
  wb <- xlsx_part(file, "xl/workbook.xml")
  sheets <- regmatches(wb, gregexpr("(?<=<sheet name=\")[^\"]+", wb, perl = TRUE))[[1]]
  expect_identical(sheets[1:3], c("About", "Settings", "states"))
  expect_true(all(c("parameters", "Results", "Incremental", "Trace", "Cycles",
                    "PSA samples") %in% sheets))
  expect_false("DSA" %in% sheets)
  results <- xlsx_part(file, paste0("xl/worksheets/sheet", match("Results", sheets), ".xml"))
  expect_identical(xlsx_numbers(results)[1], sprintf("%.17g", pex_run(m)$summary$cost[1]))
})

test_that("pex_write_xlsx() checks its arguments", {
  m <- pex_example("hiv")
  expect_error(pex_write_xlsx(m, NA_character_), "'file' must be the path")
  changed <- m
  changed$parameters$value[1] <- changed$parameters$value[1] + 1
  other <- pex_run_dsa(changed)
  expect_error(pex_write_xlsx(m, tempfile(fileext = ".xlsx"), dsa = other),
               "another version of the model")
})

test_that("the workbook of a model without results says why", {
  file <- tempfile(fileext = ".xlsx")
  on.exit(unlink(file))
  writeBin(.pex_xlsx_workbook(pex_example("hiv"), NULL, note = "No results here."), file)
  about <- xlsx_part(file, "xl/worksheets/sheet1.xml")
  expect_match(about, "No results here.", fixed = TRUE)
  wb <- xlsx_part(file, "xl/workbook.xml")
  expect_false(grepl("name=\"Results\"", wb, fixed = TRUE))
})

test_that("the workbook adds the PSA of every scenario and the distributional analysis", {
  m <- pex_example("hiv")
  sheets <- .pex_xlsx_sheets(m, pex_run(m), NULL, NULL, NULL, NULL,
                             list(psa_scenarios = pex_run_psa_scenarios(m, n_sim = 20, seed = 1),
                                  dcea = pex_dcea(m, patients = 1000)))
  expect_true(all(c("PSA by scenario", "DCEA", "DCEA groups") %in% names(sheets)))
  expect_false("PSA by subgroup" %in% names(sheets))
  expect_error(pex_write_xlsx(m, tempfile(fileext = ".xlsx"), dcea = list()),
               "'dcea' must be the result of pex_dcea()", fixed = TRUE)
})

test_that("pex_write_results_json writes every table of results (item 235)", {
  skip_if_not_installed("jsonlite")
  f <- tempfile(fileext = ".json")
  m <- pex_example("hiv")
  pex_write_results_json(m, f)
  x <- jsonlite::fromJSON(f)
  expect_equal(x$format, "PExEasy results")
  expect_true(all(c("Results", "Incremental", "Trace") %in% names(x$tables)))
  expect_equal(x$tables$Results$cost, pex_run(m)$summary$cost)
})

test_that("pex_write_xlsx() writes a policy learned and access to care as numbers (D384)", {
  m <- pex_example("hiv")
  rl <- pex_rl(m, episodes = 500, batch = 100)
  sheets <- .pex_xlsx_sheets(m, pex_run(m), dsa = NULL, scenarios = NULL, psa = NULL,
                             note = NULL, extra = list(mdp = rl))
  expect_true(all(c("RL policy", "RL values", "RL learning") %in% names(sheets)))
  expect_error(pex_write_xlsx(m, tempfile(fileext = ".xlsx"), mdp = list()), "pex_rl")
  ex <- pex_access_example()
  a <- do.call(pex_access, ex[intersect(names(ex), names(formals(pex_access)))])
  f <- tempfile(fileext = ".xlsx")
  expect_identical(pex_write_xlsx(a, f), f)
  expect_match(suppressMessages(pex_write_xlsx(a, f, live = TRUE)), "\\.xlsm$")
})
