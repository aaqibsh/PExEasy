# The examples of patient-level simulations ------------------------------------

# Example -------------------------------------------------------------------------

# WARDEN's example_ssd (the vignette "Example for a Sick-Sicker-Dead model"):
# its inputs, its one-way ranges, the PSA distributions of its pick_psa()
# choices and its scenarios. Its second scenario lists nine values for
# eight parameters; the eighth, log(0.1), is left out, so the hazard ratio
# of that scenario is 0.9 as its one-way maximum.
.pex_example_ssd_sim <- function() {
  pv <- c(util.sick = 0.8, util.sicker = 0.5, cost.sick = 3000, cost.sicker = 7000,
          cost.int = 1000, coef_noint = log(0.2), coef_death = log(0.05), HR_int = 0.7)
  pex_model(
    type = "des",
    name = "Sick-Sicker-Dead simulation",
    description = paste(
      "A discrete event simulation of a Sick-Sicker-Dead model: patients start sick and",
      "may become sicker, which shortens their remaining life by 20%; the intervention",
      "lowers the hazard of becoming sicker and costs 1,000 a year. We took this example",
      "from the WARDEN package (Sanchez Alvarez et al.), whose vignette \"Example for a",
      "Sick-Sicker-Dead model\" builds it, with thanks to its authors; PExEasy reproduces",
      "the vignette's results exactly (see the validation article)."),
    settings = pex_settings(discount_costs = 0.035, discount_effects = 0.035,
                            comparator = "noint", patients = 1000L),
    strategies = data.frame(name = c("int", "noint"),
                            description = c("Intervention", "No intervention")),
    parameters = data.frame(
      name = names(pv),
      description = c("Utility while sick", "Utility while sicker",
                      "Cost per year while sick", "Cost per year while sicker",
                      "Cost per year of the intervention",
                      "Log of the rate of becoming sicker", "Log of the rate of death",
                      "Hazard ratio of becoming sicker with the intervention"),
      value = unname(pv),
      dist = c("normal", "beta", "gamma", "gamma", "gamma", "normal", "normal", "lognormal"),
      se = c(0.16, 0.1, 600, 1400, 200, abs(log(0.2) / 5), abs(log(0.05) / 5),
             abs(log(0.7) / 5)),
      dsa_low = c(0.6, 0.3, 1000, 5000, 800, log(0.1), log(0.1), 0.5),
      dsa_high = c(0.9, 0.7, 5000, 9000, 2000, log(0.4), log(0.03), 0.9)),
    items = data.frame(
      name = c("random_seed_sicker_i", "random_seed_death_i", "time_death", "fl.sick",
               "q_default", "c_default"),
      description = c("Seed of each patient's time to becoming sicker",
                      "Each patient's chance of dying", "Each patient's time to death",
                      "Sick (1) or sicker (0)", "Utility", "Cost per year"),
      level = c("run", "run", "patient", "patient_strategy", "patient_strategy",
                "patient_strategy"),
      expression = c("sample.int(100000, patients, replace = FALSE)", "runif(patients)",
                     "qexp(random_seed_death_i[patient], exp(coef_death))", "1",
                     "util.sick", "cost.sick + if (strategy == \"int\") cost.int else 0")),
    events = data.frame(name = c("sick", "sicker", "death"),
                        description = c("Start, sick", "Becomes sicker", "Death")),
    reactions = data.frame(
      event = c("", "", "", "sicker", "sicker", "sicker", "sicker", "death", "death",
                "death"),
      action = c("schedule", "schedule", "schedule", "set", "set", "set", "change_time",
                 "set", "set", "end"),
      target = c("sick", "sicker", "death", "q_default", "c_default", "fl.sick", "death",
                 "q_default", "c_default", ""),
      expression = c(
        "0",
        paste0("draw_tte(1, dist = \"exp\", coef1 = coef_noint, beta_tx = ",
               "ifelse(strategy == \"int\", HR_int, 1), seed = random_seed_sicker_i[patient])"),
        "time_death", "util.sicker", "cost.sicker + if (strategy == \"int\") cost.int else 0",
        "0", "max(time + (get_event(\"death\") - time) * 0.8, time)", "0", "0", "")),
    outcomes = data.frame(variable = c("q_default", "c_default"), kind = c("qaly", "cost"),
                          description = c("QALYs", "Costs")),
    scenarios = data.frame(
      scenario = rep(c("scenario_1", "scenario_2"), each = 8L),
      input = rep(names(pv), 2L),
      value = c(0.6, 0.3, 1000, 5000, 800, log(0.1), log(0.03), 0.5,
                0.9, 0.7, 5000, 9000, 2000, log(0.4), log(0.2), 0.9))
  )
}

# WARDEN's article "Example for a Markov Model", with each cycle counted
# backward as PExEasy corrected it (D45): one patient carries the trace of
# four states through 30 annual cycles. Its event `cycle` is named `annual`,
# as cycle is a reserved name. Each annual event sets the rewards of the cycle it ends, so
# they count backward, to the previous event; WARDEN's own article counts
# them forward, so its starting cohort counts twice and cycle 30 is left out
# (D45). The comparator pays cost_int. The PSA distributions are the
# article's, except that a value of 0 (util4, cost4) is fixed, as a beta or
# gamma distribution with mean 0 has none.
.pex_example_markov_sim <- function() {
  pv <- c(util1 = 0.9, util2 = 0.75, util3 = 0.6, util4 = 0, cost1 = 1000, cost2 = 3000,
          cost3 = 6000, cost4 = 0, cost_int = 1000, max_n_cycles = 30)
  utility <- "trace %*% c(util1, util2, util3, util4)"
  cost <- paste("if (strategy == \"noint\") trace %*% c(cost1 + cost_int, cost2 + cost_int,",
                "cost3 + cost_int, cost4) else trace %*% c(cost1, cost2, cost3, cost4)")
  matrix_of <- function(p) {
    paste0("matrix(c(", paste(p, collapse = ", "), "), nrow = 4, byrow = TRUE)")
  }
  transition <- paste0(
    "if (strategy == \"noint\") ",
    matrix_of(c(0.4, 0.3, 0.2, 0.1, 0.1, 0.4, 0.3, 0.2, 0.1, 0.1, 0.5, 0.3, 0, 0, 0, 1)),
    " else ",
    matrix_of(c(0.5, 0.3, 0.1, 0.1, 0.2, 0.4, 0.3, 0.1, 0.1, 0.2, 0.5, 0.2, 0, 0, 0, 1)))
  pex_model(
    type = "des",
    name = "A Markov model run as a simulation",
    description = paste(
      "A cohort Markov model run by the simulation engine: one patient carries the share",
      "of the cohort in each of four states (the trace) through 30 annual cycles, and",
      "the cost of the intervention is paid in the comparator. Each cycle's costs and",
      "QALYs are set by the event at the cycle's end, so they are counted backward, to",
      "the previous event (Count values that accrue over time, in 2. Settings, expert",
      "view). We took this example from the WARDEN package's article \"Example for a",
      "Markov Model\", with thanks to its authors; the article counts the values",
      "forward, from each event to the next, so its totals count the starting cohort",
      "twice and leave out the last cycle."),
    settings = pex_settings(discount_costs = 0.03, discount_effects = 0.03,
                            comparator = "noint", patients = 1L, accumulate = "backward"),
    strategies = data.frame(name = c("int", "noint"),
                            description = c("Intervention", "No intervention")),
    parameters = data.frame(
      name = names(pv),
      description = c(paste("Utility of state", 1:4), paste("Cost per year in state", 1:4),
                      "Cost per year of the intervention", "Number of cycles"),
      value = unname(pv),
      dist = c("beta", "beta", "beta", "fixed", "gamma", "gamma", "gamma", "fixed", "gamma",
               "fixed"),
      se = c(0.02, 0.02, 0.02, NA, 200, 600, 1200, NA, 200, NA)),
    items = data.frame(
      name = c("trace", "transition", "cycle_time", "q_default", "c_default"),
      description = c("Share of the cohort in each state", "Transition probabilities",
                      "Cycles so far", "Utility of the cohort", "Cost per year of the cohort"),
      level = "patient_strategy",
      expression = c("c(1, 0, 0, 0)", transition, "0", utility, cost)),
    events = data.frame(name = c("start", "annual"),
                        description = c("Start", "End of a cycle")),
    reactions = data.frame(
      event = c("", "", "start", rep("annual", 6L)),
      action = c("schedule", "schedule", "schedule", "set", "set", "set", "set", "end",
                 "schedule"),
      target = c("start", "annual", "annual", "q_default", "c_default", "cycle_time", "trace",
                 "", "annual"),
      expression = c("0", "1", "time + 1", utility, cost, "cycle_time + 1",
                     "trace %*% transition", "", "time + 1"),
      condition = c(rep("", 7L), "max_n_cycles == cycle_time", "max_n_cycles != cycle_time")),
    outcomes = data.frame(variable = c("q_default", "c_default"), kind = c("qaly", "cost"),
                          description = c("QALYs", "Costs"))
  )
}

# The model of WARDEN's article "Selecting inputs" (inputs_selector): its
# seven parameters with their base values, PSA distributions (only the first
# four vary, as its psa_indicators say), one-way ranges and scenarios, in a
# model of two years with a constant utility and cost.
.pex_example_ranges_sim <- function() {
  pv <- c(util.sick = 0.8, util.sicker = 0.5, cost.sick = 3000, cost.sicker = 7000,
          cost.int = 1000, coef_noint = log(0.2), HR_int = 0.8)
  low <- c(0.6, 0.3, 1000, 5000, 800, log(0.1), 0.5)
  high <- c(0.9, 0.7, 5000, 9000, 2000, log(0.4), 0.9)
  cost <- "cost.sick + if (strategy == \"int\") cost.int else 0"
  pex_model(
    type = "des",
    name = "One-way ranges and scenarios in a simulation",
    description = paste(
      "Seven parameters with base values, PSA distributions (the first four vary),",
      "one-way ranges and two scenarios, used by five patients who are sick for two",
      "years. Only the utility while sick and the costs while sick and of the",
      "intervention change the results. We took this example from the WARDEN package's",
      "article \"Selecting inputs\", with thanks to its authors; PExEasy reproduces its",
      "base case, one-way runs and scenarios exactly."),
    settings = pex_settings(discount_costs = 0.03, discount_effects = 0.03,
                            comparator = "noint", patients = 5L),
    strategies = data.frame(name = c("int", "noint"),
                            description = c("Intervention", "No intervention")),
    parameters = data.frame(
      name = names(pv),
      description = c("Utility while sick", "Utility while sicker", "Cost per year while sick",
                      "Cost per year while sicker", "Cost per year of the intervention",
                      "Log of the rate of becoming sicker",
                      "Hazard ratio of becoming sicker with the intervention"),
      value = unname(pv),
      dist = c("normal", "beta", "gamma", "gamma", "fixed", "fixed", "fixed"),
      se = c(0.16, 0.1, 600, 1400, NA, NA, NA),
      dsa_low = low, dsa_high = high),
    items = data.frame(name = c("q_default", "c_default"),
                       description = c("Utility", "Cost per year"), level = "patient_strategy",
                       expression = c("util.sick", cost)),
    events = data.frame(name = c("a1", "b1"), description = c("Start", "End, after two years")),
    reactions = data.frame(
      event = c("", "", "b1", "b1", "b1"),
      action = c("schedule", "schedule", "set", "set", "end"),
      target = c("a1", "b1", "q_default", "c_default", ""),
      expression = c("0", "2", "0", "0", "")),
    outcomes = data.frame(variable = c("q_default", "c_default"), kind = c("qaly", "cost"),
                          description = c("QALYs", "Costs")),
    scenarios = data.frame(scenario = rep(c("scenario_1", "scenario_2"), each = 7L),
                           input = rep(names(pv), 2L), value = c(low, high))
  )
}

# WARDEN's article "Example for a Resource Constrained Sick-Sicker-Dead
# model" (example_ssd_constrained) as its code writes it (D90): the patients
# of a strategy share 650 beds, asked for on becoming sicker and given back
# at death; a patient who finds no free bed joins the queue and dies sooner
# (the time to death is multiplied by 0.8), and the next patient in the
# queue becomes sicker again when a bed is freed. A shared counter counts
# the patients who became sick. The article's item had_to_queue is named
# queued, as had_to_queue() is a function; the values its reactions set
# without an input (acquired) or that its run inputs hold (beds_free,
# value_accum) are items of each patient in each strategy, which reactions
# can set; its times to death are a patient item that the start schedules.
# The parameters have the article's one-way ranges, PSA distributions and
# scenarios.
.pex_example_beds_sim <- function() {
  pv <- c(util.sick = 0.8, util.sicker = 0.5, cost.sick = 3000, cost.sicker = 7000,
          cost.int = 1000, coef_noint = log(0.2), HR_int = 0.8)
  low <- c(0.6, 0.3, 1000, 5000, 800, log(0.1), 0.5)
  high <- c(0.9, 0.7, 5000, 9000, 2000, log(0.4), 0.9)
  cost_sick <- "cost.sick + if (strategy == \"int\") cost.int else 0"
  cost_sicker <- "cost.sicker + if (strategy == \"int\") cost.int else 0"
  bed_state <- c("n_free(beds)", "utilization(beds)", "n_using(beds)")
  bed_items <- c("beds_free", "beds_util", "beds_n_using")
  pex_model(
    type = "des",
    name = "Shared beds: patients wait for a resource",
    description = paste(
      "A Sick-Sicker-Dead model whose patients share a resource: the patients of a",
      "strategy share 650 beds. A patient asks for a bed on becoming sicker and gives it",
      "back at death; a patient who finds no free bed joins the queue and dies sooner, and",
      "takes a bed when one is freed. The intervention lowers the hazard of becoming",
      "sicker and costs 1,000 a year. We took this example from the WARDEN package's",
      "article \"Example for a Resource Constrained Sick-Sicker-Dead model\", with thanks",
      "to its authors; PExEasy reproduces its results exactly."),
    settings = pex_settings(discount_costs = 0.035, discount_effects = 0.035,
                            comparator = "noint", patients = 1000L, constrained = TRUE),
    strategies = data.frame(name = c("int", "noint"),
                            description = c("Intervention", "No intervention")),
    parameters = data.frame(
      name = names(pv),
      description = c("Utility while sick", "Utility while sicker", "Cost per year while sick",
                      "Cost per year while sicker", "Cost per year of the intervention",
                      "Log of the rate of becoming sicker",
                      "Hazard ratio of becoming sicker with the intervention"),
      value = unname(pv),
      dist = c("normal", "beta", "gamma", "gamma", "gamma", "normal", "lognormal"),
      se = c(0.16, 0.1, 600, 1400, 200, abs(log(0.2)) / 5, abs(log(0.8)) / 5),
      dsa_low = low, dsa_high = high),
    resources = data.frame(
      name = c("beds", "shared_accumulator"),
      description = c("Beds of each strategy", "Patients who became sick"),
      kind = c("units", "shared"), expression = c("650", "0")),
    items = data.frame(
      name = c("random_seed_sicker_i", "time_death", "fl.sick", "q_default", "c_default",
               "queued", "time_in_queue", bed_items, "value_accum", "acquired"),
      description = c("Seed of each patient's time to becoming sicker", "Time to death",
                      "Sick (1) or sicker (0)", "Utility", "Cost per year",
                      "Queued for a bed (1) or not (0)", "Time spent in the queue",
                      "Free beds", "Share of beds in use", "Beds in use",
                      "Patients who became sick, so far", "Got a bed when asking"),
      level = c("run", "patient", rep("patient_strategy", 10L)),
      expression = c("sample.int(100000, patients, replace = FALSE)",
                     "max(0.0000001, rnorm(n = 1, mean = 12, sd = 3))", "1", "util.sick",
                     cost_sick, "0", "NA", "n_free(beds)", "0", "0",
                     "shared_value(shared_accumulator)", "FALSE"),
      output = c(rep(FALSE, 5L), TRUE, TRUE, TRUE, rep(FALSE, 4L))),
    events = data.frame(name = c("sick", "sicker", "death"),
                        description = c("Start, sick", "Becomes sicker", "Death")),
    reactions = data.frame(
      event = c("", "", "", rep("sick", 4L), rep("sicker", 9L), rep("death", 8L)),
      action = c(rep("schedule", 3L), rep("set", 4L), rep("set", 4L), "change_time",
                 rep("set", 5L), "release", rep("set", 5L), "end"),
      target = c("sick", "sicker", "death", "value_accum", bed_items, "acquired", bed_items,
                 "death", "queued", "q_default", "c_default", "fl.sick", "time_in_queue",
                 "beds", bed_items, "q_default", "c_default", ""),
      expression = c(
        "0",
        paste("draw_tte(1, dist = \"exp\", coef1 = coef_noint, beta_tx = ifelse(strategy ==",
              "\"int\", HR_int, 1), seed = random_seed_sicker_i[patient])"),
        "time_death",
        "shared_add(shared_accumulator, 1)", bed_state,
        "seize(beds)", bed_state, "max(time, get_event(\"death\") * 0.8)",
        "had_to_queue(beds)", "util.sicker", cost_sicker, "0",
        "queue_time(beds)", "sicker", bed_state, "0", "0", ""),
      condition = c(rep("", 11L), "!acquired", rep("", 12L))),
    outcomes = data.frame(variable = c("q_default", "c_default"), kind = c("qaly", "cost"),
                          description = c("QALYs", "Costs")),
    scenarios = data.frame(scenario = rep(c("scenario_1", "scenario_2"), each = 7L),
                           input = rep(names(pv), 2L), value = c(low, high))
  )
}

