# Tests for R/pex_app_guided_f.R

# The tags under x (x itself included) for which keep() is TRUE.
pex_ui_tags <- function(x, keep = \(t) TRUE) {
  out <- list()
  walk <- function(x) {
    if (inherits(x, "shiny.tag")) {
      if (keep(x)) out[[length(out) + 1L]] <<- x
      lapply(x$children, walk)
    } else if (is.list(x)) {
      lapply(x, walk)
    }
  }
  walk(x)
  out
}
pex_has_class <- function(cls) {
  \(t) cls %in% strsplit(shiny::tagGetAttribute(t, "class") %||% "", " ")[[1L]]
}

test_that("each guided note is placed once and holds text only", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  notes <- pex_ui_tags(.pex_ui(), pex_has_class("pex-guided"))
  keys <- vapply(notes, shiny::tagGetAttribute, "", "data-pex-guide")
  expect_setequal(names(.pex_guided_text),
                  c("start", "settings", "states", "strategies", "parameters", "transitions",
                    "curves", "fit", "values", "check", "results", "dsa", "twoway",
                    "scenarios", "subgroups", "psa", "export", "events", "items",
                    "reactions", "tree", "probabilities", "tree_values"))
  expect_setequal(keys, names(.pex_guided_text))
  expect_equal(anyDuplicated(keys), 0L)
  for (note in notes) {
    inside <- pex_ui_tags(note$children)
    plain <- vapply(inside, function(t) {
      is.null(shiny::tagGetAttribute(t, "id")) &&
        !t$name %in% c("input", "select", "textarea", "button", "a")
    }, logical(1))
    expect_true(all(plain), label = shiny::tagGetAttribute(note, "data-pex-guide"))
  }
})

test_that("the expert-only elements are the listed options and hold their inputs", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  marked <- pex_ui_tags(.pex_ui(), pex_has_class("pex-expert"))
  options <- vapply(marked, shiny::tagGetAttribute, "", "data-pex-option")
  expect_setequal(options, c("correlations", "value_of_information", "r_script",
                             "accumulate", "transitions", "cycle_after"))
  expect_setequal(.pex_expert_options$option, options)
  ids <- function(option) unlist(marked[options == option])
  expect_true(all(c("grid_correlations", "mx_open") %in% ids("correlations")))
  expect_true(all(c("psa_loss", "psa_evpi", "voi_people", "psa_evppi",
                    "grid_parameter_groups") %in% ids("value_of_information")))
  expect_true("dl_r" %in% ids("r_script"))
  expect_true("set_accumulate" %in% ids("accumulate"))
  expect_true("set_transitions" %in% ids("transitions"))
  for (id in c("set_correction", "set_discount_timing", "grid_tables", "grid_states",
               "psa_ce", "psa_ceac", "psa_conv", "run_tw", "grid_budget")) {
    expect_false(id %in% unlist(marked), label = id)
  }
})

test_that("the value of a study card is expert-only and holds its inputs", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  marked <- pex_ui_tags(.pex_ui(), pex_has_class("pex-expert"))
  options <- vapply(marked, shiny::tagGetAttribute, "", "data-pex-option")
  ids <- unlist(marked[options == "value_of_information"])
  expect_true(all(c("evsi_design", "evsi_parameter", "evsi_parameter2", "evsi_sd", "evsi_n",
                    "run_evsi", "psa_evsi", "evsi_table") %in% ids))
})

test_that("the net benefit of a study card is expert-only and holds its inputs", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  marked <- pex_ui_tags(.pex_ui(), pex_has_class("pex-expert"))
  options <- vapply(marked, shiny::tagGetAttribute, "", "data-pex-option")
  ids <- unlist(marked[options == "value_of_information"])
  expect_true(all(c("enbs_setup", "enbs_per_person", "enbs_note", "psa_enbs", "enbs_table") %in%
                    ids))
})

test_that("the standard errors' boxes and the EVPPI table are in the expert-only cards", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  marked <- pex_ui_tags(.pex_ui(), pex_has_class("pex-expert"))
  options <- vapply(marked, shiny::tagGetAttribute, "", "data-pex-option")
  ids <- unlist(marked[options == "value_of_information"])
  expect_true(all(c("evppi_se", "evppi_table", "evsi_se") %in% ids))
})

test_that("the boxes of the costs' 95% intervals are in the expert-only card", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  marked <- pex_ui_tags(.pex_ui(), pex_has_class("pex-expert"))
  options <- vapply(marked, shiny::tagGetAttribute, "", "data-pex-option")
  ids <- unlist(marked[options == "value_of_information"])
  expect_true(all(c("enbs_setup_low", "enbs_setup_high", "enbs_per_person_low",
                    "enbs_per_person_high") %in% ids))
})

test_that("the samples panel is in the expert view's parameters page", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  marked <- pex_ui_tags(.pex_ui(), pex_has_class("pex-expert"))
  options <- vapply(marked, shiny::tagGetAttribute, "", "data-pex-option")
  ids <- unlist(marked[options == "correlations"])
  expect_true(all(c("smp_table", "smp_file", "smp_file_note", "smp_set", "smp_value", "smp_add",
                    "smp_note", "smp_remove_set", "smp_remove") %in% ids))
})

