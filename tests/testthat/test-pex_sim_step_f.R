small_sim <- function(id, n = 80L) {
  m <- pex_example(id)
  m$settings$patients <- n
  m
}
same_results <- function(a, b) {
  expect_identical(a$summary, b$summary)
  expect_identical(a$costs_by_category, b$costs_by_category)
  expect_identical(a$events, b$events)
  expect_identical(a$patients, b$patients)
}

test_that("a run in steps gives the results of pex_run() (items 254, 260)", {
  for (id in c("ssd_sim", "ssd_streams_sim", "clinic_sim")) {
    m <- small_sim(id)
    r0 <- pex_run(m)
    run <- pex_simulation_start(m)
    for (k in 1:5) pex_simulation_step(run, events = 23)
    same_results(r0, pex_simulation_finish(run))
  }
})

test_that("breakpoints stop at an event, a formula or both, and leave the results (M14)", {
  m <- small_sim("ssd_sim")
  r0 <- pex_run(m)
  run <- pex_simulation_start(m)
  pex_simulation_step(run, at = "death", when = "time < 5")
  expect_true(run$breakpoint)
  expect_identical(run$state$last$event, "death")
  expect_lt(run$state$last$time, 5)
  pex_simulation_step(run, when = "patient >= 7")
  expect_identical(run$state$last$patient, 7L)
  pex_simulation_step(run, at = c("sicker", "death"))
  expect_true(run$state$last$event %in% c("sicker", "death"))
  same_results(r0, pex_simulation_finish(run))
  never <- pex_simulation_start(m)
  pex_simulation_step(never, when = "time > 1e9")
  expect_false(never$breakpoint)
  expect_true(never$state$finished)
  run <- pex_simulation_start(m)
  expect_error(pex_simulation_step(run, at = "nope"), "has no event 'nope'")
  expect_error(pex_simulation_step(run, when = "system('ls')"), "'system' is not allowed")
  expect_error(pex_simulation_step(run, when = "nothing > 1"), "unknown name 'nothing'")
  expect_error(pex_simulation_step(run, when = c("time > 1", "time > 2")), "one formula")
})

test_that("a run saved part way and loaded goes on as it would have", {
  f <- tempfile(fileext = ".json")
  for (id in c("ssd_streams_sim", "beds_sim")) {
    m <- small_sim(id)
    r0 <- pex_run(m)
    for (stop_at in c(1, 40, 170)) {
      run <- pex_simulation_start(m)
      pex_simulation_step(run, events = stop_at)
      pex_simulation_save(run, f)
      same_results(r0, pex_simulation_finish(pex_simulation_load(f)))
    }
  }
})

test_that("a run with each event's own random numbers goes on as it would have (D397)", {
  f <- tempfile(fileext = ".json")
  for (id in c("thr_sim", "beds_sim")) {
    m <- small_sim(id, 40L)
    m$settings$event_streams <- TRUE
    r0 <- pex_run(m)
    run <- pex_simulation_start(m)
    for (k in 1:5) pex_simulation_step(run, events = 31)
    same_results(r0, pex_simulation_finish(run))
    for (stop_at in c(1, 57, 140)) {
      run <- pex_simulation_start(m)
      pex_simulation_step(run, events = stop_at)
      pex_simulation_save(run, f)
      same_results(r0, pex_simulation_finish(pex_simulation_load(f)))
    }
  }
})

test_that("steps leave the session's random numbers as they were", {
  set.seed(7)
  before <- .Random.seed
  run <- pex_simulation_start(small_sim("ssd_sim", 20L))
  pex_simulation_step(run, events = 10)
  expect_identical(.Random.seed, before)
})

test_that("until is for one clock and patient for one patient at a time", {
  m <- small_sim("ssd_sim", 30L)
  shared <- pex_simulation_start(m, clock = "shared")
  pex_simulation_step(shared, until = 2)
  st <- pex_simulation_state(shared)
  expect_lte(st$status$time, 2)
  expect_gt(st$next_events$time[1], 2)
  expect_error(pex_simulation_step(shared, patient = 3), "one patient at a time")
  one <- pex_simulation_start(m)
  pex_simulation_step(one, patient = 5)
  expect_equal(pex_simulation_state(one)$status$patient, 4)
  expect_error(pex_simulation_step(one, until = 2), "one clock")
  expect_error(pex_simulation_step(one, events = 0), "whole number")
})