# WARDEN's article "Example for a Sick-Sicker-Dead model with random streams"
# (example_ssd_stream) as its code writes it: each patient's times come from
# two random streams, and a luck adjustment moves the time of death of some
# patients who become sicker. The parameters have the one-way ranges, PSA
# distributions (standard errors a tenth of the value) and scenarios of the
# article's sensitivity analysis.
.pex_example_ssd_streams_sim <- function() {
  pv <- c(util.sick = 0.8, util.sicker = 0.5, cost.sick = 3000, cost.sicker = 7000,
          cost.int = 1000, coef_noint = log(0.2), HR_int = 0.8)
  low <- c(0.6, 0.3, 1000, 5000, 800, log(0.1), 0.5)
  high <- c(0.9, 0.7, 5000, 9000, 2000, log(0.4), 0.9)
  cost <- "cost.sick + if (strategy == \"int\") cost.int else 0"
  luck <- "(common_luck + ifelse(strategy == \"noint\", 0.1, 0)) > 0.7"
  pex_model(
    type = "des",
    name = "Sick-Sicker-Dead with random number streams",
    description = paste(
      "A Sick-Sicker-Dead model with random number streams: each patient draws the time",
      "to becoming sicker and the time to death from streams of random numbers of their",
      "own. When a patient becomes sicker, a luck adjustment moves the time of death of",
      "some patients (more often without the intervention) to a curve with a shorter",
      "life, keeping their luck. We took this example from the WARDEN package's article",
      "\"Example for a Sick-Sicker-Dead model with random streams\", with thanks to its",
      "authors; PExEasy reproduces its results exactly."),
    settings = pex_settings(discount_costs = 0.035, discount_effects = 0.035,
                            comparator = "noint", patients = 1000L),
    strategies = data.frame(name = c("int", "noint"),
                            description = c("Intervention", "No intervention")),
    parameters = data.frame(
      name = names(pv),
      description = c("Utility while sick", "Utility while sicker", "Cost per year while sick",
                      "Cost per year while sicker", "Cost per year of the intervention",
                      "Log of the rate of becoming sicker",
                      "Hazard ratio of becoming sicker with the intervention"),
      value = unname(pv),
      dist = c("normal", "beta", "gamma", "gamma", "gamma", "normal", "lognormal"),
      se = c(0.08, 0.05, 300, 700, 100, abs(log(0.2) / 10), abs(log(0.8) / 10)),
      dsa_low = low, dsa_high = high),
    items = data.frame(
      name = c("rnd_stream_a", "rnd_stream_b", "common_luck", "fl.sick", "q_default",
               "c_default"),
      description = c("Random numbers of the time to becoming sicker",
                      "Random numbers of the time to death",
                      "Chance of a luck adjustment", "Sick (1) or sicker (0)", "Utility",
                      "Cost per year"),
      level = c(rep("patient", 5L), "patient_strategy"),
      expression = c("random_stream(100)", "random_stream(100)", "runif(1)", "1",
                     "util.sick", cost)),
    events = data.frame(name = c("sick", "sicker", "death"),
                        description = c("Start, sick", "Becomes sicker", "Death")),
    reactions = data.frame(
      event = c("", "", "", rep("sicker", 5L), rep("death", 3L)),
      action = c("schedule", "schedule", "schedule", "set", "set", "set", "set_random_n",
                 "change_time", "set", "set", "end"),
      target = c("sick", "sicker", "death", "q_default", "c_default", "fl.sick",
                 "rnd_stream_b", "death", "q_default", "c_default", ""),
      expression = c(
        "0",
        paste("qexp(draw_n(rnd_stream_a), exp(coef_noint + ifelse(strategy == \"int\",",
              "log(HR_int), 0)))"),
        "max(0.0000001, qnorm(draw_n(rnd_stream_b), mean = 12, sd = 3))",
        "util.sicker", "cost.sicker + if (strategy == \"int\") cost.int else 0", "0",
        paste("luck_adj(prevsurv = 1 - pnorm(q = time, 12, 3), cursurv = 1 - pnorm(q = time,",
              "8, 2), luck = random_n(rnd_stream_b), condq = FALSE)"),
        "max(time, qnorm(random_n(rnd_stream_b), mean = 8, sd = 2))", "0", "0", ""),
      condition = c(rep("", 6L), luck, luck, "", "", "")),
    outcomes = data.frame(variable = c("q_default", "c_default"), kind = c("qaly", "cost"),
                          description = c("QALYs", "Costs")),
    scenarios = data.frame(scenario = rep(c("scenario_1", "scenario_2"), each = 7L),
                           input = rep(names(pv), 2L), value = c(low, high))
  )
}

# WARDEN's article "Example in Early Breast Cancer" (example_eBC) as its code
# writes it. Its other_inp os.early and os.mbc are items that start at Inf,
# the value WARDEN gives one never assigned, and n_ae, assigned in reactions
# before any use, starts at 0. The event 2ndline_mbc is second_line_mbc, as
# a name starts with a letter. The utility's last else if has no else in
# the article; here the last case is the else, the same with flags of 0 or 1.
# With `uncertainty`, WARDEN's article "Structural and Parametric
# Uncertainty" (example_uncertainty): the same model, whose values are run
# items that a PSA draws in the article's order (utilities, costs, then the
# coefficients of the times to events), so that they use the same random
# numbers; the article draws coef16_psa but uses none of it.
.pex_example_ebc_sim <- function(uncertainty = FALSE) {
  util <- c(util.idfs.ontx = 0.75, util.idfs.offtx = 0.8, util.remission = 0.9,
            util.recurrence = 0.7, util.mbc.progression.mbc = 0.6, util.mbc.pps = 0.5)
  cost <- c(cost.idfs.tx = 40000, cost.recurrence = 5000, cost.mbc.tx = 3000,
            cost.tx.beva = 10000, cost.idfs.txnoint = 30000, cost.idfs = 10000,
            cost.mbc.progression.mbc = 20000, cost.mbc.pps = 30000, cost.2ndline = 20000,
            cost.ae = 1000)
  # The log-normal times' first coefficient (meanlog) for each time, their
  # second (log sdlog) and the factor that divides the times without the
  # intervention (beta_tx).
  coef1 <- if (uncertainty) {
    c(idfs = "coef11_psa", os = "coef12_psa", os_mbc = "coef13_psa", progression = "coef14_psa",
      early = "coef15_psa")
  } else {
    c(idfs = "2", os = "3", os_mbc = "0.8", progression = "0.5", early = "2.3")
  }
  coef2 <- if (uncertainty) "coef2_psa" else "log(0.2)"
  hr <- if (uncertainty) "hr_psa" else "1.2"
  tte <- function(time, noint = FALSE) {
    paste0("draw_tte(1, \"lnorm\", coef1 = ", coef1[[time]], ", coef2 = ", coef2,
           if (noint) paste0(", beta_tx = ", hr), ")")
  }
  q <- paste("if (fl.idfs == 1) util.idfs.ontx * fl.idfs.ontx + (1 - fl.idfs.ontx) *",
             "(1 - fl.idfs.ontx) else if (fl.idfs == 0 & fl.mbcs == 0) util.remission *",
             "fl.remission + fl.recurrence * util.recurrence else util.mbc.progression.mbc *",
             "fl.mbcs.progression.mbc + (1 - fl.mbcs.progression.mbc) * util.mbc.pps")
  c_mbc <- paste("cost.mbc.tx * fl.mbcs.ontx + cost.mbc.progression.mbc *",
                 "fl.mbcs.progression.mbc + cost.mbc.pps * (1 - fl.mbcs.progression.mbc) +",
                 "cost.2ndline * fl.mbcs_2ndline")
  c_idfs <- paste("if (strategy == \"noint\") cost.idfs.txnoint * fl.idfs.ontx + cost.idfs",
                  "else (cost.idfs.tx) * fl.idfs.ontx + cost.tx.beva * fl.tx.beva + cost.idfs")
  c_rec <- "cost.recurrence * fl.recurrence"
  n_ae <- "qpois(draw_n(rnd_stream_ae), lambda = 0.25 * (time - previous_time))"
  remission <- "fl.remission == 1"
  late <- "fl.remission == 1 && min(os.early, nat.os.s) > recurrence"
  early <- "fl.remission == 0"
  # One row of the reactions: event, strategy, action, target, formula,
  # condition.
  row <- function(event, strategy, action, target, expression = "", condition = "") {
    data.frame(event = event, strategy = strategy, action = action, target = target,
               expression = expression, condition = condition)
  }
  set_qc <- function(event, c_formula) {
    rbind(row(event, "", "set", "q_default", q), row(event, "", "set", "c_default", c_formula))
  }
  flags <- function(event, names, values) row(event, "", "set", names, values)
  ae_count <- function(event) {
    rbind(row(event, "", "set", "n_ae", n_ae),
          row(event, "", "schedule", "ae", "time + 0.0001", "n_ae > 0"),
          row(event, "", "set", "n_ae", "n_ae - 1", "n_ae > 0"))
  }
  start <- rbind(
    row("", "", "schedule", "start", "0"),
    row("", "int", "schedule", "idfs", tte("idfs")),
    row("", "noint", "schedule", "idfs", tte("idfs", TRUE)),
    row("", "int", "schedule", "ttot.early", paste0("min(", tte("idfs"), ", idfs)")),
    row("", "noint", "schedule", "ttot.early", paste0("min(", tte("idfs", TRUE), ", idfs)")),
    row("", "int", "schedule", "ttot.beva", tte("idfs")),
    row("", "int", "set", "os.early", tte("os")),
    row("", "noint", "set", "os.early", tte("os", TRUE)),
    row("", "", "schedule", "recurrence", paste("idfs +", tte("idfs")), remission),
    row("", "", "schedule", "remission", "idfs", remission),
    row("", "", "set", "os.mbc", paste(tte("os_mbc"), "+ idfs + recurrence"), late),
    row("", "", "schedule", "progression.mbc", paste(tte("progression"), "+ idfs + recurrence"),
        late),
    row("", "", "schedule", "ttot", paste(tte("progression"), "+ idfs + recurrence"), late),
    row("", "", "schedule", "start.early.mbc", tte("early"), early),
    row("", "", "schedule", "idfs", "ifelse(start.early.mbc < idfs, start.early.mbc, idfs)",
        early),
    row("", "", "schedule", "ttot.early",
        "min(ifelse(start.early.mbc < idfs, start.early.mbc, idfs), ttot.early)", early),
    row("", "", "set", "os.mbc", paste(tte("os_mbc"), "+ start.early.mbc"), early),
    row("", "", "schedule", "progression.mbc", paste(tte("progression"), "+ start.early.mbc"),
        early),
    row("", "", "schedule", "ttot", paste(tte("progression"), "+ start.early.mbc"), early),
    row("", "", "schedule", "os", "min(os.mbc, os.early, nat.os.s)"))
  reactions <- rbind(
    start,
    set_qc("ttot", c_mbc), flags("ttot", "fl.mbcs.ontx", "0"),
    set_qc("ttot.beva", c_mbc), flags("ttot.beva", "fl.tx.beva", "0"),
    set_qc("progression.mbc", c_mbc),
    flags("progression.mbc", c("fl.mbcs.progression.mbc", "fl.mbcs_2ndline"), c("0", "1")),
    row("progression.mbc", "", "schedule", "second_line_mbc",
        "time + qexp(draw_n(rnd_stream_mbc), 0.08) / 12"),
    set_qc("idfs", c_idfs), flags("idfs", "fl.idfs", "0"),
    set_qc("ttot.early", c_idfs), flags("ttot.early", c("fl.idfs.ontx", "fl.tx.beva"), "0"),
    ae_count("ttot.early"),
    set_qc("remission", c_rec), flags("remission", "fl.remission", "1"),
    set_qc("recurrence", c_rec),
    flags("recurrence", c("fl.recurrence", "fl.remission", "fl.mbcs", "fl.mbcs.progression.mbc"),
          c("1", "0", "1", "1")),
    set_qc("start.early.mbc", c_rec),
    flags("start.early.mbc", c("fl.mbcs", "fl.mbcs.progression.mbc"), "1"),
    set_qc("second_line_mbc", c_mbc), flags("second_line_mbc", "fl.mbcs_2ndline", "0"),
    ae_count("second_line_mbc"),
    row("ae", "", "schedule", "ae", "time", "n_ae > 0"),
    row("ae", "", "set", "n_ae", "n_ae - 1", "n_ae > 0"),
    set_qc("ae", c_mbc), flags("ae", "c_ae", "cost.ae"),
    row("ae", "", "change_time", "os", "max(get_event(\"os\") - 0.125, time + 0.0001)"),
    set_qc("os", c_mbc),
    flags("os", c("fl.tx.beva", "fl.mbcs.ontx", "fl.idfs", "fl.mbcs"), "0"),
    row("os", "", "end", ""))
  values <- data.frame(
    name = c(names(util), names(cost)),
    description = c(
      "Utility, disease-free on treatment", "Utility, disease-free off treatment",
      "Utility in remission", "Utility after a recurrence",
      "Utility, metastatic before progression", "Utility, metastatic after progression",
      "Cost per year of treatment, disease-free", "Cost per year after a recurrence",
      "Cost per year of treatment, metastatic", "Cost per year of the added treatment",
      "Cost per year of treatment without the intervention",
      "Cost per year, disease-free", "Cost per year, metastatic before progression",
      "Cost per year, metastatic after progression", "Cost per year, second line",
      "Cost of an adverse event"),
    value = unname(c(util, cost)))
  items <- data.frame(
    name = c("sex_pt", "nat.os.s", "fl.remission", "fl.idfs.ontx", "fl.idfs", "fl.mbcs.ontx",
               "fl.mbcs.progression.mbc", "fl.tx.beva", "fl.mbcs", "fl.mbcs_2ndline",
             "fl.recurrence", "q_default", "c_default", "c_ae", "rnd_stream_ae",
             "rnd_stream_mbc", "os.early", "os.mbc", "n_ae"),
    description = c("Sex", "Time to death from other causes, from age 50",
                    "In remission (1) or with an early metastasis (0)",
                    "On treatment, disease-free", "Disease-free",
                    "On treatment, metastatic", "Metastatic before progression",
                    "On the added treatment", "Metastatic", "On the second line",
                    "After a recurrence", "Utility", "Cost per year",
                    "Cost of an adverse event, once",
                    "Random numbers of the adverse events",
                    "Random numbers of the second line",
                    "Time to death, early disease", "Time to death, metastatic disease",
                    "Adverse events still to happen"),
    level = rep(c("patient", "patient_strategy"), c(3L, 16L)),
    expression = c(
      "ifelse(rbinom(1, 1, p = 0.01), \"male\", \"female\")",
      paste("rcond_gompertz(1, shape = if (sex_pt == \"male\") 0.102 else 0.115,",
            "rate = if (sex_pt == \"male\") 0.000016 else 0.0000041, lower_bound = 50)"),
      "rbinom(1, 1, 0.8)", "1", "1", "1", "1", "1", "0", "0", "0", q, c_idfs, "0",
      "random_stream(100)", "random_stream(100)", "Inf", "Inf", "0"),
    output = c(FALSE, TRUE, rep(FALSE, 14L), TRUE, TRUE, FALSE))
  if (uncertainty) {
    numbers <- function(x) paste0("c(", paste(x, collapse = ", "), ")")
    # The article's meanlog of each time, drawn from a normal in a PSA.
    meanlog <- c(coef11_psa = "2, 0.1", coef12_psa = "3, 0.1", coef13_psa = "0.8, 0.05",
                 coef14_psa = "0.5, 0.05", coef15_psa = "2.3, 0.1")
    draws <- data.frame(
      name = c("util_mean", "util_values", "cost_mean", "cost_values", values$name,
               names(meanlog), "coef16_psa", "coef2_psa", "hr_psa"),
      description = c(
        "Means of the six utilities below", paste(
          "The run's utilities: their means, or drawn together in a PSA (multivariate",
          "normal, standard error 0.02)"),
        "Means of the ten costs below", paste(
          "The run's costs: their means, or drawn in a PSA (gamma, standard error a fifth",
          "of the mean)"),
        values$description,
        "Meanlog of the disease-free time, of the treatment and of the time to a recurrence",
        "Meanlog of the time to death, early disease",
        "Meanlog of the time to death, metastatic disease",
        "Meanlog of the times to progression and to the end of treatment, metastatic",
        "Meanlog of the time to an early metastasis",
        "Log of the rate of the second line, drawn but not used (as in the article)",
        "Log sdlog of every time", "Factor that divides the times without the intervention"),
      level = "run",
      expression = c(
        numbers(util), "if (psa) mvrnorm(1, util_mean, diag(rep(0.02, 6)^2)) else util_mean",
        numbers(cost), "if (psa) rgamma_mse(1, cost_mean, cost_mean / 5) else cost_mean",
        paste0("util_values[", seq_along(util), "]"),
        paste0("cost_values[", seq_along(cost), "]"),
        paste0("ifelse(psa, rnorm(1, ", meanlog, "), ", sub(",.*", "", meanlog), ")"),
        "ifelse(psa, log(rnorm(1, 0.08, 0.005)), log(0.08))",
        "ifelse(psa, log(rnorm(1, 0.2, 0.01)), log(0.2))",
        "ifelse(psa, exp(rnorm(1, log(1.2), 0.05)), 1.2)"),
      output = FALSE)
    items <- rbind(draws, items)
  }
  pex_model(
    type = "des",
    name = if (uncertainty) {
      "Early breast cancer: repeated runs and PSA"
    } else {
      "Early breast cancer"
    },
    description = if (uncertainty) {
      paste(
        "The early breast cancer simulation of the example ebc_sim, oddities included,",
        "whose utilities, costs and coefficients of the times to events are items that draw",
        "their own values in a PSA: the six utilities together from a multivariate normal",
        "(standard error 0.02), the ten costs from gammas (standard error a fifth of the",
        "mean) and the coefficients from normals. Repeated runs of the base case show the",
        "Monte Carlo error of 50 to 1,000 patients, which the source calls structural",
        "uncertainty; its PSA has 20 samples. We took this example from the WARDEN",
        "package's article \"Structural and Parametric Uncertainty\", with thanks to its",
        "authors; PExEasy reproduces its runs, PSA, acceptability curves and EVPI exactly.")
    } else {
      paste(
        "Early breast cancer: patients start disease-free on treatment and go into",
        "remission, followed by a possible recurrence, or have an early metastasis;",
        "metastatic disease progresses to a second line of treatment, and each adverse",
        "event brings death forward by 1.5 months. We took this example from the WARDEN",
        "package's article \"Example in Early Breast Cancer\", with thanks to its authors;",
        "PExEasy reproduces its results exactly. As in the article's code, values are",
        "computed from flags before the flags change, the utility off treatment evaluates",
        "to 1, and the times after a recurrence count the disease-free time twice.")
    },
    settings = pex_settings(discount_costs = 0.03, discount_effects = 0.03,
                            comparator = "noint", patients = if (uncertainty) 1000L else 2000L),
    analysis_settings = if (uncertainty) {
      pex_analysis_settings(psa_samples = 20, wtp_max = 150000)
    } else {
      pex_analysis_settings()
    },
    strategies = data.frame(name = c("int", "noint"),
                            description = c("Intervention", "No intervention")),
    parameters = if (!uncertainty) {
      cbind(values, dist = rep(c("normal", "gamma"), c(length(util), length(cost))),
            se = unname(c(rep(0.02, length(util)), cost / 5)))
    },
    items = items,
    events = data.frame(
      name = c("start", "ttot", "ttot.beva", "progression.mbc", "os", "idfs", "ttot.early",
               "remission", "recurrence", "start.early.mbc", "ae", "second_line_mbc"),
      description = c("Start", "End of treatment, metastatic", "End of the added treatment",
                      "Progression, metastatic", "Death", "End of the disease-free time",
                      "End of treatment, disease-free", "Remission", "Recurrence",
                      "Early metastasis", "Adverse event", "Start of the second line")),
    reactions = reactions,
    outcomes = data.frame(variable = c("q_default", "c_default", "c_ae"),
                          kind = c("qaly", "cost", "cost"),
                          accrual = c("ongoing", "ongoing", "instant"),
                          description = c("QALYs", "Costs per year", "Costs of adverse events"))
  )
}

