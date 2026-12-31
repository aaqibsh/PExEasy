# Grid converters for the PExEasy app -------------------------------------------------
#
# Every table in the app is a grid of cells. `.pex_grid_get()` turns a section
# of the model into rows plus column definitions; `.pex_grid_set()` applies an
# edited grid back to the model. Edits of states, strategies and cost
# categories carry row ids, so a rename is applied to every table that uses
# the name, and a deletion removes the rows that refer to it (observed
# survival and calibration targets included). Parameters, calculations and
# tables carry row ids too, so a rename rewrites the formulas, scenarios,
# correlations, parameter groups, parameters to calibrate and analysis
# settings that use the name; so do the items, events
# and resources of a simulation, whose renames reach its items, reactions and
# outcomes. Subgroups carry row ids too, so that their value rows follow a
# rename or a deletion. The nodes of a decision tree carry row ids, so that a
# rename reaches their values and their branches.

.pex_named_sections <- c("states", "strategies", "cost_categories", "natural_outcomes", "nodes")
.pex_formula_name_sections <- c("parameters", "calculations", "tables")
.pex_des_name_sections <- c("items", "events", "resources")
.pex_id_sections <- c(.pex_named_sections, .pex_formula_name_sections, .pex_des_name_sections,
                      "subgroups")
.pex_matrix_sections <- c("transitions", "state_values", "entry_values", "curves",
                          "initial_shares", "start_values", "node_probabilities",
                          "node_payoffs")
# A decision tree's values are shown in two grids for each strategy: the
# probabilities of its branches, and the costs and effects at its nodes.
.pex_tree_grids <- c("node_probabilities", "node_payoffs")
# The sections with rows for each strategy, which strategies renamed,
# deleted, added or copied carry.
.pex_strategy_sections <- c("transitions", "state_values", "entry_values", "curves",
                            "initial_shares", "start_values", "node_values")

# The formula columns of each section, which renames rewrite.
.pex_formula_columns <- list(calculations = "expression", functions = "expression",
                             transitions = "expression",
                             state_values = "expression", entry_values = "expression",
                             curves = "expression", initial_shares = "expression",
                             start_values = "expression", items = "expression",
                             reactions = c("expression", "condition"),
                             resources = "expression", node_values = "expression")
# The grids that show a section, where they are not the section's own.
.pex_section_grids <- list(node_values = .pex_tree_grids)

# A column of a grid. A select shows `labels` for its `options` (the values
# the model stores) when given; a new row takes `initial`, or else the first
# option. In a list that can grow, a row is left out until it has text or a
# ticked box, or a choice in a `counts` column other than a new row's. A
# select whose choices are the names in column `names_of` of the grid's own
# rows follows them in the browser as they are edited (D119).
.pex_col <- function(key, label, type = "text", options = NULL, labels = NULL,
                     counts = FALSE, initial = NULL, names_of = NULL) {
  out <- list(key = key, label = label, type = type)
  if (!is.null(options)) out$options <- options
  if (!is.null(labels)) out$labels <- labels
  if (counts) out$counts <- TRUE
  if (!is.null(initial)) out$initial <- initial
  if (!is.null(names_of)) out$names_of <- names_of
  out
}

