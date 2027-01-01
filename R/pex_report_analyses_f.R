# PExEasy model report: the results and analyses sections ----------------------

# The repeated runs of a simulation: how they were run, the summary of their
# results and the ICER of each strategy against the comparator in each run
# (the cost, with one strategy).
.pex_report_replicate <- function(replicate) {
  st <- replicate$model$settings
  s <- summary(replicate)
  comparator <- attr(s, "comparator")
  others <- setdiff(replicate$model$strategies$name, comparator)
  outcome <- if (length(others) > 0L) "icer" else "cost"
  plots <- lapply(if (length(others) > 0L) others else comparator, function(k) {
    alt <- if (outcome == "icer") paste0("ICER of ", k, " versus ", comparator) else
      paste("Cost of", k)
    .pex_html_plot(function() pex_plot_replicate(replicate, outcome, k),
                   paste(alt, "in each run, for each number of patients"))
  })
  text <- paste0(
    "The base case was run ", replicate$n, " times for each number of patients, each run ",
    "with other patients and every parameter at its base-case value: the spread of a result ",
    "between the runs is its Monte Carlo error, which more patients reduce. Discounted means ",
    "per patient; SD is the standard deviation over the runs and CV the coefficient of ",
    "variation (100 \u00d7 SD / |mean|).",
    if (length(others) > 0L) {
      paste0(" Incremental results are against ", comparator, ", the INMB at ",
             .pex_money(st$wtp, st$currency), " per QALY.")
    })
  c("<h2>Monte Carlo error</h2>", paste0("<p>", .pex_xml(text), "</p>"),
    .pex_html_table(.pex_replicate_table(s), "lllrrr"), unlist(plots))
}

.pex_report_results <- function(res) {
  if (res$model$type == "des") return(.pex_report_des_results(res))
  if (res$model$type == "decision_tree") return(.pex_report_tree_results(res))
  s <- res$summary
  cc <- res$costs_by_category
  c("<h2>Results</h2>",
    .pex_html_table(data.frame(Strategy = s$strategy, Cost = .pex_fmt_cost(s$cost_undisc),
                               QALYs = .pex_fmt_small(s$qaly_undisc),
                               `Life years` = .pex_fmt_small(s$ly_undisc), check.names = FALSE),
                    "lrrr", caption = "Results without discounting"),
    .pex_html_table(data.frame(Strategy = cc$strategy, `Cost category` = cc$category,
                               Cost = .pex_fmt_cost(cc$cost),
                               `Cost without discounting` = .pex_fmt_cost(cc$cost_undisc),
                               check.names = FALSE),
                    "llrr", caption = "Costs by category"),
    .pex_report_outcomes(res),
    .pex_report_perspectives(res),
    .pex_report_nnt(res),
    .pex_report_by_state(res),
    "<h3>Cohort trace</h3>",
    .pex_html_plot(function() pex_plot_trace(res), "Share of the cohort in each state over time",
                   height = if (nrow(s) <= 3L) 4.5 else 7.5),
    .pex_report_survival(res),
    .pex_report_targets(res),
    if (nrow(s) > 1L) .pex_report_horizon(res),
    .pex_report_severity(res),
    .pex_report_budget(res))
}

# The severity of the condition (D223), when the model's analysis settings
# give the general population's expected QALYs.
.pex_report_severity <- function(res) {
  if (!isTRUE(is.finite(res$model$analysis_settings$general_qalys))) return(NULL)
  sev <- tryCatch(pex_severity(res), error = function(e) conditionMessage(e))
  if (is.character(sev)) {
    return(c("<h3>Severity of the condition</h3>",
             paste0("<p>", .pex_xml(sub("^pex_severity\\(\\): ", "", sev)), "</p>")))
  }
  c("<h3>Severity of the condition</h3>",
    paste0("<p>", .pex_xml(.pex_severity_note(sev)), "</p>"),
    .pex_html_table(.pex_severity_table(sev), "lr", caption = "QALY shortfall"),
    if (nrow(sev$comparison) > 0L) {
      .pex_html_table(.pex_severity_comparison_table(sev), "lrrrrrr",
                      caption = paste0("Compared with ", sev$comparator,
                                       ", the QALYs weighted by ", format(sev$weight)))
    })
}

# The discounted results by health state with each state's share of the
# increments (D197), then the undiscounted life years, the mean time in each
# state, as clinical outcomes (D199).
.pex_report_by_state <- function(res) {
  table_of <- function(outcome, caption, discounted = TRUE) {
    tab <- .pex_by_state_text(pex_by_state(res, outcome, discounted = discounted,
                                           shares = discounted), outcome)
    .pex_html_table(tab, paste0("l", strrep("r", ncol(tab) - 1L)), caption = caption)
  }
  tables <- paste0("The first three tables are discounted; the last gives the life years ",
                   "without discounting, the mean time spent in each state, to compare with ",
                   "clinical studies.")
  note <- if (res$model$type == "des") {
    paste0("<p>Per patient. ", tables, " The states are the values of the item ",
           .pex_xml(res$model$settings$state_item), ": a time between two events counts for ",
           "the state the patient is in during it, and a value counted at an event for the ",
           "state after the event.</p>")
  } else {
    paste0("<p>", tables, " Life years are the time spent in each state; QALYs and costs ",
           "on entry count for the state entered.</p>")
  }
  c("<h3>Results by health state</h3>",
    note,
    table_of("qaly", "QALYs by health state"),
    table_of("ly", "Life years by health state"),
    table_of("cost", "Costs by health state"),
    table_of("ly", "Life years by health state, undiscounted (clinical outcomes)", FALSE))
}

# A table of pex_by_state() as text, as the app and the report show it:
# costs with the decimals of the table's values, QALYs and life years with
# enough decimals for the smallest (D120), the shares of the absolute
# increments (D197) to one decimal.
.pex_by_state_text <- function(tab, outcome) {
  share <- endsWith(names(tab), ", % of absolute increment")
  values <- !share & seq_along(tab) > 1L
  cost_digits <- .pex_cost_digits(unlist(tab[values]))
  tab[values] <- lapply(tab[values],
                        if (outcome == "cost") \(v) .pex_fmt(v, cost_digits) else .pex_fmt_small)
  tab[share] <- lapply(tab[share], \(v) .pex_fmt(v, 1))
  names(tab)[1L] <- "Health state"
  tab
}

# The survival summary as shown in the app and the report. A simulation's
# curves have no share at the end (D168): their mean is over the whole
# simulation.
.pex_survival_table <- function(sv) {
  median <- ifelse(is.na(sv$median), "Not reached", .pex_fmt(sv$median, 2))
  if (all(is.na(sv$at_end))) {
    return(data.frame(Curve = sv$curve, Strategy = sv$strategy, `Median (years)` = median,
                      `Mean (years)` = .pex_fmt(sv$mean, 2), check.names = FALSE))
  }
  data.frame(Curve = sv$curve, Strategy = sv$strategy, `Median (years)` = median,
             `Mean over the time horizon (years)` = .pex_fmt(sv$mean, 2),
             `At the end of the time horizon` = paste0(.pex_fmt(100 * sv$at_end, 1), "%"),
             check.names = FALSE)
}

.pex_survival_note <- paste(
  "The median is the time when a curve first reaches 50% (\"Not reached\": it stays above",
  "50% over the time horizon): in a partitioned survival model, solved from the curves'",
  "formulas, except for curves built cycle by cycle; otherwise with straight lines between",
  "the cycle boundaries. The mean",
  "is the time under the curve over the time horizon, undiscounted, with the model's",
  "half-cycle correction: for overall survival, the undiscounted life years.")

.pex_survival_note_des <- paste(
  "The median is the first time when the share of patients whose simulation has not ended",
  "is 50% or less. The mean is the area under the curve, the mean time until the simulation",
  "of a patient ends, undiscounted: the undiscounted life years when the first event of",
  "each patient is at time 0.")

# The comparison with observed survival as shown in the app and the report.
.pex_observed_table <- function(cmp) {
  data.frame(Curve = cmp$curve, Strategy = cmp$strategy, `Points compared` = cmp$points,
             `Last observed time (years)` = .pex_fmt(cmp$last_time, 2),
             `Largest difference (percentage points)` = .pex_fmt(100 * cmp$largest_difference, 1),
             `At time (years)` = .pex_fmt(cmp$at_time, 2), check.names = FALSE)
}

.pex_observed_note <- paste(
  "Each curve of the model, joined by straight lines between the cycle boundaries, is compared",
  "with the observed points within the time horizon. The largest difference is the model's",
  "survival minus the observed survival where they differ most, in percentage points.")

.pex_observed_note_des <- paste(
  "The step curve of each strategy is compared with the observed points up to the time its",
  "last simulation ends. The largest difference is the simulated survival minus the",
  "observed survival where they differ most, in percentage points.")

