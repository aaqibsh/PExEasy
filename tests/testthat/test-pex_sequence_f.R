seq_tx <- function() {
  data.frame(treatment = c("A", "B", "C"), time_on_treatment = c(2, 1.5, 1),
             cost = c(12000, 8000, 5000), utility = c(0.75, 0.72, 0.7),
             start_cost = c(500, 0, 200))
}

test_that("pex_sequence_model() stops a treatment at its median", {
  tx <- data.frame(treatment = "A", time_on_treatment = 2, cost = 100, utility = 0.8)
  m <- pex_sequence_model(tx, "A", death = 0, settings = pex_settings(cycle_length = 0.5,
                                                                      n_cycles = 8L))
  tr <- pex_run(m)$trace$A
  expect_equal(unname(tr[5, "Line 1"]), 0.5)
  expect_equal(unname(tr[, "Line 1"]), 2^(-(0:8) * 0.5 / 2))
  expect_equal(unname(tr[9, "Dead"]), 0)
})

test_that("pex_sequence_model() builds a line per treatment of the longest sequence", {
  m <- pex_sequence_model(seq_tx(), list("A then B" = c("A", "B"), c("B", "A", "C")),
                          death = 0.02, death_after = 0.1, cost_after = 3000,
                          utility_after = 0.6)
  expect_identical(m$states$name, c("Line 1", "Line 2", "Line 3", "No further treatment", "Dead"))
  expect_identical(m$strategies$name, c("A then B", "B > A > C"))
  expect_identical(m$settings$transitions, "rates")
  expect_identical(m$settings$comparator, "A then B")
  expect_true(all(c("tot_a", "c_b", "u_c", "sc_a", "sc_c", "p_death") %in% m$parameters$name))
  expect_false("sc_b" %in% m$parameters$name)
  sv <- m$state_values
  expect_identical(sv$expression[sv$strategy == "B > A > C" & sv$state == "Line 2" &
                                   sv$value == "start"], "log(2) / tot_a * sc_c")
  expect_identical(m$start_values$expression[m$start_values$strategy == "A then B"], "sc_a")
  expect_false(any(pex_validate(m)$severity == "error"))
})

test_that("pex_sequence_model() refuses what it cannot build", {
  expect_error(pex_sequence_model(seq_tx(), "A > D"), "not one of the treatments")
  expect_error(pex_sequence_model(seq_tx(), "A > > B"), "blank treatment")
  expect_error(pex_sequence_model(seq_tx(), c("A > B", "A > B")), "both called")
  expect_error(pex_sequence_model(seq_tx(), "A", death = 1), "'death'")
  tx <- seq_tx()
  tx$time_on_treatment[2] <- 0
  expect_error(pex_sequence_model(tx, "A"), "time_on_treatment")
  tx <- seq_tx()
  tx$treatment[2] <- "A"
  expect_error(pex_sequence_model(tx, "A"), "name of its own")
})

test_that("pex_all_sequences() gives every order of the treatments", {
  s <- pex_all_sequences(c("A", "B", "C"), lines = 2)
  expect_identical(names(s), c("A > B", "A > C", "B > A", "B > C", "C > A", "C > B"))
  expect_length(pex_all_sequences(letters[1:5]), 120L)
  expect_error(pex_all_sequences(letters[1:8]), "too many")
  expect_error(pex_all_sequences(c("A", "B"), 3), "from 1 to 2")
})

test_that("the dialogue's boxes read treatments and sequences", {
  tx <- .pex_sequence_read_treatments(.pex_sequence_defaults$treatments)
  expect_identical(tx$treatment, c("Drug A", "Drug B", "Drug C"))
  expect_equal(tx$start_cost, c(500, 500, 0))
  expect_equal(.pex_sequence_read_treatments("A;2;100;0.8")$start_cost, 0)
  expect_error(.pex_sequence_read_treatments("A\t2"), "four or five cells")
  o <- .pex_sequence_read_orders("A > B\n\nB, A ,C")
  expect_identical(names(o), c("A > B", "B > A > C"))
  expect_identical(o[[2]], c("B", "A", "C"))
  expect_identical(.pex_sequence_example()$strategies$name,
                   c("Drug A > Drug B > Drug C", "Drug B > Drug A > Drug C"))
})