# A function rather than a constant: files load in alphabetical order, so
# .pex_choices (pex_model_f.R) does not exist yet when this file is sourced.
# The inputs a scenario can change come from the model.
.pex_grid_columns <- function(section, model = NULL) switch(section,
  states = {
    cols <- list(.pex_col("name", "State"),
                 .pex_col("description", "Description"),
                 .pex_col("initial", "Share at start", "number"),
                 .pex_col("dead", "Dead", "check"),
                 .pex_col("max_cycle_in_state", "Track time in state up to (cycles)",
                          "number"))
    # A partitioned survival model takes its starting shares from the curves
    # and does not track the time in a state.
    if (identical(model$type, "psm")) cols[c(1L, 2L, 4L)] else cols
  },
  strategies = list(.pex_col("name", "Strategy"),
                    .pex_col("description", "Description"),
                    .pex_col("excluded", "Left out of the analyses", "check")),
  cost_categories = {
    cols <- list(.pex_col("name", "Cost category"),
                 .pex_col("description", "Description"),
                 .pex_col("unit", "Costs in the states", "select", .pex_cost_unit_names,
                          labels = c("Per cycle", "Per year"), initial = "cycle"),
                 # Society's costs, such as lost work, leave the payer's (D278).
                 .pex_col("perspective", "Perspective", "select", c("payer", "societal"),
                          labels = c("Payer", "Society only"), initial = "payer"))
    # A cost per year is multiplied by the cycle length (D178): a tree has no
    # cycles, and a simulation counts its costs in its outcomes.
    if (isTRUE(model$type == "des")) cols[1:2] else if (isTRUE(model$type == "decision_tree")) {
      cols[c(1:2, 4L)]
    } else {
      cols
    }
  },
  # Outcomes counted in their own units (D255): a tree counts each once at a
  # node, so it has no unit or discounting.
  natural_outcomes = {
    cols <- list(.pex_col("name", "Outcome"),
                 .pex_col("description", "Description"),
                 .pex_col("better", "Better when there are", "select", c("fewer", "more"),
                          labels = c("Fewer", "More"), initial = "fewer"),
                 .pex_col("unit", "Counts in the states", "select", .pex_cost_unit_names,
                          labels = c("Per cycle", "Per year"), initial = "cycle"),
                 .pex_col("discount", "Discounted", "check"))
    if (identical(model$type, "decision_tree")) cols[1:3] else cols
  },
  # A node branches from a saved node, chosen from a list so that its name
  # cannot be misspelled; the first node has none (D119).
  nodes = {
    nodes <- model$nodes$name
    list(.pex_col("name", "Node"),
         .pex_col("parent", "Branches from", "select", c("", nodes),
                  labels = c("(none: the first node)", nodes), initial = c(nodes, "")[1L],
                  names_of = "name"),
         # Linked subtrees (item 106).
         .pex_col("link", "Takes the branches of", "select", c("", nodes),
                  labels = c("(its own)", nodes), names_of = "name"),
         # Summation and label nodes (item 185).
         .pex_col("kind", "Kind", "select", .pex_node_kinds,
                  labels = c("Chance", "Summation (all branches)", "Label (one branch)",
                             "Logic (first condition that holds)")),
         .pex_col("description", "Description"))
  },
  parameters = list(.pex_col("name", "Name"),
                    .pex_col("description", "Description"),
                    .pex_col("value", "Value", "number"),
                    # A time or rate typed as published, made years (D262).
                    .pex_col("unit", "Unit", "select",
                             c("", names(.pex_param_units), .pex_dimension_units),
                             labels = c("(as used)", names(.pex_param_units),
                                        .pex_dimension_units), initial = ""),
                    .pex_col("dist", "Distribution (PSA)", "select",
                             .pex_choices$dist),
                    .pex_col("se", "SE", "number"),
                    .pex_col("min", "Min", "number"),
                    .pex_col("max", "Max", "number"),
                    .pex_col("dsa_low", "DSA low", "number"),
                    .pex_col("dsa_high", "DSA high", "number"),
                    .pex_col("source", "Source"),
                    # Hidden in links, reports and workbooks (D277).
                    .pex_col("confidential", "Confidential", "check")),
  calculations = list(.pex_col("name", "Name"),
                      .pex_col("description", "Description"),
                      .pex_col("expression", "Formula", "formula")),
  functions = list(.pex_col("name", "Name"),
                   .pex_col("arguments", "Arguments"),
                   .pex_col("expression", "Formula of the arguments"),
                   .pex_col("description", "Description")),
  tables = list(.pex_col("name", "Table"),
                .pex_col("x", "Key (x)", "number"),
                .pex_col("y", "Value (y)", "number"),
                # A second key (item 195).
                .pex_col("by", "Second key (optional)", "number")),
  # A tree has no time and discounts nothing, so its scenarios change its
  # parameters and calculations only.
  scenarios = {
    settings <- if (identical(model$type, "des")) {
      c("discount_costs", "discount_effects")
    } else if (identical(model$type, "decision_tree")) {
      character(0)
    } else {
      .pex_scenario_settings
    }
    list(.pex_col("scenario", "Scenario"),
         .pex_col("input", "Change", "select",
                  unique(c(model$parameters$name, model$calculations$name, settings))),
         .pex_col("value", "Value in the scenario", "formula"))
  },
  # Subgroups (D87) change parameters and calculations, and in a model with
  # cycles the time horizon (D220).
  subgroups = list(.pex_col("name", "Subgroup"),
                   .pex_col("description", "Description"),
                   .pex_col("weight", "Weight (share of the population)", "number")),
  subgroup_values = list(.pex_col("subgroup", "Subgroup", "select", model$subgroups$name),
                         .pex_col("input", "Change", "select",
                                  unique(c(model$parameters$name, model$calculations$name,
                                           if (isTRUE(model$type %in% c("markov", "psm"))) {
                                             "time_horizon"
                                           }))),
                         .pex_col("value", "Value in the subgroup", "formula")),
  # The parameters of sets of samples have the correlations of their samples
  # (D127), and those of Dirichlet groups the correlations of their group
  # (D183).
  correlations = {
    p <- model$parameters
    uncertain <- p$name[!p$dist %in% c("fixed", "samples", "dirichlet")]
    list(.pex_col("parameter_1", "Parameter", "select", uncertain),
         .pex_col("parameter_2", "Correlated with", "select", uncertain),
         .pex_col("correlation", "Correlation", "number"),
         .pex_col("kind", "Kind", "select", c("normal", "rank", "clayton", "gumbel", "frank"),
                  c("Between normal scores", "Rank (Spearman)", "Clayton copula (tau)",
                    "Gumbel copula (tau)", "Frank copula (tau)")))
  },
  dirichlet = list(.pex_col("group", "Group"),
                   .pex_col("parameter", "Parameter", "select",
                            model$parameters$name[model$parameters$dist == "dirichlet"]),
                   .pex_col("count", "Count", "number")),
  # Orders every PSA sample keeps (item 123).
  constraints = {
    p <- model$parameters
    drawn <- p$name[p$dist != "samples"]
    list(.pex_col("lower", "This parameter", "select", drawn),
         .pex_col("upper", "is at most", "select", drawn))
  },
  parameter_groups = list(.pex_col("group", "Group"),
                          .pex_col("parameter", "Parameter", "select",
                                   model$parameters$name)),
  # Results the model is expected to give (item 128).
  expected = list(.pex_col("strategy", "Strategy", "select", model$strategies$name),
                  .pex_col("outcome", "Result", "select", .pex_expected_outcomes(model)),
                  .pex_col("value", "Expected value", "number"),
                  .pex_col("tolerance", "Largest difference (blank: 6 digits)", "number"),
                  .pex_col("note", "Note")),
  # The last alive state of a partitioned survival model has the curve of
  # overall survival, so it is not offered twice.
  observed = {
    alive <- model$states$name[!(model$states$dead %in% TRUE)]
    curves <- if (identical(model$type, "psm")) alive[-length(alive)]
    list(.pex_col("strategy", "Strategy", "select", model$strategies$name),
         .pex_col("curve", "Curve", "select", c(.pex_os_curve, curves)),
         .pex_col("time", "Time (years)", "number"),
         .pex_col("survival", "Survival (0 to 1)", "number"))
  },
  budget = list(.pex_col("year", "Year", "number"),
                .pex_col("strategy", "Strategy", "select", model$strategies$name),
                .pex_col("current", "People, current mix", "number"),
                .pex_col("new", "People, new mix", "number")),
  # Price changes and scenarios of the budget table (D214).
  price_changes = list(.pex_col("strategy", "Strategy", "select", model$strategies$name),
                       .pex_col("category",
                                if (identical(model$type, "des")) "Cost outcome"
                                else "Cost category",
                                "select", if (!is.null(model)) .pex_cost_names(model)),
                       .pex_col("year", "From year", "number"),
                       .pex_col("multiplier", "Multiplier", "number")),
  # Reviewers' notes (D325): the part of the model, the row, the note and its
  # answer.
  # The Present page's design (items 218, 238, 239).
  present = list(.pex_col("kind", "Kind", "select", c("text", "input", "button", "question"),
                          labels = c("Text", "Input (slider)", "Button", "Question")),
                 .pex_col("name", "Parameter, psa or scenario"),
                 .pex_col("label", "Words shown"),
                 .pex_col("min", "Lowest", "number"),
                 .pex_col("max", "Highest (samples of a PSA)", "number"),
                 .pex_col("step", "Step", "number"),
                 .pex_col("choices", "Choices (separated by ;)")),
  # The value dossier's parts (item 256).
  dossier = list(.pex_col("part", "Part", "select",
                          c("summary", "disease", "technology", "evidence", "model", "results",
                            "uncertainty", "budget", "references", "custom", "input"),
                          labels = c("Key messages", "Disease and burden", "Technology",
                                     "Clinical evidence", "Economic model", "Results",
                                     "Uncertainty", "Budget impact", "References",
                                     "Part of one's own", "Input (buttons)")),
                 .pex_col("name", "Heading, or the input's parameter"),
                 .pex_col("text", "Text, or the input's values")),
  # Parameters' fields linked to cells of a workbook (survey D19).
  cell_links = list(.pex_col("parameter", "Parameter"),
                    .pex_col("field", "Field", "select", c("value", "se", "min", "max",
                                                           "dsa_low", "dsa_high"),
                             labels = c("Value", "SE", "Minimum", "Maximum", "DSA low",
                                        "DSA high")),
                    .pex_col("cell", "Cell, such as Inputs!C5, or a name")),
  review_notes = list(.pex_col("section", "Part of the model", "select",
                               setdiff(.pex_sections, "review_notes"),
                               labels = unname(.pex_change_sections[setdiff(.pex_sections,
                                                                            "review_notes")])),
                      .pex_col("row", "Row (its name)"), .pex_col("note", "Note"),
                      .pex_col("reply", "Reply"),
                      .pex_col("status", "Status", "select", c("open", "resolved")),
                      .pex_col("author", "Author")),
  budget_scenarios = list(.pex_col("scenario", "Scenario"),
                          .pex_col("year", "Year", "number"),
                          .pex_col("strategy", "Strategy", "select", model$strategies$name),
                          .pex_col("current", "People, current mix", "number"),
                          .pex_col("new", "People, new mix", "number")),
  # People already in a state at the start of the budget (D222): states other
  # than death.
  budget_prevalent = list(.pex_col("strategy", "Strategy", "select", model$strategies$name),
                          .pex_col("state", "State", "select",
                                   model$states$name[!model$states$dead]),
                          .pex_col("current", "People, current mix", "number"),
                          .pex_col("new", "People, new mix", "number")),
  # Calibration (D101): the targets and the parameters to calibrate.
  calibration_targets = list(.pex_col("strategy", "Strategy", "select", model$strategies$name),
                             # A simulation's states are its state item's values (D326).
                             if (identical(model$type, "des")) {
                               .pex_col("state", "State (a value of the state item)")
                             } else {
                               .pex_col("state", "State", "select", model$states$name)
                             },
                             .pex_col("time", "Time (years)", "number"),
                             .pex_col("share", "Share (0 to 1)", "number"),
                             .pex_col("weight", "Weight", "number"),
                             .pex_col("n", "People observed (a count; blank: none)",
                                      "number")),
  calibration_parameters = list(.pex_col("parameter", "Parameter", "select",
                                         model$parameters$name, counts = TRUE,
                                         initial = ""),
                                .pex_col("lower", "Lower bound", "number"),
                                .pex_col("upper", "Upper bound", "number"),
                                .pex_col("start", "Starting values")),
  # Patient-level simulations (D86). Reactions and outcomes name the items a
  # reaction can set: those of a patient, not of the whole run.
  events = list(.pex_col("name", "Event"),
                .pex_col("description", "Description")),
  # Resources the patients of a strategy share (D90).
  resources = list(.pex_col("name", "Resource"),
                   .pex_col("description", "Description"),
                   .pex_col("kind", "Kind", "select", .pex_des_resource_kinds,
                            labels = c("Units", "Shared value", "Group sessions",
                                       "Batches that start when full", "Stock with a flow")),
                   .pex_col("expression",
                            paste("Units, starting value, places per session, patients per",
                                  "batch or a stock's level"),
                            "formula"),
                   # Units that change at set times (D347): "2: 700; 5: 600"; a
                   # group session's times, "every; first" (item 222).
                   .pex_col("schedule",
                            paste("Units over time (year: units; ...), sessions (every; first)",
                                  "or a stock's flow (inflow; outflow rate)")),
                   # Costs of the resource (item 136).
                   .pex_col("cost_per_use", "Cost per use", "number"),
                   .pex_col("cost_in_use", "Cost per unit in use per year", "number"),
                   .pex_col("cost_per_unit", "Cost per unit per year", "number"),
                   # A higher priority takes a unit (item 246).
                   .pex_col("preempt", "Pre-emptive", "check")),
  items = list(.pex_col("name", "Item"),
               .pex_col("description", "Description"),
               .pex_col("level", "Computed", "select", .pex_des_levels,
                        labels = c("Once per run", "Per patient", "Per patient and strategy"),
                        initial = "patient_strategy"),
               .pex_col("expression", "Formula", "formula"),
               .pex_col("output", "Kept for each patient", "check")),
  reactions = {
    ev <- model$events$name
    items <- model$items$name[model$items$level != "run"]
    # Resources of units, which a release targets.
    units <- model$resources$name[model$resources$kind %in% c("units", "batches")]
    list(.pex_col("event", "When", "select", c("", ev), labels = c("At the start", ev),
                  counts = TRUE),
         .pex_col("strategy", "Strategy", "select", c("", model$strategies$name),
                  labels = c("All strategies", model$strategies$name)),
         .pex_col("action", "Action", "select", .pex_des_actions,
                  labels = c("Set an item", "Schedule an event", "Change an event's time",
                             "Remove an event", "End the simulation",
                             "Set a stream's number", "Release a resource",
                             "Signal the group", "Join a batch"), counts = TRUE),
         .pex_col("target", if (length(units)) "Item, event or resource" else "Item or event",
                  "select", c("", items, ev, units), labels = c("(none)", items, ev, units),
                  counts = TRUE),
         .pex_col("expression", "Formula", "formula"),
         .pex_col("condition", "Only if (blank: always)", "formula"))
  },
  outcomes = list(.pex_col("variable", "Item", "select",
                           model$items$name[model$items$level != "run"], counts = TRUE,
                           initial = ""),
                  .pex_col("kind", "Kind", "select", .pex_des_kinds,
                           labels = c("Cost", "QALYs", "Other")),
                  .pex_col("accrual", "Counted", "select", .pex_des_accruals,
                           labels = c("Over time (per year)", "At events (one-off)",
                                      "Per cycle")),
                  .pex_col("description", "Description"),
                  # A cost of society's only leaves the payer's totals (L38).
                  .pex_col("perspective", "Perspective", "select", c("payer", "societal"),
                           labels = c("Payer", "Society only"), initial = "payer"),
                  # An outcome of kind "other" compared in its own units (L34).
                  .pex_col("better", "Better", "select", c("", "fewer", "more"),
                           labels = c("(not compared)", "Fewer", "More"), initial = "")),
  patient_data = list(.pex_col("patient", "Patient", "number"),
                      .pex_col("variable", "Variable"),
                      .pex_col("value", "Value", "number")),
  # Changes at set times (item 258).
  timed_changes = list(.pex_col("time", "From time", "number"),
                       .pex_col("input", "Parameter or item", "select",
                                c(model$parameters$name, model$items$name), initial = ""),
                       .pex_col("value", "New value (formula)", "formula"))
)