.pex_report_survival <- function(res) {
  sv <- pex_survival_summary(res)
  n_curves <- nrow(sv) / nrow(res$summary)
  cmp <- pex_compare_observed(res)
  des <- res$model$type == "des"
  tab <- .pex_survival_table(sv)
  c("<h3>Survival</h3>",
    paste0("<p>", .pex_xml(if (des) .pex_survival_note_des else .pex_survival_note), "</p>"),
    .pex_html_table(tab, paste0("ll", strrep("r", ncol(tab) - 2L)),
                    caption = "Survival of each strategy"),
    .pex_html_plot(function() pex_plot_survival(res), "Survival curves of each strategy",
                   height = if (n_curves <= 3L) 4.5 else 7.5),
    if (nrow(cmp) > 0L) {
      c(paste0("<p>", .pex_xml(if (des) .pex_observed_note_des else .pex_observed_note),
               "</p>"),
        .pex_html_table(.pex_observed_table(cmp), "llrrrr",
                        caption = "The model compared with observed survival"))
    })
}

# The comparison of the base case with the calibration targets that can be
# used, when there are any.
.pex_report_targets <- function(res) {
  cmp <- pex_compare_targets(res)
  if (nrow(cmp) == 0L) return(NULL)
  tab <- .pex_targets_table(cmp)
  c("<h3>Calibration targets</h3>",
    paste0("<p>", .pex_xml(.pex_targets_note), "</p>"),
    .pex_html_table(tab, paste0("ll", strrep("r", ncol(tab) - 2L)),
                    caption = "The model compared with the calibration targets"),
    paste0("<p>", .pex_xml(.pex_targets_sum(cmp)), "</p>"),
    .pex_html_plot(function() pex_plot_calibration(res),
                   "Calibration targets and the share of each strategy's cohort in their states",
                   height = .pex_calibration_plot_height(cmp)))
}

# Plots of the calibration have one row of panels for up to three states,
# then two panels a row.
.pex_calibration_plot_height <- function(targets) {
  n <- length(unique(targets$state))
  if (n <= 3L) 4.5 else 1.5 + 3 * ceiling(n / 2)
}

.pex_report_calibration <- function(cal, model) {
  tables <- .pex_calibration_tables(cal)
  table <- function(name, caption) {
    if (is.null(tables[[name]])) return(NULL)
    .pex_html_table(tables[[name]], .pex_calibration_align(tables[[name]], name),
                    caption = caption)
  }
  warnings <- cal$warnings
  c("<h2>Calibration</h2>",
    paste0("<p>", .pex_xml(.pex_calibration_sentence(cal)), " ",
           .pex_xml(.pex_calibration_use_sentence(cal, model)), "</p>"),
    if (length(warnings) > 0L) {
      c("<p>The calibration warned:</p>", "<ul>",
        paste0("<li>", .pex_xml(paste0(toupper(substr(warnings, 1L, 1L)),
                                       substring(warnings, 2L))), "</li>"),
        "</ul>")
    },
    table("parameters", "Calibrated parameters"),
    table("targets", "The targets at the start and at the calibrated values"),
    table("searches", "Each search"),
    .pex_html_plot(function() pex_plot_calibration(cal),
                   paste("Calibration targets and the share of each strategy's cohort in their",
                         "states at the calibrated values (solid) and at the start (dashed)",
                         if (isTRUE(cal$method %in% .pex_bayes_methods)) {
                           "with the 95% posterior predictive interval at each target"
                         }),
                   height = .pex_calibration_plot_height(cal$targets)),
    if (isTRUE(cal$method %in% .pex_bayes_methods)) {
      .pex_html_plot(function() pex_plot_calibration(cal, show = "parameters"),
                     "The prior and posterior of each calibrated parameter",
                     height = 1 + 3 * ceiling(nrow(cal$parameters) / 3))
    })
}

# The budget impact by year, by strategy and by cost category, as shown in
# the app, the report and the print method.
.pex_budget_table <- function(impact) {
  y <- impact$years
  data.frame(Year = y$year, `Current mix` = .pex_fmt(y$cost_current, 0),
             `New mix` = .pex_fmt(y$cost_new, 0), `Budget impact` = .pex_fmt(y$impact, 0),
             `Cumulative impact` = .pex_fmt(y$cumulative_impact, 0), check.names = FALSE)
}

.pex_budget_strategy_table <- function(impact) {
  s <- impact$by_strategy
  data.frame(Year = s$year, Strategy = s$strategy,
             `People starting, current mix` = .pex_fmt(s$people_current, 0),
             `People starting, new mix` = .pex_fmt(s$people_new, 0),
             `Cost, current mix` = .pex_fmt(s$cost_current, 0),
             `Cost, new mix` = .pex_fmt(s$cost_new, 0), check.names = FALSE)
}

.pex_budget_category_table <- function(impact) {
  k <- impact$by_category
  data.frame(Year = k$year, `Cost category` = k$category,
             `Current mix` = .pex_fmt(k$cost_current, 0), `New mix` = .pex_fmt(k$cost_new, 0),
             `Budget impact` = .pex_fmt(k$impact, 0), check.names = FALSE)
}

# The life years and QALYs of each year and the people in each state at the
# end of each year (D206), as shown in the app, the report and the print
# method.
.pex_budget_outcomes_table <- function(impact) {
  o <- impact$outcomes
  fmt <- function(a, b, d) {
    digits <- .pex_small_digits(c(a, b), 1)
    list(.pex_fmt(a, digits), .pex_fmt(b, digits), .pex_fmt(d, digits))
  }
  l <- fmt(o$ly_current, o$ly_new, o$ly_difference)
  q <- fmt(o$qaly_current, o$qaly_new, o$qaly_difference)
  data.frame(Year = o$year, `Life years, current mix` = l[[1L]],
             `Life years, new mix` = l[[2L]], `Life years, difference` = l[[3L]],
             `QALYs, current mix` = q[[1L]], `QALYs, new mix` = q[[2L]],
             `QALYs, difference` = q[[3L]], check.names = FALSE)
}

.pex_budget_states_table <- function(impact) {
  s <- impact$states
  digits <- .pex_small_digits(c(s$people_current, s$people_new), 1)
  data.frame(Year = s$year, State = s$state, `Current mix` = .pex_fmt(s$people_current, digits),
             `New mix` = .pex_fmt(s$people_new, digits),
             Difference = .pex_fmt(s$difference, digits), check.names = FALSE)
}

.pex_budget_note <- paste(
  "The cost of each year, undiscounted, of the people who start each strategy in that year",
  "and in the years before, with the current mix of treatments and with the new mix. Each",
  "year's people follow the model from its start.")

.pex_budget_des_note <- paste(
  "The cost of each year, undiscounted, of the people who start each strategy in that year",
  "and in the years before, with the current mix of treatments and with the new mix. Each",
  "year's people follow the simulation from its start: their cost in a year is the simulated",
  "patients' mean cost in that year of the simulation, and 0 after its last event.")

.pex_budget_tree_note <- paste(
  "The cost of each year of the people who start each strategy in that year, with the",
  "current mix of treatments and with the new mix. A decision tree has no time, so all its",
  "costs are counted in the year people start.")

# The budget impact of the samples of a PSA (D94), as shown in the app, the
# report and the print method.
.pex_budget_psa_table <- function(impact) {
  y <- impact$years
  data.frame(Year = y$year, `Current mix` = .pex_fmt(y$cost_current, 0),
             `New mix` = .pex_fmt(y$cost_new, 0),
             `Budget impact, mean (95% interval)` = .pex_fmt_interval(y$impact, y$impact_lower,
                                                                      y$impact_upper, 0),
             `Cumulative impact, mean (95% interval)` = .pex_fmt_interval(y$cumulative_impact,
                                                                          y$cumulative_lower,
                                                                          y$cumulative_upper, 0),
             `Probability the new mix costs more` = .pex_fmt(y$prob_increase, 3),
             check.names = FALSE)
}

.pex_budget_psa_note <- paste(
  "The budget impact of each sample of the probabilistic sensitivity analysis, with the",
  "people of the budget table and the costs of the sample: the means over the samples, the",
  "95% intervals (2.5th to 97.5th percentiles) and the share of samples in which the new mix",
  "costs more.")

# The budget impact of each scenario by year (D95), with its total over the
# years of the budget and the total's change from the base case, as shown in
# the app, the report and the print method.
.pex_budget_scenarios_table <- function(impact) {
  t <- impact$totals
  y <- impact$years
  by_year <- matrix(.pex_fmt(y$impact, 0), nrow = nrow(t), byrow = TRUE,
                    dimnames = list(NULL, paste("Year", unique(y$year))))
  data.frame(Scenario = t$scenario, by_year, Total = .pex_fmt(t$total_impact, 0),
             `Change from the base case` = .pex_fmt(t$change, 0), check.names = FALSE)
}

# A sentence for each run whose budget impact was not computed (D95).
.pex_budget_scenarios_notes <- function(impact) {
  t <- impact$totals[!is.na(impact$totals$note), , drop = FALSE]
  if (nrow(t) == 0L) return(character(0))
  paste0("Scenario ", .pex_q(t$scenario), ": ", t$note, ".")
}

