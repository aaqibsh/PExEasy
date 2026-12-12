test_that("the package ships the app and credits WARDEN", {
  expect_true(file.exists(system.file("pexeasy", "app.R", package = "PExEasy")))
  expect_true(file.exists(system.file("COPYRIGHTS", package = "PExEasy")))
  desc <- utils::packageDescription("PExEasy")
  authors <- format(eval(parse(text = desc[["Authors@R"]])),
                    include = c("given", "family", "role"))
  expect_true("Javier Sanchez Alvarez [aut, cph]" %in% authors)
  cit <- utils::readCitationFile(system.file("CITATION", package = "PExEasy"),
                                 meta = desc)
  expect_length(cit, 2)
  expect_match(format(cit[[2]], style = "text"), "WARDEN", fixed = TRUE)
})
