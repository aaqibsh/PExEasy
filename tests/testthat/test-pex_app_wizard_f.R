# Tests for R/pex_app_wizard_f.R

wizard_answers <- function(...) {
  a <- list(
    name = "Statin", strategies = c("No statin", "Statin"),
    states = c("Healthy", "Sick", "Dead"), start = "Healthy",
    age = NA, other_death = NA, horizon = 10, cycle = "year",
    moves = data.frame(from = c("Healthy", "Healthy", "Sick"), to = c("Sick", "Dead", "Dead"),
                       number = c(10, 2, 20)),
    effects = data.frame(strategy = "Statin", from = "Healthy", to = "Sick", hr = 0.5),
    state_costs = c(Healthy = 100, Sick = 2000),
    strategy_costs = data.frame(strategy = "Statin", state = c("Healthy", "Sick"),
                                cost = c(50, 50)),
    utilities = c(Healthy = 0.9, Sick = 0.6),
    currency = "EUR", discount = 3, wtp = 30000)
  changes <- list(...)
  a[names(changes)] <- changes
  a
}

wizard_alive_dead <- function(...) {
  wizard_answers(strategies = "Usual care", states = c("Alive", "Dead"), start = "Alive",
                 moves = data.frame(from = "Alive", to = "Dead", number = 10), effects = NULL,
                 state_costs = c(Alive = 0), strategy_costs = NULL, utilities = c(Alive = 1),
                 ...)
}

wizard_sim <- function(...) {
  a <- wizard_answers(type = "des", age_sd = NA, patients = 1000)
  changes <- list(...)
  a[names(changes)] <- changes
  a
}

# The builder's formula of a move out of a state with two ways out, whose
# yearly numbers compete (D142); a hazard ratio applies to a way alone.
wizard_two_ways <- function(own, other, hr_own = NULL, hr_other = NULL) {
  if (is.null(hr_own) && is.null(hr_other)) {
    return(paste0("rescale_competing(", own, ", ", other, ", from = 1, to = cycle_length)"))
  }
  alone <- function(a, b, hr) {
    x <- paste0("rescale_competing(", a, ", ", b, ", from = 1, to = cycle_length, alone = TRUE)")
    if (is.null(hr)) x else paste0("apply_hr(", x, ", ", hr, ")")
  }
  paste0("competing_prob(", alone(own, other, hr_own), ", ", alone(other, own, hr_other), ")")
}

# A year's probabilities of the ways out whose yearly numbers p compete, with
# hazard ratios hr, for hazards constant over the year.
wizard_competing <- function(p, hr = rep(1, length(p))) {
  h <- hr * p / sum(p) * -log1p(-sum(p))
  -expm1(-sum(h)) * h / sum(h)
}

test_that(".pex_wizard_model builds a Markov model from yearly numbers", {
  m <- .pex_wizard_model(wizard_answers())
  expect_s3_class(m, "pex_model")
  expect_equal(m$type, "markov")
  expect_equal(m$name, "Statin")
  s <- m$settings
  expect_equal(c(s$cycle_length, s$n_cycles, s$discount_costs, s$discount_effects, s$wtp),
               c(1, 10, 0.03, 0.03, 30000))
  expect_equal(c(s$currency, s$comparator, s$cycle_unit), c("EUR", "No statin", "years"))
  expect_equal(m$analysis_settings$wtp_max, 100000)
  expect_equal(.pex_wizard_model(wizard_answers(wtp = 2e5))$analysis_settings$wtp_max, 4e5)
  expect_equal(m$states$initial, c(1, 0, 0))
  expect_equal(m$states$dead, c(FALSE, FALSE, TRUE))
  expect_equal(m$cost_categories$name, c("care", "treatment"))
  p <- m$parameters
  expect_equal(p$name, c("p_healthy_sick", "p_healthy_dead", "p_sick_dead",
                         "hr_statin_healthy_sick", "c_healthy", "c_sick", "c_statin_healthy",
                         "c_statin_sick", "u_healthy", "u_sick"))
  expect_equal(p$value, c(0.1, 0.02, 0.2, 0.5, 100, 2000, 50, 50, 0.9, 0.6))
  expect_true(all(p$dist == "fixed"))
  expect_match(p$description[1], "10 of 100", fixed = TRUE)
  tr <- m$transitions
  expr <- stats::setNames(tr$expression, paste(tr$strategy, tr$from, tr$to, sep = "|"))
  expect_equal(nrow(tr), 12L)
  expect_equal(unname(expr[c("No statin|Healthy|Sick", "Statin|Healthy|Sick",
                             "Statin|Healthy|Dead", "Statin|Healthy|Healthy", "Statin|Sick|Sick",
                             "Statin|Sick|Dead", "Statin|Dead|Dead")]),
               c(wizard_two_ways("p_healthy_sick", "p_healthy_dead"),
                 wizard_two_ways("p_healthy_sick", "p_healthy_dead", "hr_statin_healthy_sick"),
                 wizard_two_ways("p_healthy_dead", "p_healthy_sick",
                                 hr_other = "hr_statin_healthy_sick"),
                 "C", "C", "rescale_prob(p_sick_dead, 1, cycle_length)", "1"))
  expect_false(any(pex_validate(m)$severity == "error"))
  r <- pex_run(m)
  by_hand <- function(p) {
    P <- matrix(c(1 - sum(p), p, 0, 0.8, 0.2, 0, 0, 1), 3, byrow = TRUE)
    out <- matrix(0, 11, 3)
    out[1, ] <- c(1, 0, 0)
    for (t in 2:11) out[t, ] <- out[t - 1, ] %*% P
    out
  }
  expect_equal(unname(r$trace[["No statin"]]), by_hand(c(0.1, 0.02)))
  expect_equal(unname(r$trace[["Statin"]]), by_hand(wizard_competing(c(0.1, 0.02), c(0.5, 1))))
  cats <- r$costs_by_category
  expect_equal(cats$cost[cats$strategy == "No statin" & cats$category == "treatment"], 0)
  expect_gt(cats$cost[cats$strategy == "Statin" & cats$category == "treatment"], 0)
})

test_that("the wizard's yearly numbers give the same survival at whole years with any cycle", {
  alive <- function(cycle) {
    m <- .pex_wizard_model(wizard_alive_dead(horizon = 5, cycle = cycle))
    list(settings = m$settings, alive = unname(pex_run(m)$trace[[1]][, 1]))
  }
  expect_equal(alive("year")$alive, 0.9^(0:5))
  for (cycle in c("6 months", "3 months", "month")) {
    k <- c(`6 months` = 2, `3 months` = 4, month = 12)[[cycle]]
    x <- alive(cycle)
    expect_equal(x$settings$n_cycles, 5 * k, label = cycle)
    expect_equal(x$settings$cycle_length, 1 / k)
    expect_equal(x$settings$cycle_unit, "months")
    expect_equal(x$alive[1 + k * (0:5)], 0.9^(0:5), tolerance = 1e-12)
  }
})

test_that("death from other causes doubles every 8 years and comes before the disease", {
  m <- .pex_wizard_model(wizard_alive_dead(age = 60, other_death = 1, horizon = 20,
                                           moves = data.frame(from = "Alive", to = "Dead",
                                                              number = 5)))
  p <- stats::setNames(m$parameters$value, m$parameters$name)
  expect_equal(p[c("age_start", "p_other_death", "other_death_doubling")],
               c(age_start = 60, p_other_death = 0.01, other_death_doubling = 8))
  expect_equal(m$calculations$name, c("age", "q_other"))
  expect_equal(m$calculations$expression,
               c("age_start + time",
                 paste("rescale_prob(apply_hr(p_other_death, 2^((age - age_start) /",
                       "other_death_doubling)), 1, cycle_length)")))
  tr <- m$transitions
  expect_equal(tr$expression[tr$from == "Alive" & tr$to == "Dead"],
               "q_other + (1 - q_other) * rescale_prob(p_alive_dead, 1, cycle_length)")
  t <- 0:20
  expect_equal(unname(pex_run(m)$trace[[1]][, 1]),
               0.95^t * 0.99^vapply(t, \(n) sum(2^((seq_len(n) - 1) / 8)), numeric(1)))
  three <- .pex_wizard_model(wizard_answers(age = 60, other_death = 1))$transitions
  get <- function(s, from, to) {
    three$expression[three$strategy %in% s & three$from == from & three$to == to]
  }
  expect_equal(get("Statin", "Healthy", "Dead"),
               paste("q_other + (1 - q_other) *",
                     wizard_two_ways("p_healthy_dead", "p_healthy_sick",
                                     hr_other = "hr_statin_healthy_sick")))
  expect_equal(get("No statin", "Healthy", "Sick"),
               paste("(1 - q_other) *", wizard_two_ways("p_healthy_sick", "p_healthy_dead")))
  expect_equal(get("Statin", "Healthy", "Sick"),
               paste("(1 - q_other) *", wizard_two_ways("p_healthy_sick", "p_healthy_dead",
                                                        "hr_statin_healthy_sick")))
  quiet <- .pex_wizard_model(wizard_answers(
    age = 60, other_death = 1, moves = data.frame(from = "Healthy", to = "Sick", number = 10)))
  tr <- quiet$transitions
  expect_equal(tr$expression[tr$to == "Dead" & tr$from != "Dead"], rep("q_other", 4))
  life <- .pex_wizard_model(wizard_answers(age = 60, horizon = "lifetime"))
  expect_equal(life$settings$n_cycles, 40)
  expect_false("age_start" %in% life$parameters$name)
  expect_match(life$description, "aged 60")
})

test_that("the wizard's parameter names come from the names of states and strategies", {
  expect_equal(.pex_wizard_key(c("Progression-free", "Progressed (2nd line)", "progression free",
                                 "?", "2nd"), "state"),
               c("progression_free", "progressed_2nd_line", "progression_free_2", "state4",
                 "2nd"))
  m <- .pex_wizard_model(wizard_answers(
    strategies = c("Drug A + B", "Drug A+B?"), states = c("Progression-free", "Progressed", "Dead"),
    start = "Progression-free",
    moves = data.frame(from = c("Progression-free", "Progressed"), to = c("Progressed", "Dead"),
                       number = c(30, 40)),
    effects = data.frame(strategy = "Drug A+B?", from = "Progression-free", to = "Progressed",
                         hr = 0.7),
    state_costs = c(`Progression-free` = 10, Progressed = 20),
    strategy_costs = data.frame(strategy = "Drug A+B?", state = "Progression-free", cost = 5),
    utilities = c(`Progression-free` = 0.8, Progressed = 0.6)))
  expect_true(all(c("p_progression_free_progressed", "hr_drug_a_b_2_progression_free_progressed",
                    "c_drug_a_b_2_progression_free", "u_progressed") %in% m$parameters$name))
  expect_false(any(pex_validate(m)$severity == "error"))
  clash <- .pex_wizard_model(wizard_answers(
    strategies = "S", states = c("A b", "C", "A", "B c", "Dead"), start = "A b",
    moves = data.frame(from = c("A b", "A"), to = c("C", "B c"), number = c(10, 10)),
    effects = NULL, strategy_costs = NULL, state_costs = NULL,
    utilities = c(`A b` = 1, C = 1, A = 1, `B c` = 1)))
  expect_equal(anyDuplicated(clash$parameters$name), 0L)
  expect_true(all(c("p_a_b_c", "p_a_b_c_2") %in% clash$parameters$name))
  expect_false(any(pex_validate(clash)$severity == "error"))
})

test_that("the wizard takes moves back to an earlier state", {
  m <- .pex_wizard_model(wizard_answers(moves = data.frame(
    from = c("Healthy", "Sick", "Sick"), to = c("Sick", "Healthy", "Dead"),
    number = c(10, 30, 20))))
  expect_true("p_sick_healthy" %in% m$parameters$name)
  tr <- m$transitions
  expect_equal(tr$expression[tr$from == "Sick" & tr$to == "Healthy"],
               rep(wizard_two_ways("p_sick_healthy", "p_sick_dead"), 2))
  expect_equal(unname(pex_run(m)$trace[["No statin"]][3, ]), c(0.84, 0.14, 0.02))
})

test_that("step 3's years in which death from other causes doubles are a parameter", {
  m <- .pex_wizard_model(wizard_alive_dead(age = 60, other_death = 1, other_doubling = 6.5))
  p <- stats::setNames(m$parameters$value, m$parameters$name)
  expect_equal(p[["other_death_doubling"]], 6.5)
  expect_match(m$description, "doubles every 6.5 years of age", fixed = TRUE)
  expect_error(.pex_wizard_model(wizard_alive_dead(age = 60, other_death = 1, other_doubling = 0)),
               "^Step 3.*above 0")
  inputs <- list(wz_type = "markov", wz_other = TRUE, wz_other_death = 1)
  expect_equal(.pex_wizard_answers(\(x) inputs[[x]])$other_doubling, 8)
  inputs$wz_other_doubling <- "7,5"
  expect_true(is.nan(.pex_wizard_answers(\(x) inputs[[x]])$other_doubling))
})

test_that("step 3 fills in death from other causes from a country's life table", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  skip_if_not_installed("jsonlite")
  shiny::testServer(.pex_server(pex_example("hiv")), {
    session$flushReact()
    session$setInputs(wz_open = 1, wz_lt_country = "", wz_lt_fill = 1)
    expect_match(as.character(output$wz_lt_note$html), "Choose a country first")
    session$setInputs(wz_lt_country = "JPN", wz_lt_sex = "female", wz_age = 60, wz_lt_fill = 2)
    note <- as.character(output$wz_lt_note$html)
    expect_match(note, "life table of Japan for women, 2023, fitted from age 60")
    fit <- .pex_gompertz_from_life_table(pex_life_table("JPN", "female", start_age = 60))
    expect_match(note, paste0(signif(100 * (1 - exp(-fit$h0)), 4), " of 100 die"), fixed = TRUE)
    session$setInputs(wz_lt_sex = "both", wz_lt_share = 2, wz_lt_fill = 3)
    expect_match(as.character(output$wz_lt_note$html), "share of men must be")
  })
})

test_that("the builder gives each number a range that keeps the model valid", {
  expect_true(all(.pex_wizard_model(wizard_answers())$parameters$dist == "fixed"))
  m <- .pex_wizard_model(wizard_answers(
    moves = data.frame(from = c("Healthy", "Healthy", "Sick"), to = c("Sick", "Dead", "Dead"),
                       number = c(80, 15, 20)),
    effects = data.frame(strategy = "Statin", from = "Healthy", to = "Sick", hr = 1.1),
    ranges = 0.2))
  p <- m$parameters
  top <- stats::setNames(p$max, p$name)
  expect_equal(unlist(p[p$name == "p_sick_dead", c("min", "max", "dsa_low", "dsa_high")],
                      use.names = FALSE), c(0.16, 0.24, 0.16, 0.24))
  expect_equal(top[["u_healthy"]], 1)
  expect_lte(top[["p_healthy_sick"]] + top[["p_healthy_dead"]], 1)
  expect_lte(apply_hr(top[["p_healthy_sick"]], top[["hr_statin_healthy_sick"]]) +
               top[["p_healthy_dead"]], 1)
  expect_no_error(pex_run_psa(m, n_sim = 50))
})

test_that(".pex_wizard_model names the step of each answer it cannot use", {
  bad <- function(pattern, ...) {
    expect_error(.pex_wizard_model(wizard_answers(...)), pattern)
  }
  bad("^Step 1.*at least one strategy", strategies = character(0))
  bad("^Step 1.*more than once", strategies = c("A", "A"))
  bad("^Step 2.*at least two", states = "Dead")
  bad("^Step 2.*more than once", states = c("Healthy", "Healthy", "Dead"))
  bad("^Step 2", start = "Dead")
  bad("^Step 3", age = 120)
  bad("^Step 3.*age", other_death = 1)
  bad("^Step 3", age = 60, other_death = 101)
  bad("^Step 3.*age", horizon = "lifetime")
  bad("^Step 3", horizon = 0)
  bad("^Step 3.*10,000", cycle = "month", horizon = 1000)
  bad("^Step 4", moves = data.frame(from = "Healthy", to = "Sick", number = -1))
  bad("^Step 4.*120", moves = data.frame(from = c("Healthy", "Healthy"), to = c("Sick", "Dead"),
                                         number = c(100, 20)))
  bad("^Step 4", moves = data.frame(from = "Dead", to = "Healthy", number = 10))
  bad("^Step 5", effects = data.frame(strategy = "Statin", from = "Healthy", to = "Sick", hr = -1))
  bad("^Step 5.*Statin", moves = data.frame(from = c("Healthy", "Healthy"), to = c("Sick", "Dead"),
                                            number = c(60, 30)),
      effects = data.frame(strategy = "Statin", from = "Healthy", to = "Sick", hr = 3))
  bad("^Step 5", effects = data.frame(strategy = "No statin", from = "Healthy", to = "Sick",
                                      hr = 0.5))
  bad("^Step 5", effects = data.frame(strategy = "Statin", from = "Sick", to = "Healthy",
                                      hr = 0.5))
  bad("^Step 6", state_costs = c(Healthy = -1, Sick = 2000))
  bad("^Step 6", discount = -1)
  bad("^Step 6", discount = 100)
  bad("^Step 6", strategy_costs = data.frame(strategy = "Statin", state = "Dead", cost = 5))
  bad("^Step 7.*Sick", utilities = c(Healthy = 0.9))
  bad("^Step 7", utilities = c(Healthy = 1.2, Sick = 0.6))
  bad("^Step 7", wtp = -5)
})

test_that(".pex_wizard_check checks only the step it is asked about", {
  a <- wizard_answers(moves = data.frame(from = "Healthy", to = "Sick", number = 120))
  expect_null(.pex_wizard_check(a, 3))
  expect_match(.pex_wizard_check(a, 4), "^Step 4")
  expect_null(.pex_wizard_check(wizard_answers(), 7))
})

test_that(".pex_wizard_review tells what the model implies for each strategy", {
  m <- .pex_wizard_model(wizard_answers(horizon = 30))
  r <- pex_run(m)
  rev <- .pex_wizard_review(m, r)
  expect_length(rev$facts, 2L)
  one <- \(x) formatC(x, format = "f", digits = 1, big.mark = ",")
  for (i in 1:2) {
    s <- r$summary[i, ]
    f <- rev$facts[i]
    expect_match(f, paste0("^", s$strategy, ": "))
    expect_match(f, paste0("people live ", one(s$ly_undisc), " years on average (",
                           one(s$qaly_undisc), " in full health)"), fixed = TRUE)
    alive <- 1 - r$trace[[s$strategy]][, 3]
    k <- which(alive < 0.5)[1]
    half <- (k - 2) + (alive[k - 1] - 0.5) / (alive[k - 1] - alive[k])
    expect_match(f, paste0("half of them have died by year ", one(half)), fixed = TRUE)
    expect_match(f, paste0(one(100 * alive[31]), "% are alive at the end (year 30)"),
                 fixed = TRUE)
    bs <- r$by_state[r$by_state$strategy == s$strategy, ]
    expect_match(f, paste0("years in Healthy ", one(bs$ly_undisc[bs$state == "Healthy"]),
                           ", in Sick ", one(bs$ly_undisc[bs$state == "Sick"])), fixed = TRUE)
    expect_match(f, paste0("average cost EUR ", formatC(s$cost_undisc, format = "f", digits = 0,
                                                        big.mark = ",")), fixed = TRUE)
  }
  short <- .pex_wizard_model(wizard_answers(horizon = 5))
  expect_match(.pex_wizard_review(short, pex_run(short))$facts[2],
               "more than half are alive at the end", fixed = TRUE)
})

test_that(".pex_wizard_review asks about answers that are allowed but unusual", {
  prompts <- function(...) {
    m <- .pex_wizard_model(wizard_answers(horizon = 60, ...))
    .pex_wizard_review(m, pex_run(m))$prompts
  }
  has <- \(x, pattern) expect_true(any(grepl(pattern, x, fixed = TRUE)), label = pattern)
  expect_identical(prompts(), character(0))
  has(prompts(strategies = "No statin", effects = NULL, strategy_costs = NULL),
      "only one strategy")
  has(prompts(moves = data.frame(from = "Healthy", to = "Sick", number = 10)), "Nobody dies")
  has(prompts(moves = data.frame(from = c("Healthy", "Sick", "Sick"),
                                 to = c("Sick", "Healthy", "Dead"), number = c(10, 10, 20))),
      "Nobody in Healthy dies")
  has(prompts(states = c("Healthy", "Sick", "Severe", "Dead"),
              moves = data.frame(from = c("Healthy", "Healthy", "Sick", "Severe"),
                                 to = c("Sick", "Dead", "Dead", "Dead"),
                                 number = c(10, 2, 20, 30)),
              state_costs = c(Healthy = 100, Sick = 2000, Severe = 5000),
              utilities = c(Healthy = 0.9, Sick = 0.6, Severe = 0.3)),
      "Nobody reaches Severe")
  has(prompts(moves = data.frame(from = c("Healthy", "Healthy"), to = c("Sick", "Dead"),
                                 number = c(10, 2))),
      "Nobody leaves Sick")
  has(prompts(utilities = c(Healthy = 0.9, Sick = -0.1)), "Sick is below 0")
  has(prompts(utilities = c(Healthy = 0.6, Sick = 0.9)), "higher in Sick than in Healthy")
  has(prompts(effects = data.frame(strategy = "Statin", from = "Healthy", to = "Sick", hr = 1.5)),
      "move from Healthy to Sick more often")
  has(prompts(effects = data.frame(strategy = "Statin", from = "Healthy", to = "Sick", hr = 0)),
      "nobody moves from Healthy to Sick")
  has(prompts(effects = NULL, strategy_costs = NULL), "Statin changes no move and costs nothing")
  has(prompts(state_costs = c(Healthy = 0, Sick = 2000)), "no cost of care in Healthy")
  has(prompts(state_costs = c(Sick = 2000)), "no cost of care in Healthy")
  has(prompts(horizon = 10), "alive at the end")
  has(prompts(moves = data.frame(from = c("Healthy", "Healthy", "Sick"),
                                 to = c("Sick", "Dead", "Dead"), number = c(10, 2, 60))),
      "Half or more of the people in Sick")
})

test_that(".pex_wizard_review takes a horizon that reaches age 100 for a lifetime", {
  a <- wizard_alive_dead(age = 60, horizon = "lifetime",
                         moves = data.frame(from = "Alive", to = "Dead", number = 1))
  m <- .pex_wizard_model(a)
  expect_false("age_start" %in% m$parameters$name)
  r <- pex_run(m)
  lifetime <- "alive at the end, at age 100 or older: check death from other causes"
  expect_match(.pex_wizard_review(m, r, 60)$prompts, lifetime, fixed = TRUE, all = FALSE)
  expect_match(.pex_wizard_try(a)$prompts, lifetime, fixed = TRUE, all = FALSE)
  expect_match(.pex_wizard_review(m, r)$prompts, "alive at the end: a longer time horizon",
               fixed = TRUE, all = FALSE)
  short <- .pex_wizard_try(wizard_alive_dead(age = 60, horizon = 30))$prompts
  expect_false(any(grepl(lifetime, short, fixed = TRUE)))
})

wizard_once <- list(start_costs = c(Statin = 500), arrival_costs = c(Sick = 3000, Dead = 1000),
                    start_drops = data.frame(strategy = "Statin", drop = 0.1, weeks = 2),
                    arrival_drops = data.frame(state = "Sick", drop = 0.2, weeks = 13))

test_that(".pex_wizard_model adds one-off costs and drops in quality of life to a Markov model", {
  m <- .pex_wizard_model(do.call(wizard_answers, c(wizard_once, age = 60, other_death = 1)))
  p <- m$parameters
  expect_equal(p$name, c("age_start", "p_other_death", "other_death_doubling", "p_healthy_sick",
                         "p_healthy_dead", "p_sick_dead", "hr_statin_healthy_sick", "c_healthy",
                         "c_sick", "c_statin_healthy", "c_statin_sick", "c_start_statin",
                         "c_arrive_sick", "c_arrive_dead", "u_healthy", "u_sick",
                         "u_drop_start_statin", "drop_weeks_start_statin", "u_drop_sick",
                         "drop_weeks_sick"))
  expect_equal(p$value[12:20], c(500, 3000, 1000, 0.9, 0.6, 0.1, 2, 0.2, 13))
  expect_match(p$description[12], "One-off cost of Statin", fixed = TRUE)
  expect_match(p$description[14], "dying (Dead)", fixed = TRUE)
  expect_match(p$description[20], "(step 7): 13.", fixed = TRUE)
  expect_equal(m$cost_categories$name, c("care", "treatment", "one_off"))
  rows <- \(x) sort(paste(x$strategy, x$state, x$value, x$expression, sep = " | "))
  drop0 <- "-u_drop_start_statin * drop_weeks_start_statin * 7 / 365.25"
  drop1 <- "-u_drop_sick * drop_weeks_sick * 7 / 365.25"
  expect_equal(rows(m$start_values), sort(c("Statin | Healthy | one_off | c_start_statin",
                                            paste("Statin | Healthy | qaly |", drop0))))
  expect_equal(rows(m$entry_values), sort(paste(
    rep(c("No statin", "Statin"), each = 3L),
    c("Sick | one_off | c_arrive_sick", "Dead | one_off | c_arrive_dead",
      paste("Sick | qaly |", drop1)), sep = " | ")))
  expect_false(any(pex_validate(m)$severity == "error"))
  plain <- .pex_wizard_model(wizard_answers())
  expect_equal(c(nrow(plain$start_values), nrow(plain$entry_values)), c(0L, 0L))
  expect_false("one_off" %in% plain$cost_categories$name)
})

test_that("a Markov model's one-off costs and drops agree with closed forms", {
  r0 <- pex_run(.pex_wizard_model(wizard_answers(discount = 0)))
  r1 <- pex_run(.pex_wizard_model(do.call(wizard_answers, c(wizard_once, discount = 0))))
  for (s in c("No statin", "Statin")) {
    tr <- r0$trace[[s]]
    p_sick <- if (s == "Statin") wizard_competing(c(0.1, 0.02), c(0.5, 1))[1] else 0.1
    sick_in <- sum(tr[1:10, 1]) * p_sick
    dead_in <- tr[[11, 3]] - tr[[1, 3]]
    at_start <- if (s == "Statin") c(500, -0.1 * 2 * 7 / 365.25) else c(0, 0)
    cost <- at_start[1] + 3000 * sick_in + 1000 * dead_in
    row <- \(r) r$summary[r$summary$strategy == s, ]
    expect_equal(row(r1)$cost - row(r0)$cost, cost)
    expect_equal(row(r1)$qaly - row(r0)$qaly, at_start[2] - 0.2 * 13 * 7 / 365.25 * sick_in)
    cats <- r1$costs_by_category
    expect_equal(cats$cost[cats$strategy == s & cats$category == "one_off"], cost)
  }
})

wizard_events <- list(
  events = c("Fall", "Stay in hospital"),
  event_rates = data.frame(event = c("Fall", "Fall", "Stay in hospital"),
                           state = c("Healthy", "Sick", "Sick"), rate = c(0.5, 1, 0.2)),
  event_effects = data.frame(strategy = "Statin", event = "Fall", rr = 0.5),
  event_costs = c(Fall = 1000, "Stay in hospital" = 5000),
  event_drops = data.frame(event = "Fall", drop = 0.1, weeks = 4))

with_events <- function(...) {
  a <- wizard_events
  changes <- list(...)
  a[names(changes)] <- changes
  a
}