.pex_budget_scenarios_note <- paste(
  "The budget impact of the base case and of each scenario, undiscounted: the people of the",
  "budget table with the costs of each scenario's model. The total is that of the years of",
  "the budget, and its change is from the base case's.")

# The budget impact of the samples of a PSA (D94) or of each scenario of a
# scenario analysis (D95), `x`, with the budget table of `model`, the model as
# it is now: the table changes no result, so it may have changed since the
# analysis ran. A pex_budget_impact or pex_budget_scenarios, the sentence that
# says why it cannot be computed, or NULL for a simulation (now or when the
# analysis ran) or a model without a budget table.
.pex_analysis_budget <- function(x, model, categories = NULL) {
  if (model$type == "des" || x$model$type == "des" || nrow(model$budget) == 0L) return(NULL)
  tryCatch(pex_budget_impact(x, budget = model$budget, categories = categories,
                             price_changes = model$price_changes,
                             prevalent = model$budget_prevalent),
           error = function(e) {
             msg <- sub("^pex_budget_impact\\(\\): ", "", conditionMessage(e))
             paste0(toupper(substr(msg, 1L, 1L)), substring(msg, 2L))
           })
}

# The budget impact of the samples of a PSA in the report: nothing for a
# simulation, a model without a budget table, or one whose budget impact the
# results already say cannot be computed.
.pex_report_psa_budget <- function(psa, model) {
  b <- .pex_budget(model)
  if (model$type == "des" || nrow(b) == 0L || !is.null(.pex_budget_problem(model, b))) {
    return(NULL)
  }
  bia <- .pex_analysis_budget(psa, model)
  if (is.character(bia)) {
    return(c("<h3>Budget impact</h3>", paste0("<p>", .pex_xml(bia), "</p>")))
  }
  c("<h3>Budget impact</h3>",
    paste0("<p>", .pex_xml(.pex_budget_psa_note), "</p>"),
    .pex_html_table(.pex_budget_psa_table(bia), "rrrrrr",
                    caption = paste0("Budget impact by year over the samples (",
                                     model$settings$currency, ")")),
    .pex_html_plot(function() pex_plot_budget_impact(bia),
                   "Budget impact of each year, mean and 95% interval"))
}

.pex_report_budget <- function(res) {
  model <- res$model
  b <- .pex_budget(model)
  if (nrow(b) == 0L) return(NULL)
  problem <- .pex_budget_problem(model, b, see = "Checks")
  if (!is.null(problem)) {
    return(c("<h3>Budget impact</h3>",
             paste0("<p>", .pex_xml(problem), ", so the budget impact is not shown.</p>")))
  }
  bia <- pex_budget_impact(res)
  cur <- model$settings$currency
  note <- switch(model$type, decision_tree = .pex_budget_tree_note, des = .pex_budget_des_note,
                 .pex_budget_note)
  c("<h3>Budget impact</h3>",
    paste0("<p>", .pex_xml(note), "</p>"),
    .pex_html_table(.pex_budget_table(bia), "rrrrr",
                    caption = paste0("Budget impact by year (", cur, ")")),
    .pex_html_plot(function() pex_plot_budget_impact(bia),
                   "Cost of each year with the current and the new mix"),
    .pex_html_table(.pex_budget_strategy_table(bia), "rlrrrr",
                    caption = "People starting each strategy and their costs"),
    if (!is.null(bia$prevalent)) {
      c(paste0("<p>", .pex_xml(.pex_budget_prevalent_note), "</p>"),
        .pex_html_table(.pex_budget_prevalent_rows_table(model$budget_prevalent), "llrr",
                        caption = "People already in a state at the start"),
        .pex_html_table(.pex_budget_prevalent_table(bia), "rrrr",
                        caption = paste0("Costs of the people already in a state at the start (",
                                         cur, ")")))
    },
    if (length(attr(bia, "categories")) > 1L) {
      .pex_html_table(.pex_budget_category_table(bia), "rlrrr",
                      caption = "Budget impact by cost category")
    },
    .pex_html_table(.pex_budget_outcomes_table(bia), "rrrrrrr",
                    caption = "Life years and QALYs of each year, undiscounted"),
    # The health displaced (D267), at the willingness to pay.
    if (!is.null(bia$outcomes)) {
      d <- pex_health_displaced(bia)
      c(paste0("<p>", .pex_xml(.pex_displaced_text(d, cur)), "</p>"),
        .pex_html_table(.pex_displaced_table(d), "rrrrr", caption = "Health displaced"))
    },
    if (!is.null(bia$states)) {
      .pex_html_table(.pex_budget_states_table(bia), "rlrrr",
                      caption = "People in each state at the end of each year")
    },
    if (nrow(model$price_changes) > 0L) {
      c(paste0("<p>", .pex_xml(.pex_price_changes_note), "</p>"),
        .pex_html_table(.pex_price_changes_table(model$price_changes), "llrr",
                        caption = "Price changes"))
    },
    if (!is.null(bia$scenarios)) {
      table <- .pex_budget_scenarios_table(bia$scenarios)
      notes <- .pex_budget_scenarios_notes(bia$scenarios)
      c(paste0("<p>", .pex_xml(.pex_budget_table_scenarios_note), "</p>"),
        .pex_html_table(table, paste0("l", strrep("r", ncol(table) - 1L)),
                        caption = paste0("Budget impact of each scenario of the budget table (",
                                         cur, ")")),
        if (length(notes) > 0L) paste0("<p>", .pex_xml(paste(notes, collapse = " ")), "</p>"))
    })
}

# The people already in a state at the start (D222): their rows as the report
# and the methods show them, and the part of each year's costs that is theirs
# as the app and the report show it.
.pex_budget_prevalent_rows_table <- function(bp) {
  data.frame(Strategy = bp$strategy, State = bp$state,
             `People, current mix` = .pex_report_num(bp$current),
             `People, new mix` = .pex_report_num(bp$new), check.names = FALSE)
}

.pex_budget_prevalent_table <- function(impact) {
  p <- impact$prevalent
  data.frame(Year = p$year, `Current mix` = .pex_fmt(p$cost_current, 0),
             `New mix` = .pex_fmt(p$cost_new, 0), `Budget impact` = .pex_fmt(p$impact, 0),
             check.names = FALSE)
}

.pex_budget_prevalent_note <- paste(
  "The people already in a state at the start of the budget follow the model from that",
  "state, from its first cycle and without the values counted at the start, and their costs",
  "are part of each year's costs, life years, QALYs and people in each state.")

# The price changes (D214) as shown in the app and the report, in the order
# they hold.
.pex_price_changes_table <- function(pc) {
  pc <- pc[order(pc$strategy, pc$category, pc$year), , drop = FALSE]
  data.frame(Strategy = pc$strategy, `Cost category` = pc$category,
             `From year` = .pex_num_label(pc$year, 6),
             Multiplier = .pex_num_label(pc$multiplier, 4), check.names = FALSE)
}

.pex_price_changes_note <- paste(
  "The costs of these categories change with the year of the budget, whichever year people",
  "started in: from the year given, they are multiplied by the multiplier, until a later",
  "year's change for the same strategy and category. Only the budget impact uses them.")

.pex_budget_table_scenarios_note <- paste(
  "The budget impact with other people starting each strategy: each scenario of the budget",
  "table replaces its rows of the same year and strategy, with the same costs per person.",
  "The total is that of the years of the budget, and its change is from the base case's.")

# Why the budget impact of a model with a budget table `b` (from .pex_budget())
# cannot be computed, or NULL when it can; `see` is where the checks are.
# `extras = FALSE` leaves out the price changes (D214) and the people already
# in a state at the start (D222): the costs a PSA keeps depend on neither.
.pex_budget_problem <- function(model, b, see = "the checks of the model", extras = TRUE) {
  too_long <- .pex_budget_too_long(model, b)
  if (any(!is.na(b$problem))) {
    paste0("The budget table has rows that cannot be used (see ", see, ")")
  } else if (extras && any(!is.na(.pex_price_change_rows(model)$problem))) {
    paste0("The price changes have rows that cannot be used (see ", see, ")")
  } else if (extras && any(!is.na(.pex_budget_prevalent_rows(model)$problem))) {
    paste0("The people already in a state at the start have rows that cannot be used (see ",
           see, ")")
  } else if (!is.null(too_long)) {
    paste("The budget", too_long)
  } else if (length(.pex_cost_names(model)) == 0L) {
    if (model$type == "des") "The simulation has no cost outcomes" else
      "The model has no cost categories"
  }
}

.pex_report_horizon <- function(res) {
  h <- pex_horizon(res)
  cur <- res$model$settings$currency
  c("<h3>Results by time horizon</h3>",
    paste0("<p>The results the model gives when it stops after each ",
           if (res$model$type == "des") "year, with the same discounting. " else
             "cycle, with the same discounting and half-cycle correction. ",
           .pex_xml(.pex_horizon_sentence(h, cur)), "</p>"),
    .pex_html_plot(function() pex_plot_horizon(h, currency = cur),
                   "Incremental net monetary benefit by time horizon"))
}