# WARDEN's article "How to Avoid Using Cycles to Speed Up Model"
# (example_avoiding_cycles) as its code writes it: the model with a yearly
# event (`cycles = TRUE`, the event `cycle` named `annual`, a reserved name)
# or the one without it. The article gives each strategy its own `bs_rate`;
# here that is the item `arm_rate`, and its function of time `bs_rate_f()`
# is written out where it is used. Items its reactions assign first start at
# 0.
.pex_example_cycles_sim <- function(cycles) {
  age_utility <- function(t) paste0("u_bs * u_age[min(100, floor(", t, " + bs_age))]")
  row <- function(event, action, target, expression = "", condition = "") {
    data.frame(event = event, strategy = "", action = action, target = target,
               expression = expression, condition = condition)
  }
  if (cycles) {
    working <- c("cost_trt_ins", "arm_rate", "new_rate", "old_rate", "prev_surv", "cur_surv",
                 "ttdeath", "q_default", "cost_trt")
    working_desc <- c("Yearly cost of treatment", "Rate of death of the strategy",
                      "Rate of death this year", "Rate of death last year",
                      "Survival at the start of last year", "Survival now",
                      "Time to death", "Utility", "Cost of treatment, at each event")
    working_expr <- c("ifelse(strategy == \"int\", 1000, 500)",
                      "bs_rate - ifelse(strategy == \"int\", trt_eff, 0)", rep("0", 7L))
    events <- c("start", "annual", "death")
    reactions <- rbind(
      row("", "schedule", "start", "0"),
      row("", "schedule", "annual", "1"),
      row("", "schedule", "death", "qcond_exp(luck, rate = arm_rate)"),
      row("start", "set", "new_rate", "arm_rate"),
      row("start", "set", "q_default", age_utility("time")),
      row("start", "set", "cost_trt", "cost_trt_ins"),
      row("annual", "schedule", "annual", "time + 1"),
      row("annual", "set", "q_default", age_utility("time")),
      row("annual", "set", "cost_trt", "cost_trt_ins", "time < 5"),
      row("annual", "set", "old_rate", "new_rate"),
      row("annual", "set", "new_rate", "arm_rate + time_cov * floor(time)"),
      row("annual", "set", "prev_surv", "1 - pexp(time - 1, old_rate)"),
      row("annual", "set", "cur_surv", "1 - pexp(time, old_rate)"),
      row("annual", "set", "luck",
          "luck_adj(prevsurv = prev_surv, cursurv = cur_surv, luck = luck, condq = TRUE)"),
      row("annual", "set", "ttdeath", "qcond_exp(luck, rate = new_rate) + time"),
      row("annual", "change_time", "death", "max(time, ttdeath)"),
      row("death", "end", ""))
    accrual <- "instant"
    cycle_items <- NULL
  } else {
    working <- c("cost_trt", "arm_rate", "new_rate", "adj_factor", "q_default")
    working_desc <- c("Yearly cost of treatment, for 5 years", "Rate of death of the strategy",
                      "Rate of death at the start",
                      "Utility weight by age, averaged with the discounting's weights",
                      "Utility")
    working_expr <- c("ifelse(strategy == \"int\", 1000, 500)",
                      "bs_rate - ifelse(strategy == \"int\", trt_eff, 0)", rep("0", 3L))
    events <- c("start", "death")
    reactions <- rbind(
      row("", "schedule", "start", "0"),
      row("", "schedule", "death",
          "qtimecov(luck, arm_rate + time_cov * floor(at), dist = \"exp\", dt = 1)"),
      row("start", "set", "new_rate", "arm_rate"),
      row("start", "set", "adj_factor",
          paste("adj_val(time, next_event_time(), 1, u_age[min(100, floor(at + bs_age))],",
                "discount_effects)")),
      row("start", "set", "q_default", "u_bs * adj_factor"),
      row("death", "end", ""))
    accrual <- "cycle"
    cycle_items <- data.frame(
      name = paste0("cost_trt", .pex_cycle_endings),
      description = c("Cycle of the treatment cost, years", "First cycle at",
                      "Number of cycles"),
      level = "run", expression = c("1", "0", "5"), output = FALSE)
  }
  pex_model(
    type = "des",
    name = if (cycles) "Rates that change over time: with yearly cycles" else
      "Rates that change over time: without cycles",
    description = paste(
      "Rates and values that change over time: the risk of death grows each year with a",
      "covariate of the patient, the utility falls with age and the treatment costs a",
      "yearly amount for five years. We took this example from the WARDEN package's",
      "article \"How to Avoid Using Cycles to Speed Up Model\", with thanks to its",
      "authors; PExEasy reproduces the results of both versions exactly.",
      if (cycles) {
        paste("This version has a yearly event that updates the risk of death (a luck",
              "adjustment), the utility and the cost.")
      } else {
        paste("This version has no yearly event: the time to death comes from qtimecov(),",
              "the utility from adj_val(), weighted by the discounting, and the cost is",
              "counted per cycle.")
      }),
    settings = pex_settings(discount_costs = 0.03, discount_effects = 0.03,
                            comparator = "noint", patients = 5000L),
    strategies = data.frame(name = c("int", "noint"),
                            description = c("Intervention", "No intervention")),
    parameters = data.frame(
      name = c("u_bs", "bs_rate", "trt_eff"),
      description = c("Utility before the adjustment by age", "Rate of death per year",
                      "Reduction of the rate of death with the intervention"),
      value = c(0.8, 0.07, 0.02)),
    items = rbind(data.frame(
      name = "u_age", description = "Utility weight by age, from 1 to 0.5", level = "run",
      expression = "1 - seq(from = 0, to = 0.5, by = 0.005)", output = FALSE),
      cycle_items, data.frame(
      name = c("bs_age", "time_cov", "luck", working),
      description = c("Age at the start", "Yearly growth of the rate of death",
                      "Patient's luck", working_desc),
      level = c("patient", "patient", "patient", rep("patient_strategy", length(working))),
      expression = c("rnorm(1, 40, 5)", "runif(1) / 500", "runif(1)", working_expr),
      output = c(FALSE, TRUE, TRUE, rep(FALSE, length(working))))),
    events = data.frame(name = events),
    reactions = reactions,
    outcomes = data.frame(variable = c("q_default", "cost_trt"), kind = c("qaly", "cost"),
                          accrual = c("ongoing", accrual),
                          description = c("QALYs", "Treatment costs"))
  )
}

# WARDEN's article on a model of individual patient data (example_ipd), as
# its code writes it: the coefficients of the article's Weibull fits with
# flexsurv (log scale, shape on the log scale as flexsurv's res.t, the
# effect of arm B on the log scale) and the trial's 500 patients, with a sex
# and age drawn once with a fixed seed (the article draws them unseeded).
# The session's random numbers are left as they were.
.pex_example_ipd_sim <- function() {
  had_seed <- exists(".Random.seed", envir = globalenv(), inherits = FALSE)
  old_seed <- if (had_seed) get(".Random.seed", envir = globalenv(), inherits = FALSE)
  on.exit({
    if (had_seed) {
      assign(".Random.seed", old_seed, envir = globalenv())
    } else if (exists(".Random.seed", envir = globalenv(), inherits = FALSE)) {
      rm(".Random.seed", envir = globalenv())
    }
  })
  set.seed(20240101L, kind = "Mersenne-Twister", normal.kind = "Inversion",
           sample.kind = "Rejection")
  n <- 500L
  sex <- stats::rbinom(n, 1, 0.5)
  age <- round(stats::rnorm(n, 60, 8), 1)
  c_formula <- paste(
    "ifelse(fl.prog == 0, cost.dm.PFS, cost.dm.PPS) + if (strategy == \"int\")",
    "(cost.drug.int + cost.admin.SC * 12 + cost.ae.int) * fl.ontx else",
    "cost.drug.ref + cost.ae.ref")
  q_formula <- "ifelse(fl.prog == 0, util.PFS, util.PPS)"
  row <- function(event, action, target, expression = "", strategy = "", condition = "") {
    data.frame(event = event, strategy = strategy, action = action, target = target,
               expression = expression, condition = condition)
  }
  values <- function(event) {
    rbind(row(event, "set", "q_default", q_formula), row(event, "set", "c_default", c_formula))
  }
  seed <- function(first) paste0("seed = as.numeric(paste0(", first, ", patient, run))")
  reactions <- rbind(
    row("", "schedule", "Start", "0"),
    row("", "schedule", "Progression", paste0(
      "draw_tte(1, \"weibull\", coef1 = TTP.shape, coef2 = TTP.scale + ",
      "ifelse(strategy == \"int\", TTP.coef.int, 0), ", seed(1), ")")),
    row("", "schedule", "TxDisc", "Inf"),
    row("", "schedule", "Death", paste0(
      "min(draw_tte(1, \"weibull\", coef1 = OS.shape, coef2 = OS.scale + ",
      "ifelse(strategy == \"int\", OS.coef.int, 0), ", seed(42), "), nat.death)")),
    row("", "schedule", "PAE",
        "draw_tte(1, \"exp\", coef1 = -log(1 - ifelse(strategy == \"int\", 0.05, 0.15)))"),
    row("Start", "set", "fl.int", "ifelse(strategy == \"int\", 1, 0)"),
    values("Start"),
    row("Start", "set", "c_default_inst", "cost.admin.oral"),
    values("TxDisc"),
    row("TxDisc", "set", "fl.ontx", "0"),
    values("Progression"),
    row("Progression", "set", "pfs.time", "time"),
    row("Progression", "set", "fl.prog", "1"),
    row("Progression", "change_time", "TxDisc", "time", strategy = "int"),
    values("Death"),
    row("Death", "end", ""),
    row("PAE", "set", "fl.PAE", "1"),
    values("PAE")[1L, ],
    row("PAE", "set", "q_default_inst", "disutil.PAE"),
    values("PAE")[2L, ],
    row("PAE", "change_time", "Progression", paste0(
      "max(draw_tte(1, \"weibull\", coef1 = TTP.shape, coef2 = TTP.scale + ",
      "TTP.coef.int * fl.int, beta_tx = 1.2, ", seed(1), "), time)"),
      condition = "fl.prog == 0"))
  rownames(reactions) <- NULL
  pex_model(
    type = "des",
    name = "Patients drawn from trial data",
    description = paste(
      "A model that simulates the patients of a trial, taken from the WARDEN package's",
      "article \"Example with IPD trial data\", with thanks to its authors: each patient's",
      "sex and age come from the patient data, the times to progression and death from",
      "Weibull curves fitted to the trial with flexsurv, and an adverse event redraws",
      "the time to progression. The times are drawn with seeds made from the patient and the",
      "run, so a redrawn time to progression is the same patient's. The trial's 500",
      "patients have a sex and age drawn once with a fixed seed (the article draws them",
      "without one). As in the article's code, values are computed from flags before the",
      "flags change, the rate of adverse events is exp(-log(1 - p)), about 1.05 or 1.18",
      "a year, rather than the probability p of 0.05 or 0.15 that its comment describes,",
      "and the factor of 1.2 on the scale of the redrawn time to progression makes it",
      "longer, so the adverse event delays progression rather than bringing it forward."),
    settings = pex_settings(discount_costs = 0.03, discount_effects = 0.03,
                            comparator = "ref", patients = n),
    strategies = data.frame(name = c("int", "ref"),
                            description = c("Intervention (arm B)", "Reference (arm A)")),
    parameters = data.frame(
      name = c("OS.scale", "OS.shape", "OS.coef.int", "TTP.scale", "TTP.shape",
               "TTP.coef.int", "util.PFS", "util.PPS", "disutil.PAE", "cost.drug.int",
               "cost.drug.ref", "cost.admin.SC", "cost.admin.oral", "cost.dm.PFS",
               "cost.dm.PPS", "cost.ae.int", "cost.ae.ref"),
      description = c(
        "Overall survival: log scale of the Weibull curve (flexsurv)",
        "Overall survival: log shape of the Weibull curve (flexsurv)",
        "Overall survival: effect of the intervention on the log scale",
        "Time to progression: log scale of the Weibull curve (flexsurv)",
        "Time to progression: log shape of the Weibull curve (flexsurv)",
        "Time to progression: effect of the intervention on the log scale",
        "Utility before progression", "Utility after progression",
        "Utility lost at an adverse event", "Yearly drug cost of the intervention",
        "Yearly drug cost of the reference", "Cost of a subcutaneous administration",
        "Cost of oral administration, at the start", "Yearly cost before progression",
        "Yearly cost after progression", "Yearly cost of adverse events, intervention",
        "Yearly cost of adverse events, reference"),
      value = c(1.1481176232097361, 0.12629279044966113, 0.30662035616347083,
                -0.53358395013208437, 0.31898465343024485, 1.0991594952629826,
                0.6, 0.4, -0.02, 85000, 29000, 150, 300, 3000, 5000, 2200, 1400)),
    items = data.frame(
      name = c("Sex", "BLAge", "nat.death", "fl.int", "fl.prog", "fl.ontx", "fl.PAE",
               "pfs.time", "q_default", "q_default_inst", "c_default", "c_default_inst"),
      description = c("Sex (1 = male, 0 = female)", "Age at the start",
                      "Time to death from other causes", "On the intervention",
                      "Progressed", "On treatment", "Had an adverse event",
                      "Time of progression", "Utility", "Utility lost at an event",
                      "Yearly cost", "Cost at an event"),
      level = c(rep("patient", 3L), rep("patient_strategy", 9L)),
      expression = c(
        "patient_value(\"SEX\")", "patient_value(\"AGE\")",
        paste("rcond_gompertz(1, shape = if (Sex == 1) 0.102 else 0.115,",
              "rate = if (Sex == 1) 0.000016 else 0.0000041, lower_bound = BLAge)"),
        "0", "0", "1", "0", "NA", q_formula, "0", c_formula, "0"),
      output = c(TRUE, TRUE, TRUE, rep(FALSE, 4L), TRUE, rep(FALSE, 4L))),
    events = data.frame(
      name = c("Start", "TxDisc", "Progression", "PAE", "Death"),
      description = c("Start of treatment", "Treatment stopped", "Progression",
                      "Progression-accelerating adverse event", "Death")),
    reactions = reactions,
    outcomes = data.frame(
      variable = c("q_default", "q_default_inst", "c_default", "c_default_inst"),
      kind = c("qaly", "qaly", "cost", "cost"),
      accrual = c("ongoing", "instant", "ongoing", "instant"),
      description = c("QALYs", "QALYs lost at events", "Costs", "Costs at events")),
    patient_data = data.frame(patient = rep(seq_len(n), 2L),
                              variable = rep(c("SEX", "AGE"), each = n),
                              value = c(sex, age))
  )
}

