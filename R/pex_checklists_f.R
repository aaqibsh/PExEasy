# Quality checklists beside CHEERS 2022 (D319): the Philips framework for
# decision-analytic models and AdViSHE's validation questions, each item with
# what the model gives for it, as pex_cheers() does.

#' The Philips and AdViSHE checklists filled in from a model
#'
#' `pex_philips()` lists the items of the Philips framework for judging the
#' quality of a decision-analytic model in health technology assessment
#' (structure, data and consistency; Philips et al., 2006); `pex_advishe()`
#' lists AdViSHE's 13 questions on how a health economic model was validated
#' (Vemer et al., 2016) (D319). Each item has what the model gives for it, as
#' in [pex_cheers()], and says what is left for the authors. The items' names
#' are short paraphrases: the published checklists word them in full.
#'
#' @param model A `pex_model`.
#' @return A data frame of class `pex_quality_checklist`, one row per item:
#'   `item` (its label), `section`, `topic`, `source` (`"model"`, `"partly"`,
#'   `"results"` or `"authors"`, as in [pex_cheers()]) and `note`.
#' @references Philips Z, Bojke L, Sculpher M, Claxton K, Golder S. Good
#'   practice guidelines for decision-analytic modelling in health technology
#'   assessment: a review and consolidation of quality assessment.
#'   Pharmacoeconomics. 2006;24(4):355-371.
#'   \doi{10.2165/00019053-200624040-00006}
#'
#'   Vemer P, Corro Ramos I, van Voorn GAK, Al MJ, Feenstra TL. AdViSHE: a
#'   validation-assessment tool of health-economic models for decision makers
#'   and model users. Pharmacoeconomics. 2016;34(4):349-361.
#'   \doi{10.1007/s40273-015-0327-2}
#' @seealso [pex_cheers()], [pex_verify()]
#' @export
#' @examples
#' pex_philips(pex_example("hiv"))
#' pex_advishe(pex_example("hiv"))
pex_philips <- function(model) {
  model <- .pex_read_model(model, "pex_philips")
  k <- .pex_checklist_facts(model)
  rows <- list(
    list("S1", "Structure", "Decision problem and objective", "authors",
         if (nzchar(model$description)) paste0("The model's description: ", model$description)
         else "State the decision problem and the objective."),
    list("S2", "Structure", "Scope and perspective", "partly",
         paste0("The ", k$perspective, " perspective (", k$costs, "); give the population ",
                "and why this perspective.")),
    list("S3", "Structure", "Rationale for the structure", "authors",
         "Give why this structure fits the disease and the decision."),
    list("S4", "Structure", "Structural assumptions", "partly",
         paste0(k$analytics, "; write down the other assumptions and their justification.")),
    list("S5", "Structure", "Strategies and comparators", "model", k$strategies),
    list("S6", "Structure", "Model type", "model", k$structure),
    list("S7", "Structure", "Time horizon", if (k$tree) "model" else "partly", k$horizon),
    list("S8", "Structure", "Disease states and pathways", "model", k$pathways),
    list("S9", "Structure", "Cycle length", "model", k$cycle),
    list("D1", "Data", "Data identification", "partly", k$sources),
    list("D2a", "Data", "Baseline data", "authors",
         "Give how the baseline risks were estimated and from which data."),
    list("D2b", "Data", "Treatment effects", "authors",
         "Give how the treatment effects were estimated, such as from which trials or synthesis."),
    list("D2c", "Data", "Quality-of-life weights (utilities)", "partly", k$utilities),
    list("D3", "Data", "Data incorporation", "model", k$incorporation),
    list("D4a", "Data", "Methodological uncertainty", "partly", k$methodological),
    list("D4b", "Data", "Structural uncertainty", "partly", k$structural),
    list("D4c", "Data", "Heterogeneity", "partly", k$heterogeneity),
    list("D4d", "Data", "Parameter uncertainty", "model", k$parameters),
    list("C1", "Consistency", "Internal consistency", "results", k$internal),
    list("C2", "Consistency", "External consistency", k$external_source, k$external))
  .pex_quality_checklist(rows, "Philips framework (Philips et al., 2006)")
}