.pex_report_dsa <- function(dsa, others) {
  model <- dsa$model
  cur <- model$settings$currency
  out <- c("<h2>One-way sensitivity analysis</h2>",
           paste0("<p>Each parameter with a DSA range is set to its low and then its high ",
                  "value, with every other input at its base-case value. The results are ",
                  "incremental net monetary benefits at ",
                  .pex_xml(.pex_money(model$settings$wtp, cur)), " per QALY.</p>"))
  if (length(others) == 0L) return(c(out, "<p>The model has one strategy.</p>"))
  # Confidential parameters' values and ranges are not shown (D277, D417).
  conf <- dsa$model$parameters$name[dsa$model$parameters$confidential %in% TRUE]
  for (k in others) {
    tor <- pex_tornado(dsa, k)
    tor$confidential <- tor$parameter %in% conf
    low <- .pex_report_num(tor$low_value)
    high <- .pex_report_num(tor$high_value)
    low[tor$confidential] <- high[tor$confidential] <- "Confidential"
    out <- c(out,
             paste0("<h3>", .pex_xml(k), " compared with ",
                    .pex_xml(attr(tor, "comparator")), "</h3>"),
             .pex_html_plot(function() pex_plot_tornado(tor, currency = cur),
                            paste("Tornado diagram for", k),
                            height = 1.8 + 0.3 * min(nrow(tor), 15L)),
             .pex_html_table(data.frame(Parameter = tor$parameter,
                                        Description = tor$description,
                                        `Low value` = low, `High value` = high,
                                        `INMB at low` = .pex_fmt(tor$low_result, 0),
                                        `INMB at high` = .pex_fmt(tor$high_result, 0),
                                        check.names = FALSE),
                             "llrrrr"))
  }
  out
}

.pex_report_threshold <- function(thresholds) {
  out <- c("<h2>Threshold analysis</h2>",
           paste0("<p>The values of one parameter at which a strategy's incremental net ",
                  "monetary benefit against the comparator is 0, with every other input ",
                  "at its base-case value: where the decision changes.</p>"))
  for (th in thresholds) {
    note <- .pex_same_patients_note(th)
    out <- c(out,
             paste0("<h3>", .pex_xml(th$parameter), ": ", .pex_xml(th$intervention),
                    " compared with ", .pex_xml(th$comparator), "</h3>"),
             paste0("<p>", .pex_xml(.pex_threshold_sentence(th)), "</p>"),
             if (!is.null(note)) paste0("<p>", .pex_xml(note), "</p>"),
             .pex_html_plot(function() pex_plot_threshold(th),
                            paste("Net monetary benefit of", th$intervention, "against",
                                  th$parameter)))
  }
  out
}

# The optimal strategy over each range: the sentences, the bars of every
# parameter (with several) and every strategy's net benefit over the range
# of each parameter that changes the optimal strategy (or of the only one).
.pex_report_oneway <- function(oneways) {
  out <- c("<h2>Optimal strategy over each parameter's range</h2>",
           paste0("<p>The strategy with the highest net monetary benefit as one parameter ",
                  "at a time takes values across its range, every other input at its ",
                  "base-case value.</p>"))
  for (ow in oneways) {
    s <- .pex_oneway_sentences(ow)
    note <- .pex_same_patients_note(ow)
    pars <- ow$parameters$parameter
    each <- if (length(pars) == 1L) pars else unique(ow$changes$parameter)
    out <- c(out, paste0("<p>", .pex_xml(s[1L]), "</p>"),
             paste0("<ul>", paste0("<li>", .pex_xml(s[-1L]), "</li>", collapse = ""), "</ul>"),
             if (!is.null(note)) paste0("<p>", .pex_xml(note), "</p>"),
             if (length(pars) > 1L) {
               .pex_html_plot(function() pex_plot_oneway(ow),
                              "Optimal strategy over each parameter's range",
                              height = max(3.5, 1.8 + 0.3 * length(pars)))
             },
             unlist(lapply(each, function(par) {
               .pex_html_plot(function() pex_plot_oneway(ow, par),
                              paste("Net monetary benefit of every strategy over", par))
             })))
  }
  out
}

.pex_report_twoway <- function(twoways) {
  out <- c("<h2>Two-way sensitivity analysis</h2>",
           paste0("<p>The strategy with the highest net monetary benefit when two ",
                  "parameters change together, every other input at its base-case ",
                  "value or, in a two-way PSA, drawn in samples.</p>"))
  for (tw in twoways) {
    note <- .pex_same_patients_note(tw)
    k <- tw$base$optimal
    out <- c(out, paste0("<h3>", .pex_xml(tw$x), " and ", .pex_xml(tw$y), "</h3>"),
             paste0("<p>", .pex_xml(.pex_twoway_sentence(tw)), "</p>"),
             if (!is.null(note)) paste0("<p>", .pex_xml(note), "</p>"),
             .pex_html_plot(function() pex_plot_twoway(tw),
                            paste("Optimal strategy over", tw$x, "and", tw$y),
                            height = 5.5),
             # A two-way PSA (D203): the probability of the base case's
             # optimal strategy, as the sentence gives its range.
             if (isTRUE(tw$n_sim > 0L)) {
               .pex_html_plot(function() pex_plot_twoway(tw, "probability", k),
                              paste("Probability that", k, "is cost-effective over", tw$x,
                                    "and", tw$y),
                              height = 5.5)
             })
  }
  out
}

# The scenario analysis: the changes of each scenario, each strategy compared
# with the comparator in every scenario, the warnings and the budget impact
# of each scenario with the budget table of the report's model (`current`),
# which may have changed since the scenarios ran.
.pex_report_scenarios <- function(sc, others, current) {
  model <- sc$model
  cur <- model$settings$currency
  rows <- model$scenarios[model$scenarios$scenario %in% sc$runs$scenario, , drop = FALSE]
  out <- c("<h2>Scenario analysis</h2>",
           paste0("<p>Each scenario is the base case with the changes listed here, run as a ",
                  "model of its own. Results are compared with ", .pex_xml(.pex_comparator(model)),
                  " at ", .pex_xml(.pex_money(model$settings$wtp, cur)), " per QALY.</p>"),
           .pex_html_table(data.frame(Scenario = rows$scenario, Change = rows$input,
                                      Value = rows$value),
                           caption = "Scenarios", code = 3L))
  if (length(others) == 0L) {
    return(c(out, "<p>The model has one strategy.</p>", .pex_report_scenarios_budget(sc, current)))
  }
  for (k in others) {
    cmp <- pex_compare_scenarios(sc, k)
    out <- c(out,
             paste0("<h3>", .pex_xml(k), " compared with ", .pex_xml(cmp$comparator[1L]),
                    "</h3>"),
             .pex_html_plot(function() pex_plot_scenarios(cmp, currency = cur),
                            paste("Incremental net monetary benefit of", k, "by scenario"),
                            height = min(8, 1.6 + 0.45 * nrow(cmp))),
             .pex_html_table(data.frame(Scenario = cmp$scenario,
                                        `Inc. cost` = .pex_fmt_cost(cmp$inc_cost),
                                        `Inc. QALYs` = .pex_fmt_small(cmp$inc_qaly),
                                        ICER = .pex_fmt(cmp$icer, 0),
                                        INMB = .pex_fmt(cmp$inmb, 0),
                                        `Change in INMB` = .pex_fmt(cmp$inmb_change, 0),
                                        Quadrant = cmp$quadrant, check.names = FALSE),
                             "lrrrrrl"))
  }
  chk <- .pex_scenario_checks_shown(sc$checks)
  c(out, if (nrow(chk) > 0L) {
    .pex_html_table(data.frame(Scenario = chk$scenario, Section = chk$section,
                               Warning = chk$message),
                    caption = "Warnings from the scenarios")
  }, .pex_report_scenarios_budget(sc, current))
}

# The scenarios' warnings as the report and the app show them: without those
# about the budget table, which were those of the table when the scenarios
# ran. The budget impact of each scenario says, with the table as it is now,
# which scenarios it cannot compute (D95).
.pex_scenario_checks_shown <- function(checks) {
  checks[!checks$section %in% c("Budget table", "Price changes", "Budget scenarios",
                                "People already in a state"), , drop = FALSE]
}

