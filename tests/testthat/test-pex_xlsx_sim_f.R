test_that("a simulation's recorded draws replay to PExEasy's run", {
  m <- pex_example("ssd_sim")
  m$settings$patients <- 20L
  r <- .pex_sim_record(m)
  expect_identical(r$out$patients, pex_run(m)$patients)
  expect_identical(.pex_sim_record(m, replay = r$draws)$out$patients, r$out$patients)
  expect_identical(table(vapply(r$draws, `[[`, "", "fname")),
                   table(c("sample.int", "runif", rep("draw_tte", 40L))))
})

test_that("the standard values of the draws give back the values drawn", {
  m <- pex_example("cancer_sim")
  m$settings$patients <- 20L
  rows <- .pex_sim_rows(.pex_sim_record(m)$draws)
  w <- rows[rows$fn == "rweibull", ]
  expect_equal(w$p2 * w$standard^(1 / w$p1), w$value, tolerance = 1e-12)
  z <- rows[rows$fn == "rnorm", ]
  expect_equal(z$p1 + z$p2 * z$standard, z$value, tolerance = 1e-12)
  b <- rows[rows$fn == "rbinom", ]
  expect_identical(stats::qbinom(b$standard, b$p1, b$p2), b$value)
  expect_true(all(is.na(rows$strategy[rows$fn != "rweibull"])))
  set.seed(3)
  v <- sample.int(50L, 10L)
  u <- .pex_sim_sample_u(50L, 10L, FALSE, v)
  left <- 0:49
  out <- integer(10L)
  for (i in 1:10) {
    j <- floor(u[i] * (51L - i))
    out[i] <- left[j + 1L] + 1L
    left[j + 1L] <- left[51L - i]
  }
  expect_identical(out, v)
})

test_that("formulas become macro code that keeps R's order and lazy evaluation", {
  cx <- new.env()
  cx$n_tmp <- 0L
  cx$var <- c(a = "p_a", b = "p_b", x = "v_x")
  cx$shape <- c(x = "v")
  cx$strategies <- c("int", "noint")
  cx$events <- c(death = "EV_death")
  cx$dist <- .pex_vb_dist()
  r <- .pex_vb_expr(quote(if (a > 1) rexp(1, b) else 0), cx)
  expect_identical(r$pre, c("If PexIsTrue((-(p_a > 1.0))) Then",
                            "    t1 = PexDraw(\"rexp\", \"h\", 1.0, p_b, 0.0, 0.0)",
                            "    t2 = t1", "Else", "    t2 = 0.0", "End If"))
  expect_identical(.pex_vb_expr(quote(-2^2 + 1e-7 * a), cx)$val,
                   "((-PexPow(2.0, 2.0)) + (1E-07 * p_a))")
  expect_identical(.pex_vb_expr(quote(qexp(x[patient], rate = b)), cx)$val,
                   "PexQexp(PexAt(v_x, CDbl(gPatient)), p_b, 1.0, 0.0)")
  expect_identical(.pex_vb_expr(quote(strategy == "noint"), cx)$val, "(-(gStrategy = 2))")
  expect_identical(.pex_vb_expr(quote(pmax(x, 3)), cx)$shape, "v")
  expect_error(.pex_vb_expr(quote(matrix(a)), cx), "no macro translation")
})

test_that("a simulation's live workbook is an .xlsm with its random numbers and macro", {
  m <- pex_example("ranges_sim")
  expect_message(f <- pex_write_xlsx(m, tempfile(fileext = ".xlsx"), live = TRUE), "xlsm")
  expect_match(f, "\\.xlsm$")
  expect_true("xl/vbaProject.bin" %in% utils::unzip(f, list = TRUE)$Name)
  x <- .pex_xlsx_live(m, "About", .pex_xlsx_settings(m))
  expect_true(all(c("Live parameters", "Random numbers", "Simulation") %in% names(x$sheets)))
  code <- x$vba$PExEasySim
  expect_true(all(c("Public Sub PEX_RunSimulation()", "Private Sub PexReact(ByVal ev As Long)")
                  %in% code))
  expect_error(pex_write_xlsx(pex_example("beds_sim"), tempfile(fileext = ".xlsx"), live = TRUE),
               "has resources")
})
