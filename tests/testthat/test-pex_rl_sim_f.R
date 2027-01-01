test_that("decide() gives its default in a run and checks its arguments (survey F08)", {
  m <- pex_test_switch_sim()
  expect_identical(pex_validate(m)$section, character(0))
  expect_true(all(pex_run(m)$patients$sw == 1))
  m$reactions$expression[4L] <- "decide(1 + old, 2, default = 2)"
  two <- m
  two$reactions$expression[4L] <- "2"
  expect_identical(pex_run(m)$patients$sw, pex_run(two)$patients$sw)
  m$reactions$expression[4L] <- "decide(0.5 + old, 2)"
  expect_error(pex_run(m), "the state must be one whole number")
  m$reactions$expression[4L] <- "decide(1 + old, 2, default = 3)"
  expect_error(pex_run(m), "the default must be one of the options, 1 to 2")
  expect_error(pex_rl(pex_example("ssd_sim"), episodes = 10, batch = 10), "makes no decision")
})

test_that("pex_rl() learns a simulation's decisions and checks them (survey F08)", {
  m <- pex_test_switch_sim()
  l <- pex_rl(m, episodes = 1600, batch = 400, check = 800)
  expect_s3_class(l, "pex_rl_sim")
  expect_identical(l$policy$option, c(2L, 1L, 2L, 1L))
  expect_identical(l$policy$state, c(1, 2, 1, 2))
  chk <- l$check[l$check$strategy == "A", ]
  expect_gt(chk$nmb[chk$policy == "Learned policy"], max(chk$nmb[chk$policy != "Learned policy"]))
  expect_equal(unname(l$gain), rep(chk$nmb[1L] - max(chk$nmb[-1L]), 2L))
  expect_identical(l$table$name, c("policy_A", "policy_A", "policy_B", "policy_B"))
  expect_length(l$curve, 4L)
  expect_output(print(l), "Learned policy")
  # The policy as a table read by lookup() in place of decide().
  m2 <- m
  m2$tables <- l$table[l$table$name == "policy_A", ]
  m2$reactions$expression[4L] <- "lookup(policy_A, 1 + old)"
  expect_identical(pex_validate(m2)$section, character(0))
  sw <- pex_run(m2)$patients
  expect_identical(sw$sw[sw$old == 1], rep(1, sum(sw$old == 1)))
  expect_true(all(sw$sw[sw$old == 0] %in% c(1, 2)))
})

test_that("reinforcement learning on a simulation takes any seed (D417)", {
  m <- pex_test_switch_sim()
  expect_no_error(pex_rl(m, episodes = 40, batch = 20, seed = 12345))
})
