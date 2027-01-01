# Patient-level simulations (D86) ---------------------------------------------

des_checks <- function(m, severity = "error") {
  ch <- pex_validate(m)
  ch[ch$severity == severity, , drop = FALSE]
}

expect_des_check <- function(m, section, pattern, severity = "error") {
  ch <- des_checks(m, severity)
  hit <- ch$section == section & grepl(pattern, ch$message)
  expect_true(any(hit), info = paste(c(section, pattern, ch$message), collapse = " | "))
}

ssd_patients <- function(n) {
  m <- pex_example("ssd_sim")
  m$settings$patients <- n
  m
}

test_that("a simulation model has its sections and settings", {
  m <- pex_test_des()
  expect_identical(m$type, "des")
  expect_named(m$items, c("name", "description", "level", "expression", "output"))
  expect_named(m$events, c("name", "description"))
  expect_named(m$reactions, c("event", "strategy", "action", "target", "expression",
                              "condition"))
  expect_named(m$outcomes, c("variable", "kind", "accrual", "description", "perspective",
                             "better"))
  expect_identical(m$settings$patients, 1L)
  s <- pex_settings()
  expect_identical(s$patients, 1000L)
  expect_identical(s$simulation_seed, 1L)
  expect_identical(s$accumulate, "forward")
  expect_identical(nrow(pex_model()$items), 0L)
  expect_error(pex_settings(accumulate = "sideways"), "accumulate")
  expect_identical(nrow(des_checks(m)), 0L)
})

test_that("blank rows are dropped from the simulation's sections", {
  m <- unclass(pex_test_des())
  m$items[nrow(m$items) + 1L, ] <- list("", "", "patient", "", FALSE)
  m$reactions[nrow(m$reactions) + 1L, ] <- ""
  m$events[nrow(m$events) + 1L, ] <- ""
  m$outcomes[nrow(m$outcomes) + 1L, ] <- list("", "cost", "ongoing", "")
  n <- .pex_as_model(m)
  expect_identical(nrow(n$items), 3L)
  expect_identical(nrow(n$reactions), 11L)
  expect_identical(nrow(n$events), 3L)
  expect_identical(nrow(n$outcomes), 3L)
})

test_that("names of items and events are checked", {
  for (nm in c("time", "arm", "i", "drc", "patients", "rexp")) {
    m <- pex_test_des()
    m$items$name[2] <- nm
    expect_des_check(m, "Items", "reserved")
  }
  m <- pex_test_des()
  m$items$name[2] <- "1x"
  expect_des_check(m, "Items", "not a valid name")
  m <- pex_test_des()
  m$items$name[2] <- "cost_on"
  expect_des_check(m, "Items", "already used")
  m <- pex_test_des()
  m$items$name[2] <- "death"
  expect_des_check(m, "Items", "already used")
  m <- pex_test_des()
  m$events$name[2] <- "c"
  expect_des_check(m, "Events", "two characters")
  m <- pex_test_des()
  m$events <- m$events[3, , drop = FALSE]
  m$reactions <- m$reactions[c(3, 10, 11), ]
  expect_des_check(m, "Events", "at least two events")
})

test_that("a formula sees only what is defined before it", {
  base <- pex_test_des()
  m <- base
  m$items <- rbind(data.frame(name = c("a", "b"), description = "",
                              level = c("run", "patient"),
                              expression = c("patient", "strategy == \"A\""),
                              output = FALSE),
                   m$items)
  expect_des_check(m, "Items", "unknown name 'patient'")
  expect_des_check(m, "Items", "unknown name 'strategy'")
  m$items$expression[1:2] <- c("b", "a + patient + patients + run")
  expect_des_check(m, "Items", "unknown name 'b'")
  m$items$expression[1] <- "patients + run"
  expect_identical(nrow(des_checks(m)), 0L)
  m <- base
  m$items$expression[1] <- "q_on"
  expect_des_check(m, "Items", "unknown name 'q_on'")
  m <- base
  m$calculations <- data.frame(name = "k", expression = "patient")
  expect_des_check(m, "Calculations", "unknown name 'patient'")
  m <- base
  m$reactions$expression[4] <- "cost_check * (time + previous_time + patient + patients)"
  expect_identical(nrow(des_checks(m)), 0L)
})

test_that("simulation formulas allow only the listed functions", {
  bad <- c("system(\"ls\")", "base::exp(1)", "list_env$x",
           "(function(x) x)(1)", "get(\"cost_on\")", "assign(\"x\", 1)", "eval(1)",
           "c_on <- 1")
  for (b in bad) {
    m <- pex_test_des()
    m$items$expression[2] <- b
    expect_des_check(m, "Items", "not allowed|unknown name|cannot be read")
  }
  m <- pex_test_des()
  m$items$expression[2] <- paste0("if (strategy == \"B\" && TRUE) c(1, 2)[2] * ",
                                  "max(cost_on, 0) else sum(rep(1, 2)) / 2")
  expect_identical(nrow(des_checks(m)), 0L)
  m$reactions$expression[4] <- "cost_check + get_event(\"nope\")"
  expect_des_check(m, "Reactions", "unknown event 'nope'")
})

test_that("reactions are checked", {
  base <- pex_test_des()
  m <- base
  m$reactions$event[4] <- "nope"
  expect_des_check(m, "Reactions", "event 'nope'")
  m <- base
  m$reactions$strategy[5] <- "C"
  expect_des_check(m, "Reactions", "strategy 'C'")
  m <- base
  m$reactions$action[4] <- "jump"
  expect_des_check(m, "Reactions", "action")
  m <- base
  m$reactions$target[4] <- "cost_on"
  expect_des_check(m, "Reactions", "patient")
  m <- base
  m$reactions$target[6] <- "c_on"
  expect_des_check(m, "Reactions", "event")
  m <- base
  m$reactions$target[11] <- "death"
  expect_des_check(m, "Reactions", "target")
  m <- base
  m$reactions$expression[7] <- "1"
  expect_des_check(m, "Reactions", "formula")
  m <- base
  m$reactions$action[1] <- "change_time"
  expect_des_check(m, "Reactions", "at the start")
  m <- base
  m$reactions$expression[4] <- ""
  expect_des_check(m, "Reactions", "formula")
  m <- base
  m$reactions$condition[8] <- "time >"
  expect_des_check(m, "Reactions", "cannot be read")
})

test_that("a formula that compares strategy with text that is not a strategy is an error", {
  m <- pex_test_des()
  m$items$expression[1] <- "if (strategy == \"C\") 2 * cost_on else cost_on"
  expect_des_check(m, "Items", "strategy is compared with 'C', which is not a strategy")
  m <- pex_test_des()
  m$reactions$condition[8] <- "strategy %in% c(\"A\", \"b\")"
  expect_des_check(m, "Reactions", "'b', which is not a strategy")
  m <- pex_test_des()
  m$reactions$expression[4] <- "ifelse(\"B\" != strategy, cost_check, 0)"
  m$reactions$condition[8] <- "strategy %in% c(\"A\", \"B\") && strategy == 'A'"
  expect_identical(nrow(des_checks(m)), 0L)
})

test_that("outcomes are checked", {
  base <- pex_test_des()
  m <- base
  m$outcomes$variable[1] <- "nope"
  expect_des_check(m, "Outcomes", "not an item")
  m <- base
  m$items$level[2] <- "run"
  expect_des_check(m, "Outcomes", "patient")
  m <- base
  m$outcomes <- rbind(m$outcomes, m$outcomes[1, ])
  expect_des_check(m, "Outcomes", "more than once")
  m <- base
  m$outcomes$kind[1] <- "money"
  expect_des_check(m, "Outcomes", "kind")
  m <- base
  m$outcomes <- m$outcomes[1:2, ]
  expect_des_check(m, "Outcomes", "QALY", severity = "warning")
})

test_that("simulation settings are checked", {
  for (n in c(0, 1.5, 2e6)) {
    m <- pex_test_des()
    m$settings$patients <- n
    expect_des_check(m, "Settings", "patients")
  }
  m <- pex_test_des()
  m$settings$simulation_seed <- 0
  expect_des_check(m, "Settings", "seed")
  m <- pex_test_des()
  m$settings$patients <- 1e6
  m$settings$simulation_seed <- 3e9
  expect_des_check(m, "Settings", "seed")
})

test_that("a simulation's seed can be any whole number up to R's largest integer", {
  m <- pex_test_des()
  m$settings$patients <- 1000L
  m$settings$simulation_seed <- .Machine$integer.max
  expect_identical(nrow(des_checks(m)), 0L)
  m$settings$simulation_seed <- .Machine$integer.max + 1
  expect_des_check(m, "Settings", "2,147,483,647")
  s <- pex_test_des()
  s$settings$simulation_seed <- .Machine$integer.max
  expect_s3_class(pex_replicate(s, n = 2), "pex_replicate")
})

test_that("built-in names become WARDEN's", {
  e <- .pex_des_rename(quote(if (strategy == "A") time + previous_time * patient /
                               patients + run else draw_tte(1, seed = patient)))
  expect_identical(e, quote(if (arm == "A") curtime + prevtime * pat_i / npats +
                              simulation else draw_tte(1, seed = pat_i)))
  expect_true(is.function(.pex_warden()$run_sim))
})

test_that("the web version stops at the simulation engine, naming no package", {
  old <- options(pexeasy.web = TRUE)
  on.exit(options(old))
  expect_error(.pex_warden(), .pex_des_web_refusal, fixed = TRUE)
  expect_no_match(.pex_des_web_refusal, "WARDEN|install.packages", fixed = FALSE)
})

test_that("a simulation with fixed times gives the totals worked out by hand", {
  res <- pex_run(pex_test_des())
  expect_identical(res$summary$strategy, c("A", "B"))
  expect_equal(res$summary$cost_undisc, c(450, 650))
  expect_equal(res$summary$cost, c(450, 650))
  expect_equal(res$summary$qaly_undisc, c(4, 3))
  expect_equal(res$summary$ly_undisc, c(4, 3))
  cc <- res$costs_by_category
  expect_equal(cc$cost[cc$category == "c_on"], c(400, 600))
  expect_equal(cc$cost[cc$category == "c_inst"], c(50, 50))
  ev <- res$events
  expect_equal(ev$per_patient[ev$strategy == "A"], c(1, 0, 1))
  expect_equal(ev$per_patient[ev$strategy == "B"], c(1, 1, 1))
  expect_identical(ev$event[ev$strategy == "A"], c("check", "check2", "death"))
  expect_true(any(grepl("first event", res$checks$message)))
  expect_null(res$trace)
  back <- pex_run(pex_test_des(accumulate = "backward"))
  expect_equal(back$summary$cost_undisc, c(550, 850))
  expect_equal(back$summary$qaly_undisc, c(5, 4))
  expect_equal(back$summary$ly_undisc, c(5, 4))
  expect_false(any(grepl("first event", back$checks$message)))
  d <- pex_run(pex_test_des(discount = 0.035))
  rho <- log(1.035)
  ong <- \(v, t1, t2) v * (exp(-rho * t1) - exp(-rho * t2)) / rho
  expect_equal(d$summary$cost, c(ong(100, 1, 5), ong(200, 1, 4)) + 50 / 1.035)
  expect_equal(d$summary$qaly, c(ong(1, 1, 5), ong(1, 1, 4)))
  expect_equal(d$summary$cost_undisc, c(450, 650))
})

test_that("each year of a simulation with fixed times holds what happens in it", {
  res <- pex_run(pex_test_des())
  a <- res$cycles$A
  expect_identical(names(a), c("cycle", "time", "cost", "qaly", "ly", "cost_disc",
                               "qaly_disc", "ly_disc"))
  expect_equal(a$cycle, 1:6)
  expect_equal(a$time, 0:5)
  expect_equal(a$cost, c(0, 150, 100, 100, 100, 0))
  expect_equal(a$ly, c(0, 1, 1, 1, 1, 0))
  expect_equal(res$cycles$B$cost, c(0, 250, 200, 200, 0, 0))
  expect_equal(res$cycles$B$qaly, c(0, 1, 1, 1, 0, 0))
  cc <- res$cycles_by_category
  expect_identical(names(cc), c("strategy", "category", "cycle", "time", "cost", "cost_disc"))
  expect_equal(cc$cost[cc$strategy == "B" & cc$category == "c_inst"], c(0, 50, 0, 0, 0, 0))
  expect_equal(cc$cost[cc$strategy == "B" & cc$category == "c_on"], c(0, 200, 200, 200, 0, 0))
  back <- pex_run(pex_test_des(accumulate = "backward"))
  expect_equal(back$cycles$A$cost, c(100, 150, 100, 100, 100, 0))
  expect_equal(back$cycles$B$ly, c(1, 1, 1, 1, 0, 0))
  d <- pex_run(pex_test_des(discount = 0.035))
  rho <- log(1.035)
  ong <- \(v, t1, t2) v * (exp(-rho * t1) - exp(-rho * t2)) / rho
  expect_equal(d$cycles$A$cost_disc, c(0, ong(100, 1, 2) + 50 / 1.035, ong(100, 2, 3),
                                       ong(100, 3, 4), ong(100, 4, 5), 0))
  expect_equal(d$cycles$B$qaly_disc, c(0, ong(1, 1, 2), ong(1, 2, 3), ong(1, 3, 4), 0, 0))
  expect_equal(d$cycles$A$cost, a$cost)
  sv <- res$survival
  expect_identical(names(sv), c("strategy", "time", "alive"))
  expect_identical(sv$strategy, c("A", "A", "B", "B"))
  expect_equal(sv$time, c(0, 5, 0, 4))
  expect_equal(sv$alive, c(1, 0, 1, 0))
})

# pex_test_des() with an item that holds the health state (D176), set at the
# events, and a cost at death.
state_des <- function(accumulate = "forward") {
  m <- pex_test_des(accumulate)
  st <- m$items[1L, ]
  st$name <- "st"
  st$expression <- "\"well\""
  m$items <- rbind(m$items, st)
  m$reactions$expression[m$reactions$event == "death" & m$reactions$target == "c_inst"] <- "30"
  rx <- m$reactions[m$reactions$event %in% c("check", "death") & m$reactions$target == "c_inst", ]
  rx$target <- "st"
  rx$expression <- c("\"sick\"", "\"dead\"")
  m$reactions <- rbind(m$reactions, rx)
  m$settings$state_item <- "st"
  m
}

test_that("a simulation's results split by the item that holds the health state", {
  res <- pex_run(state_des())
  bs <- res$by_state
  expect_identical(names(bs), c("strategy", "state", "ly", "qaly", "cost", "ly_undisc",
                                "qaly_undisc", "cost_undisc"))
  expect_identical(bs$strategy, c("A", "A", "B", "B"))
  expect_identical(bs$state, c("sick", "dead", "sick", "dead"))
  expect_equal(bs$ly, c(4, 0, 3, 0))
  expect_equal(bs$qaly, c(4, 0, 3, 0))
  expect_equal(bs$cost, c(450, 30, 650, 30))
  tab <- pex_by_state(res, "cost")
  expect_identical(tab$state, c("sick", "dead", "Total"))
  expect_equal(tab$A, c(450, 30, 480))
  back <- pex_run(state_des("backward"))
  expect_equal(back$by_state$ly, c(5, 0, 4, 0))
  disc <- state_des()
  disc$settings$discount_costs <- disc$settings$discount_effects <- 0.035
  cols <- c("ly", "qaly", "cost", "ly_undisc", "qaly_undisc", "cost_undisc")
  for (r in list(res, back, pex_run(disc))) {
    tot <- rowsum(as.matrix(r$by_state[cols]), r$by_state$strategy)
    expect_equal(unname(tot[r$summary$strategy, ]), unname(as.matrix(r$summary[cols])))
  }
  expect_null(pex_run(pex_test_des())$by_state)
  expect_error(pex_by_state(pex_run(pex_test_des())), "state_item")
  expect_match(pex_report(state_des()), "<h3>Results by health state</h3>", fixed = TRUE)
  expect_match(pex_methods(state_des()), "split each patient's life years", fixed = TRUE)
})

test_that("the item that holds the health state is checked", {
  expect_identical(pex_settings()$state_item, NA_character_)
  expect_identical(pex_settings(state_item = "")$state_item, NA_character_)
  expect_error(pex_settings(state_item = 1), "state_item")
  expect_error(pex_settings(state_item = c("a", "b")), "state_item")
  m <- state_des()
  expect_identical(pex_from_json(pex_to_json(m))$settings$state_item, "st")
  m$settings$state_item <- "c_on"
  expect_des_check(m, "Settings", "'c_on' is an outcome")
  m$settings$state_item <- "nothing"
  expect_des_check(m, "Settings", "'nothing' is not an item of each patient")
  m <- state_des()
  m$items$level[m$items$name == "st"] <- "run"
  expect_des_check(m, "Settings", "'st' is not an item of each patient")
  prep <- list(state_item = "st", strategies = "A", patients = 1L, backward = FALSE,
               outcomes = data.frame(variable = character(0), kind = character(0),
                                     accrual = character(0)))
  md <- data.frame(arm = "A", pat_id = 1, lys = rep(1, 60), lys_undisc = 1, st = 1:60)
  expect_match(.pex_des_by_state(prep, md), "takes 60 values", fixed = TRUE)
  md$st[2] <- NA
  expect_match(.pex_des_by_state(prep, md), "must be one number", fixed = TRUE)
  expect_null(.pex_des_by_state(modifyList(prep, list(state_item = NA_character_)), md))
})

test_that("a simulation's trace counts its patients in each health state over time", {
  res <- pex_run(state_des())
  tr <- res$state_trace
  expect_equal(range(tr$time), c(0, 4.99))
  expect_identical(colnames(tr$shares$B), c("sick", "dead"))
  expect_true(all(tr$shares$A[, "sick"] == 1))
  expect_equal(tr$shares$B[, "dead"], as.numeric(tr$time >= 4))
  m <- state_des()
  m$reactions <- m$reactions[m$reactions$expression != "\"dead\"", ]
  tr <- pex_run(m)$state_trace
  expect_identical(colnames(tr$shares$B), c("sick", "Dead"))
  expect_equal(tr$shares$B[, "Dead"], as.numeric(tr$time >= 4))
  expect_equal(unname(rowSums(tr$shares$A)), rep(1, length(tr$time)))
  expect_null(pex_run(pex_test_des())$state_trace)
  grDevices::pdf(NULL)
  on.exit(grDevices::dev.off())
  expect_identical(pex_plot_trace(res, "B"), res$state_trace$shares["B"])
  expect_match(pex_report(state_des()), "<h3>Patients in each health state</h3>", fixed = TRUE)
})

test_that("a run works when its caller holds WARDEN's reserved names", {
  f <- function() {
    i <- 1
    npats <- 2
    arm <- "x"
    pex_run(pex_test_des())
  }
  expect_equal(f()$summary$cost, c(450, 650))
})

test_that("example_ssd's results are reproduced exactly", {
  m <- ssd_patients(200L)
  res <- pex_run(m)
  ref <- pex_ssd_vignette(200L)
  expect_identical(res$summary$strategy, c("int", "noint"))
  expect_identical(res$summary$cost, unname(ref$total_costs))
  expect_identical(res$summary$qaly, unname(ref$total_qalys))
  expect_identical(res$summary$ly, unname(ref$total_lys))
  expect_identical(res$summary$cost_undisc, unname(ref$total_costs_undisc))
  expect_identical(res$summary$qaly_undisc, unname(ref$total_qalys_undisc))
  expect_identical(res$summary$ly_undisc, unname(ref$total_lys_undisc))
  o <- res$outcomes
  expect_identical(o$value[o$variable == "c_default"], unname(ref$c_default))
  expect_identical(o$value_undisc[o$variable == "q_default"], unname(ref$q_default_undisc))
  n <- table(ref$merged_df$arm, ref$merged_df$evtname)
  ev <- res$events
  expect_equal(ev$per_patient[ev$strategy == "int" & ev$event == "sicker"],
               n["int", "sicker"] / 200)
})

test_that("Monte Carlo errors come from the patients' totals", {
  res <- pex_run(ssd_patients(200L))
  p <- res$patients
  ci <- p$cost[p$strategy == "int"]
  cn <- p$cost[p$strategy == "noint"]
  expect_equal(mean(ci), res$summary$cost[1])
  se <- res$mc_se
  expect_equal(se$se[se$strategy == "int" & se$measure == "cost"], sd(ci) / sqrt(200))
  expect_equal(se$se_difference[se$strategy == "int" & se$measure == "cost"],
               sd(ci - cn) / sqrt(200))
  expect_true(is.na(se$se_difference[se$strategy == "noint" & se$measure == "cost"]))
  expect_output(print(summary(res)), "Monte Carlo")
})

test_that("one-way runs and scenarios simulate the vignette's patients", {
  m <- ssd_patients(100L)
  keep <- m$parameters$name == "HR_int"
  m$parameters$dsa_low[!keep] <- NA
  m$parameters$dsa_high[!keep] <- NA
  d <- pex_run_dsa(m)
  low <- d$runs[d$runs$bound == "low", ]
  ref <- pex_ssd_vignette(100L, list(HR_int = 0.5))
  expect_identical(low$cost, unname(ref$total_costs))
  expect_identical(low$qaly, unname(ref$total_qalys))
  sc <- pex_run_scenarios(m, "scenario_1")
  ref1 <- pex_ssd_vignette(100L, list(util.sick = 0.6, util.sicker = 0.3, cost.sick = 1000,
                                      cost.sicker = 5000, cost.int = 800,
                                      coef_noint = log(0.1), coef_death = log(0.03),
                                      HR_int = 0.5))
  r1 <- sc$runs[sc$runs$scenario == "scenario_1", ]
  expect_identical(r1$cost, unname(ref1$total_costs))
  expect_identical(r1$qaly, unname(ref1$total_qalys))
})

test_that("as.data.frame of a simulation's PSA has a row per sample", {
  psa <- pex_run_psa(ssd_patients(50L), n_sim = 2, seed = 3)
  d <- as.data.frame(psa)
  expect_identical(nrow(d), 2L)
  expect_identical(d[[paste0("QALYs (", psa$strategies[2], ")")]], unname(psa$qaly[, 2]))
})

test_that("a simulation's PSA gives each sample its own patients", {
  m <- ssd_patients(50L)
  psa <- pex_run_psa(m, n_sim = 3, seed = 7)
  expect_identical(dim(psa$cost), c(3L, 2L))
  expect_identical(psa$params, pex_sample_parameters(m, 3, 7))
  expect_identical(pex_run_psa(m, n_sim = 3, seed = 7)$cost, psa$cost)
  one <- function(k) {
    x <- m
    x$parameters$value <- unname(psa$params[k, x$parameters$name])
    pex_run(x)$summary$cost
  }
  expect_identical(unname(psa$cost[1, ]), one(1))
  expect_false(identical(unname(psa$cost[2, ]), one(2)))
})

test_that("the PSA of a simulation's scenario is the PSA of the scenario's model", {
  m <- ssd_patients(40L)
  psa <- pex_run_psa(m, n_sim = 3, seed = 5, scenario = "scenario_1")
  ref <- pex_run_psa(pex_apply_scenario(m, "scenario_1"), n_sim = 3, seed = 5)
  for (f in c("params", "cost", "qaly", "ly", "cost_undisc", "qaly_undisc", "ly_undisc")) {
    expect_identical(psa[[f]], ref[[f]])
  }
  expect_identical(psa$scenario, "scenario_1")
  expect_false(identical(psa$cost, pex_run_psa(m, n_sim = 3, seed = 5)$cost))
})

test_that("simulated times to death agree with an exponential curve", {
  m <- pex_model(
    type = "des",
    settings = pex_settings(discount_costs = 0, discount_effects = 0.035, patients = 4000L),
    strategies = "All",
    parameters = data.frame(name = "rate", value = 0.2),
    items = data.frame(name = c("q", "c"), level = "patient_strategy",
                       expression = c("1", "0")),
    events = data.frame(name = c("start", "death")),
    reactions = data.frame(event = c("", "", "death"),
                           action = c("schedule", "schedule", "end"),
                           target = c("start", "death", ""),
                           expression = c("0", "rexp(1, rate)", "")),
    outcomes = data.frame(variable = c("q", "c"), kind = c("qaly", "cost")))
  res <- pex_run(m)
  se <- res$mc_se
  expect_lt(abs(res$summary$ly_undisc - 1 / 0.2),
            3 * sd(res$patients$ly_undisc) / sqrt(4000))
  expect_lt(abs(res$summary$qaly - 1 / (0.2 + log(1.035))),
            3 * se$se[se$measure == "qaly"])
})

test_that("a simulation's yearly life years and survival follow an exponential time to death", {
  m <- pex_model(
    type = "des",
    settings = pex_settings(discount_costs = 0, discount_effects = 0.035, patients = 4000L),
    strategies = "All",
    parameters = data.frame(name = "rate", value = 0.2),
    items = data.frame(name = c("q", "c"), level = "patient_strategy",
                       expression = c("1", "0")),
    events = data.frame(name = c("start", "death")),
    reactions = data.frame(event = c("", "", "death"),
                           action = c("schedule", "schedule", "end"),
                           target = c("start", "death", ""),
                           expression = c("0", "rexp(1, rate)", "")),
    outcomes = data.frame(variable = c("q", "c"), kind = c("qaly", "cost")))
  res <- pex_run(m)
  y <- res$cycles$All
  k <- 1:10
  expected <- (exp(-0.2 * (k - 1)) - exp(-0.2 * k)) / 0.2
  expect_true(all(abs(y$ly[k] - expected) < 3 * 0.5 / sqrt(4000)))
  expect_equal(sum(y$ly_disc), res$summary$ly)
  sv <- res$survival
  at <- function(t) sv$alive[findInterval(t, sv$time)]
  for (t in c(1, 3, 10)) {
    p <- exp(-0.2 * t)
    expect_lt(abs(at(t) - p), 3 * sqrt(p * (1 - p) / 4000))
  }
  expect_equal(sum(sv$alive[-nrow(sv)] * diff(sv$time)), res$summary$ly_undisc)
  expect_equal(sv$alive[nrow(sv)], 0)
  expect_true(all(diff(sv$alive) < 0))
})