# WARDEN's article on the colon cancer model of Degeling et al. (2025)
# (example_colon_degeling), as its code writes it: the "one to one
# conversion" (`reworked = FALSE`), with an event for each treatment cycle
# and monitoring visit, or the reworked model, whose treatment, toxicity and
# monitoring costs are counted per cycle and whose run items draw the
# article's probabilistic case in a PSA. The article's qllogiscure() and
# thetaToProb() are written out where they are used, and the coefficients'
# names lose the characters a name cannot hold (rxLev+5FU is rx_lev5fu).
.pex_example_colon_sim <- function(reworked) {
  row <- function(event, action, target, expression = "", condition = "", strategy = "") {
    data.frame(event = event, strategy = strategy, action = action, target = target,
               expression = expression, condition = condition)
  }
  # The time to recurrence of strategy `s` from the cure model of the
  # patient's risk group: Inf for a cured patient.
  recurrence <- function(s) {
    cure <- function(risk) {
      v <- \(what) paste0("d_TTR_", what, "_", s, "_", risk)
      paste0("ifelse(random_cure1 < ", v("cure"), ", Inf, qllogis(random_cure2, shape = ",
             v("shape"), ", scale = ", v("scale"), "))")
    }
    paste("if (HighRisk == 0)", cure("low"), "else", cure("high"))
  }
  ttd <- function(s) {
    paste0("qllogis(random_adv, shape = d_TTD_shape_", s, ", scale = d_TTD_scale_", s, ")")
  }
  # The values the article's probabilistic case draws, with their base values.
  ttr_coef <- c(theta = -0.0472608287028634, shape = 0.576484788040251,
                scale = 0.324136683094238, rx_lev5fu = 0.694601105199585,
                node4 = -1.24890939590147, scale_rx_lev5fu = 0.136581185984944,
                scale_node4 = -0.560501256173105)
  ttd_coef <- c(shape = 0.395445104521237, scale = 0.00930823299238263,
                rx_lev5fu = -0.218814899889124, shape_rx_lev5fu = -0.0250598251068813)
  ttr <- data.frame(
    name = paste0("d_TTR_", rep(c("cure", "shape", "scale"), each = 4L), "_",
                  rep(c("1_low", "1_high", "2_low", "2_high"), 3L)),
    description = paste0("Time to recurrence, arm ", rep(c("one", "one", "two", "two"), 3L),
                         ", ", rep(c("low", "high"), 6L), " risk: ",
                         rep(c("cure fraction", "log-logistic shape",
                               "log-logistic scale, years"), each = 4L)),
    value = c(0.488186991523229, 0.214810267441731, 0.65641085001312, 0.353984786085761,
              rep(1.77977114896326, 4L), 1.38283630454774, 0.789492793640768,
              1.58521155099032, 0.905033438728147),
    # The article's probabilistic case: from the coefficients drawn together.
    psa = c(paste0("theta", c("", " + node4", " + rx_lev5fu", " + rx_lev5fu + node4")),
            rep("shape", 4L),
            paste0("scale", c("", " + scale_node4", " + scale_rx_lev5fu",
                              " + scale_rx_lev5fu + scale_node4"))))
  ttd_values <- data.frame(
    name = c("d_TTD_shape_1", "d_TTD_shape_2", "d_TTD_scale_1", "d_TTD_scale_2"),
    description = paste0("Time to death after a recurrence, arm ", c("one", "two"),
                         ": log-logistic ", rep(c("shape", "scale, years"), each = 2L)),
    value = c(1.485045044099, 1.44829250447263, 1.00935168932233, 0.810984232666931),
    psa = c("shape", "shape + shape_rx_lev5fu", "scale", "scale + rx_lev5fu"))
  others <- data.frame(
    name = c("u_adjuvant", "p_tox_1", "p_tox_2", "c_tox", "u_dis_tox", "u_diseasefree",
             "c_advanced", "u_advanced"),
    description = c("Utility during adjuvant treatment",
                    "Probability of a toxicity in a treatment cycle, arm one",
                    "Probability of a toxicity in a treatment cycle, arm two",
                    "Cost of a toxicity", "Utility lost with a toxicity",
                    "Utility while free of recurrence", "Cost of advanced disease",
                    "Utility with advanced disease"),
    value = c(0.7, 0.2, 0.4, 2000, 0.1, 0.8, 40000, 0.6),
    psa = c("rlnorm(1, -0.35738872, 0.03778296)", "rbeta(1, 0.1 * 500, (1 - 0.1) * 500)",
            "rbeta(1, 0.2 * 500, (1 - 0.2) * 500)", "rgamma(1, 10000, 5)",
            "rlnorm(1, -2.30756026, 0.09975135)", "rlnorm(1, -0.2237682, 0.0353443)",
            "rgamma(1, 200000, 5)", "rlnorm(1, -0.51165826, 0.04080783)"))
  fixed <- data.frame(
    name = c("p_highrisk", "d_BS_shape", "d_BS_rate", "c_adjuvant_cycle_1",
             "c_adjuvant_cycle_2", "t_adjuvant_cycle", "n_max_adjuvant_cycles", "c_monitor",
             "t_monitor_cycle", "n_max_monitor_cycles"),
    description = c("Probability of a high risk (more than 4 positive lymph nodes)",
                    "Death from other causes: Gompertz shape",
                    "Death from other causes: Gompertz rate",
                    "Cost of a treatment cycle, arm one", "Cost of a treatment cycle, arm two",
                    "Length of a treatment cycle, years (3 weeks)", "Number of treatment cycles",
                    "Cost of a monitoring visit", "Time between monitoring visits, years",
                    "Number of monitoring visits"),
    value = c(0.6, 0.100559042221505, 0.00665743407339234, 5000, 15000, 3 / 52, 10, 1000, 1,
              5))
  drawn <- rbind(ttr[1:3], ttd_values[1:3], others[1:3])
  # The article's order of the common inputs.
  order_one <- c("p_highrisk", "d_BS_shape", "d_BS_rate", ttr$name, "c_adjuvant_cycle_1",
                 "c_adjuvant_cycle_2", "u_adjuvant", "t_adjuvant_cycle",
                 "n_max_adjuvant_cycles", "p_tox_1", "p_tox_2", "c_tox", "u_dis_tox",
                 "c_monitor", "u_diseasefree", "t_monitor_cycle", "n_max_monitor_cycles",
                 ttd_values$name, "c_advanced", "u_advanced")
  parameters <- if (reworked) fixed else {
    all <- rbind(fixed, drawn)
    all[match(order_one, all$name), ]
  }
  rownames(parameters) <- NULL
  item <- function(name, description, level, expression, output = FALSE) {
    data.frame(name = name, description = description, level = level,
               expression = expression, output = output)
  }
  run_items <- NULL
  if (reworked) {
    # The article's numbers have at most 15 significant digits, which "%.15g"
    # writes back exactly.
    number <- \(x) sprintf("%.15g", x)
    draw_coef <- function(nm, what, coef, covariance) {
      item(c(paste0(nm, "_mean"), paste0(nm, "_cov"), nm),
           c(paste("Coefficients of the", what, "(flexsurv's fit)"),
             paste("Covariance matrix of the coefficients of the", what),
             paste("Coefficients of the", what, "in the run: drawn together in a PSA")),
           "run",
           c(paste0("c(", paste0(names(coef), " = ", number(coef), collapse = ", "), ")"),
             paste0("matrix(c(", paste(number(covariance), collapse = ", "), "), ",
                    nrow(covariance), ")"),
             paste0("if (psa) mvrnorm(1, ", nm, "_mean, ", nm, "_cov) else ", nm, "_mean")))
    }
    coef_value <- function(nm, formula, inverse_logit) {
      x <- paste0(nm, "[\"", strsplit(formula, " + ", fixed = TRUE)[[1L]], "\"]",
                  collapse = " + ")
      if (inverse_logit) paste0("exp(", x, ") / (1 + exp(", x, "))") else paste0("exp(", x, ")")
    }
    psa_or_value <- \(psa, value) paste0("if (psa) ", psa, " else ", number(value))
    run_items <- rbind(
      draw_coef("m_TTR", "time to recurrence (cure fraction, shape and scale)", ttr_coef,
                .pex_colon_covariance("m_ttr")),
      item(others$name[1:6], paste0(others$description[1:6], ": drawn in a PSA"), "run",
           psa_or_value(others$psa[1:6], others$value[1:6])),
      draw_coef("m_TTD", "time to death after a recurrence (shape and scale)", ttd_coef,
                .pex_colon_covariance("m_ttd")),
      item(others$name[7:8], paste0(others$description[7:8], ": drawn in a PSA"), "run",
           psa_or_value(others$psa[7:8], others$value[7:8])),
      item(ttr$name, paste0(ttr$description, ": from the drawn coefficients in a PSA"), "run",
           psa_or_value(vapply(seq_len(nrow(ttr)), function(k) {
             coef_value("m_TTR", ttr$psa[k], startsWith(ttr$name[k], "d_TTR_cure"))
           }, ""), ttr$value)),
      item(ttd_values$name, paste0(ttd_values$description,
                                   ": from the drawn coefficients in a PSA"), "run",
           psa_or_value(vapply(ttd_values$psa, \(f) coef_value("m_TTD", f, FALSE), "",
                               USE.NAMES = FALSE), ttd_values$value)))
  }
  # The article draws runif(10) for its 10 treatment cycles. The one to one
  # model draws one number for each cycle, the same numbers, so that more
  # cycles do not stop it; the reworked model counts 10 cycles whatever their
  # number.
  patient_items <- item(
    c("HighRisk", "random_adv", "random_tox", "random_cure1", "random_cure2"),
    c("High risk (1) or low risk (0)", "Random number of the time to death after a recurrence",
      if (reworked) "Random numbers of the toxicities of the 10 treatment cycles counted" else
        "Random numbers of the toxicities, one for each treatment cycle",
      "Random number that decides whether the patient is cured",
      "Random number of the time to recurrence"),
    "patient",
    c("as.integer(runif(1) < p_highrisk)", "runif(1)",
      if (reworked) "runif(10)" else "runif(n_max_adjuvant_cycles)", "runif(1)", "runif(1)"))
  per_arm <- function(what) paste0("if (strategy == \"one\") ", what, "_1 else ", what, "_2")
  if (!reworked) {
    strategy_items <- item(
      c("AdjuvantCycles", "MonitorCycles", "Toxicities", "n_tox", "q_total", "p_toxicity",
        "c_adjuvant_cycle", "cost_adj", "cost_monitor", "cost_advanced", "TTD", "final_TTD"),
      c("Treatment cycles so far", "Monitoring visits so far",
        "A toxicity in this treatment cycle (1) or not (0)", "Number of toxicities", "Utility",
        "Probability of a toxicity in a treatment cycle", "Cost of a treatment cycle",
        "Cost of a treatment cycle, with its toxicity", "Cost of a monitoring visit",
        "Cost of advanced disease", "Time to death after the recurrence",
        "Time of death after the recurrence"),
      "patient_strategy",
      c("0", "0", "0", "0", "u_adjuvant", per_arm("p_tox"), per_arm("c_adjuvant_cycle"),
        "0", "0", "0", "0", "0"),
      c(FALSE, FALSE, FALSE, TRUE, rep(FALSE, 8L)))
    events <- data.frame(
      name = c("trt_cycle", "monitor_cycle", "advanced", "death"),
      description = c("Cycle of adjuvant treatment", "Monitoring visit",
                      "Recurrence (advanced disease)", "Death"))
    reactions <- rbind(
      row("", "schedule", "trt_cycle", "0"),
      row("", "schedule", "monitor_cycle", "t_monitor_cycle"),
      row("", "schedule", "death", "rgompertz(1, shape = d_BS_shape, rate = d_BS_rate)"),
      row("", "schedule", "advanced", recurrence("1"), strategy = "one"),
      row("", "schedule", "advanced", recurrence("2"), strategy = "two"),
      row("trt_cycle", "set", "AdjuvantCycles", "AdjuvantCycles + 1"),
      row("trt_cycle", "set", "Toxicities",
          "if (random_tox[AdjuvantCycles] < p_toxicity) 1 else 0"),
      row("trt_cycle", "set", "n_tox", "n_tox + Toxicities"),
      row("trt_cycle", "set", "cost_adj", "c_adjuvant_cycle + Toxicities * c_tox"),
      row("trt_cycle", "set", "q_total", "u_adjuvant - Toxicities * u_dis_tox"),
      row("trt_cycle", "schedule", "trt_cycle", "t_adjuvant_cycle + time",
          "AdjuvantCycles < n_max_adjuvant_cycles"),
      row("trt_cycle", "change_time", "monitor_cycle", "t_adjuvant_cycle + time",
          "AdjuvantCycles >= n_max_adjuvant_cycles"),
      row("monitor_cycle", "set", "MonitorCycles", "MonitorCycles + 1"),
      row("monitor_cycle", "set", "cost_monitor", "c_monitor"),
      row("monitor_cycle", "set", "q_total", "u_diseasefree"),
      row("monitor_cycle", "schedule", "monitor_cycle", "time + t_monitor_cycle",
          "MonitorCycles < n_max_monitor_cycles"),
      row("advanced", "remove", "trt_cycle"),
      row("advanced", "remove", "monitor_cycle"),
      row("advanced", "set", "TTD", ttd("1"), strategy = "one"),
      row("advanced", "set", "TTD", ttd("2"), strategy = "two"),
      row("advanced", "set", "final_TTD", "TTD + time"),
      row("advanced", "change_time", "death", "final_TTD", "get_event(\"death\") > final_TTD"),
      row("advanced", "set", "q_total", "u_advanced"),
      row("advanced", "set", "cost_advanced", "c_advanced"),
      row("death", "end", ""))
    outcomes <- data.frame(
      variable = c("q_total", "cost_adj", "cost_monitor", "cost_advanced"),
      kind = c("qaly", "cost", "cost", "cost"), accrual = c("ongoing", rep("instant", 3L)),
      description = c("QALYs", "Costs of treatment cycles and their toxicities",
                      "Costs of monitoring visits", "Costs of advanced disease"))
  } else {
    cycles <- function(v, what, start, most) {
      item(paste0(v, .pex_cycle_endings),
           paste(what, c("cycle length, years", "first cycle at, years", "number of cycles")),
           "patient_strategy", c(if (v == "cost_monitor") "t_monitor_cycle" else
             "t_adjuvant_cycle", start, most))
    }
    strategy_items <- rbind(
      item(c("n_tox", "q_total", "p_toxicity", "cost_tox", "cost_monitor", "cost_adj"),
           c("Number of toxicities in the 10 treatment cycles", "Utility",
             "Probability of a toxicity in a treatment cycle",
             "Cost of toxicities per treatment cycle", "Cost of a monitoring cycle",
             "Cost of a treatment cycle"),
           "patient_strategy",
           c("0", "u_adjuvant", per_arm("p_tox"), "0", "0", "0"), c(TRUE, rep(FALSE, 5L))),
      cycles("cost_tox", "Toxicity costs:", "0", "n_max_adjuvant_cycles"),
      cycles("cost_adj", "Treatment costs:", "0", "n_max_adjuvant_cycles"),
      cycles("cost_monitor", "Monitoring costs:", "t_monitor_cycle", "n_max_monitor_cycles"),
      item(c("c_adjuvant_cycle", "n_cycles_tobedone", "prop_tox", "TTD", "final_TTD",
             "cost_advanced"),
           c("Cost of a treatment cycle of the strategy",
             paste("Treatment cycles counted for the toxicities: always 10, as in the",
                   "article, whose min(10, next_event()$event_time %/% t_adjuvant_cycle)",
                   "reads an element that next_event() does not have"),
             "Share of the treatment cycles with a toxicity", "Time to death after the recurrence",
             "Time of death after the recurrence", "Cost of advanced disease"),
           "patient_strategy", c(per_arm("c_adjuvant_cycle"), "0", "0", "0", "0", "0")))
    events <- data.frame(
      name = c("start", "monitoring", "advanced", "death"),
      description = c("Start of adjuvant treatment", "Start of monitoring",
                      "Recurrence (advanced disease)", "Death"))
    end_of_treatment <- "t_adjuvant_cycle * (n_max_adjuvant_cycles + 1)"
    reactions <- rbind(
      row("", "schedule", "start", "0"),
      row("", "schedule", "death", "rgompertz(1, shape = d_BS_shape, rate = d_BS_rate)"),
      row("", "schedule", "advanced", recurrence("1"), strategy = "one"),
      row("", "schedule", "advanced", recurrence("2"), strategy = "two"),
      row("", "schedule", "monitoring", paste0("if (", end_of_treatment,
                                               " > min(death, advanced)) Inf else ",
                                               end_of_treatment)),
      row("start", "set", "n_cycles_tobedone", "10"),
      row("start", "set", "n_tox", paste("ifelse(n_cycles_tobedone == 0, 0,",
                                         "sum(random_tox[1:n_cycles_tobedone] < p_toxicity))")),
      row("start", "set", "prop_tox", "n_tox / n_cycles_tobedone"),
      row("start", "set", "prop_tox", "if (is.na(prop_tox)) 0 else prop_tox"),
      row("start", "set", "cost_tox", "prop_tox * c_tox"),
      row("start", "set", "cost_adj", "c_adjuvant_cycle"),
      row("start", "set", "q_total", "u_adjuvant - prop_tox * u_dis_tox"),
      row("monitoring", "set", c("cost_adj", "cost_tox", "cost_monitor",
                                 "cost_monitor_cycle_starttime", "q_total"),
          c("0", "0", "c_monitor", "time", "u_diseasefree")),
      row("advanced", "set", c("cost_adj", "cost_tox", "cost_monitor"), "0"),
      row("advanced", "set", "TTD", ttd("1"), strategy = "one"),
      row("advanced", "set", "TTD", ttd("2"), strategy = "two"),
      row("advanced", "set", "final_TTD", "TTD + time"),
      row("advanced", "change_time", "death", "final_TTD", "get_event(\"death\") > final_TTD"),
      row("advanced", "set", "cost_advanced", "c_advanced"),
      row("advanced", "set", "q_total", "u_advanced"),
      row("death", "end", ""))
    outcomes <- data.frame(
      variable = c("q_total", "cost_advanced", "cost_tox", "cost_adj", "cost_monitor"),
      kind = c("qaly", rep("cost", 4L)), accrual = c("ongoing", "instant", rep("cycle", 3L)),
      description = c("QALYs", "Costs of advanced disease", "Costs of toxicities",
                      "Costs of treatment cycles", "Costs of monitoring"))
  }
  pex_model(
    type = "des",
    name = if (reworked) {
      "Colon cancer (Degeling et al. 2025): costs per cycle and PSA"
    } else {
      "Colon cancer (Degeling et al. 2025)"
    },
    description = if (reworked) {
      paste(
        "The colon cancer model of the example colon_sim, reworked as in the article it comes",
        "from (below):",
        "the treatment, toxicity and monitoring costs are counted per cycle (10 cycles of 3",
        "weeks from the start, 5 yearly cycles from the start of monitoring), and the toxicity",
        "cost and disutility follow the share of the 10 cycles with a toxicity. Its run items",
        "draw the article's probabilistic case in a PSA: the coefficients of the two survival",
        "models from multivariate normals with the fits' covariance matrices, the utilities",
        "from log-normals, the probabilities of a toxicity from betas and two costs from",
        "gammas. As in the article's code, the number of treatment cycles counted is always",
        "10, and the PSA's probabilities of a toxicity have means of 0.1 and 0.2, half the base",
        "values; the article runs its PSA with 1,000 patients and 5 samples. The model is",
        "Degeling et al.'s (2025); we took this version from the WARDEN package's article",
        "that rebuilds it, with thanks to its authors.")
    } else {
      paste(
        "The colon cancer model of Degeling et al. (2025), written with simmer: after",
        "surgery, up to 10 cycles of adjuvant treatment of 3 weeks, each with",
        "a chance of a toxicity that adds a cost and lowers the utility for that cycle, then up",
        "to 5 yearly monitoring visits. A recurrence, from a log-logistic cure model of the arm",
        "and the risk group, stops treatment and monitoring and can bring death forward. This",
        "is the article's one to one conversion, with an event for each cycle and visit; each",
        "patient's random numbers are the same in both arms. We took it from the WARDEN",
        "package's article that rebuilds the model, with thanks to its authors; PExEasy",
        "reproduces the article's results exactly.")
    },
    settings = pex_settings(discount_costs = 0.04, discount_effects = 0.015,
                            comparator = "one", patients = 5000L),
    analysis_settings = if (reworked) pex_analysis_settings(psa_samples = 5) else
      pex_analysis_settings(),
    strategies = data.frame(name = c("one", "two"),
                            description = c("Arm one of the article (the fits' reference)",
                                            "Arm two of the article (rxLev+5FU in the fits)")),
    parameters = parameters,
    items = rbind(run_items, patient_items, strategy_items),
    events = events,
    reactions = reactions,
    outcomes = outcomes
  )
}

