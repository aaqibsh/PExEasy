# PExEasy views: the guided view, an adaptation of the expert view ----------

# The app has one user interface and one server, and two views (D85). The
# view is a class on the page that pex-app.js sets from a cookie: the expert
# view (the master) shows every option and no guided note; the guided view
# shows the notes and hides the expert-only options. A note holds text only,
# and an option is hidden, never removed, so both views have the same inputs,
# and the server, which never learns the view, gives the same results in
# both. Everything that makes the guided view is in this file and in the
# rules for .pex-guided and .pex-expert in pex.css.

# The guided notes, one per step or page, each a set of paragraphs. They say
# only what the app does.
.pex_guided_text <- list(
  start = c(
    paste("This view adds notes like this one to each step and hides a few advanced",
          "options. Both views build the same models and give the same results; switch",
          "between them at the top of the page."),
    paste("To begin, open an example to see a finished model. Build a model step by step",
          "asks in plain words about the disease, the people and the numbers from studies,",
          "and builds a Markov model or a patient-level simulation to check and change. Start",
          "a new model asks for the",
          "states, the strategies and the time frame (for a decision tree, the nodes and the",
          "strategies) and builds an outline to fill in. Then work through the steps on the",
          "left in order: the Status panel lists what is still missing, and the results",
          "update as you edit."),
    "Save (top right) keeps the model in a file that you can open here later to continue."),
  settings = c(
    paste("The cycle length should be short enough that people rarely have more than one",
          "event in a cycle: often a year for a chronic disease, or a month for a",
          "fast-moving one. The time horizon should be long enough to show every difference",
          "between the strategies in costs and health, which for a disease that shortens",
          "life is usually a lifetime."),
    paste("Keep the trapezoidal correction unless your guidelines say otherwise. Take the",
          "discount rates and the willingness to pay per QALY from the guidelines you",
          "report to, and choose the comparator, usually current care."),
    paste("A patient-level simulation has no cycles or time horizon: each patient is",
          "followed until a reaction ends their simulation. Start with a few hundred",
          "patients while you build the model, then use enough for the Monte Carlo errors",
          "under Results > Simulated patients to be small next to the differences between",
          "the strategies."),
    paste("A decision tree has no time: it has no cycles, time horizon or discounting, so",
          "only the willingness to pay, the currency and the comparator apply.")),
  states = c(
    paste("List every state a person can be in, including death: each person is in",
          "exactly one state in each cycle. Start with few states; you can add more later,",
          "and renaming a state updates the whole model."),
    paste("Tick Dead for the state of death. In a Markov model, also give the share of the",
          "cohort that starts in each state (the shares add up to 1), and leave the last",
          "column blank unless a formula uses the time spent in a state (see Help).")),
  tree = paste(
    "List the nodes in the order of the tree: first the node where everyone starts, such as",
    "the attack or the test, then the branches of each node, such as relief and no relief,",
    "and the branches of those. A node with branches is a chance node: each person there",
    "takes one of its branches. A node without branches ends a path. Check in the diagram",
    "that each node branches from the right node."),
  strategies = paste(
    "List the strategies you compare: usually current care and one or more new options.",
    "A new row starts as a copy of the first strategy, so that you change only what",
    "differs: its transitions or survival curves, costs and utilities (in a decision tree,",
    "its probabilities, costs and effects). Choose the comparator in 2. Settings."),
  parameters = c(
    paste("Enter every number the model uses as a parameter, with a short name, and say",
          "in the Source column where it comes from (a study, a database or an assumption):",
          "the report, the methods and the CHEERS checklist show it. Formulas then use the",
          "names. A probability must",
          "cover one cycle, or, in a decision tree, the episode the tree covers: convert a",
          "rate, or a probability over another period, with a calculation (see Help)."),
    paste("For the probabilistic analysis, give each uncertain parameter a distribution",
          "and a standard error; when a study reports a confidence interval, the",
          "calculator below gives the standard error. For the one-way analysis, give a low",
          "and a high value, or fill them from the distributions."),
    paste("Calculations combine parameters in a formula, such as a probability from a",
          "rate. A lookup table holds values that change with age or time, such as a life",
          "table.")),
  events = c(
    paste("List the events that can happen to a patient: usually the start of the",
          "simulation, the events of the disease, such as a progression, and death. An",
          "event happens only when a reaction schedules it, at the time the reaction",
          "gives."),
    paste("Events that fall at the same time happen in the order of this list, so put",
          "death last unless it should come first."),
    paste("Most simulations need no resources. Add one when the patients compete for",
          "something in short supply, such as beds: give its number of units, take a unit",
          "in a reaction with seize(), give it back with the action Release a resource,",
          "and tick Patients share the resources in 2. Settings, so that a patient who",
          "finds no unit free waits in its queue.")),
  items = c(
    paste("Items are the values each patient has: their characteristics, such as an age,",
          "the times drawn for their events, and their current utility and cost. Give",
          "each item a formula: a random draw, such as a time to death drawn from a",
          "distribution, gives each patient a value of their own."),
    paste("An item for each patient in each strategy can differ between the strategies,",
          "as a treatment effect does, and the reactions can change it at events. Tick",
          "Kept for each patient to see its last value in the patient data.")),
  reactions = c(
    paste("The reactions at the start schedule each patient's first events, at the times",
          "of items or formulas. At each event, set the items that change, such as the",
          "utility, schedule the events that become possible, and end the patient's",
          "simulation at death."),
    paste("Then list the outcomes: a utility counted over time gives QALYs, a cost per",
          "year counted over time gives costs, and a one-off cost that a reaction sets",
          "is counted at its event. Life years are counted for every patient. Press Run",
          "simulation in the Status panel to see the results; in the web version, it gives",
          "the files that run the simulation on your computer.")),
  transitions = c(
    paste("For each strategy, enter the probability of moving from each state (row) to",
          "each state (column) within one cycle, as a number or a formula of parameters",
          "and calculations. Each row adds up to 1: write C in one cell of the row,",
          "usually the one for staying in the same state, and it takes the rest."),
    paste("Dead leads only to itself. The diagram below shows the transitions you entered:",
          "check that each arrow is expected and that none is missing."),
    paste("When a state has two or more ways out, such as progression and death, and you know",
          "the probability of each on its own (from a survival curve of each, say), write",
          "competing_prob(p_progress, p_death) for progression and",
          "competing_prob(p_death, p_progress) for death, so that no one is counted twice. If",
          "you know the shares of people who left by each way during a study,",
          "rescale_competing() turns them into probabilities in a cycle.")),
  curves = c(
    paste("For each strategy, give one survival curve for each alive state, as a formula",
          "of time in years. With the states progression-free, progressed and dead, the",
          "curves are progression-free survival and overall survival. Use curves fitted to",
          "patient data (6a fits them) or published parameters."),
    paste("Check the plot: each curve falls over time, and progression-free survival is",
          "never above overall survival (the model lowers a curve that is, with a",
          "warning).")),
  probabilities = paste(
    "For each strategy, give each branch the chance that a person at its node takes it, from",
    "a trial or the literature. The branches of a node add up to 1, so write C in one of",
    "them. The strategies share the tree; where they differ, such as in the chance of relief",
    "with each drug, their probabilities differ."),
  fit = c(
    paste("Fit survival curves when you have patient data, in a file with a time and an",
          "event for each person, or a published Kaplan-Meier curve, whose points rebuild",
          "the patient data. Compare the fits by their AIC and by whether their survival",
          "after the end of the data is plausible: the choice matters most where there are",
          "no data. A cure model adds a cure fraction, the share of people who never have",
          "the event: choose one only where the data level off and other evidence makes a",
          "cure plausible. A spline curve follows the data's hazard more closely where no",
          "distribution does, with a parameter for each knot; fewer knots extrapolate more",
          "steadily."),
    paste("If a publication gives a curve's parameters rather than the data, type them",
          "under A curve from its parameters. Check that its parametrisation is the one",
          "written beside the boxes, and that the median in the note is the",
          "publication's: a curve typed in months as if in years, or with another",
          "software's parameters, looks like any other curve."),
    paste("To read a published curve, show its figure under Read the curve off its figure:",
          "set the axes with four clicks and check them with the pointer. Then choose Trace a",
          "curve and click the curve, or click it at both ends of each drop; check the points",
          "drawn against the curve, as a trace can lose a curve that is hidden or dashed,",
          "or follow another of a close colour where they meet."),
    paste("Then add the curve you choose: its parameters, with their uncertainty, go into",
          "5. Parameters, and its formula into the survival curve or transition of a",
          "strategy.")),
  values = c(
    paste("For each strategy and state, enter the utility, a quality-of-life weight per",
          "year (1 is full health and 0 a state as bad as death), and the cost in each cost",
          "category, per cycle or per year as the category says (Costs in the states, in",
          "the table of cost categories). The dead state usually has neither."),
    paste("One-off values are for events such as surgery or death: they count once for",
          "each person who moves into the state.")),
  tree_values = paste(
    "Give each node the costs and effects of the people who reach it: the cost of each",
    "strategy's treatment at the first node, the cost of an emergency visit at its node, the",
    "QALYs of each outcome. A tree counts each value once, so a value over a period is its",
    "total: a day in full health is 1 / 365.25 QALYs."),
  check = c(
    paste("Fix every error: the model does not run until they are fixed. Read each",
          "warning: it may be intended, or it may point to a mistake, such as a parameter",
          "that no formula uses."),
    paste("Then go through the checklist below: it lists what the model still needs before",
          "its results are used, such as the source of each parameter.")),
  results = c(
    paste("The totals are the discounted costs and QALYs per person over the time horizon.",
          "A strategy is cost-effective compared with another when its incremental net",
          "monetary benefit is positive; when it costs more and gives more QALYs, that is",
          "when its ICER, the extra cost per QALY gained, is below the willingness to",
          "pay."),
    paste("The incremental analysis puts the strategies in order of cost and sets aside",
          "the dominated ones, which cost more for fewer QALYs or give QALYs at a higher",
          "cost than a more effective strategy. The cohort trace shows where people are in",
          "each cycle: check that it is what you expect, for example that most people have",
          "died by the end of a lifetime horizon."),
    paste("In a patient-level simulation, the totals are means over the simulated",
          "patients. Simulated patients gives their Monte Carlo errors, which shrink as",
          "patients are added, and the number of each event per patient: check that the",
          "events happen as often as you expect."),
    paste("In a decision tree, nothing is discounted: the totals are the costs and QALYs of",
          "the paths, weighted by their probabilities. Paths lists each path with its",
          "probability: check that each path and its probability are what you expect.")),
  dsa = paste(
    "The one-way analysis sets each parameter to its low and then its high value, the",
    "others staying at their base values. The parameters at the top of the tornado",
    "diagram change the result most: they need the best evidence. The threshold analysis",
    "finds the value of one parameter at which the decision changes."),
  twoway = paste(
    "The map shows the strategy with the highest net monetary benefit for each pair of",
    "values of the two parameters: the decision changes where the colour changes. The",
    "other maps show by how much a strategy's net benefit differs from the comparator's",
    "and, with samples at each point, how likely it is to be cost-effective."),
  scenarios = paste(
    "A scenario runs the model again with other assumptions, such as a shorter time",
    "horizon or another source for a parameter. Use scenarios for choices that a range of",
    "values cannot describe."),
  subgroups = paste(
    "A subgroup analysis shows how the results differ between groups of people, such as",
    "age groups: it describes heterogeneity, not uncertainty. Each subgroup is the base",
    "case with its own values, run as a model of its own; the population's results are",
    "the subgroups' results weighted by their shares. The population's ICER comes from",
    "its mean costs and QALYs, not from the subgroups' ICERs, and can differ from the",
    "base case when the base case uses average characteristics."),
  psa = c(
    paste("The probabilistic analysis draws each parameter with a distribution at random,",
          "many times, and runs the model each time. Use at least 1,000 samples, and check",
          "under Convergence that the results have settled. Choose a scenario to see how",
          "uncertain the decision is under its assumptions."),
    paste("On the cost-effectiveness plane, each point is one sample, and points below the",
          "dashed line of the willingness to pay are cost-effective. The acceptability",
          "curves give the share of samples in which each strategy has the highest net",
          "monetary benefit, at each willingness to pay.")),
  export = paste(
    "Save the model to continue later: the file keeps every input and setting. The report",
    "documents the model and its results for reviewers, and the methods file describes",
    "what the model does, in sentences and equations, for a paper. In the web version, a",
    "link shares the model with others.")
)