test_that(".pex_wizard_model adds events that happen again and again to a Markov model", {
  m <- .pex_wizard_model(do.call(wizard_answers, wizard_events))
  p <- m$parameters
  expect_equal(p$name, c("p_healthy_sick", "p_healthy_dead", "p_sick_dead", "rate_fall_healthy",
                         "rate_fall_sick", "rate_stay_in_hospital_sick", "hr_statin_healthy_sick",
                         "rr_statin_fall", "c_healthy", "c_sick", "c_statin_healthy",
                         "c_statin_sick", "c_event_fall", "c_event_stay_in_hospital", "u_healthy",
                         "u_sick", "u_drop_event_fall", "drop_weeks_event_fall"))
  expect_equal(p$value, c(0.1, 0.02, 0.2, 0.5, 1, 0.2, 0.5, 0.5, 100, 2000, 50, 50, 1000, 5000,
                          0.9, 0.6, 0.1, 4))
  expect_match(p$description[4], paste("How many times a year, on average, does Fall happen to",
                                       "a person in Healthy? (step 4): 0.5."), fixed = TRUE)
  expect_match(p$description[8], "Rate ratio of Statin versus No statin for Fall", fixed = TRUE)
  expect_match(p$description[14], "Cost of each Stay in hospital, in every strategy, in EUR",
               fixed = TRUE)
  expect_match(p$description[18], "at each Fall lasts (step 7): 4.", fixed = TRUE)
  expect_equal(m$cost_categories$name, c("care", "treatment", "events"))
  expect_match(m$description, "the events of step 2", fixed = TRUE)
  rows <- \(x) sort(paste(x$strategy, x$state, x$value, x$expression, sep = " | "))
  loss <- "u_drop_event_fall * drop_weeks_event_fall * 7 / 365.25"
  expect_equal(rows(m$state_values), sort(c(
    paste("No statin | Healthy | utility | u_healthy - rate_fall_healthy *", loss),
    paste("Statin | Healthy | utility | u_healthy - rate_fall_healthy * rr_statin_fall *", loss),
    paste("No statin | Sick | utility | u_sick - rate_fall_sick *", loss),
    paste("Statin | Sick | utility | u_sick - rate_fall_sick * rr_statin_fall *", loss),
    paste(c("No statin", "Statin"), "| Healthy | care | c_healthy * cycle_length"),
    paste(c("No statin", "Statin"), "| Sick | care | c_sick * cycle_length"),
    "Statin | Healthy | treatment | c_statin_healthy * cycle_length",
    "Statin | Sick | treatment | c_statin_sick * cycle_length",
    "No statin | Healthy | events | rate_fall_healthy * c_event_fall * cycle_length",
    "Statin | Healthy | events | rate_fall_healthy * rr_statin_fall * c_event_fall * cycle_length",
    paste("No statin | Sick | events | (rate_fall_sick * c_event_fall +",
          "rate_stay_in_hospital_sick * c_event_stay_in_hospital) * cycle_length"),
    paste("Statin | Sick | events | (rate_fall_sick * rr_statin_fall * c_event_fall +",
          "rate_stay_in_hospital_sick * c_event_stay_in_hospital) * cycle_length"))))
  expect_false(any(pex_validate(m)$severity == "error"))
  same <- .pex_wizard_model(do.call(wizard_answers, with_events(event_effects = NULL)))$state_values
  shared <- same$value != "treatment"
  expect_equal(sum(!shared), 2L)
  expect_equal(nrow(unique(same[shared, c("state", "value", "expression")])), sum(shared) / 2)
})

test_that("a Markov model's events agree with the years in each state", {
  r0 <- pex_run(.pex_wizard_model(wizard_answers(discount = 0)))
  r1 <- pex_run(.pex_wizard_model(do.call(wizard_answers, with_events(discount = 0))))
  for (s in c("No statin", "Statin")) {
    by <- r0$by_state[r0$by_state$strategy == s, ]
    ly <- \(x) by$ly_undisc[by$state == x]
    rr <- if (s == "Statin") 0.5 else 1
    cost <- ly("Healthy") * 0.5 * rr * 1000 + ly("Sick") * (rr * 1000 + 0.2 * 5000)
    loss <- (ly("Healthy") * 0.5 + ly("Sick")) * rr * 0.1 * 4 * 7 / 365.25
    row <- \(r) r$summary[r$summary$strategy == s, ]
    expect_equal(row(r1)$cost - row(r0)$cost, cost)
    expect_equal(row(r1)$qaly - row(r0)$qaly, -loss)
    cats <- r1$costs_by_category
    expect_equal(cats$cost[cats$strategy == s & cats$category == "events"], cost)
  }
})

test_that(".pex_wizard_model adds moves that differ in the first year to a Markov model", {
  m <- .pex_wizard_model(wizard_answers(
    first_year = data.frame(from = "Sick", to = "Dead", number = 50)))
  p <- m$parameters
  expect_equal(p$name, c("p_healthy_sick", "p_healthy_dead", "p_sick_dead", "p_first_sick_dead",
                         "hr_statin_healthy_sick", "c_healthy", "c_sick", "c_statin_healthy",
                         "c_statin_sick", "u_healthy", "u_sick"))
  expect_equal(p$value[3:4], c(0.2, 0.5))
  expect_equal(p$description[3:4], c(
    paste("Of 100 people in Sick at the start of a year, after their first year there, how many",
          "have died (Dead) a year later? (step 4): 20 of 100."),
    paste("Of 100 people who have just arrived in Sick, how many have died (Dead) a year later?",
          "(step 4): 50 of 100.")))
  expect_equal(m$states$max_cycle_in_state, c(NA, 2, NA))
  tr <- m$transitions
  expect_equal(unique(tr$expression[tr$from == "Sick" & tr$to == "Dead"]),
               paste("ifelse(time_in_state < 1, rescale_prob(p_first_sick_dead, 1, cycle_length),",
                     "rescale_prob(p_sick_dead, 1, cycle_length))"))
  v <- pex_validate(m)
  expect_false(any(v$severity == "error" | v$severity == "warning" & v$section != "Settings"))
  by_hand <- function(p) {
    P <- matrix(c(1 - sum(p), p[1], 0, p[2],
                  0, 0, 0.5, 0.5,
                  0, 0, 0.8, 0.2,
                  0, 0, 0, 1), 4, byrow = TRUE)
    out <- matrix(0, 11, 4)
    out[1, ] <- c(1, 0, 0, 0)
    for (t in 2:11) out[t, ] <- out[t - 1, ] %*% P
    cbind(out[, 1], out[, 2] + out[, 3], out[, 4])
  }
  r <- pex_run(m)
  expect_equal(unname(r$trace[["No statin"]]), by_hand(c(0.1, 0.02)))
  expect_equal(unname(r$trace[["Statin"]]), by_hand(wizard_competing(c(0.1, 0.02), c(0.5, 1))))
  aged <- .pex_wizard_model(wizard_answers(
    age = 60, other_death = 1, first_year = data.frame(from = "Sick", to = "Dead", number = 50)))
  tr <- aged$transitions
  expect_equal(unique(tr$expression[tr$from == "Sick" & tr$to == "Dead"]),
               paste("q_other + (1 - q_other) * ifelse(time_in_state < 1,",
                     "rescale_prob(p_first_sick_dead, 1, cycle_length),",
                     "rescale_prob(p_sick_dead, 1, cycle_length))"))
  expect_match(aged$parameters$description[aged$parameters$name == "p_first_sick_dead"],
               "how many have died of the disease (Dead) a year later?", fixed = TRUE)
  both <- .pex_wizard_model(wizard_answers(
    first_year = data.frame(from = "Healthy", to = "Sick", number = 30)))
  tr <- both$transitions
  expect_equal(tr$expression[tr$strategy == "Statin" & tr$from == "Healthy" & tr$to == "Sick"],
               paste0("ifelse(time_in_state < 1, ",
                      wizard_two_ways("p_first_healthy_sick", "p_healthy_dead",
                                      "hr_statin_healthy_sick"), ", ",
                      wizard_two_ways("p_healthy_sick", "p_healthy_dead", "hr_statin_healthy_sick"),
                      ")"))
  expect_match(both$parameters$description[both$parameters$name == "p_first_healthy_sick"],
               "who have just arrived in Healthy (or start there), how many are in Sick",
               fixed = TRUE)
  expect_equal(unname(pex_run(both)$trace[["Statin"]][2:3, 1]),
               cumprod(c(0.68^(0.17 / 0.32), 0.88^(0.07 / 0.12))))
})

test_that("a Markov model's first-year moves hold at whole years with any cycle", {
  alive <- function(cycle) {
    m <- .pex_wizard_model(wizard_alive_dead(
      horizon = 5, cycle = cycle, first_year = data.frame(from = "Alive", to = "Dead",
                                                          number = 30)))
    list(model = m, alive = unname(pex_run(m)$trace[[1]][, 1]))
  }
  expect_equal(alive("year")$alive, c(1, 0.7 * 0.9^(0:4)))
  for (cycle in c("6 months", "3 months", "month")) {
    k <- c(`6 months` = 2, `3 months` = 4, month = 12)[[cycle]]
    x <- alive(cycle)
    expect_equal(x$model$states$max_cycle_in_state, c(k + 1, NA), label = cycle)
    expect_equal(x$alive[1 + k * (0:5)], c(1, 0.7 * 0.9^(0:4)), tolerance = 1e-12)
  }
  once <- .pex_wizard_model(wizard_alive_dead(
    horizon = 5, moves = NULL, first_year = data.frame(from = "Alive", to = "Dead", number = 30)))
  expect_equal(once$parameters$name, c("p_first_alive_dead", "c_alive", "u_alive"))
  tr <- once$transitions
  expect_equal(tr$expression[tr$from == "Alive" & tr$to == "Dead"],
               "ifelse(time_in_state < 1, rescale_prob(p_first_alive_dead, 1, cycle_length), 0)")
  v <- pex_validate(once)
  expect_false(any(v$severity == "error" |
                     v$severity == "warning" & !v$section %in% c("Settings", "Strategies")))
  expect_equal(unname(pex_run(once)$trace[[1]][, 1]), c(1, rep(0.7, 5)))
})

test_that(".pex_wizard_model adds how long effects and yearly costs last to a Markov model", {
  m <- .pex_wizard_model(do.call(wizard_answers, with_events(
    effect_years = c(Statin = 2.5), cost_years = c(Statin = 2))))
  p <- m$parameters
  mine <- match(c("years_effect_statin", "years_cost_statin"), p$name)
  expect_equal(mine, match(c("rr_statin_fall", "c_statin_sick"), p$name) + 1L)
  expect_equal(p$value[mine], c(2.5, 2))
  expect_equal(p$description[mine], c(
    paste("Years from the start that the effect of Statin lasts: its hazard ratios and rate",
          "ratios against No statin hold until then, and are 1 after (step 5): 2.5."),
    paste("Years from the start that the yearly costs of Statin last, after which they stop and",
          "the care goes on (step 6): 2.")))
  cl <- m$calculations
  expect_equal(cl$name, c("effect_share_statin", "cost_share_statin"))
  expect_equal(cl$expression, c("pmin(pmax((years_effect_statin - time) / cycle_length, 0), 1)",
                                "pmin(pmax((years_cost_statin - time) / cycle_length, 0), 1)"))
  hr <- "1 + (hr_statin_healthy_sick - 1) * effect_share_statin"
  tr <- m$transitions
  statin_sick <- \(tr) tr$expression[tr$strategy %in% "Statin" & tr$from == "Healthy" &
                                       tr$to == "Sick"]
  expect_equal(statin_sick(tr), wizard_two_ways("p_healthy_sick", "p_healthy_dead", hr))
  sv <- m$state_values
  got <- \(s, x, v) sv$expression[sv$strategy %in% s & sv$state == x & sv$value == v]
  expect_equal(got("Statin", "Sick", "treatment"),
               "c_statin_sick * cycle_length * cost_share_statin")
  expect_equal(got("Statin", "Healthy", "events"),
               paste("rate_fall_healthy * (1 + (rr_statin_fall - 1) * effect_share_statin) *",
                     "c_event_fall * cycle_length"))
  expect_equal(got("No statin", "Healthy", "events"),
               "rate_fall_healthy * c_event_fall * cycle_length")
  expect_match(m$description, paste("; some strategies' effects (their hazard ratios and rate",
                                    "ratios) and yearly costs last only some years from the",
                                    "start (steps 5 and 6)"), fixed = TRUE)
  expect_false(any(pex_validate(m)$severity == "error"))
  fy <- .pex_wizard_model(wizard_answers(
    effect_years = c(Statin = 3), first_year = data.frame(from = "Healthy", to = "Sick",
                                                          number = 20)))
  expect_equal(statin_sick(fy$transitions), paste0(
    "ifelse(time_in_state < 1, ", wizard_two_ways("p_first_healthy_sick", "p_healthy_dead", hr),
    ", ", wizard_two_ways("p_healthy_sick", "p_healthy_dead", hr), ")"))
  nothing <- .pex_wizard_model(wizard_answers(effects = NULL, effect_years = c(Statin = 2),
                                              cost_years = c("No statin" = 3)))
  expect_equal(nothing, .pex_wizard_model(wizard_answers(effects = NULL)))
})

test_that("a Markov model's effects and yearly costs stop after their years", {
  by_hand <- function(hr) {
    out <- matrix(0, 11, 3)
    out[1, ] <- c(1, 0, 0)
    for (t in 1:10) {
      p <- wizard_competing(c(0.1, 0.02), c(hr[t], 1))
      P <- matrix(c(1 - sum(p), p, 0, 0.8, 0.2, 0, 0, 1), 3, byrow = TRUE)
      out[t + 1, ] <- out[t, ] %*% P
    }
    out
  }
  trace <- \(...) unname(pex_run(.pex_wizard_model(wizard_answers(...)))$trace[["Statin"]])
  expect_equal(trace(effect_years = c(Statin = 3)), by_hand(c(rep(0.5, 3), rep(1, 7))))
  expect_equal(trace(effect_years = c(Statin = 2.5)), by_hand(c(0.5, 0.5, 0.75, rep(1, 7))))
  r <- pex_run(.pex_wizard_model(wizard_answers(discount = 0, cost_years = c(Statin = 2))))
  alive <- rowSums(by_hand(rep(0.5, 10))[, 1:2])
  cats <- r$costs_by_category
  expect_equal(cats$cost[cats$strategy == "Statin" & cats$category == "treatment"],
               50 * sum((alive[1:2] + alive[2:3]) / 2))
  whole <- \(...) pex_run(.pex_wizard_model(wizard_answers(...)))$summary
  expect_equal(whole(effect_years = c(Statin = 10), cost_years = c(Statin = 10)), whole())
})

test_that("the wizard's keys never end in a name that WARDEN keeps for itself", {
  expect_equal(.pex_wizard_key(c("Sick undisc", "Max cycles", "Healthy"), "state"),
               c("state1", "state2", "healthy"))
})

test_that("the names the wizard gives avoid the names and endings that WARDEN keeps", {
  expect_equal(.pex_wizard_unique(c("c_max_cycles", "rate_to_prob", "a", "a"), 60,
                                  "rate_to_prob"),
               c("c_max_cycles_2", "rate_to_prob_2", "a", "a_2"))
  m <- .pex_wizard_model(wizard_sim(
    strategies = c("No statin", "Max"), states = c("Healthy", "Cycles", "Dead"),
    moves = data.frame(from = c("Healthy", "Healthy", "Cycles"), to = c("Cycles", "Dead", "Dead"),
                       number = c(10, 2, 20)),
    effects = NULL, state_costs = c(Healthy = 100, Cycles = 2000),
    strategy_costs = data.frame(strategy = "Max", state = "Cycles", cost = 50),
    utilities = c(Healthy = 0.9, Cycles = 0.6)))
  expect_true("c_max_cycles_2" %in% m$parameters$name)
  expect_false(any(pex_validate(m)$severity %in% c("error", "warning")))
})

test_that(".pex_wizard_model builds a simulation from yearly numbers", {
  m <- .pex_wizard_model(wizard_sim(age = 60, age_sd = 10, other_death = 1, horizon = "lifetime"))
  expect_s3_class(m, "pex_model")
  expect_equal(m$type, "des")
  s <- m$settings
  expect_equal(c(s$patients, s$discount_costs, s$discount_effects, s$wtp),
               c(1000, 0.03, 0.03, 30000))
  expect_equal(c(s$currency, s$comparator), c("EUR", "No statin"))
  p <- m$parameters
  expect_equal(p$name, c("age_start", "age_sd", "p_other_death", "other_death_doubling",
                         "p_healthy_sick", "p_healthy_dead", "p_sick_dead",
                         "hr_statin_healthy_sick", "c_healthy", "c_sick", "c_statin_healthy",
                         "c_statin_sick", "u_healthy", "u_sick"))
  expect_equal(p$value, c(60, 10, 0.01, 8, 0.1, 0.02, 0.2, 0.5, 100, 2000, 50, 50, 0.9, 0.6))
  expect_true(all(p$dist == "fixed"))
  hs <- "p_healthy_sick + p_healthy_dead"
  expect_equal(m$calculations$name,
               c("rate_other_death", "r_healthy_sick", "r_healthy_dead", "r_sick_dead"))
  expect_equal(m$calculations$expression,
               c("prob_to_rate(p_other_death)",
                 paste0("prob_to_rate(", hs, ") * p_healthy_sick / (", hs, ")"),
                 paste0("prob_to_rate(", hs, ") * p_healthy_dead / (", hs, ")"),
                 "prob_to_rate(p_sick_dead)"))
  it <- m$items
  expect_equal(it$name, c("age", "time_other_death", "utility", "care", "treatment", "state"))
  expect_equal(it$level, c("patient", "patient", rep("patient_strategy", 4L)))
  expect_equal(it$expression, c(
    paste("qnorm(runif(1, pnorm(0, age_start, age_sd), pnorm(100, age_start, age_sd)),",
          "age_start, age_sd)"),
    paste("qgompertz(runif(1), log(2) / other_death_doubling,",
          "rate_other_death * 2^((age - age_start) / other_death_doubling))"),
    "u_healthy", "c_healthy", "0", "\"Healthy\""))
  expect_equal(it$output, c(TRUE, rep(FALSE, 5L)))
  expect_identical(m$settings$state_item, "state")
  expect_equal(m$events$name, c("start", "to_sick", "to_dead", "other_death", "horizon_end"))
  rx <- m$reactions
  expect_equal(paste(rx$event, rx$strategy, rx$action, rx$target, rx$expression, sep = " | "), c(
    " |  | schedule | start | 0",
    " | No statin | schedule | to_sick | qexp(runif(1), r_healthy_sick)",
    " | Statin | schedule | to_sick | qexp(runif(1), r_healthy_sick * hr_statin_healthy_sick)",
    " |  | schedule | to_dead | qexp(runif(1), r_healthy_dead)",
    " |  | schedule | other_death | time_other_death",
    " |  | schedule | horizon_end | 100 - age",
    " | Statin | set | treatment | c_statin_healthy",
    "to_sick |  | set | state | \"Sick\"",
    "to_sick |  | set | utility | u_sick",
    "to_sick |  | set | care | c_sick",
    "to_sick | No statin | set | treatment | 0",
    "to_sick | Statin | set | treatment | c_statin_sick",
    "to_sick |  | schedule | to_dead | time + qexp(runif(1), r_sick_dead)",
    "to_dead |  | set | state | \"Dead\"",
    "to_dead |  | end |  | ",
    "other_death |  | set | state | \"Dead\"",
    "other_death |  | end |  | ",
    "horizon_end |  | end |  | "))
  expect_true(all(rx$condition == ""))
  oc <- m$outcomes
  expect_equal(oc$variable, c("utility", "care", "treatment"))
  expect_equal(oc$kind, c("qaly", "cost", "cost"))
  expect_true(all(oc$accrual == "ongoing"))
  expect_false(any(pex_validate(m)$severity %in% c("error", "warning")))
  short <- .pex_wizard_model(wizard_sim(effects = NULL, strategy_costs = NULL))
  expect_equal(short$parameters$name[1L], "horizon")
  expect_equal(short$parameters$value[1L], 10)
  expect_false(any(c("age", "time_other_death", "treatment") %in% short$items$name))
  expect_equal(short$reactions$expression[short$reactions$target == "horizon_end"], "horizon")
})

test_that(".pex_wizard_model gives each strategy rows of its own, whatever its name", {
  st <- c("Soins \u00e9", "Nouveau \"X\" \\")
  m <- .pex_wizard_model(wizard_sim(
    strategies = st, patients = 20,
    effects = data.frame(strategy = st[2], from = "Healthy", to = "Sick", hr = 0.5),
    strategy_costs = data.frame(strategy = st[2], state = "Sick", cost = 50)))
  expect_equal(unique(m$reactions$strategy), c("", st))
  expect_false(any(grepl("strategy", c(m$items$expression, m$reactions$expression))))
  expect_false(any(pex_validate(m)$severity == "error"))
  expect_equal(pex_run(m)$summary$strategy, st)
})

test_that("a simulation's moves out of a state keep their yearly numbers", {
  m <- .pex_wizard_model(wizard_sim(
    moves = data.frame(from = "Healthy", to = c("Sick", "Dead"), number = c(40, 40)),
    horizon = 1, patients = 4000))
  rx <- m$reactions
  expect_equal(rx$target[rx$event == "to_sick" & rx$action == "remove"], "to_dead")
  r <- pex_run(m)
  rates <- c(0.5, 1) * -log(0.2) / 2
  expected <- rbind(c(0.4, 0.4), -expm1(-sum(rates)) * rates / sum(rates))
  for (i in 1:2) {
    ev <- r$events[r$events$strategy == m$strategies$name[i], ]
    got <- ev$per_patient[match(c("to_sick", "to_dead"), ev$event)]
    se <- sqrt(expected[i, ] * (1 - expected[i, ]) / 4000)
    expect_lt(max(abs(got - expected[i, ]) / se), 4)
  }
})

test_that("a simulation's life years, QALYs and costs agree with closed forms", {
  r <- pex_run(.pex_wizard_model(wizard_sim(
    strategies = "Usual care", effects = NULL, strategy_costs = NULL,
    moves = data.frame(from = c("Healthy", "Sick"), to = c("Sick", "Dead"), number = c(50, 20)),
    state_costs = c(Healthy = 0, Sick = 1000), utilities = c(Healthy = 1, Sick = 0),
    discount = 0, patients = 4000)))
  h <- -log(0.5)
  d <- -log(0.8)
  qaly <- -expm1(-10 * h) / h
  ly <- (d * -expm1(-10 * h) / h - h * -expm1(-10 * d) / d) / (d - h)
  expected <- c(cost = 1000 * (ly - qaly), qaly = qaly, ly = ly)
  for (k in names(expected)) {
    se <- r$mc_se$se[r$mc_se$measure == k]
    expect_lt(abs(r$summary[[k]] - expected[[k]]) / se, 4, label = k)
  }
})

test_that("death from other causes in a simulation follows Gompertz's law from each age", {
  r <- pex_run(.pex_wizard_model(wizard_sim(
    strategies = "Usual care", effects = NULL, strategy_costs = NULL,
    states = c("Alive", "Dead"), start = "Alive", moves = NULL, state_costs = c(Alive = 0),
    utilities = c(Alive = 1), age = 60, other_death = 1, horizon = "lifetime", discount = 0,
    patients = 4000)))
  rate <- -log(0.99)
  shape <- log(2) / 8
  surv <- \(t) exp(-rate / shape * expm1(shape * t))
  se <- r$mc_se$se[r$mc_se$measure == "ly"]
  expect_lt(abs(r$summary$ly - stats::integrate(surv, 0, 40)$value) / se, 4)
  alive <- r$events$per_patient[r$events$event == "horizon_end"]
  expect_lt(abs(alive - surv(40)) / sqrt(surv(40) * (1 - surv(40)) / 4000), 4)
})

test_that("a simulation draws each person's age, the same in every strategy", {
  r <- pex_run(.pex_wizard_model(wizard_sim(effects = NULL, strategy_costs = NULL, age = 95,
                                            age_sd = 10, horizon = 1, patients = 1000)))
  pt <- r$patients
  age <- pt$age[pt$strategy == "No statin"]
  expect_equal(pt$age[pt$strategy == "Statin"], age)
  expect_true(all(age > 0 & age < 100))
  lo <- (0 - 95) / 10
  hi <- (100 - 95) / 10
  mean_age <- 95 + 10 * (dnorm(lo) - dnorm(hi)) / (pnorm(hi) - pnorm(lo))
  expect_lt(abs(mean(age) - mean_age) / (sd(age) / sqrt(1000)), 4)
  expect_equal(r$summary[1, -1], r$summary[2, -1], ignore_attr = TRUE)
})

test_that(".pex_wizard_model adds one-off costs and drops in quality of life to a simulation", {
  m <- .pex_wizard_model(do.call(wizard_sim, c(wizard_once, age = 60, other_death = 1,
                                               horizon = "lifetime")))
  it <- m$items
  expect_equal(it$name, c("age", "time_other_death", "utility", "care", "treatment", "one_off",
                          "one_off_qaly", "state"))
  expect_equal(it$level[6:7], rep("patient_strategy", 2L))
  expect_equal(it$expression[6:7], c("0", "0"))
  rx <- m$reactions
  got <- paste(rx$event, rx$strategy, rx$action, rx$target, rx$expression, sep = " | ")
  expect_equal(got[rx$event == "start"], c(
    "start | No statin | set | one_off | 0", "start | Statin | set | one_off | c_start_statin",
    "start | No statin | set | one_off_qaly | 0",
    paste("start | Statin | set | one_off_qaly |",
          "-u_drop_start_statin * drop_weeks_start_statin * 7 / 365.25")))
  expect_equal(got[rx$event == "to_sick" & rx$target %in% c("one_off", "one_off_qaly")], c(
    "to_sick |  | set | one_off | c_arrive_sick",
    "to_sick |  | set | one_off_qaly | -u_drop_sick * drop_weeks_sick * 7 / 365.25"))
  expect_equal(got[rx$event %in% c("to_dead", "other_death")], c(
    "to_dead |  | set | state | \"Dead\"", "to_dead |  | set | one_off | c_arrive_dead",
    "to_dead |  | end |  | ", "other_death |  | set | state | \"Dead\"",
    "other_death |  | set | one_off | c_arrive_dead", "other_death |  | end |  | "))
  oc <- m$outcomes
  expect_equal(oc$variable, c("utility", "care", "treatment", "one_off", "one_off_qaly"))
  expect_equal(oc$kind, c("qaly", "cost", "cost", "cost", "qaly"))
  expect_equal(oc$accrual, c(rep("ongoing", 3L), "instant", "instant"))
  expect_false(any(pex_validate(m)$severity %in% c("error", "warning")))
})

test_that("a simulation's one-off costs and drops agree with the events that set them", {
  r <- pex_run(.pex_wizard_model(do.call(wizard_sim, c(
    wizard_once, age = 60, other_death = 1, horizon = "lifetime", discount = 0, patients = 300))))
  for (s in c("No statin", "Statin")) {
    ev <- r$events[r$events$strategy == s, ]
    n <- \(e) ev$per_patient[ev$event == e]
    oc <- r$outcomes[r$outcomes$strategy == s, ]
    at_start <- if (s == "Statin") c(500, -0.1 * 2 * 7 / 365.25) else c(0, 0)
    expect_equal(oc$value_undisc[oc$variable == "one_off"],
                 at_start[1] + 3000 * n("to_sick") + 1000 * (n("to_dead") + n("other_death")))
    expect_equal(oc$value_undisc[oc$variable == "one_off_qaly"],
                 at_start[2] - 0.2 * 13 * 7 / 365.25 * n("to_sick"))
  }
  same <- pex_run(.pex_wizard_model(wizard_sim(
    effects = NULL, strategy_costs = NULL, patients = 50,
    start_costs = c("No statin" = 200, Statin = 500))))
  expect_equal(same$outcomes$value[same$outcomes$variable == "one_off"], c(200, 500))
  expect_equal(diff(same$summary$cost), 300)
  expect_equal(diff(same$summary$qaly), 0)
})

