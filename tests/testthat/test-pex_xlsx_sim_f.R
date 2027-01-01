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
  expect_error(.pex_vb_expr(quote(matrix(a) * 2), cx), "no macro translation")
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
  clinic <- pex_example("clinic_sim")
  clinic$settings$constrained <- FALSE
  expect_error(pex_write_xlsx(clinic, tempfile(fileext = ".xlsx"), live = TRUE),
               "The patients do not share the resources")
})

test_that("an outcome counted per cycle passes its cycles to the macro", {
  m <- unclass(pex_example("ssd_sim"))
  add <- m$items[rep(1L, 2L), ]
  add$name <- c("c_monitor", "c_monitor_cycle_l")
  add$level <- "patient_strategy"
  add$expression <- c("100", "0.5")
  add$output <- FALSE
  m$items <- rbind(m$items, add)
  oc <- m$outcomes[1L, ]
  oc$variable <- "c_monitor"
  oc$kind <- "cost"
  oc$accrual <- "cycle"
  m$outcomes <- rbind(m$outcomes, oc)
  m <- .pex_as_model(m)
  m$settings$patients <- 5L
  code <- .pex_xlsx_live(m, "About", .pex_xlsx_settings(m))$vba$PExEasySim
  k <- nrow(m$outcomes)
  expect_true(paste0("    gRowCl(", k, ", j) = PexNumber(v_c_monitor_cycle_l, \"c_monitor_cycle_l\")")
              %in% code)
  expect_true(paste0("    gRowCm(", k, ", j) = Null") %in% code)
})

test_that("random streams and conditional Gompertz draws reach the macro", {
  m <- pex_example("ssd_streams_sim")
  m$settings$patients <- 3L
  code <- .pex_xlsx_live(m, "About", .pex_xlsx_settings(m))$vba$PExEasySim
  expect_true(all(c("    PexStreamNew 1, 100.0", "    PexStreamNew 2, 100.0",
                    "    t1 = PexStreamDraw(1)") %in% code))
  expect_true(any(startsWith(code, "            PexStreamSetLast 2, \"rnd_stream_b\", PexLuckAdj(")))
  d <- list(fname = "rcond_gompertz", key = list(patient = 1L, strategy = "a"),
            args = list(n = 3, shape = -0.1, rate = 0.2, lower_bound = 3),
            value = c(0.5, 4, Inf))
  r <- .pex_sim_rows(list(d))
  expect_equal(r$p2, rep(0.2 * exp(-0.3), 3))
  expect_equal(log1p(r$p1 * r$standard / r$p2) / r$p1, d$value)
})

test_that("event times, negative binomial counts and large samples become rows", {
  key <- list(patient = 2L, strategy = "a")
  r <- .pex_sim_rows(list(
    list(fname = "draw_tte", key = key, value = list(c(0.5, 2)),
         args = list(n_chosen = 1, dist = "poisgamma", coef1 = 0.8, coef2 = 1.5, obs_time = 10)),
    list(fname = "draw_tte", key = key, value = list(numeric()),
         args = list(n_chosen = 1, dist = "poisgamma", coef1 = 0.8, coef2 = 1.5, obs_time = 10)),
    list(fname = "rnbinom", key = key, value = 3, args = list(n = 1, size = 2, mu = 4)),
    list(fname = "sample.int", key = key, value = c(7, 123456789),
         args = list(n = 2147483647, size = 2, replace = FALSE))))
  expect_equal(r$count, c(2L, 2L, 0L, 1L, 2L, 2L))
  expect_equal(r$kind, c("r", "r", "r", "u", "u", "u"))
  expect_equal(r$p2[4], 2 / 6)
  expect_equal(r$standard[4], (pnbinom(2, 2, 1 / 3) + pnbinom(3, 2, 1 / 3)) / 2)
  expect_equal(r$standard[5:6], (c(7, 123456789) - 0.5) / 2147483647)
})