# A guided note: shown only in the guided view.
.pex_guided <- function(key, title = "What to do here") {
  text <- .pex_guided_text[[key]]
  if (is.null(text)) stop("No guided note named '", key, "'.", call. = FALSE)
  shiny::div(class = "pex-guided", `data-pex-guide` = key,
             shiny::p(class = "pex-guided-title", title),
             lapply(text, shiny::p))
}

# The options hidden in the guided view, and why (D85).
.pex_expert_options <- data.frame(
  option = c("correlations", "value_of_information", "r_script", "accumulate", "transitions",
             "cycle_after"),
  reason = c(paste("they come from the covariance matrix of a regression or the samples",
                   "of a Bayesian analysis"),
             paste("they inform decisions about further research, after the standard",
                   "results of the PSA"),
             "for R users",
             "a convention; the default, forward from each event, is the usual one",
             paste("transitions are usually probabilities per cycle; yearly rates suit models",
                   "with short-lived states that people pass through within a cycle"),
             paste("most models keep one cycle length; shorter cycles at the start suit",
                   "early events, with probabilities written from rates")))

# An expert-only element: hidden in the guided view, never removed, so its
# inputs keep their values and work as in the expert view.
.pex_expert <- function(tag, option) {
  if (!option %in% .pex_expert_options$option) {
    stop("No expert-only option named '", option, "'.", call. = FALSE)
  }
  shiny::tagAppendAttributes(tag, class = "pex-expert", `data-pex-option` = option)
}

