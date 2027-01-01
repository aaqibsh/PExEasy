test_that("a formula's value over time follows the time variables and calculations", {
  m <- pex_example("sick_sicker_time")
  d <- pex_formula_over_time(m, "r_S1S2_cycle")
  expect_identical(nrow(d), as.integer(m$settings$n_cycles))
  expect_equal(d$time, (d$cycle - 1) * m$settings$cycle_length)
  expect_true(all(diff(d$value) > 0))
  hiv <- pex_example("hiv")
  expect_equal(pex_formula_over_time(hiv, "p_AB * 2 + time", 1:3)$value,
               pex_formula_over_time(hiv, "p_AB", 1)$value * 2 + 0:2)
  expect_error(pex_formula_over_time(pex_example("diet_tree"), "1"), "only Markov")
  expect_error(pex_formula_over_time(hiv, "p_AB +"), "the formula")
  expect_error(pex_formula_over_time(hiv, "nothing_here"), "unknown name")
})

test_that("a formula's PSA interval and the curves' come from the samples (item 118)", {
  m <- pex_example("cancer_psm")
  psa <- pex_run_psa(m, n_sim = 40, seed = 3)
  f <- pex_formula_over_time(m, "surv_weibull(time, os_shape, os_scale)", psa = psa)
  expect_true(all(f$lower <= f$upper))
  cv <- pex_psa_curves(psa)
  alive <- cv[cv$strategy == "Standard care" & cv$curve == "Alive", ]
  # Both start at time 0, the start of the first cycle.
  expect_equal(alive$base[seq_len(nrow(f))], f$value, tolerance = 1e-10)
  expect_equal(alive$lower[1L], 1)
  expect_error(pex_psa_curves(list()), "pex_run_psa")
  expect_error(pex_plot_psa_curves(cv, "Nowhere"), "'which'")
})

test_that("pex_cycle_matrices() gives each cycle's matrix that moves the trace", {
  cm <- pex_cycle_matrices(pex_example("hiv"))
  expect_s3_class(cm, "pex_cycle_matrices")
  P <- cm$matrices$Combination
  expect_equal(dim(P), c(4L, 4L, 20L))
  expect_equal(unname(rowSums(P[, , 3])), rep(1, 4))
  expect_lt(cm$check, 1e-12)
  tr <- cm$trace$Combination
  expect_equal(drop(tr[5, ] %*% P[, , 5]), tr[6, ])
  expect_true(all(c("rr", "c_lami_t") %in% names(cm$calculations)))
  expect_equal(cm$calculations$rr[1:3], c(0.509, 0.509, 1))
  expect_output(print(cm), "Transitions of Monotherapy in cycle 1")
  expect_error(pex_cycle_matrices(pex_example("cancer_psm")), "only a Markov model")
})

test_that("pex_cycle_matrices() averages a tunnel's rows over its cycles in the state", {
  x <- unclass(pex_example("sick_sicker"))
  k <- which(x$transitions$from == "Sick" & x$transitions$to == "Sicker")
  x$transitions$expression[k] <- paste0("(", x$transitions$expression[k],
                                        ") * pmin(1, 0.5 + 0.1 * cycle_in_state)")
  x$states$max_cycle_in_state[x$states$name == "Sick"] <- 6
  cm <- pex_cycle_matrices(.pex_as_model(x))
  expect_lt(cm$check, 1e-12)
})

test_that("a formula's parts are computed at the cycle chosen", {
  m <- pex_example("sick_sicker_time")
  p <- pex_formula_parts(m, "rate_to_prob(r_S1S2_cycle) * 2", cycle = 5)
  expect_identical(p$part, c("rate_to_prob(r_S1S2_cycle) * 2", "rate_to_prob(r_S1S2_cycle)",
                             "r_S1S2_cycle"))
  expect_identical(p$depth, c(0L, 1L, 2L))
  over <- pex_formula_over_time(m, "rate_to_prob(r_S1S2_cycle) * 2", cycles = 5)
  expect_equal(p$value[1], over$value)
  h <- pex_example("hiv")
  q <- pex_formula_parts(h, "rr * p_AB", cycle = 1, values = list(rr_comb = 0.3))
  expect_equal(q$value[q$part == "rr"], 0.3)
  expect_error(pex_formula_parts(h, "rr", cycle = 2, cycle_in_state = 3), "more than")
  expect_error(pex_formula_parts(h, "rr", values = list(nothing = 1)), "parameters of the model")
  expect_error(pex_formula_parts(pex_example("ssd_sim"), "x"), "patients' own")
})

test_that("pex_plot_formula() draws a formula over time and returns its values (T7)", {
  m <- pex_example("cancer_psm")
  f <- tempfile(fileext = ".png")
  grDevices::png(f)
  d <- pex_plot_formula(m, "surv_weibull(time, os_shape, os_scale)")
  psa <- pex_run_psa(m, n_sim = 20, seed = 3)
  banded <- pex_plot_formula(m, "surv_weibull(time, os_shape, os_scale)", psa = psa)
  flat <- pex_plot_formula(pex_example("hiv"), "c_zido", cycles = 1:3)
  grDevices::dev.off()
  on.exit(unlink(f))
  expect_gt(file.size(f), 1000)
  expect_identical(d, pex_formula_over_time(m, "surv_weibull(time, os_shape, os_scale)"))
  expect_true(all(banded$lower <= banded$upper))
  expect_identical(unique(flat$value), pex_example("hiv")$parameters$value[
    pex_example("hiv")$parameters$name == "c_zido"])
  expect_error(pex_plot_formula(m, "nothing_here"), "unknown name")
})