test_that("matrices and sampling with probabilities reach the macro", {
  cx <- new.env(parent = emptyenv())
  cx$var <- c(m = "v_m", s = "v_s", x = "v_x")
  cx$shape <- c(m = "m", s = "s", x = "v")
  cx$events <- character()
  cx$strategies <- "a"
  cx$dist <- .pex_vb_dist()
  cx$n_tmp <- 0L
  tr <- function(txt) .pex_vb_expr(str2lang(txt), cx)
  expect_equal(tr("matrix(c(1, 2, 3, 4), nrow = 2, byrow = TRUE)")[c("val", "shape")],
               list(val = "PexMatrix(PexC(Array(1.0, 2.0, 3.0, 4.0)), 2.0, Empty, 1.0)",
                    shape = "m"))
  expect_equal(tr("m[s, ]")$val, "PexAt2(v_m, v_s, Empty)")
  expect_equal(vapply(c("x %*% m", "x %*% x", "m %*% m"), \(t) tr(t)$shape, ""),
               c(`x %*% m` = "v", `x %*% x` = "s", `m %*% m` = "m"))
  expect_error(tr("m * 2"), "arithmetic on a matrix")
  expect_equal(tr("sample.int(4, 1, prob = m[s, 1:4])")$pre,
               "t1 = PexSampleProb(4.0, 1.0, 0.0, PexAt2(v_m, v_s, PexColon(1.0, 4.0)))")
  # The uniforms recorded give R's draws by R's algorithm (one value, no
  # replacement: the probabilities in decreasing order, then their sums).
  m <- pex_example("sick_sicker_microsim")
  m$settings$patients <- 3L
  draws <- .pex_sim_record(m)$draws
  again <- vapply(draws, function(d) {
    p <- d$args$prob / sum(d$args$prob)
    o <- order(-p)
    o[min(which(d$args$.u <= cumsum(p[o])[-length(p)]), length(p))]
  }, 1)
  expect_identical(again, vapply(draws, \(d) as.numeric(d$value), 1))
  expect_equal(unique(.pex_sim_rows(draws)$fn), "sample.int prob")
})

test_that("patient data and paste() reach the macro", {
  m <- pex_example("ipd_sim")
  m$settings$patients <- 3L
  x <- .pex_xlsx_live(m, "About", .pex_xlsx_settings(m))
  expect_true("Patient data" %in% names(x$sheets))
  code <- x$vba$PExEasySim
  expect_true(all(c("Private Const PEX_N_PD_VARS As Long = 2", "    v_Sex = PexPatientValue(1)")
                  %in% code))
  m$settings$patient_rows <- "with_replacement"
  m$settings$patient_weight <- "AGE"
  expect_length(.pex_xl_sim_unsupported(m), 0L)
  code <- .pex_xlsx_live(m, "About", .pex_xlsx_settings(m))$vba$PExEasySim
  expect_true(paste0("    gPdRows = PexSampleProb(", length(unique(m$patient_data$patient)),
                     ".0, CDbl(PEX_N_PATIENTS), 1.0, PexPdColumn(2))") %in% code)
  cx <- new.env(parent = emptyenv())
  cx$var <- character()
  cx$events <- character()
  cx$dist <- .pex_vb_dist()
  cx$n_tmp <- 0L
  expect_identical(.pex_vb_expr(quote(paste0(1, patient)), cx)$val,
                   "PexPaste(Array(1.0, CDbl(gPatient)), \"\")")
})