# The expert-only options a model uses, with where they are, for the Status
# panel of the guided view. `model` holds its analysis settings; `evppi_se`
# is the box of the EVPPIs' standard errors, which the report and methods
# downloads follow and the model does not keep.
.pex_expert_options_used <- function(model, evppi_se = FALSE) {
  psa <- "(Sensitivity > Probabilistic (PSA))"
  des <- identical(model$type, "des")
  used <- c(
    # Only simulations use this setting.
    if (des && identical(model$settings$accumulate, "backward")) {
      "values that accrue over time counted backward (Build > 2. Settings)"
    },
    if (.pex_rates_model(model)) "transitions given as yearly rates (Build > 2. Settings)",
    if (nrow(model$correlations) > 0L) {
      "correlations between parameters (Build > 5. Parameters)"
    },
    if (nrow(model$samples) > 0L) "sets of samples for the PSA (Build > 5. Parameters)",
    if (nrow(model$parameter_groups) > 0L) {
      paste("groups of parameters for the value of information", psa)
    },
    if (!is.na(model$analysis_settings$population_people)) {
      paste("a population for the value of information", psa)
    },
    if (evppi_se) paste("standard errors of the value of information by parameter", psa))
  if (is.null(used)) character(0) else used
}

# The switch between the views in the menu bar. Plain buttons, not Shiny
# inputs: the server never learns the view. pex-app.js marks the current one.
.pex_view_switch <- function() {
  button <- function(view, label) {
    shiny::tags$button(type = "button", class = "btn btn-outline-secondary",
                       `data-pex-view` = view, `aria-pressed` = "false", label)
  }
  shiny::div(class = "btn-group btn-group-sm pex-view-switch", role = "group",
             `aria-label` = "View", button("guided", "Guided"), button("expert", "Expert"))
}

