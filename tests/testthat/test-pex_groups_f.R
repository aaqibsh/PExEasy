household_model <- function(signal = TRUE) {
  m <- pex_example("ssd_sim")
  m$settings$patients <- 40L
  m$settings$constrained <- TRUE
  m$settings$group_item <- "household"
  m$items <- rbind(m$items[1:3, ],
                   data.frame(name = "household", description = "Household", level = "patient",
                              expression = "ceiling(patient / 2)", output = FALSE)[names(m$items)],
                   m$items[-(1:3), ])
  m$events <- rbind(m$events, data.frame(name = "bereaved", description = "A member died"))
  if (signal) {
    m$reactions <- rbind(m$reactions,
                         data.frame(event = "death", strategy = "", action = "signal",
                                    target = "bereaved", expression = "0", condition = ""),
                         data.frame(event = "bereaved", strategy = "", action = "set",
                                    target = "q_default", expression = "q_default * 0.9",
                                    condition = "group_count() == 0"))
  }
  m
}

test_that("a death signals the other member of each household once", {
  r <- pex_run(household_model())
  ev <- r$events
  expect_equal(ev$count[ev$event == "bereaved"], c(20, 20))
})

test_that("groups need a patient item, one clock and their functions in reactions", {
  m <- household_model()
  m$settings$constrained <- FALSE
  expect_match(paste(pex_validate(m)$message, collapse = " "), "share one clock")
  m <- household_model()
  m$items$level[m$items$name == "household"] <- "patient_strategy"
  expect_match(paste(pex_validate(m)$message, collapse = " "), "not an item of each patient")
  m <- household_model()
  m$settings$group_item <- NA_character_
  expect_match(paste(pex_validate(m)$message, collapse = " "), "set the item of the groups")
  m <- household_model()
  m$items$expression[m$items$name == "q_default"] <- "group_count()"
  expect_error(pex_run(m), "only be used in reactions to events")
})

test_that("the carers example shares the disease's course between strategies", {
  m <- pex_example("carers_sim")
  m$settings$patients <- 400L
  r <- pex_run(m)
  ev <- r$events
  for (e in c("severe", "death", "carer_lost")) {
    expect_equal(ev$count[ev$event == e & ev$strategy == "usual_care"],
                 ev$count[ev$event == e & ev$strategy == "support"])
  }
  expect_lt(ev$count[ev$event == "care_home" & ev$strategy == "support"],
            ev$count[ev$event == "care_home" & ev$strategy == "usual_care"])
})

test_that("members of a group who have not arrived yet get no signal", {
  m <- household_model()
  m$reactions <- m$reactions[m$reactions$event != "bereaved", ]
  m$settings$arrival <- "if (patient %% 2 == 0) 200 else 0"
  ev <- pex_run(m)$events
  expect_equal(ev$count[ev$event == "bereaved"], c(0, 0))
})