test_that("the view switch and the welcome dialogue are buttons, not inputs", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  ui <- .pex_ui()
  view <- pex_ui_tags(ui, \(t) !is.null(shiny::tagGetAttribute(t, "data-pex-view")))
  expect_length(view, 4L)
  expect_true(all(vapply(view, \(b) b$name == "button", logical(1))))
  expect_setequal(vapply(view, shiny::tagGetAttribute, "", "data-pex-view"),
                  c("guided", "expert"))
  for (b in view) {
    expect_null(shiny::tagGetAttribute(b, "id"))
    expect_false(grepl("action-button", shiny::tagGetAttribute(b, "class")))
  }
  expect_length(pex_ui_tags(ui, \(t) identical(shiny::tagGetAttribute(t, "id"), "pex-welcome")),
                1L)
})

test_that("the welcome can be closed without choosing a view", {
  skip_if_not_installed("shiny")
  html <- as.character(.pex_welcome())
  expect_match(html, "class=\"btn-close\" data-bs-dismiss=\"modal\"", fixed = TRUE)
  expect_no_match(html, "data-bs-backdrop", fixed = TRUE)
  expect_no_match(html, "data-bs-keyboard", fixed = TRUE)
})

test_that("Undo and Redo name their keys", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  ui <- .pex_ui()
  title <- function(id) {
    b <- pex_ui_tags(ui, \(t) identical(shiny::tagGetAttribute(t, "id"), id))
    shiny::tagGetAttribute(b[[1L]], "title")
  }
  expect_identical(title("undo"), "Undo the last change (Ctrl+Z)")
  expect_identical(title("redo"), "Redo the change undone (Ctrl+Y)")
})

test_that("the web version's welcome says that models stay on the computer", {
  skip_if_not_installed("shiny")
  squish <- \(x) gsub("\\s+", " ", as.character(x))
  expect_no_match(squish(.pex_welcome()), "sends them nowhere", fixed = TRUE)
  old <- options(pexeasy.web = TRUE)
  on.exit(options(old))
  expect_match(squish(.pex_welcome()),
               paste("Your models stay on your computer: PExEasy runs in this page and",
                     "sends them nowhere. Help &gt; About PExEasy says more"), fixed = TRUE)
})

test_that(".pex_expert_options_used lists the expert options a model uses", {
  expect_identical(.pex_expert_options_used(pex_example("hiv")), character(0))
  expect_identical(.pex_expert_options_used(pex_example("thr")),
                   "correlations between parameters (Build > 5. Parameters)")
  m <- pex_test_three_state()
  m$settings$discount_timing <- "end"
  m$analysis_settings$population_people <- 1000
  m <- pex_add_parameter_groups(m, data.frame(group = "U", parameter = c("u_H", "u_S")))
  m <- pex_add_correlations(m, data.frame(parameter_1 = "u_H", parameter_2 = "u_S",
                                          correlation = 0.3))
  expect_identical(.pex_expert_options_used(m), c(
    "correlations between parameters (Build > 5. Parameters)",
    "groups of parameters for the value of information (Sensitivity > Probabilistic (PSA))",
    "a population for the value of information (Sensitivity > Probabilistic (PSA))"))
  m <- pex_example("ssd_sim")
  m$settings$accumulate <- "backward"
  expect_identical(.pex_expert_options_used(m),
                   "values that accrue over time counted backward (Build > 2. Settings)")
})

test_that(".pex_expert_options_used lists sets of samples", {
  m <- pex_set_samples(pex_test_three_state(), data.frame(u_H = c(0.8, 0.9)), "U")
  expect_identical(.pex_expert_options_used(m),
                   "sets of samples for the PSA (Build > 5. Parameters)")
  m <- pex_set_samples(pex_example("thr"), data.frame(u_successP = c(0.8, 0.85)), "U")
  expect_identical(.pex_expert_options_used(m), c(
    "correlations between parameters (Build > 5. Parameters)",
    "sets of samples for the PSA (Build > 5. Parameters)"))
})

test_that("the guided note on events says when a simulation needs resources", {
  note <- .pex_guided_text$events
  expect_true(any(grepl("seize()", note, fixed = TRUE) &
                    grepl("Patients share the resources", note, fixed = TRUE)))
})

test_that("the guided note on transitions names the helpers of two or more ways out", {
  note <- paste(.pex_guided_text$transitions, collapse = " ")
  expect_match(note, "competing_prob(p_progress, p_death)", fixed = TRUE)
  expect_match(note, "competing_prob(p_death, p_progress)", fixed = TRUE)
  expect_match(note, "rescale_competing()", fixed = TRUE)
})

test_that("the guided notes say what applies to a decision tree", {
  for (key in c("start", "settings", "strategies", "parameters", "results")) {
    expect_true(any(grepl("decision tree", .pex_guided_text[[key]], fixed = TRUE)), label = key)
  }
})

test_that("a tree's discounting from the end of a cycle is not an expert option it uses", {
  m <- pex_example("migraine_tree")
  m$settings$discount_timing <- "end"
  expect_identical(.pex_expert_options_used(m), character(0))
  h <- pex_example("hiv")
  h$settings$discount_timing <- "end"
  expect_identical(.pex_expert_options_used(h), character(0))
})

test_that("the guided note on costs and utilities is shown for models with cycles only", {
  skip_if_not_installed("shiny")
  skip_if_not_installed("bslib")
  cycles <- "input.set_type == 'markov' || input.set_type == 'psm'"
  panels <- pex_ui_tags(.pex_ui(), \(t) identical(shiny::tagGetAttribute(t, "data-display-if"),
                                                  cycles))
  notes <- unlist(lapply(panels, function(p) {
    vapply(pex_ui_tags(p, pex_has_class("pex-guided")), shiny::tagGetAttribute, "",
           "data-pex-guide")
  }))
  expect_true("values" %in% notes)
})