#' @rdname pex_philips
#' @export
pex_advishe <- function(model) {
  model <- .pex_read_model(model, "pex_advishe")
  k <- .pex_checklist_facts(model)
  rows <- list(
    list("A1", "Conceptual model", "Face validity of the conceptual model", "authors",
         "Give who judged the conceptual model (experts, clinicians) and what they said."),
    list("A2", "Conceptual model", "Cross validity of the conceptual model", "authors",
         "Compare the structure with other models of the disease and explain the differences."),
    list("B1", "Input data", "Face validity of the input data", "partly",
         paste0(k$sources, " Give who judged the inputs.")),
    list("B2", "Input data", "Model fit", k$fit_source, k$fit),
    list("C1", "Implemented model", "External review", "authors",
         "Give who reviewed the implemented model; the model's file and R script let them run it."),
    list("C2", "Implemented model", "Extreme values", "results",
         paste("pex_verify() runs the model with every utility 1, every cost 0 and no",
               "discounting, and compares the results with what they must be; report its",
               "results.")),
    list("C3", "Implemented model", "Traces", "results", k$traces),
    list("C4", "Implemented model", "Unit testing", "partly",
         paste("PExEasy's engine has its own tests and is compared, number by number, with",
               "other R packages in its validation article; the model's formulas are checked",
               "as they are typed. Give any further tests of this model.")),
    list("D1", "Model outcomes", "Face validity of the outcomes", "authors",
         "Give who judged the results and whether they found them plausible."),
    list("D2", "Model outcomes", "Cross validity of the outcomes", "authors",
         "Compare the results with those of other models of the same decision."),
    list("D3", "Model outcomes", "Outcomes with other input data", "partly", k$alternative),
    list("D4", "Model outcomes", "Validation against empirical data", k$external_source,
         k$external),
    list("E1", "Other", "Other validation techniques", "authors",
         "Give any other validation done."))
  .pex_quality_checklist(rows, "AdViSHE (Vemer et al., 2016)")
}

.pex_quality_checklist <- function(rows, title) {
  out <- data.frame(item = vapply(rows, `[[`, "", 1L), section = vapply(rows, `[[`, "", 2L),
                    topic = vapply(rows, `[[`, "", 3L), source = vapply(rows, `[[`, "", 4L),
                    note = vapply(rows, `[[`, "", 5L), stringsAsFactors = FALSE)
  structure(out, class = c("pex_quality_checklist", "data.frame"), title = title)
}

#' @export
print.pex_quality_checklist <- function(x, ...) {
  cat(attr(x, "title"), ": what the model gives\n", sep = "")
  for (k in seq_len(nrow(x))) {
    cat(strwrap(paste0(x$item[k], ". ", x$topic[k], " [", x$source[k], "]: ", x$note[k]),
                width = 0.95 * getOption("width"), exdent = 4), sep = "\n")
  }
  invisible(x)
}

