test_that("pex_merge() takes each copy's changes and lists the conflicts (M29)", {
  base <- pex_example("hiv")
  mine <- base
  theirs <- base
  mine$parameters$value[mine$parameters$name == "c_zido"] <- 2500
  mine$parameters$se[mine$parameters$name == "rr_comb"] <- 0.2
  mine$scenarios <- mine$scenarios[-1L, ]
  rownames(mine$scenarios) <- NULL
  theirs$parameters$se[theirs$parameters$name == "rr_comb"] <- 0.3
  theirs$parameters$value[theirs$parameters$name == "c_lami"] <- 2000
  theirs$settings$n_cycles <- 25
  extra <- theirs$parameters[1L, ]
  extra$name <- "new_par"
  theirs$parameters <- rbind(theirs$parameters, extra)
  theirs$description <- "Edited by them."
  m <- pex_merge(base, mine, theirs)
  p <- m$parameters
  expect_identical(c(p$value[p$name == "c_zido"], p$value[p$name == "c_lami"],
                     p$se[p$name == "rr_comb"]), c(2500, 2000, 0.2))
  expect_identical(p$name[nrow(p)], "new_par")
  expect_identical(m$settings$n_cycles, 25L)
  expect_identical(m$description, "Edited by them.")
  expect_identical(m$scenarios, mine$scenarios)
  cf <- attr(m, "conflicts")
  expect_identical(nrow(cf), 1L)
  expect_identical(unlist(cf[1L, c("item", "field", "mine", "theirs")], use.names = FALSE),
                   c("rr_comb", "se", "0.2", "0.3"))
  expect_false(any(pex_validate(m)$severity == "error"))
})

test_that("pex_merge() keeps mine where a row was removed in one copy and changed in the other", {
  base <- pex_example("hiv")
  mine <- base
  theirs <- base
  mine$scenarios <- mine$scenarios[-1L, ]
  rownames(mine$scenarios) <- NULL
  theirs$scenarios$value[1L] <- "12"
  m <- pex_merge(base, mine, theirs)
  expect_identical(m$scenarios, mine$scenarios)
  expect_match(attr(m, "conflicts")$theirs, "the row, changed", fixed = TRUE)
  same <- pex_merge(base, base, base)
  expect_identical(nrow(attr(same, "conflicts")), 0L)
  expect_identical(pex_changes(base, same)$section, character(0))
  both <- base
  both$parameters$value[1L] <- 1
  expect_identical(nrow(attr(pex_merge(base, both, both), "conflicts")), 0L)
  expect_error(pex_merge(base, mine, pex_example("ssd_sim")), "same type of model")
})
