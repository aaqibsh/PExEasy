test_that("pex_slides writes a PowerPoint file of the key results (D323)", {
  m <- pex_example("hiv")
  f <- tempfile(fileext = ".pptx")
  on.exit(unlink(f), add = TRUE)
  pex_slides(m, f, psa = pex_run_psa(m, 50, seed = 1))
  parts <- utils::unzip(f, list = TRUE)$Name
  expect_true(all(c("[Content_Types].xml", "ppt/presentation.xml", "ppt/theme/theme1.xml",
                    "ppt/slides/slide6.xml") %in% parts))
  expect_false("ppt/slides/slide7.xml" %in% parts)
  expect_identical(sum(grepl("^ppt/media/image[0-9]+[.]png$", parts)), 3L)
  d <- tempfile()
  on.exit(unlink(d, recursive = TRUE), add = TRUE)
  utils::unzip(f, files = "ppt/slides/slide3.xml", exdir = d)
  xml <- paste(readLines(file.path(d, "ppt/slides/slide3.xml"), warn = FALSE), collapse = "")
  expect_match(xml, "<a:tbl>", fixed = TRUE)
  expect_match(xml, "Combination", fixed = TRUE)
  expect_error(pex_slides(m, NA_character_), "path of a file")
})