# The dialogue that asks for a view on the first visit; pex-app.js opens it
# when no view has been chosen yet. It can be closed without choosing (D85,
# D143): the page keeps the expert view, and the dialogue asks again on the next
# visit, until a view is chosen here or at the top of the page.
.pex_welcome <- function() {
  shiny::div(
    id = "pex-welcome", class = "modal fade", tabindex = "-1", role = "dialog",
    `aria-modal` = "true", `aria-labelledby` = "pex-welcome-title",
    `aria-describedby` = "pex-welcome-text",
    shiny::div(
      class = "modal-dialog modal-dialog-centered",
      shiny::div(
        class = "modal-content",
        shiny::div(class = "modal-header",
                   shiny::h5(id = "pex-welcome-title", class = "modal-title",
                             "Welcome to PExEasy"),
                   shiny::tags$button(type = "button", class = "btn-close",
                                      `data-bs-dismiss` = "modal",
                                      `aria-label` = "Close, keeping the expert view")),
        shiny::div(id = "pex-welcome-text", class = "modal-body",
                   shiny::p("PExEasy has two views of the same app. The guided view",
                            "explains each step and hides a few advanced options; the",
                            "expert view shows every option, with less text."),
                   shiny::p("Both build the same models and give the same results, and",
                            "you can switch at any time at the top of the page."),
                   if (isTRUE(getOption("pexeasy.web"))) {
                     shiny::p("Your models stay on your computer: PExEasy runs in this page",
                              "and sends them nowhere. Help > About PExEasy says more, with",
                              "the licence and how to report a problem.")
                   }),
        shiny::div(class = "modal-footer",
                   shiny::tags$button(type = "button", class = "btn btn-primary",
                                      `data-pex-view` = "guided", "Guided view"),
                   shiny::tags$button(type = "button", class = "btn btn-outline-primary",
                                      `data-pex-view` = "expert", "Expert view")))))
}