.pex_grid_values <- function(model, section) {
  cats <- model$cost_categories$name
  outs <- model$natural_outcomes$name
  switch(section,
         transitions = model$states$name,
         state_values = c("utility", cats, outs),
         entry_values = c(cats, "qaly", outs),
         curves = "curve",
         initial_shares = "share",
         start_values = c(cats, "qaly", outs),
         node_values = .pex_tree_value_names(cats, outs),
         node_probabilities = "probability",
         node_payoffs = c(cats, "qaly", "ly", outs))
}

# The rows of a matrix grid: every state, except that a partitioned survival
# model has curves for its alive states only. A dead state is shown there
# only when it has a curve (from a file, or marked dead later), so that the
# curve can be deleted. A decision tree's values have a row per node, and its
# probabilities a row per branch (a node with a parent).
.pex_grid_states <- function(model, section, strategy) {
  nodes <- model$nodes
  if (section %in% c("node_values", "node_payoffs")) return(nodes$name)
  if (section == "node_probabilities") return(nodes$name[nzchar(nodes$parent)])
  states <- model$states$name
  if (section != "curves") return(states)
  has_curve <- states %in% model$curves$state[model$curves$strategy %in% strategy]
  states[!(model$states$dead %in% TRUE) | has_curve]
}

.pex_grid_get <- function(model, section, strategy = NULL) {
  if (section %in% .pex_matrix_sections) {
    return(.pex_grid_get_matrix(model, section, strategy))
  }
  rows <- model[[section]]
  if (section %in% .pex_id_sections) {
    rows <- cbind(data.frame(.id = sprintf("r%d", seq_len(nrow(rows)))), rows)
  }
  list(columns = .pex_grid_columns(section, model), rows = rows,
       options = list(add = TRUE), context = list(section = section))
}

