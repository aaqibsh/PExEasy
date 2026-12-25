test_that("pex_drug_cost finds the cheapest vials, wastage and sharing (D274)", {
  a <- pex_drug_cost(250, "flat", vial_mg = c(50, 200), vial_price = c(400, 1500))
  expect_equal(a$cost_per_administration, 1900)
  expect_equal(unname(a$vials), c(1, 1))
  b <- pex_drug_cost(260, "flat", vial_mg = c(50, 200), vial_price = c(400, 1500),
                     admin_cost = 100, per_cycle = 2)
  expect_equal(c(b$cost_per_administration, b$mg_wasted, b$cost_per_cycle), c(2400, 40, 4800))
  s <- pex_drug_cost(260, "flat", vial_mg = c(50, 200), vial_price = c(400, 1500),
                     sharing = TRUE)
  expect_equal(s$cost_per_administration, 260 * 7.5)
  w <- pex_drug_cost(3, "kg", size_mean = 80, size_sd = 0, vial_mg = c(50, 200),
                     vial_price = c(400, 1500))
  expect_equal(w$cost_per_administration, 1900)
  v <- pex_drug_cost(3, "kg", size_mean = 80, size_sd = 15, vial_mg = c(50, 200),
                     vial_price = c(400, 1500))
  expect_gt(v$cost_per_administration, 3 * 80 * 7.5)
})

test_that("pex_set_resource_costs writes state costs from resource use (D275)", {
  m <- pex_example("hiv")
  use <- data.frame(state = c("AIDS", "AIDS", "AIDS"), item = c("Visit", "Admission", "Admission"),
                    quantity = c(4, 0.5, 0.2), unit_cost = c("c_med_C", "2500", "2500"),
                    strategy = c("", "", "Combination"))
  m2 <- pex_set_resource_costs(m, use, "medical")
  sv <- m2$state_values
  e <- \(s) sv$expression[sv$strategy == s & sv$state == "AIDS" & sv$value == "medical"]
  expect_identical(e("Monotherapy"), "4 * c_med_C + 0.5 * 2500")
  expect_identical(e("Combination"), "0.2 * 2500")
  expect_false(any(pex_validate(m2)$severity == "error"))
  expect_error(pex_set_resource_costs(m, use, "travel"), "cost categories")
})