# The budget impact of each scenario in the report (D95): nothing for a
# simulation, a model without a budget table, or one whose budget impact the
# results already say cannot be computed.
.pex_report_scenarios_budget <- function(sc, model) {
  b <- .pex_budget(model)
  if (model$type == "des" || nrow(b) == 0L || !is.null(.pex_budget_problem(model, b))) {
    return(NULL)
  }
  bia <- .pex_analysis_budget(sc, model)
  if (is.character(bia)) {
    return(c("<h3>Budget impact</h3>", paste0("<p>", .pex_xml(bia), "</p>")))
  }
  table <- .pex_budget_scenarios_table(bia)
  notes <- .pex_budget_scenarios_notes(bia)
  c("<h3>Budget impact</h3>",
    paste0("<p>", .pex_xml(.pex_budget_scenarios_note), "</p>"),
    .pex_html_table(table, paste0("l", strrep("r", ncol(table) - 1L)),
                    caption = paste0("Budget impact of each scenario by year (",
                                     model$settings$currency, ")")),
    if (length(notes) > 0L) paste0("<p>", .pex_xml(paste(notes, collapse = " ")), "</p>"),
    .pex_html_plot(\() pex_plot_budget_impact(bia), "Total budget impact of each scenario",
                   height = min(8, 1.6 + 0.45 * nrow(bia$totals))))
}

# The subgroups (D87): what each changes, and each strategy compared with the
# comparator in every subgroup and in the population. With one strategy there
# is nothing to compare, so the results per person are listed.
.pex_report_subgroups <- function(sg, others) {
  model <- sg$model
  cur <- model$settings$currency
  sgs <- model$subgroups
  sv <- model$subgroup_values
  runs <- sg$runs
  n <- nrow(sgs)
  out <- c("<h2>Subgroups</h2>",
           paste0("<p>Each subgroup is the base case with the changes listed here, run as a ",
                  "model of its own. The population's costs, QALYs and life years are the ",
                  "subgroups' results weighted by their shares, and its ICER is that of these ",
                  "means, not a mean of the subgroups' ICERs.",
                  if (length(others) > 0L) {
                    paste0(" Results are compared with ", .pex_xml(.pex_comparator(model)),
                           " at ", .pex_xml(.pex_money(model$settings$wtp, cur)),
                           " per QALY.")
                  }, "</p>"),
           .pex_html_table(data.frame(Subgroup = sgs$name, Description = sgs$description,
                                      Share = .pex_share(runs$weight[match(sgs$name,
                                                                           runs$subgroup)])),
                           caption = "Subgroups"),
           .pex_html_table(data.frame(Subgroup = sv$subgroup, Change = sv$input, Value = sv$value),
                           caption = "Changes in each subgroup", code = 3L))
  if (length(others) == 0L) {
    out <- c(out, .pex_html_table(.pex_subgroup_runs_table(runs), "llrrr",
                                  caption = "Discounted results per person"))
  }
  for (k in others) {
    cmp <- pex_compare_subgroups(sg, k)
    out <- c(out,
             paste0("<h3>", .pex_xml(k), " compared with ", .pex_xml(cmp$comparator[1L]),
                    "</h3>"),
             # More than 30 subgroups are drawn as a histogram.
             .pex_html_plot(function() pex_plot_subgroups(cmp, currency = cur),
                            paste("Incremental net monetary benefit of", k, "by subgroup"),
                            height = if (n > 30L) 4.5 else min(8, 1.6 + 0.45 * (n + 1))),
             .pex_html_table(.pex_subgroup_table(cmp), "llrrrrl"))
  }
  chk <- sg$checks
  c(out, if (nrow(chk) > 0L) {
    .pex_html_table(data.frame(Subgroup = chk$subgroup, Section = chk$section,
                               Warning = chk$message),
                    caption = "Warnings from the subgroups")
  })
}

# `model` is the report's: the PSA's model may differ from it only in what
# changes no result, such as the groups of parameters for the EVPPI. `evsi`
# lists the values of studies estimated from the PSA, and `enbs` their net
# benefits; `evppi_se` asks for the standard errors of the EVPPIs, and
# `evppi_curve` is the EVPPI across thresholds (D246), when given.
.pex_report_psa <- function(psa, model, others, wtp, population, evsi = NULL, enbs = NULL,
                            evppi_se = FALSE, evppi_curve = NULL) {
  cur <- model$settings$currency
  sm <- summary(psa)
  r <- sm$results
  pw <- sm$pairwise
  seed <- if (is.null(psa$seed)) "without a seed" else
    paste("with seed", format(psa$seed, scientific = FALSE))
  out <- c(paste0("<h2>Probabilistic sensitivity analysis",
                  if (!is.null(psa$scenario)) " of a scenario", "</h2>"),
           if (!is.null(psa$scenario)) .pex_report_psa_scenario(psa),
           paste0("<p>", format(psa$n_sim, big.mark = ","), " samples of the parameters ",
                  "with a distribution, drawn ", seed,
                  if (identical(psa$sampling, "latin")) " as a Latin hypercube",
                  if (identical(psa$sampling, "sobol")) " as randomly shifted Sobol points",
                  if (identical(psa$sampling, "antithetic")) " as antithetic (mirrored) pairs",
                  ". Intervals are the 2.5th and ",
                  "97.5th percentiles of the samples.</p>"),
           .pex_report_psa_sets(psa),
           .pex_html_table(data.frame(
             Strategy = r$strategy,
             `Cost, mean (95% interval)` = .pex_fmt_interval(r$cost_mean, r$cost_lower,
                                                             r$cost_upper, 0, cost = TRUE),
             `QALYs, mean (95% interval)` = .pex_fmt_interval(r$qaly_mean, r$qaly_lower,
                                                              r$qaly_upper, 3, small = TRUE),
             `Probability most cost-effective` = .pex_fmt(sm$prob_cost_effective$prob, 3),
             check.names = FALSE),
             "lrrr", caption = paste0("At ", .pex_money(sm$wtp, cur), " per QALY")))
  budget <- .pex_report_psa_budget(psa, model)
  if (length(others) == 0L) return(c(out, budget))
  out <- c(out, .pex_html_table(data.frame(
    Strategy = pw$strategy,
    `Inc. cost, mean (95% interval)` = .pex_fmt_interval(pw$inc_cost_mean, pw$inc_cost_lower,
                                                         pw$inc_cost_upper, 0, cost = TRUE),
    `Inc. QALYs, mean (95% interval)` = .pex_fmt_interval(pw$inc_qaly_mean, pw$inc_qaly_lower,
                                                          pw$inc_qaly_upper, 3, small = TRUE),
    `ICER of the means` = .pex_fmt(pw$icer, 0), `INMB, mean` = .pex_fmt(pw$inmb_mean, 0),
    `Probability cost-effective` = .pex_fmt(pw$prob_cost_effective, 3),
    check.names = FALSE),
    "lrrrrr", caption = paste0("Compared with ", sm$comparator)),
    budget)
  for (k in others) {
    out <- c(out,
             paste0("<h3>Cost-effectiveness plane: ", .pex_xml(k), " compared with ",
                    .pex_xml(sm$comparator), "</h3>"),
             .pex_html_plot(function() pex_plot_ce_plane(psa, k),
                            paste("Cost-effectiveness plane for", k), height = 5),
             paste0("<p>Share of the samples in each quadrant: ",
                    .pex_xml(.pex_quadrant_words(pw, match(k, pw$strategy))), ".</p>"))
  }
  targets <- .pex_evppi_targets(model, psa$n_sim)
  ev <- pex_evppi(psa, sm$wtp, parameters = targets$targets, population = population,
                  se = evppi_se)
  grouped <- any(ev$n_parameters > 1L)
  # A group of five or more parameters whose samples vary is a Gaussian
  # process (D93).
  gp <- any(vapply(targets$targets,
                   \(g) length(.pex_evppi_varying(psa$params, g)) > 4L, TRUE))
  loss <- pex_expected_loss(psa, wtp, population)
  per_person <- population == 1
  who <- if (per_person) " per person" else
    paste0(" for a population of ", .pex_fmt(population, 0), " people")
  evppi_table <- .pex_evppi_table(ev)
  note <- .pex_evppi_note(targets$left_out, psa$n_sim, ev)
  c(out,
    "<h3>Acceptability curves</h3>",
    .pex_html_plot(function() pex_plot_ceac(pex_ceac(psa, wtp), currency = cur),
                   "Cost-effectiveness acceptability curves", height = 5),
    "<h3>Expected loss</h3>",
    paste0("<p>The net monetary benefit given up", who, ", on average over the samples, ",
           "by choosing each strategy rather than the best one in each sample ",
           "(Alarid-Escudero et al., 2019): how much is at stake, not only how often a ",
           "strategy is best. The strategy with the lowest expected loss is optimal, and ",
           "its loss is the EVPI.",
           # The plot uses a log scale unless every loss is 0.
           if (any(loss$loss > 0)) {
             paste0(" The vertical axis is on a log scale: a curve that stops has reached ",
                    "0, where the strategy is best in every sample.")
           }, "</p>"),
    .pex_html_plot(function() pex_plot_expected_loss(loss, currency = cur),
                   paste0("Expected loss curves", who), height = 5),
    "<h3>Expected value of perfect information</h3>",
    if (!per_person) {
      paste0("<p>Values", who, ": those who would receive the chosen strategy while ",
             "the decision applies, with later years discounted.</p>")
    },
    .pex_html_plot(function() pex_plot_evpi(pex_evpi(psa, wtp, population), currency = cur),
                   paste0("Expected value of perfect information", who)),
    "<h3>Value of information by parameter</h3>",
    paste0("<p>The expected value of partial perfect information (EVPPI)", who, " at ",
           .pex_xml(.pex_money(sm$wtp, cur)), " per QALY: what removing the uncertainty in one ",
           "parameter",
           if (grouped) ", or in the parameters of a group together (in the second colour),",
           " would be worth. The dashed line is the EVPI, the value of removing ",
           "all uncertainty. The values are estimated from the PSA samples by regression ",
           "(Strong, Oakley and Brennan, 2014)",
           if (gp) ", Gaussian process regression for a group of five or more parameters,",
           " and vary with the samples.",
           if (evppi_se) {
             paste(" The standard errors (Strong, Oakley and Brennan, 2014) and the lines",
                   "across the bars, 1.96 standard errors either side of each estimate, show",
                   "how precisely the samples determine the estimates, not how far an",
                   "estimate may be from the true value.")
           },
           if (any(is.na(ev[["se"]]))) " A group of five or more parameters has none.",
           "</p>"),
    if (!is.null(note)) paste0("<p>", .pex_xml(note), "</p>"),
    .pex_html_plot(function() pex_plot_evppi(ev, currency = cur),
                   "Expected value of partial perfect information by parameter",
                   height = 1.8 + 0.3 * min(nrow(ev), 15L)),
    .pex_html_table(evppi_table, paste0("ll", strrep("r", ncol(evppi_table) - 2L))),
    .pex_report_evppi_curve(evppi_curve, population, cur),
    .pex_report_evsi(evsi, population, cur),
    .pex_report_enbs(enbs, population, cur),
    .pex_report_convergence(psa, sm, cur))
}