.pex_grid_get_matrix <- function(model, section, strategy) {
  strategies <- model$strategies$name
  if (is.null(strategy) || !strategy %in% strategies) strategy <- strategies[1L]
  states <- .pex_grid_states(model, section, strategy)
  values <- .pex_grid_values(model, section)
  keys <- paste0("k", seq_along(values))
  tree <- section %in% c("node_values", .pex_tree_grids)
  first <- if (tree) "node" else if (section == "transitions") "from" else "state"
  df <- model[[if (tree) "node_values" else section]]
  df <- df[df$strategy %in% strategy, , drop = FALSE]
  target <- switch(section, transitions = df$to, curves = , initial_shares = rep(values, nrow(df)),
                   df$value)
  origin <- if (tree) df$node else if (section == "transitions") df$from else df$state
  rows <- stats::setNames(data.frame(states), first)
  if (section == "node_probabilities") {
    rows$parent <- model$nodes$parent[match(states, model$nodes$name)]
  }
  for (j in seq_along(values)) {
    col <- rep("", length(states))
    sel <- which(target == values[j] & origin %in% states)
    col[match(origin[sel], states)] <- df$expression[sel]
    rows[[keys[j]]] <- col
  }
  labels <- switch(section,
    transitions = values,
    state_values = c("Utility (per year)",
                     paste0("Cost: ", values[-1L],
                            ifelse(.pex_cost_units(model) == "year", " (per year)", " (per cycle)"),
                            recycle0 = TRUE)),
    entry_values = c(paste0("One-off cost: ", values[-length(values)], recycle0 = TRUE),
                     "One-off QALYs"),
    curves = "Survival curve: share in this state or an earlier one",
    initial_shares = "Share at start",
    start_values = c(paste0("Cost at the start: ", values[-length(values)], recycle0 = TRUE),
                     "QALYs at the start"),
    node_values = c("Probability",
                    paste0("Cost: ", values[-c(1L, length(values) - 0:1)], recycle0 = TRUE),
                    "QALYs", "Life years"),
    node_probabilities = "Probability",
    node_payoffs = c(paste0("Cost: ", values[-(length(values) - 0:1)], recycle0 = TRUE),
                     "QALYs", "Life years"))
  first_label <- if (tree) "Node" else if (section == "transitions") "From \u2192 to" else "State"
  columns <- c(list(.pex_col(first, first_label, "label")),
               if (section == "node_probabilities") {
                 list(.pex_col("parent", "Branches from", "label"))
               },
               lapply(seq_along(values), function(j) .pex_col(keys[j], labels[j], "formula")))
  list(columns = columns, rows = rows, options = list(add = FALSE),
       context = list(section = section, strategy = if (length(strategy)) strategy else "",
                      states = states, values = values, keys = keys))
}

# Edited rows (data frame, list of columns or empty list) as a data frame.
.pex_grid_rows <- function(rows) {
  if (is.null(rows) || length(rows) == 0L) return(data.frame())
  if (!is.data.frame(rows)) rows <- as.data.frame(rows, stringsAsFactors = FALSE)
  rows
}

.pex_grid_fail <- function(model, ids, msg) list(model = model, ids = ids, error = msg)

# Edits of text that is not a number in a number column are refused, in the
# words of the grid's labels, and the grid shows the model's value again (D37,
# D143). A blank is kept: "not given" in the columns whose blank means so
# (.pex_optional_numbers), a share at start of 0, and otherwise a missing
# value, which the checks report as an error.
.pex_grid_bad_number <- function(section, rows) {
  for (col in .pex_grid_columns(section)) {
    if (!identical(col$type, "number") || is.null(rows[[col$key]])) next
    txt <- .pex_text(rows[[col$key]])
    bad <- which(nzchar(txt) & is.na(.pex_number(txt)))
    if (length(bad) == 0L) next
    k <- bad[1L]
    name <- if (is.null(rows$name)) "" else .pex_text(rows$name)[k]
    return(paste0(col$label, " in row ", k, if (nzchar(name)) paste0(" (", .pex_q(name), ")"),
                  ": ", .pex_q(txt[k]), " is not a number. Use a point for decimals and ",
                  "no thousands separators, for example 1500.5."))
  }
  NULL
}

# The starts of a parameter to calibrate must be numbers, or the calibration
# would stop on them.
.pex_grid_bad_starts <- function(rows) {
  txt <- .pex_text(rows$start)
  bad <- which(vapply(txt, \(x) is.null(.pex_parse_starts(x)), logical(1)))
  if (length(bad) == 0L) return(NULL)
  k <- bad[1L]
  paste0("Starting values in row ", k, ": ", .pex_q(txt[k]), " is not one or more numbers. ",
         "Separate the numbers with spaces or semicolons and use a point for decimals, for ",
         "example 0.5 0.8.")
}