test_that("a value changed as the run runs is a timed change of the model (item 258)", {
  m <- small_sim("ssd_sim", 60L)
  run <- pex_simulation_start(m, clock = "shared")
  pex_simulation_step(run, until = 3)
  t <- pex_simulation_state(run)$status$time
  pex_simulation_change(run, "cost.sicker", "cost.sicker * 0.5")
  changed <- pex_simulation_finish(run)
  m$timed_changes <- data.frame(time = t, input = "cost.sicker", value = "cost.sicker * 0.5")
  same_results(changed, pex_run(m))
})

test_that("a change's formula is tried when it is made", {
  run <- pex_simulation_start(small_sim("ssd_sim", 20L))
  pex_simulation_step(run, events = 2)
  expect_error(pex_simulation_change(run, "cost.sicker", "c(1, 2)"), "one finite number")
  expect_error(pex_simulation_change(run, "nope", "1"), "not a parameter or an item")
  expect_error(pex_simulation_change(run, "cost.sicker", "cost.sicker +"), "cannot be read")
})

test_that("changes at set times: a parameter changed at 0 is the parameter edited", {
  m <- small_sim("ssd_sim", 60L)
  a <- m
  a$parameters$value[a$parameters$name == "cost.sick"] <- 4321
  b <- m
  b$timed_changes <- data.frame(time = 0, input = "cost.sick", value = "4321")
  same_results(pex_run(a), pex_run(b))
  c <- m
  c$timed_changes <- data.frame(time = 1000, input = "cost.sick", value = "0")
  same_results(pex_run(m), pex_run(c))
})

test_that("changes at set times are checked", {
  m <- small_sim("ssd_sim", 20L)
  m$timed_changes <- data.frame(time = c(-1, 2), input = c("cost.sick", "nope"),
                                value = c("1", "1"))
  ch <- pex_validate(m)
  expect_true(any(grepl("number of 0 or more", ch$message)))
  expect_true(any(grepl("not a parameter or an item", ch$message)))
  h <- pex_example("hiv")
  h$timed_changes <- data.frame(time = 1, input = "cost_zido", value = "1")
  expect_true(any(grepl("patient-level simulations", pex_validate(h)$message)))
})

test_that("a saved run is plain data and a damaged file is refused", {
  f <- tempfile(fileext = ".json")
  run <- pex_simulation_start(small_sim("ssd_sim", 10L))
  pex_simulation_step(run, events = 5)
  pex_simulation_save(run, f)
  text <- readLines(f, warn = FALSE)
  # No R function or environment, the model's section of functions (text
  # formulas, item 99; in the saved run, the model is JSON within JSON) aside.
  expect_false(any(grepl("function|environment", gsub("functions\\\\?\":", "", text))))
  writeLines(sub("\"format\":\"PExEasy simulation run 1\"", "\"format\":\"other\"", text), f)
  expect_error(pex_simulation_load(f), "not a saved simulation run")
  expect_error(.pex_plain_decode(list(t = "x"), "f"), "damaged")
  expect_error(.pex_plain_decode(list(t = "L", v = list(), a = list(class = list(t = "c",
                                                                              v = "foo"))),
                                 "f"), "damaged")
  expect_identical(.pex_plain_decode(.pex_plain_encode(c(a = 1.5, b = NA, c = Inf)), "f"),
                   c(a = 1.5, b = NA, c = Inf))
})

test_that("a start before the arrival is refused, and breakpoints see the time since it (D417)", {
  m <- pex_model(
    type = "des", strategies = c("A", "B"),
    settings = pex_settings(patients = 2, simulation_seed = 5, arrival = "5"),
    items = data.frame(name = c("cc", "q", "seen"), level = "patient_strategy",
                       expression = c("0", "1", "-1"), output = c(FALSE, FALSE, TRUE)),
    events = data.frame(name = c("st", "visit", "death")),
    outcomes = data.frame(variable = c("cc", "q"), kind = c("cost", "qaly"),
                          accrual = c("ongoing", "ongoing")),
    reactions = data.frame(event = c("", "", "", "visit", "death"),
                           action = c("schedule", "schedule", "schedule", "set", "end"),
                           target = c("st", "visit", "death", "seen", ""),
                           expression = c("0", "0.5", "10", "time", "")))
  run <- pex_simulation_start(m)
  pex_simulation_step(run, at = "visit", when = "time < 1")
  expect_identical(run$state$last$event, "visit")
  m$reactions$expression[1] <- "-1"
  expect_error(pex_run(m), "before the patient's arrival")
})