test_that("formulas of time, rows of covariates and vectors of draws reach the macro", {
  cx <- new.env(parent = emptyenv())
  cx$var <- c(m = "v_m", x = "v_x", s = "v_s", k = "v_k")
  cx$shape <- c(m = "m", x = "v", s = "s", k = "v")
  cx$events <- character()
  cx$strategies <- "a"
  cx$dist <- .pex_vb_dist()
  cx$n_tmp <- 0L
  cx$timed <- list()
  tr <- function(txt) .pex_vb_expr(str2lang(txt), cx)
  expect_equal(tr("adj_val(time, 2, 1/12, at * s, discount_costs)")$val,
               "PexAdjVal(gTime, 2.0, PexDiv(1.0, 12.0), 1, gDrc, True)")
  expect_match(cx$timed[[1L]], "PexTimed1 = (at * v_s)", fixed = TRUE, all = FALSE)
  expect_equal(tr("qtimecov(0.5, a = 0.1 + at, dist = \"exp\")")$val,
               "PexQTimecov(0.5, 2, 0, \"exp\", 0.1, 100.0, 0.0)")
  expect_error(tr("qtimecov(0.5, a = at, b = at, dist = \"gamma\")"), "gamma")
  # A row of covariates times its coefficients is one value; t() of a vector
  # is a matrix of one row, and a matrix of one row in arithmetic a vector.
  expect_equal(tr("matrix(c(s, s, 1), ncol = 3) %*% x")$shape, "s")
  expect_equal(tr("s %*% t(x)")$shape, "v")
  expect_equal(tr("x + matrix(x, length(s), 3, byrow = TRUE)")$val,
               "PexArith(\"+\", v_x, PexRowVector(PexMatrix(v_x, PexLengthOf(v_s), 3.0, 1.0)))")
  expect_error(tr("m + 1"), "arithmetic on a matrix")
  expect_equal(tr("pnorm(x)")$shape, "v")
  expect_equal(tr("findInterval(s, x)")$val, "PexFindInterval(v_s, v_x, 0.0, 0.0, 0.0)")
  expect_equal(tr("which.min(x)")$val, "PexWhichMin(Array(v_x), False)")
  expect_equal(tr("x[-2]")$shape, "v")
  expect_equal(tr("if (s > 1) m else NA")$shape, "m")
  # WARDEN's beta and gamma draws from a mean and a standard error give back
  # their values from their standard values.
  d <- list(list(fn = "rbeta_mse", args = list(mean_v = 0.3, se = 0.05), value = 0.27),
            list(fn = "rgamma_mse", args = list(mean_v = 20, se = 4), value = 23))
  u <- vapply(d, function(x) {
    pp <- .pex_sim_params(x$fn, x$args)
    .pex_sim_standard(pp$name, x$value, pp$p)
  }, 1)
  shape1 <- ((1 - 0.3) / 0.05^2 - 1 / 0.3) * 0.3^2
  expect_equal(c(stats::qbeta(u[1], shape1, shape1 * (1 / 0.3 - 1)),
                 stats::qgamma(u[2], 25, scale = 0.8)), c(0.27, 23), tolerance = 1e-12)
})

test_that("clocks, arrival times, tables and Walker's draws reach the macro", {
  m <- pex_example("ssd_sim")
  m$settings$time_unit <- "months"
  m$settings$patients <- 3L
  expect_length(.pex_xl_sim_unsupported(m), 0L)
  code <- .pex_xlsx_live(m, "About", .pex_xlsx_settings(m))$vba$PExEasySim
  expect_true(all(c("    gClock = 12.0", "    gTot(6) = gTot(6) / gClock") %in% code))
  m$settings$time_unit <- "years"
  m$settings$arrival <- "runif(1, 0, 4)"
  code <- .pex_xlsx_live(m, "About", .pex_xlsx_settings(m))$vba$PExEasySim
  expect_true(any(grepl("gArrival = PexArrival(", code, fixed = TRUE)))
  expect_true(any(grepl("= gArrival + gEvTime(", code, fixed = TRUE)))
  m <- pex_example("scotcvd_sim")
  m$settings$patients <- 3L
  m$settings$arrival <- "1"
  code <- .pex_xlsx_live(m, "About", .pex_xlsx_settings(m))$vba$PExEasySim
  expect_true(any(grepl("(PexNextEventTime() - gArrival)", code, fixed = TRUE)))
  m <- unclass(pex_example("ssd_sim"))
  m$tables <- data.frame(name = "tb", x = c(0, 1), y = c(500, 900), by = NA)
  m$calculations <- data.frame(name = "c_tb", description = "",
                               expression = "lookup_linear(tb, HR_int)")
  m <- .pex_as_model(m)
  m$settings$patients <- 3L
  expect_true("Live tables" %in% names(.pex_xlsx_live(m, "About", .pex_xlsx_settings(m))$sheets))
  # Walker's method: each value's index from R_unif_index() and then a uniform.
  w <- c(rep(1, 300), 2)
  expect_true(.pex_sim_walker(301, w, TRUE))
  expect_false(.pex_sim_walker(301, w, FALSE))
  set.seed(3)
  u <- .pex_sim_prob_u(1L, 301, w, TRUE)
  set.seed(3)
  expect_identical(u, sample.int(301L, 1L, replace = TRUE) - 1 + stats::runif(1L))
})

