test_that("a policy learned by simulation is learned again by the macro PEX_RunRL (D384, 10b)", {
  m <- pex_example("hiv")
  rl <- pex_rl(m, episodes = 200, batch = 100, seed = 3)
  expect_identical(rl$seed, 3)
  expect_identical(rl$strategies[rl$choice[rownames(rl$map), ]], as.vector(rl$map))
  sheets <- .pex_xlsx_sheets(m, pex_run(m), NULL, NULL, NULL, NULL)
  x <- .pex_xlsx_live(m, names(sheets), sheets$Settings, mdp = rl)
  expect_identical(tail(names(x$sheets), 2L), c("Live MDP", "Live RL"))
  code <- x$vba$PExEasyPolicy
  expect_true(all(c("Public Sub PEX_RunRL()", "Private Sub PexSetSeed(ByVal seed As Double)",
                    "        Case 1: PexChiCrit = 3.841458820694124") %in% code))
  d <- do.call(rbind, lapply(x$sheets[["Live MDP"]]$parts, as.data.frame))
  expect_true(any(grepl("CHOOSE('Live RL'!", d$formula, fixed = TRUE)))
  old <- rl
  old$seed <- NULL
  expect_error(.pex_xlsx_live(m, names(sheets), sheets$Settings, mdp = old), "older PExEasy")
})