# What the checklists say about a model, as sentences.
.pex_checklist_facts <- function(model) {
  s <- model$settings
  type <- model$type
  tree <- type == "decision_tree"
  des <- type == "des"
  p <- model$parameters
  n_par <- nrow(p)
  sc <- model$scenarios
  costs <- if (des) model$outcomes$variable[model$outcomes$kind == "cost"] else
    model$cost_categories$name
  states <- paste0(nrow(model$states), " health states (", .pex_and(model$states$name), ")")
  inputs <- unique(sc$input)
  n_obs <- nrow(model$observed) + nrow(model$calibration_targets)
  list(
    tree = tree,
    perspective = if (identical(s$perspective, "societal")) "societal" else "payer's",
    costs = if (length(costs)) paste("costs counted:", .pex_and(costs)) else "no costs",
    analytics = paste(c(
      if (type %in% c("markov", "psm")) {
        c(trapezoid = "people counted mid-cycle (trapezoidal rule)",
          simpson = "people counted by Simpson's 1/3 rule",
          start = "people counted at the start of each cycle",
          end = "people counted at the end of each cycle",
          exact = "the exact time in each state from the rates")[[s$correction]]
      },
      if (type == "markov" && .pex_rates_model(model)) "transitions as yearly rates",
      if (!is.null(.pex_floor_text(model))) "risk of death at least the general population's",
      if (type == "psm") "the states' shares read from survival curves"),
      collapse = ", "),
    strategies = paste0(.pex_and(model$strategies$name), ", against ", .pex_comparator(model),
                        "; give why these comparators."),
    structure = switch(type,
                       markov = paste("A Markov cohort model with", states),
                       psm = paste("A partitioned survival model with", states),
                       decision_tree = paste0("A decision tree with ", nrow(model$nodes),
                                              " nodes"),
                       des = paste0("A patient-level discrete event simulation of ",
                                    format(s$patients, big.mark = ","), " patients")),
    horizon = if (tree) "None: a decision tree has no time." else if (des) {
      "Each patient is followed until the model's events end; give why this is long enough."
    } else {
      paste0(.pex_methods_cycles(s), "; give why this is long enough.")
    },
    pathways = switch(type,
                      markov = paste0(states, ", joined by ",
                                      sum(trimws(model$transitions$expression) != "0"),
                                      " transitions over the strategies"),
                      psm = paste0(states, ", their shares from ", nrow(model$curves),
                                   " survival curves"),
                      decision_tree = paste0("The tree's ", nrow(model$nodes), " nodes"),
                      des = paste0("The events ", .pex_and(model$events$name))),
    cycle = if (tree) "None: a decision tree has no time." else if (des) {
      "None: the simulation moves from event to event in continuous time."
    } else {
      paste0(s$cycle_length, " ", s$cycle_unit, "; give why this length.")
    },
    sources = paste0(sum(nzchar(trimws(p$source))), " of ", n_par, " parameters give a ",
                     "source."),
    utilities = paste0("The utilities are the model's inputs",
                       if (!is.null(.pex_norms_text(model))) ", falling with age by norms",
                       "; give their instrument, tariff and sources."),
    incorporation = paste0(sum(p$dist != "fixed"), " of ", n_par, " parameters have ",
                           "distributions", if (nrow(model$correlations) > 0L) {
                             paste0(" (", nrow(model$correlations), " correlations)")
                           }, "; formulas convert rates and probabilities where needed."),
    methodological = if (any(c("discount_costs", "discount_effects", "time_horizon") %in%
                             inputs)) {
      "Scenarios vary the discount rates or the time horizon."
    } else {
      "Add scenarios of the discount rates and time horizon (a button on the Scenarios page)."
    },
    structural = if (nrow(sc) > 0L) {
      paste0("Scenarios: ", .pex_and(unique(sc$scenario)),
             "; pex_structural_psa() weighs them into one PSA.")
    } else {
      "Add scenarios of the structural choices, such as other survival curves."
    },
    heterogeneity = if (nrow(model$subgroups) > 0L) {
      paste0(nrow(model$subgroups), " subgroups are analysed.")
    } else {
      "No subgroups; give whether results differ between groups of patients."
    },
    parameters = paste0(sum(p$dist != "fixed"), " parameters have distributions for the ",
                        "PSA and ", sum(is.finite(p$dsa_low) | is.finite(p$dsa_high)),
                        " have ranges for the one-way analysis."),
    internal = paste("pex_verify() runs black-box checks (every utility 1, every cost 0, no",
                     "discounting, equal treatment effects); report its results."),
    external_source = if (n_obs > 0L) "results" else "authors",
    external = if (n_obs > 0L) {
      paste0(n_obs, " observed values or calibration targets are compared with the model's ",
             "results.")
    } else {
      "Compare the model's results with observed data, such as trial or registry survival."
    },
    fit_source = if (nrow(model$calibration_targets) > 0L) "results" else "partly",
    fit = paste0(if (nrow(model$calibration_targets) > 0L) {
      paste0("The model is calibrated to ", nrow(model$calibration_targets), " targets. ")
    }, "Curves fitted on page 6a or with pex_fit_survival() report their AIC and BIC; ",
    "give the fit of any curve or regression used."),
    traces = if (des) {
      "pex_plot_histories() shows patients' histories; give what was checked in them."
    } else if (tree) {
      "A decision tree has no trace; pex_tree_rollback() shows each node's values."
    } else {
      "The trace by cycle is in the results; pex_verify() checks people still alive at the end."
    },
    alternative = if (nrow(sc) > 0L) {
      paste0("Scenarios give the results with other inputs: ", .pex_and(unique(sc$scenario)), ".")
    } else {
      "Add scenarios with other input data and compare their results."
    })
}