# The covariance matrices of the coefficients of WARDEN's colon cancer article
# (flexsurv's fits): "m_ttr" for the time to recurrence, "m_ttd" for the time
# to death after a recurrence, in the order of the coefficients above.
.pex_colon_covariance <- function(which) {
  if (which == "m_ttr") {
    return(matrix(c(
      0.0196583147504792, 0.00156218752250396, -0.00257474768797604, -0.016302156542927,
      -0.0100195566305646, 0.00134971798565362, 0.00170701620954217, 0.00156218752250396,
      0.00365083117648361, -0.00128500487043069, -0.000244113496363589, 2.02965101911069e-05,
      -0.000143663350415706, 0.000680998903126475, -0.00257474768797604, -0.00128500487043069,
      0.0092867442776243, 0.00151695259640943, 0.00133526552969664, -0.00625680296067579,
      -0.00661478811857714, -0.016302156542927, -0.000244113496363589, 0.00151695259640943,
      0.0338463064763289, -0.0025154671522777, -0.00322763710020272, -9.12647224737586e-05,
      -0.0100195566305646, 2.02965101911069e-05, 0.00133526552969664, -0.0025154671522777,
      0.0454732545912484, 0.00012107663391756, -0.00307943086438432, 0.00134971798565362,
      -0.000143663350415706, -0.00625680296067579, -0.00322763710020272, 0.00012107663391756,
      0.0148872736561986, 0.000478467611046574, 0.00170701620954217, 0.000680998903126475,
      -0.00661478811857714, -9.12647224737586e-05, -0.00307943086438432, 0.000478467611046574,
      0.0149353581264385), 7L))
  }
  matrix(c(
    0.00464605840970939, -0.000117142438483793, 0.000117142438483891, -0.00464605840970939,
    -0.000117142438483793, 0.00796369089713632, -0.00796369089713637, 0.000117142438483782,
    0.000117142438483891, -0.00796369089713637, 0.0198528324519912, 0.000147891836828856,
    -0.00464605840970939, 0.000117142438483782, 0.000147891836828856, 0.0112399289334457), 4L)
}