test_that(".pex_wizard_model adds events that happen again and again to a simulation", {
  m <- .pex_wizard_model(do.call(wizard_sim, with_events(age = 60, other_death = 1,
                                                         horizon = "lifetime")))
  cl <- m$calculations
  expect_equal(cl$name, c("rate_other_death", "r_healthy_sick", "r_healthy_dead", "r_sick_dead",
                          "rr_max_fall"))
  expect_equal(cl$expression[5], "max(1, rr_statin_fall)")
  it <- m$items
  expect_equal(it$name, c("age", "time_other_death", "utility", "care", "treatment",
                          "one_off_qaly", "events", "rate_fall", "n_fall",
                          "rate_stay_in_hospital", "n_stay_in_hospital", "state"))
  expect_equal(it$expression[7:11], c("0", "rate_fall_healthy * rr_max_fall", "0", "0", "0"))
  expect_equal(it$level[7:11], rep("patient_strategy", 5L))
  expect_equal(m$events$name, c("start", "to_sick", "to_dead", "other_death", "horizon_end",
                                "fall", "stay_in_hospital"))
  rx <- m$reactions
  got <- paste(rx$event, rx$strategy, rx$action, rx$target, rx$expression, sep = " | ")
  expect_equal(utils::tail(got[rx$event == ""], 1L),
               " |  | schedule | fall | qexp(runif(1), rate_fall)")
  expect_equal(utils::tail(got[rx$event == "to_sick"], 4L), c(
    "to_sick |  | set | rate_fall | rate_fall_sick * rr_max_fall",
    "to_sick |  | schedule | fall | time + qexp(runif(1), rate_fall)",
    "to_sick |  | set | rate_stay_in_hospital | rate_stay_in_hospital_sick",
    "to_sick |  | schedule | stay_in_hospital | time + qexp(runif(1), rate_stay_in_hospital)"))
  expect_equal(got[rx$event == "fall"], c(
    "fall | No statin | set | n_fall | as.numeric(runif(1) < 1 / rr_max_fall)",
    "fall | Statin | set | n_fall | as.numeric(runif(1) < rr_statin_fall / rr_max_fall)",
    "fall |  | set | events | c_event_fall * n_fall",
    "fall |  | set | one_off_qaly | -u_drop_event_fall * drop_weeks_event_fall * 7 / 365.25 * n_fall",
    "fall |  | schedule | fall | time + qexp(runif(1), rate_fall)"))
  expect_equal(got[rx$event == "stay_in_hospital"], c(
    "stay_in_hospital |  | set | n_stay_in_hospital | 1",
    "stay_in_hospital |  | set | events | c_event_stay_in_hospital * n_stay_in_hospital",
    paste("stay_in_hospital |  | schedule | stay_in_hospital |",
          "time + qexp(runif(1), rate_stay_in_hospital)")))
  oc <- m$outcomes
  expect_equal(oc$variable, c("utility", "care", "treatment", "one_off_qaly", "events", "n_fall",
                              "n_stay_in_hospital"))
  expect_equal(oc$kind, c("qaly", "cost", "cost", "qaly", "cost", "other", "other"))
  expect_equal(oc$accrual, c(rep("ongoing", 3L), rep("instant", 4L)))
  expect_false(any(pex_validate(m)$severity %in% c("error", "warning")))
  well <- .pex_wizard_model(wizard_sim(events = "Fall", event_rates = data.frame(
    event = "Fall", state = "Healthy", rate = 0.5)))
  rx <- well$reactions
  expect_equal(paste(rx$action, rx$target, rx$expression)[rx$event == "to_sick" &
                                                            rx$target %in% c("rate_fall", "fall")],
               c("set rate_fall 0", "remove fall "))
  odd <- c("I", "2nd stroke", "Fall undisc")
  odd <- .pex_wizard_model(wizard_sim(events = odd, event_rates = data.frame(
    event = odd, state = "Healthy", rate = 1)))
  expect_equal(utils::tail(odd$events$name, 3L), c("event_i", "event_2nd_stroke", "event3"))
  expect_false(any(pex_validate(odd)$severity == "error"))
})

test_that("a simulation's events agree with their rate, costs and drops, in common random numbers", {
  a <- wizard_sim(strategies = c("A", "B"), states = c("Alive", "Dead"), start = "Alive",
                  moves = data.frame(from = "Alive", to = "Dead", number = 10), effects = NULL,
                  state_costs = c(Alive = 0), strategy_costs = NULL, utilities = c(Alive = 1),
                  horizon = 10, discount = 0, events = "Fall",
                  event_rates = data.frame(event = "Fall", state = "Alive", rate = 2),
                  event_effects = data.frame(strategy = "B", event = "Fall", rr = 0.5),
                  event_costs = c(Fall = 100),
                  event_drops = data.frame(event = "Fall", drop = 0.1, weeks = 2))
  r <- pex_run(.pex_wizard_model(a))
  oc <- \(s, v) r$outcomes$value_undisc[r$outcomes$strategy == s & r$outcomes$variable == v]
  years <- (1 - 0.9^10) / -log(0.9)
  mc <- r$mc_se[r$mc_se$measure == "cost", ]
  for (s in c("A", "B")) {
    expect_equal(oc(s, "events"), 100 * oc(s, "n_fall"))
    expect_equal(oc(s, "one_off_qaly"), -0.1 * 2 * 7 / 365.25 * oc(s, "n_fall"))
    rate <- if (s == "A") 2 else 1
    expect_lt(abs(oc(s, "n_fall") - rate * years), 4 * mc$se[mc$strategy == s] / 100)
  }
  expect_equal(r$summary$ly_undisc[1], r$summary$ly_undisc[2])
  ev <- r$events[r$events$event == "fall", ]
  expect_equal(ev$count[1], ev$count[2])
})

test_that(".pex_wizard_model adds moves that differ in the first year to a simulation", {
  m <- .pex_wizard_model(wizard_sim(
    first_year = data.frame(from = "Sick", to = "Dead", number = 50)))
  expect_equal(m$parameters$name[1:5], c("horizon", "p_healthy_sick", "p_healthy_dead",
                                         "p_sick_dead", "p_first_sick_dead"))
  expect_equal(m$calculations$name,
               c("r_healthy_sick", "r_healthy_dead", "r_sick_dead", "r_first_sick_dead"))
  expect_equal(m$calculations$expression[3:4],
               c("prob_to_rate(p_sick_dead)", "prob_to_rate(p_first_sick_dead)"))
  expect_equal(m$events$name, c("start", "to_sick", "to_dead", "year_in_sick", "horizon_end"))
  expect_match(m$events$description[4], "A year after arriving in Sick", fixed = TRUE)
  rx <- m$reactions
  expect_equal(paste(rx$event, rx$strategy, rx$action, rx$target, rx$expression, sep = " | "), c(
    " |  | schedule | start | 0",
    " | No statin | schedule | to_sick | qexp(runif(1), r_healthy_sick)",
    " | Statin | schedule | to_sick | qexp(runif(1), r_healthy_sick * hr_statin_healthy_sick)",
    " |  | schedule | to_dead | qexp(runif(1), r_healthy_dead)",
    " |  | schedule | horizon_end | horizon",
    " | Statin | set | treatment | c_statin_healthy",
    "to_sick |  | set | state | \"Sick\"",
    "to_sick |  | set | utility | u_sick",
    "to_sick |  | set | care | c_sick",
    "to_sick | No statin | set | treatment | 0",
    "to_sick | Statin | set | treatment | c_statin_sick",
    "to_sick |  | schedule | to_dead | time + qexp(runif(1), r_first_sick_dead)",
    "to_sick |  | schedule | year_in_sick | time + 1",
    "to_dead |  | set | state | \"Dead\"",
    "to_dead |  | end |  | ",
    "year_in_sick |  | schedule | to_dead | time + qexp(runif(1), r_sick_dead)",
    "horizon_end |  | end |  | "))
  expect_false(any(pex_validate(m)$severity %in% c("error", "warning")))
  back <- .pex_wizard_model(wizard_sim(
    strategies = "Usual care", effects = NULL, strategy_costs = NULL,
    moves = data.frame(from = c("Healthy", "Sick", "Sick"), to = c("Sick", "Healthy", "Dead"),
                       number = c(10, 30, 20)),
    first_year = data.frame(from = c("Sick", "Healthy"), to = c("Healthy", "Dead"),
                            number = c(0, 5))))
  expect_equal(back$parameters$name,
               c("horizon", "p_healthy_sick", "p_sick_healthy", "p_sick_dead",
                 "p_first_healthy_dead", "c_healthy", "c_sick", "u_healthy", "u_sick"))
  sk <- "p_sick_healthy + p_sick_dead"
  hf <- "p_healthy_sick + p_first_healthy_dead"
  expect_equal(back$calculations$name,
               c("r_healthy_sick", "r_sick_healthy", "r_sick_dead", "r_first_healthy_sick",
                 "r_first_healthy_dead", "r_first_sick_dead"))
  expect_equal(back$calculations$expression,
               c("prob_to_rate(p_healthy_sick)",
                 paste0("prob_to_rate(", sk, ") * p_sick_healthy / (", sk, ")"),
                 paste0("prob_to_rate(", sk, ") * p_sick_dead / (", sk, ")"),
                 paste0("prob_to_rate(", hf, ") * p_healthy_sick / (", hf, ")"),
                 paste0("prob_to_rate(", hf, ") * p_first_healthy_dead / (", hf, ")"),
                 "prob_to_rate(p_sick_dead)"))
  expect_equal(back$events$name, c("start", "to_healthy", "to_sick", "to_dead",
                                   "year_in_healthy", "year_in_sick", "horizon_end"))
  rx <- back$reactions
  expect_equal(paste(rx$event, rx$strategy, rx$action, rx$target, rx$expression, sep = " | "), c(
    " |  | schedule | start | 0",
    " |  | schedule | to_sick | qexp(runif(1), r_first_healthy_sick)",
    " |  | schedule | to_dead | qexp(runif(1), r_first_healthy_dead)",
    " |  | schedule | year_in_healthy | 1",
    " |  | schedule | horizon_end | horizon",
    "to_healthy |  | set | state | \"Healthy\"",
    "to_healthy |  | set | utility | u_healthy",
    "to_healthy |  | set | care | c_healthy",
    "to_healthy |  | remove | year_in_sick | ",
    "to_healthy |  | schedule | to_sick | time + qexp(runif(1), r_first_healthy_sick)",
    "to_healthy |  | schedule | to_dead | time + qexp(runif(1), r_first_healthy_dead)",
    "to_healthy |  | schedule | year_in_healthy | time + 1",
    "to_sick |  | set | state | \"Sick\"",
    "to_sick |  | set | utility | u_sick",
    "to_sick |  | set | care | c_sick",
    "to_sick |  | remove | year_in_healthy | ",
    "to_sick |  | schedule | to_dead | time + qexp(runif(1), r_first_sick_dead)",
    "to_sick |  | schedule | year_in_sick | time + 1",
    "to_dead |  | set | state | \"Dead\"",
    "to_dead |  | end |  | ",
    "year_in_healthy |  | schedule | to_sick | time + qexp(runif(1), r_healthy_sick)",
    "year_in_healthy |  | remove | to_dead | ",
    "year_in_sick |  | schedule | to_healthy | time + qexp(runif(1), r_sick_healthy)",
    "year_in_sick |  | schedule | to_dead | time + qexp(runif(1), r_sick_dead)",
    "horizon_end |  | end |  | "))
  v <- pex_validate(back)
  expect_false(any(v$severity == "error" | v$severity == "warning" & v$section != "Strategies"))
})

test_that("a simulation's moves keep their first-year numbers and their later ones", {
  m <- .pex_wizard_model(wizard_sim(
    moves = data.frame(from = "Healthy", to = c("Sick", "Dead"), number = c(10, 5)),
    first_year = data.frame(from = "Healthy", to = c("Sick", "Dead"), number = c(40, 40)),
    horizon = 1, patients = 4000))
  r <- pex_run(m)
  rates <- c(0.5, 1) * -log(0.2) / 2
  expected <- rbind(c(0.4, 0.4), -expm1(-sum(rates)) * rates / sum(rates))
  for (i in 1:2) {
    ev <- r$events[r$events$strategy == m$strategies$name[i], ]
    got <- ev$per_patient[match(c("to_sick", "to_dead"), ev$event)]
    se <- sqrt(expected[i, ] * (1 - expected[i, ]) / 4000)
    expect_lt(max(abs(got - expected[i, ]) / se), 4)
  }
  sv <- pex_run(.pex_wizard_model(wizard_sim(
    strategies = "Usual care", effects = NULL, strategy_costs = NULL,
    states = c("Alive", "Dead"), start = "Alive", state_costs = c(Alive = 0),
    utilities = c(Alive = 1), moves = data.frame(from = "Alive", to = "Dead", number = 10),
    first_year = data.frame(from = "Alive", to = "Dead", number = 30), horizon = 3,
    patients = 4000)))$survival
  alive <- vapply(c(1, 2, 2.999), \(t) sv$alive[max(which(sv$time <= t))], numeric(1))
  expected <- 0.7 * 0.9^(0:2)
  expect_lt(max(abs(alive - expected) / sqrt(expected * (1 - expected) / 4000)), 4)
})

wizard_traits <- list(
  traits = c("Woman", "Smoker"), trait_shares = c(Woman = 50, Smoker = 20),
  trait_effects = data.frame(trait = c("Woman", "Smoker", "Smoker"),
                             from = c("Healthy", "Healthy", "Sick"),
                             to = c("Sick", "Sick", "Dead"), hr = c(0.8, 2, 1.5)))

with_traits <- function(...) {
  a <- wizard_traits
  changes <- list(...)
  a[names(changes)] <- changes
  do.call(wizard_sim, a)
}

test_that(".pex_wizard_model adds characteristics other than age to a simulation", {
  m <- .pex_wizard_model(do.call(with_traits, c(wizard_events, list(
    age = 60, other_death = 1, trait_other = c(Smoker = 2),
    trait_event_effects = data.frame(trait = "Smoker", event = "Fall", rr = 1.5)))))
  p <- m$parameters
  mine <- grepl("woman|smoker", p$name)
  expect_equal(which(mine), match("rr_statin_fall", p$name) + 1:7)
  expect_equal(p$name[mine], c("share_woman", "share_smoker", "hr_woman_healthy_sick",
                               "hr_smoker_healthy_sick", "hr_smoker_sick_dead",
                               "hr_smoker_other_death", "rr_smoker_fall"))
  expect_equal(p$value[mine], c(0.5, 0.2, 0.8, 2, 1.5, 2, 1.5))
  expect_equal(p$description[mine][c(1, 3, 6, 7)], c(
    "Of 100 people at the start, how many have the characteristic Woman? (step 5): 50 of 100.",
    paste("Hazard ratio of moving from Healthy to Sick for people with the characteristic Woman,",
          "against those without it (step 5): 0.8."),
    paste("Hazard ratio of death from other causes for people with the characteristic Smoker,",
          "against those without it (step 5): 2."),
    paste("Rate ratio of Fall for people with the characteristic Smoker, against those without",
          "it, the same in every state (step 5): 1.5.")))
  it <- m$items
  expect_equal(it$name[1:8], c("age", "has_woman", "has_smoker", "hr_person_healthy_sick",
                               "hr_person_sick_dead", "hr_person_other_death", "rr_person_fall",
                               "time_other_death"))
  expect_equal(it$level[1:8], rep("patient", 8L))
  expect_equal(it$output[1:8], c(TRUE, TRUE, TRUE, rep(FALSE, 5L)))
  expect_equal(it$expression[2:8], c(
    "as.numeric(runif(1) < share_woman)", "as.numeric(runif(1) < share_smoker)",
    "hr_woman_healthy_sick^has_woman * hr_smoker_healthy_sick^has_smoker",
    "hr_smoker_sick_dead^has_smoker", "hr_smoker_other_death^has_smoker",
    "rr_smoker_fall^has_smoker",
    paste("qgompertz(runif(1), log(2) / other_death_doubling, rate_other_death *",
          "hr_person_other_death * 2^((age - age_start) / other_death_doubling))")))
  expect_equal(it$expression[it$name == "rate_fall"],
               "rate_fall_healthy * rr_max_fall * rr_person_fall")
  rx <- m$reactions
  got <- paste(rx$event, rx$strategy, rx$action, rx$target, rx$expression, sep = " | ")
  expect_equal(got[rx$event == "" & rx$target %in% c("to_sick", "to_dead")], c(
    " | No statin | schedule | to_sick | qexp(runif(1), r_healthy_sick * hr_person_healthy_sick)",
    paste(" | Statin | schedule | to_sick | qexp(runif(1), r_healthy_sick *",
          "hr_person_healthy_sick * hr_statin_healthy_sick)"),
    " |  | schedule | to_dead | qexp(runif(1), r_healthy_dead)"))
  expect_true(all(c(
    "to_sick |  | schedule | to_dead | time + qexp(runif(1), r_sick_dead * hr_person_sick_dead)",
    "to_sick |  | set | rate_fall | rate_fall_sick * rr_max_fall * rr_person_fall") %in% got))
  expect_match(m$description, paste("Each person has each characteristic of step 3 (Woman and",
                                    "Smoker) or not, by chance"), fixed = TRUE)
  expect_false(any(pex_validate(m)$severity %in% c("error", "warning")))
  m$settings$patients <- 50
  expect_equal(nrow(pex_run(m)$summary), 2L)
  plain <- .pex_wizard_model(with_traits(
    traits = "Woman", trait_shares = c(Woman = 50),
    trait_effects = data.frame(trait = "Woman", from = "Healthy", to = "Sick", hr = 1)))
  base <- .pex_wizard_model(wizard_sim())
  expect_equal(setdiff(plain$parameters$name, base$parameters$name), "share_woman")
  expect_equal(plain$items$name, c("has_woman", base$items$name))
  expect_equal(plain$reactions, base$reactions)
})

test_that("a simulation multiplies the characteristics' ratios of death from other causes", {
  m <- .pex_wizard_model(with_traits(age = 60, other_death = 1,
                                     trait_other = c(Woman = 0.5, Smoker = 2)))
  expect_identical(m$items$expression[m$items$name == "hr_person_other_death"],
                   "hr_woman_other_death^has_woman * hr_smoker_other_death^has_smoker")
  expect_false(any(pex_validate(m)$severity %in% c("error", "warning")))
})

test_that("a simulation's characteristics change the risks of the people who have them", {
  r <- pex_run(.pex_wizard_model(with_traits(
    strategies = c("A", "B"), effects = NULL, strategy_costs = NULL,
    states = c("Alive", "Dead"), start = "Alive",
    moves = data.frame(from = "Alive", to = "Dead", number = 10), state_costs = c(Alive = 0),
    utilities = c(Alive = 1), horizon = 1, discount = 0, patients = 4000, traits = "Smoker",
    trait_shares = c(Smoker = 50),
    trait_effects = data.frame(trait = "Smoker", from = "Alive", to = "Dead", hr = 2))))
  pt <- r$patients
  smoker <- pt$has_smoker[pt$strategy == "A"]
  expect_equal(pt$has_smoker[pt$strategy == "B"], smoker)
  expect_true(all(smoker %in% 0:1))
  expect_lt(abs(mean(smoker) - 0.5) / sqrt(0.25 / 4000), 4)
  ly <- pt$ly_undisc[pt$strategy == "A"]
  for (hr in 1:2) {
    rate <- -log(0.9) * hr
    x <- ly[smoker == hr - 1]
    expect_lt(abs(mean(x) + expm1(-rate) / rate) / (sd(x) / sqrt(length(x))), 4, label = hr)
  }
  expect_equal(r$summary[1, -1], r$summary[2, -1], ignore_attr = TRUE)
})

test_that("a simulation adds characteristics that people gain, by year or at an event (L47)", {
  m <- .pex_wizard_model(do.call(with_traits, c(wizard_events, list(
    age = 60, other_death = 1, trait_other = c(Smoker = 2),
    trait_event_effects = data.frame(trait = "Smoker", event = "Fall", rr = 1.5),
    trait_gains = c(Smoker = 5), trait_gain_events = c(Woman = "Fall")))))
  p <- m$parameters
  expect_equal(p$name[match("share_smoker", p$name) + 1L], "p_gain_smoker")
  expect_equal(p$value[p$name == "p_gain_smoker"], 0.05)
  expect_equal(m$calculations$expression[m$calculations$name == "r_gain_smoker"],
               "prob_to_rate(p_gain_smoker)")
  it <- m$items
  level <- stats::setNames(it$level, it$name)
  expect_equal(unname(level[c("hr_person_healthy_sick", "hr_person_sick_dead",
                              "hr_person_other_death", "rr_person_fall", "time_gain_smoker",
                              "with_woman", "with_smoker")]),
               c("patient_strategy", "patient_strategy", "patient", "patient_strategy",
                 "patient", "patient_strategy", "patient_strategy"))
  expect_equal(it$expression[it$name == "time_gain_smoker"], "qexp(runif(1), r_gain_smoker)")
  expect_equal(utils::tail(m$events$name, 2L), c("gain_woman", "gain_smoker"))
  rx <- m$reactions
  got <- paste(rx$event, rx$strategy, rx$action, rx$target, rx$expression, rx$condition,
               sep = " | ")
  pending <- \(x) paste0("has_event(\"", x, "\", exclude_inf = TRUE)")
  expect_true(all(c(
    " |  | schedule | gain_smoker | time_gain_smoker | has_smoker == 0",
    "fall |  | schedule | gain_woman | time | with_woman == 0 && n_fall == 1",
    "gain_smoker |  | set | with_smoker | 1 | ",
    paste("gain_smoker |  | set | hr_person_healthy_sick | hr_woman_healthy_sick^with_woman *",
          "hr_smoker_healthy_sick^with_smoker | "),
    paste0("gain_smoker |  | schedule | to_sick | time + (get_event(\"to_sick\") - time) / ",
           "hr_smoker_healthy_sick | state == \"Healthy\" && ", pending("to_sick")),
    paste0("gain_smoker |  | schedule | to_dead | time + (get_event(\"to_dead\") - time) / ",
           "hr_smoker_sick_dead | state == \"Sick\" && ", pending("to_dead")),
    "gain_smoker |  | set | rate_fall | rate_fall * rr_smoker_fall | ",
    paste0("gain_smoker |  | schedule | fall | time + (get_event(\"fall\") - time) / ",
           "rr_smoker_fall | ", pending("fall"))) %in% got))
  expect_match(m$description, "People can gain Woman and Smoker during the simulation",
               fixed = TRUE)
  expect_false(any(pex_validate(m)$severity %in% c("error", "warning")))
  m$settings$patients <- 50
  expect_equal(nrow(pex_run(m)$summary), 2L)
})

test_that("the times drawn again when a characteristic is gained keep each person's luck", {
  # The rows of `event` for strategy `s` run with `values`; the pending times.
  react <- function(m, event, s, values, due) {
    env <- list2env(c(as.list(stats::setNames(m$parameters$value, m$parameters$name)), values),
                    parent = asNamespace("PExEasy"))
    env$get_event <- function(x) due[[x]]
    env$has_event <- function(x, exclude_inf = FALSE) {
      !is.null(due[[x]]) && (!exclude_inf || is.finite(due[[x]]))
    }
    rx <- m$reactions[m$reactions$event == event & m$reactions$strategy %in% c("", s), ]
    for (k in seq_len(nrow(rx))) {
      if (nzchar(rx$condition[k]) && !eval(str2lang(rx$condition[k]), env)) next
      v <- eval(str2lang(rx$expression[k]), env)
      if (rx$action[k] == "set") assign(rx$target[k], v, envir = env)
      if (rx$action[k] == "schedule") due[[rx$target[k]]] <- v
    }
    due
  }
  start <- list(state = "Healthy", has_woman = 0, has_smoker = 0, with_woman = 0,
                with_smoker = 0, hazard_draw = 0, effect_share = 0, fade_draw = 0, age = 60)
  # The integral of the shape of Statin's hazard (0.5 for 3 years, fading
  # over B years) from a to b, and the time that uses up 1 / th of it to due.
  shape <- function(a, b, B) {
    g <- \(x) ifelse(x < 3, 0.5, ifelse(x < 3 + B, 1 - 0.5 * (3 + B - x) / B, 1))
    cuts <- sort(unique(c(a, b, 3, 3 + B)))
    cuts <- cuts[cuts >= a & cuts <= b]
    sum(vapply(seq_len(length(cuts) - 1L), \(i) {
      stats::integrate(g, cuts[i], cuts[i + 1L], rel.tol = 1e-13)$value
    }, numeric(1)))
  }
  again <- function(t0, due, th, B) {
    left <- shape(t0, due, B) / th
    stats::uniroot(\(x) shape(t0, x, B) - left, c(t0, t0 + 200), tol = 1e-13)$root
  }
  for (B in c(2, 0)) {
    fade <- if (B > 0) c(Statin = B)
    m <- .pex_wizard_model(with_traits(effect_years = c(Statin = 3), effect_fade = fade,
                                       trait_gains = c(Woman = 5, Smoker = 5)))
    for (t0 in c(1, 3.5, 6)) {
      for (wait in c(0.7, 2.4, 6.3)) {
        for (trait in c("smoker", "woman")) {
          th <- c(smoker = 2, woman = 0.8)[[trait]]
          due <- list(to_sick = t0 + wait, to_dead = t0 + 1)
          got <- react(m, paste0("gain_", trait), "Statin", c(start, time = t0), due)
          expect_equal(got$to_sick, again(t0, t0 + wait, th, B), tolerance = 1e-9,
                       label = paste(B, t0, wait, trait))
          expect_equal(got$to_dead, t0 + 1)
          plain <- react(m, paste0("gain_", trait), "No statin", c(start, time = t0), due)
          expect_equal(plain$to_sick, t0 + wait / th)
        }
      }
    }
    still <- react(m, "gain_smoker", "Statin", c(start, time = 1), list(to_sick = Inf))
    expect_identical(still$to_sick, Inf)
  }
  # Death from other causes by Gompertz's law and by the life table.
  m <- .pex_wizard_model(with_traits(age = 60, other_death = 1, trait_other = c(Smoker = 2),
                                     trait_gains = c(Smoker = 5)))
  k <- log(2) / m$parameters$value[m$parameters$name == "other_death_doubling"]
  got <- react(m, "gain_smoker", "No statin", c(start, time = 2), list(other_death = 9))
  expect_equal(got$other_death, 2 + log1p(expm1(k * 7) / 2) / k)
  lt <- list(country = "GBR", sex = "both", share = 0.5)
  m <- .pex_wizard_model(with_traits(age = 60, other_death = 1, life_table = lt,
                                     trait_other = c(Smoker = 2), trait_gains = c(Smoker = 5)))
  tb <- .pex_wizard_life_table(lt, 60)
  rates <- as.numeric(sprintf("%.6g", -log1p(-pmin(tb$q, 1 - 1e-12))))
  H <- \(x) sum(rates * pmax(0, pmin(x, c(tb$age[-1L], Inf)) - tb$age))
  got <- react(m, "gain_smoker", "No statin", c(start, time = 2), list(other_death = 9))
  left <- (H(69) - H(62)) / 2
  expect_equal(got$other_death,
               stats::uniroot(\(x) H(62 + x) - H(62) - left, c(0, 50), tol = 1e-13)$root + 2,
               tolerance = 1e-9)
})