test_that("a builder simulation with a life table and a characteristic gained reaches the macro", {
  m <- .pex_wizard_model(list(
    name = "Statin", type = "des", strategies = c("No statin", "Statin"),
    states = c("Healthy", "Sick", "Dead"), start = "Healthy", age = 60, age_sd = NA,
    other_death = 1, life_table = list(country = "GBR", sex = "both", share = 0.5),
    horizon = 10, cycle = "year", patients = 5,
    moves = data.frame(from = c("Healthy", "Healthy", "Sick"), to = c("Sick", "Dead", "Dead"),
                       number = c(10, 2, 20)),
    effects = data.frame(strategy = "Statin", from = "Healthy", to = "Sick", hr = 0.5),
    state_costs = c(Healthy = 100, Sick = 2000), utilities = c(Healthy = 0.9, Sick = 0.6),
    currency = "EUR", discount = 3, wtp = 30000, traits = "Smoker",
    trait_shares = c(Smoker = 20), trait_other = c(Smoker = 2), trait_gains = c(Smoker = 5)))
  code <- .pex_xlsx_live(m, "About", .pex_xlsx_settings(m))$vba$PExEasySim
  expect_true(any(grepl("PexQpiecewise(", code, fixed = TRUE)))
  expect_true(any(grepl("PexHpiecewise(", code, fixed = TRUE)))
})

test_that("qcurve() and hcurve() reach the macro with R's defaults (L42)", {
  m <- pex_model(
    type = "des", name = "Own curves", strategies = "S1",
    settings = pex_settings(patients = 5L),
    items = data.frame(name = c("luck", "h"), level = "patient",
                       expression = c("qexp(runif(1))", "0"), output = FALSE),
    events = data.frame(name = c("start", "death")),
    reactions = data.frame(
      event = c("", "", "start"), action = c("schedule", "schedule", "set"),
      target = c("start", "death", "h"),
      expression = c("0", "qcurve(runif(1), \"weibull\", 1.3, 9)",
                     "hcurve(0, 1, \"lognormal\", 1.8, 0.9, keep = 2)")),
    outcomes = data.frame(variable = "h", kind = "other", accrual = "instant"))
  code <- .pex_xlsx_live(m, "About", .pex_xlsx_settings(m))$vba$PExEasySim
  # With the parameters of the curves of D400 at their defaults.
  expect_true(any(grepl("\"weibull\", 1.3, 9.0, 0.0, 1.0, PEX_INF, 0.0, Empty, 0.0, 1.0, 0.0, 1.0)",
                        code, fixed = TRUE)))
  expect_true(any(grepl(paste0("PexHcurve(0.0, 1.0, \"lognormal\", 1.8, 0.9, 1.0, 2.0, 0.0, 0.0, ",
                               "1.0, 0.0, 1.0)"), code, fixed = TRUE)))
})

test_that("changes at set times reach the macro", {
  m <- unclass(pex_example("ssd_sim"))
  m$calculations <- data.frame(name = "c_sicker", description = "",
                               expression = "cost.sicker + 100")
  m$timed_changes <- data.frame(time = c(3, 0), input = c("cost.sicker", "fl.sick"),
                                value = c("cost.sicker * 2", "1"))
  m <- .pex_as_model(m)
  m$settings$patients <- 3L
  expect_length(.pex_xl_sim_unsupported(m), 0L)
  code <- .pex_xlsx_live(m, "About", .pex_xlsx_settings(m))$vba$PExEasySim
  expect_true(all(c("    PexChanges 1, gArrival", "    Case PEX_CHANGE_EV",
                    "        If Not gEnd Then PexChangeGuard",
                    "    c_c_sicker = (p_cost_sicker + 100.0)",
                    "        Case 1: PexChangeAt = 0.0", "        Case 2: PexChangeKind = 1")
                  %in% code))
})