.pex_grid_set <- function(model, section, rows, ids = NULL, context = NULL, decimal = ".") {
  rows <- .pex_grid_rows(rows)
  # Numbers typed with a decimal comma (item 135).
  if (identical(decimal, ",")) {
    for (col in .pex_grid_columns(section, model)) {
      if (identical(col$type, "number") && !is.null(rows[[col$key]])) {
        rows[[col$key]] <- .pex_decimal_text(.pex_text(rows[[col$key]]), ",")
      }
    }
  }
  bad <- .pex_grid_bad_number(section, rows)
  if (is.null(bad) && section == "calibration_parameters" && !is.null(rows$start)) {
    bad <- .pex_grid_bad_starts(rows)
  }
  if (!is.null(bad)) return(.pex_grid_fail(model, ids, bad))
  out <- tryCatch({
    if (section %in% .pex_matrix_sections) {
      .pex_grid_set_matrix(model, section, rows, context)
    } else if (section %in% .pex_named_sections) {
      .pex_grid_set_named(model, section, rows, ids)
    } else if (section == "subgroups") {
      .pex_grid_set_subgroups(model, rows, ids)
    } else if (section %in% c("scenarios", "subgroup_values", "correlations", "constraints",
                              "expected", "dirichlet",
                              "observed", "parameter_groups", "budget", "price_changes",
                              "budget_scenarios", "budget_prevalent", "calibration_targets",
                              "calibration_parameters", "reactions", "outcomes",
                              "patient_data", "timed_changes", "review_notes", "functions",
                              "present", "dossier", "cell_links")) {
      x <- unclass(model)
      x[[section]] <- rows
      list(model = .pex_as_model(x), ids = ids, error = NULL)
    } else if (section %in% .pex_des_name_sections) {
      .pex_grid_set_des_names(model, section, rows, ids)
    } else {
      .pex_grid_set_formula_names(model, section, rows, ids)
    }
  }, error = function(e) .pex_grid_fail(model, ids, conditionMessage(e)))
  out
}

.pex_grid_set_named <- function(model, section, rows, ids) {
  old <- model[[section]]$name
  if (is.null(ids)) ids <- stats::setNames(old, paste0("r", seq_along(old)))
  label <- switch(section, states = "State", strategies = "Strategy",
                  cost_categories = "Cost category", natural_outcomes = "Outcome",
                  nodes = "Node")
  new_names <- .pex_text(if (is.null(rows$name)) character(nrow(rows)) else rows$name)
  if (any(!nzchar(new_names))) {
    return(.pex_grid_fail(model, ids, paste(label, "names cannot be empty.")))
  }
  dup <- new_names[duplicated(new_names)]
  if (length(dup) > 0L) {
    return(.pex_grid_fail(model, ids, paste0(label, " names must be unique: ",
                                             .pex_q(dup[1L]), " is used more than once.")))
  }
  # Cost categories share the value column with "utility" and "qaly" (and, in
  # a tree, "probability" and "ly"), so a category with such a name would
  # merge with those rows.
  # Outcomes counted in their own units share the column too (D255), so a
  # cost category and an outcome cannot have the same name.
  reserved <- if (section == "cost_categories") {
    intersect(new_names, c(.pex_reserved_categories(model$type), model$natural_outcomes$name))
  } else if (section == "natural_outcomes") {
    intersect(new_names, c(.pex_reserved_categories(model$type), model$cost_categories$name))
  }
  if (length(reserved) > 0L) {
    return(.pex_grid_fail(model, ids, paste0(.pex_q(reserved[1L]), " is a reserved name or ",
                                             "the name of another value; choose another ",
                                             tolower(label), " name.")))
  }
  row_ids <- if (is.null(rows$.id)) rep("", nrow(rows)) else .pex_text(rows$.id)
  blank <- !nzchar(row_ids)
  row_ids[blank] <- paste0("n", seq_len(sum(blank)), "_", nrow(rows))
  if (anyDuplicated(row_ids)) {
    return(.pex_grid_fail(model, ids, "The table has duplicate row ids; it has been refreshed."))
  }
  was <- unname(ids[row_ids])
  if (any(!is.na(was) & !was %in% old)) {
    return(.pex_grid_fail(model, ids, paste0("The ", tolower(label), " list has changed ",
                                             "since this table was shown; it has been refreshed.")))
  }
  kept <- !is.na(was)
  map <- stats::setNames(new_names[kept], was[kept])
  rename <- function(v) unname(map[v])
  # Observed survival and the budget table follow a renamed state or strategy
  # and go with a deleted one (rename() gives NA); overall survival and
  # unknown names stay.
  follow <- function(ob, col) {
    v <- ob[[col]]
    own <- v %in% old & (col != "curve" | v != .pex_os_curve)
    v[own] <- rename(v[own])
    ob[[col]] <- v
    ob[!is.na(v), , drop = FALSE]
  }

  x <- unclass(model)
  rows$name <- new_names
  rows$.id <- NULL
  if (section == "states") {
    # A blank share means 0; text that is not a number stays missing so the
    # checks report it. The grid of a partitioned survival model has no
    # starting shares or limits on the time in a state: their values are
    # kept, for a switch back to Markov (0 and no limit for a new state).
    if (is.null(rows$initial)) {
      rows$initial <- ifelse(kept, x$states$initial[match(was, old)], 0)
    } else {
      initial <- rows$initial
      rows$initial <- .pex_number(initial)
      rows$initial[!nzchar(.pex_text(initial))] <- 0
    }
    if (is.null(rows$max_cycle_in_state)) {
      rows$max_cycle_in_state <- x$states$max_cycle_in_state[match(was, old)]
    }
    tr <- x$transitions
    tr <- tr[tr$from %in% names(map) & tr$to %in% names(map), , drop = FALSE]
    tr$from <- rename(tr$from)
    tr$to <- rename(tr$to)
    x$transitions <- tr
    for (sec in c("state_values", "entry_values", "curves", "initial_shares", "start_values")) {
      df <- x[[sec]]
      df <- df[df$state %in% names(map), , drop = FALSE]
      df$state <- rename(df$state)
      x[[sec]] <- df
    }
    x$observed <- follow(x$observed, "curve")
    x$budget_prevalent <- follow(x$budget_prevalent, "state")
    x$calibration_targets <- follow(x$calibration_targets, "state")
  } else if (section == "nodes") {
    # A renamed node keeps its values and stays the parent of its branches. A
    # deleted node's values go, and its branches keep it as their parent, which
    # the checks report.
    parent <- .pex_text(if (is.null(rows$parent)) character(nrow(rows)) else rows$parent)
    own <- parent %in% names(map)
    parent[own] <- rename(parent[own])
    rows$parent <- parent
    # A link follows a renamed node (item 106); one to a deleted node stays,
    # which the checks report.
    link <- .pex_text(if (is.null(rows$link)) character(nrow(rows)) else rows$link)
    own <- link %in% names(map)
    link[own] <- rename(link[own])
    rows$link <- link
    nv <- x$node_values
    nv <- nv[nv$node %in% names(map), , drop = FALSE]
    nv$node <- rename(nv$node)
    x$node_values <- nv
  } else if (section == "strategies") {
    source <- if (any(kept)) new_names[kept][1L] else NA_character_
    added <- new_names[!kept]
    for (sec in .pex_strategy_sections) {
      df <- x[[sec]]
      df <- df[df$strategy %in% names(map), , drop = FALSE]
      df$strategy <- rename(df$strategy)
      # An added strategy takes the first strategy's formulas as a template
      # but starts as the health states say, not with its starting shares,
      # and has no values at the start.
      copy_to <- if (sec %in% c("initial_shares", "start_values")) character(0) else added
      copies <- lapply(copy_to, function(s) {
        d <- df[df$strategy %in% source, , drop = FALSE]
        d$strategy <- rep(s, nrow(d))
        d
      })
      x[[sec]] <- do.call(rbind, c(list(df), copies))
    }
    x$observed <- follow(x$observed, "strategy")
    x$budget <- follow(x$budget, "strategy")
    x$price_changes <- follow(x$price_changes, "strategy")
    x$budget_scenarios <- follow(x$budget_scenarios, "strategy")
    x$budget_prevalent <- follow(x$budget_prevalent, "strategy")
    x$calibration_targets <- follow(x$calibration_targets, "strategy")
    if (!is.null(x$expected)) x$expected <- follow(x$expected, "strategy")
    # A simulation's reactions go with a deleted strategy, and its formulas
    # follow a renamed one where they compare `strategy` with its name.
    x$reactions <- follow(x$reactions, "strategy")
    renamed <- map[names(map) != map]
    if (length(renamed) > 0L) {
      x$items$expression <- .pex_rename_strategy_strings(x$items$expression, renamed)
      for (col in c("expression", "condition")) {
        x$reactions[[col]] <- .pex_rename_strategy_strings(x$reactions[[col]], renamed)
      }
    }
    comp <- x$settings$comparator
    if (!is.na(comp)) {
      x$settings$comparator <- if (comp %in% names(map)) rename(comp) else NA_character_
    }
    # The analysis settings follow a renamed strategy and keep a deleted one
    # until another is chosen (D83).
    iv <- x$analysis_settings$threshold_strategy
    if (isTRUE(iv %in% names(map))) x$analysis_settings$threshold_strategy <- rename(iv)
  } else {
    for (sec in c("state_values", "entry_values", "start_values", "node_values")) {
      df <- x[[sec]]
      is_cat <- df$value %in% old
      df <- df[!is_cat | df$value %in% names(map), , drop = FALSE]
      is_cat <- df$value %in% old
      df$value[is_cat] <- rename(df$value[is_cat])
      x[[sec]] <- df
    }
    if (section == "cost_categories") {
      x$price_changes <- follow(x$price_changes, "category")
      cats <- x$analysis_settings$budget_categories
      hit <- cats %in% names(map)
      if (any(hit)) {
        cats[hit] <- rename(cats[hit])
        x$analysis_settings$budget_categories <- cats
      }
    }
  }
  x[[section]] <- rows
  list(model = .pex_as_model(x), ids = stats::setNames(new_names, row_ids), error = NULL)
}