test_that("a characteristic gained at a yearly rate changes the risk from then on (L47)", {
  m <- .pex_wizard_model(wizard_alive_dead(
    type = "des", age_sd = NA, patients = 4000, horizon = 5, discount = 0, traits = "Frail",
    trait_shares = c(Frail = 0), trait_gains = c(Frail = 20),
    trait_effects = data.frame(trait = "Frail", from = "Alive", to = "Dead", hr = 3)))
  alive <- mean(pex_run(m)$patients$ly_undisc > 5 - 1e-9)
  r <- -log(0.9)
  g <- -log(0.8)
  h <- 3 * r
  expected <- exp(-(r + g) * 5) + g * exp(-h * 5) * -expm1(-(r + g - h) * 5) / (r + g - h)
  expect_lt(abs(alive - expected) / sqrt(expected * (1 - expected) / 4000), 4)
  never <- exp(-r * 5)
  expect_gt(abs(alive - never) / sqrt(never * (1 - never) / 4000), 10)
})

test_that(".pex_wizard_model adds how long effects and yearly costs last to a simulation", {
  m <- .pex_wizard_model(do.call(wizard_sim, with_events(
    effect_years = c(Statin = 2), cost_years = c(Statin = 3),
    first_year = data.frame(from = "Healthy", to = "Sick", number = 20))))
  p <- m$parameters
  expect_equal(match(c("years_effect_statin", "years_cost_statin"), p$name),
               match(c("rr_statin_fall", "c_statin_sick"), p$name) + 1L)
  it <- m$items
  last <- it[nrow(it), ]
  expect_equal(c(last$name, last$level, last$expression), c("hazard_draw", "patient_strategy", "0"))
  expect_false(last$output)
  expect_equal(utils::tail(m$events$name, 1L), "treatment_end")
  rx <- m$reactions
  got <- paste(rx$event, rx$strategy, rx$action, rx$target, rx$expression, sep = " | ")
  hs <- "r_first_healthy_sick * hr_statin_healthy_sick"
  expect_equal(got[rx$event == "" & rx$target %in% c("hazard_draw", "to_sick", "treatment_end")], c(
    " | No statin | schedule | to_sick | qexp(runif(1), r_first_healthy_sick)",
    " | Statin | set | hazard_draw | qexp(runif(1))",
    paste0(" | Statin | schedule | to_sick | min(hazard_draw / (", hs, "), ",
           "max(0, years_effect_statin)) + max(0, hazard_draw - ", hs,
           " * max(0, years_effect_statin)) / r_first_healthy_sick"),
    " | Statin | schedule | treatment_end | max(0, years_cost_statin)"))
  hs <- "r_healthy_sick * hr_statin_healthy_sick"
  left <- "max(0, years_effect_statin - time)"
  expect_equal(got[rx$event == "year_in_healthy" & rx$target %in% c("hazard_draw", "to_sick")], c(
    "year_in_healthy | No statin | schedule | to_sick | time + qexp(runif(1), r_healthy_sick)",
    "year_in_healthy | Statin | set | hazard_draw | qexp(runif(1))",
    paste0("year_in_healthy | Statin | schedule | to_sick | time + min(hazard_draw / (", hs, "), ",
           left, ") + max(0, hazard_draw - ", hs, " * ", left, ") / r_healthy_sick")))
  expect_true(all(c(
    paste("fall | Statin | set | n_fall | as.numeric(runif(1) < ifelse(time < years_effect_statin,",
          "rr_statin_fall, 1) / rr_max_fall)"),
    "to_sick | No statin | set | treatment | 0",
    "to_sick | Statin | set | treatment | ifelse(time < years_cost_statin, c_statin_sick, 0)",
    "treatment_end |  | set | treatment | 0") %in% got))
  expect_match(m$description, paste(". Some strategies' effects (their hazard ratios and rate",
                                    "ratios) and yearly costs last only some years from the",
                                    "start (steps 5 and 6)"), fixed = TRUE)
  expect_false(any(pex_validate(m)$severity %in% c("error", "warning")))
  m$settings$patients <- 50
  expect_equal(nrow(pex_run(m)$summary), 2L)
  nothing <- .pex_wizard_model(wizard_sim(effects = NULL, effect_years = c(Statin = 2),
                                          cost_years = c("No statin" = 3)))
  expect_equal(nothing, .pex_wizard_model(wizard_sim(effects = NULL)))
  far <- .pex_wizard_model(wizard_sim(effect_years = c(Statin = 50), cost_years = c(Statin = 50),
                                      patients = 200))
  expect_equal(pex_run(far)$summary, pex_run(.pex_wizard_model(wizard_sim(patients = 200)))$summary)
})

test_that("a simulation's effects stop after their years, in common random numbers", {
  a <- wizard_sim(strategies = c("A", "B", "C"), states = c("Alive", "Dead"), start = "Alive",
                  moves = data.frame(from = "Alive", to = "Dead", number = 10),
                  effects = data.frame(strategy = c("B", "C"), from = "Alive", to = "Dead",
                                       hr = c(2, 0)),
                  effect_years = c(B = 2, C = 2), state_costs = c(Alive = 0),
                  strategy_costs = NULL, utilities = c(Alive = 1), horizon = 10, discount = 0,
                  patients = 500)
  pt <- pex_run(.pex_wizard_model(a))$patients
  ly <- \(s) pt$ly_undisc[pt$strategy == s]
  early <- ly("A") < 10
  expect_gt(sum(early & ly("A") < 4), 50L)
  expect_gt(sum(early & ly("A") > 4), 50L)
  expect_equal(ly("B")[early], ifelse(ly("A") < 4, ly("A") / 2, ly("A") - 2)[early])
  expect_equal(ly("C"), pmin(ly("A") + 2, 10))
})

test_that("a simulation's rate ratios stop after their years", {
  a <- wizard_sim(strategies = c("A", "B"), states = c("Alive", "Dead"), start = "Alive",
                  moves = data.frame(from = "Alive", to = "Dead", number = 10), effects = NULL,
                  state_costs = c(Alive = 0), strategy_costs = NULL, utilities = c(Alive = 1),
                  horizon = 10, discount = 0, events = "Fall",
                  event_rates = data.frame(event = "Fall", state = "Alive", rate = 2),
                  event_effects = data.frame(strategy = "B", event = "Fall", rr = 0.5),
                  event_costs = c(Fall = 100), effect_years = c(B = 3))
  r <- pex_run(.pex_wizard_model(a))
  rate <- -log(0.9)
  expected <- 2 * (0.5 * -expm1(-3 * rate) + exp(-3 * rate) - exp(-10 * rate)) / rate
  n <- r$outcomes$value_undisc[r$outcomes$strategy == "B" & r$outcomes$variable == "n_fall"]
  mc <- r$mc_se[r$mc_se$measure == "cost", ]
  expect_lt(abs(n - expected), 4 * mc$se[mc$strategy == "B"] / 100)
  expect_equal(r$summary$ly_undisc[1], r$summary$ly_undisc[2])
  ev <- r$events[r$events$event == "fall", ]
  expect_equal(ev$count[1], ev$count[2])
})

test_that("a simulation's place people wait for takes one on arriving, in turn (L47, D398)", {
  q <- function(units, ...) {
    wizard_sim(patients = 200, queue = list(state = "Sick", name = "Beds", units = units), ...)
  }
  m <- .pex_wizard_model(q(5))
  expect_true(m$settings$constrained && m$settings$event_streams)
  expect_equal(m$resources$name, "beds")
  expect_equal(m$resources$expression, "places_beds")
  rx <- m$reactions
  sick <- rx[rx$event == "to_sick", ]
  expect_equal(sick$expression[1:2], c("as.numeric(seize(beds))", "1 - got_beds"))
  expect_true(all(startsWith(sick$condition[-(1:2)], "got_beds == 1")))
  dead <- rx[rx$event == "to_dead", ]
  expect_equal(dead$action[1:3], c("set", "set", "release"))
  expect_equal(dead$expression[1:3], c("queue_time(beds)",
                                       "ifelse(leave_queue(beds), 0, queued_beds)", "to_sick"))
  expect_equal(dead$condition[1:3], c("queued_beds == 1", "queued_beds == 1",
                                      "state == \"Sick\""))
  expect_equal(rx$condition[rx$event == "horizon_end" & rx$target == "waited_beds"],
               "queued_beds == 1")
  v <- pex_validate(m)
  expect_false(any(v$status %in% c("warning", "error")))
  expect_match(m$description, "People moving to Sick each need one of 5 Beds", fixed = TRUE)
  # A move to the state drawn again while a person waits is not drawn: the
  # queue holds each person once.
  fy <- data.frame(from = "Healthy", to = "Sick", number = 30)
  again <- .pex_wizard_model(q(3, first_year = fy))
  rx2 <- again$reactions
  expect_true(all(startsWith(rx2$condition[rx2$event == "year_in_healthy" &
                                             rx2$target == "to_sick"], "queued_beds == 0")))
  res <- pex_run(again)$resources
  expect_true(all(res$queued > 0 & res$left_queue > 0 & res$max_queue <= res$queued))
  # The number of places stays as given, also with ranges.
  pr <- .pex_wizard_model(q(5, ranges = 0.2))$parameters
  expect_true(is.na(pr$dsa_low[pr$name == "places_beds"]))
  # With few places people wait; with more places than people, the results are
  # the model's without them, on one clock with each event's own numbers.
  r <- pex_run(m)
  w <- r$outcomes[r$outcomes$variable == "waited_beds", ]
  expect_true(all(w$value > 0))
  weeks <- formatC(365.25 / 7 * w$value_undisc[1L], format = "f", digits = 1, big.mark = ",")
  expect_match(.pex_wizard_review_sim(q(5), r)$facts[1L],
               paste0("; ", weeks, " weeks waiting for Beds per person; average cost"),
               fixed = TRUE)
  open <- .pex_wizard_model(wizard_sim(patients = 200))
  open$settings$constrained <- TRUE
  open$settings$event_streams <- TRUE
  expect_identical(pex_run(.pex_wizard_model(q(1000)))$summary[c("cost", "qaly")],
                   pex_run(open)$summary[c("cost", "qaly")])
})

test_that("a simulation's move can follow a fitted curve, each person's own (L42)", {
  # An exponential curve with a coefficient on a characteristic is the yearly
  # number with that hazard ratio: the curves' draws, the strategy's effect
  # that lasts and fades, and the draws again at a gain agree with the
  # builder's own.
  base <- function(...) {
    wizard_sim(patients = 200, age = 60, age_sd = 8, traits = "Smoker",
               trait_shares = c(Smoker = 30), trait_gains = c(Smoker = 8),
               effect_years = c(Statin = 3), effect_fade = c(Statin = 2), ...)
  }
  by_number <- base(moves = data.frame(from = c("Healthy", "Sick"), to = c("Sick", "Dead"),
                                       number = c(15, 20)),
                    trait_effects = data.frame(trait = "Smoker", from = "Healthy", to = "Sick",
                                               hr = exp(0.4)))
  by_curve <- base(moves = data.frame(from = "Sick", to = "Dead", number = 20),
                   move_curves = data.frame(from = "Healthy", to = "Sick", dist = "exponential",
                                            a = -log(1 - 0.15), b = NA),
                   curve_coefs = data.frame(from = "Healthy", to = "Sick", covariate = "Smoker",
                                            coefficient = 0.4))
  m <- .pex_wizard_model(by_curve)
  r1 <- pex_run(.pex_wizard_model(by_number))
  r2 <- pex_run(m)
  expect_equal(r2$summary[c("cost", "qaly", "ly")], r1$summary[c("cost", "qaly", "ly")],
               tolerance = 1e-12)
  expect_equal(r2$patients$ly, r1$patients$ly, tolerance = 1e-12)
  pr <- m$parameters
  expect_identical(pr$name[pr$name %in% c("healthy_sick_rate", "healthy_sick_smoker")],
                   c("healthy_sick_rate", "healthy_sick_smoker"))
  expect_true(all(pr$dist[startsWith(pr$name, "healthy_sick")] == "fixed"))
  rx <- m$reactions
  expect_match(rx$expression[rx$target == "to_sick" & rx$event == ""][1L],
               paste("qcurve(runif(1), dist = \"exponential\", a = healthy_sick_rate *",
                     "exp(healthy_sick_smoker * with_smoker), b = 1"), fixed = TRUE)
  expect_match(m$description, "follows fitted curves (step 4), each person's own", fixed = TRUE)
  # With everyone of one age, the coefficient of age is the curve's scale at
  # that age; with ages that differ, each person's curve is their own, not
  # the curve at the average age (L42).
  weibull <- function(age_sd, scale, age_coef) {
    wizard_sim(patients = 200, age = 60, age_sd = age_sd,
               moves = data.frame(from = "Sick", to = "Dead", number = 20),
               move_curves = data.frame(from = "Healthy", to = "Sick", dist = "weibull", a = 1.3,
                                        b = scale),
               curve_coefs = if (age_coef != 0) {
                 data.frame(from = "Healthy", to = "Sick", covariate = "age",
                            coefficient = age_coef)
               })
  }
  at_age <- \(age_sd) pex_run(.pex_wizard_model(weibull(age_sd, 12 * exp(-0.03 * (60 + 0)), 0)))
  own <- \(age_sd) pex_run(.pex_wizard_model(weibull(age_sd, 12, -0.03)))
  expect_equal(own(NA)$summary$qaly, at_age(NA)$summary$qaly, tolerance = 1e-14)
  expect_false(isTRUE(all.equal(own(8)$summary$qaly, at_age(8)$summary$qaly)))
  # A move that follows a curve is not drawn again a year after arriving.
  a2 <- weibull(NA, 12, -0.03)
  a2$moves <- data.frame(from = c("Healthy", "Sick"), to = c("Dead", "Dead"), number = c(2, 20))
  a2$first_year <- data.frame(from = "Healthy", to = "Dead", number = 10)
  rx2 <- .pex_wizard_model(a2)$reactions
  expect_false(any(rx2$event == "year_in_healthy" & rx2$target == "to_sick"))
  expect_true(any(rx2$event == "year_in_healthy" & rx2$target == "to_dead"))
})

test_that("a simulation's move can follow every other fitted curve, with a cure fraction (L48)", {
  sim <- function(cv, coefs = NULL, age_sd = NA) {
    cv <- modifyList(list(from = "Healthy", to = "Sick", a = NA, b = NA, c = NA, d = NA, cure = 0,
                          mixture = TRUE, gamma = "", knots = ""), cv)
    .pex_wizard_model(wizard_sim(patients = 150, age = 60, age_sd = age_sd,
                                 moves = data.frame(from = "Sick", to = "Dead", number = 20),
                                 move_curves = as.data.frame(cv), curve_coefs = coefs,
                                 effect_years = c(Statin = 3), effect_fade = c(Statin = 2)))
  }
  same <- function(m1, m2) {
    expect_equal(pex_run(m1)$summary[c("cost", "qaly", "ly")],
                 pex_run(m2)$summary[c("cost", "qaly", "ly")], tolerance = 1e-10)
  }
  # A spline on the hazard scale with no inner knots is a Weibull PH curve,
  # and a generalised gamma with Q = 1 a Weibull curve: the times searched for
  # are the closed forms', through a strategy's effect that lasts and fades.
  same(sim(list(dist = "spline", gamma = "-2.5, 1.3", knots = "-2, 2.5")),
       sim(list(dist = "weibull_ph", a = 1.3, b = exp(-2.5))))
  same(sim(list(dist = "gengamma", a = 2.2, b = 0.8, c = 1)),
       sim(list(dist = "weibull", a = 1 / 0.8, b = exp(2.2))))
  # A coefficient of age on mu, with everyone of one age, is mu at that age.
  same(sim(list(dist = "gengamma", a = 2.2, b = 0.8, c = 0.5),
           data.frame(from = "Healthy", to = "Sick", covariate = "age", coefficient = -0.01)),
       sim(list(dist = "gengamma", a = 2.2 - 0.01 * (60 + 0), b = 0.8, c = 0.5)))
  # The formulas: a spline's gammas as parameters, its knots as numbers, and
  # a cure fraction and its kind.
  m <- sim(list(dist = "spline_odds", gamma = "-1.8, 1.3, 0.05", knots = "-2.4, 0.8, 2.1",
                cure = 0.2, mixture = FALSE))
  expect_true(all(c("healthy_sick_gamma0", "healthy_sick_gamma2", "healthy_sick_cure") %in%
                    m$parameters$name))
  expect_match(m$reactions$expression[m$reactions$target == "to_sick"][1L],
               paste("a = c(healthy_sick_gamma0, healthy_sick_gamma1, healthy_sick_gamma2),",
                     "b = c(-2.4, 0.8, 2.1), cure = healthy_sick_cure, mixture = FALSE"),
               fixed = TRUE)
  expect_false(any(pex_validate(m)$severity == "error"))
  expect_match(.pex_wizard_model(wizard_sim(
    moves = data.frame(from = "Sick", to = "Dead", number = 20),
    move_curves = data.frame(from = "Healthy", to = "Sick", dist = "genf", a = 2, b = 0.8, c = 0.4,
                             d = 1.2)))$reactions$expression[3L],
    "c = healthy_sick_Q, d = healthy_sick_P", fixed = TRUE)
})

test_that("the checks of a simulation's answers say what to change", {
  check <- function(step, ...) .pex_wizard_check(wizard_sim(...), step)
  expect_match(check(3, age_sd = 10), "^Step 3\\..*needs the age")
  expect_match(check(3, age = 60, age_sd = -1), "^Step 3\\..*standard deviation")
  expect_null(check(3, age = 60, age_sd = 0))
  expect_match(check(3, age = 60, other_death = 100), "^Step 3\\..*below 100")
  expect_null(check(3, age = 60, other_death = 99.9))
  expect_null(.pex_wizard_check(wizard_answers(age = 60, other_death = 100), 3))
  for (n in list(0, 1.5, 2e6, NaN, NA)) {
    expect_match(check(3, patients = n), "^Step 3\\..*whole number", label = format(n))
  }
  expect_match(check(3, horizon = 101), "^Step 3\\..*100 years")
  expect_null(check(3, horizon = 100, cycle = NA))
  expect_match(check(3, type = "other"), "^Step 3\\..*follow")
  moves <- data.frame(from = "Healthy", to = c("Sick", "Dead"), number = c(60, 40))
  expect_match(check(4, moves = moves), "^Step 4\\..*add up to 100")
  expect_null(.pex_wizard_check(wizard_answers(moves = moves), 4))
  moves <- data.frame(from = c("Healthy", "Healthy", "Sick"), to = c("Sick", "Dead", "Dead"),
                      number = c(60, 30, 20))
  strong <- data.frame(strategy = "Statin", from = "Healthy", to = "Sick", hr = 3)
  expect_match(.pex_wizard_check(wizard_answers(moves = moves, effects = strong), 5), "^Step 5")
  expect_null(check(5, moves = moves, effects = strong))
})

test_that("the checks of one-off costs and drops say what to change", {
  check <- function(step, ...) .pex_wizard_check(wizard_answers(...), step)
  back <- data.frame(from = c("Healthy", "Sick", "Sick"), to = c("Sick", "Healthy", "Dead"),
                     number = c(10, 10, 20))
  only_sick <- data.frame(from = "Healthy", to = "Sick", number = 10)
  expect_null(check(6, start_costs = c("No statin" = 0, Statin = 500),
                    arrival_costs = c(Sick = 3000, Dead = 1000)))
  expect_match(check(6, start_costs = c(Statin = -1)),
               "^Step 6\\. The one-off cost of Statin at the start must be")
  expect_match(check(6, start_costs = c(Other = 1)), "^Step 6\\. There is no strategy 'Other'")
  expect_match(check(6, start_costs = c(Statin = 1, Statin = 2)), "more than once")
  expect_match(check(6, arrival_costs = c(Sick = NaN)),
               "^Step 6\\. The one-off cost of arriving in Sick must be")
  expect_match(check(6, arrival_costs = c(Dead = -5)), "of dying (Dead) must be", fixed = TRUE)
  expect_match(check(6, arrival_costs = c(Healthy = 5)), "^Step 6\\. Nobody arrives in Healthy")
  expect_null(check(6, moves = back, arrival_costs = c(Healthy = 5)))
  expect_match(check(6, moves = only_sick, arrival_costs = c(Dead = 5)), "Nobody arrives in Dead")
  expect_null(check(6, moves = only_sick, arrival_costs = c(Dead = 5), age = 60, other_death = 1))
  expect_match(check(6, arrival_costs = c(Sick = 1, Sick = 2)), "more than once")
  sick <- \(drop, weeks) data.frame(state = "Sick", drop = drop, weeks = weeks)
  expect_null(check(7, arrival_drops = sick(0.2, 13),
                    start_drops = data.frame(strategy = "Statin", drop = 1, weeks = 52)))
  expect_null(check(7, arrival_drops = sick(0, 0)))
  expect_match(check(7, arrival_drops = sick(20, 2)),
               paste("^Step 7\\. The drop in quality of life on arriving in Sick must be a number",
                     "from 0 to 1"))
  expect_match(check(7, arrival_drops = sick(-0.1, 2)), "from 0 to 1")
  expect_match(check(7, arrival_drops = sick(0.2, 53)), "52 weeks")
  expect_match(check(7, arrival_drops = sick(0.2, NaN)), "52 weeks")
  expect_match(check(7, arrival_drops = sick(0.2, 0)), "^Step 7\\. Enter for how many weeks")
  expect_match(check(7, arrival_drops = sick(0, 4)), "^Step 7\\. Enter the drop")
  expect_match(check(7, arrival_drops = data.frame(state = "Dead", drop = 0.1, weeks = 1)),
               "no living state 'Dead'")
  expect_match(check(7, arrival_drops = data.frame(state = "Healthy", drop = 0.1, weeks = 1)),
               "Nobody arrives in Healthy")
  expect_match(check(7, start_drops = data.frame(strategy = "Other", drop = 0.1, weeks = 1)),
               "no strategy 'Other'")
  expect_match(check(7, start_drops = data.frame(strategy = c("Statin", "Statin"), drop = 0.1,
                                                 weeks = 1)),
               "with Statin at the start is given more than once")
  expect_match(check(7, start_drops = data.frame(strategy = "Statin", drop = 0.1, weeks = 0)),
               "with Statin at the start lasts")
})

test_that("the checks of events say what to change", {
  check <- function(step, ..., sim = FALSE) {
    .pex_wizard_check(do.call(if (sim) wizard_sim else wizard_answers, with_events(...)), step)
  }
  df <- data.frame
  for (step in c(2, 4:7)) expect_null(check(step), label = step)
  expect_match(check(2, events = c("Fall", "Fall")),
               "^Step 2\\. Each event needs its own name: 'Fall'")
  expect_match(check(4, event_rates = df(event = "Trip", state = "Healthy", rate = 1)),
               "^Step 4\\. There is no event 'Trip'")
  expect_match(check(4, event_rates = df(event = "Fall", state = "Dead", rate = 1)),
               "no living state 'Dead'")
  expect_match(check(4, event_rates = df(event = "Fall", state = "Sick", rate = -1)),
               "^Step 4\\. The number of times a year that Fall happens to a person in Sick must")
  expect_match(check(4, event_rates = df(event = "Fall", state = "Sick", rate = NaN)), "0 or more")
  expect_match(check(4, event_rates = df(event = "Fall", state = c("Sick", "Sick"), rate = 1)),
               "more than once")
  expect_null(check(4, event_rates = df(event = "Fall", state = "Sick", rate = 60)))
  expect_match(check(4, event_rates = df(event = "Fall", state = "Sick", rate = 60), sim = TRUE),
               "at most 52 times a year")
  expect_match(check(5, event_effects = df(strategy = "No statin", event = "Fall", rr = 0.5)),
               "^Step 5\\. Rate ratios compare a strategy with No statin")
  expect_match(check(5, event_effects = df(strategy = "Other", event = "Fall", rr = 0.5)),
               "no strategy 'Other'")
  expect_match(check(5, event_effects = df(strategy = "Statin", event = "Trip", rr = 0.5)),
               "^Step 5\\. Trip happens in no state")
  expect_match(check(5, event_effects = df(strategy = "Statin", event = "Fall", rr = -1)),
               "The rate ratio of Statin for Fall must be a number of 0 or more")
  expect_match(check(5, event_effects = df(strategy = "Statin", event = c("Fall", "Fall"), rr = 1)),
               "more than once")
  fast <- df(event = "Fall", state = "Sick", rate = 30)
  twice <- df(strategy = "Statin", event = "Fall", rr = 2)
  expect_null(check(5, event_rates = fast, event_effects = twice))
  expect_match(check(5, event_rates = fast, event_effects = twice, sim = TRUE),
               "With Statin, Fall would happen 60 times a year in Sick")
  expect_match(check(6, event_costs = c(Fall = -1)),
               "^Step 6\\. The cost of each Fall must be a number of 0 or more")
  expect_match(check(6, event_costs = c(Trip = 1)), "^Step 6\\. Trip happens in no state")
  expect_match(check(6, event_costs = c(Fall = 1, Fall = 2)), "more than once")
  drops <- \(drop, weeks) df(event = "Fall", drop = drop, weeks = weeks)
  expect_match(check(7, event_drops = drops(2, 4)),
               "^Step 7\\. The drop in quality of life at each Fall must be a number from 0 to 1")
  expect_match(check(7, event_drops = drops(0.1, 0)), "at each Fall lasts")
  expect_match(check(7, event_drops = df(event = "Trip", drop = 0.1, weeks = 1)),
               "^Step 7\\. Trip happens in no state")
  expect_match(check(7, event_drops = rbind(drops(0.1, 1), drops(0.1, 1))), "more than once")
  expect_null(check(7, event_drops = drops(0.1, 52)))
  expect_match(check(7, event_rates = df(event = "Fall", state = "Sick", rate = 2),
                     event_drops = drops(0.1, 30)),
               "drops of 30 weeks would overlap")
  expect_match(check(7, event_effects = df(strategy = "Statin", event = "Fall", rr = 1.5),
                     event_drops = drops(0.1, 40)),
               "up to 1.5 times a year")
})

test_that("an event's name has at most 60 characters", {
  long <- strrep("a", 61L)
  expect_match(.pex_wizard_check(wizard_answers(events = long), 2L),
               paste0("^Step 2\\. An event name can have up to 60 characters: '", long,
                      "' has 61\\.$"))
})

test_that("the checks of moves that differ in the first year say what to change", {
  fy <- function(from, to, number) data.frame(from = from, to = to, number = number)
  check <- function(first_year, sim = FALSE) {
    .pex_wizard_check((if (sim) wizard_sim else wizard_answers)(first_year = first_year), 4L)
  }
  expect_null(check(fy("Sick", "Dead", 50)))
  expect_null(check(fy("Sick", "Healthy", 0)))
  expect_match(check(fy("Dead", "Sick", 50)), "^Step 4\\. There is no move from Dead to Sick")
  expect_match(check(fy("Sick", "Sick", 50)), "There is no move from Sick to Sick")
  for (n in list(-1, 101, NaN)) {
    expect_match(check(fy("Sick", "Dead", n)),
                 paste("^Step 4\\. The number of 100 people who have just arrived in Sick who",
                       "are in Dead a year later must be a number from 0 to 100\\.$"),
                 label = format(n))
  }
  expect_match(check(fy(c("Sick", "Sick"), "Dead", c(50, 40))),
               "^Step 4\\. The first-year move from Sick to Dead is given more than once\\.$")
  expect_match(check(fy("Healthy", "Sick", 99)),
               paste("^Step 4\\. Of 100 people who have just arrived in Healthy, the moves of",
                     "their first year add up to 101, more than 100\\.$"))
  expect_null(check(fy("Healthy", "Sick", 98)))
  expect_null(check(fy(c("Healthy", "Healthy"), c("Sick", "Dead"), c(60, 40))))
  expect_match(check(fy(c("Healthy", "Healthy"), c("Sick", "Dead"), c(60, 40)), sim = TRUE),
               paste("^Step 4\\. Of 100 people who have just arrived in Healthy, the moves of",
                     "their first year add up to 100: a simulation needs fewer than 100"))
  strong <- data.frame(strategy = "Statin", from = "Healthy", to = "Sick", hr = 3)
  hr_check <- \(n) {
    .pex_wizard_check(wizard_answers(first_year = fy("Healthy", "Sick", n), effects = strong), 5L)
  }
  expect_match(hr_check(80), paste("^Step 5\\. With Statin, the moves out of Healthy in the",
                                   "first year there add up to 101\\.2 of 100, more than 100"))
  expect_null(hr_check(70))
})

