test_that("one patient's steps add up to the patient's results", {
  r <- pex_run(pex_example("ssd_sim"))
  h <- pex_patient_history(r, "noint", 2)
  p <- r$patients[r$patients$strategy == "noint" & r$patients$patient == 2, ]
  expect_true(all(diff(h$time) >= 0) && all(h$until >= h$time))
  expect_equal(h$cost_so_far[nrow(h)], p$cost)
  expect_equal(h$qaly_so_far[nrow(h)], p$qaly)
  expect_equal(h$ly_so_far[nrow(h)], p$ly)
  expect_error(pex_patient_history(r, patient = 51), "first 50 patients")
  expect_error(pex_patient_history(pex_run(pex_example("hiv"))), "patient-level simulation")
})

test_that("a patient of a model that accumulates backward has times since the previous event", {
  r <- pex_run(pex_example("markov_sim"))
  h <- pex_patient_history(r, patient = 1)
  p <- r$patients[r$patients$strategy == r$model$strategies$name[1] & r$patients$patient == 1, ]
  expect_true(attr(h, "backward"))
  expect_true("from" %in% names(h) && !"until" %in% names(h))
  expect_equal(h$ly_so_far[nrow(h)], p$ly)
})