# The EVPPI across a range of thresholds from pex_evppi_curve() (D246), for
# the report's population: its plot, and the largest value and where it is.
.pex_report_evppi_curve <- function(curve, population, cur) {
  if (is.null(curve)) return(NULL)
  # Scaled from the curve's population to the report's, which it then names
  # (not the ratio of the two, D417).
  curve <- .pex_voi_population(curve, "evppi", population / attr(curve, "population"))
  attr(curve, "population") <- population
  who <- if (population == 1) " per person" else
    paste0(" for a population of ", .pex_fmt(population, 0), " people")
  best <- which.max(curve$evppi)
  thresholds <- sort(unique(curve$wtp))
  c("<h3>Value of information by parameter across thresholds</h3>",
    paste0("<p>The EVPPI of each parameter or group", who, " at ", length(thresholds),
           " thresholds from ", .pex_xml(.pex_money(min(thresholds), cur)), " to ",
           .pex_xml(.pex_money(max(thresholds), cur)), " per QALY, estimated again at each ",
           "threshold: the value of learning a parameter is highest where the decision is ",
           "most uncertain, and the parameters can rank differently at different thresholds. ",
           "The largest is that of ", .pex_xml(curve$parameter[best]), ", ",
           .pex_xml(.pex_money(curve$evppi[best], cur, 2)), " at ",
           .pex_xml(.pex_money(curve$wtp[best], cur)), " per QALY. The dashed line is the ",
           "EVPI.</p>"),
    .pex_html_plot(\() pex_plot_evppi_curve(curve, currency = cur),
                   paste0("Expected value of partial perfect information across thresholds",
                          who), height = 5))
}

# The value of each study from pex_evsi() (D106), for the report's population.
.pex_report_evsi <- function(evsi, population, cur) {
  if (length(evsi) == 0L) return(NULL)
  per_person <- population == 1
  who <- if (per_person) " per person" else
    paste0(" for a population of ", .pex_fmt(population, 0), " people")
  several <- length(evsi) > 1L
  out <- c(paste0("<h3>Value of ", if (several) "studies" else "a study", "</h3>"),
           paste0("<p>The expected value of sample information (EVSI)", who, ": what a study ",
                  "of some of the model's parameters would be worth, for each number of people ",
                  "in it. A study learns less than perfect information, so its EVSI lies below ",
                  "the EVPPI of the parameters it informs (the dashed line) and rises towards ",
                  "it as the study grows. The values are estimated from the PSA samples by ",
                  "regression (Strong, Oakley, Brennan and Breeze, 2015) and vary with the ",
                  "samples.",
                  if (any(vapply(evsi, \(e) !is.null(e[["se"]]), logical(1)))) {
                    paste(" Where given, the standard errors and the band around the line,",
                          "1.96 standard errors either side of each estimate, show how",
                          "precisely the samples determine the estimates, not how far an",
                          "estimate may be from the true value.")
                  }, "</p>"))
  for (k in seq_along(evsi)) {
    e <- evsi[[k]]
    # The values per person, times the report's population.
    e <- .pex_voi_population(e, "evsi", population / attr(e, "population"))
    attr(e, "population") <- population
    note <- .pex_evsi_note(e)
    # Three columns, four with standard errors.
    table <- .pex_evsi_table(e)
    out <- c(out,
             if (several) paste0("<h4>Study ", k, "</h4>"),
             paste0("<p>The study: ", .pex_xml(.pex_evsi_study(e)), ", at ",
                    .pex_xml(.pex_money(attr(e, "wtp"), cur)), " per QALY. The EVPPI of its ",
                    if (length(attr(e, "parameters")) == 1L) "parameter" else "parameters",
                    " is ", .pex_fmt(attr(e, "evppi"), if (per_person) 2 else 0), who,
                    ".</p>"),
             if (!is.null(note)) paste0("<p>", .pex_xml(note), "</p>"),
             .pex_html_plot(\() pex_plot_evsi(e, currency = cur),
                            paste0("Expected value of sample information", who)),
             .pex_html_table(table, strrep("r", ncol(table))))
  }
  out
}

# The net benefit of each study from pex_enbs() (D107), all for the report's
# population (.pex_check_enbs()).
.pex_report_enbs <- function(enbs, population, cur) {
  if (length(enbs) == 0L) return(NULL)
  several <- length(enbs) > 1L
  money <- \(v) .pex_money(v, cur)
  # Studies with uncertain costs (D109), and with standard errors and known
  # costs, whose sentences differ.
  uncertain <- any(vapply(enbs, \(e) !is.null(e[["enbs_sd"]]), logical(1)))
  known_se <- any(vapply(enbs, \(e) !is.null(e[["se"]]) && is.null(e[["enbs_sd"]]),
                         logical(1)))
  smoothed <- any(vapply(enbs, \(e) !is.null(attr(e, "smooth")), logical(1)))
  out <- c(paste0("<h3>Net benefit of ", if (several) "studies" else "a study", "</h3>"),
           paste0("<p>The expected net benefit of sampling (ENBS) for a population of ",
                  .pex_fmt(population, 0), " people: the EVSI of each number of people in a ",
                  "study, for the population, less what the study costs (Ades, Lu and Claxton, ",
                  "2004). A study is worth its cost only when its ENBS is above 0, and the ",
                  "best of the sizes estimated has the highest ENBS. Sizes with an ENBS within ",
                  "5% of the highest are nearly as good: the EVSI estimates vary with the ",
                  "samples, and another PSA could make one of them the best.",
                  if (smoothed) {
                    paste(if (several) " Where the ENBS is smoothed" else
                            " The ENBS is smoothed",
                          "over the sizes, by a penalised cubic regression spline of the",
                          "ENBS on the logarithm of the size (at most six knots, its penalty",
                          "chosen by generalised cross-validation), as voi's",
                          "enbs(smooth = TRUE) does: the best size is the whole number of",
                          "people, from the smallest size to the largest, with the highest",
                          "smoothed ENBS, and the sizes near it are read off the same curve.")
                  },
                  if (known_se && !uncertain) {
                    paste(" The standard errors are those of the population EVSI, as the",
                          "costs are known; the band around the ENBS spans 1.96 of them",
                          "either side.")
                  } else if (known_se) {
                    paste(" Where the costs are known, the standard errors are those of the",
                          "population EVSI and of the ENBS, and the band around the ENBS",
                          "spans 1.96 of them either side.")
                  },
                  if (uncertain) {
                    paste(" Where a cost is uncertain, its 95% interval gives it a standard",
                          "deviation of the interval's width over 3.92, as for a normal",
                          "distribution. The standard deviation of the ENBS of a size is the",
                          "square root of the sum of the squares of those of the setup cost,",
                          "of the cost of its people and, where given, of the population EVSI",
                          "(its standard error); the probability that the size is worth its",
                          "cost is that of an ENBS above 0 under a normal distribution with",
                          "that standard deviation, as voi's enbs() works it out. The bands",
                          "around the cost and the ENBS span 1.96 standard deviations either",
                          "side.")
                  }, "</p>"))
  for (k in seq_along(enbs)) {
    e <- enbs[[k]]
    note <- .pex_evsi_note(e)
    # Four columns, and the EVSI's standard errors and the uncertain costs'
    # standard deviations and probabilities where there are any.
    table <- .pex_enbs_table(e)
    out <- c(out,
             if (several) paste0("<h4>Study ", k, "</h4>"),
             paste0("<p>The study: ", .pex_xml(.pex_evsi_study(e)), ", at ",
                    .pex_xml(money(attr(e, "wtp"))), " per QALY. ",
                    .pex_xml(.pex_enbs_costs_text(e, \(v) .pex_cost_text(v, cur))), "</p>"),
             paste0("<p>", .pex_xml(paste(.pex_enbs_best_text(e, money), collapse = " ")),
                    "</p>"),
             if (!is.null(note)) paste0("<p>", .pex_xml(note), "</p>"),
             .pex_html_plot(\() pex_plot_enbs(e, currency = cur),
                            "Expected net benefit of sampling"),
             .pex_html_table(table, strrep("r", ncol(table))))
  }
  out
}