test_that("the checks of characteristics say what to change", {
  check <- function(step, ...) .pex_wizard_check(with_traits(...), step)
  df <- data.frame
  for (step in 3:7) expect_null(check(step), label = step)
  expect_match(check(3, traits = c("Woman", "Woman")),
               "^Step 3\\. Each characteristic needs its own name: 'Woman' is used more than once")
  expect_match(check(3, traits = strrep("a", 61L)),
               "^Step 3\\. A characteristic name can have up to 60 characters: ")
  expect_match(.pex_wizard_check(wizard_answers(traits = "Woman"), 3L),
               paste("^Step 3\\. Characteristics other than age need a simulation, which follows",
                     "one person at a time: a Markov model follows one group\\.$"))
  expect_match(check(5, trait_shares = c(Woman = 50)),
               paste("^Step 5\\. Enter how many of 100 people have the characteristic Smoker at",
                     "the start\\.$"))
  expect_match(check(5, trait_shares = c(Woman = 50, Smoker = 20, Old = 10)),
               "^Step 5\\. There is no characteristic 'Old'\\.$")
  for (n in list(-1, 101, NaN)) {
    expect_match(check(5, trait_shares = c(Woman = n, Smoker = 20)),
                 paste("^Step 5\\. The number of 100 people who have the characteristic Woman at",
                       "the start must be a number from 0 to 100\\.$"), label = format(n))
  }
  expect_match(check(5, trait_shares = c(Woman = 50, Smoker = 20, Woman = 40)),
               paste("^Step 5\\. The number of 100 people who have the characteristic Woman is",
                     "given more than once\\.$"))
  expect_null(check(5, trait_shares = c(Woman = 0, Smoker = 100)))
  hr <- \(trait, from, to, hr) df(trait = trait, from = from, to = to, hr = hr)
  expect_match(check(5, trait_effects = hr("Old", "Healthy", "Sick", 2)),
               "^Step 5\\. There is no characteristic 'Old'\\.$")
  expect_match(check(5, trait_effects = hr("Woman", "Sick", "Healthy", 2)),
               paste("^Step 5\\. There is no move from Sick to Healthy in step 4, so the",
                     "characteristic Woman cannot change it\\.$"))
  for (n in list(-1, NaN)) {
    expect_match(check(5, trait_effects = hr("Woman", "Healthy", "Sick", n)),
                 paste("^Step 5\\. The hazard ratio of the characteristic Woman for moving from",
                       "Healthy to Sick must be a number of 0 or more\\.$"), label = format(n))
  }
  expect_match(check(5, trait_effects = hr("Woman", c("Healthy", "Healthy"), "Sick", c(2, 3))),
               paste("^Step 5\\. The hazard ratio of the characteristic Woman for moving from",
                     "Healthy to Sick is given more than once\\.$"))
  expect_match(check(5, trait_other = c(Smoker = 2)),
               paste("^Step 5\\. There is no death from other causes \\(step 3\\), so the",
                     "characteristic Smoker cannot change it\\.$"))
  other <- \(x) check(5, age = 60, other_death = 1, trait_other = x)
  expect_null(other(c(Smoker = 2)))
  expect_match(other(c(Old = 2)), "^Step 5\\. There is no characteristic 'Old'\\.$")
  expect_match(other(c(Smoker = -1)),
               paste("^Step 5\\. The hazard ratio of the characteristic Smoker for death from",
                     "other causes must be a number of 0 or more\\.$"))
  expect_match(other(c(Smoker = 2, Smoker = 3)), "is given more than once\\.$")
  events <- function(rate = 1, ...) {
    check(5, events = "Fall", event_rates = df(event = "Fall", state = "Sick", rate = rate), ...)
  }
  rr <- \(trait, rr, event = "Fall") df(trait = trait, event = event, rr = rr)
  expect_null(events(trait_event_effects = rr("Smoker", 2)))
  expect_match(events(trait_event_effects = rr("Smoker", 2, "Trip")),
               paste("^Step 5\\. Trip happens in no state in step 4, so the characteristic",
                     "Smoker cannot change it\\.$"))
  expect_match(events(trait_event_effects = rr("Old", 2)), "no characteristic 'Old'")
  expect_match(events(trait_event_effects = rr("Smoker", -1)),
               paste("^Step 5\\. The rate ratio of the characteristic Smoker for Fall must be a",
                     "number of 0 or more\\.$"))
  expect_match(events(trait_event_effects = rr(c("Smoker", "Smoker"), c(2, 3))),
               paste("^Step 5\\. The rate ratio of the characteristic Smoker for Fall is given",
                     "more than once\\.$"))
  expect_null(events(20, trait_event_effects = rr("Smoker", 2)))
  expect_match(events(30, trait_event_effects = rr("Smoker", 2)),
               paste("^Step 5\\. With No statin, Fall would happen 60 times a year in Sick for",
                     "people with the characteristic Smoker: a simulation takes at most 52"))
  expect_match(events(20, trait_event_effects = rr(c("Woman", "Smoker"), c(1.5, 2))),
               "in Sick for people with the characteristics Woman and Smoker: ")
  expect_match(events(30, trait_event_effects = rr(c("Woman", "Smoker"), c(0.5, 2))),
               "in Sick for people with the characteristic Smoker: ")
  falls <- df(event = "Fall", state = "Sick", rate = 1)
  drops <- df(event = "Fall", drop = 0.1, weeks = 30)
  expect_null(check(7, events = "Fall", event_rates = falls, event_drops = drops))
  expect_match(check(7, events = "Fall", event_rates = falls, event_drops = drops,
                     trait_event_effects = rr("Smoker", 2)),
               paste("^Step 7\\. With Fall up to 2 times a year \\(in Sick, for people with the",
                     "characteristic Smoker\\), drops of 30 weeks would overlap"))
})

test_that("the checks of characteristics that people gain say what to change (L47)", {
  check <- function(...) .pex_wizard_check(do.call(with_traits, c(wizard_events, list(...))), 5)
  expect_null(check(trait_gains = c(Smoker = 5), trait_gain_events = c(Woman = "Fall")))
  expect_match(check(trait_gains = c(Smoker = 100)),
               paste("^Step 5\\. The number of 100 people without the characteristic Smoker who",
                     "gain it in a year must be a number from 0 to below 100"))
  expect_match(check(trait_gains = c(Smoker = -1)), "from 0 to below 100")
  expect_match(check(trait_gains = c(Tall = 5)), "There is no characteristic 'Tall'")
  expect_match(check(trait_gains = c(Smoker = 5, Smoker = 6)), "more than once")
  expect_match(check(trait_gain_events = c(Woman = "Sneeze")),
               "^Step 5\\. Sneeze happens in no state in step 4, so people cannot gain")
})

test_that("the checks of a place people wait for say what to change (L47, D398)", {
  check <- function(...) .pex_wizard_check(wizard_sim(queue = list(...)), 4)
  expect_null(check(state = "Sick", name = "Beds", units = 3))
  expect_null(check(state = "", name = "", units = NA))
  expect_match(check(state = "Healthy", name = "Beds", units = 3),
               paste("^Step 4\\. People wait for a place in Healthy: it must be a living state",
                     "that a move of the table reaches, not where everyone starts"))
  expect_match(check(state = "Sick", name = "", units = 3), "Name the places people wait for")
  expect_match(check(state = "Sick", name = "Beds", units = 2.5), "whole number of 1 or more")
  expect_match(check(state = "Sick", name = "Beds", units = 0), "whole number of 1 or more")
})

test_that("the checks of a move's fitted curve say what to change (L42)", {
  curve <- function(dist = "weibull", a = 1.3, b = 12, coefs = NULL, ...) {
    wizard_sim(age = 60, traits = "Smoker", trait_shares = c(Smoker = 30),
               moves = data.frame(from = "Sick", to = "Dead", number = 20),
               move_curves = data.frame(from = "Healthy", to = "Sick", dist = dist, a = a, b = b),
               curve_coefs = coefs, ...)
  }
  check <- \(..., step = 4) .pex_wizard_check(curve(...), step)
  expect_null(check())
  expect_null(check(dist = "lognormal", a = -0.5, b = 0.8))
  expect_null(check(coefs = data.frame(from = "Healthy", to = "Sick",
                                       covariate = c("age", "Smoker"), coefficient = c(-0.03, 1))))
  expect_match(check(dist = "beta"), "^Step 4\\. Choose the fitted curve of the move from")
  expect_match(check(a = 0), "The shape of the Weibull curve of the move from Healthy to Sick")
  expect_match(check(dist = "exponential", a = -1, b = NA), "rate of the exponential curve")
  expect_match(check(b = NA), "The scale of the Weibull curve of the move from Healthy to Sick")
  both <- curve()
  both$moves <- data.frame(from = c("Healthy", "Sick"), to = c("Sick", "Dead"), number = c(10, 20))
  expect_match(.pex_wizard_check(both, 4), "has a yearly number and a fitted curve")
  expect_match(check(first_year = data.frame(from = "Healthy", to = "Sick", number = 5)),
               "give it no first-year number")
  expect_match(check(coefs = data.frame(from = "Healthy", to = "Sick", covariate = "Tall",
                                        coefficient = 1)), "There is no characteristic 'Tall'")
  expect_match(check(coefs = data.frame(from = "Sick", to = "Dead", covariate = "age",
                                        coefficient = 1)), "has no fitted curve")
  expect_match(check(age = NA, coefs = data.frame(from = "Healthy", to = "Sick",
                                                  covariate = "age", coefficient = 1)),
               "needs the age at the start")
  expect_match(check(trait_effects = data.frame(trait = "Smoker", from = "Healthy", to = "Sick",
                                                hr = 2), step = 5),
               "^Step 5\\. The move from Healthy to Sick follows a fitted curve")
  # Fitted curves are a simulation's alone.
  markov <- curve()
  markov$type <- "markov"
  expect_equal(nrow(.pex_wizard_tidy(markov)$move_curves), 0L)
})

test_that("the checks of the other fitted curves and cure fractions say what to change (L48)", {
  check <- function(cv, coefs = NULL) {
    cv <- modifyList(list(from = "Healthy", to = "Sick", a = NA, b = NA, c = NA, d = NA, cure = 0,
                          mixture = TRUE, gamma = "", knots = ""), cv)
    .pex_wizard_check(wizard_sim(age = 60,
                                 moves = data.frame(from = "Sick", to = "Dead", number = 20),
                                 move_curves = as.data.frame(cv), curve_coefs = coefs), 4)
  }
  expect_null(check(list(dist = "spline", gamma = "-2.5, 1.3, 0.1", knots = "-2, 1, 2.5")))
  expect_null(check(list(dist = "polyweibull", a = 0.7, b = 8, c = 2.5, d = 12)))
  expect_null(check(list(dist = "weibull", a = 1.3, b = 6, cure = 0.3, mixture = FALSE)))
  expect_match(check(list(dist = "spline", gamma = "-2.5, 1.3", knots = "-2, 1, 2.5")),
               "must be numbers, as many of each, two or more")
  expect_match(check(list(dist = "spline", gamma = "-2.5, 1.3", knots = "2, 1")), "must increase")
  expect_match(check(list(dist = "spline", gamma = "-2.5, -1.3", knots = "-2, 2")),
               "gamma1\\) of the spline, hazard scale curve")
  expect_match(check(list(dist = "gengamma", a = 2, b = 0.8)), "The Q of the generalised gamma")
  expect_match(check(list(dist = "genf", a = 2, b = 0.8, c = 0.4, d = 0)),
               "The P of the generalised F")
  expect_match(check(list(dist = "weibull", a = 1.3, b = 6, cure = 1)),
               "share of people cured for the move from Healthy to Sick")
  expect_match(check(list(dist = "polyweibull", a = 0.7, b = 8, c = 2.5, d = 12),
                     data.frame(from = "Healthy", to = "Sick", covariate = "age", coefficient = 1)),
               "takes no covariates, as on the Fit page")
})

test_that("the checks of the years that effects and yearly costs last say what to change", {
  check <- function(step, ...) .pex_wizard_check(wizard_answers(...), step)
  expect_null(check(5, effect_years = c(Statin = 2)))
  expect_null(check(6, cost_years = c("No statin" = 1, Statin = 2)))
  expect_match(check(5, effect_years = c("No statin" = 2)),
               paste("^Step 5\\. A strategy's effect is its hazard ratios and rate ratios",
                     "against No statin, so No statin has no years of effect\\.$"))
  expect_match(check(5, effect_years = c(Other = 2)), "^Step 5\\. There is no strategy 'Other'\\.$")
  expect_match(check(6, cost_years = c(Other = 2)), "^Step 6\\. There is no strategy 'Other'\\.$")
  for (n in list(0, -1, NaN, Inf)) {
    expect_match(check(5, effect_years = c(Statin = n)),
                 paste("^Step 5\\. The years that the effect of Statin lasts must be a number",
                       "above 0: leave the box blank for the whole time\\.$"), label = format(n))
    expect_match(check(6, cost_years = c(Statin = n)),
                 paste("^Step 6\\. The years that the yearly costs of Statin last must be a",
                       "number above 0: leave the box blank for the whole time\\.$"),
                 label = format(n))
  }
  expect_match(check(5, effect_years = c(Statin = 2, Statin = 3)),
               "^Step 5\\. The years that the effect of Statin lasts are given more than once\\.$")
  expect_match(check(6, cost_years = c(Statin = 2, Statin = 3)),
               paste("^Step 6\\. The years that the yearly costs of Statin last are given more",
                     "than once\\.$"))
  moves <- data.frame(from = c("Healthy", "Healthy", "Sick"), to = c("Sick", "Dead", "Dead"),
                      number = c(10, 85, 20))
  strong <- data.frame(strategy = "Statin", from = "Healthy", to = c("Sick", "Dead"),
                       hr = c(10, 0))
  ends <- \(years) check(5, moves = moves, effects = strong, effect_years = years)
  expect_null(ends(NULL))
  expect_null(ends(c(Statin = 2)))
  expect_match(ends(c(Statin = 2.5)),
               paste("^Step 5\\. With Statin, the moves out of Healthy add up to 105\\.3 of 100",
                     "in the cycle in which its effect ends, more than 100: lower its hazard",
                     "ratios or the numbers of step 4\\.$"))
  expect_null(.pex_wizard_check(wizard_sim(moves = moves, effects = strong,
                                           effect_years = c(Statin = 2.5)), 5))
})

test_that("the checks of effects that fade away say what to change", {
  check <- function(step, ...) .pex_wizard_check(wizard_answers(...), step)
  expect_null(check(5, effect_years = c(Statin = 0), effect_fade = c(Statin = 3)))
  expect_match(check(5, effect_fade = c("No statin" = 2)),
               paste("^Step 5\\. A strategy's effect is its hazard ratios and rate ratios",
                     "against No statin, so No statin has no effect to fade away\\.$"))
  expect_match(check(5, effect_fade = c(Other = 2)), "^Step 5\\. There is no strategy 'Other'\\.$")
  for (n in list(0, -1, NaN, Inf)) {
    expect_match(check(5, effect_years = c(Statin = 1), effect_fade = c(Statin = n)),
                 paste("^Step 5\\. The years over which the effect of Statin fades away must be",
                       "a number above 0: leave the box blank for an effect that stops at",
                       "once\\.$"), label = format(n))
  }
  for (n in list(-1, NaN, Inf)) {
    expect_match(check(5, effect_years = c(Statin = n), effect_fade = c(Statin = 2)),
                 paste("^Step 5\\. The years that the effect of Statin lasts in full must be a",
                       "number of 0 or more \\(0 for an effect that fades from the start\\)\\.$"),
                 label = format(n))
  }
  expect_match(check(5, effect_years = c(Statin = 1), effect_fade = c(Statin = 2, Statin = 3)),
               paste("^Step 5\\. The years over which the effect of Statin fades away are given",
                     "more than once\\.$"))
  expect_match(check(5, effect_fade = c(Statin = 2)),
               paste("^Step 5\\. The effect of Statin fades away after the years that it lasts in",
                     "full: give those years too \\(0 for an effect that fades from the start\\),",
                     "or leave both boxes blank for an effect that lasts the whole time\\.$"))
  moves <- data.frame(from = c("Healthy", "Healthy", "Sick"), to = c("Sick", "Dead", "Dead"),
                      number = c(50, 50, 20))
  mixed <- data.frame(strategy = "Statin", from = "Healthy", to = c("Sick", "Dead"),
                      hr = c(0.5, 1.7))
  fades <- \(years, fade) check(5, moves = moves, effects = mixed, effect_years = years,
                                effect_fade = fade)
  expect_null(fades(NULL, NULL))
  expect_null(fades(c(Statin = 1), NULL))
  expect_match(fades(c(Statin = 1), c(Statin = 2)),
               paste("^Step 5\\. With Statin, the moves out of Healthy add up to 100\\.4 of 100",
                     "in a cycle in which its effect fades away, more than 100: lower its hazard",
                     "ratios or the numbers of step 4\\.$"))
  expect_null(.pex_wizard_check(wizard_sim(moves = moves, effects = mixed,
                                           effect_years = c(Statin = 1),
                                           effect_fade = c(Statin = 2)), 5))
})

test_that(".pex_wizard_review_sim asks about answers that are allowed but unusual", {
  prompts <- function(...) .pex_wizard_review_sim(wizard_sim(horizon = 60, ...))$prompts
  has <- \(x, pattern) expect_true(any(grepl(pattern, x, fixed = TRUE)), label = pattern)
  expect_identical(prompts(), character(0))
  has(prompts(strategies = "No statin", effects = NULL, strategy_costs = NULL),
      "only one strategy")
  has(prompts(moves = data.frame(from = "Healthy", to = "Sick", number = 10)), "Nobody dies")
  has(prompts(moves = data.frame(from = c("Healthy", "Sick", "Sick"),
                                 to = c("Sick", "Healthy", "Dead"), number = c(10, 10, 20))),
      "Nobody in Healthy dies")
  has(prompts(states = c("Healthy", "Sick", "Severe", "Dead"),
              moves = data.frame(from = c("Healthy", "Healthy", "Sick", "Severe"),
                                 to = c("Sick", "Dead", "Dead", "Dead"),
                                 number = c(10, 2, 20, 30)),
              state_costs = c(Healthy = 100, Sick = 2000, Severe = 5000),
              utilities = c(Healthy = 0.9, Sick = 0.6, Severe = 0.3)),
      "Nobody reaches Severe")
  has(prompts(moves = data.frame(from = c("Healthy", "Healthy"), to = c("Sick", "Dead"),
                                 number = c(10, 2))),
      "Nobody leaves Sick")
  has(prompts(utilities = c(Healthy = 0.9, Sick = -0.1)), "Sick is below 0")
  has(prompts(utilities = c(Healthy = 0.6, Sick = 0.9)), "higher in Sick than in Healthy")
  has(prompts(effects = data.frame(strategy = "Statin", from = "Healthy", to = "Sick", hr = 1.5)),
      "move from Healthy to Sick more often")
  has(prompts(effects = data.frame(strategy = "Statin", from = "Healthy", to = "Sick", hr = 0)),
      "nobody moves from Healthy to Sick")
  has(prompts(effects = NULL, strategy_costs = NULL), "Statin changes no move and costs nothing")
  has(prompts(state_costs = c(Sick = 2000)), "no cost of care in Healthy")
})

test_that("the reviews take one-off values at the start as a difference between strategies", {
  same <- \(x) any(grepl("Statin changes no move and costs nothing", x, fixed = TRUE))
  review <- function(...) {
    m <- .pex_wizard_model(wizard_answers(horizon = 60, effects = NULL, strategy_costs = NULL, ...))
    .pex_wizard_review(m, pex_run(m))$prompts
  }
  review_sim <- function(...) {
    .pex_wizard_review_sim(wizard_sim(horizon = 60, effects = NULL, strategy_costs = NULL,
                                      ...))$prompts
  }
  for (f in list(review, review_sim)) {
    expect_false(same(f(start_costs = c(Statin = 500))))
    expect_false(same(f(start_drops = wizard_once$start_drops)))
    expect_true(same(f(arrival_costs = c(Sick = 3000))))
  }
})

test_that("the reviews tell the events per person", {
  one <- \(x) formatC(x, format = "f", digits = 1, big.mark = ",")
  a <- do.call(wizard_answers, with_events(horizon = 60))
  m <- .pex_wizard_model(a)
  r <- pex_run(m)
  facts <- .pex_wizard_review(m, r, NA, a)$facts
  for (i in 1:2) {
    by <- r$by_state[r$by_state$strategy == m$strategies$name[i], ]
    ly <- \(x) by$ly_undisc[by$state == x]
    rr <- c(1, 0.5)[i]
    expect_match(facts[i], paste0("; events per person: Fall ",
                                  one((0.5 * ly("Healthy") + ly("Sick")) * rr),
                                  ", Stay in hospital ", one(0.2 * ly("Sick")), "; average cost"),
                 fixed = TRUE)
  }
  expect_false(any(grepl("events per person", .pex_wizard_review(m, r)$facts, fixed = TRUE)))
  sim <- do.call(wizard_sim, with_events(horizon = 60, patients = 300))
  rs <- pex_run(.pex_wizard_model(sim))
  n <- \(v) rs$outcomes$value_undisc[rs$outcomes$strategy == "Statin" & rs$outcomes$variable == v]
  expect_match(.pex_wizard_review_sim(sim, rs)$facts[2],
               paste0("; events per person: Fall ", one(n("n_fall")), ", Stay in hospital ",
                      one(n("n_stay_in_hospital")), "; average cost"), fixed = TRUE)
})

test_that("the reviews ask about unusual events, in the order of the steps", {
  has <- \(x, pattern) expect_true(any(grepl(pattern, x, fixed = TRUE)), label = pattern)
  same <- \(x) any(grepl("Statin changes no move and costs nothing", x, fixed = TRUE))
  review <- function(...) {
    a <- do.call(wizard_answers, with_events(horizon = 60, ...))
    m <- .pex_wizard_model(a)
    .pex_wizard_review(m, pex_run(m), NA, a)$prompts
  }
  review_sim <- function(...) {
    .pex_wizard_review_sim(do.call(wizard_sim, with_events(horizon = 60, ...)))$prompts
  }
  df <- data.frame
  for (f in list(review, review_sim)) {
    expect_identical(f(), character(0))
    has(f(events = c("Fall", "Stay in hospital", "Trip")), "Step 4. Trip happens in no state")
    has(f(event_effects = df(strategy = "Statin", event = "Fall", rr = 0)),
        "Step 5. With Statin, Fall never happens (a rate ratio of 0)")
    has(f(event_effects = df(strategy = "Statin", event = "Fall", rr = 1.5)),
        "Step 5. With Statin, Fall happens more often than with No statin")
    has(f(event_costs = c(Fall = 1000)),
        "Step 6. Stay in hospital has no cost and no drop in quality of life (step 7)")
    expect_false(same(f(effects = NULL, strategy_costs = NULL)))
    expect_true(same(f(effects = NULL, strategy_costs = NULL,
                       event_costs = c("Stay in hospital" = 5000), event_drops = NULL)))
    many <- f(event_costs = NULL, utilities = c(Healthy = 0.6, Sick = 0.9),
              event_effects = df(strategy = "Statin", event = "Fall", rr = 0))
    expect_gt(length(many), 2L)
    expect_false(is.unsorted(as.integer(sub("^Step ([0-9]+)\\..*", "\\1", many))))
  }
})

test_that("the reviews take both years of the moves that differ in the first year", {
  prompts <- function(...) {
    m <- .pex_wizard_model(wizard_answers(horizon = 60, ...))
    .pex_wizard_review(m, pex_run(m))$prompts
  }
  has <- \(x, pattern) expect_true(any(grepl(pattern, x, fixed = TRUE)), label = pattern)
  expect_identical(prompts(first_year = data.frame(from = "Sick", to = "Dead", number = 40)),
                   character(0))
  has(prompts(first_year = data.frame(from = "Sick", to = "Dead", number = 60)),
      paste("Half or more of the people in Sick leave it in each cycle of their first year",
            "there (60 of 100)"))
  only <- list(moves = data.frame(from = c("Healthy", "Sick"), to = "Dead", number = c(2, 20)),
               first_year = data.frame(from = "Healthy", to = "Sick", number = 10))
  has(do.call(prompts, c(only, list(effects = data.frame(strategy = "Statin", from = "Healthy",
                                                         to = "Sick", hr = 0)))),
      "nobody moves from Healthy to Sick")
  has(do.call(prompts, c(only, list(effects = data.frame(strategy = "Statin", from = "Healthy",
                                                         to = "Sick", hr = 2)))),
      "move from Healthy to Sick more often")
  old <- options(pexeasy.web = TRUE)
  on.exit(options(old))
  alive_dead <- function(...) {
    wizard_sim(strategies = "Usual care", effects = NULL, strategy_costs = NULL,
               states = c("Alive", "Dead"), start = "Alive", state_costs = c(Alive = 0),
               utilities = c(Alive = 1), ...)
  }
  one <- \(x) formatC(x, format = "f", digits = 1, big.mark = ",")
  first <- data.frame(from = "Alive", to = "Dead", number = 30)
  rev <- .pex_wizard_try(alive_dead(moves = data.frame(from = "Alive", to = "Dead", number = 10),
                                    first_year = first))
  r1 <- -log(0.7)
  r2 <- -log(0.9)
  expect_equal(rev$facts, paste0("Usual care: on average, a stay lasts ",
                                 one(0.3 / r1 + 0.7 / r2), " years in Alive."))
  rev <- .pex_wizard_try(alive_dead(moves = NULL, first_year = first))
  expect_equal(rev$facts, paste("Usual care: 30.0% of the people in Alive leave it in their",
                                "first year there, and the others stay."))
})

test_that("the reviews ask about characteristics that change nothing or that everyone has", {
  prompts <- function(...) .pex_wizard_review_sim(with_traits(horizon = 60, ...))$prompts
  has <- \(x, pattern) expect_true(any(grepl(pattern, x, fixed = TRUE)), label = pattern)
  expect_identical(prompts(), character(0))
  has(prompts(trait_shares = c(Woman = 0, Smoker = 20)),
      paste("Step 5. Nobody has the characteristic Woman (0 of 100), so it changes nothing:",
            "check the number, or remove it from step 3."))
  has(prompts(trait_shares = c(Woman = 50, Smoker = 100)),
      paste("Step 5. Everyone has the characteristic Smoker (100 of 100), so the numbers of",
            "steps 3 and 4, which are those of the people with none of the characteristics,",
            "hold for nobody"))
  expect_equal(prompts(traits = "Tall", trait_shares = c(Tall = 100), trait_effects = NULL),
               paste("Step 5. The characteristic Tall changes no risk, as its hazard ratios and",
                     "rate ratios are all 1 (a blank box is 1): give them, or remove it from",
                     "step 3."))
  old <- options(pexeasy.web = TRUE)
  on.exit(options(old))
  facts <- .pex_wizard_try(with_traits(age = 60, other_death = 1, horizon = "lifetime"))$facts
  expect_match(facts[1L], paste("years in Sick, for people with none of the characteristics,",
                                "not counting death from other causes\\.$"))
})