test_that("the years of a simulation add up to its totals and agree with WARDEN's timed outputs", {
  for (ex in c("ebc_sim", "cycles_sim", "no_cycles_sim")) {
    m <- pex_example(ex)
    m$settings$patients <- 300L
    res <- pex_run(m)
    prep <- .pex_prepare(m)
    args <- .pex_des_args(prep, rbind(.pex_base_values(m)), ipd = 1L)
    args$timed_freq <- 1
    sim <- .pex_des_call(args)$result[[1]][[1]]
    md <- as.data.frame(sim$merged_df)
    timed <- sim$timed_outputs
    tp <- timed$timepoints
    whole <- tp[tp >= 1 & tp == round(tp)]
    oc <- m$outcomes
    for (s in m$strategies$name) {
      y <- res$cycles[[s]]
      total <- res$summary[res$summary$strategy == s, ]
      expect_equal(sum(y$cost_disc), total$cost, tolerance = 1e-12)
      expect_equal(sum(y$qaly), total$qaly_undisc, tolerance = 1e-12)
      expect_equal(sum(y$ly_disc), total$ly, tolerance = 1e-12)
      # WARDEN counts a value at an event at exactly time k by time k;
      # PExEasy counts it in year k + 1.
      at_k <- function(kind, suffix) {
        cols <- paste0(oc$variable[oc$kind == kind & oc$accrual == "instant"], suffix,
                       recycle0 = TRUE)
        vapply(whole, \(k) sum(md[md$arm == s & md$evttime == k, cols, drop = FALSE]), 0) / 300
      }
      theirs <- function(name) timed[[name]][[s]][match(whole, tp)]
      expect_equal(cumsum(y$cost)[whole] + at_k("cost", "_undisc"), theirs("total_costs_undisc"),
                   tolerance = 1e-12)
      expect_equal(cumsum(y$cost_disc)[whole] + at_k("cost", ""), theirs("total_costs"),
                   tolerance = 1e-12)
      expect_equal(cumsum(y$qaly_disc)[whole] + at_k("qaly", ""), theirs("total_qalys"),
                   tolerance = 1e-12)
      expect_equal(cumsum(y$ly)[whole], theirs("total_lys_undisc"), tolerance = 1e-12)
    }
  }
})

test_that("a simulation's survival summary gives its step curve's median and area", {
  sv <- pex_survival_summary(pex_run(pex_test_des()))
  expect_identical(sv$curve, rep("Alive (overall survival)", 2L))
  expect_identical(sv$strategy, c("A", "B"))
  expect_equal(sv$median, c(5, 4))
  expect_equal(sv$mean, c(5, 4))
  expect_identical(sv$at_end, c(NA_real_, NA_real_))
  res <- pex_run(ssd_patients(200L))
  sv <- pex_survival_summary(res)
  expect_equal(sv$mean, res$summary$ly_undisc)
  p <- res$patients
  for (s in sv$strategy) {
    expect_equal(sv$median[sv$strategy == s],
                 unname(stats::quantile(p$ly_undisc[p$strategy == s], 0.5, type = 1)))
  }
  expect_false(any(grepl("At the end", names(.pex_survival_table(sv)), fixed = TRUE)))
})

test_that("a simulation's results by time horizon are the running totals of its years", {
  res <- pex_run(pex_test_des())
  h <- pex_horizon(res)
  expect_equal(h$years, rep(1:6, 2L))
  expect_equal(h$cycle, rep(1:6, 2L))
  expect_equal(h$cost[h$strategy == "A"], cumsum(c(0, 150, 100, 100, 100, 0)))
  expect_equal(h$cost[h$strategy == "B"], cumsum(c(0, 250, 200, 200, 0, 0)))
  last <- h[h$years == 6, ]
  expect_equal(last$cost, res$summary$cost)
  expect_equal(last$qaly, res$summary$qaly)
  expect_equal(last$ly, res$summary$ly)
  expect_equal(last$inc_cost, c(0, 200))
})

test_that("a simulation's survival is compared with observed survival on its step curve", {
  m <- pex_add_observed(pex_test_des(), data.frame(
    strategy = c("A", "A", "A", "B", "B"), curve = "Alive (overall survival)",
    time = c(2, 5, 6, 3.9, 4), survival = c(0.9, 0.2, 0.5, 0.7, 0.1)))
  expect_false(any(des_checks(m, "warning")$section == "Observed survival"))
  cmp <- pex_compare_observed(pex_run(m))
  expect_identical(cmp$strategy, c("A", "B"))
  expect_identical(cmp$points, c(2L, 2L))
  expect_equal(cmp$last_time, c(6, 4))
  expect_equal(cmp$largest_difference, c(-0.2, 0.3))
  expect_equal(cmp$at_time, c(5, 3.9))
})

test_that("a simulation checks its observed survival and its budget table", {
  m <- pex_add_observed(pex_test_des(), data.frame(strategy = "A", curve = "Sick", time = 1,
                                                   survival = 0.9))
  expect_des_check(m, "Observed survival", "a simulation has overall survival only",
                   "warning")
  m <- pex_add_budget(pex_test_des(), data.frame(year = c(1, 8), strategy = c("C", "A"),
                                                 current = 1, new = 1))
  expect_des_check(m, "Budget table", "'C' is not a strategy of the model", "warning")
  expect_false(any(grepl("longer than", des_checks(m, "warning")$message, fixed = TRUE)))
})

test_that("a simulation's budget impact takes its patients' costs in each year", {
  b <- data.frame(year = rep(1:2, each = 2), strategy = c("A", "B"),
                  current = c(10, 0, 10, 0), new = c(4, 6, 4, 6))
  res <- pex_run(pex_add_budget(pex_test_des(), b))
  bia <- pex_budget_impact(res)
  expect_equal(bia$years$cost_current, c(0, 1500))
  expect_equal(bia$years$cost_new, c(0, 2100))
  expect_equal(bia$years$impact, c(0, 600))
  expect_identical(attr(bia, "categories"), c("c_on", "c_inst"))
  pp <- bia$per_person
  expect_equal(pp$cost[pp$strategy == "B"], c(0, 250))
  long <- pex_budget_impact(res, budget = rbind(b, data.frame(year = 8, strategy = "A",
                                                              current = 0, new = 0)))
  expect_equal(long$per_person$cost[long$per_person$strategy == "A"],
               c(0, 150, 100, 100, 100, 0, 0, 0))
  expect_equal(long$years$cost_current, c(0, 1500, 2500, 2000, 2000, 1000, 0, 0))
  on <- pex_budget_impact(res, categories = "c_on")
  expect_equal(on$years$cost_current, c(0, 1000))
  expect_error(pex_budget_impact(res, categories = "drug"),
               "'drug' is not a cost outcome of the simulation", fixed = TRUE)
  m <- ssd_patients(20L)
  expect_error(pex_budget_impact(pex_run_psa(m, n_sim = 2, seed = 3)),
               "comes from its base case (pex_run()): its PSA keeps no yearly costs",
               fixed = TRUE)
  expect_error(pex_budget_impact(pex_run_scenarios(m, "scenario_1")),
               "pex_budget_impact(pex_run(pex_apply_scenario(model, scenario)))", fixed = TRUE)
})

test_that("pex_plot_survival draws a simulation's step curves with observed points", {
  m <- pex_add_observed(pex_test_des(), data.frame(strategy = "B", curve =
                                                     "Alive (overall survival)",
                                                   time = 2, survival = 0.8))
  res <- pex_run(m)
  grDevices::pdf(NULL)
  on.exit(grDevices::dev.off(), add = TRUE)
  curves <- pex_plot_survival(res)
  expect_named(curves, c("A", "B"))
  expect_equal(curves$B$time, c(0, 4))
  expect_equal(curves$B[["Alive (overall survival)"]], c(1, 0))
})

test_that("analyses that need cycles refuse simulations", {
  m <- pex_test_des()
  res <- pex_run(m)
  calls <- list(\() pex_by_state(res), \() pex_plot_trace(res))
  for (f in calls) expect_error(f(), "not available for patient-level simulations")
})

test_that("a simulation's threshold analysis runs the same patients at every value", {
  m <- ssd_patients(100L)
  inmb <- function(model) {
    s <- pex_run(model)$summary
    model$settings$wtp * (s$qaly[s$strategy == "int"] - s$qaly[s$strategy == "noint"]) -
      (s$cost[s$strategy == "int"] - s$cost[s$strategy == "noint"])
  }
  th <- pex_threshold(m, "cost.int", "int", range = c(500, 4500), n = 5)
  expect_equal(th$base$inmb, inmb(m))
  f <- th$curve$inmb
  expect_lt(max(abs(diff(f, differences = 2))), 1e-9 * max(abs(f)))
  expect_length(th$thresholds, 1L)
  expect_lt(abs(th$thresholds - (500 - f[1] * 4000 / (f[5] - f[1]))), 1e-6 * 4000)
  m$parameters$value[m$parameters$name == "cost.int"] <- 1500
  expect_equal(f[2], inmb(m))
  expect_output(print(th), "Every run simulated the same 100 patients", fixed = TRUE)
})

test_that("a simulation's two-way analysis runs the same patients at every combination", {
  m <- ssd_patients(100L)
  tw <- pex_twoway(m, "cost.int", "HR_int", x_range = c(500, 4500), y_range = c(0.5, 0.9),
                   n = 3)
  s <- pex_run(m)$summary
  expect_identical(tw$base$optimal, s$strategy[which.max(m$settings$wtp * s$qaly - s$cost)])
  m$parameters$value[match(c("cost.int", "HR_int"), m$parameters$name)] <- c(4500, 0.9)
  s <- pex_run(m)$summary
  expect_equal(unlist(tw$grid[9L, c("x", "y")]), c(x = 4500, y = 0.9))
  expect_equal(unname(tw$cost[9L, s$strategy]), s$cost)
  expect_equal(unname(tw$qaly[9L, s$strategy]), s$qaly)
  expect_output(print(tw), "the edges between the strategies would move", fixed = TRUE)
})

test_that("a simulation survives JSON and gives an R script", {
  m <- pex_example("ssd_sim")
  expect_identical(pex_from_json(pex_to_json(m)), m)
  m$settings$patients <- 100L
  script <- pex_to_r_script(m)
  expect_match(script, "library(PExEasy)", fixed = TRUE)
  lines <- strsplit(script, "\n", fixed = TRUE)[[1]]
  env <- new.env(parent = globalenv())
  utils::capture.output(suppressMessages(
    eval(parse(text = lines[!grepl("^library\\(PExEasy\\)", lines)]), envir = env)),
    type = "message")
  expect_identical(unname(env$results[[1]][[1]]$total_costs), pex_run(m)$summary$cost)
})

test_that("the R script says that WARDEN from CRAN draws other random numbers", {
  head <- strsplit(pex_to_r_script(pex_test_des()), "\n", fixed = TRUE)[[1]][1:8]
  expect_true(any(grepl("library(PExEasy)", head, fixed = TRUE)))
  expect_true(any(grepl("installed from CRAN draws other numbers", head, fixed = TRUE)))
})

test_that("the R script names the largest seed that WARDEN from CRAN takes", {
  m <- pex_test_des()
  m$settings$patients <- 1000L
  m$settings$simulation_seed <- 6135L
  expect_no_match(pex_to_r_script(m), "refuses this seed")
  m$settings$simulation_seed <- 6136L
  expect_match(pex_to_r_script(m), "refuses this seed (6136) for 1,000 patients", fixed = TRUE)
  expect_match(pex_to_r_script(m), "seeds up to 6,135.", fixed = TRUE)
})

test_that("a simulation prints, reports and is described in fixed sentences", {
  m <- pex_test_des()
  expect_output(print(m), "patient-level simulation")
  s <- ssd_patients(50L)
  html <- pex_report(s)
  expect_match(html, "Monte Carlo")
  expect_match(html, "Reactions")
  md <- pex_methods(s)
  expect_match(md, "discrete event simulation")
  expect_match(md, "50 patients")
  expect_match(md, "WARDEN")
})

test_that("changes and the checklist know a simulation's sections", {
  a <- pex_test_des()
  b <- a
  b$reactions$expression[3] <- "6"
  b$items$expression[1] <- "cost_on * 2"
  ch <- pex_changes(a, b)
  expect_true(all(c("Reactions", "Items") %in% ch$section))
  cl <- pex_checklist(a)
  expect_true(all(c("Add a QALY outcome", "Add a cost outcome") %in% cl$item))
  expect_false("Give each alive state a utility" %in% cl$item)
})

test_that("the ssd_sim example holds example_ssd's inputs", {
  m <- pex_example("ssd_sim")
  expect_identical(m$type, "des")
  expect_identical(m$strategies$name, c("int", "noint"))
  expect_identical(m$settings$patients, 1000L)
  expect_identical(m$settings$comparator, "noint")
  expect_identical(m$parameters$value[m$parameters$name == "coef_noint"], log(0.2))
  expect_identical(nrow(des_checks(ssd_patients(20L))), 0L)
})

test_that("WARDEN's Markov article is reproduced exactly", {
  m <- pex_example("markov_sim")
  expect_identical(nrow(des_checks(m)), 0L)
  expect_identical(m$settings$patients, 1L)
  res <- pex_run(m)
  ref <- pex_markov_vignette()
  s <- res$summary
  expect_identical(s$strategy, c("int", "noint"))
  expect_identical(s$cost, unname(ref$total_costs[s$strategy]))
  expect_identical(s$qaly, unname(ref$total_qalys[s$strategy]))
  expect_identical(s$ly, unname(ref$total_lys[s$strategy]))
  expect_identical(s$cost_undisc, unname(ref$total_costs_undisc[s$strategy]))
  expect_identical(s$qaly_undisc, unname(ref$total_qalys_undisc[s$strategy]))
  p <- m$parameters
  expect_identical(p$dist[p$name == "util2"], "beta")
  expect_identical(p$se[p$name == "cost3"], 6000 / 5)
  expect_identical(p$dist[p$name %in% c("cost4", "max_n_cycles")], c("fixed", "fixed"))
})

test_that("WARDEN's inputs article is reproduced exactly, one-way runs and scenarios included", {
  m <- pex_example("ranges_sim")
  expect_identical(nrow(des_checks(m)), 0L)
  p <- m$parameters
  expect_identical(p$dist, c("normal", "beta", "gamma", "gamma", "fixed", "fixed", "fixed"))
  ref <- pex_inputs_vignette()[[1]]
  s <- pex_run(m)$summary
  expect_identical(s$cost, unname(ref$total_costs[s$strategy]))
  expect_identical(s$qaly, unname(ref$total_qalys[s$strategy]))
  runs <- pex_run_dsa(m)$runs
  ref_dsa <- pex_inputs_vignette(c("DSA_min", "DSA_max"))
  for (k in seq_along(ref_dsa)) {
    r <- runs[runs$parameter == p$name[(k - 1L) %% 7L + 1L] &
                runs$bound == if (k <= 7L) "low" else "high", ]
    expect_identical(r$cost, unname(ref_dsa[[k]]$total_costs[r$strategy]), info = k)
    expect_identical(r$qaly, unname(ref_dsa[[k]]$total_qalys[r$strategy]), info = k)
  }
  sc <- pex_run_scenarios(m)$runs
  ref_sc <- pex_inputs_vignette(c("scenario_1", "scenario_2"))
  for (k in 1:2) {
    r <- sc[sc$scenario == paste0("scenario_", k), ]
    expect_identical(r$cost, unname(ref_sc[[k]]$total_costs[r$strategy]), info = k)
    expect_identical(r$qaly, unname(ref_sc[[k]]$total_qalys[r$strategy]), info = k)
  }
})

test_that("random streams are checked", {
  m <- pex_test_des_stream()
  expect_identical(nrow(des_checks(m)), 0L)
  bad_item <- function(level = "patient", expression = "random_stream(5)", output = FALSE) {
    x <- pex_test_des_stream()
    x$items[1, c("level", "expression", "output")] <- list(level, expression, output)
    x
  }
  expect_des_check(bad_item(level = "run"), "Items", "random stream")
  expect_des_check(bad_item(expression = "random_stream(5) + 1"), "Items", "whole formula")
  expect_des_check(bad_item(output = TRUE), "Items", "random stream")
  x <- m
  x$reactions$expression[5] <- "cost_check + s"
  expect_des_check(x, "Reactions", "draw_n\\(s\\) or random_n\\(s\\)")
  x <- m
  x$reactions$expression[5] <- "random_n(c_on)"
  expect_des_check(x, "Reactions", "not a random stream")
  x <- m
  x$reactions$expression[5] <- "draw_n(s, 2)"
  expect_des_check(x, "Reactions", "name of a random stream")
  x <- m
  x$reactions$expression[5] <- "random_stream(3)"
  expect_des_check(x, "Reactions", "whole formula")
  x <- m
  x$reactions$action[5] <- "set"
  x$reactions$target[5] <- "s"
  expect_des_check(x, "Reactions", "random stream")
  x <- m
  x$reactions$target[4] <- "c_on"
  expect_des_check(x, "Reactions", "set_random_n")
  x <- m
  x$reactions$expression[4] <- ""
  expect_des_check(x, "Reactions", "formula")
  x <- m
  x$outcomes$variable[1] <- "s"
  expect_des_check(x, "Outcomes", "random stream")
  x <- m
  x$items$expression[2] <- "cost_on + draw_n(s)"
  expect_identical(nrow(des_checks(x)), 0L)
  x$items$level[1] <- "patient_strategy"
  x$items$level[2] <- "patient"
  expect_des_check(x, "Items", "unknown name 's'")
})

test_that("random streams become WARDEN's and a luck adjustment sets the last number", {
  expect_identical(.pex_des_rename(quote(draw_n(s) + random_n(s) * time)),
                   quote(s$draw_n() + s$random_n * curtime))
  res <- pex_run(pex_test_des_stream())
  expect_equal(res$summary$cost_undisc, c(451, 651))
  expect_equal(res$summary$qaly_undisc, c(4, 3))
})

test_that("WARDEN's random streams article is reproduced exactly, one-way runs and scenarios included", {
  m <- pex_example("ssd_streams_sim")
  expect_identical(nrow(des_checks(m)), 0L)
  expect_identical(m$settings$patients, 1000L)
  ref <- pex_stream_vignette()
  s <- pex_run(m)$summary
  expect_identical(s$strategy, c("int", "noint"))
  expect_identical(s$cost, unname(ref$total_costs[s$strategy]))
  expect_identical(s$qaly, unname(ref$total_qalys[s$strategy]))
  expect_identical(s$ly, unname(ref$total_lys[s$strategy]))
  m$settings$patients <- 100L
  keep <- m$parameters$name == "HR_int"
  m$parameters$dsa_low[!keep] <- NA
  m$parameters$dsa_high[!keep] <- NA
  low <- pex_run_dsa(m)$runs
  low <- low[low$bound == "low", ]
  ref_low <- pex_stream_vignette(100L, list(HR_int = 0.5))
  expect_identical(low$cost, unname(ref_low$total_costs[low$strategy]))
  expect_identical(low$qaly, unname(ref_low$total_qalys[low$strategy]))
  sc <- pex_run_scenarios(m, "scenario_2")$runs
  sc <- sc[sc$scenario == "scenario_2", ]
  ref2 <- pex_stream_vignette(100L, list(util.sick = 0.9, util.sicker = 0.7, cost.sick = 5000,
                                          cost.sicker = 9000, cost.int = 2000,
                                          coef_noint = log(0.4), HR_int = 0.9))
  expect_identical(sc$cost, unname(ref2$total_costs[sc$strategy]))
  expect_identical(sc$qaly, unname(ref2$total_qalys[sc$strategy]))
  p <- m$parameters
  expect_identical(p$se[p$name == "cost.sick"], 300)
  expect_identical(p$dist[p$name == "HR_int"], "lognormal")
})

test_that("a model with random streams survives JSON, reports its actions and gives an R script", {
  m <- pex_example("ssd_streams_sim")
  expect_identical(pex_from_json(pex_to_json(m)), m)
  expect_match(pex_report(pex_test_des_stream()), "Set the last number drawn")
  m$settings$patients <- 50L
  script <- pex_to_r_script(m)
  expect_match(script, "rnd_stream_b$random_n <- ", fixed = TRUE)
  lines <- strsplit(script, "\n", fixed = TRUE)[[1]]
  env <- new.env(parent = globalenv())
  utils::capture.output(suppressMessages(
    eval(parse(text = lines[!grepl("^library\\(PExEasy\\)", lines)]), envir = env)),
    type = "message")
  expect_equal(unname(env$results[[1]][[1]]$total_costs), pex_run(m)$summary$cost,
               tolerance = 1e-12)
})

test_that("a start row sees the events every strategy it is for has scheduled above it", {
  m <- pex_test_des()
  r <- m$reactions
  r <- rbind(r[1:2, ], r[2:nrow(r), ])
  r$strategy[2:3] <- c("A", "B")
  r$expression[4] <- "check2 + 2"
  rownames(r) <- NULL
  m$reactions <- r
  expect_identical(nrow(des_checks(m)), 0L)
  expect_equal(pex_run(m)$summary$cost_undisc, c(450, 650))
  one <- m
  one$reactions <- one$reactions[-3, ]
  expect_des_check(one, "Reactions", "unknown name 'check2'")
  b_only <- m
  b_only$reactions$strategy[4] <- "B"
  expect_identical(nrow(des_checks(b_only)), 0L)
})

test_that("WARDEN's early breast cancer article is reproduced exactly", {
  m <- pex_example("ebc_sim")
  expect_identical(nrow(des_checks(m)), 0L)
  expect_identical(m$settings$patients, 2000L)
  expect_identical(m$events$name[c(1, 12)], c("start", "second_line_mbc"))
  m$settings$patients <- 300L
  res <- pex_run(m)
  ref <- pex_ebc_vignette(300L)
  s <- res$summary
  expect_identical(s$strategy, c("int", "noint"))
  expect_identical(s$cost, unname(ref$total_costs[s$strategy]))
  expect_identical(s$qaly, unname(ref$total_qalys[s$strategy]))
  expect_identical(s$ly, unname(ref$total_lys[s$strategy]))
  expect_identical(s$cost_undisc, unname(ref$total_costs_undisc[s$strategy]))
  expect_identical(s$qaly_undisc, unname(ref$total_qalys_undisc[s$strategy]))
  expect_true(all(c("os.early", "os.mbc", "nat.os.s") %in% names(res$patients)))
  p <- m$parameters
  expect_identical(p$se[p$name == "cost.idfs.tx"], 8000)
  expect_identical(p$dist[p$name == "util.mbc.pps"], "normal")
})

test_that("outcomes counted per cycle are checked, saved and counted as WARDEN counts them", {
  m <- pex_test_des()
  it <- m$items
  it[4:5, ] <- it[3, ]
  it$name[4:5] <- c("c_cyc", "c_cyc_cycle_l")
  it$expression[4:5] <- c("10", "0.5")
  oc <- m$outcomes
  oc[4, ] <- oc[2, ]
  oc$variable[4] <- "c_cyc"
  oc$accrual[4] <- "cycle"
  rownames(it) <- rownames(oc) <- NULL
  m$items <- it
  m$outcomes <- oc
  expect_identical(nrow(des_checks(m)), 0L)
  expect_identical(pex_from_json(pex_to_json(m)), m)
  base <- pex_run(pex_test_des())$summary$cost_undisc
  expect_equal(pex_run(m)$summary$cost_undisc - base, c(90, 70))
  expect_match(pex_to_r_script(m), "c_cyc_cycle_starttime <- 0", fixed = TRUE)
  expect_match(pex_to_r_script(m), "cost_cycle_list", fixed = TRUE)
  add_item <- function(m, name, expression) {
    it <- m$items
    it[nrow(it) + 1L, ] <- it[3, ]
    it$name[nrow(it)] <- name
    it$expression[nrow(it)] <- expression
    m$items <- it
    m
  }
  limited <- add_item(m, "c_cyc_max_cycles", "3")
  expect_equal(pex_run(limited)$summary$cost_undisc - base, c(10, 10))
  expect_equal(pex_run(add_item(m, "c_cyc_max_cycles", "Inf"))$summary$cost_undisc - base,
               c(90, 70))
  later <- add_item(m, "c_cyc_cycle_starttime", "2")
  expect_equal(pex_run(later)$summary$cost_undisc - base, c(70, 50))
  bad <- m
  bad$items$expression[5] <- "0"
  expect_des_check(bad, "Outcomes", "cycle length")
  expect_des_check(add_item(m, "c_cyc_max_cycles", "2.5"), "Outcomes", "number of cycles")
  computed <- m
  computed$items$expression[5] <- "cost_on - 100"
  expect_des_check(computed, "Run", "cycle length")
  expect_error(pex_run(computed), "cycle length")
  bad <- m
  bad$outcomes$kind[4] <- "other"
  expect_des_check(bad, "Outcomes", "costs and QALYs")
  expect_des_check(add_item(m, "c_on_cycle_l", "1"), "Items", "reserved name")
})