# The clean renames of an edited list of names, as a map from old to new
# names: every row that had the old name now has the same new name, the old
# name is gone (also from the `others` lists), and the new name is valid and
# not `taken`. Names moved between rows (rows pasted in another order) give
# none, as do invalid names; the checks report any unknown name. Ids from an
# older version of the list cannot say what was renamed.
.pex_grid_renames <- function(old, new_names, was, others, taken) {
  map <- character(0)
  if (!all(is.na(was) | was %in% old)) return(map)
  for (from in unique(was[!is.na(was) & was != new_names])) {
    to <- unique(new_names[was %in% from])
    if (length(to) == 1L && !from %in% c(new_names, others) &&
        identical(unique(was[new_names == to]), from) &&
        grepl("^[A-Za-z][A-Za-z0-9_.]*$", to) && !to %in% taken) {
      map[[from]] <- to
    }
  }
  map
}

# The row ids of an edited list; new rows get ids of their own.
.pex_grid_row_ids <- function(rows) {
  row_ids <- if (is.null(rows$.id)) rep("", nrow(rows)) else .pex_text(rows$.id)
  blank <- !nzchar(row_ids)
  row_ids[blank] <- sprintf("n%d_%d", seq_len(sum(blank)), nrow(rows))
  row_ids
}

# The names a rename to a parameter, calculation, table, item or event
# cannot take: the reserved names of the model's type.
.pex_grid_reserved <- function(model) {
  if (identical(model$type, "des")) .pex_des_reserved() else .pex_reserved_names()
}