test_that("resources the patients share reach the macro, run on one clock", {
  m <- pex_example("beds_sim")
  m$settings$patients <- 4L
  expect_length(.pex_xl_sim_unsupported(m), 0L)
  code <- .pex_xlsx_live(m, "About", .pex_xlsx_settings(m))$vba$PExEasySim
  expect_true(all(c("Private Const PEX_SHARED As Boolean = True",
                    "    gRSize0(1) = PexUnits(650.0, \"beds\")", "    gSV(2) = 0.0",
                    "        v_acquired = PexSeize(1, 1.0, \"beds\")",
                    "        PexRelease 1, EV_sicker", "        v_time_in_queue = PexQTime(1)",
                    "        v_value_accum = PexSharedAdd(2, 1.0)", "    gPt(p, 2) = v_time_death")
                  %in% code))
  clinic <- pex_example("clinic_sim")
  expect_length(.pex_xl_sim_unsupported(clinic), 0L)
  clinic$settings$constrained <- FALSE
  expect_match(.pex_xl_sim_unsupported(clinic), "do not share")
})

test_that("linked patients reach the macro: their groups, group functions and signals", {
  m <- pex_example("carers_sim")
  m$settings$patients <- 4L
  m$reactions <- rbind(m$reactions, .pex_df(list(
    event = "severe", action = "set", target = "q",
    expression = "group_mean(q) + group_min(time) + group_sum(r_severe)"), "reactions"))
  expect_length(.pex_xl_sim_unsupported(m), 0L)
  code <- .pex_xlsx_live(m, "About", .pex_xlsx_settings(m))$vba$PExEasySim
  expect_true(all(c("Private Const PEX_GROUP_SLOT As Long = 1", "    PexGroupLive = v_pair",
                    "            PexSignal EV_disease_severe, 0.0",
                    "        PexSignal EV_caring_ends, 0.0",
                    paste0("        v_q = ((PexGroupOf(\"mean\", 9, \"q\", Empty) + ",
                           "PexGroupOf(\"min\", -1, \"time\", Empty)) + ",
                           "PexGroupOf(\"sum\", 0, \"r_severe\", p_r_severe))")) %in% code))
  expect_true(any(grepl("PexIsTrue((-(PexGroupCount() = 0.0)))", code, fixed = TRUE)))
})

test_that("group sessions, units over time and pre-emption reach the macro", {
  m <- pex_example("clinic_sim")
  m$settings$patients <- 4L
  m$resources <- rbind(m$resources, .pex_df(list(name = "groups", kind = "sessions",
                                                 expression = "3", schedule = "0.002; 0.001"),
                                            "resources"))
  m$items <- rbind(m$items, .pex_df(list(name = "t_group", level = "patient_strategy",
                                         expression = "0"), "items"))
  m$reactions <- rbind(m$reactions, .pex_df(list(event = "done", action = "set",
                                                 target = "t_group",
                                                 expression = "book_session(groups)"),
                                            "reactions"))
  m$resources$preempt[1L] <- TRUE
  expect_length(.pex_xl_sim_unsupported(m), 0L)
  code <- .pex_xlsx_live(m, "About", .pex_xlsx_settings(m))$vba$PExEasySim
  expect_true(all(c("    gRPreEnd(1) = EV_done", "    gSSeats(2) = PexSeats(3.0, \"groups\")",
                    "    gSInt(2) = 0.002", "    gSFirst(2) = 0.001",
                    "        v_t_group = (PexBook(2) - gArrival)") %in% code))
  b <- pex_example("beds_sim")
  b$settings$patients <- 4L
  b$resources$schedule[1L] <- "1: 30; 3: 80"
  code <- .pex_xlsx_live(b, "About", .pex_xlsx_settings(b))$vba$PExEasySim
  expect_true(all(c("    gRResume(1) = EV_sicker", "    gPlN = 2", "    gPlNT = 2",
                    "    gPlT(2) = 3.0: gPlR(2) = 1: gPlU(2) = 80") %in% code))
})

test_that("a simulation's PSA reaches Live PSA as each sample's results", {
  m <- pex_example("ssd_sim")
  m$settings$patients <- 3L
  ps <- pex_run_psa(m, n_sim = 3, seed = 11)
  x <- .pex_xlsx_live(m, "About", .pex_xlsx_settings(m), psa = ps)
  sh <- x$sheets[["Live PSA"]]
  d <- do.call(rbind, lapply(sh$parts, as.data.frame))
  expect_length(sh$tables, 0L)
  expect_true(all(c("psa_run", "psa_use") %in% x$names$name))
  expect_identical(d$num[d$row == 10L & d$col == 5L], unname(ps$cost[1L, 2L]))
  expect_match(d$formula[d$row == 10L & d$col == 5L], "^IF\\(AND\\(psa_use=2,ISNUMBER\\(")
  expect_true(all(c("Public Sub PEX_RunPSA()", "    gPsaN = 3", "    gPsaRow = 5") %in%
                    x$vba$PExEasySim))
  expect_true(all(startsWith(d$formula[d$row == 9L & d$col %in% c(2L, 3L)], "'Simulation'!$")))
  expect_true("COUNTIF($I$10:$I$12,1)/3" %in% d$formula)
})