test_that("qtimecov(), adj_val() and next_event_time() are checked and written for WARDEN", {
  expect_identical(
    deparse1(.pex_des_rename(quote(qtimecov(luck, r + floor(at), dist = "exp", dt = 1)))),
    "qtimecov(luck = luck, a_fun = function(.time) r + floor(.time), dist = \"exp\", dt = 1)$tte")
  expect_identical(
    deparse1(.pex_des_rename(quote(qtimecov(luck, a = at, b = 2, dist = "weibull")))),
    paste0("qtimecov(luck = luck, a_fun = function(.time) .time, b_fun = function(.time) 2, ",
           "dist = \"weibull\")$tte"))
  expect_identical(
    deparse1(.pex_des_rename(quote(adj_val(time, next_event_time(), 1, u[floor(at)],
                                           discount_effects)))),
    "adj_val(curtime, next_event()$time, by = 1, u[floor(.time)], discount = drq)")
  m <- pex_test_des()
  it <- m$items
  it[4:5, ] <- it[3, ]
  it$name[4:5] <- c("u", "w")
  it$expression[4:5] <- c("1 - seq(0, 0.5, by = 0.01)", "0")
  rownames(it) <- NULL
  m$items <- it
  r <- m$reactions
  r$expression[3] <- "qtimecov(0.4, 0.1 + 0.01 * floor(at), dist = \"exp\", dt = 1)"
  extra <- data.frame(event = "check", strategy = "", action = "set", target = "w",
                      expression = "adj_val(time, next_event_time(), 1, u[floor(at) + 1], discount_costs)",
                      condition = "")
  m$reactions <- rbind(r[1:3, ], extra, r[4:nrow(r), ])
  expect_identical(nrow(des_checks(m)), 0L)
  outside <- m
  outside$reactions$expression[4] <- "u[floor(at) + 1]"
  expect_des_check(outside, "Reactions", "unknown name 'at'")
  at_start <- m
  at_start$reactions$expression[3] <- "next_event_time() + 1"
  expect_des_check(at_start, "Reactions", "reactions to events")
  bad <- m
  bad$reactions$expression[3] <- "qtimecov(0.4, 0.1, dist = \"exponential\")"
  expect_des_check(bad, "Reactions", "dist")
  bad$reactions$expression[3] <- "qtimecov(0.4, 0.1, dist = \"weibull\")"
  expect_des_check(bad, "Reactions", "b")
  bad$reactions$expression[3] <- "qtimecov(0.4, rate = 0.1)"
  expect_des_check(bad, "Reactions", "qtimecov")
  named <- m
  named$items$name[4] <- "at"
  expect_des_check(named, "Items", "'at' is a reserved name")
})

test_that("adj_val()'s vectorised is checked and written for WARDEN with a check of its values", {
  e <- .pex_des_rename(quote(adj_val(time, next_event_time(), 1/12, u[floor(at) + 1],
                                     discount_effects, vectorized = TRUE)))
  expect_identical(e$vectorized_f, TRUE)
  expect_identical(e$discount, quote(drq))
  expect_null(.pex_des_rename(quote(adj_val(time, 1, 1, at)))$vectorized_f)
  expect_identical(.pex_des_rename(quote(adj_val(time, 1, 1, at, vectorized = FALSE)))$vectorized_f,
                   FALSE)
  u <- c(0.9, 0.8, 0.7, 0.6)
  run <- function(f) eval(.pex_des_rename(f), list(u = u), asNamespace("PExEasy"))
  expect_identical(run(quote(adj_val(0, 2.5, 1, u[floor(at) + 1], 0.03, vectorized = TRUE))),
                   run(quote(adj_val(0, 2.5, 1, u[floor(at) + 1], 0.03))))
  expect_identical(run(quote(adj_val(0, 2.5, 0.5, u[floor(at) + 1] * at, vectorized = TRUE))),
                   run(quote(adj_val(0, 2.5, 0.5, u[floor(at) + 1] * at))))
  expect_error(run(quote(adj_val(0, 2.5, 1, max(at), vectorized = TRUE))),
               "one value for each time")
  expect_error(run(quote(adj_val(0, 2.5, 1, max(at), 0.03, vectorized = TRUE))),
               "one value for each time")
  expect_error(run(quote(adj_val(0, 4.5, 1, u[floor(at) + 2], vectorized = TRUE))),
               "missing value")
  m <- pex_test_des()
  it <- m$items
  it[4, ] <- it[3, ]
  it$name[4] <- "u"
  it$expression[4] <- "1 - seq(0, 0.5, by = 0.01)"
  rownames(it) <- NULL
  m$items <- it
  extra <- data.frame(event = "check", strategy = "", action = "set", target = "q_on",
                      expression = paste("adj_val(time, next_event_time(), 0.25,",
                                         "u[floor(10 * at) + 1], discount_effects)"),
                      condition = "")
  r <- m$reactions
  m$reactions <- rbind(r[1:4, ], extra, r[5:nrow(r), ])
  rownames(m$reactions) <- NULL
  v <- m
  v$reactions$expression[5] <- sub("\\)$", ", vectorized = TRUE)", m$reactions$expression[5])
  expect_identical(nrow(des_checks(v)), 0L)
  expect_identical(pex_run(v)$summary, pex_run(m)$summary)
  expect_match(pex_to_r_script(v), "vectorized_f = TRUE", fixed = TRUE)
  for (bad in c("NA", "\"yes\"", "psa", "c(TRUE, FALSE)", "1")) {
    b <- m
    b$reactions$expression[5] <- sub("\\)$", paste0(", vectorized = ", bad, ")"),
                                     m$reactions$expression[5])
    expect_des_check(b, "Reactions", "adj_val\\(\\): vectorized must be TRUE or FALSE")
  }
  long <- v
  long$reactions$expression[5] <- paste("adj_val(time, next_event_time(), 0.25, max(at),",
                                        "discount_effects, vectorized = TRUE)")
  expect_error(pex_run(long), "one value for each time")
  missing <- v
  missing$reactions$expression[5] <- sub("floor(10 * at) + 1", "floor(10 * at) + 40",
                                         v$reactions$expression[5], fixed = TRUE)
  expect_error(pex_run(missing), "missing value")
})

test_that("adj_val()'s discount cannot be TRUE or FALSE", {
  m <- pex_test_des()
  m$reactions$expression[4] <- "adj_val(time, 1, 1, 50, TRUE)"
  expect_des_check(m, "Reactions", "adj_val\\(\\): discount must be a discount rate")
  m$reactions$expression[4] <- "adj_val(time, 1, 1, 50, discount = FALSE, vectorized = TRUE)"
  expect_des_check(m, "Reactions", "adj_val\\(\\): discount must be a discount rate")
  m$reactions$expression[4] <- "adj_val(time, 2, 1, 50, discount_costs, TRUE)"
  expect_identical(nrow(des_checks(m)), 0L)
  expect_match(pex_to_r_script(m), "vectorized_f = TRUE", fixed = TRUE)
  expect_false(grepl(".pex_", pex_to_r_script(pex_test_des()), fixed = TRUE))
})

test_that("WARDEN's article on avoiding cycles is reproduced exactly, with and without cycles", {
  for (cycles in c(TRUE, FALSE)) {
    m <- pex_example(if (cycles) "cycles_sim" else "no_cycles_sim")
    expect_identical(nrow(des_checks(m)), 0L)
    expect_identical(m$settings$patients, 5000L)
    m$settings$patients <- 300L
    res <- pex_run(m)
    ref <- pex_cycles_vignette(300L, cycles)
    s <- res$summary
    expect_identical(s$cost, unname(ref$total_costs[s$strategy]))
    expect_identical(s$qaly, unname(ref$total_qalys[s$strategy]))
    expect_identical(s$ly, unname(ref$total_lys[s$strategy]))
    expect_identical(s$cost_undisc, unname(ref$total_costs_undisc[s$strategy]))
    expect_identical(s$qaly_undisc, unname(ref$total_qalys_undisc[s$strategy]))
    expect_true(all(c("luck", "time_cov") %in% names(res$patients)))
  }
  expect_identical(pex_example("cycles_sim")$events$name, c("start", "annual", "death"))
  m <- pex_example("no_cycles_sim")
  expect_identical(m$outcomes$accrual[m$outcomes$variable == "cost_trt"], "cycle")
  expect_identical(m$items$expression[m$items$name == "cost_trt_max_cycles"], "5")
})

test_that("patient data are checked, saved and read for each simulated patient", {
  m <- pex_test_des()
  m$settings$patients <- 2L
  m$patient_data <- data.frame(patient = c(1, 2, 1, 2), variable = c("w", "w", "z", "z"),
                               value = c(10, 20, 1, 0))
  m <- pex_model(type = "des", settings = m$settings, strategies = m$strategies,
                 parameters = m$parameters, items = m$items, events = m$events,
                 reactions = m$reactions, outcomes = m$outcomes,
                 patient_data = m$patient_data)
  expect_named(m$patient_data, c("patient", "variable", "value"))
  it <- m$items
  it[4, ] <- it[3, ]
  it$name[4] <- "c_pd"
  it$level[4] <- "patient"
  it$expression[4] <- "patient_value(\"w\")"
  oc <- m$outcomes
  oc[4, ] <- oc[1, ]
  oc$variable[4] <- "c_pd"
  rownames(it) <- rownames(oc) <- NULL
  m$items <- it
  m$outcomes <- oc
  expect_identical(nrow(des_checks(m)), 0L)
  base <- pex_test_des()
  base$settings$patients <- 2L
  expect_equal(pex_run(m)$summary$cost_undisc - pex_run(base)$summary$cost_undisc,
               c(60, 45))
  expect_identical(pex_from_json(pex_to_json(m)), m)
  expect_identical(pex_from_link(pex_to_link(m, "https://example.org/app/")), m)
  expect_match(pex_to_r_script(m), "patient_data <- list(w = c(10, 20), z = c(1, 0))",
               fixed = TRUE)
  expect_identical(deparse1(.pex_des_rename(quote(patient_value("w") + 1))),
                   "patient_data[[\"w\"]][pat_i] + 1")
  late <- m
  late$reactions$expression[3] <- "5 + patient_value(\"z\")"
  expect_identical(nrow(des_checks(late)), 0L)
  expect_equal(pex_run(late)$summary$ly_undisc, c(4.5, 3))
  bad <- m
  bad$items$expression[4] <- "patient_value(\"v\")"
  expect_des_check(bad, "Items", "'v' is not a variable of the patient data")
  bad$items$expression[4] <- "patient_value(w)"
  expect_des_check(bad, "Items", "in quotes")
  bad <- m
  bad$items$level[4] <- "run"
  expect_des_check(bad, "Items", "patient_value\\(\\) cannot be used")
  bad <- m
  bad$patient_data <- m$patient_data[-2, ]
  expect_des_check(bad, "Patient data", "'w'")
  bad <- m
  bad$patient_data$patient[2] <- 1
  expect_des_check(bad, "Patient data", "'w'")
  bad <- m
  bad$patient_data$patient[1:2] <- c(1.5, 2)
  expect_des_check(bad, "Patient data", "whole number")
  bad <- m
  bad$patient_data$value[3] <- NA
  expect_des_check(bad, "Patient data", "number")
  bad <- m
  bad$settings$patients <- 3L
  expect_des_check(bad, "Patient data", "3 patients")
  bad <- m
  bad$items$name[4] <- "patient_data"
  expect_des_check(bad, "Items", "reserved name")
  markov <- pex_example("hiv")
  markov$patient_data <- m$patient_data
  expect_identical(nrow(des_checks(markov)), 0L)
})

# The rows that replicate_profiles() draws from data on `n` patients at the
# start of run `sim`, from the run's own substream of set.seed(seed)'s state, as
# run_sim() draws them; the session's random numbers are left as they were.
warden_rows <- function(sim, n, N, w = NULL, replace = TRUE, seed = 1L) {
  kind <- RNGkind()
  had <- exists(".Random.seed", envir = globalenv(), inherits = FALSE)
  old <- if (had) get(".Random.seed", envir = globalenv(), inherits = FALSE)
  on.exit({
    do.call(RNGkind, as.list(kind))
    if (had) assign(".Random.seed", old, envir = globalenv()) else rm(".Random.seed", envir = globalenv())
  })
  RNGkind("L'Ecuyer-CMRG")
  set.seed(seed)
  state <- get(".Random.seed", envir = globalenv())
  for (k in seq_len(sim)) state <- parallel::nextRNGSubStream(state)
  assign(".Random.seed", state, envir = globalenv())
  as.numeric(replicate_profiles(data.frame(row = seq_len(n)), N, w, replace))
}

# pex_test_des() with six patients drawn from the three of the patient data,
# whose `id` is kept for each patient and added to the ongoing cost.
drawn_des <- function(rows = "with_replacement", weight = "w") {
  m <- pex_test_des()
  m$settings$patients <- 6L
  m$settings$patient_rows <- rows
  m$settings$patient_weight <- weight
  m$patient_data <- data.frame(patient = rep(1:3, 2), variable = rep(c("id", "w"), each = 3),
                               value = c(1, 2, 3, 0, 1, 3))
  m$items <- rbind(m$items, data.frame(name = "pid", description = "", level = "patient",
                                       expression = "patient_value(\"id\")", output = TRUE))
  m$items$expression[m$items$name == "c_on"] <- "cost_on + patient_value(\"id\")"
  .pex_as_model(m)
}

test_that("simulated patients can be drawn from the patient data as WARDEN's replicate_profiles() draws them, in each run", {
  m <- drawn_des()
  expect_identical(nrow(des_checks(m)), 0L)
  res <- pex_run(m)
  p <- res$patients
  expect_identical(p$pid[p$strategy == "A"], warden_rows(1, 3, 6L, c(0, 1, 3)))
  expect_identical(p$pid[p$strategy == "B"], p$pid[p$strategy == "A"])
  expect_false(any(p$pid == 1))
  m$scenarios <- data.frame(scenario = "same", input = "cost_check", value = "50")
  sc <- pex_run_scenarios(m)$runs
  expect_identical(sc$cost[sc$scenario == "same"], res$summary$cost)
  psa <- pex_run_psa(m, n_sim = 3, seed = 1)
  for (k in 1:3) {
    ids <- warden_rows(k, 3, 6L, c(0, 1, 3))
    fixed <- m
    fixed$settings$patient_rows <- "in_order"
    fixed$patient_data <- data.frame(patient = rep(1:6, 2), variable = rep(c("id", "w"), each = 6),
                                     value = c(ids, c(0, 1, 3)[ids]))
    expect_identical(unname(psa$cost[k, ]), pex_run(fixed)$summary$cost, info = k)
  }
  set.seed(5)
  seed <- .Random.seed
  perm <- drawn_des("without_replacement", NA_character_)
  perm$settings$patients <- 3L
  p <- pex_run(perm)$patients
  expect_identical(p$pid[p$strategy == "A"], warden_rows(1, 3, 3L, NULL, FALSE))
  expect_identical(sort(p$pid[p$strategy == "A"]), c(1, 2, 3))
  expect_identical(.Random.seed, seed)
})

test_that("drawing the simulated patients from the patient data is checked", {
  expect_identical(pex_settings()$patient_rows, "in_order")
  expect_identical(pex_settings()$patient_weight, NA_character_)
  expect_error(pex_settings(patient_rows = "shuffled"), "patient_rows")
  expect_error(pex_settings(patient_weight = 1), "patient_weight")
  expect_error(pex_settings(patient_weight = c("a", "b")), "patient_weight")
  expect_des_check(drawn_des("in_order", NA_character_), "Patient data", "6 patients")
  m <- drawn_des()
  m$settings$patients <- 1000L
  expect_identical(nrow(des_checks(m)), 0L)
  bad <- drawn_des()
  bad$settings$patient_weight <- "v"
  expect_des_check(bad, "Settings", "'v' is not a variable of the patient data")
  bad <- drawn_des()
  bad$patient_data$value[4:6] <- c(-1, 1, 3)
  expect_des_check(bad, "Patient data", "at least 0")
  bad$patient_data$value[4:6] <- 0
  expect_des_check(bad, "Patient data", "at least 0")
  bad <- drawn_des("without_replacement")
  expect_des_check(bad, "Patient data", "6 patients")
  bad$settings$patients <- 3L
  expect_des_check(bad, "Patient data", "above 0")
  bad <- pex_test_des()
  bad$settings$patient_rows <- "with_replacement"
  expect_des_check(bad, "Settings", "patient data")
  expect_identical(nrow(pex_replicate(drawn_des(), n = 2, patients = 9)$runs), 4L)
  expect_error(pex_replicate(drawn_des("in_order", NA_character_), n = 2, patients = 9),
               "at most 3")
  expect_error(pex_replicate(drawn_des("without_replacement", NA_character_), n = 2,
                             patients = 9), "at most 3")
})

test_that("a weight that is missing or infinite is reported before WARDEN draws the patients", {
  m <- drawn_des()
  m$patient_data$value[m$patient_data$variable == "w"] <- c(NA, 1, 3)
  chk <- des_checks(m)
  expect_identical(nrow(chk), 1L)
  expect_match(chk$message, "every value must be a number", fixed = TRUE)
  m$patient_data$value[m$patient_data$variable == "w"] <- c(Inf, 1, 3)
  expect_match(des_checks(m)$message, "finite number of at least 0", fixed = TRUE)
})

test_that("repeated runs draw without replacement at most the patients with a weight above 0", {
  m <- drawn_des("without_replacement", "w")
  m$settings$patients <- 2L
  expect_error(pex_replicate(m, 2, patients = 3),
               "3 patients, 2 of them with a weight above 0, so a run can simulate at most 2",
               fixed = TRUE)
  expect_identical(nrow(pex_replicate(m, 2, patients = 2)$runs), 4L)
})

test_that("the draw of the simulated patients is saved and written in the R script", {
  m <- drawn_des()
  expect_identical(pex_from_json(pex_to_json(m)), m)
  expect_identical(pex_from_link(pex_to_link(m, "https://example.org/app/")), m)
  plain <- drawn_des("in_order", NA_character_)
  expect_identical(pex_from_json(pex_to_json(plain)), plain)
  plain$settings$patients <- 3L
  expect_false(grepl("replicate_profiles", pex_to_r_script(plain), fixed = TRUE))
  expect_false(grepl("patient_rows", pex_to_r_script(pex_example("hiv")), fixed = TRUE))
  script <- pex_to_r_script(m)
  expect_match(script, "replicate_profiles(", fixed = TRUE)
  lines <- strsplit(script, "\n", fixed = TRUE)[[1]]
  env <- new.env(parent = globalenv())
  utils::capture.output(suppressMessages(
    eval(parse(text = lines[!grepl("^library\\(PExEasy\\)", lines)]), envir = env)),
    type = "message")
  expect_identical(unname(env$results[[1]][[1]]$total_costs), pex_run(m)$summary$cost)
})

test_that("paste0() and NA can be used in simulation formulas", {
  m <- pex_test_des()
  it <- m$items
  it[4, ] <- it[3, ]
  it$name[4] <- "seen"
  it$expression[4] <- "NA"
  it$output[4] <- TRUE
  rownames(it) <- NULL
  m$items <- it
  r <- m$reactions
  r[12, ] <- r[10, ]
  r$target[12] <- "seen"
  r$expression[12] <- "as.numeric(paste0(1, patient, run)) + time"
  m$reactions <- r[c(1:10, 12, 11), ]
  rownames(m$reactions) <- NULL
  expect_identical(nrow(des_checks(m)), 0L)
  res <- pex_run(m)
  expect_setequal(res$patients$seen, c(116, 115))
  bad <- m
  bad$reactions$expression[10] <- "NA"
  expect_error(pex_run(bad), "outcome is missing")
  bad <- m
  bad$reactions$expression[2] <- "NA"
  expect_error(pex_run(bad), "NA")
})

test_that("WARDEN's article on individual patient data is reproduced exactly", {
  m <- pex_example("ipd_sim")
  expect_identical(nrow(des_checks(m)), 0L)
  expect_identical(m$settings$patients, 500L)
  expect_identical(nrow(m$patient_data), 1000L)
  expect_identical(m$events$name, c("Start", "TxDisc", "Progression", "PAE", "Death"))
  pd <- m$patient_data
  sex <- pd$value[pd$variable == "SEX"]
  age <- pd$value[pd$variable == "AGE"]
  expect_true(all(sex %in% 0:1))
  p <- stats::setNames(m$parameters$value, m$parameters$name)
  m$settings$patients <- 300L
  res <- pex_run(m)
  ref <- pex_ipd_vignette(sex[1:300], age[1:300],
                          p[c("OS.shape", "OS.scale", "OS.coef.int")],
                          p[c("TTP.shape", "TTP.scale", "TTP.coef.int")])
  s <- res$summary
  expect_identical(s$strategy, c("int", "ref"))
  expect_identical(s$cost, unname(ref$total_costs[s$strategy]))
  expect_identical(s$qaly, unname(ref$total_qalys[s$strategy]))
  expect_identical(s$ly, unname(ref$total_lys[s$strategy]))
  expect_identical(s$cost_undisc, unname(ref$total_costs_undisc[s$strategy]))
  expect_identical(s$qaly_undisc, unname(ref$total_qalys_undisc[s$strategy]))
  expect_true(all(c("pfs.time", "nat.death") %in% names(res$patients)))
  set.seed(3)
  seed <- .Random.seed
  pex_example("ipd_sim")
  expect_identical(.Random.seed, seed)
})

test_that("psa is TRUE only in a PSA's runs, and psa and mvrnorm are reserved", {
  m <- pex_test_des()
  m$items <- rbind(data.frame(name = "extra", description = "", level = "run",
                              expression = "if (psa) 10 else 0", output = FALSE), m$items)
  m$items$expression[m$items$name == "c_on"] <- "cost_on + extra"
  m$reactions$expression[1] <- "1 + 0 * psa"
  m$reactions$expression[4] <- "cost_check + extra + 0 * psa"
  m$parameters$dsa_low <- c(80, NA)
  m$parameters$dsa_high <- c(120, NA)
  expect_identical(nrow(des_checks(m)), 0L)
  fixed <- function(extra, cost_on = 100) {
    x <- m
    x$items$expression[x$items$name == "extra"] <- extra
    x$parameters$value[1] <- cost_on
    pex_run(x)$summary$cost
  }
  expect_identical(pex_run(m)$summary$cost, fixed("0"))
  expect_false(identical(fixed("0"), fixed("10")))
  psa <- pex_run_psa(m, n_sim = 2, seed = 1)
  expect_identical(unname(psa$cost[1, ]), fixed("10"))
  expect_identical(unname(psa$cost[2, ]), fixed("10"))
  d <- pex_run_dsa(m)$runs
  expect_identical(d$cost[d$bound == "low"], fixed("0", 80))
  for (nm in c("psa", "mvrnorm")) {
    x <- pex_test_des()
    x$items$name[2] <- nm
    expect_des_check(x, "Items", "reserved")
  }
})

test_that("mvrnorm() is MASS's in a simulation and in its R script", {
  expect_identical(.pex_des_rename(quote(mvrnorm(1, c(1, 2), diag(2)))),
                   quote(MASS::mvrnorm(1, c(1, 2), diag(2))))
  m <- pex_test_des()
  m$items <- rbind(data.frame(name = "u", description = "", level = "run",
                              expression = "mvrnorm(1, c(100, 50), diag(c(4, 1)))",
                              output = FALSE), m$items)
  m$items$expression[m$items$name == "c_on"] <- "u[1]"
  expect_identical(nrow(des_checks(m)), 0L)
  expect_match(pex_to_r_script(m), "MASS::mvrnorm(1, c(100, 50), diag(c(4, 1)))", fixed = TRUE)
  kinds <- RNGkind("L'Ecuyer-CMRG")
  set.seed(1)
  assign(".Random.seed", parallel::nextRNGSubStream(get(".Random.seed", envir = globalenv())),
         envir = globalenv())
  u <- MASS::mvrnorm(1, c(100, 50), diag(c(4, 1)))
  do.call(RNGkind, as.list(kinds))
  x <- pex_test_des()
  x$items$expression[x$items$name == "c_on"] <- sprintf("%.17g", u[1])
  expect_equal(pex_run(m)$summary$cost, pex_run(x)$summary$cost, tolerance = 1e-12)
})

test_that("the R script of a simulation whose formulas use psa runs its base case", {
  m <- pex_test_des()
  m$items$expression[m$items$name == "c_on"] <- "if (psa) 2 * cost_on else cost_on"
  script <- pex_to_r_script(m)
  expect_match(script, "psa_bool = FALSE,", fixed = TRUE)
  lines <- strsplit(script, "\n", fixed = TRUE)[[1]]
  env <- new.env(parent = globalenv())
  utils::capture.output(suppressMessages(
    eval(parse(text = lines[!grepl("^library\\(PExEasy\\)", lines)]), envir = env)),
    type = "message")
  expect_identical(unname(env$results[[1]][[1]]$total_costs), pex_run(m)$summary$cost)
})

test_that("flexsurv's quantiles can be used in simulation formulas and are flexsurv's", {
  funs <- c("qgompertz", "qllogis", "qweibullPH", "qgengamma", "pgengamma")
  expect_true(all(funs %in% .pex_des_reserved()))
  expect_identical(.pex_des_rename(quote(qllogis(0.3, shape = 2, scale = 3))),
                   quote(qllogis(0.3, shape = 2, scale = 3)))
  m <- pex_test_des()
  m$items$expression[m$items$name == "c_on"] <- paste(
    "qllogis(0.3, shape = 2, scale = 3) + qgompertz(0.4, shape = 0.1, rate = 0.2) +",
    "qweibullPH(0.5, 2, 3) + qgengamma(0.6, 1, 0.5, 0.2) + pgengamma(2, 1, 0.5, 0.2)")
  expect_identical(nrow(des_checks(m)), 0L)
  script <- pex_to_r_script(m)
  expect_match(script, "qllogis(0.3, shape = 2, scale = 3)", fixed = TRUE)
  expect_false(grepl("flexsurv::", script, fixed = TRUE))
  v <- flexsurv::qllogis(0.3, shape = 2, scale = 3) +
    flexsurv::qgompertz(0.4, shape = 0.1, rate = 0.2) + flexsurv::qweibullPH(0.5, 2, 3) +
    flexsurv::qgengamma(0.6, 1, 0.5, 0.2) + flexsurv::pgengamma(2, 1, 0.5, 0.2)
  x <- pex_test_des()
  x$items$expression[x$items$name == "c_on"] <- sprintf("%.17g", v)
  expect_identical(pex_run(m)$summary$cost, pex_run(x)$summary$cost)
})