test_that("the reviews know that people gain a characteristic nobody has at the start (L47)", {
  prompts <- function(...) .pex_wizard_review_sim(with_traits(horizon = 60, ...))$prompts
  expect_false(any(grepl("Nobody has", prompts(trait_shares = c(Woman = 0, Smoker = 20),
                                               trait_gains = c(Woman = 5)), fixed = TRUE)))
  expect_true(any(grepl("hold for nobody, and nobody gains it",
                        prompts(trait_shares = c(Woman = 50, Smoker = 100),
                                trait_gains = c(Smoker = 5)), fixed = TRUE)))
})

test_that("the reviews ask about years that change nothing and count events while effects last", {
  has <- \(x, pattern) expect_true(any(grepl(pattern, x, fixed = TRUE)), label = pattern)
  review <- function(...) {
    a <- do.call(wizard_answers, with_events(horizon = 60, ...))
    m <- .pex_wizard_model(a)
    .pex_wizard_review(m, pex_run(m), NA, a)$prompts
  }
  review_sim <- function(...) {
    .pex_wizard_review_sim(do.call(wizard_sim, with_events(horizon = 60, ...)))$prompts
  }
  for (f in list(review, review_sim)) {
    expect_identical(f(effect_years = c(Statin = 5), cost_years = c(Statin = 5)), character(0))
    has(f(effects = NULL, event_effects = NULL, effect_years = c(Statin = 5)),
        paste("Step 5. The effect of Statin lasts 5 years, but Statin has no hazard ratio or",
              "rate ratio other than 1, so the years change nothing: check its numbers, or",
              "leave the box blank."))
    has(f(cost_years = c("No statin" = 2.5)),
        paste("Step 6. The yearly costs of No statin last 2.5 years, but No statin has no",
              "yearly cost, so the years change nothing: check the table of yearly costs, or",
              "leave the box blank."))
  }
  one <- \(x) formatC(x, format = "f", digits = 1, big.mark = ",")
  rr <- data.frame(strategy = "Statin", event = "Fall", rr = 1.5)
  run <- function(...) {
    a <- do.call(wizard_answers, with_events(horizon = 60, effects = NULL, event_effects = rr,
                                             ...))
    m <- .pex_wizard_model(a)
    r <- pex_run(m)
    list(results = r, facts = .pex_wizard_review(m, r, NA, a)$facts)
  }
  expect_equal(run(effect_years = c(Statin = 60))$facts, run()$facts)
  short <- run(effect_years = c(Statin = 5))
  tr <- short$results$trace[["Statin"]]
  early <- colSums((tr[1:5, ] + tr[2:6, ]) / 2)[c("Healthy", "Sick")]
  by <- short$results$by_state[short$results$by_state$strategy == "Statin", ]
  ly <- by$ly_undisc[match(c("Healthy", "Sick"), by$state)]
  falls <- sum(c(0.5, 1) * (1.5 * early + ly - early))
  expect_lt(falls, sum(c(0.5, 1) * 1.5 * ly))
  expect_match(short$facts[2], paste0("; events per person: Fall ", one(falls),
                                      ", Stay in hospital"), fixed = TRUE)
  old <- options(pexeasy.web = TRUE)
  on.exit(options(old))
  facts <- .pex_wizard_try(wizard_sim(effect_years = c(Statin = 2)))$facts
  expect_match(facts[2], "years in Sick, at its rates while its effect lasts (the first 2 years).",
               fixed = TRUE)
  expect_false(grepl("while its effect lasts", facts[1], fixed = TRUE))
})

test_that("the reviews take effects that fade away", {
  prompt <- paste("Step 5. The effect of Statin lasts 5 years in full and then fades away over 2",
                  "years, but Statin has no hazard ratio or rate ratio other than 1, so the years",
                  "change nothing: check its numbers, or leave the boxes blank.")
  quiet <- with_events(horizon = 60, effects = NULL, event_effects = NULL,
                       effect_years = c(Statin = 5), effect_fade = c(Statin = 2))
  a <- do.call(wizard_answers, quiet)
  m <- .pex_wizard_model(a)
  expect_true(prompt %in% .pex_wizard_review(m, pex_run(m), NA, a)$prompts)
  expect_true(prompt %in% .pex_wizard_review_sim(do.call(wizard_sim, quiet))$prompts)
  one <- \(x) formatC(x, format = "f", digits = 1, big.mark = ",")
  rr <- data.frame(strategy = "Statin", event = "Fall", rr = 1.5)
  run <- function(...) {
    a <- do.call(wizard_answers, with_events(horizon = 60, effects = NULL, event_effects = rr,
                                             ...))
    m <- .pex_wizard_model(a)
    r <- pex_run(m)
    list(results = r, facts = .pex_wizard_review(m, r, NA, a)$facts)
  }
  fading <- run(effect_years = c(Statin = 4.5), effect_fade = c(Statin = 3))
  tr <- fading$results$trace[["Statin"]]
  share <- c(1, 1, 1, 1, 23 / 24, 2 / 3, 1 / 3, 1 / 24, rep(0, 52))
  early <- colSums((tr[1:60, ] + tr[2:61, ]) / 2 * share)[c("Healthy", "Sick")]
  by <- fading$results$by_state[fading$results$by_state$strategy == "Statin", ]
  ly <- by$ly_undisc[match(c("Healthy", "Sick"), by$state)]
  falls <- sum(c(0.5, 1) * (1.5 * early + ly - early))
  expect_match(fading$facts[2], paste0("; events per person: Fall ", one(falls),
                                       ", Stay in hospital"), fixed = TRUE)
  expect_equal(run(effect_years = c(Statin = 60), effect_fade = c(Statin = 3))$facts,
               run()$facts)
  old <- options(pexeasy.web = TRUE)
  on.exit(options(old))
  facts <- .pex_wizard_try(wizard_sim(effect_years = c(Statin = 2),
                                      effect_fade = c(Statin = 3)))$facts
  expect_match(facts[2], paste("years in Sick, at its rates while its effect lasts in full (the",
                               "first 2 years, after which it fades away over 3 years)."),
               fixed = TRUE)
})

test_that(".pex_wizard_model adds effects that fade away to a Markov model", {
  m <- .pex_wizard_model(do.call(wizard_answers, with_events(
    strategies = c("No statin", "Statin", "Diet"),
    effects = data.frame(strategy = c("Statin", "Diet"), from = "Healthy", to = "Sick",
                         hr = c(0.5, 0.8)),
    effect_years = c(Statin = 2, Diet = 3), effect_fade = c(Diet = 4, Statin = 1))))
  p <- m$parameters
  mine <- match("years_effect_statin", p$name) + 0:3
  expect_equal(p$name[mine], c("years_effect_statin", "years_fade_statin", "years_effect_diet",
                               "years_fade_diet"))
  expect_equal(p$value[mine], c(2, 1, 3, 4))
  expect_equal(p$description[mine[1:2]], c(
    paste("Years from the start that the effect of Statin lasts in full: its hazard ratios and",
          "rate ratios against No statin hold until then, and then fade away (step 5): 2."),
    paste("Years over which the effect of Statin fades away after it lasts in full: its hazard",
          "ratios and rate ratios against No statin move evenly to 1, which they reach at the",
          "end (step 5): 1.")))
  cl <- m$calculations
  expect_equal(cl$name, c("effect_share_statin", "effect_share_diet"))
  expect_equal(cl$expression[1], paste0(
    "pmin(pmax((years_effect_statin - time) / cycle_length, 0), 1) + ifelse(time + ",
    "cycle_length > years_effect_statin & years_fade_statin > 0, (pmin(pmax(years_effect_statin",
    " + years_fade_statin - time, 0), years_fade_statin)^2 - pmin(pmax(years_effect_statin + ",
    "years_fade_statin - time - cycle_length, 0), years_fade_statin)^2) / (2 * ",
    "years_fade_statin * cycle_length), 0)"))
  expect_equal(cl$description[1], paste(
    "The share of the effect of Statin in the cycle, on average: 1 for the first",
    "years_effect_statin years from the start, then falling evenly to 0 over the next",
    "years_fade_statin years, and 0 after (step 5)."))
  expect_match(m$description, paste(
    "; some strategies' effects (their hazard ratios and rate ratios, some fading away",
    "gradually) last only some years from the start (step 5), as the calculations (5) give the",
    "share of each cycle before they end, or the share of the effect left, on average, as it",
    "fades."), fixed = TRUE)
  expect_false(any(pex_validate(m)$severity == "error"))
  nothing <- .pex_wizard_model(wizard_answers(effects = NULL, effect_years = c(Statin = 2),
                                              effect_fade = c(Statin = 3)))
  expect_equal(nothing, .pex_wizard_model(wizard_answers(effects = NULL)))
})

test_that("a Markov model's effects fade away evenly, exactly within each cycle", {
  a <- wizard_answers(strategies = c("A", "B"), states = c("Alive", "Dead"), start = "Alive",
                      moves = data.frame(from = "Alive", to = "Dead", number = 10),
                      effects = data.frame(strategy = "B", from = "Alive", to = "Dead", hr = 0.5),
                      state_costs = c(Alive = 0), strategy_costs = NULL,
                      utilities = c(Alive = 1), horizon = 6, effect_years = c(B = 1.5),
                      effect_fade = c(B = 2))
  alive <- function(...) {
    b <- a
    b[names(list(...))] <- list(...)
    unname(pex_run(.pex_wizard_model(b))$trace[["B"]][, "Alive"])
  }
  expect_equal(alive(), cumprod(c(1, 0.9^(1 - 0.5 * c(1, 15 / 16, 1 / 2, 1 / 16, 0, 0)))))
  expect_equal(alive(effect_years = c(B = 0)),
               cumprod(c(1, 0.9^(1 - 0.5 * c(3 / 4, 1 / 4, 0, 0, 0, 0)))))
  t <- (0:72) / 12
  held <- pmin(t, 3.5) - pmin(pmax(t - 1.5, 0), 2)^2 / 4
  expect_equal(alive(cycle = "month"), 0.9^(t - 0.5 * held))
  expect_equal(alive(effect_years = c(B = 6), effect_fade = c(B = 3)),
               alive(effect_years = NULL, effect_fade = NULL))
})


test_that(".pex_wizard_model adds effects that fade away to a simulation", {
  m <- .pex_wizard_model(do.call(wizard_sim, with_events(
    effects = data.frame(strategy = "Statin", from = "Healthy", to = c("Sick", "Dead"),
                         hr = c(0.5, 0.9)),
    effect_years = c(Statin = 2), effect_fade = c(Statin = 3),
    first_year = data.frame(from = "Healthy", to = "Sick", number = 20))))
  p <- m$parameters
  expect_equal(match("years_fade_statin", p$name), match("years_effect_statin", p$name) + 1L)
  it <- m$items
  last <- nrow(it) - 1:0
  expect_equal(it$name[c(nrow(it) - 2L, last)], c("hazard_draw", "effect_share", "fade_draw"))
  expect_equal(c(it$level[last], it$expression[last]), c(rep("patient_strategy", 2), "0", "0"))
  expect_false(any(it$output[last]))
  rx <- m$reactions
  got <- paste(rx$event, rx$strategy, rx$action, rx$target, rx$expression, sep = " | ")
  r <- "r_first_healthy_sick"
  hr <- "hr_statin_healthy_sick"
  share <- "(1 + (hr_statin_healthy_sick - 1) * effect_share)"
  sick <- rx$target %in% c("effect_share", "hazard_draw", "fade_draw", "to_sick")
  expect_equal(got[rx$event == "" & sick][1:5], c(
    " | No statin | schedule | to_sick | qexp(runif(1), r_first_healthy_sick)",
    paste(" | Statin | set | effect_share | ifelse(years_fade_statin > 0, min(max((",
          "years_effect_statin + years_fade_statin) / years_fade_statin, 0), 1), as.numeric(",
          "years_effect_statin > 0))", sep = ""),
    " | Statin | set | hazard_draw | qexp(runif(1))",
    paste0(" | Statin | set | fade_draw | min(max(hazard_draw - ", r, " * ", hr, " * max(0, ",
           "years_effect_statin), 0), ", r, " * effect_share * max(0, years_fade_statin) * (1 + ",
           "(", hr, " - 1) * effect_share / 2))"),
    paste0(" | Statin | schedule | to_sick | min(hazard_draw / (", r, " * ", hr, "), max(0, ",
           "years_effect_statin)) + ifelse(fade_draw > 0, 2 * fade_draw / (", r, " * ", share,
           " + sqrt((", r, " * ", share, ")^2 + 2 * ", r, " * (1 - ", hr, ") * fade_draw / ",
           "years_fade_statin)), 0) + max(0, hazard_draw - ", r, " * ", hr, " * max(0, ",
           "years_effect_statin) - fade_draw) / ", r)))
  in_rows <- \(event, target) sum(rx$event == event & rx$target == target)
  expect_equal(c(in_rows("", "effect_share"), in_rows("", "hazard_draw")), c(1L, 2L))
  later <- paste("ifelse(years_fade_statin > 0, min(max((years_effect_statin + years_fade_statin",
                 "- time) / years_fade_statin, 0), 1), as.numeric(time < years_effect_statin))")
  r <- "r_healthy_sick"
  left <- "max(0, years_effect_statin - time)"
  expect_equal(got[rx$event == "year_in_healthy" & sick][2:5], c(
    paste("year_in_healthy | Statin | set | effect_share |", later),
    "year_in_healthy | Statin | set | hazard_draw | qexp(runif(1))",
    paste0("year_in_healthy | Statin | set | fade_draw | min(max(hazard_draw - ", r, " * ", hr,
           " * ", left, ", 0), ", r, " * effect_share * max(0, years_fade_statin) * (1 + (", hr,
           " - 1) * effect_share / 2))"),
    paste0("year_in_healthy | Statin | schedule | to_sick | time + min(hazard_draw / (", r, " * ",
           hr, "), ", left, ") + ifelse(fade_draw > 0, 2 * fade_draw / (", r, " * ", share,
           " + sqrt((", r, " * ", share, ")^2 + 2 * ", r, " * (1 - ", hr, ") * fade_draw / ",
           "years_fade_statin)), 0) + max(0, hazard_draw - ", r, " * ", hr, " * ", left,
           " - fade_draw) / ", r)))
  falls <- match(c(paste("fall | Statin | set | effect_share |", later),
                   paste("fall | Statin | set | n_fall | as.numeric(runif(1) < (1 +",
                         "(rr_statin_fall - 1) * effect_share) / rr_max_fall)")), got)
  expect_false(anyNA(falls))
  expect_lt(falls[1], falls[2])
  expect_match(m$description, paste(". Some strategies' effects (their hazard ratios and rate",
                                    "ratios, some fading away gradually) last only some years",
                                    "from the start (step 5)"), fixed = TRUE)
  expect_false(any(pex_validate(m)$severity %in% c("error", "warning")))
  m$settings$patients <- 50
  expect_equal(nrow(pex_run(m)$summary), 2L)
  events_only <- .pex_wizard_model(do.call(wizard_sim, with_events(
    effects = NULL, effect_years = c(Statin = 2), effect_fade = c(Statin = 3))))$items$name
  expect_equal(utils::tail(events_only, 1L), "effect_share")
  expect_false(any(c("hazard_draw", "fade_draw") %in% events_only))
  nothing <- .pex_wizard_model(wizard_sim(effects = NULL, effect_years = c(Statin = 2),
                                          effect_fade = c(Statin = 3)))
  expect_equal(nothing, .pex_wizard_model(wizard_sim(effects = NULL)))
})

test_that("a simulation's effects fade away evenly, in common random numbers", {
  a <- wizard_sim(strategies = c("A", "B", "C"), states = c("Alive", "Dead"), start = "Alive",
                  moves = data.frame(from = "Alive", to = "Dead", number = 10),
                  effects = data.frame(strategy = c("B", "C"), from = "Alive", to = "Dead",
                                       hr = c(2, 0)),
                  effect_years = c(B = 2, C = 1), effect_fade = c(B = 3, C = 2),
                  state_costs = c(Alive = 0), strategy_costs = NULL, utilities = c(Alive = 1),
                  horizon = 20, discount = 0, patients = 500)
  pt <- pex_run(.pex_wizard_model(a))$patients
  ly <- \(s) pt$ly_undisc[pt$strategy == s]
  held <- \(t, A, B) pmin(t, A + B) - pmin(pmax(t - A, 0), B)^2 / (2 * B)
  b <- ly("A") < 20
  expect_gt(sum(ly("B")[b] < 2), 30L)
  expect_gt(sum(ly("B")[b] > 2 & ly("B")[b] < 5), 30L)
  expect_gt(sum(ly("B")[b] > 5), 30L)
  expect_equal(ly("B")[b] + held(ly("B")[b], 2, 3), ly("A")[b])
  c_dies <- ly("C") < 20
  expect_true(all(ly("C") > 1))
  expect_gt(sum(ly("C")[c_dies] < 3), 20L)
  expect_gt(sum(ly("C")[c_dies] > 3), 30L)
  expect_equal(ly("C")[c_dies] - held(ly("C")[c_dies], 1, 2), ly("A")[c_dies])
})

test_that("a simulation's moves drawn while an effect fades take the rest of the fading", {
  a <- wizard_sim(strategies = c("A", "B"), states = c("Alive", "Dead"), start = "Alive",
                  moves = data.frame(from = "Alive", to = "Dead", number = 10),
                  first_year = data.frame(from = "Alive", to = "Dead", number = 30),
                  effects = data.frame(strategy = "B", from = "Alive", to = "Dead", hr = 3),
                  effect_years = c(B = 0.5), effect_fade = c(B = 2),
                  state_costs = c(Alive = 0), strategy_costs = NULL, utilities = c(Alive = 1),
                  horizon = 20, discount = 0, patients = 500)
  pt <- pex_run(.pex_wizard_model(a))$patients
  ly <- \(s) pt$ly_undisc[pt$strategy == s]
  held <- \(t) pmin(t, 2.5) - pmin(pmax(t - 0.5, 0), 2)^2 / 4
  later <- ly("A") > 1 & ly("B") > 1 & ly("A") < 20
  expect_gt(sum(later & ly("B") < 2.5), 30L)
  expect_gt(sum(later & ly("B") > 2.5), 30L)
  expect_equal((ly("B") - 1 + 2 * (held(ly("B")) - held(1)))[later], (ly("A") - 1)[later])
})

test_that("a simulation's rate ratios fade away evenly", {
  a <- wizard_sim(strategies = c("A", "B"), states = c("Alive", "Dead"), start = "Alive",
                  moves = data.frame(from = "Alive", to = "Dead", number = 10), effects = NULL,
                  state_costs = c(Alive = 0), strategy_costs = NULL, utilities = c(Alive = 1),
                  horizon = 10, discount = 0, events = "Fall",
                  event_rates = data.frame(event = "Fall", state = "Alive", rate = 2),
                  event_effects = data.frame(strategy = "B", event = "Fall", rr = 0.5),
                  event_costs = c(Fall = 100), effect_years = c(B = 3), effect_fade = c(B = 4),
                  patients = 500)
  r <- pex_run(.pex_wizard_model(a))
  rate <- -log(0.9)
  rr <- \(t) 1 - 0.5 * pmin(pmax((7 - t) / 4, 0), 1)
  part <- \(from, to) stats::integrate(\(t) rr(t) * exp(-rate * t), from, to)$value
  expected <- 2 * (part(0, 3) + part(3, 7) + part(7, 10))
  n <- r$outcomes$value_undisc[r$outcomes$strategy == "B" & r$outcomes$variable == "n_fall"]
  mc <- r$mc_se[r$mc_se$measure == "cost", ]
  expect_lt(abs(n - expected), 4 * mc$se[mc$strategy == "B"] / 100)
  expect_equal(r$summary$ly_undisc[1], r$summary$ly_undisc[2])
  ev <- r$events[r$events$event == "fall", ]
  expect_equal(ev$count[1], ev$count[2])
})


test_that("step 8 simulates fewer people when events are frequent", {
  people <- function(...) .pex_wizard_review_patients(.pex_wizard_tidy(wizard_sim(...)))
  fall <- \(rate) data.frame(event = "Fall", state = "Sick", rate = rate)
  expect_equal(people(patients = 20000), 10000)
  expect_equal(people(patients = 300), 300)
  expect_equal(people(patients = 20000, events = "Fall", event_rates = fall(10), horizon = 20),
               250)
  expect_equal(people(patients = 20000, events = "Fall", event_rates = fall(5), horizon = 20,
                      event_effects = data.frame(strategy = "Statin", event = "Fall", rr = 2)),
               250)
  expect_equal(people(patients = 20000, events = "Fall", event_rates = fall(52), age = 60,
                      horizon = "lifetime"),
               100)
  expect_equal(people(patients = 50, events = "Fall", event_rates = fall(10), horizon = 20), 50)
  beds <- list(state = "Sick", name = "Beds", units = 3)
  expect_equal(people(patients = 20000, queue = beds), 20000)
  expect_equal(people(patients = 20000, events = "Fall", event_rates = fall(10), horizon = 20,
                      queue = beds),
               20000)
})

test_that("step 8 counts the events of the average person, with the characteristics", {
  a <- wizard_sim(patients = 20000, horizon = 20, events = "Fall",
                  event_rates = data.frame(event = "Fall", state = "Sick", rate = 5),
                  traits = "Smoker", trait_shares = c(Smoker = 50),
                  trait_event_effects = data.frame(trait = "Smoker", event = "Fall", rr = 3))
  expect_equal(.pex_wizard_review_patients(.pex_wizard_tidy(a)), 250)
})

test_that(".pex_wizard_review_sim tells what a simulation implies for each strategy", {
  a <- wizard_sim(age = 60, other_death = 1, horizon = "lifetime", patients = 300)
  m <- .pex_wizard_model(a)
  r <- pex_run(m)
  rev <- .pex_wizard_review_sim(a, r)
  one <- \(x) formatC(x, format = "f", digits = 1, big.mark = ",")
  expect_length(rev$facts, 2L)
  for (i in 1:2) {
    s <- r$summary[i, ]
    ev <- r$events[r$events$strategy == s$strategy, ]
    share <- \(e) one(100 * ev$per_patient[ev$event == e])
    expect_equal(rev$facts[i], paste0(
      s$strategy, ": people live ", one(s$ly_undisc), " years on average (", one(s$qaly_undisc),
      " in full health), without discounting; ", share("to_dead"), "% die of the disease, ",
      share("other_death"), "% of other causes and ", share("horizon_end"),
      "% are alive at the end (age 100); average cost EUR ",
      formatC(s$cost_undisc, format = "f", digits = 0, big.mark = ","), "."))
  }
  expect_match(rev$note, "the 300 people of step 3", fixed = TRUE)
  expect_identical(rev$prompts, character(0))
  tried <- .pex_wizard_try(a)
  expect_equal(tried$facts, rev$facts)
  expect_equal(tried$model, m)
  r$mc_se$se_difference[r$mc_se$measure == "qaly"] <- 10
  expect_match(.pex_wizard_review_sim(a, r)$prompts,
               "With 300 people, the difference in QALYs between Statin and No statin",
               fixed = TRUE, all = FALSE)
  run <- m
  run$settings$patients <- 100L
  expect_match(.pex_wizard_review_sim(a, pex_run(run))$note, "the first 100 of the 300 people",
               fixed = TRUE)
  short <- wizard_sim(horizon = 5, patients = 300)
  expect_match(.pex_wizard_try(short)$prompts, "alive at the end: a longer time horizon",
               fixed = TRUE, all = FALSE)
  old <- wizard_sim(strategies = "Usual care", effects = NULL, strategy_costs = NULL,
                    states = c("Alive", "Dead"), start = "Alive",
                    moves = data.frame(from = "Alive", to = "Dead", number = 1),
                    state_costs = c(Alive = 0), utilities = c(Alive = 1), age = 90,
                    horizon = "lifetime", patients = 300)
  expect_match(.pex_wizard_try(old)$prompts,
               "alive at the end, at age 100: check death from other causes", fixed = TRUE,
               all = FALSE)
})

test_that("the website builds a simulation and reviews its answers without running it", {
  old <- options(pexeasy.web = TRUE)
  on.exit(options(old))
  a <- wizard_sim(age = 60, other_death = 1, horizon = "lifetime")
  rev <- .pex_wizard_try(a)
  expect_equal(rev$model, .pex_wizard_model(a))
  one <- \(x) formatC(x, format = "f", digits = 1, big.mark = ",")
  leave <- -log(0.88)
  sick <- one(-1 / log(0.8))
  expect_equal(rev$facts, c(
    paste0("No statin: on average, a stay lasts ", one(1 / leave), " years in Healthy and ",
           sick, " years in Sick, not counting death from other causes."),
    paste0("Statin: on average, a stay lasts ", one(12 / (7 * leave)), " years in Healthy and ",
           sick, " years in Sick, not counting death from other causes.")))
  expect_match(rev$note, "does not run simulations", fixed = TRUE)
  expect_identical(rev$prompts, character(0))
})

test_that("the website runs step 8's simulation once its engine is installed", {
  old <- options(pexeasy.web = TRUE, pexeasy.web_engine = NULL)
  on.exit(options(old))
  a <- wizard_sim(age = 60, other_death = 1, horizon = "lifetime")
  engine <- list(repo = "wasm", size = "10 MB")
  rev <- .pex_wizard_try(a, engine)
  expect_match(rev$note, "downloads the simulation engine, about 10 MB.", fixed = TRUE)
  expect_identical(rev$engine, engine)
  expect_match(as.character(.pex_wizard_review_ui(rev)), "Run it in your browser (about 10 MB)",
               fixed = TRUE)
  ui <- as.character(.pex_wizard_ui(engine = engine))
  expect_false(grepl("does not run", ui, fixed = TRUE))
  expect_match(ui, "once the engine is installed, with up to 1,000 people", fixed = TRUE)
  options(pexeasy.web_engine = TRUE)
  ran <- .pex_wizard_try(a, engine)
  expect_null(ran$engine)
  expect_equal(ran$model, rev$model)
  expect_equal(.pex_wizard_review_patients(.pex_wizard_tidy(a)), 1000L)
})

test_that(".pex_wizard_id names a number box by the names it belongs to", {
  expect_equal(.pex_wizard_id("wz_mv", "Healthy", "Sick"), "wz_mv_4865616c746879_5369636b")
  expect_equal(.pex_wizard_id("wz_u", "\u00c9t\u00e9"), "wz_u_c38974c3a9")
  expect_false(.pex_wizard_id("wz_mv", "Healthy", "Sick") ==
                 .pex_wizard_id("wz_mv", "HealthyS", "ick"))
})