# How the parameters of the sets of samples were drawn (D127), with the sets
# that had fewer samples than the PSA; NULL without sets.
.pex_report_psa_sets <- function(psa) {
  if (!any(psa$model$parameters$dist == "samples")) return(NULL)
  few <- psa$checks$message[psa$checks$section == "Samples"]
  paste0("<p>", .pex_xml(paste(c(
    paste("In each sample, the parameters of a set of samples (Samples for the PSA, under",
          "Inputs) took the values of one of its samples together."), few),
    collapse = " ")), "</p>")
}

# The scenario of a PSA (D92): its changes and the warnings of its model.
.pex_report_psa_scenario <- function(psa) {
  sc <- psa$model$scenarios
  rows <- sc[sc$scenario == psa$scenario, , drop = FALSE]
  chk <- psa$checks
  chk <- chk[chk$section != "Samples", , drop = FALSE]
  c(paste0("<p>This analysis is of a scenario, ", .pex_xml(psa$scenario), ": the base case ",
           "with the changes listed here. A parameter whose value the scenario changes keeps ",
           "its distribution and standard error, centred on the new value (its mean; its ",
           "median for lognormal and its mode for triangular and PERT distributions).",
           if (nrow(chk) > 0L) {
             " The warnings are those of the scenario's model that the base case does not have."
           }, "</p>"),
    .pex_html_table(data.frame(Change = rows$input, Value = rows$value),
                    caption = "Changes of the scenario", code = 2L),
    if (nrow(chk) > 0L) {
      .pex_html_table(data.frame(Section = chk$section, Warning = chk$message),
                      caption = "Warnings of the scenario's model")
    })
}

# Notes under the EVPPI: the groups of parameters missing from it (`left_out`
# from .pex_evppi_targets(), for a PSA of n samples) and the estimates in `ev`,
# from pex_evppi(), that true values could not have: above the EVPI, or a
# group below one of its parameters. NULL when there is nothing to say.
.pex_evppi_note <- function(left_out, n, ev) {
  notes <- character()
  if (nrow(left_out) > 0L) {
    notes <- paste0("Group ", .pex_q(left_out$group), " (", left_out$parameters,
                    " parameters) needs at least ", format(left_out$samples, big.mark = ","),
                    " samples, so it is not shown; the PSA has ", format(n, big.mark = ","),
                    ".")
  }
  # Only differences of more than 1% and 0.005 per person are flagged, so
  # rounding is not.
  slack <- 0.005 * attr(ev, "population")
  over <- ev$parameter[ev$evppi > 1.01 * attr(ev, "evpi") + slack]
  k <- length(over)
  over <- .pex_q(over)
  if (k == 1L) {
    notes <- c(notes, paste("The estimate for", over, "is above the EVPI, the most any",
                            "information can be worth, so it is imprecise, usually because",
                            "few samples change the best strategy: more samples give a more",
                            "precise estimate."))
  } else if (k > 1L) {
    notes <- c(notes, paste("The estimates for", paste(over[-k], collapse = ", "), "and",
                            over[k], "are above the EVPI, the most any information can be",
                            "worth, so they are imprecise, usually because few samples change",
                            "the best strategy: more samples give more precise estimates."))
  }
  # A group's description lists its parameters; its estimate is compared with
  # the highest of theirs among the single parameters shown.
  single <- ev$n_parameters == 1L
  for (i in which(ev$n_parameters > 1L)) {
    members <- which(single & ev$parameter %in% strsplit(ev$description[i], ", ")[[1L]])
    if (length(members) == 0L) next
    top <- members[which.max(ev$evppi[members])]
    if (ev$evppi[i] < 0.99 * ev$evppi[top] - slack) {
      notes <- c(notes, paste0("The estimate for group ", .pex_q(ev$parameter[i]),
                               " is below that for ", .pex_q(ev$parameter[top]),
                               ", one of its parameters, but a group is worth at least as ",
                               "much as each of its parameters: the estimates are ",
                               "imprecise, usually because few samples change the best ",
                               "strategy, and more samples give more precise ones."))
    }
  }
  if (length(notes) == 0L) NULL else paste(notes, collapse = " ")
}

# The study of a result of pex_evsi(), in words.
.pex_evsi_study <- function(evsi) {
  p <- .pex_q(attr(evsi, "parameters"))
  switch(attr(evsi, "design"),
         binary = paste("the number of people with an event of probability", p),
         trial_binary = paste0("the numbers of people with an event in two groups of the same ",
                               "size, of probability ", p[1L], " in the first group and ", p[2L],
                               " in the second"),
         normal_known = paste0("the mean of measurements of ", p, ", each with a standard ",
                               "deviation of ", .pex_num_label(attr(evsi, "sd"), 6)),
         trial_normal = paste0("the means of measurements in two groups of the same size, of ",
                               p[1L], " in the first group and ", p[2L], " in the second, ",
                               "each with a standard deviation of ",
                               .pex_num_label(attr(evsi, "sd"), 6)),
         poisson = paste0("the number of events of rate ", p, " per year among people ",
                          "followed for ", .pex_num_label(attr(evsi, "followup"), 6),
                          if (attr(evsi, "followup") == 1) " year" else " years", " each"),
         gamma_known = paste0("the mean of gamma-distributed measurements, such as costs, ",
                              "of ", p, ", each with a standard deviation of ",
                              .pex_num_label(attr(evsi, "sd"), 6)),
         survival = paste0("the time to an event of rate ", p, " per year among people ",
                           "followed for ", .pex_num_label(attr(evsi, "followup"), 6),
                           if (attr(evsi, "followup") == 1) " year" else " years", " each"),
         trial_survival = paste0("the hazard ratio ", p, " in a trial of two groups of the ",
                                 "same size followed for ",
                                 .pex_num_label(attr(evsi, "followup"), 6),
                                 if (attr(evsi, "followup") == 1) " year" else " years",
                                 ", the comparator's group with an event rate of ",
                                 .pex_num_label(attr(evsi, "rate"), 6), " per year"),
         own = paste0("a study of the analyst's own design that informs ", .pex_and(p),
                      ", its data summarised by a regression on what the study's function ",
                      "returns"),
         given = "one whose EVSI was estimated outside PExEasy")
}

# " (two groups of each size)", or as many as the study of an ENBS has; ""
# for a study of one group.
.pex_study_groups_text <- function(x) {
  groups <- .pex_study_groups(x)
  if (groups == 1) return("")
  paste0(" (", if (groups == 2) "two" else groups, " groups of each size)")
}

# Notes under the EVSI of a study (from pex_evsi()): estimates that true values
# could not have, above the EVPPI of the study's parameters or below the
# estimate of a smaller study, and an EVPPI of 0. NULL when there is nothing
# to say, as for a population of 0, whose values are all 0 whatever the
# decision.
.pex_evsi_note <- function(evsi) {
  evppi <- attr(evsi, "evppi")
  if (attr(evsi, "population") == 0) return(NULL)
  if (evppi == 0) {
    return(paste("The EVPPI of the study's parameters is 0: at this threshold no study of",
                 "them can change the decision, so its EVSI is 0, and estimates above 0",
                 "come from the noise of the samples."))
  }
  people <- if (.pex_study_groups(evsi) == 2) "people per group" else "people"
  sizes <- \(i) paste(.pex_and(.pex_report_num(evsi$n[i])), people)
  # As for the EVPPI, only differences of more than 1% and 0.005 per person.
  slack <- 0.005 * attr(evsi, "population")
  notes <- character()
  over <- which(evsi$evsi > 1.01 * evppi + slack)
  if (length(over) == 1L) {
    notes <- paste("The estimate for", sizes(over), "is above the EVPPI, the most a study of",
                   "these parameters can be worth, so it is imprecise, usually because few",
                   "samples change the best strategy: more samples give a more precise",
                   "estimate.")
  } else if (length(over) > 1L) {
    notes <- paste("The estimates for", sizes(over), "are above the EVPPI, the most a study",
                   "of these parameters can be worth, so they are imprecise, usually because",
                   "few samples change the best strategy: more samples give more precise",
                   "estimates.")
  }
  # A larger study holds the information of a smaller one, so it is worth at
  # least as much: each estimate is compared with the highest of the smaller
  # studies.
  smaller <- cummax(c(-Inf, evsi$evsi[-nrow(evsi)]))
  falls <- which(evsi$evsi < 0.99 * smaller - slack)
  if (length(falls) > 0L) {
    one <- length(falls) == 1L
    notes <- c(notes, paste(if (one) "The estimate for" else "The estimates for", sizes(falls),
                            if (one) "is" else "are", "below that of a smaller study, but a",
                            "larger study is worth at least as much as a smaller one: the",
                            "estimates are imprecise, usually because few samples change the",
                            "best strategy, and more samples give more precise ones."))
  }
  if (length(notes) == 0L) NULL else paste(notes, collapse = " ")
}