test_that("pex_replicate runs the base case again with other patients", {
  m <- ssd_patients(30L)
  r <- pex_replicate(m, n = 3)
  expect_s3_class(r, "pex_replicate")
  expect_identical(r$n, 3L)
  expect_identical(r$patients, 30L)
  expect_named(r$runs, c("patients", "run", "strategy", "cost", "qaly", "ly"))
  expect_identical(nrow(r$runs), 6L)
  base <- pex_run(m)$summary
  one <- r$runs[r$runs$run == 1L, ]
  expect_identical(one$strategy, base$strategy)
  expect_identical(one$cost, base$cost)
  expect_identical(one$qaly, base$qaly)
  expect_identical(one$ly, base$ly)
  expect_false(identical(r$runs$cost[r$runs$run == 2L], base$cost))
  r2 <- pex_replicate(m, n = 4, patients = c(10, 20))
  expect_identical(r2$patients, c(10L, 20L))
  expect_identical(nrow(r2$runs), 16L)
  ten <- r2$runs[r2$runs$patients == 10L & r2$runs$run == 1L, ]
  expect_identical(ten$cost, pex_run(ssd_patients(10L))$summary$cost)
  s <- summary(r2)
  expect_named(s, c("patients", "strategy", "measure", "mean", "sd", "cv"))
  x <- r2$runs[r2$runs$patients == 20L, ]
  ci <- x$cost[x$strategy == "int"]
  cn <- x$cost[x$strategy == "noint"]
  qi <- x$qaly[x$strategy == "int"]
  qn <- x$qaly[x$strategy == "noint"]
  pick <- function(st, ms) s[s$patients == 20L & s$strategy == st & s$measure == ms, ]
  expect_equal(pick("int", "cost")$mean, mean(ci))
  expect_equal(pick("int", "cost")$sd, sd(ci))
  expect_equal(pick("int", "cost")$cv, 100 * sd(ci) / mean(ci))
  expect_equal(pick("noint", "qaly")$mean, mean(qn))
  expect_equal(pick("int", "inc_qaly")$sd, sd(qi - qn))
  icer <- (ci - cn) / (qi - qn)
  expect_equal(pick("int", "icer")$mean, mean(icer))
  expect_equal(pick("int", "icer")$sd, sd(icer))
  expect_equal(pick("int", "inmb")$mean, mean(m$settings$wtp * (qi - qn) - (ci - cn)))
  expect_false(any(s$strategy == "noint" & s$measure %in% c("inc_cost", "icer", "inmb")))
  expect_output(print(r2), "4 runs")
  expect_error(pex_replicate(pex_example("hiv")), "patient-level")
  expect_error(pex_replicate(m, n = 1), "'n'")
  expect_error(pex_replicate(m, patients = c(10, 0)), "patients")
  expect_error(pex_replicate(m, patients = 2.5), "patients")
})

test_that("the repeated runs' table gives small QALYs enough decimals and keeps costs whole", {
  s <- data.frame(patients = 100L, strategy = "A", measure = c("cost", "qaly", "inc_qaly"),
                  mean = c(1234.4, 0.0011413, 0.00059), sd = c(10.24, 0.00012, 0.00002),
                  cv = c(1, 10.5, 3.4))
  tab <- .pex_replicate_table(s)
  expect_identical(tab$Mean, c("1,234", "0.0011", "0.00059"))
  expect_identical(tab$SD, c("10.2", "0.00012", "0.000020"))
})

test_that("a simulation leaves the session's options and future plan as they were", {
  m <- pex_test_des()
  before <- options()
  plan_before <- class(future::plan())
  pex_run(m)
  pex_run(m)
  expect_identical(options(), before)
  expect_identical(class(future::plan()), plan_before)
})

test_that("cores must be a whole number up to the cores available, and one in the web version", {
  m <- pex_test_des()
  most <- future::nbrOfWorkers(future::multisession)
  expect_error(pex_run_psa(m, 10, cores = 0), "'cores'")
  expect_error(pex_run_psa(m, 10, cores = 1.5), "'cores'")
  expect_error(pex_run_psa(m, 10, cores = NA), "'cores'")
  expect_error(pex_replicate(m, n = 2, cores = most + 1), paste0("from 1 to ", most))
  hiv <- pex_example("hiv")
  expect_identical(pex_run_psa(hiv, 20, seed = 1, cores = most)$cost,
                   pex_run_psa(hiv, 20, seed = 1)$cost)
  old <- options(pexeasy.web = TRUE)
  on.exit(options(old))
  expect_error(pex_replicate(m, n = 2, cores = 2), "web version")
})

test_that("counting the cores starts no R session", {
  local_mocked_bindings(nbrOfWorkers = function(...) stop("R sessions started"),
                        .package = "future")
  expect_identical(.pex_cores_available(),
                   as.integer(parallelly::availableCores(constraints = "connections-16")))
})

test_that("a simulation on several cores ignores SIGPIPE until its workers stop", {
  skip_on_os("windows")
  skip_if(pex_sigpipe_ignored_cpp(), "SIGPIPE is ignored in this R session already")
  seen <- logical()
  local_mocked_bindings(plan = function(...) {
    seen <<- c(seen, plan = pex_sigpipe_ignored_cpp())
    invisible(NULL)
  }, .package = "future")
  local_mocked_bindings(run_sim_parallel = function(...) {
    seen <<- c(seen, run = pex_sigpipe_ignored_cpp())
    stop("no workers in this test")
  })
  expect_error(.pex_des_call(list(), cores = 2L), "no workers in this test")
  expect_identical(seen, c(plan = FALSE, run = TRUE, plan = TRUE))
  expect_false(pex_sigpipe_ignored_cpp())
})

test_that("a simulation on several cores leaves a session without a seed without one", {
  had <- exists(".Random.seed", envir = globalenv(), inherits = FALSE)
  old <- if (had) get(".Random.seed", envir = globalenv(), inherits = FALSE)
  on.exit(if (had) assign(".Random.seed", old, envir = globalenv()))
  if (had) rm(".Random.seed", envir = globalenv())
  local_mocked_bindings(plan = function(...) invisible(NULL), .package = "future")
  local_mocked_bindings(run_sim_parallel = function(...) stop("no workers in this test"))
  expect_error(.pex_des_call(list(), cores = 2L), "no workers in this test")
  expect_false(exists(".Random.seed", envir = globalenv(), inherits = FALSE))
})

test_that("several cores give a simulation's PSA and repeated runs the results of one core", {
  skip_on_cran()
  installed <- find.package("PExEasy", lib.loc = .libPaths(), quiet = TRUE)
  skip_if(length(installed) == 0L ||
            normalizePath(installed[1L], "/", mustWork = FALSE) !=
              normalizePath(getNamespaceInfo("PExEasy", "path"), "/", mustWork = FALSE),
          "PExEasy is not loaded from the copy installed first, as with library(PExEasy)")
  skip_if(future::nbrOfWorkers(future::multisession) < 2L, "fewer than two cores")
  m <- pex_example("ebc_psa_sim")
  m$settings$patients <- 50L
  one <- pex_run_psa(m, n_sim = 4, seed = 1)
  before <- options()
  plan_before <- class(future::plan())
  two <- pex_run_psa(m, n_sim = 4, seed = 1, cores = 2)
  expect_identical(options(), before)
  expect_identical(class(future::plan()), plan_before)
  for (f in c("cost", "qaly", "ly", "cost_undisc", "qaly_undisc", "ly_undisc")) {
    expect_identical(two[[f]], one[[f]])
  }
  expect_identical(pex_replicate(m, n = 3, patients = 20, cores = 2)$runs,
                   pex_replicate(m, n = 3, patients = 20)$runs)
  bad <- pex_test_des()
  bad$reactions$expression[10] <- "NA"
  expect_error(pex_replicate(bad, n = 2, cores = 2), "Run it on one core")
})

test_that("WARDEN's article on uncertainty is reproduced exactly, PSA, CEAC and EVPI included", {
  m <- pex_example("ebc_psa_sim")
  expect_identical(nrow(des_checks(m)), 0L)
  expect_identical(m$settings$patients, 1000L)
  expect_identical(nrow(m$parameters), 0L)
  expect_identical(m$analysis_settings$psa_samples, 20L)
  expect_identical(m$analysis_settings$wtp_max, 150000)
  m$settings$patients <- 40L
  base <- pex_run(m)$summary
  ref <- pex_uncertainty_vignette(40L)[[1]][[1]]
  expect_identical(base$cost, unname(ref$total_costs[base$strategy]))
  expect_identical(base$qaly, unname(ref$total_qalys[base$strategy]))
  expect_identical(base$ly_undisc, unname(ref$total_lys_undisc[base$strategy]))
  r <- pex_replicate(m, n = 3, patients = c(20L, 40L))
  for (n in c(20L, 40L)) {
    sims <- pex_uncertainty_vignette(n, 3L)[[1]]
    for (k in 1:3) {
      x <- r$runs[r$runs$patients == n & r$runs$run == k, ]
      expect_identical(x$cost, unname(sims[[k]]$total_costs[x$strategy]))
      expect_identical(x$qaly, unname(sims[[k]]$total_qalys[x$strategy]))
      expect_identical(x$ly, unname(sims[[k]]$total_lys[x$strategy]))
    }
  }
  psa <- pex_run_psa(m, n_sim = 3)
  ref <- pex_uncertainty_vignette(40L, 3L, TRUE)
  for (k in 1:3) {
    expect_identical(unname(psa$cost[k, ]), unname(ref[[1]][[k]]$total_costs[psa$strategies]))
    expect_identical(unname(psa$qaly[k, ]), unname(ref[[1]][[k]]$total_qalys[psa$strategies]))
  }
  expect_false(identical(unname(psa$cost[1, ]), base$cost))
  wtp <- seq(0, 150000, by = 1000)
  both <- merge(pex_ceac(psa, wtp), as.data.frame(ceac_des(wtp, ref)),
                by.x = c("wtp", "strategy"), by.y = c("wtp", "comparator"))
  expect_identical(both$prob, both$prob_best)
  ref_evpi <- unique(as.data.frame(evpi_des(wtp, ref)))
  expect_equal(pex_evpi(psa, wtp)$evpi, ref_evpi$evpi[match(wtp, ref_evpi$wtp)])
})

test_that("WARDEN's colon cancer article is reproduced exactly, one to one and reworked", {
  for (reworked in c(FALSE, TRUE)) {
    m <- pex_example(if (reworked) "colon_cycles_sim" else "colon_sim")
    expect_identical(nrow(des_checks(m)), 0L)
    expect_identical(m$settings$patients, 5000L)
    m$settings$patients <- 300L
    res <- pex_run(m)
    ref <- pex_colon_vignette(300L, reworked)[[1]][[1]]
    s <- res$summary
    expect_identical(s$strategy, c("one", "two"))
    expect_identical(s$cost, unname(ref$total_costs[s$strategy]))
    expect_identical(s$qaly, unname(ref$total_qalys[s$strategy]))
    expect_identical(s$ly, unname(ref$total_lys[s$strategy]))
    expect_identical(s$cost_undisc, unname(ref$total_costs_undisc[s$strategy]))
    expect_identical(s$qaly_undisc, unname(ref$total_qalys_undisc[s$strategy]))
    expect_true("n_tox" %in% names(res$patients))
  }
  expect_identical(pex_example("colon_sim")$events$name,
                   c("trt_cycle", "monitor_cycle", "advanced", "death"))
  m <- pex_example("colon_cycles_sim")
  expect_identical(m$events$name, c("start", "monitoring", "advanced", "death"))
  expect_identical(m$outcomes$accrual[m$outcomes$variable == "cost_monitor"], "cycle")
  expect_identical(m$analysis_settings$psa_samples, 5L)
})

test_that("the one to one colon cancer model runs with more treatment cycles than the article's", {
  m <- pex_example("colon_sim")
  m$settings$patients <- 50L
  m$parameters$value[m$parameters$name == "n_max_adjuvant_cycles"] <- 12
  expect_identical(nrow(des_checks(m)), 0L)
  expect_true(all(is.finite(pex_run(m)$summary$cost)))
})

test_that("the PSA of the reworked colon cancer model is the article's probabilistic case exactly", {
  m <- pex_example("colon_cycles_sim")
  m$settings$patients <- 100L
  psa <- pex_run_psa(m, n_sim = 2)
  ref <- pex_colon_vignette(100L, TRUE, 2L, TRUE)
  for (k in 1:2) {
    expect_identical(unname(psa$cost[k, ]), unname(ref[[1]][[k]]$total_costs[psa$strategies]))
    expect_identical(unname(psa$qaly[k, ]), unname(ref[[1]][[k]]$total_qalys[psa$strategies]))
  }
  expect_false(identical(unname(psa$cost[1, ]), pex_run(m)$summary$cost))
})

test_that("pex_event_effects orders the reactions by event and names what each changes", {
  m <- pex_test_des()
  m$reactions <- m$reactions[c(10, 8, 4, 1, 11, 9, 2, 5, 3, 6, 7), ]
  fx <- pex_event_effects(m)
  expect_named(fx, c("event", "strategy", "action", "type", "name", "definition", "condition"))
  expect_identical(fx$event, c("", "", "", rep("check", 5), "check2", "death", "death"))
  expect_identical(fx$strategy, c("", "", "", "", "", "B", "B", "A", "", "", ""))
  expect_identical(fx$action, c(rep("schedule", 3), "set", "set", "set", "change_time",
                                "remove", "set", "set", "end"))
  expect_identical(fx$type, c(rep("event", 3), rep("item", 3), "event", "event", "item",
                              "item", "end"))
  expect_identical(fx$name, c("check", "check2", "death", "q_on", "c_inst", "c_on", "death",
                              "check2", "c_inst", "c_inst", ""))
  expect_identical(fx$definition, c("1", "3", "5", "0.5", "cost_check", "2 * cost_on", "4",
                                    "", "0", "0", ""))
  expect_identical(fx$condition, c("", "", "", "time > 2", rep("", 7)))
  expect_identical(rownames(fx), as.character(1:11))
  odd <- pex_test_des()
  odd$reactions$event[4] <- "nope"
  odd$reactions$action[5] <- "jump"
  fx <- pex_event_effects(odd)
  expect_identical(fx$event[11], "nope")
  expect_true(is.na(fx$type[fx$action == "jump"]))
  expect_error(pex_event_effects(pex_test_three_state()), "simulation")
})

test_that("pex_event_effects gives the rows WARDEN's extract_from_reactions() reads in the translated code", {
  # WARDEN's view of the rows: at events, a row for one strategy or with a
  # condition is inside if(), an end is curtime <- Inf and a random number set
  # is stream$random_n; it does not read removals. The start is a block of
  # assignments for each strategy.
  warden_view <- function(fx, at_start) {
    fx <- fx[fx$action != "remove", ]
    data.frame(event = fx$event,
               name = ifelse(fx$action == "end", "curtime",
                             ifelse(fx$action == "set_random_n",
                                    paste0(fx$name, "$random_n"), fx$name)),
               type = ifelse(fx$type == "event" & !at_start, "event", "item"),
               conditional_flag = nzchar(fx$condition) | (!at_start & nzchar(fx$strategy)))
  }
  sorted <- function(d) {
    d <- data.frame(event = d$event, name = d$name, type = d$type,
                    conditional_flag = d$conditional_flag)
    d <- d[d$name != ".pex_end", , drop = FALSE]
    d <- d[do.call(order, d), , drop = FALSE]
    rownames(d) <- NULL
    d
  }
  end_if <- pex_test_des()
  end_if$reactions$condition[11] <- "time > 4"
  examples <- c("ssd_sim", "markov_sim", "ranges_sim", "ssd_streams_sim",
                "ebc_sim", "ebc_psa_sim", "cycles_sim", "no_cycles_sim",
                "ipd_sim")
  for (m in c(lapply(examples, pex_example), list(pex_test_des(), end_if))) {
    fx <- pex_event_effects(m)
    prep <- .pex_des_prepare(m)
    expect_identical(sorted(extract_from_reactions(prep$react)),
                     sorted(warden_view(fx[nzchar(fx$event), ], FALSE)), info = m$name)
    for (s in m$strategies$name) {
      # WARDEN cannot read a statement that defines a function, so the start
      # is read statement by statement, leaving those out with their rows.
      block <- prep$init[[s]]$expr
      read <- list()
      unread <- character()
      for (k in seq_along(block)[-1L]) {
        r <- tryCatch(extract_elements_from_list(ast_as_list(block[[k]])),
                      error = function(e) NULL)
        if (is.null(r)) {
          unread <- c(unread, deparse1(block[[k]][[2L]]))
        } else {
          read[[length(read) + 1L]] <- r
        }
      }
      start <- do.call(rbind, read)
      start$event <- rep("", nrow(start))
      ours <- fx[!nzchar(fx$event) & fx$strategy %in% c("", s) & !fx$name %in% unread, ]
      expect_identical(sorted(start), sorted(warden_view(ours, TRUE)), info = m$name)
    }
  }
})

test_that("the app's table gives what the start and each event change in a strategy", {
  m <- pex_test_des()
  a <- .pex_event_summary(m, "A")
  b <- .pex_event_summary(m, "B")
  expect_named(a, c("Event", "Schedules", "Changes the time of", "Removes", "Sets",
                    "Ends the simulation"))
  expect_identical(a$Event, c("At the start", "check", "check2", "death"))
  expect_identical(a$Schedules, c("check, check2, death", "", "", ""))
  expect_identical(a$Removes, c("", "check2", "", ""))
  expect_identical(b$Removes, c("", "", "", ""))
  expect_identical(a$`Changes the time of`, c("", "", "", ""))
  expect_identical(b$`Changes the time of`, c("", "death", "", ""))
  expect_identical(a$Sets, c("", "c_inst, q_on (if time > 2)", "c_inst", "c_inst"))
  expect_identical(b$Sets[2], "c_inst, c_on, q_on (if time > 2)")
  expect_identical(a$`Ends the simulation`, c("", "", "", "Yes"))
  m$reactions$condition[11] <- "time > 4"
  expect_identical(.pex_event_summary(m, "A")$`Ends the simulation`[4], "If time > 4")
  st <- .pex_event_summary(pex_example("ssd_streams_sim"), "int")
  expect_match(st$Sets[st$Event == "sicker"],
               "fl.sick, the last number drawn from rnd_stream_b (if ", fixed = TRUE)
})

# Resources the patients share (D90) -------------------------------------------

# Four patients fall ill at times 1 to 4 and ask for one of two beds; the
# first dies at 3.2 and the others at 10, unless they find no bed, which
# moves their death to half a year later. A shared value counts the times a
# patient asks.
beds_model <- function(constrained = TRUE, units = "n_beds") {
  pex_model(
    type = "des", name = "Two beds",
    settings = pex_settings(discount_costs = 0, discount_effects = 0, patients = 4L,
                            constrained = constrained),
    strategies = c("A", "B"),
    parameters = data.frame(name = "n_beds", value = 2),
    resources = data.frame(name = c("beds", "count"), kind = c("units", "shared"),
                           expression = c(units, "0"), description = c("Beds", "Asked")),
    items = data.frame(
      name = c("t_ill", "t_death", "got", "waited", "n_seen", "q"),
      level = c("patient", "patient", rep("patient_strategy", 4)),
      expression = c("patient", "if (patient == 1) 3.2 else 10", "FALSE", "as.numeric(NA)",
                     "0", "1"),
      output = c(FALSE, FALSE, FALSE, TRUE, TRUE, FALSE)),
    events = data.frame(name = c("ill", "death")),
    reactions = data.frame(
      event = c("", "", "ill", "ill", "ill", "death", "death", "death"),
      action = c("schedule", "schedule", "set", "set", "change_time", "set", "release", "end"),
      target = c("ill", "death", "got", "n_seen", "death", "waited", "beds", ""),
      expression = c("t_ill", "t_death", "seize(beds)", "shared_add(count, 1)", "time + 0.5",
                     "queue_time(beds)", "ill", ""),
      condition = c("", "", "", "", "!got", "", "", "")),
    outcomes = data.frame(variable = "q", kind = "qaly"))
}

test_that("a simulation's resources and its constrained setting are normalised and saved", {
  skip_if_not_installed("jsonlite")
  m <- pex_example("beds_sim")
  expect_named(m$resources, c("name", "description", "kind", "expression", "schedule",
                              "cost_per_use", "cost_in_use", "cost_per_unit", "preempt"))
  expect_identical(m$resources$name, c("beds", "shared_accumulator"))
  expect_identical(m$resources$kind, c("units", "shared"))
  expect_identical(m$resources$expression, c("650", "0"))
  expect_true(m$settings$constrained)
  expect_false(pex_settings()$constrained)
  expect_error(pex_settings(constrained = NA), "constrained")
  expect_error(pex_settings(constrained = "yes"), "constrained")
  r <- pex_model(type = "des", resources = data.frame(
    name = c(" beds ", "", "count"), kind = c("", "", "SHARED"), expression = c("3", "", "0")))
  expect_identical(r$resources$name, c("beds", "count"))
  expect_identical(r$resources$kind, c("units", "shared"))
  expect_identical(r$resources$description, c("", ""))
  expect_identical(nrow(pex_example("ssd_sim")$resources), 0L)
  expect_equal(pex_from_json(pex_to_json(m)), m)
  expect_identical(pex_from_link(pex_to_link(m, "https://example.org/app/")), m)
  ssd <- pex_example("ssd_sim")
  old <- sub(",\"resources\":\\{[^}]*\\}", "", pex_to_json(ssd, pretty = FALSE))
  old <- sub(",\"constrained\":false", "", old, fixed = TRUE)
  expect_false(grepl("resources|constrained", old))
  expect_equal(pex_from_json(old), ssd)
})

test_that("resources, their functions and the release action are checked", {
  m <- beds_model()
  expect_identical(nrow(des_checks(m)), 0L)
  bad <- m
  bad$resources$name[1] <- "n_beds"
  expect_des_check(bad, "Resources", "already used by a parameter")
  bad <- m
  bad$resources$name[2] <- "beds"
  expect_des_check(bad, "Resources", "used more than once")
  bad <- m
  bad$resources$name[1] <- "seize"
  expect_des_check(bad, "Resources", "reserved")
  bad <- m
  bad$items$name[5] <- "count"
  expect_des_check(bad, "Items", "already used by a resource")
  bad <- m
  bad$resources$kind[1] <- "beds"
  expect_des_check(bad, "Resources", "kind")
  bad <- m
  bad$resources$expression[1] <- ""
  expect_des_check(bad, "Resources", "formula")
  bad <- m
  bad$resources$expression[1] <- "n_beds + t_ill"
  expect_des_check(bad, "Resources", "unknown name 't_ill'")
  bad <- m
  bad$reactions$expression[3] <- "seize(count)"
  expect_des_check(bad, "Reactions", "not a resource of units")
  bad <- m
  bad$reactions$expression[4] <- "shared_add(beds, 1)"
  expect_des_check(bad, "Reactions", "not a shared value")
  bad <- m
  bad$reactions$expression[3] <- "seize(t_ill)"
  expect_des_check(bad, "Reactions", "not a resource")
  bad <- m
  bad$reactions$expression[3] <- "beds"
  expect_des_check(bad, "Reactions", "used through its functions")
  bad <- m
  bad$items$expression[3] <- "seize(beds)"
  expect_des_check(bad, "Items", "reactions to events")
  bad <- m
  bad$items$expression[4] <- "queue_time(beds)"
  expect_des_check(bad, "Items", "reactions to events")
  bad <- m
  bad$reactions[2, c("expression")] <- "had_to_queue(beds)"
  expect_des_check(bad, "Reactions", "reactions to events")
  ok <- m
  ok$items$expression[5] <- "n_free(beds) + n_using(beds) + utilization(beds) + queue_size(beds) + shared_value(count)"
  ok$reactions$expression[2] <- "t_death + n_free(beds) - 2"
  expect_identical(nrow(des_checks(ok)), 0L)
  bad <- m
  bad$reactions$target[7] <- "count"
  expect_des_check(bad, "Reactions", "'release' needs a resource of units")
  bad <- m
  bad$reactions$expression[7] <- "ill + 1"
  expect_des_check(bad, "Reactions", "name of an event")
  bad <- m
  bad$reactions$expression[7] <- "illness"
  expect_des_check(bad, "Reactions", "name of an event")
  bad <- m
  bad$reactions[1, c("action", "target", "expression")] <- list("release", "beds", "")
  expect_des_check(bad, "Reactions", "at the start only")
  blank <- m
  blank$reactions$expression[7] <- ""
  expect_identical(nrow(des_checks(blank)), 0L)
})

test_that("resources need constrained, and draws in reactions or a missing release warn", {
  expect_des_check(beds_model(FALSE), "Resources", "one after another", "error")
  expect_false(any(grepl("one after another", des_checks(beds_model(), "warning")$message)))
  draws <- beds_model()
  draws$reactions$expression[5] <- "time + runif(1)"
  expect_des_check(draws, "Reactions", "random numbers", "warning")
  expect_false(any(grepl("random numbers", des_checks(beds_model(FALSE), "warning")$message)))
  seeded <- beds_model()
  seeded$reactions$expression[5] <- "time + draw_tte(1, dist = \"exp\", coef1 = 0, seed = 1)"
  expect_false(any(grepl("random numbers", des_checks(seeded, "warning")$message)))
  kept <- beds_model()
  kept$reactions <- kept$reactions[-7, ]
  expect_des_check(kept, "Resources", "never released", "warning")
  unused <- beds_model()
  unused$resources <- rbind(unused$resources,
                            .pex_df(data.frame(name = "rooms", description = "", kind = "units",
                                               expression = "1"), "resources"))
  expect_des_check(unused, "Resources", "'rooms'.*not used", "warning")
  only_res <- beds_model()
  only_res$parameters <- rbind(only_res$parameters, data.frame(
    name = "spare", description = "", value = 1, dist = "fixed", se = NA, min = NA, max = NA,
    dsa_low = NA, dsa_high = NA, source = "", unit = "", confidential = FALSE))
  only_res$resources$expression[1] <- "n_beds + spare - 1"
  expect_false(any(grepl("spare", des_checks(only_res, "warning")$message)))
})