# WARDEN's article on the Scottish cardiovascular disease (CVD) model of Lin
# and Briggs (2026) (example_ScotCVD_LinBriggs), as its code writes it: the
# coefficients of its workbook (data/CVDparameters.xlsx in WARDEN's sources),
# with the article's calibration written in the formulas, and its restricted
# cubic splines of time (nl_RCS and the article's functions rcs_cost_f() and
# disu_sec_vec()) as matrices of their segments' coefficients, whose rows
# findInterval() picks inside adj_val(). Left out: the article's PSA (only
# its base values are used), its items `status` and `coef_c2`, which it never
# uses, and its second value of `status_2`, which nothing reads.
.pex_example_scotcvd_sim <- function() {
  num <- function(x) sprintf("%.15g", x)
  vec <- function(x) paste0("c(", paste(num(x), collapse = ", "), ")")
  mat <- function(x) paste0("matrix(c(", paste(num(x), collapse = ", "), "), ", nrow(x), ")")
  sexes <- c(m = "Men's", f = "Women's")
  # The workbook, by sex. First events (columns: nonfatal coronary heart
  # disease (CHD), nonfatal cerebrovascular disease (CBVD), CVD death and
  # non-CVD death; rows: age, SIMD, diabetes, family history, cigarettes per
  # day, systolic blood pressure, total and HDL cholesterol, constant and the
  # Gompertz shape).
  first <- list(
    m = matrix(c(
      0.044742, 0.00399, 0.653359, 0.408217, 0.017607, 0.007829, 0.255312, -0.760256, -9.53868,
      0.056994, 0.065784, 0.009411, 1.16814, -0.020986, 0.023883, 0.011723, 0.082813, -0.124689,
      -12.5053, 0.090781, 0.09289, 0.006496, 0.863361, 0.164557, 0.031373, 0.015237, 0.119761,
      -0.142656, -14.1282, 0.079236, 0.093736, 0.009401, 0.335162, -0.014703, 0.030549, -0.001413,
      -0.051293, 0.383977, -11.2172, 0.080958
    ), 10L),
    f = matrix(c(
      0.057795, 0.008739, 0.725301, 0.516025, 0.020681, 0.006176, 0.188186, -0.746083, -10.5161,
      0.082805, 0.079798, 0.013088, 1.10054, 0.355871, 0.026831, 0.013759, -0.051146, -0.346173,
      -13.0099, 0.095782, 0.101529, 0.004272, 1.14408, 0.239017, 0.047972, 0.01752, 0.056701,
      -0.173661, -15.4235, 0.098986, 0.090707, 0.007325, -0.037059, -0.017616, 0.038126, 0.002758,
      -0.07641, -0.045429, -11.2565, 0.088635
    ), 10L))
  # Death after a nonfatal CHD or CBVD event (columns; rows: age, SIMD,
  # family history, constant and the Gompertz shape).
  post <- list(
    m = matrix(c(
      0.0772945, 0.0131197, -0.0354109, -8.597251, 0.0380706, 0.0674115, 0.008953, 0.0611215,
      -7.447388, 0.0235963
    ), 5L),
    f = matrix(c(
      0.074116, 0.0073312, -0.2847609, -8.359882, 0.040757, 0.0704732, 0.0001858, 0.1808279,
      -7.667851, 0.0362838
    ), 5L))
  # Costs (columns: before a first CHD event, before a CBVD event, after a
  # CHD event, after a CBVD event, before a CVD death and before a non-CVD
  # death; rows: time, the spline of time, age, SIMD, family history and
  # constant).
  cost <- list(
    m = matrix(c(
      18.627406, 115.0468, 22.693796, 5.2320951, 93.835955, -1120.6956, 5.5068126, 156.61397,
      17.32356, 6.5976234, -161.86878, -832.7672, -552.64119, 654.93561, 84.629444, 14.198271,
      239.79585, -1024.1191, -679.96711, 787.70715, 112.58168, 6.7996035, -102.17473, -1835.7659,
      26.116219, 114.64262, 27.693136, 3.8250675, 67.394143, -1345.1637, 42.113903, 237.23667,
      24.739604, 4.7231943, 116.93254, -1029.3893
    ), 6L),
    f = matrix(c(
      -7.3, 172.2, 0.5, 10.6, 337.8, -214.2, 14.2, 121.8, 26.3, 8.4, 22.7, -1462, -584.6, 745.4,
      90.7, 13.6, -227.9, -1321, -542.3, 595.6, 97.1, 7.7, -93.9, -1251, 23.9, 144.7, 33.7, 5.5,
      105.5, -1727, 59, 202.6, 16, 11.9, 47.7, -832
    ), 6L))
  # Secondary events after a first CHD (odd rows) or CBVD (even rows) event:
  # CHD, CBVD, heart failure, peripheral arterial disease (PAD) and other
  # heart disease (columns: time, the spline of time, age at the first event,
  # SIMD, family history and constant of a probit model).
  second <- list(
    m = matrix(c(
      -0.01928032, -0.06896297, -0.10121101, -0.03523927, -0.15234665, -0.12892097, -0.04916153,
      0.01974419, -0.05955556, -0.0702725, 0.07121139, 0.06267396, 0.09812906, 0.046435, 0.1604879,
      0.15918962, 0.03377859, -0.10779994, 0.05005847, 0.07740001, 0.01036036, -0.00336661,
      0.00092959, 0.01009622, 0.01362383, 0.03939649, -0.00081472, 0.00143626, 0.00543584,
      0.00401464, 0.0028496, -0.0023064, 0.00331921, 0.00300028, 0.00199, -0.0100198, 0.00182022,
      0.00722266, 0.00330901, 0.00222534, 0.10600277, 0.14388551, -0.01146211, 0.01851453,
      0.04431488, 0.35328144, -0.1362426, 0.02449751, 0.17390395, 0.05288455, -2.012422, -1.505564,
      -2.08513, -2.109103, -2.626415, -4.696649, -2.137007, -2.744199, -2.186771, -1.923382
    ), 10L),
    f = matrix(c(
      -0.00061147, 0.20200927, -0.20246241, -0.04295445, -0.31336599, -0.53918103, -0.21311319,
      0.03323371, -0.1048957, -0.13495518, 0.10014915, -0.22786565, 0.07530524, 0.10490433,
      0.35067831, 0.6511144, 0.28751846, -0.21160069, 0.05621586, 0.09522689, 0.01891882,
      -0.00070906, 0.0193417, 0.04316034, 0.03958846, -0.00590291, 0.04475639, -0.0314409,
      0.02759997, 0.01381237, 0.00287538, 0.00906864, 0.01278973, 0.00202461, 0.00989296,
      0.00212588, 0.00396874, 8.204e-05, 0.00217964, -0.00175809, 0.11246264, 0.16456469,
      -0.01972367, -0.07230394, -0.08957042, 0.10234901, -0.36714253, -0.89908341, -0.32366313,
      0.65435277, -3.900909, -5.143716, -5.485114, -5.181857, -5.994555, -3.170096, -7.263003,
      -2.861787, -4.674373, -4.169328
    ), 10L))
  # Utility lost to each secondary event, the same for men and women.
  utility_lost <- c(0.0403, 0.0938, 0.0336, 0.0199, 0.0336)
  # The article's splines (knots, then the coefficients of the constant, t,
  # t^2 and t^3 between the first two knots and between the last two, then
  # of the constant and t after the last knot), as matrices with a row per
  # segment: 0 before the first knot. The utility's spline is also 0 after
  # the last knot (row 1 again).
  spline <- function(knots, a1, a2, a3) {
    list(knots = vec(knots), coef = mat(rbind(0, a1, a2, c(a3, 0, 0))))
  }
  a1_post <- c(-0.00826453999999968, 0.0247935047619046, -0.0247934285714285, 0.00826446666666666)
  a2_post <- c(1.61511016623365, -0.949231624530986, 0.170011662337658, -0.00472254343434329)
  a3_post <- c(-6.54546038181818, 1.09090950909091)
  splines <- list(
    pre_m = spline(c(2, 7, 17),
                   c(-0.0355554000000008, 0.0533331869047627, -0.0266666285714288,
                     0.00444444166666668),
                   c(2.25111027435915, -0.926666325718771, 0.113333293706297, -0.002222220901321),
                   c(-8.66666405454546, 0.999999754545455)),
    pre_f = spline(c(2, 8, 17),
                   c(-0.0355553999999988, 0.0533331869047611, -0.0266666285714284,
                     0.00444444166666666),
                   c(3.75704726107239, -1.3688915683761, 0.151111334498837, -0.00296296891996898),
                   c(-10.8, 1.2)),
    postCHD_m = spline(c(1, 6, 14),
                       c(-0.00591723333333363, 0.0177515847883601, -0.0177515103174604,
                         0.00591716203703705),
                       c(2.07101078181822, -1.02071181916788, 0.155325643795095,
                         -0.00369823198653204),
                       c(-8.07693209999999, 1.15384662727273)),
    postCHD_f = spline(c(1, 5, 12), a1_post, a2_post, a3_post),
    postCBVD_m = spline(c(1, 5, 12), a1_post, a2_post, a3_post),
    postCBVD_f = spline(c(1, 5, 12), a1_post, a2_post, a3_post))
  first_events <- c("first_event_nonfatal_CHD", "first_event_nonfatal_CBVD",
                    "first_event_CVD_death", "first_event_nonCVD_death")
  first_desc <- c("a nonfatal CHD event", "a nonfatal CBVD event", "a CVD death",
                  "a non-CVD death")
  # The article's calibration: the constants times multi_m or multi_f; no
  # effect of the cholesterol on men's non-CVD deaths (TC and HDL), nor of TC
  # on women's nonfatal CBVD events and non-CVD deaths.
  first_formula <- function(sex, k) {
    x <- num(first[[sex]][, k])
    x[9L] <- paste0(x[9L], " * multi_", sex)
    zero <- if (sex == "m" && k == 4L) 7:8 else if (sex == "f" && k %in% c(2L, 4L)) 7L
    x[zero] <- "0"
    paste0("c(", paste(x, collapse = ", "), ")")
  }
  item <- function(name, level, expression, description) {
    data.frame(name = name, description = description, level = level, expression = expression,
               output = FALSE)
  }
  covariates <- paste("age, SIMD, diabetes, family history, cigarettes per day, systolic blood",
                      "pressure, total and HDL cholesterol, constant (calibrated), Gompertz shape")
  run_items <- rbind(
    item(c("age_v", "SIMD_v", "Diabetes_v", "FH_v", "CPD_v", "SBP_v", "TC_v", "HDL_v", "sex_v"),
         "run",
         c("rnorm(patients, age_mean, age_sd)",
           "rbeta_mse(patients, simd_mean / 100, simd_sd / 100)",
           "rbinom(patients, 1, p_diabetes)", "rbinom(patients, 1, p_fh)",
           "rgamma_mse(patients, cpd_mean, cpd_sd)", "rnorm(patients, sbp_mean, sbp_sd)",
           "rnorm(patients, tc_mean, tc_sd)", "rnorm(patients, hdl_mean, hdl_sd)",
           "rbinom(patients, 1, p_male)"),
         paste("Each patient's",
               c("age at the start", "SIMD, as a share (0 to 1)", "diabetes (1 = yes)",
                 "family history of CVD (1 = yes)", "cigarettes per day",
                 "systolic blood pressure, mmHg", "total cholesterol, mmol/L",
                 "HDL cholesterol, mmol/L", "sex (1 = man)"))),
    do.call(rbind, lapply(names(sexes), function(sex) {
      item(paste0(first_events, "_", sex), "run",
           vapply(1:4, \(k) first_formula(sex, k), ""),
           paste0(sexes[[sex]], " coefficients of the time to ", first_desc, ": ", covariates))
    })),
    do.call(rbind, lapply(names(sexes), function(sex) {
      item(paste0(c("post_CHD_", "post_CBVD_"), sex), "run",
           c(vec(post[[sex]][, 1]), vec(post[[sex]][, 2])),
           paste0(sexes[[sex]], " coefficients of the time to death after a nonfatal ",
                  c("CHD", "CBVD"), " event: age, SIMD, family history, constant, Gompertz shape"))
    })),
    item(c("coef_c1_m", "coef_c1_f"), "run", c(mat(cost$m), mat(cost$f)),
         paste(sexes, "coefficients of the yearly cost (rows: time, spline of time, age, SIMD,",
               "family history, constant; columns: before a first CHD, CBVD, after a CHD, CBVD,",
               "before a CVD death, a non-CVD death)")),
    item(c("second_event_coef_m", "second_event_coef_f"), "run",
         c(mat(second$m), mat(second$f)),
         paste(sexes, "coefficients of the chance of each secondary event (CHD, CBVD, heart",
               "failure, PAD, other heart disease; odd rows after a first CHD, even rows after",
               "a CBVD; columns: time, spline of time, age, SIMD, family history, constant)")),
    item(c("coef_u_m", "coef_u_f"), "run", vec(utility_lost),
         paste(sexes, "utility lost to each secondary event (CHD, CBVD, heart failure, PAD,",
               "other heart disease)")),
    item(c("u_norms_m", "u_norms_f", "u_norms_age_max"), "run",
         c("c(0.831, 0.823, 0.820, 0.806, 0.801, 0.788, 0.774)",
           "c(0.809, 0.811, 0.802, 0.785, 0.787, 0.777, 0.721)",
           "c(25, 35, 45, 55, 65, 75, Inf)"),
         c("Men's utility by age group (under 25, 25 to 34, ..., 75 and over)",
           "Women's utility by age group", "Upper ages of the age groups")),
    do.call(rbind, lapply(names(splines), function(nm) {
      when <- c(pre = "before the first event (costs)",
                postCHD = "after a nonfatal CHD event (costs and utility)",
                postCBVD = "after a nonfatal CBVD event (costs and utility)")[[sub("_.$", "", nm)]]
      sex <- sexes[[sub("^.*_", "", nm)]]
      item(paste0(c("knots_", "rcs_"), nm), "run",
           c(splines[[nm]]$knots, splines[[nm]]$coef),
           paste0(sex, " spline of the time ", when, ": ",
                  c("knots", paste("coefficients of 1, t, t^2 and t^3 in each segment (rows:",
                                   "before the first knot, between knots, after the last)"))))
    })),
    item(c("odd_seq", "even_seq"), "run", c("seq(1, 10, 2)", "seq(2, 10, 2)"),
         paste("Rows of the secondary events after a first", c("CHD", "CBVD"), "event")))
  of_sex <- function(nm) paste0("if (sex == 1) ", nm, "_m else ", nm, "_f")
  patient_items <- item(
    c("sex", "bs_age", "age", "SIMD", "Diabetes", "FH", "CPD", "SBP", "u_norms", "v_du",
      "second_event_du_coef", "coef_c1", "coef_c1_pre", "coef_c1_post", "post_CHD",
      "post_CBVD", "knots_pre", "rcs_pre", "rnd_v_1", "rnd_v_2"), "patient",
    c("sex_v[patient]", "age_v[patient]", "bs_age", "SIMD_v[patient] * 100",
      "Diabetes_v[patient]", "FH_v[patient]", "CPD_v[patient]", "SBP_v[patient]",
      of_sex("u_norms"), "c(if (sex == 1) coef_u_m else coef_u_f, 0)",
      of_sex("second_event_coef"), of_sex("coef_c1"), "coef_c1[1:6, c(1, 2, 5, 6)]",
      "coef_c1[1:6, c(3, 4)]", of_sex("post_CHD"), of_sex("post_CBVD"), of_sex("knots_pre"),
      of_sex("rcs_pre"), "runif(4)", "runif(2)"),
    c("Sex (1 = man)", "Age at the start", "Age, updated at the first event",
      "SIMD (0 to 100)", "Diabetes (1 = yes)", "Family history of CVD (1 = yes)",
      "Cigarettes per day", "Systolic blood pressure", "Utility by age group",
      "Utility lost to each secondary event, then 0 (for the time horizon)",
      "Coefficients of the secondary events", "Coefficients of the yearly cost",
      "Coefficients of the cost before the first event, by first event",
      "Coefficients of the cost after a nonfatal CHD or CBVD event",
      "Coefficients of the time to death after a nonfatal CHD event",
      "Coefficients of the time to death after a nonfatal CBVD event",
      "Knots of the spline of the cost before the first event",
      "Coefficients of the spline of the cost before the first event",
      "Random numbers of the times to the four first events",
      "Random numbers of the times to death after a nonfatal CHD or CBVD event"))
  time_to <- function(k) {
    ev <- first_events[k]
    paste0("qgompertz(rnd_v_1[", k, "], rate = exp(lp_", ev, "), shape = ", ev,
           "[10], lower.tail = FALSE)")
  }
  post_of_sex <- function(nm) {
    paste0("if (status_1 == 1) (", of_sex(paste0(nm, "CHD")), ") else if (status_1 == 2) (",
           of_sex(paste0(nm, "CBVD")), ") else NA")
  }
  working <- c("linpred_cost", "coef_cost_1", "coef_cost_2", "cost_2", "cost", "adj_factor",
               "q_total", "m_pat_ch_2", "lp_post_CHD", "lp_post_CBVD", "t_postSurv_CHD",
               "t_postSurv_CBVD", "t_second", "v_second_times", "status_2", "tte_second",
               "lp_disusecond")
  strategy_items <- rbind(
    item(c("treatment", "TC", "HDL", "m_pat_ch"), "patient_strategy",
         c("as.numeric(strategy == \"int\")",
           "TC_v[patient] - (TC_v[patient] - HDL_v[patient]) * treatment * ldleffect",
           "HDL_v[patient] * hdleffect ^ treatment",
           "matrix(c(age, SIMD, Diabetes, FH, CPD, SBP, TC, HDL, 1), ncol = 9)"),
         c("Treated (1) or not (0)", "Total cholesterol", "HDL cholesterol",
           "Covariates of the first events, with 1 for the constant")),
    item(c(rbind(first_events, paste0("lp_", first_events))), "patient_strategy",
         c(rbind(vapply(first_events, of_sex, ""),
                 paste0("m_pat_ch %*% ", first_events, "[1:9] * f1"))),
         c(rbind(paste("Coefficients of the time to", first_desc),
                 paste("Linear predictor of the time to", first_desc, "(calibrated)")))),
    item(paste0("t_firstE_", sub("first_event_", "", first_events)), "patient_strategy",
         vapply(1:4, time_to, ""), paste("Time to", first_desc, "(Gompertz)")),
    item(c("v_first_times", "status_1", "tte_first", "seq_ch", "b5", "b6", "knots_post",
           "rcs_post"), "patient_strategy",
         c(paste("c(t_firstE_nonfatal_CHD, t_firstE_nonfatal_CBVD, t_firstE_CVD_death,",
                 "t_firstE_nonCVD_death, time_horizon)"),
           "which.min(v_first_times)", "v_first_times[status_1]",
           "if (status_1 == 1) odd_seq else if (status_1 == 2) even_seq else NA",
           "second_event_du_coef[seq_ch, 1]", "second_event_du_coef[seq_ch, 2]",
           post_of_sex("knots_post"), post_of_sex("rcs_post")),
         c("Times to the four first events and to the time horizon",
           paste("First event: 1 nonfatal CHD, 2 nonfatal CBVD, 3 CVD death, 4 non-CVD death,",
                 "5 the time horizon"),
           "Time to the first event", "Rows of the patient's secondary events",
           "Coefficients of time of the secondary events",
           "Coefficients of the spline of time of the secondary events",
           "Knots of the spline of the time after a nonfatal first event",
           "Coefficients of the spline of the time after a nonfatal first event")),
    item(working, "patient_strategy", "0",
         c("Cost from the covariates", "Cost coefficient of time",
           "Cost coefficient of the spline of time",
           "Cost from time, averaged by month with the discounting's weights", "Yearly cost",
           paste("Utility by age (less the chances of secondary events after a first event),",
                 "averaged by month with the discounting's weights"), "Utility",
           "Covariates after the first event, with 1 for the constant",
           paste("Linear predictor of the time to death after a nonfatal", c("CHD", "CBVD"),
                 "event"),
           paste("Time to death after a nonfatal", c("CHD", "CBVD"), "event (Gompertz)"),
           "Time to death after the first event", "Times to death and to the time horizon",
           "Second event: 1 death, 2 the time horizon", "Time to the second event",
           "Linear predictors of the patient's secondary events")))
  # Formulas of the time since the last event, `at - time`. A spline's value
  # in Horner's form, as rcs_cost_f() computes it.
  segment <- function(k, which, utility = FALSE) {
    s <- paste0("findInterval(at - time, knots_", which, ") + 1")
    if (utility) s <- paste0("c(1, 2, 3, 1)[", s, "]")
    paste0("rcs_", which, "[", s, ", ", k, "]")
  }
  spline_cost <- function(which) {
    paste0(segment(1, which), " + (at - time) * (", segment(2, which), " + (at - time) * (",
           segment(3, which), " + (at - time) * ", segment(4, which), "))")
  }
  cost_by_month <- function(which) {
    paste0("adj_val(time, next_event_time(), 1/12, (at - time) * coef_cost_1 + coef_cost_2 * (",
           spline_cost(which), "), discount_costs, vectorized = TRUE)")
  }
  spline_utility <- paste0(segment(4, "post", TRUE), " * (at - time)^3 + ",
                           segment(3, "post", TRUE), " * (at - time)^2 + ",
                           segment(2, "post", TRUE), " * (at - time) + ",
                           segment(1, "post", TRUE))
  utility_by_age <- "u_norms[findInterval(at + bs_age, u_norms_age_max) + 1]"
  row <- function(event, action, target, expression = "", condition = "") {
    data.frame(event = event, strategy = "", action = action, target = target,
               expression = expression, condition = condition)
  }
  alive <- "status_1 <= 2"
  reactions <- rbind(
    row("", "schedule", c("start", "event_1", "event_2"), c("0", "tte_first", "Inf")),
    row("start", "set",
        c("linpred_cost", "linpred_cost", "coef_cost_1", "coef_cost_2", "cost_2", "cost",
          "adj_factor", "q_total"),
        c("c(age, SIMD, FH, 1) %*% coef_c1_pre[3:6, 1:4]",
          "ifelse(status_1 > 4, 0, linpred_cost[status_1])",
          "ifelse(status_1 > 4, 0, coef_c1_pre[1, status_1])",
          "ifelse(status_1 > 4, 0, coef_c1_pre[2, status_1])",
          cost_by_month("pre"), "linpred_cost + cost_2 + cost_tx * treatment",
          paste0("adj_val(time, next_event_time(), 1/12, ", utility_by_age,
                 ", discount_effects, vectorized = TRUE)"),
          "adj_factor - disu * treatment")),
    row("event_1", "end", "", "", "status_1 > 2"),
    row("event_1", "set",
        c("age", "m_pat_ch_2", "lp_post_CHD", "lp_post_CBVD", "t_postSurv_CHD",
          "t_postSurv_CBVD", "t_second", "v_second_times", "status_2", "tte_second"),
        c("age + time", "matrix(c(age, SIMD, FH, 1), ncol = 4)",
          "m_pat_ch_2 %*% post_CHD[1:4]", "m_pat_ch_2 %*% post_CBVD[1:4]",
          paste("qgompertz(rnd_v_2[1], rate = exp(lp_post_CHD), shape = post_CHD[5],",
                "lower.tail = FALSE)"),
          paste("qgompertz(rnd_v_2[2], rate = exp(lp_post_CBVD), shape = post_CBVD[5],",
                "lower.tail = FALSE)"),
          "ifelse(status_1 == 1, t_postSurv_CHD, t_postSurv_CBVD)",
          "c(t_second, time_horizon - time)", "which.min(v_second_times)",
          "v_second_times[status_2]"), alive),
    row("event_1", "change_time", "event_2", "tte_second + time", alive),
    row("event_1", "set",
        c("linpred_cost", "linpred_cost", "coef_cost_1", "coef_cost_2", "cost_2", "cost",
          "lp_disusecond", "lp_disusecond", "adj_factor", "q_total"),
        c("c(age, SIMD, FH, 1) %*% coef_c1_post[3:6, 1:2]",
          "ifelse(status_1 > 4, 0, linpred_cost[status_1])",
          "ifelse(status_1 > 4, 0, coef_c1_post[1, status_1])",
          "ifelse(status_1 > 4, 0, coef_c1_post[2, status_1])",
          cost_by_month("post"), "linpred_cost + cost_2",
          "matrix(c(age, SIMD, FH, 1), ncol = 4) %*% t(second_event_du_coef[1:10, 3:6])",
          "lp_disusecond[seq_ch]",
          paste0("adj_val(time, next_event_time(), 1/12, ", utility_by_age,
                 " - pnorm((at - time) %*% t(b5) + (", spline_utility, ") %*% t(b6) + ",
                 "matrix(lp_disusecond, length(at), length(lp_disusecond), byrow = TRUE)) %*% ",
                 "v_du[-6], discount_effects, vectorized = TRUE)"),
          "adj_factor - v_du[status_1]"), alive),
    row("event_2", "end", ""))
  pex_model(
    type = "des",
    name = "Scottish cardiovascular disease (Lin and Briggs 2026)",
    description = paste(
      "The Scottish cardiovascular disease (CVD) model of Lin and Briggs (2026):",
      "patients aged 60, half of them men, have a first event, a nonfatal coronary heart",
      "disease (CHD) or cerebrovascular disease (CBVD) event, a CVD death or a non-CVD death,",
      "whose times follow Gompertz curves of their risk factors; after a nonfatal event they",
      "die from a second Gompertz curve. The treatment lowers the LDL and raises the HDL",
      "cholesterol at a small cost and loss of utility. Costs change with the time since the",
      "last event and utilities with age and the chances of secondary events, through",
      "restricted cubic splines, which adj_val(vectorized = TRUE) averages month by month",
      "with the discounting's weights. The article's PSA, which it defines but does not run,",
      "is left out. A run of the article's 30,000 patients takes a few minutes. We took",
      "this example from the WARDEN package's article on the model, with thanks to its",
      "authors; PExEasy reproduces the article's results exactly."),
    settings = pex_settings(discount_costs = 0.035, discount_effects = 0.035,
                            comparator = "comp", patients = 30000L),
    strategies = data.frame(name = c("int", "comp"),
                            description = c("Treatment of the cholesterol", "No treatment")),
    parameters = data.frame(
      name = c("age_mean", "age_sd", "simd_mean", "simd_sd", "p_diabetes", "p_fh", "cpd_mean",
               "cpd_sd", "sbp_mean", "sbp_sd", "tc_mean", "tc_sd", "hdl_mean", "hdl_sd",
               "p_male", "ldleffect", "hdleffect", "cost_tx", "disu", "f1", "multi_m",
               "multi_f", "time_horizon"),
      description = c(
        "Mean age at the start", "Standard deviation of the age",
        "Mean Scottish Index of Multiple Deprivation (SIMD, 0 to 100)",
        "Standard deviation of the SIMD", "Share of patients with diabetes",
        "Share of patients with a family history of CVD", "Mean cigarettes per day",
        "Standard deviation of the cigarettes per day", "Mean systolic blood pressure, mmHg",
        "Standard deviation of the systolic blood pressure",
        "Mean total cholesterol (TC), mmol/L", "Standard deviation of the TC",
        "Mean HDL cholesterol, mmol/L", "Standard deviation of the HDL cholesterol",
        "Share of men",
        "Share of the LDL cholesterol (TC minus HDL) that the treatment removes",
        "Multiplier of the HDL cholesterol with the treatment",
        "Yearly cost of the treatment, until the first event",
        "Yearly utility lost with the treatment, until the first event",
        "Calibration: multiplier of the linear predictors of the first events",
        "Calibration: multiplier of the men's constants of the first events",
        "Calibration: multiplier of the women's constants of the first events",
        "Time horizon, years"),
      value = c(60, 0, 60.8, 15, 0, 0, 20, 0, 160, 0, 7, 0, 1, 0, 0.5, 0.26, 1.04, 13, 0.001,
                0.96, 0.99, 1.05, 100)),
    items = rbind(run_items, patient_items, strategy_items),
    events = data.frame(
      name = c("start", "event_1", "event_2"),
      description = c("Start",
                      paste("First event: a nonfatal CHD or CBVD event, a CVD or non-CVD",
                            "death, or the end of the time horizon"),
                      "Death after a nonfatal first event, or the end of the time horizon")),
    reactions = reactions,
    outcomes = data.frame(variable = c("cost", "q_total"), kind = c("cost", "qaly"),
                          accrual = "ongoing", description = c("Costs", "QALYs"))
  )
}