# Parameters, calculations and tables. A clean rename (.pex_grid_renames())
# rewrites the formulas that use the old name, those of a simulation's items
# and reactions included. Scenarios and subgroups follow renamed parameters
# and calculations, and their calculation formulas are rewritten too;
# correlations, parameter groups, calibration parameters and sets of samples
# (D127) follow renamed parameters, and the samples of a deleted parameter
# go. `changed` lists the sections with grids that were rewritten, so the app
# can show them again.
.pex_grid_set_formula_names <- function(model, section, rows, ids) {
  old <- model[[section]]$name
  if (is.null(ids)) ids <- stats::setNames(old, sprintf("r%d", seq_along(old)))
  new_names <- .pex_text(if (is.null(rows$name)) character(nrow(rows)) else rows$name)
  row_ids <- .pex_grid_row_ids(rows)
  if (anyDuplicated(row_ids)) {
    return(.pex_grid_fail(model, ids, "The table has duplicate row ids; it has been refreshed."))
  }
  was <- unname(ids[row_ids])
  others <- c(unlist(lapply(setdiff(.pex_formula_name_sections, section),
                            function(s) model[[s]]$name)),
              model$items$name, model$events$name, model$resources$name)
  map <- .pex_grid_renames(old, new_names, was, others,
                           c(.pex_grid_reserved(model), others, old))
  x <- unclass(model)
  rows$.id <- NULL
  x[[section]] <- rows
  changed <- character(0)
  if (length(map) > 0L) {
    for (sec in names(.pex_formula_columns)) {
      for (col in .pex_formula_columns[[sec]]) {
        e <- x[[sec]][[col]]
        renamed <- .pex_rename_symbols(e, map)
        if (!identical(renamed, e)) {
          x[[sec]][[col]] <- renamed
          changed <- union(changed, .pex_section_grids[[sec]] %||% sec)
        }
      }
    }
    for (sec in c("scenarios", "subgroup_values")) {
      df <- x[[sec]]
      input <- df$input
      if (section != "tables") {
        hit <- input %in% names(map)
        input[hit] <- unname(map[input[hit]])
      }
      value <- df$value
      formula <- input %in% x$calculations$name
      value[formula] <- .pex_rename_symbols(value[formula], map)
      if (!identical(input, df$input) || !identical(value, df$value)) {
        x[[sec]]$input <- input
        x[[sec]]$value <- value
        changed <- c(changed, sec)
      }
    }
    cr <- x$correlations
    if (section == "parameters" && any(c(cr$parameter_1, cr$parameter_2) %in% names(map))) {
      for (col in c("parameter_1", "parameter_2")) {
        hit <- cr[[col]] %in% names(map)
        x$correlations[[col]][hit] <- unname(map[cr[[col]][hit]])
      }
      changed <- c(changed, "correlations")
    }
    dg <- x$dirichlet
    if (section == "parameters" && any(dg$parameter %in% names(map))) {
      hit <- dg$parameter %in% names(map)
      x$dirichlet$parameter[hit] <- unname(map[dg$parameter[hit]])
      changed <- c(changed, "dirichlet")
    }
    cs <- x$constraints
    if (section == "parameters" && !is.null(cs) &&
        any(c(cs$lower, cs$upper) %in% names(map))) {
      for (col in c("lower", "upper")) {
        hit <- cs[[col]] %in% names(map)
        x$constraints[[col]][hit] <- unname(map[cs[[col]][hit]])
      }
      changed <- c(changed, "constraints")
    }
    pg <- x$parameter_groups
    if (section == "parameters" && any(pg$parameter %in% names(map))) {
      hit <- pg$parameter %in% names(map)
      x$parameter_groups$parameter[hit] <- unname(map[pg$parameter[hit]])
      changed <- c(changed, "parameter_groups")
    }
    cp <- x$calibration_parameters
    if (section == "parameters" && any(cp$parameter %in% names(map))) {
      hit <- cp$parameter %in% names(map)
      x$calibration_parameters$parameter[hit] <- unname(map[cp$parameter[hit]])
      changed <- c(changed, "calibration_parameters")
    }
    sm <- x$samples
    if (section == "parameters" && any(sm$parameter %in% names(map))) {
      hit <- sm$parameter %in% names(map)
      x$samples$parameter[hit] <- unname(map[sm$parameter[hit]])
    }
    if (section == "parameters") {
      for (field in c("threshold_parameter", "twoway_x", "twoway_y")) {
        v <- x$analysis_settings[[field]]
        if (isTRUE(v %in% names(map))) x$analysis_settings[[field]] <- unname(map[[v]])
      }
    }
  }
  # A deleted parameter's row takes its samples, unless a row still has its
  # name; a set left without parameters is gone.
  if (section == "parameters") {
    gone <- x$samples$parameter %in% setdiff(setdiff(old, was), new_names)
    if (any(gone)) x$samples <- .pex_rows(x$samples, !gone)
  }
  list(model = .pex_as_model(x), ids = stats::setNames(new_names, row_ids),
       error = NULL, changed = changed)
}

# Subgroups (D87), with the rules of the named sections: names must be given
# and unique, a renamed subgroup keeps its value rows under the new name, and
# a deleted one loses them. Value rows of a name that is not a subgroup stay,
# and the checks list them.
.pex_grid_set_subgroups <- function(model, rows, ids) {
  old <- model$subgroups$name
  if (is.null(ids)) ids <- stats::setNames(old, sprintf("r%d", seq_along(old)))
  n <- nrow(rows)
  new_names <- .pex_text(if (is.null(rows$name)) character(n) else rows$name)
  if (any(!nzchar(new_names))) {
    return(.pex_grid_fail(model, ids, "Subgroup names cannot be empty."))
  }
  dup <- new_names[duplicated(new_names)]
  if (length(dup) > 0L) {
    return(.pex_grid_fail(model, ids, paste0("Subgroup names must be unique: ",
                                             .pex_q(dup[1L]), " is used more than once.")))
  }
  row_ids <- .pex_grid_row_ids(rows)
  if (anyDuplicated(row_ids)) {
    return(.pex_grid_fail(model, ids, "The table has duplicate row ids; it has been refreshed."))
  }
  was <- unname(ids[row_ids])
  if (any(!is.na(was) & !was %in% old)) {
    return(.pex_grid_fail(model, ids, paste0("The subgroup list has changed since this table ",
                                             "was shown; it has been refreshed.")))
  }
  map <- stats::setNames(new_names[!is.na(was)], was[!is.na(was)])
  x <- unclass(model)
  sv <- x$subgroup_values
  own <- sv$subgroup %in% old
  sv$subgroup[own] <- unname(map[sv$subgroup[own]])
  x$subgroup_values <- sv[!is.na(sv$subgroup), , drop = FALSE]
  x$subgroups <- data.frame(
    name = new_names,
    description = .pex_text(if (is.null(rows$description)) character(n) else rows$description),
    weight = if (is.null(rows$weight)) rep(NA_real_, n) else .pex_number(rows$weight),
    stringsAsFactors = FALSE)
  list(model = .pex_as_model(x), ids = stats::setNames(new_names, row_ids), error = NULL)
}

# A simulation's items, events and resources, with the clean renames of
# parameters: an item is renamed in the formulas of items and reactions, in
# the reactions' targets and in the outcomes; an event in the reactions'
# events and targets and in their formulas, where start formulas use the
# times of the events scheduled above them, get_event() and has_event() name
# events in quotes and a release names the event the next patient in the
# queue has; a resource in the formulas of items and reactions and in the
# reactions' targets (a release). Rows that use a deleted item, event or
# resource stay, and the checks list them.
.pex_grid_set_des_names <- function(model, section, rows, ids) {
  old <- model[[section]]$name
  if (is.null(ids)) ids <- stats::setNames(old, sprintf("r%d", seq_along(old)))
  new_names <- .pex_text(if (is.null(rows$name)) character(nrow(rows)) else rows$name)
  row_ids <- .pex_grid_row_ids(rows)
  if (anyDuplicated(row_ids)) {
    return(.pex_grid_fail(model, ids, "The table has duplicate row ids; it has been refreshed."))
  }
  events <- section == "events"
  others <- c(model$parameters$name, model$calculations$name, unique(model$tables$name),
              unlist(lapply(setdiff(.pex_des_name_sections, section), \(s) model[[s]]$name)))
  map <- .pex_grid_renames(old, new_names, unname(ids[row_ids]), others,
                           c(.pex_des_reserved(), others, old))
  x <- unclass(model)
  rows$.id <- NULL
  x[[section]] <- rows
  changed <- character(0)
  if (length(map) > 0L) {
    rename <- function(v) {
      hit <- v %in% names(map)
      v[hit] <- unname(map[v[hit]])
      v
    }
    if (!events) {
      e <- .pex_rename_symbols(x$items$expression, map)
      if (!identical(e, x$items$expression)) {
        x$items$expression <- e
        changed <- "items"
      }
    }
    rx <- x$reactions
    if (events) rx$event <- rename(rx$event)
    rx$target <- rename(rx$target)
    for (col in c("expression", "condition")) {
      rx[[col]] <- .pex_rename_symbols(rx[[col]], map, event_calls = events)
    }
    if (!identical(rx, x$reactions)) {
      x$reactions <- rx
      changed <- c(changed, "reactions")
    }
    v <- rename(x$outcomes$variable)
    if (section == "items" && !identical(v, x$outcomes$variable)) {
      x$outcomes$variable <- v
      changed <- c(changed, "outcomes")
    }
  }
  list(model = .pex_as_model(x), ids = stats::setNames(new_names, row_ids), error = NULL,
       changed = changed)
}