test_that("a constrained model warns that waits can give a reaction another of its draws", {
  draws <- beds_model()
  draws$reactions$expression[5] <- "time + runif(1)"
  expect_des_check(draws, "Reactions", "which of its random numbers", "warning")
})

test_that("a normal draw of draw_tte() without beta_tx gives no warning", {
  m <- pex_test_des()
  m$items <- rbind(m$items, data.frame(
    name = c("z1", "z2", "z3", "z4", "z5"), description = "", level = "patient", output = FALSE,
    expression = c("draw_tte(1, \"norm\", 10, 1)",
                   "draw_tte(1, coef1 = c(10, 20), coef2 = diag(2), dist = \"mvnorm\")",
                   "draw_tte(1, \"norm\", 10, 1, beta_tx = 0)", "draw_tte(1, \"lnorm\", 2, 0)",
                   "draw_tte(1, if (z4 > 1) \"norm\" else \"lnorm\", 2, 0)")))
  m$reactions <- rbind(m$reactions, data.frame(
    event = "check", strategy = "", action = "set", target = "c_inst",
    expression = c("cost_check + draw_tte(1, \"norm\", 0, 1)", "cost_check"),
    condition = c("", "draw_tte(1, \"norm\", 0, 1) > 0")))
  expect_identical(nrow(des_checks(m)), 0L)
  expect_false(any(grepl("beta_tx", des_checks(m, "warning")$message)))
})

test_that("draw_tte()'s distribution and coefficients are checked before the run", {
  m <- pex_test_des()
  with_row3 <- function(f) {
    m$reactions$expression[3] <- f
    m
  }
  refused <- c(
    "draw_tte(1, \"Weibull\", 0.2, 1)" = paste0(
      "draw_tte\\(\\): dist must be one of 'lnorm', 'norm', 'mvnorm', 'weibullPH', 'weibull', ",
      "'llogis', 'gompertz', 'gengamma', 'gamma', 'exp', 'beta', 'poisgamma', in quotes\\.$"),
    "draw_tte(1, 2, 0.2, 1)" = "draw_tte\\(\\): dist must be one of 'lnorm'",
    "draw_tte(1, dist = \"exp\", coef = 1)" =
      "draw_tte\\(\\): argument 3 matches multiple formal arguments",
    "draw_tte(1, coef1 = 0.2)" = "draw_tte\\(\\) needs its argument 'dist'\\.$",
    "draw_tte(dist = \"exp\", coef1 = 0.2)" = "draw_tte\\(\\) needs its argument 'n_chosen'\\.$",
    "draw_tte(1, \"weibull\", 0.2)" =
      "draw_tte\\(\\): the distribution 'weibull' needs coef2 \\(the log of the scale\\)\\.$",
    "draw_tte(1, \"exp\")" = "the distribution 'exp' needs coef1 \\(the log of the rate\\)\\.$",
    "draw_tte(1, \"gengamma\", 1, 0.2)" = "the distribution 'gengamma' needs coef3 \\(Q\\)\\.$",
    "draw_tte(1, \"beta\", coef2 = 3)" = "the distribution 'beta' needs coef1 \\(shape1\\)\\.$",
    "draw_tte(1, \"exp\", -1, 0.5)" =
      "draw_tte\\(\\): the distribution 'exp' has no coef2; remove it\\.$",
    "draw_tte(1, \"weibull\", 0.2, 1, 3)" =
      "the distribution 'weibull' has no coef3; remove it\\.$",
    "draw_tte(1, \"beta\", 2, 3, beta_tx = 0.5)" =
      "draw_tte\\(\\): the distribution 'beta' does not use beta_tx; remove it\\.$",
    "draw_tte(1, \"poisgamma\", 0.5, beta_tx = 2)" =
      "the distribution 'poisgamma' does not use beta_tx; remove it\\.$",
    "draw_tte(1, \"exp\", \"-1\")" = paste0(
      "draw_tte\\(\\) with 'exp': coef1 \\(the log of the rate\\) must be a number between -Inf ",
      "and Inf, not \"-1\"\\.$"),
    "draw_tte(1, \"exp\", TRUE)" = "'exp': coef1 \\(the log of the rate\\) .* not TRUE\\.$",
    "draw_tte(1, \"lnorm\", Inf, 0)" =
      "'lnorm': coef1 \\(the mean of the log of the time\\) .* not Inf\\.$",
    "draw_tte(1, \"norm\", 3, -1, beta_tx = 0)" = paste0(
      "draw_tte\\(\\) with 'norm': coef2 \\(the SD\\) must be a number of 0 or more and below ",
      "Inf, not -1\\.$"),
    "draw_tte(1, \"mvnorm\", 3, -1, beta_tx = 0)" =
      "'mvnorm': coef2 \\(the covariance matrix\\) must be a number of 0 or more",
    "draw_tte(1, \"beta\", 2, -3)" = "'beta': coef2 \\(shape2\\) must be a number of 0 or more",
    "draw_tte(1, \"poisgamma\", -0.5)" =
      "'poisgamma': coef1 \\(the rate of events\\) must be a number of 0 or more",
    "draw_tte(1, \"poisgamma\", 0.5, 0)" = paste0(
      "'poisgamma': coef2 \\(theta, the shape of the gamma mixture\\) must be a number above 0 ",
      "and below Inf, not 0\\.$"),
    "draw_tte(1, \"exp\", -1, beta_tx = 0)" =
      "draw_tte\\(\\) with 'exp': beta_tx must be a number above 0 and below Inf, not 0\\.$",
    "draw_tte(1, \"weibull\", 0.2, 1, beta_tx = -0.7)" =
      "'weibull': beta_tx must be a number above 0",
    "draw_tte(1, \"norm\", 3, 1, beta_tx = NA)" =
      "'norm': beta_tx must be a number between -Inf and Inf, not NA\\.$")
  for (f in names(refused)) expect_des_check(with_row3(f), "Reactions", refused[[f]])
  for (f in c("draw_tte(1, \"exp\", -1)", "draw_tte(1, dist = \"exp\", coef1 = -1, beta_tx = 0.7)",
              "draw_tte(1, \"lnorm\", 1, -0.5, beta_tx = 2)",
              "draw_tte(1, \"norm\", 3, 0, beta_tx = -1)",
              "draw_tte(1, \"mvnorm\", 3, 1, beta_tx = 0)", "draw_tte(1, \"weibullPH\", 0.2, 1)",
              "draw_tte(1, \"weibull\", -0.2, -1, beta_tx = 1.5)",
              "draw_tte(1, \"llogis\", 0.3, 1)", "draw_tte(1, \"gompertz\", -0.1, -2)",
              "draw_tte(1, \"gengamma\", 1, -0.2, -0.5)", "draw_tte(1, \"gamma\", 0.3, -1)",
              "draw_tte(1, \"beta\", 0, 2)",
              "draw_tte(1, \"exp\", cost_check, beta_tx = cost_on / 100)",
              "draw_tte(1, if (cost_check > 10) \"exp\" else \"weibull\", -1, 0.2)")) {
    expect_identical(nrow(des_checks(with_row3(f))), 0L, info = f)
  }
  with_item <- function(f) {
    m$items <- rbind(m$items, data.frame(name = "z1", description = "", level = "patient",
                                         output = FALSE, expression = f))
    m
  }
  for (f in c("draw_tte(1, \"poisgamma\", 0)", "draw_tte(1, \"poisgamma\", 0.5, 2)")) {
    expect_identical(nrow(des_checks(with_item(f))), 0L, info = f)
  }
  m$items <- rbind(m$items, data.frame(name = "z1", description = "", level = "patient",
                                       output = FALSE, expression = "draw_tte(1, \"exp\")"))
  expect_des_check(m, "Items", "^Item 'z1': draw_tte\\(\\): the distribution 'exp' needs coef1")
})

test_that("draw_tte()'s other arguments, n_chosen and seed are checked before the run", {
  m <- pex_test_des()
  with_row3 <- function(f) {
    m$reactions$expression[3] <- f
    m
  }
  refused <- c(
    "draw_tte(1, \"exp\", -1, beta = 0.5)" = paste0(
      "draw_tte\\(\\): write beta_tx in full, not 'beta': the arguments after coef3 are matched ",
      "by their full names\\.$"),
    "draw_tte(1, if (cost_check > 1) \"exp\" else \"gamma\", -1, 0.2, beta = 0.5)" =
      "write beta_tx in full, not 'beta'",
    "draw_tte(1, \"exp\", -1, se = 3)" = "write seed in full, not 'se'",
    "draw_tte(1, \"exp\", -1, hr = 0.5)" = paste0(
      "draw_tte\\(\\): the distribution 'exp' takes no argument 'hr'; it takes coef1, beta_tx ",
      "and seed\\.$"),
    "draw_tte(1, \"lnorm\", 1, 0, tol = 1)" = paste0(
      "the distribution 'lnorm' takes no argument 'tol'; it takes coef1, coef2, beta_tx and ",
      "seed\\.$"),
    "draw_tte(1, \"poisgamma\", 0.5, 2, obs = 5)" = paste0(
      "the distribution 'poisgamma' takes no argument 'obs'; it takes coef1, coef2, seed, ",
      "obs_time and t_reps\\.$"),
    "draw_tte(1, \"poisgamma\", 0.5, obs_time = 5, return_ind_rate = FALSE)" =
      "draw_tte\\(\\): return_ind_rate makes 'poisgamma' return more than times; remove it\\.$",
    "draw_tte(1, \"poisgamma\", 0.5, return_df = TRUE)" =
      "return_df makes 'poisgamma' return more than times",
    "draw_tte(1, \"gengamma\", 1, 0.2, 0.5, 0.8)" =
      "draw_tte\\(\\): name the arguments after coef3, such as beta_tx = 0\\.8\\.$",
    "draw_tte(0, \"exp\", -1)" = paste0(
      "draw_tte\\(\\): n_chosen, the number of times drawn, must be a whole number of 1 or more, ",
      "not 0\\.$"),
    "draw_tte(1.5, \"exp\", -1)" = "n_chosen, the number of times drawn, .* not 1\\.5\\.$",
    "draw_tte(\"1\", if (cost_check > 1) \"exp\" else \"gamma\", -1, 0.2)" =
      "n_chosen, the number of times drawn, .* not \"1\"\\.$",
    "draw_tte(1, \"exp\", -1, seed = \"a\")" =
      "draw_tte\\(\\): seed must be a finite number, not \"a\"\\.$",
    "draw_tte(1, \"mvnorm\", 3, 1, beta_tx = 0, tol = -1)" =
      "draw_tte\\(\\) with 'mvnorm': tol must be a number of 0 or more and below Inf, not -1\\.$",
    "draw_tte(1, \"mvnorm\", 3, 1, beta_tx = 0, empirical = 1)" =
      "draw_tte\\(\\) with 'mvnorm': empirical must be TRUE or FALSE, not 1\\.$",
    "draw_tte(1, \"poisgamma\", 0.5, obs_time = 0)" =
      "'poisgamma': obs_time must be a number above 0 and below Inf, not 0\\.$",
    "draw_tte(1, \"poisgamma\", 0.5, t_reps = 2.5)" =
      "'poisgamma': t_reps must be a whole number of 0 or more, not 2\\.5\\.$")
  for (f in names(refused)) expect_des_check(with_row3(f), "Reactions", refused[[f]])
  for (f in c("draw_tte(1, \"exp\", -1, seed = 5)", "draw_tte(n_chosen = 1, \"exp\", -1)",
              "draw_tte(1, if (cost_check > 1) \"exp\" else \"gamma\", -1, 0.2, hr = 0.5)",
              "draw_tte(1, \"exp\", -1, seed = patient)")) {
    expect_identical(nrow(des_checks(with_row3(f))), 0L, info = f)
  }
  with_item <- function(f) {
    m$items <- rbind(m$items, data.frame(name = "z1", description = "", level = "patient",
                                         output = FALSE, expression = f))
    m
  }
  for (f in c("draw_tte(2, \"mvnorm\", 3, 1, beta_tx = 0, tol = 1e-6, empirical = TRUE)",
              "draw_tte(1, \"poisgamma\", 0.5, obs_time = 5, t_reps = 0)")) {
    expect_identical(nrow(des_checks(with_item(f))), 0L, info = f)
  }
  m$reactions$condition[4] <- "draw_tte(1, \"exp\", -1, hr = 0.5) > 0.2"
  expect_des_check(m, "Reactions", paste0(
    "^Reactions row 4 \\(event 'check'\\), condition: draw_tte\\(\\): the distribution 'exp' ",
    "takes no argument 'hr'"))
})

test_that("draw_tte()'s arguments that pex_validate() lets be negative come from its table", {
  old <- list(exp = "coef1", norm = c("coef1", "beta_tx"), mvnorm = c("coef1", "beta_tx"),
              lnorm = c("coef1", "coef2"), weibullPH = c("coef1", "coef2"),
              weibull = c("coef1", "coef2"), llogis = c("coef1", "coef2"),
              gamma = c("coef1", "coef2"), gompertz = c("coef1", "coef2"),
              gengamma = c("coef1", "coef2", "coef3"))
  expect_setequal(names(.pex_draw_tte_dists), c(names(old), "beta", "poisgamma"))
  for (d in names(.pex_draw_tte_dists)) {
    expect_identical(sort(as.character(.pex_draw_tte_signed[[d]])), sort(as.character(old[[d]])),
                     info = d)
  }
})

# Exacerbations at the times a Poisson process, or a Poisson-gamma one,
# draws for each patient up to year 4, the end; each costs 1.
recurrent_model <- function(draw) {
  pex_model(
    type = "des", name = "Recurrent events",
    settings = pex_settings(discount_costs = 0, discount_effects = 0, patients = 200L),
    strategies = c("A", "B"),
    items = data.frame(name = c("times", "n", "c_exac"),
                       level = c("patient", "patient_strategy", "patient_strategy"),
                       expression = c(draw, "0", "0")),
    events = data.frame(name = c("exacerbation", "end")),
    reactions = data.frame(
      event = c("", "", "exacerbation", "exacerbation", "exacerbation", "end"),
      action = c("schedule", "schedule", "set", "set", "schedule", "end"),
      target = c("exacerbation", "end", "n", "c_exac", "exacerbation", ""),
      expression = c("c(times, Inf)[1]", "4", "n + 1", "1", "c(times, Inf)[n + 1]", "")),
    outcomes = data.frame(variable = "c_exac", kind = "cost", accrual = "instant"))
}

test_that("[[ reads the list of times that \"poisgamma\" draws for a patient", {
  m <- recurrent_model("draw_tte(1, \"poisgamma\", 0.5, obs_time = 4)[[1]]")
  expect_identical(nrow(des_checks(m)), 0L)
  r <- pex_run(m)
  count <- r$patients$cost_undisc
  expect_equal(sum(count), sum(r$events$count[r$events$event == "exacerbation"]))
  expect_equal(mean(count), 0.5 * 4, tolerance = 0.1)
  same <- pex_run(recurrent_model("rpoisgamma(1, 0.5, obs_time = 4)[[1]]"))
  expect_identical(same$patients$cost_undisc, count)
  mixed <- pex_run(recurrent_model("draw_tte(1, \"poisgamma\", 0.5, 2, obs_time = 4)[[1]]"))
  same <- pex_run(recurrent_model("rpoisgamma(1, 0.5, 2, obs_time = 4)[[1]]"))
  expect_identical(same$patients$cost_undisc, mixed$patients$cost_undisc)
  expect_equal(mean(mixed$patients$cost_undisc), 0.5 * 4, tolerance = 0.1)
  expect_gt(var(mixed$patients$cost_undisc), var(count))
})

test_that("[[ takes names, and is refused where [ is and outside simulations", {
  m <- pex_test_des()
  m$items$expression[1] <- "c(low = cost_on / 2, high = 2 * cost_on)[[\"high\"]]"
  expect_identical(nrow(des_checks(m)), 0L)
  m2 <- pex_test_des()
  m2$items$expression[1] <- "2 * cost_on"
  expect_identical(pex_run(m)$patients, pex_run(m2)$patients)
  m$reactions$expression[3] <- "c(5, 6)[[]]"
  expect_des_check(m, "Reactions", "formula: a function argument is missing\\.$")
  s <- pex_test_des_stream()
  s$reactions$expression[5] <- "cost_check + s[[1]]"
  expect_des_check(s, "Reactions", "draw_n\\(s\\) or random_n\\(s\\)")
  b <- beds_model()
  b$reactions$expression[1] <- "t_ill + beds[[1]]"
  expect_des_check(b, "Reactions", "the resource 'beds' is used through its functions")
  m <- pex_test_des()
  m$calculations <- data.frame(name = "x2", expression = "c(1, 2)[[2]]")
  expect_des_check(m, "Calculations", "'\\[\\[' is not allowed in formulas")
})

test_that("an outcome given a list stops the run in plain words", {
  m <- pex_test_des()
  m$reactions$expression[4] <- "rpoisgamma(1, 2, obs_time = 10)"
  expect_des_check(m, "Run", "an outcome is missing or not one number: .*c_inst = list\\(c\\(")
})

test_that("a \"poisgamma\" draw without obs_time warns that it draws the first year's events", {
  m <- pex_test_des()
  m$items <- rbind(m$items, data.frame(
    name = c("z1", "z2", "z3", "z4"), description = "", level = "patient", output = FALSE,
    expression = c("draw_tte(1, \"poisgamma\", 0.5)[[1]]", "rpoisgamma(1, 0.5, 2)[[1]]",
                   "draw_tte(1, \"poisgamma\", 0.5, obs_time = 1)[[1]]",
                   "rpoisgamma(1, 0.5, 2, 10)[[1]]")))
  m$reactions$condition[4] <- "length(draw_tte(1, \"poisgamma\", 0.5, 2)[[1]]) > 0"
  expect_identical(nrow(des_checks(m)), 0L)
  w <- des_checks(m, "warning")$message
  rest <- paste("gives the times of the events up to obs_time, which is 1 when it is not given,",
                "so the events after the first year are left out. Give obs_time, such as",
                "obs_time = 1 for one year or obs_time = 100 for a lifetime.")
  expect_setequal(w[grepl("obs_time", w)], c(
    paste("Item 'z1': draw_tte() with \"poisgamma\"", rest),
    paste("Item 'z2': rpoisgamma()", rest),
    paste("Reactions row 4 (event 'check'): draw_tte() with \"poisgamma\"", rest)))
})

test_that("draw_tte()'s arguments given twice, seeds set.seed() cannot take and dots are refused", {
  m <- pex_test_des()
  with_row3 <- function(f) {
    m$reactions$expression[3] <- f
    m
  }
  refused <- c(
    "draw_tte(1, \"poisgamma\", 0.5, obs_time = 1, obs_time = \"a\")" =
      "formula: draw_tte\\(\\): the argument 'obs_time' is given more than once\\.$",
    "draw_tte(1, \"exp\", -1, seed = 3e9)" = paste0(
      "draw_tte\\(\\): seed must be a number from -2147483647 to 2147483647, which ",
      "set\\.seed\\(\\) takes, not 3e\\+09\\.$"),
    "draw_tte(1, \"exp\", -1, seed = \"a\")" =
      "draw_tte\\(\\): seed must be a finite number, not \"a\"\\.$",
    "draw_tte(1, \"beta\", 2, 3, beta_txx = 1)" = paste0(
      "draw_tte\\(\\): the distribution 'beta' takes no argument 'beta_txx'; it takes coef1, ",
      "coef2 and seed\\.$"),
    "draw_tte(1, \"beta\", 2, 3, beta = 0.5)" =
      "the distribution 'beta' does not use beta_tx; remove 'beta'\\.$",
    "draw_tte(1, \"poisgamma\", 0.5, b = 2)" =
      "the distribution 'poisgamma' does not use beta_tx; remove 'b'\\.$",
    "draw_tte(1, \"mvnorm\", 3, 1, beta_tx = 0, empirical = TRUE)" = paste0(
      "draw_tte\\(\\): empirical = TRUE gives times whose mean and covariance are exactly ",
      "coef1 and coef2, which one time cannot have \\(it gives NaN\\); draw two or more, or ",
      "remove empirical\\.$"),
    "draw_tte(1, \"exp\", ...)" = "formula: unknown name '\\.\\.\\.'\\.$",
    "qtimecov(0.4, 0.1, ...)" = "formula: unknown name '\\.\\.\\.'\\.$",
    "adj_val(0, 4, by = 1, ..1)" = "formula: unknown name '\\.\\.1'\\.$",
    "qcond_exp(0.4, ...)" = "formula: unknown name '\\.\\.\\.'\\.$")
  for (f in names(refused)) expect_des_check(with_row3(f), "Reactions", refused[[f]])
  m$items <- rbind(m$items, data.frame(
    name = "z1", description = "", level = "patient", output = FALSE,
    expression = "draw_tte(2, \"mvnorm\", 3, 1, beta_tx = 0, empirical = TRUE)"))
  expect_identical(nrow(des_checks(m)), 0L)
})

test_that("unlist() reads the times that \"poisgamma\" draws for a patient", {
  m <- recurrent_model("unlist(draw_tte(1, \"poisgamma\", 0.5, obs_time = 4))")
  expect_identical(nrow(des_checks(m)), 0L)
  r <- pex_run(m)
  count <- r$patients$cost_undisc
  expect_equal(sum(count), sum(r$events$count[r$events$event == "exacerbation"]))
  expect_equal(mean(count), 0.5 * 4, tolerance = 0.1)
  same <- pex_run(recurrent_model("unlist(rpoisgamma(1, 0.5, obs_time = 4))"))
  expect_identical(same$patients$cost_undisc, count)
  mixed <- pex_run(recurrent_model("unlist(draw_tte(1, \"poisgamma\", 0.5, 2, obs_time = 4))"))
  same <- pex_run(recurrent_model("unlist(rpoisgamma(1, 0.5, 2, obs_time = 4))"))
  expect_identical(same$patients$cost_undisc, mixed$patients$cost_undisc)
  expect_equal(mean(mixed$patients$cost_undisc), 0.5 * 4, tolerance = 0.1)
  expect_gt(var(mixed$patients$cost_undisc), var(count))
})

test_that("unlist() keeps the refusals of streams and resources, and only simulations take it", {
  s <- pex_test_des_stream()
  s$reactions$expression[5] <- "cost_check + unlist(s)"
  expect_des_check(s, "Reactions", "draw_n\\(s\\) or random_n\\(s\\)")
  b <- beds_model()
  b$reactions$expression[1] <- "t_ill + unlist(beds)"
  expect_des_check(b, "Reactions", "the resource 'beds' is used through its functions")
  m <- pex_test_des()
  m$calculations <- data.frame(name = "x2", expression = "unlist(2)")
  expect_des_check(m, "Calculations", "'unlist' is not allowed in formulas")
})

test_that("a \"poisgamma\" draw without obs_time warns, in items that hold its list", {
  m <- pex_test_des()
  m$items <- rbind(m$items, data.frame(
    name = c("z1", "z2", "z3", "z4"), description = "", level = "patient", output = FALSE,
    expression = c("draw_tte(1, \"poisgamma\", 0.5)", "rpoisgamma(1, 0.5, 2)",
                   "draw_tte(1, \"poisgamma\", 0.5, obs_time = 1)", "rpoisgamma(1, 0.5, 2, 10)")))
  m$reactions$condition[4] <- "length(unlist(draw_tte(1, \"poisgamma\", 0.5, 2))) > 0"
  expect_identical(nrow(des_checks(m)), 0L)
  w <- des_checks(m, "warning")$message
  expect_identical(sum(grepl("obs_time", w)), 3L)
  expect_match(w, "^Item 'z1': draw_tte\\(\\) with \"poisgamma\" gives the times", all = FALSE)
  expect_match(w, "^Item 'z2': rpoisgamma\\(\\) gives the times", all = FALSE)
  expect_match(w, "^Reactions row 4 \\(event 'check'\\): draw_tte\\(\\) with \"poisgamma\"",
               all = FALSE)
})

test_that("rpoisgamma()'s return_ind_rate and return_df are refused before the run", {
  m <- recurrent_model("unlist(rpoisgamma(1, 0.5, 2, obs_time = 4, return_ind_rate = TRUE))")
  expect_des_check(m, "Items", paste0("rpoisgamma\\(\\): return_ind_rate makes it return more ",
                                      "than the times; remove it\\.$"))
  m$items$expression[1] <- "unlist(rpoisgamma(1, 0.5, obs_time = 4, return_df = FALSE))"
  expect_des_check(m, "Items", "rpoisgamma\\(\\): return_df makes it return more")
  m$items$expression[1] <- "unlist(rpoisgamma(1, 0.5, 2, 4, 50, 1, TRUE))"
  expect_des_check(m, "Items", "rpoisgamma\\(\\): return_ind_rate makes it return more")
  m$items$expression[1] <- "unlist(rpoisgamma(1, 0.5, obs_time = 4, return_i = TRUE))"
  expect_des_check(m, "Items", "rpoisgamma\\(\\): return_ind_rate makes it return more")
  m$items$expression[1] <- "unlist(rpoisgamma(1, 0.5, obs_time = 4, rate2 = 1))"
  expect_des_check(m, "Items", "rpoisgamma\\(\\): unused argument \\(rate2 = 1\\)")
  m$items$expression[1] <- "unlist(rpoisgamma(1, 0.5, 2, obs_time = 4, t_reps = 50))"
  expect_identical(nrow(des_checks(m)), 0L)
})