test_that(".pex_wizard_answers reads the dialog's boxes, and blank ones as nothing", {
  id <- .pex_wizard_id
  inputs <- list(wz_name = "Statin", wz_strategies = "No statin\nStatin\n",
                 wz_states = "Healthy\nSick\nDead", wz_start = "Healthy", wz_age = 60,
                 wz_other = TRUE, wz_other_death = 1, wz_horizon_kind = "lifetime",
                 wz_horizon = 20, wz_cycle = "year", wz_currency = "EUR", wz_discount = 3,
                 wz_wtp = 30000)
  inputs[[id("wz_mv", "Healthy", "Sick")]] <- 10
  inputs[[id("wz_mv", "Healthy", "Dead")]] <- NA
  inputs[[id("wz_mv", "Sick", "Dead")]] <- 20
  inputs[[id("wz_hr", "Statin", "Healthy", "Sick")]] <- 0.5
  inputs[[id("wz_hr", "Statin", "Healthy", "Dead")]] <- 2
  inputs[[id("wz_hr", "Statin", "Sick", "Dead")]] <- 0.9
  inputs[[id("wz_c", "Healthy")]] <- 100
  inputs[[id("wz_sc", "Statin", "Healthy")]] <- 50
  inputs[[id("wz_u", "Healthy")]] <- 0.9
  inputs[[id("wz_u", "Sick")]] <- 0.6
  a <- .pex_wizard_answers(\(x) inputs[[x]])
  expect_equal(a$name, "Statin")
  expect_equal(a$strategies, c("No statin", "Statin"))
  expect_equal(a$states, c("Healthy", "Sick", "Dead"))
  expect_equal(a$start, "Healthy")
  expect_equal(c(a$age, a$other_death), c(60, 1))
  expect_equal(a$horizon, "lifetime")
  expect_equal(a$cycle, "year")
  expect_equal(a$moves, data.frame(from = c("Healthy", "Sick"), to = c("Sick", "Dead"),
                                   number = c(10, 20)))
  expect_equal(a$effects, data.frame(strategy = c("Statin", "Statin"), from = c("Healthy", "Sick"),
                                     to = c("Sick", "Dead"), hr = c(0.5, 0.9)))
  expect_equal(a$state_costs, c(Healthy = 100))
  expect_equal(a$strategy_costs, data.frame(strategy = "Statin", state = "Healthy", cost = 50))
  expect_equal(a$utilities, c(Healthy = 0.9, Sick = 0.6))
  expect_equal(c(a$currency, a$discount, a$wtp), c("EUR", "3", "30000"))
  inputs$wz_other <- FALSE
  inputs$wz_horizon_kind <- "years"
  inputs$wz_age <- NA
  a <- .pex_wizard_answers(\(x) inputs[[x]])
  expect_true(is.na(a$other_death))
  expect_true(is.na(a$age))
  expect_equal(a$horizon, 20)
  expect_s3_class(.pex_wizard_model(a), "pex_model")
})

test_that(".pex_wizard_answers takes text that R alone reads as a number as not a number", {
  inputs <- list(wz_strategies = "A\nB", wz_states = "Well\nDead", wz_age = "1e",
                 wz_horizon_kind = "lifetime", wz_discount = "0x1A", wz_wtp = "30000",
                 wz_other = FALSE)
  inputs[[.pex_wizard_id("wz_mv", "Well", "Dead")]] <- "1e"
  a <- .pex_wizard_answers(\(x) inputs[[x]])
  expect_true(is.nan(a$age))
  expect_true(is.nan(a$discount))
  expect_identical(a$wtp, 30000)
  expect_true(is.nan(a$moves$number))
})

test_that(".pex_wizard_answers reads a simulation's own boxes", {
  inputs <- list(wz_strategies = "A\nB", wz_states = "Well\nDead", wz_start = "Well",
                 wz_type = "des", wz_age = 60, wz_age_sd = 10, wz_patients = 2000,
                 wz_horizon_kind = "lifetime", wz_other = FALSE, wz_discount = 3, wz_wtp = 1)
  a <- .pex_wizard_answers(\(x) inputs[[x]])
  expect_equal(a$type, "des")
  expect_equal(c(a$age_sd, a$patients), c(10, 2000))
  inputs$wz_age_sd <- NA
  inputs$wz_patients <- "1e"
  a <- .pex_wizard_answers(\(x) inputs[[x]])
  expect_true(is.na(a$age_sd) && !is.nan(a$age_sd))
  expect_true(is.nan(a$patients))
  inputs$wz_type <- "markov"
  expect_equal(.pex_wizard_answers(\(x) inputs[[x]])$type, "markov")
})

test_that(".pex_wizard_answers reads one-off costs and drops of the states people arrive in", {
  id <- .pex_wizard_id
  inputs <- list(wz_strategies = "A\nB", wz_states = "Well\nSick\nDead", wz_start = "Well",
                 wz_other = FALSE, wz_horizon_kind = "lifetime", wz_discount = 3, wz_wtp = 1)
  inputs[[id("wz_mv", "Well", "Sick")]] <- 10
  inputs[[id("wz_c0", "B")]] <- 500
  inputs[[id("wz_ca", "Well")]] <- 7
  inputs[[id("wz_ca", "Sick")]] <- 3000
  inputs[[id("wz_ca", "Dead")]] <- 1000
  inputs[[id("wz_d0", "A")]] <- 0.1
  inputs[[id("wz_w0", "B")]] <- 2
  inputs[[id("wz_da", "Sick")]] <- 0.2
  inputs[[id("wz_wa", "Sick")]] <- "1e"
  inputs[[id("wz_da", "Dead")]] <- 0.5
  a <- .pex_wizard_answers(\(x) inputs[[x]])
  expect_equal(a$start_costs, c(B = 500))
  expect_equal(a$arrival_costs, c(Sick = 3000))
  expect_equal(a$start_drops, data.frame(strategy = c("A", "B"), drop = c(0.1, 0),
                                         weeks = c(0, 2)))
  expect_equal(a$arrival_drops$state, "Sick")
  expect_equal(a$arrival_drops$drop, 0.2)
  expect_true(is.nan(a$arrival_drops$weeks))
  inputs$wz_other <- TRUE
  inputs$wz_other_death <- 1
  a <- .pex_wizard_answers(\(x) inputs[[x]])
  expect_equal(a$arrival_costs, c(Sick = 3000, Dead = 1000))
  expect_equal(a$arrival_drops$state, "Sick")
  inputs[[id("wz_mv", "Well", "Sick")]] <- NULL
  a <- .pex_wizard_answers(\(x) inputs[[x]])
  expect_equal(a$arrival_costs, c(Dead = 1000))
  expect_equal(nrow(a$arrival_drops), 0L)
})

test_that(".pex_wizard_answers reads events and the boxes of the events that happen", {
  id <- .pex_wizard_id
  inputs <- list(wz_strategies = "A\nB", wz_states = "Well\nSick\nDead", wz_start = "Well",
                 wz_other = FALSE, wz_horizon_kind = "lifetime", wz_discount = 3, wz_wtp = 1,
                 wz_events = "Fall\n\nStay\n")
  inputs[[id("wz_ev", "Fall", "Well")]] <- 0.5
  inputs[[id("wz_ev", "Fall", "Sick")]] <- NA
  inputs[[id("wz_ev", "Stay", "Sick")]] <- 0
  inputs[[id("wz_ev", "Stay", "Dead")]] <- 3
  inputs[[id("wz_rr", "B", "Fall")]] <- 0.5
  inputs[[id("wz_rr", "A", "Fall")]] <- 3
  inputs[[id("wz_rr", "B", "Stay")]] <- 2
  inputs[[id("wz_ce", "Fall")]] <- 100
  inputs[[id("wz_ce", "Stay")]] <- 5000
  inputs[[id("wz_de", "Fall")]] <- 0.1
  inputs[[id("wz_we", "Stay")]] <- 2
  a <- .pex_wizard_answers(\(x) inputs[[x]])
  expect_equal(a$events, c("Fall", "Stay"))
  expect_equal(a$event_rates, data.frame(event = c("Fall", "Stay"), state = c("Well", "Sick"),
                                         rate = c(0.5, 0)))
  expect_equal(a$event_effects, data.frame(strategy = "B", event = "Fall", rr = 0.5))
  expect_equal(a$event_costs, c(Fall = 100))
  expect_equal(a$event_drops, data.frame(event = "Fall", drop = 0.1, weeks = 0))
  inputs$wz_events <- ""
  a <- .pex_wizard_answers(\(x) inputs[[x]])
  expect_equal(c(length(a$events), nrow(a$event_rates), nrow(a$event_drops)), c(0L, 0L, 0L))
})

test_that(".pex_wizard_answers reads the moves that differ in the first year, blank as the same", {
  id <- .pex_wizard_id
  inputs <- list(wz_strategies = "A\nB", wz_states = "Well\nSick\nDead", wz_start = "Well",
                 wz_other = FALSE, wz_horizon_kind = "lifetime", wz_discount = 3, wz_wtp = 1)
  inputs[[id("wz_mv", "Well", "Dead")]] <- 2
  inputs[[id("wz_fy", "Well", "Sick")]] <- 10
  inputs[[id("wz_fy", "Well", "Dead")]] <- NA
  inputs[[id("wz_fy", "Sick", "Dead")]] <- 0
  inputs[[id("wz_hr", "B", "Well", "Sick")]] <- 0.5
  inputs[[id("wz_hr", "B", "Sick", "Dead")]] <- 2
  a <- .pex_wizard_answers(\(x) inputs[[x]])
  expect_equal(a$moves, data.frame(from = "Well", to = "Dead", number = 2))
  expect_equal(a$first_year, data.frame(from = c("Well", "Sick"), to = c("Sick", "Dead"),
                                        number = c(10, 0)))
  expect_equal(a$effects, data.frame(strategy = "B", from = "Well", to = "Sick", hr = 0.5))
  t <- .pex_wizard_tidy(a)
  expect_equal(.pex_wizard_reached(t), c("Sick", "Dead"))
  expect_equal(.pex_wizard_up(t), data.frame(from = c("Well", "Well"), to = c("Sick", "Dead"),
                                             number = c(0, 2), first = c(10, NA)),
               ignore_attr = TRUE)
})

test_that(".pex_wizard_answers reads the characteristics of a simulation alone", {
  id <- .pex_wizard_id
  inputs <- list(wz_strategies = "A\nB", wz_states = "Well\nSick\nDead", wz_start = "Well",
                 wz_type = "des", wz_age = 60, wz_other = TRUE, wz_other_death = 1,
                 wz_patients = 1000, wz_horizon_kind = "lifetime", wz_discount = 3, wz_wtp = 1,
                 wz_events = "Fall", wz_traits = "Woman\n\nSmoker\n")
  inputs[[id("wz_mv", "Well", "Sick")]] <- 10
  inputs[[id("wz_ev", "Fall", "Sick")]] <- 1
  inputs[[id("wz_ts", "Woman")]] <- 50
  inputs[[id("wz_th", "Smoker", "Well", "Sick")]] <- 2
  inputs[[id("wz_th", "Woman", "Well", "Sick")]] <- NA
  inputs[[id("wz_th", "Smoker", "Sick", "Dead")]] <- 3
  inputs[[id("wz_to", "Smoker")]] <- 1.5
  inputs[[id("wz_tr", "Woman", "Fall")]] <- 0.5
  a <- .pex_wizard_answers(\(x) inputs[[x]])
  expect_equal(a$traits, c("Woman", "Smoker"))
  expect_equal(a$trait_shares, c(Woman = 50))
  expect_equal(a$trait_effects, data.frame(trait = "Smoker", from = "Well", to = "Sick", hr = 2))
  expect_equal(a$trait_other, c(Smoker = 1.5))
  expect_equal(a$trait_event_effects, data.frame(trait = "Woman", event = "Fall", rr = 0.5))
  inputs$wz_other <- FALSE
  expect_null(.pex_wizard_answers(\(x) inputs[[x]])$trait_other)
  inputs$wz_type <- "markov"
  a <- .pex_wizard_answers(\(x) inputs[[x]])
  expect_identical(a$traits, character(0))
  expect_null(a$trait_shares)
  expect_equal(c(nrow(a$trait_effects), nrow(a$trait_event_effects)), c(0L, 0L))
})

test_that(".pex_wizard_answers reads the characteristics that people gain (L47)", {
  id <- .pex_wizard_id
  inputs <- list(wz_strategies = "A\nB", wz_states = "Well\nSick\nDead", wz_start = "Well",
                 wz_type = "des", wz_patients = 1000, wz_horizon = 10, wz_discount = 3,
                 wz_wtp = 1, wz_events = "Fall", wz_traits = "Woman\nSmoker")
  inputs[[id("wz_mv", "Well", "Sick")]] <- 10
  inputs[[id("wz_ev", "Fall", "Sick")]] <- 1
  inputs[[id("wz_tg", "Smoker")]] <- 4
  inputs[[id("wz_tge", "Woman")]] <- "Fall"
  inputs[[id("wz_tge", "Smoker")]] <- ""
  a <- .pex_wizard_answers(\(x) inputs[[x]])
  expect_equal(a$trait_gains, c(Smoker = 4))
  expect_equal(a$trait_gain_events, c(Woman = "Fall"))
  inputs[[id("wz_tge", "Woman")]] <- "Sneeze"
  expect_null(.pex_wizard_answers(\(x) inputs[[x]])$trait_gain_events)
})

test_that(".pex_wizard_answers reads a place people wait for (L47, D398)", {
  inputs <- list(wz_strategies = "A\nB", wz_states = "Well\nSick\nDead", wz_start = "Well",
                 wz_type = "des", wz_patients = 1000, wz_horizon = 10, wz_discount = 3,
                 wz_wtp = 1, wz_queue_state = "Sick", wz_queue_name = "Beds", wz_queue_units = 4)
  a <- .pex_wizard_answers(\(x) inputs[[x]])
  expect_equal(a$queue, list(state = "Sick", name = "Beds", units = 4))
  inputs$wz_type <- "markov"
  expect_null(.pex_wizard_answers(\(x) inputs[[x]])$queue)
})

test_that(".pex_wizard_answers reads the moves given by fitted curves (L42)", {
  id <- .pex_wizard_id
  inputs <- list(wz_strategies = "A\nB", wz_states = "Well\nSick\nDead", wz_start = "Well",
                 wz_type = "des", wz_patients = 1000, wz_horizon = 10, wz_discount = 3,
                 wz_wtp = 1, wz_age = 60, wz_traits = "Smoker")
  inputs[[id("wz_mv", "Sick", "Dead")]] <- 20
  inputs[[id("wz_cd", "Well", "Sick")]] <- "weibull"
  inputs[[id("wz_ca", "Well", "Sick")]] <- 1.3
  inputs[[id("wz_cb", "Well", "Sick")]] <- 12
  inputs[[id("wz_cc", "Well", "Sick", "age")]] <- -0.03
  inputs[[id("wz_cc", "Well", "Sick", "Smoker")]] <- 0.5
  inputs[[id("wz_hr", "B", "Well", "Sick")]] <- 0.7
  a <- .pex_wizard_answers(\(x) inputs[[x]])
  expect_equal(a$move_curves, data.frame(from = "Well", to = "Sick", dist = "weibull", a = 1.3,
                                         b = 12, c = NA_real_, d = NA_real_, cure = 0,
                                         mixture = TRUE, gamma = "", knots = ""))
  expect_equal(a$curve_coefs$coefficient, c(-0.03, 0.5))
  expect_equal(a$effects, data.frame(strategy = "B", from = "Well", to = "Sick", hr = 0.7))
  inputs$wz_type <- "markov"
  expect_null(.pex_wizard_answers(\(x) inputs[[x]])$move_curves)
})

test_that(".pex_wizard_answers reads a spline, more parameters and a cure fraction (L48)", {
  id <- .pex_wizard_id
  inputs <- list(wz_strategies = "A\nB", wz_states = "Well\nSick\nDead", wz_start = "Well",
                 wz_type = "des", wz_patients = 1000, wz_horizon = 10, wz_discount = 3,
                 wz_wtp = 1, wz_age = 60)
  inputs[[id("wz_cd", "Well", "Sick")]] <- "spline"
  inputs[[id("wz_ca", "Well", "Sick")]] <- "-2.5, 1.3,0.1"
  inputs[[id("wz_cb", "Well", "Sick")]] <- "-2 1 2.5"
  inputs[[id("wz_cf", "Well", "Sick")]] <- 0.2
  inputs[[id("wz_ck", "Well", "Sick")]] <- "non_mixture"
  inputs[[id("wz_cd", "Sick", "Dead")]] <- "gengamma"
  inputs[[id("wz_ca", "Sick", "Dead")]] <- "2"
  inputs[[id("wz_cb", "Sick", "Dead")]] <- 0.8
  inputs[[id("wz_c34", "Sick", "Dead")]] <- "-0.4"
  cv <- .pex_wizard_answers(\(x) inputs[[x]])$move_curves
  expect_identical(cv$gamma, c("-2.5, 1.3, 0.1", ""))
  expect_identical(cv$knots, c("-2, 1, 2.5", ""))
  expect_equal(cv$a, c(NA, 2))
  expect_equal(cv$c, c(NA, -0.4))
  expect_equal(cv$cure, c(0.2, 0))
  expect_identical(cv$mixture, c(FALSE, TRUE))
})

test_that(".pex_wizard_answers reads the years that effects and yearly costs last", {
  id <- .pex_wizard_id
  inputs <- list(wz_strategies = "A\nB\nC", wz_states = "Well\nDead", wz_start = "Well",
                 wz_other = FALSE, wz_horizon_kind = "lifetime", wz_discount = 3, wz_wtp = 1)
  inputs[[id("wz_mv", "Well", "Dead")]] <- 2
  inputs[[id("wz_ye", "A")]] <- 4
  inputs[[id("wz_ye", "B")]] <- 3
  inputs[[id("wz_ye", "C")]] <- NA
  inputs[[id("wz_yc", "A")]] <- 1
  inputs[[id("wz_yc", "C")]] <- "two"
  a <- .pex_wizard_answers(\(x) inputs[[x]])
  expect_equal(a$effect_years, c(B = 3))
  expect_equal(a$cost_years, c(A = 1, C = NaN))
  inputs[[id("wz_ye", "B")]] <- NULL
  expect_null(.pex_wizard_answers(\(x) inputs[[x]])$effect_years)
  t <- .pex_wizard_tidy(wizard_answers())
  expect_equal(c(length(t$effect_years), length(t$cost_years)), c(0L, 0L))
})

test_that(".pex_wizard_answers reads the years over which effects fade away", {
  id <- .pex_wizard_id
  inputs <- list(wz_strategies = "A\nB\nC", wz_states = "Well\nDead", wz_start = "Well",
                 wz_other = FALSE, wz_horizon_kind = "lifetime", wz_discount = 3, wz_wtp = 1)
  inputs[[id("wz_mv", "Well", "Dead")]] <- 2
  inputs[[id("wz_yf", "A")]] <- 4
  inputs[[id("wz_yf", "B")]] <- 3
  inputs[[id("wz_yf", "C")]] <- NA
  expect_equal(.pex_wizard_answers(\(x) inputs[[x]])$effect_fade, c(B = 3))
})

test_that("a number box of the dialogue has its question as its accessible name", {
  skip_if_not_installed("shiny")
  box <- as.character(.pex_wizard_number("wz_x", 5, "Of 100 people in Healthy"))
  expect_match(box, 'type="number"', fixed = TRUE)
  expect_match(box, 'id="wz_x"', fixed = TRUE)
  expect_match(box, 'value="5"', fixed = TRUE)
  expect_match(box, 'aria-label="Of 100 people in Healthy"', fixed = TRUE)
  expect_false(grepl("value=", as.character(.pex_wizard_number("wz_x", NULL, "Q")), fixed = TRUE))
})

test_that("steps 6 and 7 ask for one-off costs and drops where people arrive", {
  skip_if_not_installed("shiny")
  id <- .pex_wizard_id
  a <- .pex_wizard_tidy(wizard_answers())
  costs <- as.character(.pex_wizard_costs_ui(a, \(x) if (x == id("wz_ca", "Sick")) 3000))
  for (x in c(id("wz_c0", "No statin"), id("wz_c0", "Statin"), id("wz_ca", "Sick"),
              id("wz_ca", "Dead"))) {
    expect_match(costs, paste0('id="', x, '"'), fixed = TRUE, label = x)
  }
  expect_false(grepl(id("wz_ca", "Healthy"), costs, fixed = TRUE))
  expect_match(costs, "On dying (Dead)", fixed = TRUE)
  expect_match(costs, 'value="3000"', fixed = TRUE)
  qol <- as.character(.pex_wizard_utilities_ui(a, \(x) NULL))
  for (x in c(id("wz_d0", "No statin"), id("wz_w0", "Statin"), id("wz_da", "Sick"),
              id("wz_wa", "Sick"))) {
    expect_match(qol, paste0('id="', x, '"'), fixed = TRUE, label = x)
  }
  for (x in c(id("wz_da", "Healthy"), id("wz_da", "Dead"))) {
    expect_false(grepl(x, qol, fixed = TRUE), label = x)
  }
})

test_that("step 4 of a simulation asks for a place people wait for (L47, D398)", {
  skip_if_not_installed("shiny")
  html <- as.character(.pex_wizard_ui())
  for (x in c("wz_queue_state", "wz_queue_name", "wz_queue_units")) {
    expect_match(html, paste0('id="', x, '"'), fixed = TRUE, label = x)
  }
})

test_that("a curve fitted on the Fit page fills a move's boxes in years (L42)", {
  fit <- function(dist, unit, values, label = dist,
                  pars = .pex_wizard_curve_families[[dist]]$pars) {
    structure(list(curve = list(name = "x", distribution = dist, label = label, unit = unit,
                                clock = "time"),
                   parameters = data.frame(name = c(paste0("x_", pars), "x_age", "x_smoker"),
                                           value = values)),
              class = "pex_survival_fit")
  }
  id <- .pex_wizard_id
  t <- c(0.5, 2, 7)
  surv <- \(dist, t, a, b) {
    f <- get(paste0("surv_", dist))
    if (dist == "exponential") f(t, a) else f(t, a, b)
  }
  cases <- list(exponential = c(0.02, NA), weibull = c(1.4, 60), weibull_ph = c(0.8, 0.01),
                gompertz = c(0.004, 0.01), loglogistic = c(1.6, 40), lognormal = c(3.5, 0.9))
  for (dist in names(cases)) {
    v <- cases[[dist]]
    x <- fit(dist, "months", c(v[!is.na(v)], -0.02, 0.4))
    r <- .pex_wizard_fit_boxes(x, "Healthy", "Sick", 60, "Smoker")$values
    expect_identical(r[[id("wz_cd", "Healthy", "Sick")]], dist)
    b <- r[[id("wz_cb", "Healthy", "Sick")]]
    # The curve in years gives the fit's survival in months at the same times.
    expect_equal(surv(dist, t, r[[id("wz_ca", "Healthy", "Sick")]], if (is.numeric(b)) b),
                 surv(dist, 12 * t, v[1L], v[2L]), tolerance = 1e-12, label = dist)
    expect_identical(r[[id("wz_cc", "Healthy", "Sick", "age")]], -0.02)
    expect_identical(r[[id("wz_cc", "Healthy", "Sick", "Smoker")]], 0.4)
    expect_identical(r[[id("wz_mv", "Healthy", "Sick")]], "")
  }
  years <- .pex_wizard_fit_boxes(fit("weibull", "years", c(1.4, 5, -0.02, 0.4)), "Healthy", "Sick",
                                 60, "Smoker")
  expect_match(years$note, "name the fit healthy_sick on the Fit page", fixed = TRUE)
  relative <- fit("weibull", "years", c(1.4, 5, 0, 0))
  relative$curve$relative <- TRUE
  expect_match(.pex_wizard_fit_boxes(relative, "Healthy", "Sick", 60, "Smoker")$error,
               "The Fit page's curve is weibull, which the builder does not take")
  expect_match(.pex_wizard_fit_boxes(fit("weibull", "years", c(1.4, 5, -0.02, 0.4)), "Healthy",
                                     "Sick", 60, "Woman")$error,
               "The covariate smoker of the Fit page's curve is neither the age nor")
  expect_match(.pex_wizard_fit_boxes(NULL, "Healthy", "Sick", 60, "Smoker")$error,
               "Fit a curve on the Fit page")
})

test_that("the Fit page's other curves and cure models fill a move's boxes in years (L48)", {
  fit <- function(dist, pars, values, unit = "months", curve = list()) {
    structure(list(curve = modifyList(list(name = "x", distribution = dist, label = dist,
                                           unit = unit, clock = "time"), curve),
                   parameters = data.frame(name = paste0("x_", pars), value = values)),
              class = "pex_survival_fit")
  }
  id <- .pex_wizard_id
  t <- c(0.5, 2, 7)
  box <- \(r, prefix) r[[id(prefix, "Healthy", "Sick")]]
  more <- \(r) .pex_wizard_numbers(box(r, "wz_c34"))
  cases <- list(
    list("gamma", c("shape", "rate"), c(1.6, 0.03),
         \(r, t) surv_gamma(t, box(r, "wz_ca"), box(r, "wz_cb")), \(t) surv_gamma(t, 1.6, 0.03)),
    list("gengamma", c("mu", "sigma", "Q"), c(3.5, 0.8, 0.6),
         \(r, t) surv_gengamma(t, box(r, "wz_ca"), box(r, "wz_cb"), more(r)[1L]),
         \(t) surv_gengamma(t, 3.5, 0.8, 0.6)),
    list("genf", c("mu", "sigma", "Q", "P"), c(3.5, 0.8, 0.4, 1.2),
         \(r, t) surv_genf(t, box(r, "wz_ca"), box(r, "wz_cb"), more(r)[1L], more(r)[2L]),
         \(t) surv_genf(t, 3.5, 0.8, 0.4, 1.2)),
    list("polyweibull", c("shape1", "scale1", "shape2", "scale2"), c(0.7, 90, 2.5, 140),
         \(r, t) surv_polyweibull(t, box(r, "wz_ca"), box(r, "wz_cb"), more(r)[1L], more(r)[2L]),
         \(t) surv_polyweibull(t, 0.7, 90, 2.5, 140)))
  for (cs in cases) {
    r <- .pex_wizard_fit_boxes(fit(cs[[1L]], cs[[2L]], cs[[3L]]), "Healthy", "Sick", 60,
                               "Smoker")$values
    expect_identical(box(r, "wz_cd"), cs[[1L]])
    expect_equal(cs[[4L]](r, t), cs[[5L]](12 * t), tolerance = 1e-12, label = cs[[1L]])
  }
  # A spline's knots and gamma0 in years.
  sp <- fit("spline", paste0("gamma", 0:2), c(-4, 1.3, 0.05),
            curve = list(knots = c(-0.5, 2.5, 4.6)))
  r <- .pex_wizard_fit_boxes(sp, "Healthy", "Sick", 60, "Smoker")$values
  expect_equal(surv_spline(t, .pex_wizard_numbers(box(r, "wz_ca")),
                           .pex_wizard_numbers(box(r, "wz_cb"))),
               surv_spline(12 * t, c(-4, 1.3, 0.05), c(-0.5, 2.5, 4.6)), tolerance = 1e-12)
  # A cure model's share cured through its link, and its curve's covariates
  # named after the location parameter.
  for (link in c("logistic", "probit", "loglog")) {
    prefix <- c(logistic = "logit", probit = "probit", loglog = "loglog")[[link]]
    cm <- fit("weibull", c(paste0(prefix, "_theta"), "shape", "scale", "scale_age"),
              c(-1, 1.3, 60, -0.02), curve = list(cure = "non_mixture", link = link))
    r <- .pex_wizard_fit_boxes(cm, "Healthy", "Sick", 60, "Smoker")$values
    expect_equal(box(r, "wz_cf"), switch(link, logistic = plogis(-1), probit = pnorm(-1),
                                         loglog = exp(-exp(-1))), label = link)
    expect_identical(box(r, "wz_ck"), "non_mixture")
    expect_identical(r[[id("wz_cc", "Healthy", "Sick", "age")]], -0.02)
  }
  cc <- fit("weibull", c("logit_theta", "shape", "scale", "logit_theta_age"), c(-1, 1.3, 60, 0.1),
            curve = list(cure = "mixture", link = "logistic"))
  expect_match(.pex_wizard_fit_boxes(cc, "Healthy", "Sick", 60, "Smoker")$error,
               "covariates on its cure fraction")
})

