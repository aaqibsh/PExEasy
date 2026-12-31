# A workbook of two sheets, Inputs and 'Unit costs', and the name drug_cost.
cells_workbook <- function() {
  raw <- function(x) charToRaw(enc2utf8(paste(x, collapse = "")))
  sheet <- function(cells) {
    raw(c("<?xml version=\"1.0\" encoding=\"UTF-8\"?><worksheet ",
          "xmlns=\"http://schemas.openxmlformats.org/spreadsheetml/2006/main\"><sheetData>",
          cells, "</sheetData></worksheet>"))
  }
  path <- tempfile(fileext = ".xlsx")
  writeBin(.pex_zip_raw(list(
    "xl/workbook.xml" = raw(c(
      "<workbook xmlns=\"http://schemas.openxmlformats.org/spreadsheetml/2006/main\" ",
      "xmlns:r=\"http://schemas.openxmlformats.org/officeDocument/2006/relationships\"><sheets>",
      "<sheet name=\"Inputs\" sheetId=\"1\" r:id=\"rId1\"/>",
      "<sheet name=\"Unit costs\" sheetId=\"2\" r:id=\"rId2\"/></sheets><definedNames>",
      "<definedName name=\"drug_cost\">'Unit costs'!$B$2</definedName>",
      "<definedName name=\"block\">Inputs!$B$2:$B$3</definedName></definedNames></workbook>")),
    "xl/_rels/workbook.xml.rels" = raw(c(
      "<Relationships xmlns=\"http://schemas.openxmlformats.org/package/2006/relationships\">",
      "<Relationship Id=\"rId1\" Type=\"x/worksheet\" Target=\"worksheets/sheet1.xml\"/>",
      "<Relationship Id=\"rId2\" Type=\"x/worksheet\" Target=\"worksheets/sheet2.xml\"/>",
      "<Relationship Id=\"rId3\" Type=\"x/sharedStrings\" Target=\"sharedStrings.xml\"/>",
      "</Relationships>")),
    "xl/sharedStrings.xml" = raw("<sst><si><t>Inputs</t></si><si><t>n/a</t></si></sst>"),
    "xl/worksheets/sheet1.xml" = sheet(c(
      "<row r=\"1\"><c r=\"A1\" t=\"s\"><v>0</v></c></row>",
      "<row r=\"2\"><c r=\"B2\"><v>0.8</v></c></row>",
      "<row r=\"3\"><c r=\"B3\"><f>B2*2</f><v>1.6</v></c></row>",
      "<row r=\"4\"><c r=\"B4\"><f>B2*3</f></c></row>",
      "<row r=\"5\"><c r=\"B5\" t=\"s\"><v>1</v></c></row>",
      "<row r=\"6\"><c r=\"B6\" t=\"inlineStr\"><is><t>0.25</t></is></c></row>")),
    "xl/worksheets/sheet2.xml" = sheet("<row r=\"2\"><c r=\"B2\"><v>1500</v></c></row>"))), path)
  path
}

test_that("pex_update_from_xlsx() gives parameters the numbers of a workbook's cells (D19)", {
  path <- cells_workbook()
  m <- pex_example("hiv")
  m$cell_links <- data.frame(
    parameter = c("rr_comb", "rr_comb", "c_zido", "c_lami", "c_med_A"),
    field = c("value", "se", "value", "dsa_high", "value"),
    cell = c("Inputs!B2", "inputs!$b$3", "drug_cost", "'Unit costs'!$B$2", "Inputs!B6"))
  m2 <- pex_update_from_xlsx(m, path)
  p <- m2$parameters
  expect_identical(c(p$value[p$name == "rr_comb"], p$se[p$name == "rr_comb"],
                     p$value[p$name == "c_zido"], p$dsa_high[p$name == "c_lami"],
                     p$value[p$name == "c_med_A"]), c(0.8, 1.6, 1500, 1500, 0.25))
  u <- attr(m2, "updated")
  expect_identical(u$new, c(0.8, 1.6, 1500, 1500, 0.25))
  expect_identical(u$old[1:3], c(m$parameters$value[m$parameters$name == "rr_comb"],
                                 m$parameters$se[m$parameters$name == "rr_comb"],
                                 m$parameters$value[m$parameters$name == "c_zido"]))
  f <- tempfile(fileext = ".json")
  pex_write_json(m, f)
  expect_identical(pex_read_json(f)$cell_links, m$cell_links)
  expect_true(.pex_same_results(m, pex_example("hiv")))
})

test_that("pex_update_from_xlsx() says in plain words which cells it cannot read", {
  path <- cells_workbook()
  m <- pex_example("hiv")
  m$cell_links <- data.frame(parameter = c("n_AA", "n_AB", "n_AC", "n_AD", "n_BB", "n_BC"),
                             cell = c("Inputs!B4", "Inputs!B5", "Inputs!C9", "Prices!B2",
                                      "nothing", "block"))
  err <- tryCatch(pex_update_from_xlsx(m, path), error = conditionMessage)
  expect_match(err, "the cell Inputs!B4 has a formula whose value the file does not keep",
               fixed = TRUE)
  expect_match(err, "the cell Inputs!B5 holds 'n/a', not a number", fixed = TRUE)
  expect_match(err, "the cell Inputs!C9 is empty", fixed = TRUE)
  expect_match(err, "the workbook has no sheet 'Prices'", fixed = TRUE)
  expect_match(err, "the workbook defines no name 'nothing'", fixed = TRUE)
  expect_match(err, "the name 'block' is not one cell", fixed = TRUE)
  m$cell_links <- NULL
  expect_error(pex_update_from_xlsx(m, path), "links no parameter to a cell")
  expect_error(pex_update_from_xlsx(pex_example("hiv"), tempfile()), "path of a workbook")
  txt <- tempfile(fileext = ".xlsx")
  writeLines("not a workbook", txt)
  m$cell_links <- data.frame(parameter = "n_AA", cell = "B2")
  expect_error(pex_update_from_xlsx(m, txt), "is not an Excel workbook")
})

test_that("links that cannot be used are warnings and are left out", {
  path <- cells_workbook()
  m <- pex_example("hiv")
  m$cell_links <- data.frame(parameter = c("nope", "n_AA", "n_AA", "n_AB", "n_AB"),
                             field = c("value", "mean", "value", "value", "value"),
                             cell = c("B2", "B2", "Inputs!B2!", "B2", "Inputs!B3"))
  w <- pex_validate(m)
  w <- w$message[w$section == "Cells of a workbook"]
  expect_match(w[1], "row 1: 'nope' is not a parameter", fixed = TRUE)
  expect_match(w[2], "row 2: the field must be one of value, se, min, max", fixed = TRUE)
  expect_match(w[3], "row 3: 'Inputs!B2!' is not a cell", fixed = TRUE)
  expect_match(w[4], "row 5: the value of 'n_AB' is linked already", fixed = TRUE)
  expect_warning(m2 <- pex_update_from_xlsx(m, path), "left out: row 1")
  expect_identical(m2$parameters$value[m2$parameters$name == "n_AB"], 0.8)
})
