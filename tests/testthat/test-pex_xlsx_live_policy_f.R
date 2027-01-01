test_that("a policy learned by simulation is learned again by the macro PEX_RunRL (D384, 10b)", {
  m <- pex_example("hiv")
  rl <- pex_rl(m, episodes = 200, batch = 100, seed = 3)
  expect_identical(rl$seed, 3)
  expect_identical(rl$strategies[rl$choice[rownames(rl$map), ]], as.vector(rl$map))
  sheets <- .pex_xlsx_sheets(m, pex_run(m), NULL, NULL, NULL, NULL)
  x <- .pex_xlsx_live(m, names(sheets), sheets$Settings, mdp = rl)
  expect_identical(tail(names(x$sheets), 2L), c("Live MDP", "Live RL"))
  code <- x$vba$PExEasyPolicy
  # R's qchisq(0.95, 1), whose last digit differs between systems (D417).
  expect_true(all(c("Public Sub PEX_RunRL()", "Private Sub PexSetSeed(ByVal seed As Double)",
                    paste0("        Case 1: PexChiCrit = ", sprintf("%.17g", qchisq(0.95, 1))))
                  %in% code))
  d <- do.call(rbind, lapply(x$sheets[["Live MDP"]]$parts, as.data.frame))
  expect_true(any(grepl("CHOOSE('Live RL'!", d$formula, fixed = TRUE)))
  old <- rl
  old$seed <- NULL
  expect_error(.pex_xlsx_live(m, names(sheets), sheets$Settings, mdp = old), "older PExEasy")
})

test_that("a policy by what is seen is worked out again by the macro PEX_RunPOMDP (D384, 10c)", {
  m <- pex_example("hiv")
  m$settings$n_cycles <- 5
  s <- m$states$name
  seen <- rbind(c(0.8, 0.2, 0), c(0.2, 0.8, 0), c(0, 0, 1))
  dimnames(seen) <- list(s[1:3], c("high", "low", "aids"))
  x <- pex_pomdp(m, seen, beliefs = 9, simulate = 100, seed = 2)
  expect_identical(x$seed, 2)
  sheets <- .pex_xlsx_sheets(m, pex_run(m), NULL, NULL, NULL, NULL)
  live <- .pex_xlsx_live(m, names(sheets), sheets$Settings, mdp = x)
  expect_identical(tail(names(live$sheets), 2L), c("Live MDP", "Live POMDP"))
  expect_true(all(c("Public Sub PEX_RunPOMDP()", "Private Const PM_K As Long = 4") %in%
                    live$vba$PExEasyPolicy))
  d <- do.call(rbind, lapply(live$sheets[["Live POMDP"]]$parts, as.data.frame))
  expect_true(all(c(0.8, 0.2) %in% d$num))
  old <- x
  old$seed <- NULL
  expect_error(.pex_xlsx_live(m, names(sheets), sheets$Settings, mdp = old), "older PExEasy")
})