test_that("an item kept for each patient stops the run where it is not one number", {
  draw <- "unlist(draw_tte(1, \"poisgamma\", 0.5, obs_time = 4))"
  m <- recurrent_model(draw)
  m$items$output[1] <- TRUE
  expect_des_check(m, "Run", paste0("patient [0-9]+, at the start\\): item 'times' is kept for ",
                                    "each patient, so it must be one number, not "))
  m <- recurrent_model(draw)
  m$items <- rbind(m$items, data.frame(name = "left", description = "",
                                       level = "patient_strategy", expression = "0",
                                       output = TRUE))
  m$reactions <- rbind(m$reactions, data.frame(
    event = "exacerbation", strategy = "", action = "set", target = "left",
    expression = "times[times > time]", condition = ""))
  expect_des_check(m, "Run", paste0("event 'exacerbation', time [^)]+\\): item 'left' is kept ",
                                    "for each patient, so it must be one number, not "))
  m <- recurrent_model(draw)
  m$items <- rbind(m$items, data.frame(name = "first", description = "", level = "patient",
                                       expression = "c(times, NA)[1]", output = TRUE))
  expect_identical(nrow(des_checks(m)), 0L)
  r <- pex_run(m)
  none <- r$patients$cost_undisc == 0
  expect_true(any(none))
  expect_true(all(is.na(r$patients$first[none])))
  expect_true(all(r$patients$first[!none] > 0 & r$patients$first[!none] <= 4))
})

test_that("a simulation stops where a patient's events pass the most that a strategy allows", {
  local_mocked_bindings(.max_events = 50L)
  m <- pex_model(
    type = "des", settings = pex_settings(patients = 2L), strategies = "All",
    items = data.frame(name = c("q", "c"), level = "patient_strategy", expression = c("1", "0")),
    events = data.frame(name = c("start", "visit")),
    reactions = data.frame(event = c("", "", "visit"), action = "schedule",
                           target = c("start", "visit", "visit"),
                           expression = c("0", "1", "time")),
    outcomes = data.frame(variable = c("q", "c"), kind = c("qaly", "cost")))
  expect_error(pex_run(m), paste0(
    "The simulation stopped (base case, strategy 'All', patient 1, event 'visit', time 1): ",
    "The patient has had more than 50 events in this strategy: a reaction may schedule ",
    "events again and again, or no event may end the simulation, as death does."), fixed = TRUE)
})

test_that("qpiecewise() draws times from rates that change at given times", {
  u <- c(0.05, 0.3, 0.7, 0.99)
  expect_equal(qpiecewise(u, 0, 0.2), qexp(u, 0.2))
  H <- -log1p(-u)
  expect_equal(qpiecewise(u, c(0, 2), c(0.1, 0.5), from = 1),
               ifelse(H <= 0.1, H / 0.1, 1 + (H - 0.1) / 0.5))
  expect_equal(qpiecewise(u, c(0, 2), c(0.1, 0.5), from = 1, hr = 2),
               qpiecewise(u, c(0, 2), c(0.2, 1), from = 1))
  expect_identical(qpiecewise(c(0, 1), c(0, 1), c(0.1, Inf)), c(0, 1))
  expect_identical(qpiecewise(0.5, c(0, 1), c(0.1, 0)), Inf)
  expect_identical(qpiecewise(0.5, 0, 0.1, hr = 0), Inf)
  expect_error(qpiecewise(0.5, c(0, 1), c(0.1, 0.2), from = -1), "'from' must be")
  expect_error(qpiecewise(0.5, c(1, 0), c(0.1, 0.2)), "'times' must increase")
  expect_error(qpiecewise(1.5, 0, 0.1), "'u' must be")
  expect_error(qpiecewise(0.5, 0, -0.1), "'rates' must be 0 or more")
})

test_that("hpiecewise() and qpiecewise(hazard =) give back each other's times (D390)", {
  times <- c(0, 2, 5)
  rates <- c(0.1, 0.5, 0.2)
  expect_equal(hpiecewise(1, 6, times, rates), 0.1 + 1.5 + 0.2)
  expect_equal(hpiecewise(1, 6, times, rates, hr = 2), 2 * 1.8)
  expect_identical(hpiecewise(3, 3, times, rates), 0)
  expect_identical(hpiecewise(3, Inf, times, rates), Inf)
  expect_identical(hpiecewise(3, Inf, times, rates, hr = 0), 0)
  expect_identical(hpiecewise(0, 2, c(0, 1), c(0.1, Inf)), Inf)
  from <- c(0, 1.5, 4)
  to <- from + c(0.3, 2.2, 9)
  h <- hpiecewise(from, to, times, rates, hr = 1.7)
  expect_equal(qpiecewise(times = times, rates = rates, from = from, hr = 1.7, hazard = h),
               to - from)
  u <- c(0.05, 0.3, 0.99)
  expect_equal(qpiecewise(times = times, rates = rates, from = 1, hazard = -log1p(-u)),
               qpiecewise(u, times, rates, from = 1))
  expect_lt(qpiecewise(times = times, rates = rates, hazard = 44), Inf)
  expect_error(hpiecewise(3, 2, times, rates), "'to' must be at or after 'from'")
  expect_error(qpiecewise(0.5, times, rates, hazard = 1), "not both")
  expect_error(qpiecewise(times = times, rates = rates, hazard = -1), "'hazard' must be")
})

test_that("qtimecov() gives no warning about its steps, and refuses dt or max_time of 0", {
  m <- pex_test_des()
  m$items <- rbind(m$items, data.frame(
    name = c("z1", "z2", "z3", "z4", "z5", "z6"), description = "", level = "patient",
    output = FALSE,
    expression = c("qtimecov(0.4, 1.5, 8 + at, dist = \"weibull\", dt = 1)",
                   "qtimecov(0.4, 1.5, 8, \"weibull\", 0.5)",
                   "qtimecov(0.4, 1.5, 8, dist = \"weibull\")",
                   "qtimecov(0.4, 2, 0.2, dist = \"gamma\", dt = 0.1)",
                   "qtimecov(0.4, 0.1 + 0.01 * floor(at), dt = 1)",
                   "qtimecov(0.4, 2, 0.2, dist = \"gamma\", dt = cost_check / 100)")))
  m$reactions <- rbind(m$reactions, data.frame(
    event = "check", strategy = "", action = "set", target = "c_inst",
    expression = c("cost_check", "cost_check + qtimecov(0.4, 10, 3, dist = \"norm\", dt = 0.05)"),
    condition = c("qtimecov(0.4, 2, 0.7, dist = \"lnorm\", dt = 1) > 1", "")))
  expect_identical(nrow(des_checks(m)), 0L)
  expect_false(any(grepl("qtimecov", des_checks(m, "warning")$message)))
  for (arg in c("dt = 0", "dt = -1", "max_time = 0", "max_time = -5")) {
    bad <- m
    bad$reactions$expression[3] <- paste0("qtimecov(0.4, 0.1, ", arg, ")")
    expect_des_check(bad, "Reactions",
                     paste0("qtimecov\\(\\): ", sub(" .*", "", arg), " must be a number of years above 0"))
  }
  bad <- m
  bad$reactions$expression[3] <- "qtimecov(0.4, 0.1, dt = 1e-9)"
  expect_des_check(bad, "Reactions",
                   "qtimecov\\(\\): from start_time to max_time is more than a million steps")
  bad$reactions$expression[3] <- "qtimecov(0.4, 0.1, start_time = 120)"
  expect_des_check(bad, "Reactions", paste0("qtimecov\\(\\): start_time must be a number of ",
                                            "years, 0 or more and before max_time \\(100\\), ",
                                            "not 120\\."))
  bad <- m
  bad$reactions$condition[12] <- "qtimecov(0.4, 0.1, max_time = Inf) > 1"
  expect_des_check(bad, "Reactions", paste0("^Reactions row 12 .*, condition: qtimecov\\(\\): ",
                                            "max_time must be a number of years above 0 and ",
                                            "below Inf, not Inf"))
  bad <- m
  bad$items$expression[bad$items$name == "z2"] <- "qtimecov(0.4, 1.5, 8, \"weibull\", 0)"
  expect_des_check(bad, "Items",
                   "^Item 'z2': qtimecov\\(\\): dt must be a number of years above 0, not 0")
  # Steps that are not numbers are checked as the run reaches them.
  as_run <- c("dt = +0" = "dt must be a number of years above 0, not 0.",
              "dt = cost_check * 0" = "dt must be a number of years above 0, not 0.",
              "max_time = cost_check / 0" =
                "max_time must be a number of years above 0 and below Inf, not Inf.")
  for (arg in names(as_run)) {
    bad <- m
    bad$reactions$expression[3] <- paste0("qtimecov(0.4, 0.1, ", arg, ")")
    ch <- des_checks(bad)
    expect_identical(paste(ch$section, ch$message), paste0(
      "Run The simulation stopped (base case, strategy 'A', patient 1, at the start): ",
      "qtimecov(): ", as_run[[arg]]), info = arg)
  }
  checked <- .pex_qtimecov_checked(.pex_des_rename(quote(qtimecov(luck, r, start_time = time))))
  expect_match(deparse1(checked), "^local\\(\\{")
})

test_that("qtimecov() takes \"weibullPH\", whose b multiplies the cumulative hazard", {
  expect_identical(
    deparse1(.pex_des_rename(quote(qtimecov(luck, 1.5, 0.05 * hr^at, dist = "weibullPH")))),
    paste0("qtimecov(luck = luck, a_fun = function(.time) 1.5, b_fun = function(.time) 0.05 * ",
           "hr^.time, dist = \"weibullPH\")$tte"))
  m <- pex_test_des()
  # Within its first step of dt, qtimecov() gives the curve's own quantile.
  m$reactions$expression[3] <- "qtimecov(0.4, 1.5, 0.05, dist = \"weibullPH\", dt = 10)"
  expect_identical(nrow(des_checks(m)), 0L)
  expect_false(any(grepl("qtimecov", des_checks(m, "warning")$message)))
  expect_equal(pex_run(m)$summary$ly_undisc, c((-log(0.6) / 0.05)^(1 / 1.5) - 1, 3))
  bad <- m
  bad$reactions$expression[3] <- "qtimecov(0.4, 1.5, dist = \"weibullPH\")"
  expect_des_check(bad, "Reactions", "'weibullPH' needs its second parameter, b")
  bad$reactions$expression[3] <- "qtimecov(0.4, 1.5, 0.05, dist = \"weibullph\")"
  expect_des_check(bad, "Reactions", "'weibull', 'weibullPH', 'llogis'")
})

test_that("qtimecov()'s luck, a and b are checked before the run and as it runs", {
  m <- pex_test_des()
  with_row3 <- function(f) {
    m$reactions$expression[3] <- f
    m
  }
  refused <- c(
    "qtimecov(0.4, -0.1)" =
      "'exp': a \\(the rate\\) must be a number of 0 or more and below Inf, not -0\\.1\\.$",
    "qtimecov(0.4, Inf)" = "'exp': a \\(the rate\\) .* not Inf\\.$",
    "qtimecov(0.4, 0, 0.2, dist = \"gamma\")" =
      "'gamma': a \\(the shape\\) must be a number above 0 and below Inf, not 0\\.$",
    "qtimecov(0.4, 2, 0, dist = \"gamma\")" = "'gamma': b \\(the rate\\) must be a number above 0",
    "qtimecov(0.4, Inf, 0.7, dist = \"lnorm\")" = paste0(
      "'lnorm': a \\(the mean of the log of the time\\) must be a number between -Inf and Inf, ",
      "not Inf\\.$"),
    "qtimecov(0.4, 2, 0, dist = \"lnorm\")" =
      "'lnorm': b \\(the SD of the log of the time\\) must be a number above 0",
    "qtimecov(0.4, 10, -3, dist = \"norm\")" =
      "'norm': b \\(the SD\\) must be a number above 0 and below Inf, not -3\\.$",
    "qtimecov(0.4, 0, 8, dist = \"weibull\")" =
      "'weibull': a \\(the shape\\) must be a number above 0",
    "qtimecov(0.4, 1.5, Inf, dist = \"weibull\")" =
      "'weibull': b \\(the scale\\) must be a number above 0",
    "qtimecov(0.4, -1, 0.05, dist = \"weibullPH\")" =
      "'weibullPH': a \\(the shape\\) must be a number above 0",
    "qtimecov(0.4, 1.5, -0.05, dist = \"weibullPH\")" =
      "'weibullPH': b \\(the scale\\) must be a number of 0 or more and below Inf, not -0\\.05\\.$",
    "qtimecov(0.4, 2, 0, dist = \"llogis\")" =
      "'llogis': b \\(the scale\\) must be a number above 0",
    "qtimecov(0.4, Inf, 0.05, dist = \"gompertz\")" =
      "'gompertz': a \\(the shape\\) must be a number between -Inf and Inf, not Inf\\.$",
    "qtimecov(0.4, 0.1, -0.05, dist = \"gompertz\")" =
      "'gompertz': b \\(the rate\\) must be a number of 0 or more",
    "qtimecov(1.5, 0.1)" =
      "qtimecov\\(\\): luck must be a number of 0 or more and below 1, not 1\\.5\\.$",
    "qtimecov(-0.1, 0.1)" = "luck must be a number of 0 or more and below 1, not -0\\.1\\.$")
  for (f in names(refused)) expect_des_check(with_row3(f), "Reactions", refused[[f]])
  for (f in c("qtimecov(0, 0.1)", "qtimecov(0.4, 0)", "qtimecov(0.4, 1.5, 0, dist = \"weibullPH\")",
              "qtimecov(0.4, 0.1, 0, dist = \"gompertz\")",
              "qtimecov(0.4, 0, 0.05, dist = \"gompertz\")",
              "qtimecov(0.4, -0.2, 0.05, dist = \"gompertz\")",
              "qtimecov(0.4, -1, 3, dist = \"norm\")")) {
    expect_identical(nrow(des_checks(with_row3(f))), 0L, info = f)
  }
  expect_des_check(with_row3("qtimecov(0.4, 0.1 - 0.05 * at, dt = 1)"), "Run", paste0(
    "\"exp\": a \\(the rate\\) must be a finite number of 0 or more, not -0\\.05, at time ",
    "3\\."))
  expect_des_check(with_row3("qtimecov(0.5 + 1, 0.1)"), "Run",
                   "qtimecov\\(\\): luck must be a number of 0 or more and below 1, not 1\\.5\\.")
  later <- with_row3("qtimecov(0.4, 0.2 * (at >= 5), dt = 1)")
  expect_identical(nrow(des_checks(later)), 0L)
  expect_equal(pex_run(later)$summary$ly_undisc, c(5 + qexp(0.4, 0.2) - 1, 3))
  mixed <- with_row3("qtimecov(0.4, 1.5, 0.05 + 0 * at, dist = \"weibullPH\", dt = 10)")
  code <- paste(deparse(.pex_des_prepare(mixed)$init[[1]]$expr), collapse = " ")
  expect_match(code, "a_fun = function(.time) 1.5,", fixed = TRUE)
  expect_match(code, "b_fun = function\\(\\.time\\) 0\\.05 \\+\\s+0 \\* \\.time")
  expect_false(grepl(".pex_value", code, fixed = TRUE))
  expect_match(pex_to_r_script(mixed), "luck must be a number of 0 or more and below 1",
               fixed = TRUE)
  # Text would make WARDEN's compiled code stop, or R abort in a debug build.
  expect_des_check(with_row3("qtimecov(0.4, 1.5, paste0(\"0.05\"), dist = \"weibullPH\")"), "Run",
                   paste0("\"weibullPH\": b \\(the scale\\) must be a finite number of 0 or ",
                          "more, not the text \"0\\.05\", at time 0\\."))
})

test_that("times, compiled helpers' arguments and outcomes are checked before WARDEN's code", {
  m <- pex_test_des()
  it <- m$items
  it[4, ] <- it[3, ]
  it$name[4] <- "t_text"
  it$expression[4] <- "paste0(4)"
  m$items <- it
  row <- function(k, f) {
    m$reactions$expression[k] <- f
    m
  }
  r <- m$reactions
  r[12, ] <- r[4, ]
  r$action[12] <- "schedule"
  r$target[12] <- "check2"
  sched <- function(f) {
    r$expression[12] <- f
    m$reactions <- r
    m
  }
  rule <- "must be one number, or Inf if it does not happen, not "
  start <- c("paste0(5)" = "\"5\"", "c(5, 6)" = "c\\(5, 6\\)", "5 > 1" = "TRUE",
             "c()" = "NULL", "if (patients > 0) NA else 5" = "NA", "t_text" = "\"4\"")
  for (f in names(start)) {
    expect_des_check(row(3, f), "Run", paste0("at the start\\): the time of event 'death' ", rule,
                                              start[[f]], "\\.$"))
  }
  for (f in c("\"5\"", "TRUE", "NA")) {
    expect_des_check(row(3, f), "Reactions", paste0(
      "^Reactions row 3 \\(at the start\\), formula: the time of event 'death' ", rule,
      if (f == "\"5\"") "\"5\"" else f, "\\.$"))
  }
  expect_des_check(sched("paste0(time + 1)"), "Run",
                   paste0("event 'check', time 1\\): the time of event 'check2' ", rule, "\"2\""))
  expect_des_check(sched("c(time + 1, time + 2)"), "Run", paste0(rule, "c\\(2, 3\\)\\.$"))
  changed <- c("paste0(time + 3)" = "\"4\"", "c(time + 3, 50)" = "c\\(4, 50\\)",
               "time > 0" = "TRUE", "t_text" = "\"4\"")
  for (f in names(changed)) {
    expect_des_check(row(6, f), "Run", paste0("strategy 'B', patient 1, event 'check', time 1\\): ",
                                              "the new time of event 'death' ", rule,
                                              changed[[f]], "\\.$"))
  }
  base <- pex_run(m)$summary
  for (f in c("c(a = time + 3)", "time + 3")) {
    expect_identical(nrow(des_checks(row(6, f))), 0L, info = f)
    expect_equal(pex_run(row(6, f))$summary$ly_undisc, base$ly_undisc, info = f)
  }
  expect_equal(pex_run(sched("c(a = time + 1)"))$summary$cost_undisc,
               pex_run(sched("time + 1"))$summary$cost_undisc)
  numbers <- "must be a number or numbers, not "
  refused <- c(
    "5 + qcond_exp(0.5, \"0.1\")" = paste0("qcond_exp\\(\\): rate ", numbers, "\"0\\.1\"\\.$"),
    "5 + qcond_exp(TRUE, 0.1)" = paste0("qcond_exp\\(\\): rnd ", numbers, "TRUE\\.$"),
    "5 + qcond_weibull(0.5, 2, NA, 0)" = paste0("qcond_weibull\\(\\): scale ", numbers, "NA"),
    "5 + qcond_lnorm(0.5, 1, 0.5)" = "qcond_lnorm\\(\\) needs its argument 'lower_bound'\\.$",
    "5 + qcond_exp(0.5, 0.1, 2)" = "qcond_exp\\(\\): unused argument",
    "5 + luck_adj(1, 0.9, 0.5, condq = NA)" = "luck_adj\\(\\): condq must be TRUE or FALSE, not NA",
    "5 + luck_adj(1, 0.9, 0.5, condq = 1)" = "luck_adj\\(\\): condq must be TRUE or FALSE, not 1")
  for (f in names(refused)) expect_des_check(row(3, f), "Reactions", refused[[f]])
  as_run <- c(
    "5 + qcond_exp(0.5, paste0(0.1))" = paste0("qcond_exp\\(\\): rate ", numbers, "\"0\\.1\"\\.$"),
    "5 + qcond_exp(c(), 0.1)" = paste0("qcond_exp\\(\\): rnd ", numbers, "NULL\\.$"),
    "5 + qcond_exp(0.5, t_text)" = paste0("qcond_exp\\(\\): rate ", numbers, "\"4\"\\.$"),
    "5 + luck_adj(1, 0.9, 0.5, condq = c(TRUE, FALSE))" =
      "luck_adj\\(\\): condq must be TRUE or FALSE, not c\\(TRUE, FALSE\\)\\.$")
  for (f in names(as_run)) expect_des_check(row(3, f), "Run", as_run[[f]])
  expect_identical(nrow(des_checks(row(3, "5 + luck_adj(1, 0.9, 0.5, condq = patients > 1)"))),
                   0L)
  drawn <- pex_run(row(3, "1 + qcond_exp(runif(1), 1 / cost_check)"))$summary
  by_hand <- pex_run(row(3, "1 + -log1p(-runif(1)) / (1 / cost_check)"))$summary
  expect_equal(drawn$ly_undisc, by_hand$ly_undisc)
  outcome <- c("paste0(cost_check)" = "\"50\"", "c(cost_check, 1)" = "c\\(50, 1\\)",
               "cost_check[0]" = "numeric\\(0\\)")
  for (f in names(outcome)) {
    expect_des_check(row(4, f), "Run", paste0(
      "an outcome is missing or not one number: c_on = 100, c_inst = ", outcome[[f]],
      ", q_on = 1$"))
  }
  expect_identical(nrow(des_checks(row(4, "cost_check > 0"))), 0L)
  read <- function(model) {
    prep <- .pex_des_prepare(model)
    at_start <- lapply(prep$init, \(s) extract_elements_from_list(ast_as_list(s$expr)))
    rows <- as.data.frame(extract_from_reactions(prep$react))
    list(lapply(at_start, \(d) d[, c("name", "type", "conditional_flag")]),
         rows[, c("event", "name", "type", "conditional_flag")])
  }
  checked <- row(6, "max(time + 3, time)")
  checked$reactions$expression[3] <- "1 + qcond_exp(runif(1), 1 / cost_check)"
  expect_identical(read(checked), read(m))
  script <- pex_to_r_script(checked)
  expect_match(gsub("\\s+", " ", script), "list(.value = max(curtime + 3, curtime))",
               fixed = TRUE)
  expect_match(script, "the new time of event 'death' must be one number", fixed = TRUE)
  expect_match(script, "qcond_exp(): rnd must be a number or numbers", fixed = TRUE)
  expect_false(grepl(".pex_", script, fixed = TRUE))
  expect_match(paste(deparse(.pex_des_prepare(m)$react$check$react), collapse = " "),
               "modify_event(c(death = 4), create_if_missing = FALSE)", fixed = TRUE)
})