test_that("a simulation's one-way analysis reaches Live DSA, run by the macro (D384, stage 9a)", {
  m <- pex_example("ssd_sim")
  m$settings$patients <- 3L
  d <- pex_run_dsa(m)
  x <- .pex_xlsx_live(m, "About", .pex_xlsx_settings(m), dsa = d)
  expect_length(x$sheets[["Live DSA"]]$tables, 0L)
  expect_true("dsa_run" %in% x$names$name)
  runs <- length(unique(paste(d$runs$parameter, d$runs$bound)))
  expect_true(all(c("Public Sub PEX_RunDSA()", paste0("    gDsaN = ", runs), "    gDsaRow = 9",
                    "    gDsaCol = 7", "    gPsaN = 0") %in% x$vba$PExEasySim))
  par <- do.call(rbind, lapply(x$sheets[["Live parameters"]]$parts, as.data.frame))
  expect_true(any(grepl("'Live DSA'!$B$5", par$formula, fixed = TRUE)))
})

test_that("the Random numbers sheet keeps where each patient's stream goes on (D384, stage 9a)", {
  m <- pex_example("sick_sicker_microsim")
  m$settings$patients <- 3L
  x <- .pex_xlsx_live(m, "About", .pex_xlsx_settings(m))
  rn <- do.call(rbind, lapply(x$sheets[["Random numbers"]]$parts, as.data.frame))
  expect_true(all(paste("State", 1:6) %in% rn$txt))
  expect_true("Private Const PEX_N_CONT As Long = 6" %in% x$vba$PExEasySim)
  rec <- .pex_sim_record(m)
  expect_length(rec$streams, 6L)
  expect_true(all(lengths(rec$streams) == 6L))
  # Patients who share resources keep their own streams too (D396).
  bm <- pex_example("beds_sim")
  bm$settings$patients <- 3L
  expect_length(.pex_sim_record(bm)$streams, 6L)
})

test_that("no text of a model can add code to the macro (D417)", {
  expect_identical(.pex_vb_str(c("noint", "a\"b", "x\ny", "est\u00e1", "", "\U0001F600")),
                   c("\"noint\"", "\"a\"\"b\"", "\"x\" & ChrW(10) & \"y\"",
                     "\"est\" & ChrW(225)", "\"\"", "ChrW(55357) & ChrW(56832)"))
  m <- pex_example("ssd_sim")
  m$settings$patients <- 5L
  bad <- "x\nShell Chr(99)\n'"
  m$strategies$name[m$strategies$name == "noint"] <- bad
  m$settings$comparator <- bad
  for (sec in c("items", "reactions", "outcomes")) {
    if ("strategy" %in% names(m[[sec]])) m[[sec]]$strategy[m[[sec]]$strategy == "noint"] <- bad
  }
  m$items <- rbind(m$items, .pex_df(data.frame(
    name = "zz", level = "patient", expression = 'if (patient > 1e9) "a\\nMsgBox 1\\n\'" else 0'),
    "items"))
  lines <- unlist(strsplit(unlist(.pex_xlsx_live(m, "About", .pex_xlsx_settings(m))$vba), "\r?\n"))
  expect_false(any(grepl("^\\s*(Shell|MsgBox)\\b", lines)))
  expect_false(any(grepl("[\x01-\x08\x0B-\x1F]", lines, perl = TRUE)))
  expect_true(any(grepl('PexStrategyName = "x" & ChrW(10) & "Shell Chr(99)"', lines, fixed = TRUE)))
})

