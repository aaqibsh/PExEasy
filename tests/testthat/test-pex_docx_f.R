test_that("the zip writer gives archives that unzip to the same files", {
  parts <- list("a.txt" = charToRaw("PExEasy\n"), "dir/b.bin" = as.raw(c(0:255, 0:255)),
                "empty.txt" = raw(0))
  zip <- tempfile(fileext = ".zip")
  writeBin(.pex_zip_raw(parts), zip)
  dir <- tempfile()
  utils::unzip(zip, exdir = dir)
  for (name in names(parts)) {
    path <- file.path(dir, name)
    expect_identical(readBin(path, "raw", file.size(path)), parts[[name]])
  }
})

test_that("character references become the characters they stand for", {
  expect_identical(.pex_html_decode("&lambda; &#8230; &#x3b1; &amp;lt; &unknown; &#1;"),
                   "\u03bb \u2026 \u03b1 &lt; &unknown; &#1;")
})

test_that("the diagrams are drawn as PNG images of their size", {
  for (m in list(pex_example("hiv"), pex_example("migraine_tree"), pex_example("ipd_sim"))) {
    svg <- pex_diagram_svg(m)
    png <- .pex_svg_png(svg, res = 96)
    expect_identical(png[1:8], as.raw(c(0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a)))
    vb <- as.numeric(strsplit(sub("(?s).*viewBox=\"([^\"]*)\".*", "\\1", svg, perl = TRUE),
                              " ")[[1]])
    expect_equal(.pex_png_size(png), vb[3:4], tolerance = 0.02)
  }
})

test_that("a report, its short summary and a methods file are written as Word documents", {
  m <- pex_example("hiv")
  read_part <- function(path, part) {
    dir <- tempfile()
    utils::unzip(path, files = part, exdir = dir)
    file <- file.path(dir, part)
    rawToChar(readBin(file, "raw", file.size(file)))
  }
  path <- tempfile(fileext = ".docx")
  expect_type(pex_report(m, path), "raw")
  files <- utils::unzip(path, list = TRUE)$Name
  expect_true(all(c("[Content_Types].xml", "_rels/.rels", "word/document.xml",
                    "word/styles.xml", "word/numbering.xml",
                    "word/_rels/document.xml.rels") %in% files))
  expect_true(any(startsWith(files, "word/media/image")))
  doc <- read_part(path, "word/document.xml")
  expect_match(doc, "<w:pStyle w:val=\"Title\"/>", fixed = TRUE)
  expect_true(grepl(.pex_docx_text(m$name), doc, fixed = TRUE))
  expect_match(doc, "<w:tbl>", fixed = TRUE)
  expect_match(doc, "<w:pStyle w:val=\"Heading1\"/>", fixed = TRUE)
  short <- tempfile(fileext = ".docx")
  pex_report(m, short, short = TRUE)
  expect_match(read_part(short, "word/document.xml"), "Short summary written on", fixed = TRUE)
  methods <- tempfile(fileext = ".docx")
  writeBin(pex_methods(m, format = "docx"), methods)
  expect_match(read_part(methods, "word/document.xml"), "<w:pStyle w:val=\"Equation\"/>",
               fixed = TRUE)
  expect_error(pex_report(m, format = "pdf"),
               "pex_report\\(\\): 'format' must be \"html\" or \"docx\"")
})
