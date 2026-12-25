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

test_that("pex_set_price_terms writes discounts, caps, refunds and generic prices (D276)", {
  m <- pex_example("hiv")
  m2 <- pex_set_price_terms(m, "c_lami", discount = 0.2, free_after = 2, generic_year = 5,
                            generic_drop = 0.5)
  e <- m2$calculations$expression[m2$calculations$name == "c_lami_t"]
  expect_match(e, "(c_lami * (1 - c_lami_discount) * ifelse(time < c_lami_free_after, 1, 0)",
               fixed = TRUE)
  expect_true(all(c("c_lami_discount", "c_lami_generic_year") %in% m2$parameters$name))
  cost <- \(d) pex_run(pex_set_price_terms(m, "c_lami", discount = d))$summary$cost
  c0 <- pex_run(m)$summary$cost
  c1 <- cost(1)
  expect_equal(cost(0.2), c0 - 0.2 * (c0 - c1))
  expect_equal(c1[1L], c0[1L])
  expect_error(pex_set_price_terms(m2, "c_lami", discount = 0.1), "already set")
})

test_that("payer and societal perspectives count society's categories or not (D278)", {
  m <- pex_example("hiv")
  m$cost_categories <- rbind(m$cost_categories, data.frame(
    name = "productivity", description = "", unit = "cycle", perspective = "societal"))
  m$state_values <- rbind(m$state_values, data.frame(
    strategy = rep(m$strategies$name, each = 3), state = rep(m$states$name[1:3], 2),
    value = "productivity", expression = rep(c("1000", "3000", "8000"), 2)))
  r0 <- pex_run(pex_example("hiv"))
  r1 <- pex_run(m)
  expect_equal(r1$summary$cost, r0$summary$cost)
  p <- pex_perspectives(r1)
  prod <- r1$costs_by_category$cost[r1$costs_by_category$category == "productivity"]
  expect_equal(p$cost_societal, p$cost_payer + prod)
  m$settings$perspective <- "societal"
  expect_equal(pex_run(m)$summary$cost, p$cost_societal)
  expect_equal(pex_productivity_cost(c(30, 200), 250, "friction", 85, 0.8), c(6000, 17000))
})