# The EVPPI of each parameter or group (from pex_evppi()), as text: per person
# or for the population, with its standard error ("-" for none) when it has
# them.
.pex_evppi_table <- function(ev) {
  grouped <- any(ev$n_parameters > 1L)
  digits <- if (attr(ev, "population") == 1) 2L else 0L
  out <- data.frame(ev$parameter, ev$description, .pex_fmt(ev$evppi, digits))
  names(out) <- c(if (grouped) "Parameter or group" else "Parameter",
                  if (grouped) "Description or parameters" else "Description",
                  if (digits == 2L) "EVPPI per person" else "Population EVPPI")
  if (!is.null(ev[["se"]])) out[["Standard error"]] <- .pex_fmt(ev[["se"]], digits)
  out
}

# The EVSI of each number of people in a study (from pex_evsi()), as text, with
# its standard error ("-" for none) when it has them and its share of the
# EVPPI of the study's parameters.
.pex_evsi_table <- function(evsi) {
  digits <- if (attr(evsi, "population") == 1) 2L else 0L
  evppi <- attr(evsi, "evppi")
  out <- data.frame(.pex_report_num(evsi$n), .pex_fmt(evsi$evsi, digits))
  names(out) <- c(if (.pex_study_groups(evsi) == 2) "People per group" else "People",
                  if (digits == 2L) "EVSI per person" else "Population EVSI")
  if (!is.null(evsi[["se"]])) out[["Standard error"]] <- .pex_fmt(evsi[["se"]], digits)
  out[["Share of the EVPPI"]] <- if (evppi > 0) {
    paste0(.pex_fmt(100 * evsi$evsi / evppi, 0), "%")
  } else {
    "-"
  }
  out
}

# A cost as text: in the currency, with its cents when it has any.
.pex_cost_text <- function(x, currency) .pex_money(x, currency, if (x == round(x)) 0L else 2L)

# Probabilities as whole percents, "-" for NA. One above 0.99 or below 0.01
# is ">99%" or "<1%", even 1 or 0, which pnorm() gives in floating point far
# from 0, so that an uncertain result never reads as certain; `certain`
# (recycled) marks those that are exactly 1 or 0, shown as "100%" or "0%".
.pex_pct <- function(p, certain = FALSE) {
  certain <- rep_len(certain, length(p))
  out <- paste0(round(100 * p), "%")
  out[which(p > 0.99 & !(certain & p == 1))] <- ">99%"
  out[which(p < 0.01 & !(certain & p == 0))] <- "<1%"
  out[is.na(p)] <- "-"
  out
}

# A cost of a result of pex_enbs(), `a` "setup_cost" or "cost_per_person", by
# `money()`, with its 95% interval when it has one (D109).
.pex_enbs_cost <- function(enbs, a, money) {
  range <- attr(enbs, paste0(a, "_range"))
  paste0(money(attr(enbs, a)),
         if (!is.null(range)) {
           paste0(" (95% interval ", money(range[1L]), " to ", money(range[2L]), ")")
         })
}

# The costs of the study of a result of pex_enbs(), as a sentence with
# `money()` for each cost.
.pex_enbs_costs_text <- function(enbs, money) {
  paste0("It costs ", .pex_enbs_cost(enbs, "setup_cost", money), " to set up and ",
         .pex_enbs_cost(enbs, "cost_per_person", money), " per person",
         switch(as.character(min(.pex_study_groups(enbs), 3)), "1" = ".",
                "2" = ", in both groups.", ", in every group."))
}

# The best size of a result of pex_enbs(), worked out from its rows or from
# its smoothed curve (D213), and the sizes near it, or that no size is worth
# its cost: sentences with `money()` for the ENBS. With uncertain costs
# (D109), the probability that a study of the best size is worth its cost,
# unless it is missing or the best size is not one estimated.
.pex_enbs_best_text <- function(enbs, money) {
  people <- if (.pex_study_groups(enbs) > 1) "people per group" else "people"
  curve <- attr(enbs, "smooth")
  smoothed <- !is.null(curve)
  best <- if (smoothed) .pex_enbs_smooth_best(curve, enbs$n) else .pex_enbs_best(enbs$n, enbs$enbs)
  size <- paste(.pex_report_num(best$n), people)
  i <- which(enbs$n == best$n & (smoothed | enbs$enbs == best$enbs))[1L]
  p <- enbs[["p_worth"]][i]
  chance <- if (!is.null(p) && !is.na(p)) {
    paste0("The probability that a study of ", size, " is worth its cost is ",
           .pex_pct(p, enbs$enbs_sd[i] == 0), ".")
  }
  value <- if (smoothed) "smoothed ENBS" else "ENBS"
  if (best$enbs <= 0) {
    return(c(paste0("No size is worth its cost: the highest ", value, ", at ", size, ", is ",
                    money(best$enbs), "."), chance))
  }
  c(if (smoothed) {
      paste0("Smoothed over the sizes, the best size is ", size, " (smoothed ENBS ",
             money(best$enbs), ").")
    } else {
      paste0("The best of these sizes is ", size, " (ENBS ", money(best$enbs), ").")
    },
    if (best$near[1L] == best$near[2L]) {
      paste0("No other size has ", if (smoothed) "a smoothed" else "an", " ENBS within 5% of it.")
    } else {
      paste0("The smallest and largest sizes with ", if (smoothed) "a smoothed" else "an",
             " ENBS within 5% of it are ", .pex_report_num(best$near[1L]), " and ",
             .pex_report_num(best$near[2L]), " ", people, ".")
    },
    chance)
}

# The ENBS of each size of a study (from pex_enbs()), as text.
.pex_enbs_table <- function(enbs) {
  out <- data.frame(.pex_report_num(enbs$n), .pex_fmt(enbs$evsi, 0), .pex_fmt(enbs$cost, 0),
                    .pex_fmt(enbs$enbs, 0))
  names(out) <- c(if (.pex_study_groups(enbs) > 1) "People per group" else "People",
                  "Population EVSI", "Study cost", "ENBS")
  if (!is.null(enbs[["enbs_smooth"]])) out[["Smoothed ENBS"]] <- .pex_fmt(enbs$enbs_smooth, 0)
  if (!is.null(enbs[["se"]])) out[["Standard error"]] <- .pex_fmt(enbs[["se"]], 0)
  if (!is.null(enbs[["enbs_sd"]])) {
    out[["Standard deviation of the ENBS"]] <- .pex_fmt(enbs$enbs_sd, 0)
    out[["Probability worth its cost"]] <- .pex_pct(enbs$p_worth, enbs$enbs_sd == 0)
  }
  out
}

# Whether `se`, a column of standard errors of values of information, is
# absent (NULL) or numbers of 0 or more, or NA where there is none.
.pex_se_ok <- function(se) {
  is.null(se) || (is.numeric(se) && all(is.na(se) | (is.finite(se) & se >= 0)))
}

.pex_report_convergence <- function(psa, sm, cur) {
  conv <- pex_convergence(psa, sm$wtp, sm$comparator)
  last <- conv[conv$n == psa$n_sim, , drop = FALSE]
  se <- (last$upper - last$inmb) / stats::qnorm(0.975)
  c("<h3>Convergence</h3>",
    paste0("<p>The mean incremental net monetary benefit (INMB) against ",
           .pex_xml(sm$comparator), " at ", .pex_xml(.pex_money(sm$wtp, cur)), " per QALY as ",
           "samples are added, with its 95% Monte Carlo interval (the mean plus or minus ",
           "1.96 standard errors). The interval shows how precise the mean is, not the ",
           "uncertainty in the parameters: when the line no longer drifts and the ",
           "interval is narrow, more samples would not change the results.</p>"),
    .pex_html_plot(function() pex_plot_convergence(conv, currency = cur),
                   "Mean incremental net monetary benefit by number of samples"),
    .pex_html_table(data.frame(
      Strategy = last$strategy, `Mean INMB` = .pex_fmt(last$inmb, 0),
      `Monte Carlo standard error` = .pex_fmt(se, 0),
      `95% Monte Carlo interval` = paste(.pex_fmt(last$lower, 0), "to",
                                         .pex_fmt(last$upper, 0)),
      check.names = FALSE),
      "lrrr", caption = paste("After", format(psa$n_sim, big.mark = ","), "samples")))
}