.pex_grid_set_matrix <- function(model, section, rows, context) {
  values <- .pex_grid_values(model, section)
  tree <- section %in% .pex_tree_grids
  first <- if (tree) "node" else if (section == "transitions") "from" else "state"
  strategy <- unlist(context$strategy)
  states <- .pex_grid_states(model, section, strategy)
  current <- length(strategy) == 1L && strategy %in% model$strategies$name &&
    identical(as.character(unlist(context$states)), states) &&
    identical(as.character(unlist(context$values)), values) &&
    nrow(rows) == length(states) && identical(.pex_text(rows[[first]]), states)
  if (!isTRUE(current)) {
    return(.pex_grid_fail(model, NULL, paste(
      "The model structure has changed since this table was shown; it has been",
      "refreshed, so please enter your last change again.")))
  }
  keys <- as.character(unlist(context$keys))
  cells <- lapply(seq_along(values), function(j) {
    expr <- if (is.null(rows[[keys[j]]])) rep("", nrow(rows)) else .pex_text(rows[[keys[j]]])
    keep <- nzchar(expr)
    data.frame(origin = states[keep], target = rep(values[j], sum(keep)),
               expression = expr[keep])
  })
  empty <- data.frame(origin = character(0), target = character(0),
                      expression = character(0))
  cells <- do.call(rbind, c(list(empty), cells))
  new <- switch(section,
    transitions = data.frame(strategy = rep(strategy, nrow(cells)), from = cells$origin,
                             to = cells$target, expression = cells$expression),
    curves = ,
    initial_shares = data.frame(strategy = rep(strategy, nrow(cells)), state = cells$origin,
                                expression = cells$expression),
    node_probabilities = ,
    node_payoffs = data.frame(strategy = rep(strategy, nrow(cells)), node = cells$origin,
                              value = cells$target, expression = cells$expression),
    data.frame(strategy = rep(strategy, nrow(cells)), state = cells$origin,
               value = cells$target, expression = cells$expression))
  x <- unclass(model)
  target <- if (tree) "node_values" else section
  old <- x[[target]]
  # A grid replaces its strategy's rows: in a tree, those of the nodes it
  # lists (the probabilities of a node without a parent stay), either their
  # probabilities or their other values.
  replaced <- old$strategy == strategy
  if (tree) replaced <- replaced & old$node %in% states
  if (section == "node_probabilities") replaced <- replaced & old$value == "probability"
  if (section == "node_payoffs") replaced <- replaced & old$value != "probability"
  x[[target]] <- rbind(old[!replaced, , drop = FALSE], new)
  list(model = .pex_as_model(x), ids = NULL, error = NULL)
}

# The cells that an edit of strategy `strategy`'s matrix grid changed, set the
# same in every other strategy (D217): `before` and `after` are the model
# before and after the edit. A cell is a row of the grid's table by its key
# columns; a cell the edit cleared is removed from every strategy, and one it
# filled or changed gets the same formula in every strategy.
.pex_grid_spread <- function(before, after, section, strategy) {
  target <- if (section %in% .pex_tree_grids) "node_values" else section
  keys <- switch(section, transitions = c("from", "to"), curves = , initial_shares = "state",
                 node_probabilities = , node_payoffs = c("node", "value"), c("state", "value"))
  cell <- \(d) do.call(paste, c(unname(as.list(d[keys])), sep = "\r"))
  old <- before[[target]][before[[target]]$strategy == strategy, , drop = FALSE]
  new <- after[[target]][after[[target]]$strategy == strategy, , drop = FALSE]
  old_key <- cell(old)
  new_key <- cell(new)
  filled <- new[!new_key %in% old_key |
                  new$expression != old$expression[match(new_key, old_key)], , drop = FALSE]
  changed <- c(cell(filled), setdiff(old_key, new_key))
  others <- setdiff(after$strategies$name, strategy)
  if (length(changed) == 0L || length(others) == 0L) return(after)
  rows <- after[[target]]
  copies <- filled[rep(seq_len(nrow(filled)), times = length(others)), , drop = FALSE]
  copies$strategy <- rep(others, each = nrow(filled))
  x <- unclass(after)
  x[[target]] <- rbind(rows[!(rows$strategy %in% others & cell(rows) %in% changed), , drop = FALSE],
                       copies)
  .pex_as_model(x)
}

# Adds strategy `name` as a copy of strategy `from`: its description and its
# rows of transitions, state values, values on entry, curves, starting
# shares, values at the start and node values. Models keep one row per
# strategy and cell, so the copy has exactly the formulas of `from`.
.pex_copy_strategy <- function(model, from, name) {
  x <- unclass(model)
  source <- x$strategies[x$strategies$name == from, , drop = FALSE]
  source$name <- name
  x$strategies <- rbind(x$strategies, source)
  for (sec in .pex_strategy_sections) {
    d <- x[[sec]][x[[sec]]$strategy %in% from, , drop = FALSE]
    d$strategy <- rep(name, nrow(d))
    x[[sec]] <- rbind(x[[sec]], d)
  }
  .pex_as_model(x)
}

# Parses the JSON sent by a grid in the app: list(rows, context, nonce,
# version), where the nonce numbers the grid's edits and the version the rows
# the server last sent it (each NULL when it is not one number).
.pex_grid_input <- function(json) {
  x <- jsonlite::parse_json(json, simplifyVector = TRUE, simplifyMatrix = FALSE)
  number <- \(v) if (is.numeric(v) && length(v) == 1L && is.finite(v)) v
  list(rows = .pex_grid_rows(x[["rows"]]), context = x[["context"]],
       nonce = number(x[["nonce"]]), version = number(x[["version"]]))
}