test_that("the recording keeps each draw's part, R's states before draws and seeds (D396)", {
  m <- pex_example("cancer_sim")
  m$settings$patients <- 10L
  rows <- .pex_sim_rows(.pex_sim_record(m)$draws)
  expect_setequal(unique(rows$part), c(1L, 3L))
  b <- attr(rows, "before")
  expect_identical(rows$fn[b$row], rep("rbinom", 10L))
  # R's state before each binomial draw gives that draw again.
  old_kind <- RNGkind()
  old_seed <- get0(".Random.seed", envir = globalenv())
  on.exit({
    do.call(RNGkind, as.list(old_kind))
    if (is.null(old_seed)) rm(".Random.seed", envir = globalenv()) else
      assign(".Random.seed", old_seed, envir = globalenv())
  })
  RNGkind("L'Ecuyer-CMRG")
  again <- vapply(seq_along(b$row), function(k) {
    st <- b$state[[k]]
    assign(".Random.seed", c(10407L, suppressWarnings(as.integer(ifelse(st >= 2^31, st - 2^32,
                                                                          st)))),
           envir = globalenv())
    stats::rbinom(1L, rows$p1[b$row[k]], rows$p2[b$row[k]])
  }, 1)
  expect_identical(as.numeric(again), rows$value[b$row])
  # A seeded draw keeps its seed as its third parameter, and the macro sets it.
  beds <- pex_example("beds_sim")
  beds$settings$patients <- 4L
  rows <- .pex_sim_rows(.pex_sim_record(beds)$draws)
  expect_false(anyNA(rows$p3[rows$fn == "draw_tte exp"]))
  code <- .pex_xlsx_live(beds, "About", .pex_xlsx_settings(beds))$vba$PExEasySim
  expect_true(any(grepl("^ *PexSeed ", code)))
  expect_true(any(grepl("^Private Const PEX_N_BEFORE As Long = 1$", code)))
  # The seed of event times of a Poisson-gamma process is their standard value.
  ex <- pex_example("exacerbations")
  ex$settings$patients <- 5L
  rows <- .pex_sim_rows(.pex_sim_record(ex)$draws)
  pg <- rows[rows$fn == "draw_tte poisgamma", ]
  expect_false(anyNA(pg$standard))
})

test_that("each event's own random numbers reach the macro as parts of their own (D397)", {
  m <- pex_example("thr_sim")
  m$settings$patients <- 5L
  m$settings$event_streams <- TRUE
  rec <- .pex_sim_record(m)
  rows <- .pex_sim_rows(rec$draws)
  k <- length(m$events$name)
  expect_true(all(rows$part %in% c(1L, 2L, 3L, 3L + seq_len(k))))
  expect_true(any(rows$part > 3L))
  # Each patient and strategy's rows together, their parts in order.
  key <- paste(rows$patient, rows$strategy)
  expect_true(all(vapply(split(seq_along(key), key), \(r) all(diff(r) == 1L), NA)))
  expect_true(all(vapply(split(rows$part, key), \(x) !is.unsorted(x), NA)))
  # A stream for every part of every patient's events.
  expect_length(rec$streams, 5L * 2L * (1L + k))
  code <- .pex_xlsx_live(m, "About", .pex_xlsx_settings(m))$vba$PExEasySim
  expect_true("Private Const PEX_EVENT_STREAMS As Boolean = True" %in% code)
  expect_true(any(grepl("If PEX_EVENT_STREAMS Then PexEvPart ev", code, fixed = TRUE)))
})

test_that("a simulation's two-way and threshold analyses are run by its macro (D384, 9b and 9c)", {
  m <- pex_dsa_fill_ranges(pex_example("ssd_sim"))
  m$settings$patients <- 3L
  tw <- pex_twoway(m, "util.sick", "HR_int", n = 3)
  th <- pex_threshold(m, "cost.int", "int", n = 3)
  x <- .pex_xlsx_live(m, "About", .pex_xlsx_settings(m), twoway = tw, threshold = th)
  expect_length(x$sheets[["Live two-way"]]$tables, 0L)
  expect_length(x$sheets[["Live threshold"]]$tables, 0L)
  code <- x$vba$PExEasySim
  expect_true(all(c("Public Sub PEX_RunTwoway()", "Public Sub PEX_RunThreshold()", "    gTwN = 3",
                    "    gThrN = 3", "    gThrTolF = 0.000001") %in% code))
  expect_null(x$vba$PExEasyThreshold)
})