test_that("Fill from the Fit page fills a move's boxes of step 4 (L42)", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  skip_if_not_installed("jsonlite")
  fake <- structure(list(curve = list(name = "x", distribution = "weibull", label = "Weibull",
                                      unit = "years", clock = "time"),
                         parameters = data.frame(name = c("x_shape", "x_scale", "x_age"),
                                                 value = c(1.4, 9, -0.02))),
                    class = "pex_survival_fit")
  server <- function(input, output, session) {
    .pex_wizard_server(input, output, session, \(...) NULL, fitted = \() fake)
  }
  shiny::testServer(server, {
    sent <- list()
    session$sendInputMessage <- function(inputId, message) sent[[inputId]] <<- message
    session$setInputs(wz_age = 60, wz_traits = "", wz_fill_move = "Healthy\tSick", wz_fill = 1)
    expect_identical(sent[[.pex_wizard_id("wz_cd", "Healthy", "Sick")]]$value, "weibull")
    expect_identical(sent[[.pex_wizard_id("wz_cb", "Healthy", "Sick")]]$value, 9)
    expect_identical(sent[[.pex_wizard_id("wz_cc", "Healthy", "Sick", "age")]]$value, -0.02)
    expect_identical(sent[[.pex_wizard_id("wz_mv", "Healthy", "Sick")]]$value, "")
  })
})

test_that("step 4 of a simulation asks for moves given by fitted curves (L42)", {
  skip_if_not_installed("shiny")
  id <- .pex_wizard_id
  a <- .pex_wizard_tidy(wizard_sim(age = 60, traits = "Smoker", trait_shares = c(Smoker = 30)))
  html <- as.character(.pex_wizard_moves_ui(a, \(x) if (x == id("wz_cd", "Healthy", "Sick"))
    "lognormal"))
  for (x in c(id("wz_cd", "Healthy", "Sick"), id("wz_ca", "Sick", "Dead"),
              id("wz_cb", "Healthy", "Dead"), id("wz_cc", "Healthy", "Sick", "age"),
              id("wz_cc", "Sick", "Dead", "Smoker"))) {
    expect_match(html, paste0('id="', x, '"'), fixed = TRUE, label = x)
  }
  expect_match(html, '<option value="lognormal" selected>', fixed = TRUE)
  markov <- as.character(.pex_wizard_moves_ui(.pex_wizard_tidy(wizard_answers()), \(x) NULL))
  expect_false(grepl("wz_cd", markov, fixed = TRUE))
})

test_that("step 4's fitted curves take more parameters and a cure fraction (L48)", {
  skip_if_not_installed("shiny")
  id <- .pex_wizard_id
  a <- .pex_wizard_tidy(wizard_sim(age = 60))
  html <- as.character(.pex_wizard_moves_ui(a, \(x) NULL))
  for (x in c(id("wz_c34", "Healthy", "Sick"), id("wz_cf", "Healthy", "Sick"),
              id("wz_ck", "Sick", "Dead"))) {
    expect_match(html, paste0('id="', x, '"'), fixed = TRUE, label = x)
  }
  expect_match(html, "spline, hazard scale (gammas; knots on log time)", fixed = TRUE)
  expect_match(html, "generalised F (mu, sigma; Q, P)", fixed = TRUE)
})

test_that("the dialogue asks for events in step 2 and for their numbers in steps 4 to 7", {
  skip_if_not_installed("shiny")
  id <- .pex_wizard_id
  has <- \(html, x) expect_match(html, paste0('id="', x, '"'), fixed = TRUE, label = x)
  expect_match(as.character(.pex_wizard_ui()), 'id="wz_events"', fixed = TRUE)
  a <- .pex_wizard_tidy(do.call(wizard_answers, with_events(events = c(wizard_events$events,
                                                                       "Trip"))))
  moves <- as.character(.pex_wizard_moves_ui(a, \(x) if (x == id("wz_ev", "Fall", "Sick")) 1))
  for (x in c(id("wz_ev", "Fall", "Healthy"), id("wz_ev", "Stay in hospital", "Sick"),
              id("wz_ev", "Trip", "Healthy"))) {
    has(moves, x)
  }
  expect_false(grepl(id("wz_ev", "Fall", "Dead"), moves, fixed = TRUE))
  expect_match(moves, 'value="1"', fixed = TRUE)
  effects <- as.character(.pex_wizard_effects_ui(a, \(x) NULL))
  has(effects, id("wz_rr", "Statin", "Fall"))
  has(effects, id("wz_hr", "Statin", "Healthy", "Sick"))
  for (x in c(id("wz_rr", "No statin", "Fall"), id("wz_rr", "Statin", "Trip"))) {
    expect_false(grepl(x, effects, fixed = TRUE), label = x)
  }
  costs <- as.character(.pex_wizard_costs_ui(a, \(x) NULL))
  has(costs, id("wz_ce", "Stay in hospital"))
  expect_match(costs, "At each Fall", fixed = TRUE)
  expect_false(grepl(id("wz_ce", "Trip"), costs, fixed = TRUE))
  qol <- as.character(.pex_wizard_utilities_ui(a, \(x) NULL))
  for (x in c(id("wz_de", "Fall"), id("wz_we", "Stay in hospital"))) has(qol, x)
  still <- .pex_wizard_tidy(do.call(wizard_answers, with_events(moves = NULL)))
  effects <- as.character(.pex_wizard_effects_ui(still, \(x) NULL))
  has(effects, id("wz_rr", "Statin", "Fall"))
  expect_false(grepl("wz_hr", effects, fixed = TRUE))
})

test_that("step 4 asks for the moves that differ in the first year, open when it has numbers", {
  skip_if_not_installed("shiny")
  id <- .pex_wizard_id
  html <- as.character(.pex_wizard_moves_ui(.pex_wizard_tidy(wizard_answers()), \(x) NULL))
  expect_match(html, "<details>", fixed = TRUE)
  expect_match(html, "Moves that differ in the first year in a state (optional)", fixed = TRUE)
  for (x in c(id("wz_fy", "Healthy", "Sick"), id("wz_fy", "Sick", "Healthy"),
              id("wz_fy", "Sick", "Dead"))) {
    expect_match(html, paste0('id="', x, '"'), fixed = TRUE, label = x)
  }
  expect_match(html, paste("Of 100 people who have just arrived in Sick, how many have died",
                           "(Dead) a year later?"), fixed = TRUE)
  expect_match(html, paste("Of 100 people who have just arrived in Healthy (or start there), how",
                           "many are in Sick a year later?"), fixed = TRUE)
  a <- .pex_wizard_tidy(wizard_answers(first_year = data.frame(from = "Sick", to = "Healthy",
                                                               number = 5)))
  html <- as.character(.pex_wizard_moves_ui(a, \(x) if (x == id("wz_fy", "Sick", "Healthy")) 5))
  expect_match(html, "<details open>", fixed = TRUE)
  expect_match(html, 'value="5"', fixed = TRUE)
  effects <- as.character(.pex_wizard_effects_ui(a, \(x) NULL))
  expect_match(effects, id("wz_hr", "Statin", "Sick", "Healthy"), fixed = TRUE)
})

test_that("the dialogue asks for characteristics in step 3 and for their numbers in step 5", {
  skip_if_not_installed("shiny")
  id <- .pex_wizard_id
  has <- \(html, x) expect_match(html, paste0('id="', x, '"'), fixed = TRUE, label = x)
  ui <- as.character(.pex_wizard_ui())
  has(ui, "wz_traits")
  expect_match(ui, "5. What changes the risks", fixed = TRUE)
  a <- .pex_wizard_tidy(with_traits(
    age = 60, other_death = 1, events = "Fall",
    event_rates = data.frame(event = "Fall", state = "Sick", rate = 1)))
  html <- as.character(.pex_wizard_effects_ui(a, \(x) if (x == id("wz_ts", "Woman")) 50))
  for (x in c(id("wz_hr", "Statin", "Healthy", "Sick"), id("wz_ts", "Woman"),
              id("wz_ts", "Smoker"), id("wz_th", "Woman", "Healthy", "Dead"),
              id("wz_th", "Smoker", "Sick", "Dead"), id("wz_to", "Woman"),
              id("wz_tr", "Smoker", "Fall"))) {
    has(html, x)
  }
  expect_match(html, 'value="50"', fixed = TRUE)
  expect_match(html, "Of 100 people at the start, how many have the characteristic Woman?",
               fixed = TRUE)
  expect_match(html, paste("Hazard ratio of death from other causes for people with the",
                           "characteristic Smoker"), fixed = TRUE)
  one <- .pex_wizard_tidy(with_traits(strategies = "No statin", effects = NULL,
                                      strategy_costs = NULL))
  html <- as.character(.pex_wizard_effects_ui(one, \(x) NULL))
  expect_match(html, "There is only one strategy, so there is nothing to compare.", fixed = TRUE)
  expect_false(grepl("choose Next", html, fixed = TRUE))
  has(html, id("wz_ts", "Smoker"))
  expect_false(grepl("wz_to", html, fixed = TRUE))
  html <- as.character(.pex_wizard_effects_ui(.pex_wizard_tidy(wizard_sim()), \(x) NULL))
  expect_false(grepl("wz_ts", html, fixed = TRUE))
})

test_that("step 5 asks whether people gain each characteristic, by year or at an event (L47)", {
  skip_if_not_installed("shiny")
  id <- .pex_wizard_id
  a <- .pex_wizard_tidy(with_traits(events = "Fall",
                                    event_rates = data.frame(event = "Fall", state = "Sick",
                                                             rate = 1)))
  html <- as.character(.pex_wizard_effects_ui(a, \(x) if (x == id("wz_tge", "Woman")) "Fall"))
  for (x in c(id("wz_tg", "Woman"), id("wz_tg", "Smoker"), id("wz_tge", "Smoker"))) {
    expect_match(html, paste0('id="', x, '"'), fixed = TRUE, label = x)
  }
  expect_match(html, "Of 100 people without the characteristic Smoker, how many gain it in a year?",
               fixed = TRUE)
  expect_match(html, '<option value="Fall" selected>Each Fall</option>', fixed = TRUE)
  html <- as.character(.pex_wizard_effects_ui(.pex_wizard_tidy(with_traits()), \(x) NULL))
  expect_false(grepl("wz_tge", html, fixed = TRUE))
})

test_that("steps 5 and 6 ask for how many years effects and yearly costs last", {
  skip_if_not_installed("shiny")
  id <- .pex_wizard_id
  has <- \(html, x) expect_match(html, paste0('id="', x, '"'), fixed = TRUE, label = x)
  a <- .pex_wizard_tidy(wizard_answers(strategies = c("No statin", "Statin", "Diet")))
  effects <- as.character(.pex_wizard_effects_ui(a, \(x) if (x == id("wz_ye", "Statin")) 3))
  for (x in c(id("wz_ye", "Statin"), id("wz_ye", "Diet"))) has(effects, x)
  expect_false(grepl(id("wz_ye", "No statin"), effects, fixed = TRUE))
  expect_match(effects, 'value="3"', fixed = TRUE)
  expect_match(effects, "Years its effect lasts", fixed = TRUE)
  expect_match(effects, "after that, its people have the risks of the people of No statin",
               fixed = TRUE)
  expect_match(effects, 'aria-label="Years from the start that the effect of Diet lasts"',
               fixed = TRUE)
  has(effects, id("wz_yf", "Diet"))
  expect_match(effects, "Years it then takes to fade away", fixed = TRUE)
  expect_match(effects, paste0('aria-label="Years over which the effect of Diet fades away after ',
                               'it lasts in full"'), fixed = TRUE)
  costs <- as.character(.pex_wizard_costs_ui(a, \(x) NULL))
  for (s in c("No statin", "Statin", "Diet")) has(costs, id("wz_yc", s))
  expect_match(costs, "Years its yearly costs last", fixed = TRUE)
  expect_match(costs, 'aria-label="Years from the start that the yearly costs of Statin last"',
               fixed = TRUE)
  one <- .pex_wizard_tidy(wizard_answers(strategies = "No statin", effects = NULL,
                                         strategy_costs = NULL))
  expect_false(grepl("wz_ye", as.character(.pex_wizard_effects_ui(one, \(x) NULL)), fixed = TRUE))
  still <- .pex_wizard_tidy(wizard_answers(moves = NULL))
  expect_false(grepl("wz_ye", as.character(.pex_wizard_effects_ui(still, \(x) NULL)),
                     fixed = TRUE))
})

test_that("the Start page offers the dialogue, and its guided note names it", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  expect_match(as.character(.pex_ui()), 'id="wz_open"', fixed = TRUE)
  expect_true(any(grepl("Build a model step by step", .pex_guided_text$start, fixed = TRUE)))
  ui <- as.character(.pex_wizard_ui())
  for (id in c("wz_step", "wz_name", "wz_strategies", "wz_shape", "wz_states", "wz_start",
               "wz_age", "wz_other", "wz_other_death", "wz_horizon_kind", "wz_horizon",
               "wz_cycle", "wz_currency", "wz_discount", "wz_wtp", "wz_back", "wz_next",
               "wz_create")) {
    expect_match(ui, paste0('id="', id, '"'), fixed = TRUE, label = id)
  }
})

test_that("the dialogue asks how the model follows the people", {
  skip_if_not_installed("shiny")
  expect_true(any(grepl("patient-level simulation", .pex_guided_text$start, fixed = TRUE)))
  ui <- as.character(.pex_wizard_ui())
  for (id in c("wz_type", "wz_age_sd", "wz_patients")) {
    expect_match(ui, paste0('id="', id, '"'), fixed = TRUE, label = id)
  }
  expect_match(ui, 'value="des"', fixed = TRUE)
  expect_false(grepl("does not run", ui, fixed = TRUE))
  old <- options(pexeasy.web = TRUE)
  on.exit(options(old))
  expect_match(as.character(.pex_wizard_ui()), "does not run", fixed = TRUE)
})

test_that("server builds a model step by step and opens it", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  id <- .pex_wizard_id
  shiny::testServer(.pex_server(pex_example("hiv")), {
    session$flushReact()
    session$setInputs(wz_open = 1)
    expect_equal(wizard$step(), 1L)
    session$setInputs(wz_name = "Statin", wz_strategies = "", wz_next = 1)
    expect_match(wizard$error(), "^Step 1")
    expect_equal(wizard$step(), 1L)
    session$setInputs(wz_strategies = "No statin\nStatin", wz_next = 2)
    expect_null(wizard$error())
    expect_equal(wizard$step(), 2L)
    session$setInputs(wz_states = "Healthy\nSick\nDead", wz_start = "Healthy", wz_next = 3)
    session$setInputs(wz_age = 60, wz_other = FALSE, wz_horizon_kind = "years", wz_horizon = 10,
                      wz_cycle = "year", wz_next = 4)
    expect_equal(wizard$step(), 4L)
    boxes <- list(10, 2, 20, 0.5, 100, 2000, 50, 50, 0.9, 0.6)
    names(boxes) <- c(id("wz_mv", "Healthy", "Sick"), id("wz_mv", "Healthy", "Dead"),
                      id("wz_mv", "Sick", "Dead"), id("wz_hr", "Statin", "Healthy", "Sick"),
                      id("wz_c", "Healthy"), id("wz_c", "Sick"), id("wz_sc", "Statin", "Healthy"),
                      id("wz_sc", "Statin", "Sick"), id("wz_u", "Healthy"), id("wz_u", "Sick"))
    do.call(session$setInputs, boxes)
    session$setInputs(wz_next = 5)
    session$setInputs(wz_next = 6)
    session$setInputs(wz_currency = "EUR", wz_discount = 3, wz_next = 7)
    expect_equal(wizard$step(), 7L)
    session$setInputs(wz_back = 1)
    expect_equal(wizard$step(), 6L)
    session$setInputs(wz_next = 8)
    session$setInputs(wz_wtp = 30000, wz_next = 9)
    expect_equal(wizard$step(), 8L)
    expect_length(wizard$review()$facts, 2L)
    expect_equal(model()$name, pex_example("hiv")$name)
    session$setInputs(wz_create = 1)
    expected <- .pex_wizard_model(wizard_answers(age = 60))
    expect_equal(model()$name, "Statin")
    expect_equal(model()$transitions, expected$transitions)
    expect_equal(model()$parameters, expected$parameters)
  })
})

test_that("server builds a simulation step by step and opens it", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  id <- .pex_wizard_id
  shiny::testServer(.pex_server(pex_example("hiv")), {
    session$flushReact()
    session$setInputs(wz_open = 1)
    session$setInputs(wz_name = "Statin", wz_strategies = "No statin\nStatin", wz_next = 1)
    session$setInputs(wz_states = "Healthy\nSick\nDead", wz_start = "Healthy", wz_next = 2)
    session$setInputs(wz_type = "des", wz_age = 60, wz_age_sd = 10, wz_patients = 0,
                      wz_other = FALSE, wz_horizon_kind = "years", wz_horizon = 10, wz_next = 3)
    expect_match(wizard$error(), "^Step 3")
    session$setInputs(wz_patients = 200, wz_next = 4)
    expect_equal(wizard$step(), 4L)
    boxes <- list(10, 2, 20, 0.5, 100, 2000, 50, 50, 0.9, 0.6)
    names(boxes) <- c(id("wz_mv", "Healthy", "Sick"), id("wz_mv", "Healthy", "Dead"),
                      id("wz_mv", "Sick", "Dead"), id("wz_hr", "Statin", "Healthy", "Sick"),
                      id("wz_c", "Healthy"), id("wz_c", "Sick"), id("wz_sc", "Statin", "Healthy"),
                      id("wz_sc", "Statin", "Sick"), id("wz_u", "Healthy"), id("wz_u", "Sick"))
    do.call(session$setInputs, boxes)
    session$setInputs(wz_next = 5)
    session$setInputs(wz_next = 6)
    session$setInputs(wz_currency = "EUR", wz_discount = 3, wz_next = 7)
    session$setInputs(wz_wtp = 30000, wz_next = 8)
    expect_equal(wizard$step(), 8L)
    expect_length(wizard$review()$facts, 2L)
    session$setInputs(wz_create = 1)
    expected <- .pex_wizard_model(wizard_sim(age = 60, age_sd = 10, patients = 200))
    expect_equal(model()$type, "des")
    expect_equal(model()$reactions, expected$reactions)
    expect_equal(model()$parameters, expected$parameters)
  })
})

test_that("server builds a model with events step by step", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  id <- .pex_wizard_id
  shiny::testServer(.pex_server(pex_example("hiv")), {
    session$flushReact()
    session$setInputs(wz_open = 1)
    session$setInputs(wz_name = "Statin", wz_strategies = "No statin\nStatin", wz_next = 1)
    session$setInputs(wz_states = "Healthy\nSick\nDead", wz_start = "Healthy",
                      wz_events = "Fall\nStay in hospital", wz_next = 2)
    session$setInputs(wz_other = FALSE, wz_horizon_kind = "years", wz_horizon = 10,
                      wz_cycle = "year", wz_next = 3)
    boxes <- list(10, 2, 20, 0.5, 1, 0.2)
    names(boxes) <- c(id("wz_mv", "Healthy", "Sick"), id("wz_mv", "Healthy", "Dead"),
                      id("wz_mv", "Sick", "Dead"), id("wz_ev", "Fall", "Healthy"),
                      id("wz_ev", "Fall", "Sick"), id("wz_ev", "Stay in hospital", "Sick"))
    do.call(session$setInputs, boxes)
    session$setInputs(wz_next = 4)
    expect_equal(wizard$step(), 5L)
    boxes <- list(0.5, 0.5, 100, 2000, 50, 50, 1000, 5000, 0.9, 0.6, 0.1, 4)
    names(boxes) <- c(id("wz_hr", "Statin", "Healthy", "Sick"), id("wz_rr", "Statin", "Fall"),
                      id("wz_c", "Healthy"), id("wz_c", "Sick"), id("wz_sc", "Statin", "Healthy"),
                      id("wz_sc", "Statin", "Sick"), id("wz_ce", "Fall"),
                      id("wz_ce", "Stay in hospital"), id("wz_u", "Healthy"), id("wz_u", "Sick"),
                      id("wz_de", "Fall"), id("wz_we", "Fall"))
    do.call(session$setInputs, boxes)
    session$setInputs(wz_next = 5)
    session$setInputs(wz_currency = "EUR", wz_discount = 3, wz_next = 6)
    session$setInputs(wz_wtp = 30000, wz_next = 7)
    expect_equal(wizard$step(), 8L)
    expect_match(wizard$review()$facts[1], "events per person: Fall", fixed = TRUE)
    session$setInputs(wz_create = 1)
    expected <- .pex_wizard_model(do.call(wizard_answers, wizard_events))
    expect_equal(model()$parameters, expected$parameters)
    expect_equal(model()$state_values, expected$state_values)
  })
})

test_that("the builder uses a country's life table itself for death from other causes", {
  lt <- list(country = "GBR", sex = "both", share = 0.5)
  m <- .pex_wizard_model(wizard_alive_dead(age = 60, other_death = 1, horizon = 20,
                                           life_table = lt))
  expect_identical(m$calculations$expression[m$calculations$name == "q_other"],
                   "rescale_prob(lookup(life_table, age), 1, cycle_length)")
  expect_false(any(c("p_other_death", "other_death_doubling") %in% m$parameters$name))
  expect_equal(nrow(m$tables), 101L)
  q <- pex_life_table("GBR", "both", 0.5, start_age = 60)$q[1:20]
  expect_equal(pex_run(m)$trace[[1]][1:21, "Alive"], cumprod(c(1, (1 - q) * 0.9)))
  s <- .pex_wizard_model(wizard_sim(age = 60, other_death = 1, horizon = 20, life_table = lt))
  draw <- s$items$expression[s$items$name == "time_other_death"]
  expect_match(draw, "^qpiecewise\\(runif\\(1\\), 0:100, c\\(")
  expect_match(draw, "from = age)", fixed = TRUE)
  expect_false("rate_other_death" %in% s$calculations$name)
  expect_identical(.pex_wizard_check(wizard_alive_dead(age = NA, other_death = 1,
                                                       life_table = lt), 3),
                   paste("Step 3. The life table is read from the age at the start: give the",
                         "age at the start."))
  lt$country <- ""
  expect_identical(.pex_wizard_check(wizard_alive_dead(age = 60, other_death = 1,
                                                       life_table = lt), 3),
                   "Step 3. Choose the country of the life table.")
})

test_that("the builder makes a partitioned survival model from curves read at two times", {
  S <- function(t, shape, scale) 100 * exp(-(t / scale)^shape)
  a <- wizard_answers(
    strategies = c("Standard care", "New drug"), states = c("Progression-free", "Progressed",
                                                            "Death"),
    start = "Progression-free", type = "psm", horizon = 20, cycle = "month", moves = NULL,
    effects = NULL, curve_years = c(1, 2),
    curves = data.frame(state = c("Progression-free", "Progressed"),
                        first = c(S(1, 1.25, 1.1), S(1, 1.15, 2.6)),
                        second = c(S(2, 1.25, 1.1), S(2, 1.15, 2.6))),
    curve_effects = data.frame(strategy = "New drug", state = c("Progression-free", "Progressed"),
                               hr = c(0.6, 0.75)),
    state_costs = c(`Progression-free` = 4800, Progressed = 14400), strategy_costs = NULL,
    utilities = c(`Progression-free` = 0.75, Progressed = 0.55))
  m <- .pex_wizard_model(a)
  expect_equal(m$type, "psm")
  expect_true("surv_weibull(time, shape_os, scale_os)^hr_new_drug_os" %in% m$curves$expression)
  expect_equal(pex_run(m)$by_state$ly_undisc,
               pex_run(pex_example("cancer_psm"))$by_state$ly_undisc, tolerance = 1e-6)
  # A long tail of overall survival, which falls below the general population's
  # risk of death from age 70.
  long <- modifyList(a, list(age = 70, horizon = 40))
  long$curves$first[2] <- S(1, 0.6, 8)
  long$curves$second[2] <- S(2, 0.6, 8)
  floor <- .pex_wizard_model(modifyList(long, list(life_table = list(country = "GBR",
                                                                     sex = "both",
                                                                     share = 0.5))))
  expect_identical(c(floor$settings$mortality_table, floor$settings$start_age),
                   c("life_table", "age_start"))
  expect_true(all(pex_run(floor)$summary$ly < pex_run(.pex_wizard_model(long))$summary$ly))
  a$curves$second <- NA
  expect_true("surv_weibull(time, 1, scale_os)" %in% .pex_wizard_model(a)$curves$expression)
  a$curves$first <- c(80, 70)
  expect_match(.pex_wizard_check(a, 4), "80 of 100 people are still alive in Progression-free")
  a$start <- "Progressed"
  expect_match(.pex_wizard_check(a, 3), "everyone starts in the first state")
})

test_that("the builder makes a decision tree from branches typed as lines", {
  a <- list(
    name = "Test", strategies = c("Usual care", "New test"), type = "decision_tree",
    branches = "Recovers\nRelapses\nDoes not recover\n  Admitted\n  At home",
    chances = data.frame(strategy = c("Usual care", "Usual care", "Usual care", "New test",
                                      "New test"),
                         node = c("Recovers", "Relapses", "Admitted", "Recovers", "Relapses"),
                         number = c(50, 40, 30, 60, 20)),
    start_costs = c(`New test` = 100), branch_costs = c(Relapses = 500, Admitted = 2000),
    leaf_qalys = c(Recovers = 0.9, Relapses = 0.6, Admitted = 0.5, `At home` = 0.7),
    currency = "GBP", wtp = 20000, ranges = 0.2)
  m <- .pex_wizard_model(a)
  expect_equal(m$type, "decision_tree")
  nv <- m$node_values[m$node_values$value == "probability", ]
  expect_true(all(nv$expression[nv$node %in% c("Does not recover", "At home")] == "C"))
  r <- pex_run(m)$summary
  expect_equal(r$cost, c(0.4 * 500 + 0.1 * 0.3 * 2000, 100 + 0.2 * 500))
  expect_equal(r$qaly, c(0.45 + 0.24 + 0.03 * 0.5 + 0.07 * 0.7, 0.54 + 0.12 + 0.2 * 0.7))
  p <- m$parameters
  expect_equal(sum(p$max[p$name %in% c("p_usual_care_recovers", "p_usual_care_relapses")]), 1)
  expect_equal(p$dist[p$name == "p_new_test_admitted"], "fixed")
  expect_no_error(pex_run_psa(m, n_sim = 50, seed = 1))
  expect_match(.pex_wizard_try(a)$facts[1L],
               "ends: Recovers 50%, Relapses 40%, Admitted 3%, At home 7%", fixed = TRUE)
  html <- as.character(.pex_wizard_moves_ui(.pex_wizard_tidy(a), \(x) NULL))
  expect_match(html, .pex_wizard_id("wz_tp", "New test", "Admitted"), fixed = TRUE)
  expect_no_match(html, .pex_wizard_id("wz_tp", "New test", "At home"), fixed = TRUE)
  inputs <- list(wz_strategies = "Usual care\nNew test", wz_structure = "tree",
                 wz_branches = a$branches)
  inputs[[.pex_wizard_id("wz_tp", "New test", "Recovers")]] <- 60
  got <- .pex_wizard_answers(\(x) inputs[[x]])
  expect_equal(got$type, "decision_tree")
  expect_equal(got$chances, data.frame(strategy = "New test", node = "Recovers", number = 60))
  a$branches <- "Recovers\nDoes not recover\n  Admitted"
  expect_match(.pex_wizard_check(a, 2), "Does not recover has only one branch after it")
})