# An illustrative simulation of recurring events with made-up inputs (D131):
# each patient's exacerbations come at the patient's own rate, from a gamma
# distribution, drawn at the start with WARDEN's "poisgamma". Each patient's
# draws are the same in both strategies: the seed of the draw (draw_tte()'s
# seed is set before the rate is drawn), the time of death from other causes
# and the number of the first fatal exacerbation. They are run items, one
# value per patient from the run's stream, as patient items would take
# WARDEN's per-patient seeds (D103); the seeds come without replacement from
# 1 to R's largest integer, so each of any number of patients has its own.
# rnbinom() gives NA for a probability of 0, so then no exacerbation is
# fatal; that probability has no PSA distribution, as a scenario's value of
# 0 must fit it, and a one-way range.
.pex_example_exacerbations <- function() {
  pv <- c(rate_exac = 0.8, theta_exac = 1.5, rr_exac = 0.75, p_fatal = 0.02, mortality = 0.04,
          u_base = 0.75, qaly_exac = 0.02, c_care = 1200, c_drug = 500, c_exac = 1500,
          horizon = 10)
  new <- "strategy == \"new_treatment\""
  pex_model(
    type = "des",
    name = "Exacerbations: recurring events (illustrative)",
    description = paste(
      "An illustrative simulation with made-up inputs: over 10 years, each patient's",
      "exacerbations come at the patient's own rate, drawn from a gamma distribution, so",
      "some patients have many more than others. The new treatment lowers the rate by a",
      "quarter. Each exacerbation costs 1,500, loses 0.02 QALYs and is fatal with",
      "probability 0.02, and patients also die of other causes. Each patient's draws are",
      "the same in both strategies."),
    settings = pex_settings(discount_costs = 0.035, discount_effects = 0.035,
                            comparator = "usual_care", patients = 1000L),
    strategies = data.frame(name = c("usual_care", "new_treatment"),
                            description = c("Usual care", "New treatment")),
    parameters = data.frame(
      name = names(pv),
      description = c("Exacerbations per year with usual care (the mean of the patients' rates)",
                      paste("Shape of the gamma distribution of the patients' rates (the",
                            "smaller, the more they differ)"),
                      "Rate ratio of exacerbations with the new treatment",
                      "Probability that an exacerbation is fatal",
                      "Rate of death from other causes, per year", "Utility",
                      "QALYs lost per exacerbation", "Cost of care per year",
                      "Cost of the new treatment per year", "Cost per exacerbation",
                      "Time horizon, years"),
      value = unname(pv),
      dist = c("gamma", "gamma", "lognormal", "fixed", "fixed", "beta", "gamma", "gamma",
               "fixed", "gamma", "fixed"),
      se = c(0.08, 0.3, 0.1, NA, NA, 0.03, 0.005, 120, NA, 300, NA),
      dsa_low = c(NA, NA, NA, 0.01, rep(NA, 7L)), dsa_high = c(NA, NA, NA, 0.03, rep(NA, 7L))),
    items = data.frame(
      name = c("time_death", "fatal_exac", "seed_exac", "times", "n_exac", "q", "c_year",
               "q_exac", "c_event"),
      description = c("Each patient's time to death from other causes",
                      "Each patient's first fatal exacerbation (1 is the first)",
                      "Seed of each patient's exacerbations",
                      "Times of the patient's exacerbations", "Exacerbations so far", "Utility",
                      "Cost per year", "QALYs lost at an exacerbation",
                      "Cost of an exacerbation"),
      level = c("run", "run", "run", rep("patient_strategy", 6L)),
      expression = c(
        "rexp(patients, mortality)",
        paste("if (p_fatal > 0) rnbinom(patients, size = 1, prob = p_fatal) + 1 else",
              "rep(Inf, patients)"),
        "sample.int(2147483647, patients)",
        paste0("unlist(draw_tte(1, \"poisgamma\", coef1 = rate_exac * (if (", new,
               ") rr_exac else 1), coef2 = theta_exac, obs_time = horizon, ",
               "seed = seed_exac[patient]))"),
        "0", "u_base", paste0("c_care + (if (", new, ") c_drug else 0)"), "0", "0"),
      output = c(rep(FALSE, 4L), TRUE, rep(FALSE, 4L))),
    events = data.frame(name = c("start", "exacerbation", "death", "horizon_end"),
                        description = c("Start", "Exacerbation", "Death",
                                        "End of the time horizon")),
    reactions = data.frame(
      event = c(rep("", 4L), rep("exacerbation", 5L), "death", "horizon_end"),
      action = c(rep("schedule", 4L), rep("set", 3L), "schedule", "schedule", "end", "end"),
      target = c("start", "exacerbation", "death", "horizon_end", "n_exac", "c_event",
                 "q_exac", "death", "exacerbation", "", ""),
      expression = c("0", "c(times, Inf)[1]", "time_death[patient]", "horizon", "n_exac + 1",
                     "c_exac", "-qaly_exac", "time", "c(times, Inf)[n_exac + 1]", "", ""),
      condition = c(rep("", 7L), "n_exac == fatal_exac[patient]", "", "", "")),
    outcomes = data.frame(variable = c("q", "c_year", "q_exac", "c_event"),
                          kind = c("qaly", "cost", "qaly", "cost"),
                          accrual = c("ongoing", "ongoing", "instant", "instant"),
                          description = c("QALYs", "Costs of care and treatment",
                                          "QALYs lost at exacerbations",
                                          "Costs of exacerbations")),
    scenarios = data.frame(
      scenario = c("More exacerbations (1.2 a year)", "Smaller effect (rate ratio 0.85)",
                   "No fatal exacerbations"),
      input = c("rate_exac", "rr_exac", "p_fatal"),
      value = c(1.2, 0.85, 0))
  )
}

# hesim's individual-level hip replacement model (its vignette "Time
# inhomogeneous Markov individual-level models"), as the cross-check runs it.
.pex_example_thr_sim <- function() {
  mort <- "ifelse(time < 5, mr_60, ifelse(time < 15, mr_65, ifelse(time < 25, mr_75, mr_85)))"
  row <- function(event, action, target, expression = "", condition = "") {
    data.frame(event = event, action = action, target = target, expression = expression,
               condition = condition)
  }
  pex_model(
    type = "des",
    name = "Hip replacement: NP1 versus standard, patient by patient",
    description = paste(
      "The hip replacement model of Briggs, Claxton and Sculpher (2006), the standard",
      "prosthesis against NP1, simulated patient by patient in continuous time for women",
      "aged 60, with the parameters at their expected values. A primary operation succeeds",
      "at a rate of 2 a year or kills at the rate of a 2% risk in a year; after it, the",
      "time to revision follows the Weibull regression of the model (NP1 lowers the",
      "hazard) and death the women's mortality, which changes at 65, 75 and 85. A",
      "revision lasts a year, costs 5,294 and adds the operative mortality; a successful",
      "revision is revised again at the rate of a 4% risk in a year. The time of death is",
      "drawn again at each event and at each change of age band, which is exact for rates",
      "that are constant within the bands. We took this version from the hesim package's",
      "vignette \"Time inhomogeneous Markov individual-level models\", with thanks to its",
      "authors; the validation article compares PExEasy's results with hesim's."),
    settings = pex_settings(discount_costs = exp(0.06) - 1, discount_effects = exp(0.015) - 1,
                            comparator = "Standard", patients = 1000L, state_item = "state"),
    strategies = data.frame(name = c("Standard", "NP1"),
                            description = c("Standard prosthesis", "NP1 prosthesis")),
    parameters = data.frame(
      name = c("ttr", "omr", "lngamma", "cons", "age_coef", "np1_coef", "mr_60", "mr_65",
               "mr_75", "mr_85", "rrr"),
      description = c("Rate of success of a primary operation (per year)",
                      "Rate of operative mortality (a 2% risk in a year)",
                      "Log of the shape of the Weibull time to revision",
                      "Constant of the Weibull regression of the time to revision",
                      "Coefficient of age in the Weibull regression",
                      "Coefficient of NP1 in the Weibull regression",
                      "Rate of death of women aged 60 to 64",
                      "Rate of death of women aged 65 to 74",
                      "Rate of death of women aged 75 to 84",
                      "Rate of death of women aged 85 and over",
                      "Rate of revision after a successful revision (a 4% risk in a year)"),
      value = c(2, -log(1 - 0.02), 0.3740968, -5.490935, -0.0367022, -1.344474, 0.0067,
                0.0193, 0.0535, 0.1548, -log(1 - 0.04))),
    items = data.frame(
      name = c("state", "u", "c_med", "c_drug", "rr_scale"),
      description = c(paste("State: 1 primary operation, 2 successful primary, 3 revision,",
                            "4 successful revision"),
                      "Utility", "Medical cost per year", "Cost of the prosthesis",
                      "Scale of the Weibull time to revision of the patient"),
      level = "patient_strategy",
      expression = c("1", "0", "0", "0",
                     "exp(cons + age_coef * 60 + np1_coef * (strategy == \"NP1\"))")),
    events = data.frame(
      name = c("start", "success_p", "revision", "success_r", "death", "age_band", "horizon"),
      description = c("Start", "Successful primary operation", "Revision operation",
                      "Successful revision", "Death", "Next age band of mortality",
                      "End of the 60 years")),
    reactions = rbind(
      row("", "schedule", "start", "0"),
      row("", "schedule", "success_p", "rexp(1, ttr)"),
      row("", "schedule", "death", "rexp(1, omr)"),
      row("", "schedule", "age_band", "5"),
      row("", "schedule", "horizon", "60"),
      row("start", "set", "c_drug", "ifelse(strategy == \"NP1\", 579, 394)"),
      row("success_p", "set", "state", "2"),
      row("success_p", "set", "u", "0.85"),
      row("success_p", "schedule", "revision",
          "time + qcond_weibullPH(runif(1), exp(lngamma), rr_scale, lower_bound = time)"),
      row("success_p", "change_time", "death", paste0("time + rexp(1, ", mort, ")")),
      row("revision", "set", "state", "3"),
      row("revision", "set", "u", "0.3"),
      row("revision", "set", "c_med", "5294"),
      row("revision", "schedule", "success_r", "time + 1"),
      row("revision", "change_time", "death", paste0("time + rexp(1, ", mort, " + omr)")),
      row("success_r", "set", "state", "4"),
      row("success_r", "set", "u", "0.75"),
      row("success_r", "set", "c_med", "0"),
      row("success_r", "schedule", "revision", "time + rexp(1, rrr)"),
      row("success_r", "change_time", "death", paste0("time + rexp(1, ", mort, ")")),
      row("age_band", "change_time", "death", paste0("time + rexp(1, ", mort, ")"),
          "state == 2 | state == 4"),
      row("age_band", "change_time", "death", paste0("time + rexp(1, ", mort, " + omr)"),
          "state == 3"),
      row("age_band", "schedule", "age_band", "ifelse(time < 15, 15, 25)", "time < 25"),
      row("death", "end", ""),
      row("horizon", "end", "")),
    outcomes = data.frame(variable = c("u", "c_med", "c_drug"), kind = c("qaly", "cost", "cost"),
                          accrual = c("ongoing", "ongoing", "instant")))
}