test_that("a random stream's number, a shared value's amount and adj_val()'s values are checked", {
  row <- function(m, k, f) {
    m$reactions$expression[k] <- f
    m
  }
  st <- pex_test_des_stream()
  drawn <- "the last number drawn from the random stream 's' must be one number from 0 to 1, not "
  written <- c("1.5" = "1\\.5", "-0.2" = "-0\\.2", "\"0.5\"" = "\"0\\.5\"", "TRUE" = "TRUE",
               "NA" = "NA")
  for (f in names(written)) {
    expect_des_check(row(st, 4, f), "Reactions", paste0(
      "^Reactions row 4 \\(event 'check'\\), formula: ", drawn, written[[f]], "\\.$"))
  }
  for (f in c("0", "1")) expect_identical(nrow(des_checks(row(st, 4, f))), 0L, info = f)
  as_run <- c("c(0.2, 0.3)" = "c\\(0\\.2, 0\\.3\\)", "cost_check > 0" = "TRUE",
              "cost_check[0]" = "numeric\\(0\\)", "paste0(0.5)" = "\"0\\.5\"", "1 + 0.5" = "1\\.5",
              "cost_check" = "50")
  for (f in names(as_run)) {
    expect_des_check(row(st, 4, f), "Run", paste0(
      "\\(base case, strategy 'A', patient 1, event 'check', time 1\\): ", drawn, as_run[[f]],
      "\\.$"))
  }
  unset <- st
  unset$reactions <- st$reactions[-4, ]
  rownames(unset$reactions) <- NULL
  expect_des_check(unset, "Run", paste0(
    "event 'check', time 1\\): random_n\\(s\\): no number has been drawn from the random ",
    "stream 's' for the patient yet; draw_n\\(s\\) draws one\\.$"))
  beds <- beds_model()
  amount <- paste0("shared_add\\(\\): the amount added to 'count' must be one finite number, ",
                   "or TRUE or FALSE, not ")
  for (x in c("NA", "Inf", "-Inf", "\"1\"")) {
    expect_des_check(row(beds, 4, paste0("shared_add(count, ", x, ")")), "Reactions",
                     paste0("^Reactions row 4 \\(event 'ill'\\), formula: ", amount, x, "\\.$"))
  }
  stops <- c("c(1, 2)" = "c\\(1, 2\\)", "waited" = "NA", "paste0(1)" = "\"1\"",
             "t_ill / 0" = "Inf", "n_seen[0]" = "numeric\\(0\\)")
  for (x in names(stops)) {
    expect_des_check(row(beds, 4, paste0("shared_add(count, ", x, ")")), "Run",
                     paste0("event 'ill', time 1\\): ", amount, stops[[x]], "\\.$"))
  }
  counted <- row(beds, 4, "shared_add(count, TRUE)")
  expect_identical(nrow(des_checks(counted)), 0L)
  expect_equal(pex_run(counted)$patients, pex_run(beds)$patients)
  m <- pex_test_des()
  adj <- function(args, k = 4) row(m, k, paste0("adj_val(", args, ")"))
  from <- "adj_val\\(\\): from must be one finite number, not "
  to <- "adj_val\\(\\): to must be one finite number, not "
  step <- "adj_val\\(\\): by, the step of time, must be one finite number above 0, not "
  rate <- paste0("adj_val\\(\\): discount must be a discount rate, one number of 0 or more and ",
                 "below 1, such as discount_effects, not ")
  before <- c(
    "\"1\", 3, 1, cost_check" = paste0(from, "\"1\""),
    "time, NA, 1, cost_check" = paste0(to, "NA"),
    "time, Inf, 1, cost_check" = paste0(to, "Inf"),
    "time, 3, 0, cost_check" = paste0(step, "0"),
    "time, 3, -1, cost_check" = paste0(step, "-1"),
    "time, 3, Inf, cost_check" = paste0(step, "Inf"),
    "time, 3, TRUE, cost_check" = paste0(step, "TRUE"),
    "time, 3, 1, cost_check, \"0.035\"" = paste0(rate, "\"0\\.035\""),
    "time, 3, 1, cost_check, 1" = paste0(rate, "1"),
    "time, 3, 1, cost_check, -0.1" = paste0(rate, "-0\\.1"),
    "time, 3, 1, cost_check, NA" = paste0(rate, "NA"),
    "time, 3, 1, cost_check, TRUE" =
      paste0(rate, "TRUE \\(write vectorized = TRUE with its name\\)"))
  for (f in names(before)) {
    expect_des_check(adj(f), "Reactions", paste0("^Reactions row 4 \\(event 'check'\\), formula: ",
                                                 before[[f]], "\\.$"))
  }
  for (f in c("time, 3, 0.5, cost_check, 0", "-1, 3, 1, cost_check, 0.99")) {
    expect_identical(nrow(des_checks(adj(f))), 0L, info = f)
  }
  as_run <- c(
    "time, paste0(3), 1, cost_check" = paste0(to, "\"3\""),
    "time, c(2, 3), 1, cost_check" = paste0(to, "c\\(2, 3\\)"),
    "time, cost_check / 0, 1, cost_check" = paste0(to, "Inf"),
    "c(time, 0), 3, 1, cost_check" = paste0(from, "c\\(1, 0\\)"),
    "time, 3, 1 - cost_check, cost_check" = paste0(step, "-49"),
    "time, 3, 0 * cost_check, cost_check" = paste0(step, "0"),
    "time, 3, 1, cost_check, paste0(0.035)" = paste0(rate, "\"0\\.035\""),
    "time, 3, 1, cost_check, cost_check / 10" = paste0(rate, "5"),
    "time, 3, 1, cost_check, discount_costs + 1" = paste0(rate, "1"))
  for (f in names(as_run)) {
    expect_des_check(adj(f), "Run", paste0("event 'check', time 1\\): ", as_run[[f]], "\\.$"))
  }
  expect_des_check(adj("time, next_event_time(), 1, cost_check", k = 10), "Run", paste0(
    "event 'death', time 5\\): ", to, "numeric\\(0\\) \\(next_event_time\\(\\) gives no time ",
    "at a patient's last event, and Inf when the events left never happen\\)\\.$"))
  # As WARDEN, the checks leave by and discount alone when to is from.
  expect_identical(nrow(des_checks(adj("time, time + 0, 1 - cost_check, cost_check, paste0(1)"))),
                   0L)
  checked <- row(row(st, 4, "0.5 / 2"), 5, paste(
    "adj_val(time + 0 * cost_check, 2 + 1, 2 - 1, cost_check, discount_costs * 1) +",
    "4 * random_n(s)"))
  expect_identical(nrow(des_checks(checked)), 0L)
  expect_identical(pex_run(checked)$summary, pex_run(st)$summary)
  read <- function(model) {
    rows <- as.data.frame(extract_from_reactions(.pex_des_prepare(model)$react))
    rows[, c("event", "name", "type", "conditional_flag")]
  }
  expect_identical(read(checked), read(st))
  expect_identical(read(row(beds, 4, "shared_add(count, 2 - 1)")), read(beds))
  script <- pex_to_r_script(checked)
  expect_match(script, "must be one number from 0 to 1, not ", fixed = TRUE)
  expect_match(script, "no number has been drawn from the random stream 's'", fixed = TRUE)
  expect_match(script, "adj_val(): by, the step of time, must be", fixed = TRUE)
  expect_false(grepl(".pex_", script, fixed = TRUE))
})

test_that("rpoisgamma()'s count, time observed and repetitions as text stop in plain words (D415)", {
  m <- pex_example("ssd_sim")
  k <- which(m$items$name == "time_death")
  for (x in c('rpoisgamma("a", 0.5, 1)', 'rpoisgamma(1, 0.5, 1, "o")',
              'rpoisgamma(1, 0.5, 1, 1, "x")')) {
    m$items$expression[k] <- x
    expect_error(pex_run(m), "must be one number, not", fixed = TRUE)
  }
})

test_that("the first patient's draws stop at parameters that are not one number for each draw", {
  m <- pex_test_des()
  row <- function(k, f) {
    m$reactions$expression[k] <- f
    m
  }
  item <- function(f, level = "patient") {
    m$items <- rbind(m$items, data.frame(name = "z1", description = "", level = level,
                                         output = FALSE, expression = f))
    m
  }
  at <- "Run The simulation stopped (base case, strategy 'A', patient 1, "
  ch <- des_checks(row(3, "5 + rexp(1, c(0.1, 0.2))"))
  expect_identical(paste(ch$section, ch$message),
                   paste0(at, "at the start): rexp(): rate must be one number, not c(0.1, 0.2)."))
  ch <- des_checks(row(4, "sum(rnorm(3, c(1, 2), 1))"))
  expect_identical(paste(ch$section, ch$message), paste0(
    at, "event 'check', time 1): rnorm(): mean must be one number, or one for each of the 3 ",
    "draws, not c(1, 2)."))
  stops <- c("5 + rexp(1, cost_check > 0)" = "rexp(): rate must be one number, not TRUE.",
             "5 + draw_tte(1, \"exp\", -log(c(cost_check, cost_on)))" =
               "draw_tte(): coef1 must be one number, not c(-3.9",
             "5 + rgamma(1, 2, scale = paste0(cost_check))" =
               "rgamma(): scale must be one number, not \"50\".")
  for (f in names(stops)) expect_match(des_checks(row(3, f))$message, stops[[f]], fixed = TRUE)
  stops <- c("draw_tte(2, \"poisgamma\", c(0.5, 1) * cost_check / 50, 2)" =
               "draw_tte(): coef1 must be one number, not c(0.5, 1).",
             "rpoisgamma(2, c(0.5, 1) * cost_check / 50, 2)" =
               "rpoisgamma(): rate must be one number, not c(0.5, 1).")
  for (f in names(stops)) expect_match(des_checks(item(f))$message, stops[[f]], fixed = TRUE)
  expect_match(des_checks(item("runif(1, c(0, cost_check))", "run"))$message,
               "runif(): min must be one number, not c(0, 50).", fixed = TRUE)
  for (f in c("sum(rnorm(2, c(1, 2), 1)) + rexp(1, 2) + rbeta(1, 2, 3, ncp = 1)",
              "sum(rgamma(2, c(1, 2))) + draw_tte(1, \"exp\", -1) + rnbinom(1, 2, mu = 3)")) {
    expect_identical(nrow(des_checks(row(4, f))), 0L, info = f)
  }
  expect_identical(nrow(des_checks(item("draw_tte(1, \"mvnorm\", c(1, 2), diag(2))"))), 0L)
  expect_match(deparse1(.pex_draws_checked(quote(stats::rexp(1, r)))),
               "^\\(if \\(pat_i == 1L\\) function\\(n, rate\\)")
  expect_match(deparse1(.pex_draws_checked(quote(stats::rexp(1, r)), always = TRUE)),
               "^\\(function\\(n, rate\\)")
  expect_match(pex_to_r_script(row(3, "5 + rexp(1, c(0.1, 0.2))")),
               "rexp(): rate must be one number", fixed = TRUE)
})

test_that("resource functions, release and next_event_time() are written for WARDEN's constrained engine", {
  expect_identical(deparse1(.pex_des_rename(quote(n_free(beds) + n_using(beds)))),
                   "beds$n_free() + beds$n_using()")
  expect_identical(deparse1(.pex_des_rename(quote(utilization(beds) * queue_size(beds)))),
                   "beds$utilization() * beds$queue_size()")
  expect_identical(deparse1(.pex_des_rename(quote(had_to_queue(beds) + queue_time(beds)))),
                   "beds$had_to_queue() + beds$queue_wait_time_current()")
  expect_identical(deparse1(.pex_des_rename(quote(shared_add(count, patient) + shared_value(count)))),
                   "shared_incr(count, pat_i) + count$value()")
  expect_identical(deparse1(.pex_des_rename(quote(seize(beds)))),
                   ".pex_res_seize(beds, \"beds\")")
  m <- beds_model()
  m$reactions$expression[5] <- "next_event_time() - 1"
  prep <- .pex_des_prepare(m)
  code <- paste(deparse(prep$react$death$react), collapse = " ")
  expect_match(code, ".pex_res_release(beds, \"beds\", resume_event = \"ill\")", fixed = TRUE)
  ill <- gsub("\\s+", " ", paste(deparse(prep$react$ill$react), collapse = " "))
  expect_match(ill, "next_event_pt()$time - 1", fixed = TRUE)
  expect_false(grepl("next_event()", ill, fixed = TRUE))
  open <- beds_model(FALSE)
  open$reactions$expression[5] <- "next_event_time() - 1"
  expect_match(gsub("\\s+", " ", paste(deparse(.pex_des_prepare(open)$react$ill$react),
                                     collapse = " ")),
               "next_event()$time - 1", fixed = TRUE)
  blank <- beds_model()
  blank$reactions$expression[7] <- ""
  expect_match(paste(deparse(.pex_des_prepare(blank)$react$death$react), collapse = " "),
               ".pex_res_release(beds, \"beds\")", fixed = TRUE)
  args <- .pex_des_args(.pex_des_prepare(beds_model()), rbind(.pex_base_values(beds_model())))
  expect_true(args$constrained)
  ca <- paste(deparse(args$common_all_inputs), collapse = " ")
  expect_match(ca, "beds <- resource_discrete(2)", fixed = TRUE)
  expect_match(ca, "count <- shared_input(0, constrained = TRUE)", fixed = TRUE)
  expect_lt(regexpr("drq <-", ca, fixed = TRUE), regexpr("resource_discrete", ca, fixed = TRUE))
  expect_false(.pex_des_args(.pex_des_prepare(beds_model(FALSE)),
                             rbind(.pex_base_values(beds_model(FALSE))))$constrained)
  expect_match(paste(deparse(.pex_des_args(.pex_des_prepare(beds_model(FALSE)),
                                           rbind(.pex_base_values(beds_model(FALSE))))$
                               common_all_inputs), collapse = " "),
               "count <- shared_input(0, constrained = FALSE)", fixed = TRUE)
})

test_that("patients share two beds in a constrained simulation, as worked by hand", {
  res <- pex_run(beds_model())
  # Patient 3 queues at 3, gets patient 1's bed at 3.2 and dies at 3.5;
  # patient 4 gets the bed patient 3 leaves.
  expect_equal(res$summary$ly_undisc, rep((2.2 + 8 + 0.5 + 6) / 4, 2))
  a <- res$patients[res$patients$strategy == "A", ]
  expect_equal(a$n_seen, c(1, 2, 4, 5))
  expect_equal(a$waited, c(NA, NA, 0.2, NA))
  expect_identical(res$events$count[res$events$strategy == "A"], c(5L, 4L))
  expect_error(pex_run(beds_model(FALSE)), "The patients do not share the resources")
  # Four beds do not run out: nobody waits.
  four <- beds_model()
  four$parameters$value <- 4
  open <- pex_run(four)
  expect_equal(open$summary$ly_undisc, rep((2.2 + 8 + 7 + 6) / 4, 2))
  expect_true(all(is.na(open$patients$waited)))
  # A one-way analysis of the number of beds.
  dsa <- beds_model()
  dsa$parameters$dsa_low <- 1
  dsa$parameters$dsa_high <- 4
  runs <- pex_run_dsa(dsa)$runs
  expect_equal(runs$ly[runs$bound == "high"], open$summary$ly_undisc)
})

test_that("a run stops when a resource's number of units is not a whole number", {
  half <- beds_model(units = "n_beds + 0.5")
  expect_error(pex_run(half), "Resource 'beds'.*whole number of at least 0")
  neg <- beds_model(units = "-1")
  expect_error(pex_run(neg), "Resource 'beds'.*whole number of at least 0")
  start <- beds_model()
  start$resources$expression[2] <- "log(-1)"
  expect_error(suppressWarnings(pex_run(start)), "Resource 'count'.*number")
  dsa <- beds_model()
  dsa$parameters$dsa_low <- 1.5
  dsa$parameters$dsa_high <- 3
  expect_error(pex_run_dsa(dsa), "Resource 'beds'.*n_beds")
})

test_that("what each event changes lists the releases of resources", {
  m <- beds_model()
  fx <- pex_event_effects(m)
  rel <- fx[fx$action == "release", ]
  expect_identical(rel$type, "resource")
  expect_identical(rel$name, "beds")
  expect_identical(rel$definition, "ill")
  s <- .pex_event_summary(m, "A")
  expect_named(s, c("Event", "Schedules", "Changes the time of", "Removes", "Sets", "Releases",
                    "Ends the simulation"))
  expect_identical(s$Releases, c("", "", "beds (the next patient in its queue: ill)"))
  blank <- m
  blank$reactions$expression[7] <- ""
  expect_identical(.pex_event_summary(blank, "A")$Releases, c("", "", "beds"))
  svg <- pex_diagram_svg(m)
  expect_match(svg, "next in the queue", fixed = TRUE)
  expect_false(grepl("next in the queue", pex_diagram_svg(blank), fixed = TRUE))
})

test_that("the R script of a constrained model runs its base case", {
  m <- beds_model()
  script <- pex_to_r_script(m)
  expect_match(script, "constrained = TRUE,", fixed = TRUE)
  expect_match(script, "beds <- resource_discrete(2)", fixed = TRUE)
  expect_false(grepl("constrained", pex_to_r_script(pex_test_des())))
  lines <- strsplit(script, "\n", fixed = TRUE)[[1]]
  lines <- lines[!grepl("^library\\(", lines)]
  env <- new.env(parent = globalenv())
  capture.output(suppressMessages(eval(parse(text = lines), envir = env)))
  expect_identical(unname(env$results[[1]][[1]]$total_lys_undisc),
                   pex_run(m)$summary$ly_undisc)
})

test_that("WARDEN's constrained article is reproduced exactly, constrained or not", {
  m <- pex_example("beds_sim")
  expect_identical(nrow(des_checks(m)), 0L)
  m$settings$patients <- 300L
  m$resources$expression[1] <- "195"
  same <- function(ours, theirs) {
    for (w in list(c("cost", "total_costs"), c("qaly", "total_qalys"), c("ly", "total_lys"),
                   c("cost_undisc", "total_costs_undisc"),
                   c("qaly_undisc", "total_qalys_undisc"))) {
      expect_identical(ours$summary[[w[1]]], unname(theirs[[w[2]]][ours$summary$strategy]))
    }
  }
  res <- pex_run(m)
  ref <- pex_constrained_vignette(300L, 195L)[[1]][[1]]
  same(res, ref)
  md <- as.data.frame(ref$merged_df)
  queued <- tapply(md$had_to_queue, list(md$arm, md$pat_id), max)
  expect_equal(c(tapply(res$patients$queued, res$patients$strategy, mean)[c("int", "noint")]),
               rowMeans(queued)[c("int", "noint")])
  expect_gt(mean(res$patients$queued[res$patients$strategy == "noint"]), 0.05)
  waits <- tapply(md$time_in_queue, list(md$arm, md$pat_id), \(x) x[length(x)])
  expect_equal(res$patients$time_in_queue[res$patients$strategy == "noint"],
               unname(waits["noint", ]))
  # Resources in a model that is not constrained are refused (D392); with a
  # bed for each patient, the constrained run is WARDEN's run that is not.
  open <- m
  open$settings$constrained <- FALSE
  expect_error(pex_run(open), "the model is not constrained")
  ref_open <- pex_constrained_vignette(300L, 195L, constrained = FALSE)[[1]][[1]]
  roomy <- m
  roomy$resources$expression[1] <- "300"
  s <- pex_run(roomy)$summary
  expect_equal(s$cost, unname(ref_open$total_costs[s$strategy]))
  expect_equal(s$qaly, unname(ref_open$total_qalys[s$strategy]))
})

test_that("the constrained article's one-way analysis and repeated runs are WARDEN's exactly", {
  m <- pex_example("beds_sim")
  one_way <- m
  one_way$settings$patients <- 50L
  one_way$settings$discount_costs <- 0.03
  one_way$settings$discount_effects <- 0.03
  one_way$resources$expression[1] <- "1000"
  one_way$items$expression[one_way$items$name == "random_seed_sicker_i"] <-
    "sample(1:1000, 1000, replace = FALSE)"
  runs <- pex_run_dsa(one_way)$runs
  ref <- pex_constrained_vignette(50L, one_way = TRUE)
  n_par <- nrow(m$parameters)
  expect_length(ref, 2L * n_par)
  for (k in seq_along(ref)) {
    par <- m$parameters$name[(k - 1L) %% n_par + 1L]
    bound <- if (k <= n_par) "low" else "high"
    r <- runs[runs$parameter == par & runs$bound == bound, ]
    expect_identical(r$cost, unname(ref[[k]][[1]]$total_costs[r$strategy]), info = par)
    expect_identical(r$qaly, unname(ref[[k]][[1]]$total_qalys[r$strategy]), info = par)
  }
  few <- m
  few$resources$expression[1] <- "65"
  rep_runs <- pex_replicate(few, n = 3L, patients = 100L)
  theirs <- pex_constrained_vignette(100L, 65L, n_runs = 3L)[[1]]
  for (k in 1:3) {
    ours <- rep_runs$runs[rep_runs$runs$run == k, ]
    expect_identical(ours$cost, unname(theirs[[k]]$total_costs[ours$strategy]))
    expect_identical(ours$qaly, unname(theirs[[k]]$total_qalys[ours$strategy]))
  }
})

test_that("the two beds' life years count from each patient's first event", {
  # Values count forward from the first event, the illness at time = patient:
  # constrained, 3.2 - 1, 10 - 2, 3.5 - 3 and 10 - 4 years.
  expect_equal(pex_run(beds_model())$summary$ly_undisc, rep((2.2 + 8 + 0.5 + 6) / 4, 2))
  # Not constrained, resources are refused (D392).
  expect_error(pex_run(beds_model(FALSE)), "the model is not constrained")
  dsa <- beds_model()
  dsa$parameters$dsa_low <- 1
  dsa$parameters$dsa_high <- 4
  runs <- pex_run_dsa(dsa)$runs
  # One bed: patient 2 queues and dies at 2.5; patient 3 gets patient 1's bed.
  expect_equal(runs$ly[runs$bound == "low"], rep((2.2 + 0.5 + 0.5 + 6) / 4, 2))
  expect_equal(runs$ly[runs$bound == "high"], rep((2.2 + 8 + 7 + 6) / 4, 2))
})

test_that("the constrained article's share of patients who queued is WARDEN's", {
  m <- pex_example("beds_sim")
  m$settings$patients <- 300L
  m$resources$expression[1] <- "195"
  ours <- tapply(pex_run(m)$patients$queued, rep(m$strategies$name, each = 300L), mean)
  md <- as.data.frame(pex_constrained_vignette(300L, 195L)[[1]][[1]]$merged_df)
  queued <- tapply(md$had_to_queue, list(md$arm, md$pat_id), max)
  expect_equal(c(ours[c("int", "noint")]), rowMeans(queued)[c("int", "noint")])
})

test_that("every random draw of simulation formulas is known to the constrained warning", {
  draws <- grep("^r", .pex_des_sim_funs, value = TRUE)
  known <- c(.pex_des_random_funs, names(.pex_des_seeded))
  expect_setequal(intersect(draws, known), draws)
  expect_true(all(known %in% .pex_des_funs))
})

test_that("a simulation's PSA run in parts, as the website's workers run it, is the PSA (D331)", {
  m <- pex_example("ssd_sim")
  m$settings$patients <- 20L
  st <- .pex_psa_start(m, .pex_psa_begin(m), 6, 7)
  jobs <- lapply(list(4:6, 1:3), \(rows) {
    .pex_des_worker_job(list(prep = st$prep, pm = st$pm, rows = rows))
  })
  merged <- .pex_psa_end(st, list(.pex_des_merge_jobs(jobs, 6, st$prep$strategies)))
  psa <- pex_run_psa(m, n_sim = 6, seed = 7)
  for (f in c("params", "cost", "qaly", "ly", "cost_undisc")) {
    expect_identical(merged[[f]], psa[[f]])
  }
  expect_error(.pex_des_merge_jobs(jobs[1], 6, st$prep$strategies), "did not run each sample")
  # A worker builds its own sandbox, as the one it is sent can lack functions.
  m <- pex_example("chronic_sim")
  m$settings$patients <- 10L
  st <- .pex_psa_start(m, .pex_psa_begin(m), 2, 7)
  job <- list(prep = st$prep, pm = st$pm, rows = 1:2)
  job$prep$sandbox <- new.env(parent = emptyenv())
  expect_null(.pex_des_worker_job(job)$error)
})

test_that("the checks of draws carry the engine's arguments, as the web build needs", {
  expect_identical(formals(.pex_des_seeded$draw_tte), formals(draw_tte))
  expect_identical(formals(.pex_des_seeded$rpoisgamma), formals(rpoisgamma))
})

test_that("a constrained model without resources warns about draws in reactions and says so", {
  m <- pex_example("ssd_sim")
  m$settings$constrained <- TRUE
  m$reactions$expression[which(m$reactions$event == "sicker")[1]] <- "runif(1)"
  expect_des_check(m, "Reactions", "random numbers", "warning")
  expect_output(print(m), "Resources:  none; constrained", fixed = TRUE)
})

test_that("a simulation's run stays current when only a description changes", {
  m <- pex_example("beds_sim")
  inputs <- .pex_des_run_inputs(m)
  m2 <- m
  m2$resources$description[1] <- "Hospital beds"
  m2$items$description[1] <- "Seeds"
  m2$events$description[2] <- "Gets sicker"
  m2$strategies$description[1] <- "New treatment"
  m2$outcomes$description[1] <- "Quality-adjusted life years"
  expect_identical(.pex_des_run_inputs(m2), inputs)
  m2$resources$expression[1] <- "600"
  expect_false(identical(.pex_des_run_inputs(m2), inputs))
})

test_that("WARDEN's Scottish CVD article is reproduced exactly", {
  m <- pex_example("scotcvd_sim")
  expect_identical(nrow(des_checks(m)), 0L)
  expect_identical(nrow(des_checks(m, "warning")), 0L)
  expect_identical(m$settings$patients, 30000L)
  expect_identical(c(m$settings$discount_costs, m$settings$discount_effects), c(0.035, 0.035))
  expect_identical(m$settings$comparator, "comp")
  expect_identical(m$events$name, c("start", "event_1", "event_2"))
  m$settings$patients <- 300L
  s <- pex_run(m)$summary
  ref <- pex_scotcvd_vignette(300L)[[1]][[1]]
  expect_identical(s$strategy, c("int", "comp"))
  expect_identical(s$cost, unname(ref$total_costs[s$strategy]))
  expect_identical(s$qaly, unname(ref$total_qalys[s$strategy]))
  expect_identical(s$ly, unname(ref$total_lys[s$strategy]))
  expect_identical(s$cost_undisc, unname(ref$total_costs_undisc[s$strategy]))
  expect_identical(s$qaly_undisc, unname(ref$total_qalys_undisc[s$strategy]))
  expect_identical(s$ly_undisc, unname(ref$total_lys_undisc[s$strategy]))
})

test_that("the R script of the Scottish CVD example gives its results", {
  m <- pex_example("scotcvd_sim")
  m$settings$patients <- 40L
  script <- pex_to_r_script(m)
  expect_match(script, "vectorized_f = TRUE", fixed = TRUE)
  lines <- strsplit(script, "\n", fixed = TRUE)[[1]]
  env <- new.env(parent = globalenv())
  utils::capture.output(suppressMessages(
    eval(parse(text = lines[!grepl("^library\\(PExEasy\\)", lines)]), envir = env)),
    type = "message")
  s <- pex_run(m)$summary
  expect_identical(unname(env$results[[1]][[1]]$total_costs), s$cost)
  expect_identical(unname(env$results[[1]][[1]]$total_qalys), s$qaly)
})

test_that("the example of exacerbations gives each patient the same draws in both strategies", {
  m <- pex_example("exacerbations")
  expect_identical(nrow(des_checks(m)), 0L)
  expect_identical(nrow(des_checks(m, "warning")), 0L)
  expect_identical(m$settings$patients, 1000L)
  expect_identical(m$settings$comparator, "usual_care")
  expect_identical(m$events$name, c("start", "exacerbation", "death", "horizon_end"))
  expect_identical(unique(m$scenarios$scenario),
                   c("More exacerbations (1.2 a year)", "Smaller effect (rate ratio 0.85)",
                     "No fatal exacerbations"))
  m$settings$patients <- 300L
  p <- pex_run(m)$patients
  a <- p[p$strategy == "usual_care", ]
  b <- p[p$strategy == "new_treatment", ]
  expect_identical(b$patient, a$patient)
  expect_true(all(b$n_exac <= a$n_exac))
  expect_true(any(b$n_exac < a$n_exac))
  expect_true(all(b$ly_undisc - a$ly_undisc > -1e-9))
})