# The oncology example of Incerti and Jansen (2021, section 4.1), the paper on
# hesim: Weibull curves per transition fitted to hesim's data onc3 with the
# paper's code (flexsurv), the clock reset at progression, death at 100.
# Each strategy's effect on the scales is in its own reactions, so that no
# formula names a strategy.
.pex_example_cancer_sim <- function() {
  row <- function(event, strategy, action, target, expression = "") {
    data.frame(event = event, strategy = strategy, action = action, target = target,
               expression = expression, condition = "")
  }
  # The times from stable disease of each strategy: its effect multiplies the
  # patient's scale of SOC.
  from_stable <- function(target, curve) {
    effect <- c(SOC = "", "New 1" = paste0(" * exp(b_new1_", curve, ")"),
                "New 2" = paste0(" * exp(b_new2_", curve, ")"))
    row("", names(effect), "schedule", target,
        paste0("rweibull(1, shape_", curve, ", scale_", curve, "_pt", effect, ")"))
  }
  curve_pars <- function(curve, to, strategies = TRUE) {
    data.frame(
      name = paste0(c("shape_", "scale_", if (strategies) c("b_new1_", "b_new2_"),
                      "b_female_", "b_age_"), curve),
      description = c(paste("Shape of the Weibull time", to),
                      "Scale of that curve before the covariates (flexsurv's)",
                      if (strategies) {
                        paste("Effect of", c("New 1", "New 2"), "on the log of that scale")
                      },
                      "Effect of being a woman on the log of that scale",
                      "Effect of a year of age on the log of that scale"))
  }
  pars <- rbind(
    data.frame(name = c("mean_age", "sd_age", "p_female", "max_age"),
               description = c("Mean age at the start (years)",
                               "Standard deviation of the age at the start (years)",
                               "Share of women", "Age by which every patient has died")),
    curve_pars("sp", "from stable disease to progression"),
    curve_pars("sd", "from stable disease to death"),
    curve_pars("pd", "from progression to death (time since progression)", FALSE),
    data.frame(name = c("u_stable", "u_prog", "c_med_stable", "c_med_prog", "c_soc", "c_new1",
                        "c_new2", "c_2l_first", "c_2l", "t_2l_first"),
               description = c("Utility with stable disease", "Utility after progression",
                               "Medical costs per year with stable disease",
                               "Medical costs per year after progression",
                               "Drug costs per year of SOC", "Drug costs per year of New 1",
                               "Drug costs per year of New 2",
                               "Drug costs per year of the second line at first",
                               "Drug costs per year of the second line after that",
                               "Years of the second line at its first cost")))
  pars$value <- c(45, 7, 0.51, 100,
                  2.018908, 18.42849, 0.1755205, 0.2711593, -0.1690089, -0.01593345,
                  2.462449, 13.30507, 0.1357376, 0.2409748, -0.07900384, -0.004112094,
                  3.426486, 10.32482, -0.08927089, -0.002473319,
                  0.8, 0.6, 2000, 9500, 2000, 12000, 15000, 1500, 1200, 0.25)
  pars$dist <- ifelse(pars$name %in% c("u_stable", "u_prog"), "beta",
                      ifelse(pars$name %in% c("c_med_stable", "c_med_prog"), "gamma", "fixed"))
  pars$se <- unname(c(u_stable = 0.02, u_prog = 0.05, c_med_stable = 2000,
                      c_med_prog = 9500)[pars$name])
  # The PSA draws each curve's log shape, log scale and effects together
  # from the normal distribution of the paper's estimates (D252): the
  # covariance matrices of flexsurv's fits to onc3, by their lower triangles
  # column by column. The shapes and scales are log-normal (their values are
  # medians), so the Gaussian copula of their correlations gives exactly that
  # distribution.
  cov_of <- function(low, k) {
    v <- matrix(0, k, k)
    v[lower.tri(v, diag = TRUE)] <- low
    v + t(v) - diag(diag(v))
  }
  covs <- list(
    sp = cov_of(c(
      3.894484e-04, -1.687644e-04, -8.739964e-06, -1.060091e-05, 2.106038e-05, 2.201867e-06,
      2.049028e-02, -5.500572e-04, -6.140910e-04, -2.724670e-04, -3.277319e-04, 9.791454e-04,
      4.932782e-04, 1.459687e-05, 8.402927e-07, 9.797365e-04, 4.577394e-05, 1.615512e-06,
      6.549582e-04, -1.497522e-06, 5.425771e-06), 6L),
    sd = cov_of(c(
      9.738397e-04, 2.139821e-05, 1.649672e-05, 4.879581e-06, -3.404622e-05, -6.991550e-06,
      3.601257e-02, -1.018262e-03, -1.115903e-03, -3.438991e-04, -5.850157e-04, 1.843637e-03,
      9.724618e-04, 2.821475e-05, 4.532685e-07, 1.854602e-03, 9.137496e-05, 1.641343e-06,
      1.219035e-03, -4.261525e-06, 9.897947e-06), 6L),
    pd = cov_of(c(
      8.324665e-04, -1.667109e-04, 3.037894e-05, 2.055863e-06, 1.545551e-02, -2.546222e-04,
      -2.503924e-04, 5.093209e-04, -5.565359e-07, 4.133847e-06), 4L))
  curve_names <- lapply(c(sp = TRUE, sd = TRUE, pd = FALSE), function(strategies) {
    c("shape_", "scale_", if (strategies) c("b_new1_", "b_new2_"), "b_female_", "b_age_")
  })
  curve_names <- Map(paste0, curve_names, names(curve_names))
  for (curve in names(covs)) {
    i <- match(curve_names[[curve]], pars$name)
    pars$dist[i] <- c("lognormal", "lognormal", rep("normal", length(i) - 2L))
    pars$se[i] <- sqrt(diag(covs[[curve]]))
  }
  model <- pex_model(
    type = "des",
    name = "Cancer: stable disease, progression and death, patient by patient",
    description = paste(
      "A model of cancer with three states (stable disease, progression and death) that",
      "compares two new first-line treatments, New 1 and New 2, with standard of care (SOC),",
      "patient by patient in continuous time: the worked example of Incerti and Jansen",
      "(2021). Each patient's age (mean 45, standard deviation 7) and sex (51% women) are",
      "drawn at the start. From stable disease, the times to progression and to death follow",
      "Weibull curves fitted to hesim's simulated trial data, with the treatment, sex and",
      "age acting on their scales; after progression, death follows a Weibull curve of the",
      "time since progression, without a treatment effect, and nobody lives beyond 100.",
      "Utilities are 0.8 with stable disease and 0.6 after progression, and medical costs",
      "2,000 and 9,500 a year. First-line drugs cost 2,000 (SOC), 12,000 (New 1) and 15,000",
      "(New 2) a year; after progression, every patient takes the same second line, at",
      "1,500 a year for 3 months and 1,200 after. Costs and QALYs are discounted",
      "continuously at 3%. A PSA draws the utilities, the medical costs and, as the",
      "paper's does, each curve's coefficients together from the normal distribution of",
      "the fit's estimates (with flexsurv's covariance matrices). We took this example",
      "from the paper on the",
      "hesim package, with its data and with thanks to its authors; the tests compare",
      "PExEasy's results with hesim's."),
    settings = pex_settings(discount_costs = exp(0.03) - 1, discount_effects = exp(0.03) - 1,
                            wtp = 100000, currency = "USD", comparator = "SOC",
                            patients = 1000L),
    strategies = data.frame(name = c("SOC", "New 1", "New 2"),
                            description = c("Standard of care", "New treatment 1",
                                            "New treatment 2")),
    parameters = pars,
    items = data.frame(
      name = c("age", "female", "scale_sp_pt", "scale_sd_pt", "scale_pd_pt", "u", "c_med",
               "c_drug"),
      description = c("Age at the start", "1 for a woman, 0 for a man",
                      "The patient's scale of the time to progression with SOC",
                      "The patient's scale of the time to death from stable disease with SOC",
                      "The patient's scale of the time from progression to death",
                      "Utility", "Medical costs per year", "Drug costs per year"),
      level = rep(c("patient", "patient_strategy"), c(5L, 3L)),
      expression = c("rnorm(1, mean_age, sd_age)", "rbinom(1, 1, p_female)",
                     "scale_sp * exp(b_female_sp * female + b_age_sp * age)",
                     "scale_sd * exp(b_female_sd * female + b_age_sd * age)",
                     "scale_pd * exp(b_female_pd * female + b_age_pd * age)",
                     "u_stable", "c_med_stable", "0")),
    events = data.frame(
      name = c("start", "progression", "later_2l", "death", "old_age"),
      description = c("Start of the first-line treatment",
                      "Progression: the second-line treatment",
                      "The second line's later cost", "Death", "Death at the maximum age")),
    reactions = rbind(
      row("", "", "schedule", "start", "0"),
      from_stable("progression", "sp"),
      from_stable("death", "sd"),
      row("", "", "schedule", "old_age", "max(0, max_age - age)"),
      row("start", c("SOC", "New 1", "New 2"), "set", "c_drug", c("c_soc", "c_new1", "c_new2")),
      row("progression", "", "set", c("u", "c_med", "c_drug"),
          c("u_prog", "c_med_prog", "c_2l_first")),
      row("progression", "", "schedule", "later_2l", "time + t_2l_first"),
      row("progression", "", "change_time", "death", "time + rweibull(1, shape_pd, scale_pd_pt)"),
      row("later_2l", "", "set", "c_drug", "c_2l"),
      row("death", "", "end", ""),
      row("old_age", "", "end", "")),
    outcomes = data.frame(variable = c("u", "c_drug", "c_med"), kind = c("qaly", "cost", "cost"),
                          accrual = "ongoing"))
  for (curve in names(covs)) {
    model <- pex_set_covariance(model, covs[[curve]], curve_names[[curve]])
  }
  model
}

# Krijkamp et al.'s (2018) simple Sick-Sicker microsimulation: each year's
# state drawn from the row of the transition matrix of the person's state,
# its costs and QALYs counted at the year's start (instant outcomes,
# discounted by 1.03^-t as the tutorial's weights).
.pex_example_sick_sicker_microsim <- function() {
  pv <- c(p_HS1 = 0.15, p_S1H = 0.5, p_S1S2 = 0.105, p_HD = 0.005, rr_S1 = 3, rr_S2 = 10,
          c_H = 2000, c_S1 = 4000, c_S2 = 15000, c_trt = 12000, u_H = 1, u_S1 = 0.75,
          u_S2 = 0.5, u_trt = 0.95, horizon = 30)
  trt <- "strategy == \"treatment\""
  pex_model(
    type = "des",
    name = "Sick-Sicker microsimulation (Krijkamp et al. 2018)",
    description = paste(
      "The simple Sick-Sicker microsimulation of Krijkamp et al.'s (2018) tutorial, for",
      "healthy people aged 25: each year a person's next state (Healthy, Sick, Sicker or",
      "Dead) is drawn from the row of the transition matrix for the person's state, and",
      "the costs and QALYs of the person's state are counted at the start of each year,",
      "from year 0 to year 30, discounted at 3% a year. The treatment costs 12,000 a year",
      "while sick or sicker and raises the utility while sick from 0.75 to 0.95. The",
      "tutorial's cohort model gives the expected results: costs of 75,976 and 141,623,",
      "and 15.84 and 16.40 QALYs. We took this example from the tutorial and the R code",
      "that its authors, of the DARTH workgroup, published with it, with thanks to them."),
    settings = pex_settings(discount_costs = 0.03, discount_effects = 0.03,
                            comparator = "no_treatment", patients = 1000L, state_item = "state"),
    strategies = data.frame(name = c("no_treatment", "treatment"),
                            description = c("No treatment", "Treatment")),
    parameters = data.frame(
      name = names(pv),
      description = c("Yearly probability of becoming sick when healthy",
                      "Yearly probability of recovering when sick",
                      "Yearly probability of becoming sicker when sick",
                      "Yearly probability of death when healthy",
                      "Rate ratio of death when sick, against healthy",
                      "Rate ratio of death when sicker, against healthy",
                      "Yearly cost when healthy", "Yearly cost when sick",
                      "Yearly cost when sicker", "Yearly cost of the treatment",
                      "Utility when healthy", "Utility when sick", "Utility when sicker",
                      "Utility when sick and treated", "Years simulated"),
      value = unname(pv)),
    items = data.frame(
      name = c("transition", "cost_by_state", "utility_by_state", "state", "cost", "qaly"),
      description = c("Yearly transition probabilities, from the row's state to the column's",
                      "Yearly cost of each state in the strategy",
                      "Utility of each state in the strategy",
                      "State: 1 healthy, 2 sick, 3 sicker, 4 dead", "Cost of the year",
                      "QALYs of the year"),
      level = c("run", rep("patient_strategy", 5L)),
      expression = c(
        paste("matrix(c(1 - p_HS1 - p_HD, p_HS1, 0, p_HD,",
              "p_S1H, (1 - p_HD)^rr_S1 - p_S1H - p_S1S2, p_S1S2, 1 - (1 - p_HD)^rr_S1,",
              "0, 0, (1 - p_HD)^rr_S2, 1 - (1 - p_HD)^rr_S2, 0, 0, 0, 1), nrow = 4,",
              "byrow = TRUE)"),
        paste0("c(c_H, c_S1, c_S2, 0) + (if (", trt, ") c(0, c_trt, c_trt, 0) else 0)"),
        paste0("c(u_H, if (", trt, ") u_trt else u_S1, u_S2, 0)"), "1", "0", "0")),
    events = data.frame(name = c("start", "year"),
                        description = c("Start: the costs and QALYs of year 0",
                                        "A year: the next state, then its costs and QALYs")),
    reactions = data.frame(
      event = c("", "start", "start", "start", "year", "year", "year", "year", "year"),
      action = c("schedule", "set", "set", "schedule", "set", "set", "set", "end", "schedule"),
      target = c("start", "cost", "qaly", "year", "state", "cost", "qaly", "", "year"),
      expression = c("0", "cost_by_state[state]", "utility_by_state[state]", "1",
                     "sample.int(4, 1, prob = transition[state, 1:4])", "cost_by_state[state]",
                     "utility_by_state[state]", "", "time + 1"),
      condition = c(rep("", 7L), "state == 4 | time >= horizon", "state != 4 & time < horizon")),
    outcomes = data.frame(variable = c("cost", "qaly"), kind = c("cost", "qaly"),
                          accrual = "instant"))
}

# A clinic's patient flow (item 205), an operations example of the constrained
# engine: patients arrive over a week and wait for one of the doctors, whose
# number is a parameter (a scenario has four); a patient who waits longer than
# their patience leaves unseen (leave_queue(), item 189) and costs a later
# visit. With nurse triage, a nurse sees each patient first and resolves some
# without a doctor. Times are in years, the parameters in minutes.
.pex_example_clinic_sim <- function() {
  per_year <- "525960"
  pv <- c(n_doctors = 3, consult_min = 20, triage_consult_min = 18, patience_min = 60,
          p_resolved = 0.3, c_doctor = 40, c_nurse = 12, c_unseen = 60, q_unseen = 0.002)
  triage <- "strategy == \"Nurse triage\""
  pex_model(
    type = "des",
    name = "Clinic patient flow: doctors, waits and nurse triage",
    description = paste(
      "An operations example: 1,400 patients arrive at a clinic over a week and wait for",
      "one of its doctors, each consultation lasting 20 minutes on average. A patient who",
      "has waited an hour leaves unseen and costs a later visit. With nurse triage, a",
      "nurse sees each patient first and resolves 30% of them, and the others see a",
      "doctor for 18 minutes. The results show the waits, the doctors' use and the",
      "patients who left; the scenario has four doctors."),
    settings = pex_settings(discount_costs = 0, discount_effects = 0, comparator = "Usual care",
                            patients = 1400L, constrained = TRUE,
                            arrival = "runif(1, 0, 7 / 365.25)", wtp = 20000),
    strategies = data.frame(name = c("Usual care", "Nurse triage"),
                            description = c("Every patient waits for a doctor",
                                            "A nurse sees each patient first")),
    parameters = data.frame(
      name = names(pv),
      description = c("Doctors on duty", "Mean consultation (minutes)",
                      "Mean consultation after triage (minutes)",
                      "Longest wait before leaving (minutes)",
                      "Share resolved by the nurse", "Cost of a consultation",
                      "Cost of a nurse's triage", "Cost of a patient leaving unseen",
                      "QALYs lost by a patient leaving unseen"),
      value = unname(pv),
      dist = c("fixed", "gamma", "gamma", "gamma", "beta", "gamma", "gamma", "gamma", "gamma"),
      se = c(NA, 3, 3, 15, 0.05, 8, 3, 15, 0.0005)),
    resources = data.frame(name = "doctors", description = "Doctors on duty", kind = "units",
                           expression = "n_doctors", cost_per_use = NA_real_),
    items = data.frame(
      name = c("u_triage", "resolved", "consult", "got", "waited", "left", "c_visit",
               "q_visit"),
      description = c("A random number for triage", "Resolved by the nurse",
                      "Consultation length (years)", "Has a doctor",
                      "Wait for a doctor (minutes)", "Left unseen (1) or not (0)",
                      "Cost at the event", "QALYs at the event"),
      level = c("patient", rep("patient_strategy", 7L)),
      expression = c("runif(1)", paste(triage, "&& u_triage < p_resolved"),
                     paste0("rexp(1, ", per_year, " / ifelse(", triage,
                            ", triage_consult_min, consult_min))"),
                     "FALSE", "0", "0", "0", "0"),
      output = c(FALSE, FALSE, FALSE, FALSE, TRUE, TRUE, FALSE, FALSE)),
    events = data.frame(name = c("start", "done", "give_up"),
                        description = c("Asks for a doctor", "Consultation ends",
                                        "Stops waiting")),
    reactions = data.frame(
      event = c("", "start", "start", "start", "start", "start", "start", "start",
                "done", "done", "done", "give_up", "give_up", "give_up", "give_up"),
      action = c("schedule", "set", "end", "set", "set", "schedule", "schedule", "remove",
                 "set", "release", "end", "set", "set", "set", "end"),
      target = c("start", "c_visit", "", "got", "waited", "done", "give_up", "give_up",
                 "c_visit", "doctors", "", "left", "c_visit", "q_visit", ""),
      expression = c("0", "c_nurse", "", "seize(doctors)",
                     paste0("ifelse(had_to_queue(doctors) == 1, queue_time(doctors), 0) * ",
                            per_year), "time + consult",
                     paste0("time + patience_min / ", per_year), "", "c_doctor", "start", "",
                     "ifelse(leave_queue(doctors), 1, 0)", "ifelse(left == 1, c_unseen, 0)",
                     "ifelse(left == 1, -q_unseen, 0)", ""),
      condition = c("", triage, "resolved", "!resolved", "got", "got", "!got && !resolved",
                    "got", "", "", "", "", "", "", "left == 1")),
    outcomes = data.frame(variable = c("c_visit", "q_visit"), kind = c("cost", "qaly"),
                          accrual = "instant", description = c("Costs", "QALYs")),
    scenarios = data.frame(scenario = "Four doctors", input = "n_doctors", value = 4)
  )
}