test_that("the example of exacerbations agrees with its exact expected values", {
  m <- pex_example("exacerbations")
  p <- pex_run(m)$patients
  v <- stats::setNames(m$parameters$value, m$parameters$name)
  rho <- log(1.035)
  alive <- function(h) -expm1(-h * v[["horizon"]]) / h
  h <- function(l) v[["mortality"]] + l * v[["p_fatal"]]
  for (s in c("usual_care", "new_treatment")) {
    new <- s == "new_treatment"
    rate <- v[["rate_exac"]] * if (new) v[["rr_exac"]] else 1
    c_year <- v[["c_care"]] + if (new) v[["c_drug"]] else 0
    over <- function(f) {
      stats::integrate(\(l) f(l) * stats::dgamma(l, v[["theta_exac"]], v[["theta_exac"]] / rate),
                       0, Inf, rel.tol = 1e-10)$value
    }
    exact <- c(ly_undisc = over(\(l) alive(h(l))), ly = over(\(l) alive(h(l) + rho)),
               qaly = over(\(l) (v[["u_base"]] - v[["qaly_exac"]] * l) * alive(h(l) + rho)),
               cost = over(\(l) (c_year + v[["c_exac"]] * l) * alive(h(l) + rho)),
               n_exac = over(\(l) l * alive(h(l))))
    x <- p[p$strategy == s, ]
    for (k in names(exact)) {
      expect_lt(abs(mean(x[[k]]) - exact[[k]]), 3 * stats::sd(x[[k]]) / sqrt(nrow(x)),
                label = paste(s, k))
    }
  }
})

test_that("the hip replacement simulation agrees with hesim's means", {
  m <- pex_example("thr_sim")
  expect_identical(nrow(des_checks(m)), 0L)
  expect_identical(nrow(des_checks(m, "warning")), 0L)
  m$settings$patients <- 500L
  p <- pex_run(m)$patients
  # hesim's vignette's model with 1,000,000 patients, as the cross-check runs it.
  hesim <- list(Standard = c(cost = 513.678170209287, qaly = 15.4215376964502),
                NP1 = c(cost = 610.382463714658, qaly = 15.4579743539721))
  for (s in names(hesim)) {
    x <- p[p$strategy == s, ]
    for (k in c("cost", "qaly")) {
      expect_lt(abs(mean(x[[k]]) - hesim[[s]][[k]]), 4 * stats::sd(x[[k]]) / sqrt(nrow(x)),
                label = paste(s, k))
    }
  }
})

test_that("the cancer simulation agrees with hesim's means", {
  m <- pex_example("cancer_sim")
  expect_identical(nrow(des_checks(m)), 0L)
  expect_identical(nrow(des_checks(m, "warning")), 0L)
  m$settings$patients <- 500L
  p <- pex_run(m)$patients
  # hesim's model of the paper's example with fixed values and 1,000,000
  # patients, as the cross-check runs it.
  hesim <- list(SOC = c(cost = 62501.9880413002, qaly = 6.60028687634597,
                        ly_undisc = 11.1451706830786),
                `New 1` = c(cost = 125413.077452411, qaly = 7.12312643956473,
                            ly_undisc = 12.0231510409970),
                `New 2` = c(cost = 153066.575487111, qaly = 7.54405368022392,
                            ly_undisc = 12.7931148929646))
  for (s in names(hesim)) {
    x <- p[p$strategy == s, ]
    for (k in names(hesim[[s]])) {
      expect_lt(abs(mean(x[[k]]) - hesim[[s]][[k]]), 4 * stats::sd(x[[k]]) / sqrt(nrow(x)),
                label = paste(s, k))
    }
  }
})

test_that("the Sick-Sicker microsimulation agrees with the expected values of its cohort", {
  m <- pex_example("sick_sicker_microsim")
  expect_identical(nrow(des_checks(m)), 0L)
  expect_identical(nrow(des_checks(m, "warning")), 0L)
  m$settings$patients <- 500L
  p <- pex_run(m)$patients
  v <- stats::setNames(m$parameters$value, m$parameters$name)
  p_s1d <- 1 - (1 - v[["p_HD"]])^v[["rr_S1"]]
  p_s2d <- 1 - (1 - v[["p_HD"]])^v[["rr_S2"]]
  tp <- matrix(c(1 - v[["p_HS1"]] - v[["p_HD"]], v[["p_HS1"]], 0, v[["p_HD"]],
                 v[["p_S1H"]], 1 - v[["p_S1H"]] - v[["p_S1S2"]] - p_s1d, v[["p_S1S2"]], p_s1d,
                 0, 0, 1 - p_s2d, p_s2d, 0, 0, 0, 1), nrow = 4L, byrow = TRUE)
  share <- matrix(0, 31L, 4L)
  share[1L, 1L] <- 1
  for (t in 2:31) share[t, ] <- share[t - 1L, ] %*% tp
  weight <- 1.03^-(0:30)
  treated <- c(no_treatment = 0, treatment = 1)
  for (s in names(treated)) {
    cost <- c(v[["c_H"]], v[["c_S1"]], v[["c_S2"]], 0) + treated[[s]] * c(0, 1, 1, 0) * v[["c_trt"]]
    u_s1 <- if (treated[[s]] == 1) v[["u_trt"]] else v[["u_S1"]]
    exact <- c(cost = sum(weight * share %*% cost),
               qaly = sum(weight * share %*% c(v[["u_H"]], u_s1, v[["u_S2"]], 0)))
    x <- p[p$strategy == s, ]
    for (k in names(exact)) {
      expect_lt(abs(mean(x[[k]]) - exact[[k]]), 4 * stats::sd(x[[k]]) / sqrt(nrow(x)),
                label = paste(s, k))
    }
  }
  # The tutorial's cohort model (Krijkamp et al. 2018, Table 2).
  expect_equal(round(sum(weight * share %*% c(2000, 4000, 15000, 0))), 75976)
})

test_that("the example of exacerbations runs without fatal exacerbations", {
  m <- pex_example("exacerbations")
  m$settings$patients <- 100L
  m$parameters$value[m$parameters$name == "p_fatal"] <- 0
  p <- pex_run(m)$patients
  a <- p[p$strategy == "usual_care", ]
  b <- p[p$strategy == "new_treatment", ]
  expect_equal(b$ly_undisc, a$ly_undisc, tolerance = 1e-9)
  expect_true(any(b$n_exac < a$n_exac))
})

test_that("a simulation keeps its first patients' histories and their spread (D305)", {
  m <- pex_example("ssd_sim")
  m$settings$patients <- 60L
  r <- pex_run(m)
  h <- r$histories
  expect_true(all(c("strategy", "patient", "event", "time") %in% names(h)))
  expect_true(all(h$patient <= 50L))
  grDevices::pdf(NULL)
  on.exit(grDevices::dev.off(), add = TRUE)
  drawn <- pex_plot_histories(r, n = 10)
  expect_true(all(drawn$patient <= 10L))
  s <- pex_patient_spread(r)
  means <- tapply(r$patients$cost, r$patients$strategy, mean)
  expect_equal(s$mean[s$outcome == "cost"], as.vector(means[unique(s$strategy)]))
  ms <- pex_patient_spread(pex_microsim(pex_example("hiv"), n = 200, seed = 1))
  expect_true(all(ms$p2.5 <= ms$p50 & ms$p50 <= ms$p97.5))
})

test_that("patients who arrive over time move a simulation's clock, not its formulas (D330)", {
  m0 <- pex_test_des(discount = 0.035)
  m2 <- m0
  m2$settings$arrival <- "2"
  r0 <- pex_run(m0)
  r2 <- pex_run(m2)
  expect_equal(r2$summary$cost, r0$summary$cost / 1.035^2)
  expect_equal(r2$summary$qaly, r0$summary$qaly / 1.035^2)
  expect_equal(r2$summary$cost_undisc, r0$summary$cost_undisc)
  expect_equal(r2$survival, r0$survival)
  expect_equal(r2$cycles$A$cost[4:7], r0$cycles$A$cost[2:5])
  expect_equal(r2$patients$arrival, c(2, 2))
  bad <- m2
  bad$settings$accumulate <- "backward"
  expect_match(pex_validate(bad)$message, "accumulate forward", all = FALSE)
  bad <- m2
  bad$settings$arrival <- "-1"
  expect_error(pex_run(bad), "arrival time of a patient")
  expect_error(pex_settings(arrival = 2), "'arrival'")
})

test_that("next_event_time() reads the patient's own clock when patients arrive (D389)", {
  m0 <- unclass(pex_test_des())
  m0$items <- rbind(m0$items, transform(m0$items[1L, ], name = "gap", expression = "0"))
  rx <- m0$reactions
  gap <- function(ev, expr) {
    transform(rx[1L, ], event = ev, action = "set", target = "gap", expression = expr)
  }
  end <- which(rx$action == "end")
  m0$reactions <- rbind(rx[seq_len(end - 1L), ], gap("check2", "next_event_time() - time"),
                        gap("death", "0"), rx[end, ])
  m0$outcomes <- rbind(m0$outcomes, transform(m0$outcomes[1L, ], variable = "gap",
                                              kind = "other", accrual = "instant"))
  m0 <- .pex_as_model(m0)
  m2 <- m0
  m2$settings$arrival <- "2"
  m3 <- m2
  m3$settings$constrained <- TRUE
  gap_of <- function(m) with(pex_run(m)$outcomes, value[variable == "gap"])
  expect_equal(gap_of(m0), c(0, 1))
  expect_equal(gap_of(m2), c(0, 1))
  expect_equal(gap_of(m3), c(0, 1))
})

test_that("each event's own random numbers keep its draws the same in every strategy (D397)", {
  two_events <- function(streams, constrained) {
    pex_model(
      type = "des", name = "Two events in either order",
      settings = pex_settings(discount_costs = 0, discount_effects = 0, patients = 20L,
                              constrained = constrained, event_streams = streams),
      strategies = c("S1", "S2"),
      parameters = data.frame(name = "c0", value = 1),
      items = data.frame(name = c("x_item", "x_a", "x_b", "c_on"), level = "patient_strategy",
                         expression = c("runif(1)", "0", "0", "c0"),
                         output = c(TRUE, TRUE, TRUE, FALSE)),
      events = data.frame(name = c("ev_a", "ev_b", "death")),
      reactions = data.frame(
        event = c("", "", "", "", "ev_a", "ev_b", "death"),
        strategy = c("S1", "S2", "", "", "", "", ""),
        action = c("schedule", "schedule", "schedule", "schedule", "set", "set", "end"),
        target = c("ev_a", "ev_a", "ev_b", "death", "x_a", "x_b", ""),
        expression = c("1", "3", "2", "5", "runif(1)", "runif(1)", "")),
      outcomes = data.frame(variable = "c_on", kind = "cost", accrual = "ongoing"))
  }
  for (constrained in c(FALSE, TRUE)) {
    # Without them, the order of the events decides which numbers each gets.
    p0 <- pex_run(two_events(FALSE, constrained))$patients
    s1 <- p0$strategy == "S1"
    expect_identical(p0$x_a[s1], p0$x_b[!s1])
    expect_identical(p0$x_b[s1], p0$x_a[!s1])
    p <- pex_run(two_events(TRUE, constrained))$patients
    expect_identical(p$x_a[s1], p$x_a[!s1])
    expect_identical(p$x_b[s1], p$x_b[!s1])
    # The items draw as without them.
    expect_identical(p$x_item, p0$x_item)
  }
  m <- two_events(TRUE, TRUE)
  expect_false(any(grepl("draws random numbers in a constrained model", pex_validate(m)$message)))
  expect_true(any(grepl("Each event has its own random numbers",
                        pex_validate(two_events(FALSE, TRUE))$message)))
  expect_error(pex_settings(event_streams = NA), "'event_streams' must be TRUE or FALSE")
  expect_identical(pex_from_json(pex_to_json(m)), m)
  script <- pex_to_r_script(m)
  expect_match(script, "event_streams = c(\"ev_a\", \"ev_b\", \"death\"),", fixed = TRUE)
  lines <- strsplit(script, "\n", fixed = TRUE)[[1]]
  env <- new.env(parent = globalenv())
  utils::capture.output(utils::capture.output(suppressMessages(
    eval(parse(text = lines[!grepl("^library\\(PExEasy\\)", lines)]), envir = env)),
    type = "message"))
  expect_identical(unname(env$results[[1]][[1]]$total_costs), pex_run(m)$summary$cost)
  expect_match(paste(pex_methods(m), collapse = " "), "Each event had random numbers of its own",
               fixed = TRUE)
})

test_that("a simulation's payer perspective leaves out society's cost outcomes (L38)", {
  m <- pex_example("chronic_sim")
  m$settings$patients <- 30L
  all_costs <- pex_run(m)
  m$outcomes$perspective[m$outcomes$variable == "care"] <- "societal"
  r <- pex_run(m)
  cc <- r$costs_by_category
  keep <- cc$category != "care"
  payer <- as.vector(tapply(cc$cost[keep], cc$strategy[keep], sum)[r$summary$strategy])
  expect_equal(r$summary$cost, payer)
  expect_equal(r$costs_by_category, all_costs$costs_by_category)
  expect_equal(as.vector(tapply(r$patients$cost, r$patients$strategy, mean)[r$summary$strategy]),
               payer)
  expect_equal(sum(r$cycles[[1L]]$cost_disc), r$summary$cost[1L])
  expect_equal(pex_perspectives(r)$cost_societal, all_costs$summary$cost)
  m$settings$perspective <- "societal"
  expect_equal(pex_run(m)$summary$cost, all_costs$summary$cost)
})

test_that("seize() takes a priority in the queue", {
  m <- pex_example("beds_sim")
  m$settings$patients <- 100
  x <- unclass(m)
  k <- which(grepl("seize\\(beds\\)", x$reactions$expression))
  x$resources$expression[x$resources$name == "beds"] <- "10"
  x$reactions$expression[k] <- "seize(beds, ifelse(strategy == \"int\", 1, 2))"
  m2 <- .pex_as_model(x)
  expect_false(any(pex_validate(m2)$severity == "error"))
  expect_true(all(pex_run(m2)$resources$queued > 0))
  x$reactions$expression[k] <- "seize(beds, 1.5)"
  expect_true(any(grepl("must be one whole number", pex_validate(.pex_as_model(x))$message)))
  tr <- .pex_des_rename(quote(seize(beds, 2)))
  expect_equal(tr$priority, 2)
})

test_that("a warm-up and costs of the resources", {
  m <- pex_example("beds_sim")
  m$settings$patients <- 100
  x <- unclass(m)
  b <- x$resources$name == "beds"
  x$resources$cost_per_use[b] <- 100
  x$resources$cost_in_use[b] <- 3650
  x$resources$cost_per_unit[b] <- 500
  r0 <- pex_run(.pex_as_model(x))$resources
  expect_equal(r0$cost, 100 * r0$uses + 3650 * r0$unit_years_in_use + 500 * r0$unit_years)
  x$settings$warmup <- 1
  r1 <- pex_run(.pex_as_model(x))$resources
  expect_true(all(r1$warmup == 1))
  expect_true(all(r1$uses <= r0$uses))
  expect_true(all(r1$unit_years < r0$unit_years))
  expect_true("Cost of the resource" %in% names(.pex_res_table(r1)))
  x$settings$warmup <- -1
  expect_true(any(grepl("The warm-up must be", pex_validate(.pex_as_model(x))$message)))
  x$settings$warmup <- 0
  x$resources$cost_per_use[b] <- -5
  expect_true(any(grepl("cost per use must be", pex_validate(.pex_as_model(x))$message)))
})

test_that("the clinic example's patients wait for doctors and some leave (item 205)", {
  skip_on_cran()
  m <- pex_example("clinic_sim")
  expect_false(any(pex_validate(m)$severity == "error"))
  x <- unclass(m)
  x$settings$patients <- 400L
  r <- pex_run(.pex_as_model(x))
  expect_true(all(r$resources$utilization > 0 & r$resources$utilization <= 1))
  expect_true(all(r$patients$waited >= 0))
  left <- tapply(r$patients$left, r$patients$strategy, sum)
  expect_true(left[["Usual care"]] >= left[["Nurse triage"]])
})

test_that("simulation formulas take matrix functions, mat_pow() and pick_value() (items 208, 224)", {
  m <- pex_example("markov_sim")
  it <- m$items[1, , drop = FALSE]
  it$name <- "x_test"
  it$expression <- paste("pick_value(2, 5, 7) + det(diag(2)) + sum(mat_pow(diag(2), 3)) +",
                         "sum(crossprod(diag(2))) + sum(solve(diag(2)))")
  m$items <- rbind(m$items, it)
  m$settings$patients <- 20
  expect_no_error(pex_run(m))
})

test_that("batches start when full, their patients in the order they joined (survey C31)", {
  m <- pex_model(
    type = "des", name = "batches", strategies = "A",
    settings = pex_settings(patients = 25, simulation_seed = 3, constrained = TRUE,
                            arrival = "runif(1, 0, 1)"),
    parameters = data.frame(name = c("c", "size"), value = c(100, 4)),
    items = data.frame(name = c("t_start", "cost", "q"), level = "patient_strategy",
                       expression = c("-1", "0", "0"), output = c(TRUE, FALSE, FALSE)),
    events = data.frame(name = c("arrive", "group")),
    outcomes = data.frame(variable = c("cost", "q"), kind = c("cost", "qaly"),
                          accrual = c("instant", "ongoing")),
    resources = data.frame(name = "batch", kind = "batches", expression = "size"),
    reactions = data.frame(event = c("", "arrive", "group", "group", "group"),
                           action = c("schedule", "join", "set", "set", "end"),
                           target = c("arrive", "batch", "t_start", "cost", ""),
                           expression = c("0", "group", "time", "c", "")))
  expect_identical(pex_validate(m)$section, "Strategies")
  p <- pex_run(m)$patients
  p <- p[order(p$arrival), ]
  started <- p$t_start >= 0
  expect_identical(sum(started), 24L)
  expect_false(started[25L])
  at <- round(p$arrival + p$t_start, 9)[started]
  fourth <- round(p$arrival[seq(4L, 24L, by = 4L)], 9)
  expect_identical(at, rep(fourth, each = 4L))
  bad <- m
  bad$reactions$target[2L] <- "group"
  bad$reactions$expression[2L] <- "nothing"
  w <- pex_validate(bad)$message
  expect_true(any(grepl("'join' needs a resource of batches as its target", w, fixed = TRUE)))
  expect_true(any(grepl("the formula of 'join' is the name of the event", w, fixed = TRUE)))
  bad <- m
  bad$settings$constrained <- FALSE
  expect_true(any(grepl("batches need the patients to share them", pex_validate(bad)$message,
                        fixed = TRUE)))
  bad <- m
  bad$resources$expression <- "2.5"
  expect_error(pex_run(bad), "the patients in each batch must be a whole number")
})

test_that("group sessions take their places in order and at their times (item 222)", {
  m <- pex_example("clinic_sim")
  m$resources <- rbind(m$resources, PExEasy:::.pex_df(list(name = "groups", kind = "sessions",
                                                           expression = "3",
                                                           schedule = "0.002; 0.001"),
                                                      "resources"))
  m$items <- rbind(m$items, PExEasy:::.pex_df(list(name = "t_group", level = "patient_strategy",
                                                   expression = "0", output = TRUE), "items"))
  rx <- m$reactions
  k <- which(rx$event == "done")[1L]
  new <- PExEasy:::.pex_df(list(event = "done", action = "set", target = "t_group",
                                expression = "book_session(groups)"), "reactions")
  m$reactions <- rbind(rx[seq_len(k - 1L), ], new, rx[k:nrow(rx), ])
  m$settings$patients <- 200
  p <- pex_run(m)$patients
  p <- p[p$strategy == "Usual care", ]
  at <- round(p$t_group + p$arrival, 9)
  expect_lte(max(table(at)), 3L)
  expect_true(all(abs((at - 0.001) / 0.002 - round((at - 0.001) / 0.002)) < 1e-6))
  m$settings$constrained <- FALSE
  expect_true(any(grepl("group sessions need", pex_validate(m)$message)))
})

test_that("a simulation's clock in days gives the results of one in years (item 221)", {
  mk <- function(unit) {
    pex_model(type = "des", name = "clock", strategies = "A",
              settings = pex_settings(patients = 300, simulation_seed = 7, time_unit = unit),
              parameters = data.frame(name = c("lambda", "c_year"), value = c(0.1, 1000),
                                      unit = c("per year", "per year")),
              items = data.frame(name = c("t_death", "q", "c"),
                                 level = c("patient", "patient_strategy", "patient_strategy"),
                                 expression = c("rexp(1, lambda)", "0.8", "c_year")),
              events = data.frame(name = c("start", "death")),
              reactions = data.frame(event = c("", "", "death"),
                                     action = c("schedule", "schedule", "end"),
                                     target = c("start", "death", ""),
                                     expression = c("0", "t_death", "")),
              outcomes = data.frame(variable = c("q", "c"), kind = c("qaly", "cost"),
                                    accrual = "ongoing"))
  }
  y <- pex_run(mk("years"))
  d <- pex_run(mk("days"))
  expect_equal(d$summary, y$summary)
  expect_equal(d$survival, y$survival)
})

test_that("simulations take the session's own future plan (item 241)", {
  expect_error(PExEasy:::.pex_check_cores("plan", "f", simulation = FALSE), "simulations only")
  expect_error(PExEasy:::.pex_check_cores("two", "f"), "plan")
})

test_that("lower priority numbers are served first, and a higher priority can pre-empt", {
  r <- resource_discrete(0)
  r$attempt_block(patient_id = 1L, priority = .pex_res_rank(2), start_time = 0)
  r$attempt_block(patient_id = 2L, priority = .pex_res_rank(1), start_time = 0)
  expect_identical(as.integer(r$next_patient_in_line(2)), c(2L, 1L))
  m <- pex_example("clinic_sim")
  m$settings$patients <- 400L
  x <- unclass(m)
  x$items <- rbind(data.frame(name = "urgent", description = "Urgent", level = "patient",
                              expression = "ifelse(runif(1) < 0.2, 1, 0)", output = TRUE),
                   x$items)
  k <- x$reactions$action == "set" & x$reactions$target == "got"
  x$reactions$expression[k] <- "seize(doctors, ifelse(urgent == 1, 1, 2))"
  x$resources$preempt <- TRUE
  m2 <- .pex_as_model(x)
  expect_false(any(pex_validate(m2)$severity == "error"))
  r2 <- pex_run(m2)
  expect_true(any(r2$resources$preempted > 0))
  p <- r2$patients[r2$patients$strategy == "Usual care", ]
  expect_equal(sum(p$cost_undisc), 40 * 400)
  expect_true(all(p$waited[p$urgent == 1] == 0))
  expect_true(all(r2$resources$max_in_use <= r2$resources$units))
  b <- x
  b$settings$constrained <- FALSE
  expect_true(any(grepl("pre-emptive resource needs", pex_validate(.pex_as_model(b))$message)))
  b <- x
  b$reactions <- b$reactions[b$reactions$action != "release", ]
  expect_true(any(grepl("one event must release it", pex_validate(.pex_as_model(b))$message)))
})

test_that("patients read the model's tables and travel between places (survey C38)", {
  times <- matrix(c(0, 30, 50, 30, 0, 20, 50, 20, 0), 3, dimnames = list(c("a", "b", "c"), NULL))
  colnames(times) <- rownames(times)
  tab <- rbind(pex_travel_table(times),
               data.frame(name = "wait", x = c(0, 1, 3), y = c(0.02, 0.05, 0.01), by = NA))
  m <- pex_model(
    type = "des", name = "moves", strategies = c("A", "B"),
    settings = pex_settings(patients = 12, simulation_seed = 3),
    parameters = data.frame(name = "c_min", value = 2),
    tables = tab,
    items = data.frame(
      name = c("place", "home", "to_b", "minutes", "waited", "cost", "q"),
      level = c("patient", "patient", "patient", "patient_strategy", "patient_strategy",
                "patient_strategy", "patient_strategy"),
      expression = c("ifelse(runif(1) < 0.5, 1, 3)", "place", "lookup(travel, home, 2)", "0", "0",
                     "0", "1"),
      output = c(TRUE, FALSE, TRUE, TRUE, TRUE, FALSE, FALSE)),
    events = data.frame(name = c("start", "ill", "arrive", "death")),
    outcomes = data.frame(variable = c("cost", "q"), kind = c("cost", "qaly"),
                          accrual = c("instant", "ongoing")),
    reactions = data.frame(
      event = c("", "", "", "ill", "ill", "ill", "arrive", "arrive", "death"),
      action = c("schedule", "schedule", "schedule", "set", "set", "schedule", "set", "set", "end"),
      target = c("start", "ill", "death", "minutes", "waited", "arrive", "place", "cost", ""),
      expression = c("0", "runif(1, 0, 4)", "5", "lookup(travel, place, 2)",
                     "lookup_linear(wait, time)", "time + minutes / 525960", "2",
                     "cost + c_min * minutes", "")))
  expect_identical(pex_validate(m)$section, character(0))
  p <- pex_run(m)$patients
  expect_identical(p$minutes, p$to_b)
  expect_true(all(p$place == 2))
  expect_true(all(p$to_b %in% c(30, 20)))
  expect_true(all(p$waited >= 0.01 & p$waited <= 0.05))
  bad <- m
  bad$items$expression[3L] <- "travel"
  expect_match(pex_validate(bad)$message, "table 'travel' can only be used inside lookup()",
               fixed = TRUE, all = FALSE)
  bad$items$expression[3L] <- "lookup(travel)"
  expect_match(pex_validate(bad)$message, "lookup() needs a table's name and a value",
               fixed = TRUE, all = FALSE)
  bad$items$expression[3L] <- "lookup(home, 2)"
  expect_match(pex_validate(bad)$message, "lookup() needs a table's name and a value",
               fixed = TRUE, all = FALSE)
})
