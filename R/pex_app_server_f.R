# The app's server: what every page does ---------------------------------------

# Server --------------------------------------------------------------------------------

# Undo keeps this many earlier versions of the model.
.pex_max_undo <- 100L

# An analysis of a simulation estimated to take longer asks before it starts.
.pex_long_run_seconds <- 120

# The most runs of a two-way PSA in the app (D203): the grid's points and the
# base case times the samples. About 45 seconds for the HIV example; in R,
# pex_twoway() runs any number.
.pex_twoway_psa_runs <- 3e5
# On the website, a simulation of more than five times this many patients
# first runs this many, timed, to estimate its time (D182).
.pex_web_trial_patients <- 100L

# The methods of the Calibration card; "auto" leaves the choice to
# pex_calibrate().
# Numbers typed in one box, separated by spaces or semicolons, as the
# budget dialogue takes them (D206): numeric(0) for a blank box, NA where a
# piece is not a number in decimal notation (a comma is never one).
.pex_number_list <- function(text) {
  text <- trimws(paste(text, collapse = " "))
  if (!nzchar(text)) return(numeric(0))
  .pex_as_number(strsplit(text, "[[:space:];]+")[[1L]])
}

.pex_calibration_methods <- c(
  "Automatic (Brent's method for one parameter, Nelder-Mead for more)" = "auto",
  "Nelder-Mead" = "Nelder-Mead", "BFGS (no bounds)" = "BFGS", "L-BFGS-B" = "L-BFGS-B",
  "Brent's method (one parameter)" = "Brent",
  "Bayesian: sampling-importance-resampling" = "SIR",
  "Bayesian: incremental mixture importance sampling" = "IMIS",
  "Bayesian: Markov chain Monte Carlo (Metropolis)" = "MCMC")

# A duration of minutes or hours in words.
.pex_duration <- function(seconds) {
  minutes <- seconds / 60
  if (minutes < 90) paste(round(minutes), "minutes") else paste(signif(minutes / 60, 2), "hours")
}

# Numbers in the grid are sent as text that reads back exactly, with the
# model's decimal mark (item 135).
.pex_grid_payload <- function(g, decimal = ".") {
  cols <- lapply(g$rows, function(v) {
    if (is.numeric(v)) {
      s <- .pex_num_text(v)
      s[is.na(v)] <- ""
      if (identical(decimal, ",")) s <- sub(".", ",", s, fixed = TRUE)
      I(s)
    } else if (is.logical(v)) {
      I(v)
    } else {
      I(as.character(v))
    }
  })
  ctx <- g$context
  for (k in intersect(c("states", "values", "keys"), names(ctx))) ctx[[k]] <- I(ctx[[k]])
  list(columns = g$columns, rows = cols, n = nrow(g$rows), context = ctx,
       options = g$options)
}

# The text of an input's value, the same for the value the app puts in the
# input and for the browser's report of it (D118): "" for no value (a number
# box cannot show a number that is not finite), numbers to 10 significant
# digits, as the app shows them, and several values sorted.
.pex_input_key <- function(x) {
  if (is.numeric(x)) x <- signif(x[is.finite(x)], 10)
  x <- as.character(x)
  paste(sort(x[!is.na(x) & nzchar(x)], method = "radix"), collapse = "\n")
}

.pex_server <- function(initial_model = NULL) {
  if (is.null(initial_model)) initial_model <- .pex_new_model()
  .pex_assert_model(initial_model)
  # The web version runs a simulation in the browser once it has installed
  # its engine (D181), or gives the files that run it in R on the user's
  # computer (D146).
  web <- isTRUE(getOption("pexeasy.web"))
  grid_sections <- c("states", "strategies", "cost_categories", "natural_outcomes",
                     "parameters",
                     "correlations", "constraints", "dirichlet", "calculations", "functions",
                     "tables",
                     "transitions",
                     "curves", "initial_shares", "state_values", "entry_values",
                     "start_values", "scenarios",
                     "subgroups", "subgroup_values", "observed", "parameter_groups", "budget",
                     "price_changes", "budget_scenarios", "budget_prevalent",
                     "calibration_targets", "calibration_parameters",
                     "events", "resources", "items", "reactions", "outcomes", "patient_data",
                     "timed_changes", "nodes", "node_probabilities", "node_payoffs",
                     "review_notes",
                     "expected", "present")
  # Grids to show again after an edit: the scenarios and subgroup values grids
  # offer the names of the parameters and calculations (and the second the
  # subgroups), the correlations grid the parameters with a distribution, the
  # Dirichlet grid those with the distribution dirichlet, the parameter
  # groups grid and the grid of the parameters to calibrate the
  # parameters, the observed survival grid the strategies and curves, the
  # budget grid the strategies, the calibration targets grid the strategies
  # and states, the reactions grid the strategies, events, items and resources
  # of units, and the outcomes grid the items. A tree's grids have a row for
  # each node (D119); the nodes grid itself is shown again when the names of
  # the nodes change, since it offers them as parents.
  # Renaming a strategy also renames it in the formulas of items and
  # reactions.
  dependents <- list(states = c(setdiff(.pex_matrix_sections, .pex_tree_grids), "observed",
                                "budget_prevalent", "calibration_targets"),
                     strategies = c(.pex_matrix_sections, "observed", "budget",
                                    "price_changes", "budget_scenarios", "budget_prevalent",
                                    "calibration_targets", "items", "reactions", "expected"),
                     cost_categories = c("state_values", "entry_values", "start_values",
                                         "node_payoffs", "price_changes", "expected"),
                     natural_outcomes = c("state_values", "entry_values", "start_values",
                                          "node_payoffs", "expected"),
                     outcomes = "price_changes",
                     nodes = .pex_tree_grids,
                     parameters = c("scenarios", "subgroup_values", "correlations",
                                    "constraints", "dirichlet", "parameter_groups",
                                    "calibration_parameters", "timed_changes"),
                     calculations = c("scenarios", "subgroup_values"),
                     subgroups = "subgroup_values", events = "reactions",
                     resources = "reactions",
                     items = c("reactions", "outcomes", "timed_changes"))
  # The build steps of each type of model, in matching places: when a change
  # of type hides the step on screen, the step in its place is opened.
  type_pages <- list(markov = c("states", "transitions", "fit", "values"),
                     psm = c("states", "curves", "fit", "values"),
                     decision_tree = c("tree", "probabilities", "probabilities", "values"),
                     des = c("events", "items", "items", "reactions"))
  strategy_input <- c(transitions = "tr_strategy", initial_shares = "tr_strategy",
                      curves = "cv_strategy", state_values = "sv_strategy",
                      entry_values = "ev_strategy", start_values = "start_strategy",
                      node_probabilities = "np_strategy", node_payoffs = "nv_strategy")
  # The inputs of the analysis settings (D83). The discount rate of the
  # population is shown in per cent.
  analysis_numbers <- c(psa_n = "psa_samples", psa_seed = "psa_seed",
                        psa_target_se = "psa_target_se",
                        psa_wtp_max = "wtp_max", th_low = "threshold_low",
                        th_high = "threshold_high", tw_x_low = "twoway_x_low",
                        tw_x_high = "twoway_x_high", tw_y_low = "twoway_y_low",
                        tw_y_high = "twoway_y_high", voi_people = "population_people",
                        voi_years = "population_years", voi_discount = "population_discount",
                        rep_n = "replicate_runs", sev_general = "general_qalys")
  number_scale <- c(voi_discount = 100)
  analysis_selects <- c(th_parameter = "threshold_parameter",
                        th_intervention = "threshold_strategy", tw_x = "twoway_x",
                        tw_y = "twoway_y", psa_scenario = "psa_scenario")
  default_analysis <- pex_analysis_settings()

  function(input, output, session) {
    # The model and its analysis settings are kept apart (D83): `model` holds
    # the model with the default analysis settings, so that choosing an
    # analysis setting reruns nothing, and `analysis` the settings chosen.
    # full_model() puts them together to save, share, compare or export.
    without_analysis <- function(m) {
      m$analysis_settings <- default_analysis
      m
    }
    model <- shiny::reactiveVal(without_analysis(initial_model))
    analysis <- shiny::reactiveVal(initial_model$analysis_settings)
    full_model <- function() {
      m <- model()
      m$analysis_settings <- analysis()
      m
    }
    # The model as last opened or saved, for the unsaved changes.
    saved_model <- shiny::reactiveVal(initial_model)
    unsaved <- shiny::reactive(!identical(full_model(), saved_model()))
    # `version` counts every change; `results_version` only changes that can
    # change results, so that analyses stay current when observed survival
    # changes.
    version <- shiny::reactiveVal(0L)
    results_version <- shiny::reactiveVal(0L)
    dsa_res <- shiny::reactiveVal(NULL)
    psa_res <- shiny::reactiveVal(NULL)
    psa_all_res <- shiny::reactiveVal(NULL)
    psa_sub_res <- shiny::reactiveVal(NULL)
    scen_res <- shiny::reactiveVal(NULL)
    sg_res <- shiny::reactiveVal(NULL)
    th_res <- shiny::reactiveVal(NULL)
    tw_res <- shiny::reactiveVal(NULL)
    mw_res <- shiny::reactiveVal(NULL)
    ow_res <- shiny::reactiveVal(NULL)
    # The value of a study, with the PSA it was estimated from (D106).
    evsi_res <- shiny::reactiveVal(NULL)
    # The last run of a simulation (see base_run()), and an analysis of a
    # simulation that waits for the user's go-ahead.
    sim_res <- shiny::reactiveVal(NULL)
    # A cohort model's run made by the button Run (item 197), with its model.
    cohort_res <- shiny::reactiveVal(NULL)
    rep_res <- shiny::reactiveVal(NULL)
    pending_analysis <- shiny::reactiveVal(NULL)
    # The last calibration, with the model's targets and parameters to
    # calibrate as they were when it ran (see cal_current()).
    cal_res <- shiny::reactiveVal(NULL)
    # For each grid, the names of its rows by the ids the browser knows them
    # by, and the number of the last rows the server sent it (see push_grid()).
    ids <- new.env(parent = emptyenv())
    versions <- new.env(parent = emptyenv())
    shown_strategies <- NULL
    shown_parameters <- NULL
    shown_categories <- NULL
    # The values the app put in the inputs whose observers change the model
    # or its analysis settings, while the browser's reports of them may still
    # come (D118): for each input, their keys (.pex_input_key()), oldest
    # first, and the numbers of the flushes that sent them. A report comes
    # late when the app has shown another model since: it must not be taken
    # for an edit of that model.
    echoes <- list()
    echo_flush <- 0L
    echo_flush_open <- FALSE
    # The Changes card compares the model with the model as it was opened or
    # started, or with a saved file (a list of the model and the file's name).
    opened_model <- shiny::reactiveVal(NULL)
    chg_file_model <- shiny::reactiveVal(NULL)
    pending <- NULL
    pending_app <- NULL
    # Earlier versions of the model (most recent last) and undone ones (next
    # first). Every change made through set_model() is one step.
    history <- list()
    future <- list()
    shown_history <- c(FALSE, FALSE)

    update_history_buttons <- function() {
      can <- c(length(history) > 0L, length(future) > 0L)
      if (identical(can, shown_history)) return(invisible())
      shown_history <<- can
      shiny::updateActionButton(session, "undo", disabled = !can[1L])
      shiny::updateActionButton(session, "redo", disabled = !can[2L])
    }

    # Called before the app puts a value in one of those inputs. A value the
    # input shows, or will show once the browser has applied the values put
    # before, is not kept: no report of it comes. The first value kept in a
    # flush numbers the flush; the number is sent once the flush has gone
    # (custom messages leave at once, input values at its end), and
    # pex-app.js answers it in input pex_sync after the browser has applied
    # the flush and sent its reports.
    expect_echo <- function(id, value) {
      key <- .pex_input_key(value)
      kept <- echoes[[id]]
      last <- if (length(kept$key)) {
        kept$key[length(kept$key)]
      } else {
        .pex_input_key(shiny::isolate(input[[id]]))
      }
      if (identical(key, last)) return(invisible())
      if (!echo_flush_open) {
        echo_flush_open <<- TRUE
        echo_flush <<- echo_flush + 1L
        n <- echo_flush
        session$onFlushed(function() {
          echo_flush_open <<- FALSE
          session$sendCustomMessage("pex-sync", n)
        })
      }
      echoes[[id]] <<- list(key = c(kept$key, key), flush = c(kept$flush, echo_flush))
    }
    # Called first by the observers of those inputs: TRUE when the input
    # reports a value the app put there, which is then forgotten with the
    # older ones (the browser skips reports: it sends the last of the values
    # it applied together, and only a value that differs from the last it
    # sent). Any other report is the user's edit: the input then shows what
    # the user did, so all are forgotten and the model follows the input.
    is_echo <- function(id) {
      kept <- echoes[[id]]
      i <- match(.pex_input_key(input[[id]]), kept$key)
      echoes[[id]] <<- if (!is.na(i) && i < length(kept$key)) {
        list(key = kept$key[-seq_len(i)], flush = kept$flush[-seq_len(i)])
      }
      !is.na(i)
    }
    # The browser has applied the flushes up to the number answered, and their
    # reports came with the answer or before it; this observer runs after
    # the observers of those reports.
    shiny::observeEvent(input$pex_sync, {
      n <- input$pex_sync
      if (!is.numeric(n) || length(n) != 1L) return()
      for (id in names(echoes)) {
        later <- echoes[[id]]$flush > n
        echoes[[id]] <<- if (any(later)) lapply(echoes[[id]], `[`, later)
      }
    }, priority = -100)

    count_change <- function(m) {
      version(shiny::isolate(version()) + 1L)
      if (!.pex_same_results(m, shiny::isolate(model()))) {
        results_version(shiny::isolate(results_version()) + 1L)
      }
    }

    set_model <- function(m, guard = TRUE) {
      current <- shiny::isolate(model())
      if (!identical(m, current)) {
        # Sealed rows (item 236) are not changed in the app.
        broken <- if (guard) .pex_seal_newly_broken(current, m) else character(0)
        if (length(broken) > 0L) {
          shiny::showNotification(paste0(
            "Sealed, so not changed: ", paste(utils::head(broken, 3L), collapse = "; "),
            ". To change it, unseal it first (Build > 8. Check, Sealed parts)."),
            type = "error", duration = 10)
          for (sec in grid_sections) push_grid(sec)
          return(invisible(FALSE))
        }
        history <<- c(utils::tail(history, .pex_max_undo - 1L), list(current))
        future <<- list()
        count_change(m)
        model(m)
        update_history_buttons()
      }
      invisible(TRUE)
    }

    # Every push of a grid's rows numbers them (`version`): the grid sends the
    # number with its edits, and an edit of rows that have been replaced since
    # is refused (D119). A push that answers a grid's own edit (`echo`, the
    # edit's nonce) sends only the columns: the grid keeps its rows, and the
    # server their ids and number.
    push_grid <- function(section, echo = NULL) {
      m <- shiny::isolate(model())
      strategy <- if (section %in% names(strategy_input)) {
        shiny::isolate(input[[strategy_input[[section]]]])
      }
      g <- .pex_grid_get(m, section, strategy)
      if (!is.null(echo)) {
        session$sendInputMessage(paste0("grid_", section), list(columns = g$columns, echo = echo))
        return(invisible())
      }
      if (section %in% .pex_id_sections) {
        ids[[section]] <- stats::setNames(g$rows$name, g$rows$.id)
      }
      versions[[section]] <- (versions[[section]] %||% 0) + 1
      decimal <- shiny::isolate(analysis())$decimal_mark %||% "."
      payload <- .pex_grid_payload(g, decimal)
      payload$version <- versions[[section]]
      payload$options$decimal <- decimal
      session$sendInputMessage(paste0("grid_", section), payload)
    }

    # A select keeps the choice on screen when it is still one of the
    # choices. A select of the analysis settings shows the saved choice
    # first, when it is one of them, and the default when a model is opened
    # without one.
    choose <- function(id, choices, default, opening) {
      analysis_input <- id %in% names(analysis_selects)
      saved <- if (analysis_input) shiny::isolate(analysis())[[analysis_selects[[id]]]]
      cur <- if (!(opening && analysis_input)) shiny::isolate(input[[id]])
      selected <- if (isTRUE(saved %in% choices)) {
        saved
      } else if (length(cur) == 1L && cur %in% choices) {
        cur
      } else {
        default
      }
      if (analysis_input) expect_echo(id, selected)
      shiny::updateSelectInput(session, id, choices = choices, selected = selected)
    }

    update_strategy_inputs <- function(force = FALSE, opening = FALSE) {
      m <- shiny::isolate(model())
      s <- m$strategies$name
      if (!force && identical(s, shown_strategies)) return(invisible())
      shown_strategies <<- s
      for (id in c("tr_strategy", "cv_strategy", "sv_strategy", "ev_strategy", "start_strategy",
                   "np_strategy", "nv_strategy", "tree_strategy", "rx_strategy",
                   "res_trace_strategy", "res_state_trace_strategy", "res_cycles_strategy",
                   "res_years_strategy", "res_paths_strategy", "anim_strategy",
                   "copy_from")) {
        choose(id, s, s[1L], opening)
      }
      comp <- .pex_comparator(m)
      others <- setdiff(s, comp)
      for (id in c("dsa_intervention", "scen_intervention", "sg_intervention",
                   "th_intervention", "tw_strategy", "dcea_strategy")) {
        choose(id, others, others[1L], opening)
      }
      choose("rep_strategy", s, c(others, comp)[1L], opening)
      selected <- if (comp %in% s) comp else character(0)
      expect_echo("set_comparator", selected)
      shiny::updateSelectInput(session, "set_comparator", choices = s, selected = selected)
    }

    update_parameter_input <- function(force = FALSE, opening = FALSE) {
      p <- shiny::isolate(model())$parameters$name
      if (!force && identical(p, shown_parameters)) return(invisible())
      shown_parameters <<- p
      defaults <- list(th_parameter = utils::head(p, 1L), tw_x = utils::head(p, 1L),
                       tw_y = utils::head(p[-1L], 1L), ci_param = utils::head(p, 1L),
                       cc_param = utils::head(p, 1L), dc_param = utils::head(p, 1L),
                       price_param = utils::head(p, 1L), hr_param = utils::head(p, 1L),
                       pt_param = utils::head(p, 1L))
      for (id in names(defaults)) choose(id, p, defaults[[id]], opening)
      shiny::updateSelectizeInput(session, "mw_params", choices = p,
                                  selected = intersect(shiny::isolate(input$mw_params), p))
    }

    # The boxes of the budget impact's cost categories show the saved choice
    # (.pex_budget_choice()) when a model is opened and when the categories
    # change. A simulation's categories are its cost outcomes.
    update_category_input <- function(force = FALSE) {
      cats <- .pex_cost_names(shiny::isolate(model()))
      if (!force && identical(cats, shown_categories)) return(invisible())
      shown_categories <<- cats
      selected <- .pex_budget_choice(shiny::isolate(analysis())$budget_categories, cats)
      expect_echo("budget_categories", selected)
      shiny::updateCheckboxGroupInput(session, "budget_categories", choices = cats,
                                      selected = selected, inline = TRUE)
    }

    # The number boxes, the grid size, the numbers of patients and the PSA's
    # scenario of the analysis settings, when a model is opened. Numbers are
    # rounded to 10 significant digits, as in the settings, and a blank box
    # is a missing value (blank numbers of patients, the model's number).
    update_analysis_inputs <- function() {
      a <- shiny::isolate(analysis())
      for (id in names(analysis_numbers)) {
        v <- a[[analysis_numbers[[id]]]]
        if (id %in% names(number_scale)) v <- v * number_scale[[id]]
        value <- if (is.na(v)) "" else signif(v, 10)
        expect_echo(id, value)
        shiny::updateNumericInput(session, id, value = value)
      }
      grid <- as.character(a$twoway_grid)
      if (!isTRUE(grid %in% c("11", "21", "31", "51"))) grid <- "31"
      expect_echo("tw_n", grid)
      shiny::updateSelectInput(session, "tw_n", selected = grid)
      expect_echo("psa_sampling", a$psa_sampling)
      shiny::updateSelectInput(session, "psa_sampling", selected = a$psa_sampling)
      expect_echo("decimal_mark", a$decimal_mark %||% ".")
      shiny::updateSelectInput(session, "decimal_mark", selected = a$decimal_mark %||% ".")
      p <- a$replicate_patients
      patients <- if (is.null(p)) "" else paste(.pex_num_text(p), collapse = " ")
      expect_echo("rep_patients", patients)
      shiny::updateTextInput(session, "rep_patients", value = patients)
      update_psa_scenario(force = TRUE)
    }

    # The PSA's scenario box offers the base case and the model's scenarios
    # (D92). It is sent again when their names change, and when a model is
    # opened (`force`), with the saved scenario when it is one of them, else
    # the base case; a saved name that is gone is kept until another is
    # chosen.
    psa_scenario_choices <- NULL
    update_psa_scenario <- function(force = FALSE) {
      choices <- .pex_psa_scenario_choices(shiny::isolate(model()))
      if (!force && identical(choices, psa_scenario_choices)) return(invisible())
      psa_scenario_choices <<- choices
      saved <- shiny::isolate(analysis())$psa_scenario
      selected <- if (isTRUE(saved %in% choices)) saved else ""
      expect_echo("psa_scenario", selected)
      shiny::updateSelectizeInput(session, "psa_scenario", choices = choices, selected = selected)
    }

    # The type menu, and the build steps of the model's type (type_pages). A
    # change of type, or undo, can hide the step on screen; the step in its
    # place is then opened.
    show_type <- function() {
      type <- shiny::isolate(model())$type
      shown <- type_pages[[type]]
      hidden <- setdiff(unlist(type_pages), shown)
      expect_echo("set_type", type)
      shiny::updateSelectInput(session, "set_type", selected = type)
      on_screen <- shiny::isolate(input$build_step)
      open <- if (length(on_screen) == 1L && on_screen %in% hidden) {
        shown[match(on_screen, Find(\(pages) on_screen %in% pages, type_pages))]
      }
      for (page in unique(shown)) {
        bslib::nav_show("build_step", page, select = identical(page, open))
      }
      for (page in hidden) bslib::nav_hide("build_step", page)
    }

    # The settings inputs show the model's settings.
    update_setting_inputs <- function() {
      m <- shiny::isolate(model())
      s <- m$settings
      show_type()
      numbers <- list(
        set_cycle_length = signif(s$cycle_length * .pex_unit_per_year[[s$cycle_unit]], 10),
        set_horizon = signif(s$n_cycles * s$cycle_length, 10),
        set_disc_costs = signif(100 * s$discount_costs, 10),
        set_disc_effects = signif(100 * s$discount_effects, 10), set_wtp = s$wtp,
        set_patients = s$patients, set_simulation_seed = s$simulation_seed,
        set_warmup = s$warmup %||% 0)
      selects <- list(set_cycle_unit = s$cycle_unit, set_correction = s$correction,
                      set_transitions = s$transitions,
                      set_discount_timing = s$discount_timing,
                      set_discount_steps = s$discount_steps, set_accumulate = s$accumulate,
                      set_patient_rows = s$patient_rows,
                      set_perspective = s$perspective %||% "payer",
                      set_time_unit = s$time_unit %||% "years")
      # A text box drops line breaks and a text area writes them as "\n": each
      # is given the text the browser will report.
      # The changes of the discount rates (D249, D261): numbers separated by
      # commas, the rates in per cent, a missing one blank.
      later_text <- function(v, scale) {
        v <- v %||% NA_real_
        if (all(is.na(v))) return("")
        out <- format(signif(scale * v, 10), scientific = FALSE, trim = TRUE)
        out[is.na(v)] <- ""
        paste(out, collapse = ", ")
      }
      texts <- list(set_name = gsub("[\r\n]", "", m$name),
                    set_currency = gsub("[\r\n]", "", s$currency),
                    set_start_date = if (is.character(s$start_date) && !is.na(s$start_date)) {
                      s$start_date
                    } else {
                      ""
                    },
                    set_arrival = if (length(s$arrival) == 1L && !is.na(s$arrival)) {
                      gsub("[\r\n]", "", s$arrival)
                    } else {
                      ""
                    },
                    set_disc_after = later_text(s$discount_after, 1),
                    set_cycle_after = later_text(s$cycle_after, 1),
                    set_cycle_len_after = later_text(s$cycle_length_after, 1),
                    set_disc_costs_after = later_text(s$discount_costs_after, 100),
                    set_disc_effects_after = later_text(s$discount_effects_after, 100),
                    set_start_age = if (length(s$start_age) == 1L && !is.na(s$start_age)) {
                      gsub("[\r\n]", "", s$start_age)
                    } else {
                      ""
                    })
      description <- gsub("\r\n?", "\n", m$description)
      for (id in names(numbers)) {
        expect_echo(id, numbers[[id]])
        shiny::updateNumericInput(session, id, value = numbers[[id]])
      }
      for (id in names(selects)) {
        expect_echo(id, selects[[id]])
        shiny::updateSelectInput(session, id, selected = selects[[id]])
      }
      for (id in names(texts)) {
        expect_echo(id, texts[[id]])
        shiny::updateTextInput(session, id, value = texts[[id]])
      }
      expect_echo("set_description", description)
      shiny::updateTextAreaInput(session, "set_description", value = description)
      expect_echo("set_constrained", isTRUE(s$constrained))
      shiny::updateCheckboxInput(session, "set_constrained", value = isTRUE(s$constrained))
    }

    show_model <- function(opening = FALSE) {
      update_setting_inputs()
      update_strategy_inputs(force = TRUE, opening = opening)
      update_parameter_input(force = TRUE, opening = opening)
      update_category_input(force = opening)
      if (opening) update_analysis_inputs()
      for (sec in grid_sections) push_grid(sec)
    }

    # A model with its analysis settings, as the grids give it after a
    # rename (D83), goes in as one step.
    set_full_model <- function(m, guard = TRUE) {
      if (isTRUE(set_model(without_analysis(m), guard))) analysis(m$analysis_settings)
    }

    # The display choices of an opened file (D83), put in their inputs once the
    # observers that give those inputs their choices have run.
    restore_inputs <- shiny::reactiveVal(NULL)
    shiny::observe({
      values <- restore_inputs()
      if (is.null(values)) return()
      restore_inputs(NULL)
      .pex_restore_inputs(session, values, .pex_session_inputs)
    }, priority = -100)
    # Another model starts a new history. `app` is the app's part of an opened
    # file, if any: its choices and page 6a's data (D83, D77).
    load_model <- function(m, app = NULL) {
      set_full_model(m, guard = FALSE)
      opened_model(m)
      saved_model(m)
      chg_file_model(NULL)
      history <<- list()
      future <<- list()
      update_history_buttons()
      dsa_res(NULL)
      psa_res(NULL)
      psa_all_res(NULL)
      psa_sub_res(NULL)
      scen_res(NULL)
      sg_res(NULL)
      th_res(NULL)
      tw_res(NULL)
      mw_res(NULL)
      ow_res(NULL)
      evsi_res(NULL)
      sim_res(NULL)
      rep_res(NULL)
      cal_res(NULL)
      show_model(opening = TRUE)
      if (is.list(app$inputs)) restore_inputs(app$inputs)
      restore_results(app$results, m)
      if (is.list(app$survival) && fit_page$restore(app$survival)) {
        shiny::showNotification(paste("This file holds patient data, shown on page 6a",
                                      "(Fit survival curves)."), duration = 10)
      }
    }

    # The results a file keeps (item 140), shown again when they are for the
    # opened model.
    restore_results <- function(part, m) {
      kept <- tryCatch(.pex_results_read(part, m), error = \(e) NULL)
      if (length(kept) == 0L) return(invisible())
      v <- shiny::isolate(results_version())
      if (!is.null(kept$psa)) psa_res(list(res = kept$psa, version = v))
      if (!is.null(kept$dsa)) dsa_res(list(res = kept$dsa, version = v))
      if (!is.null(kept$scenarios)) scen_res(list(res = kept$scenarios, version = v))
      s <- kept$simulation
      if (is.list(s) && !is.null(s$out) && identical(m$type, "des")) {
        sim_res(list(inputs = .pex_des_run_inputs(.pex_without_excluded(m, "Strategies")),
                     out = s$out, run_checks = s$run_checks %||% .pex_checks_df(),
                     seconds = s$seconds))
      }
      labels <- c(psa = "the PSA", dsa = "the DSA", scenarios = "the scenarios",
                  simulation = "the simulation's base case")
      shown <- labels[intersect(names(labels), names(kept))]
      shiny::showNotification(paste0("The file's results are shown again without running: ",
                                     paste(shown, collapse = ", "), "."), duration = 8)
    }

    # Undo and redo show another version of the same model. It counts as a
    # change, so DSA and PSA results become out of date unless only the
    # observed survival changed.
    step_to <- function(m) {
      count_change(m)
      model(m)
      update_history_buttons()
      show_model()
    }
    shiny::observeEvent(input$undo, {
      if (length(history) == 0L) return()
      future <<- c(list(model()), future)
      m <- history[[length(history)]]
      history <<- history[-length(history)]
      step_to(m)
    })
    shiny::observeEvent(input$redo, {
      if (length(future) == 0L) return()
      history <<- c(history, list(model()))
      m <- future[[1L]]
      future <<- future[-1L]
      step_to(m)
    })

    fit_page <- .pex_fit_server(input, output, session, model, set_model, show_model)

    # Opening another model asks first if the current one has changes that
    # are not saved. The question replaces the Start a new model dialogue;
    # without it, the dialogue closes here.
    replace_model <- function(m, app = NULL) {
      if (!shiny::isolate(unsaved())) {
        shiny::removeModal()
        return(load_model(m, app))
      }
      pending <<- m
      pending_app <<- app
      shiny::showModal(shiny::modalDialog(
        title = "Replace the current model?",
        "The current model has changes that are not saved, which will be lost. To",
        "keep them, cancel and save the model first (Save, at the top).",
        footer = shiny::tagList(
          shiny::modalButton("Cancel"),
          shiny::actionButton("confirm_replace", "Replace it", class = "btn-danger"))))
    }
    shiny::observeEvent(input$confirm_replace, {
      shiny::removeModal()
      if (!is.null(pending)) load_model(pending, pending_app)
      pending <<- NULL
      pending_app <<- NULL
    })

    shiny::isolate(load_model(initial_model))

    # The model being worked on is kept in the browser (D83, D143): once the
    # user has changed or opened a model, the saved file without page 6a's
    # data, two seconds after the last change, so that opening the app and
    # leaving keeps the copy of the last visit. The copy of the last visit,
    # which the browser sends once connected, is offered on the Start page,
    # and is not replaced until the user opens or forgets it. Forget in the
    # Save card removes the copy and keeps none for the rest of the visit.
    start_version <- shiny::isolate(version())
    start_model <- shiny::isolate(full_model())
    keep_copy <- TRUE
    kept <- shiny::reactiveVal(NULL)
    keep_now <- shiny::debounce(shiny::reactive({
      m <- full_model()
      if (version() == start_version && identical(m, start_model)) return(NULL)
      list(model = m, inputs = .pex_input_values(input, .pex_session_inputs))
    }), 2000)
    shiny::observe({
      k <- keep_now()
      if (is.null(k) || !keep_copy || !is.null(kept())) return()
      session$sendCustomMessage("pex-keep", .pex_session_json(k$model, list(inputs = k$inputs)))
    })
    shiny::observeEvent(input$kept_model, {
      x <- input$kept_model
      if (!is.list(x) || !is.character(x$json) || length(x$json) != 1L) return()
      m <- tryCatch(suppressWarnings(pex_from_json(x$json)), error = \(e) NULL)
      if (is.null(m) || identical(m, full_model())) return()
      time <- if (is.character(x$time) && length(x$time) == 1L) x$time else ""
      kept(list(model = m, app = tryCatch(.pex_session_from_json(x$json), error = \(e) NULL),
                time = time))
    })
    output$kept_offer <- shiny::renderUI({
      k <- kept()
      if (is.null(k)) return(NULL)
      shiny::div(
        class = "alert alert-info py-2",
        shiny::p(class = "mb-2", "This browser kept the model you last worked on: ",
                 shiny::strong(k$model$name, .noWS = "outside"),
                 paste0(if (nzchar(k$time)) paste0(", changed ", k$time), "."),
                 "Until you open or forget it, the browser keeps it rather than the model",
                 "open now."),
        shiny::actionButton("kept_open", "Open it", class = "btn-primary btn-sm"),
        shiny::actionButton("kept_forget", "Forget it", class = "btn-sm btn-outline-secondary"))
    })
    # The offer goes once its model is open, after Open it or otherwise.
    shiny::observeEvent(input$kept_open, {
      k <- kept()
      if (!is.null(k)) replace_model(k$model, k$app)
    })
    shiny::observe({
      k <- kept()
      if (!is.null(k) && identical(k$model, full_model())) kept(NULL)
    })
    shiny::observeEvent(input$kept_forget, {
      kept(NULL)
      session$sendCustomMessage("pex-keep", "")
    })
    shiny::observeEvent(input$keep_forget, {
      keep_copy <<- FALSE
      kept(NULL)
      session$sendCustomMessage("pex-keep", "")
      session$sendCustomMessage("pex-versions", list(op = "forget_all"))
      session$sendCustomMessage("pex-templates", list(op = "forget_all"))
      shiny::showNotification(paste("This browser's copy of the model and kept versions are",
                                    "forgotten, and nothing is kept in it for the rest of",
                                    "this visit."), duration = 8)
    })

    # Grid edits
    lapply(grid_sections, function(sec) {
      id <- paste0("grid_", sec)
      shiny::observeEvent(input[[id]], {
        inp <- tryCatch(.pex_grid_input(input[[id]]), error = function(e) NULL)
        if (is.null(inp)) return()
        # An edit of rows that a later push has replaced is refused: that push
        # is on its way to the grid.
        if (!is.null(inp$version) && !isTRUE(inp$version == versions[[sec]])) {
          shiny::showNotification(paste(
            "The table has changed since it was shown; it has been refreshed, so please",
            "enter your last change again."), type = "error", duration = 8)
          return()
        }
        # The full model, so that renames reach the analysis settings.
        current <- full_model()
        res <- .pex_grid_set(current, sec, inp$rows, ids = ids[[sec]], context = inp$context,
                             decimal = shiny::isolate(analysis())$decimal_mark %||% ".")
        # The box under the strategy's select sets the changed cells in every
        # strategy (D217).
        if (is.null(res$error) && sec %in% names(strategy_input) &&
            isTRUE(input[[paste0(strategy_input[[sec]], "_all")]])) {
          res$model <- tryCatch(
            .pex_grid_spread(current, res$model, sec, unlist(inp$context$strategy)),
            error = function(e) {
              res$error <<- conditionMessage(e)
              NULL
            })
        }
        if (!is.null(res$error)) {
          shiny::showNotification(res$error, type = "error", duration = 8)
          push_grid(sec)
          return()
        }
        if (sec %in% .pex_id_sections) ids[[sec]] <- res$ids
        set_full_model(res$model)
        # The choices of the column Branches from are the names of the nodes:
        # the grid has followed them itself, and the push answers its edit.
        if (sec == "nodes" && !identical(res$model$nodes$name, current$nodes$name)) {
          push_grid("nodes", echo = inp$nonce)
        }
        for (d in union(dependents[[sec]], res$changed)) push_grid(d)
        if (sec == "strategies") update_strategy_inputs()
        if (sec == "parameters") update_parameter_input()
        if (sec %in% c("cost_categories", "outcomes")) update_category_input()
      })
    })
    for (sec in names(strategy_input)) {
      local({
        section <- sec
        shiny::observeEvent(input[[strategy_input[[section]]]], push_grid(section),
                            ignoreInit = TRUE)
      })
    }

    # Settings
    change_settings <- function(...) {
      m <- model()
      m$settings <- utils::modifyList(m$settings, list(...))
      new <- tryCatch(.pex_as_model(unclass(m)), error = function(e) {
        shiny::showNotification(conditionMessage(e), type = "error")
        NULL
      })
      if (!is.null(new)) set_model(new)
    }
    # Each observer of a settings input first drops the reports of values
    # the app put there (is_echo()).
    shiny::observeEvent(input$set_name, {
      if (is_echo("set_name")) return()
      m <- model()
      m$name <- input$set_name
      set_model(.pex_as_model(unclass(m)))
    }, ignoreInit = TRUE)
    shiny::observeEvent(input$set_description, {
      if (is_echo("set_description")) return()
      m <- model()
      m$description <- input$set_description
      set_model(.pex_as_model(unclass(m)))
    }, ignoreInit = TRUE)
    # A model keeps its transitions and curves when its type changes; the
    # states table shows the columns of the type.
    shiny::observeEvent(input$set_type, {
      if (is_echo("set_type")) return()
      m <- model()
      if (identical(input$set_type, m$type)) return()
      m$type <- input$set_type
      set_model(.pex_as_model(unclass(m)))
      show_type()
      push_grid("states")
      push_grid("observed")
      push_grid("scenarios")
    }, ignoreInit = TRUE)
    # Number inputs show settings rounded to 10 significant digits. An input
    # that still shows the model's value must not write it back: the round
    # trip could change its last binary digit.
    shows <- function(input_value, model_value) {
      isTRUE(input_value == signif(model_value, 10))
    }
    # The cycle length and its unit have an observer each, so that each drops
    # its own reports; a change of either keeps the horizon.
    set_cycle <- function() {
      unit <- input$set_cycle_unit
      len <- input$set_cycle_length
      if (is.null(unit) || is.null(len)) return()
      s <- model()$settings
      per_year <- .pex_unit_per_year[[unit]]
      if (unit == s$cycle_unit && shows(len, s$cycle_length * per_year)) return()
      cl <- len / per_year
      horizon <- .pex_horizon_years(s)
      if (!isTRUE(is.finite(horizon))) horizon <- input$set_horizon
      s_new <- s
      s_new$cycle_length <- cl
      n <- if (isTRUE(is.finite(cl) && cl > 0 && is.finite(horizon))) {
        round(.pex_cycles_for_years(s_new, horizon))
      } else {
        s$n_cycles
      }
      if (!isTRUE(is.finite(n))) n <- s$n_cycles
      change_settings(cycle_length = cl, cycle_unit = unit, n_cycles = n)
    }
    shiny::observeEvent(input$set_cycle_length, if (!is_echo("set_cycle_length")) set_cycle(),
                        ignoreInit = TRUE)
    shiny::observeEvent(input$set_cycle_unit, if (!is_echo("set_cycle_unit")) set_cycle(),
                        ignoreInit = TRUE)
    shiny::observeEvent(input$set_horizon, {
      if (is_echo("set_horizon")) return()
      s <- model()$settings
      if (shows(input$set_horizon, .pex_horizon_years(s))) return()
      n <- tryCatch(.pex_cycles_for_years(s, input$set_horizon), error = \(e) NA_real_)
      change_settings(n_cycles = if (isTRUE(is.finite(n))) round(n) else NA_real_)
    }, ignoreInit = TRUE)
    shiny::observeEvent(input$set_disc_costs, {
      if (is_echo("set_disc_costs")) return()
      if (shows(input$set_disc_costs, 100 * model()$settings$discount_costs)) return()
      change_settings(discount_costs = input$set_disc_costs / 100)
    }, ignoreInit = TRUE)
    shiny::observeEvent(input$set_disc_effects, {
      if (is_echo("set_disc_effects")) return()
      if (shows(input$set_disc_effects, 100 * model()$settings$discount_effects)) return()
      change_settings(discount_effects = input$set_disc_effects / 100)
    }, ignoreInit = TRUE)
    # Rates that change after some years (D249), in one or more steps (D261):
    # numbers separated by commas, an empty box none, the rates in per cent.
    after_inputs <- c(set_disc_after = "discount_after",
                      set_disc_costs_after = "discount_costs_after",
                      set_disc_effects_after = "discount_effects_after",
                      set_cycle_after = "cycle_after", set_cycle_len_after = "cycle_length_after")
    lapply(names(after_inputs), function(id) {
      setting <- after_inputs[[id]]
      scale <- if (id %in% c("set_disc_after", "set_cycle_after", "set_cycle_len_after")) 1 else
        100
      shiny::observeEvent(input[[id]], {
        if (is_echo(id)) return()
        parts <- trimws(strsplit(input[[id]] %||% "", ",", fixed = TRUE)[[1L]])
        v <- if (length(parts) == 0L || all(!nzchar(parts))) NA_real_ else {
          .pex_as_number(parts) / scale
        }
        if (anyNA(v[nzchar(parts)])) {
          shiny::showNotification("Write numbers separated by commas, such as 30, 75.",
                                  type = "warning")
          return()
        }
        now <- model()$settings[[setting]] %||% NA_real_
        if (length(v) == length(now) && all(is.na(v) == is.na(now)) &&
            isTRUE(all.equal(v[!is.na(v)], now[!is.na(now)]))) return()
        args <- list(v)
        names(args) <- setting
        # A change of the cycles' schedule keeps the time horizon in years
        # (item 137) where the new schedule can reach it.
        if (setting %in% c("cycle_after", "cycle_length_after")) {
          s <- model()$settings
          s_new <- s
          s_new[[setting]] <- v
          n <- tryCatch(.pex_cycles_for_years(s_new, .pex_horizon_years(s)),
                        error = \(e) NA_real_)
          if (isTRUE(is.finite(n) && n >= 1)) args$n_cycles <- round(n)
        }
        do.call(change_settings, args)
      }, ignoreInit = TRUE)
    })
    shiny::observeEvent(input$set_discount_timing, {
      if (is_echo("set_discount_timing")) return()
      change_settings(discount_timing = input$set_discount_timing)
    }, ignoreInit = TRUE)
    shiny::observeEvent(input$set_discount_steps, {
      if (is_echo("set_discount_steps")) return()
      change_settings(discount_steps = input$set_discount_steps)
    }, ignoreInit = TRUE)
    shiny::observeEvent(input$set_correction, {
      if (is_echo("set_correction")) return()
      change_settings(correction = input$set_correction)
    }, ignoreInit = TRUE)
    shiny::observeEvent(input$set_perspective, {
      if (is_echo("set_perspective")) return()
      change_settings(perspective = input$set_perspective)
    }, ignoreInit = TRUE)
    shiny::observeEvent(input$set_transitions, {
      if (is_echo("set_transitions")) return()
      change_settings(transitions = input$set_transitions)
    }, ignoreInit = TRUE)
    shiny::observeEvent(input$set_wtp, {
      if (is_echo("set_wtp")) return()
      if (shows(input$set_wtp, model()$settings$wtp)) return()
      change_settings(wtp = input$set_wtp)
      cover_threshold()
    }, ignoreInit = TRUE)
    shiny::observeEvent(input$apply_threshold, {
      k <- suppressWarnings(as.integer(input$set_threshold))
      if (length(k) != 1L || is.na(k) || k < 1L || k > nrow(.pex_thresholds)) {
        shiny::showNotification("Choose a country's threshold first.", type = "warning")
        return()
      }
      row <- .pex_thresholds[k, ]
      if (is.na(row$threshold)) {
        shiny::showNotification(paste(row$note, row$source), type = "warning", duration = 15)
        return()
      }
      change_settings(wtp = row$threshold)
      cover_threshold()
      update_setting_inputs()
      shiny::showNotification(
        paste0("Willingness to pay ", format(row$threshold, big.mark = ","), " ", row$currency,
               " per QALY: ", row$note, " ", row$source,
               if (!identical(row$currency, model()$settings$currency)) {
                 paste0(" The model's currency is ", model()$settings$currency, ": check it.")
               }), duration = 20)
    })
    shiny::observeEvent(input$set_currency, {
      if (is_echo("set_currency")) return()
      change_settings(currency = input$set_currency)
    }, ignoreInit = TRUE)
    # The date of time 0 and a simulation's unit of time (item 221).
    shiny::observeEvent(input$set_start_date, {
      if (is_echo("set_start_date")) return()
      v <- trimws(input$set_start_date %||% "")
      if (nzchar(v) && is.na(as.Date(v, format = "%Y-%m-%d", optional = TRUE))) {
        shiny::showNotification("Write the start date as year-month-day, such as 2027-01-01.",
                                type = "warning")
        return()
      }
      new <- if (nzchar(v)) v else NA_character_
      if (identical(new, model()$settings$start_date %||% NA_character_)) return()
      change_settings(start_date = new)
    }, ignoreInit = TRUE)
    shiny::observeEvent(input$set_time_unit, {
      if (is_echo("set_time_unit")) return()
      if (identical(input$set_time_unit, model()$settings$time_unit %||% "years")) return()
      change_settings(time_unit = input$set_time_unit)
    }, ignoreInit = TRUE)
    shiny::observeEvent(input$set_warmup, {
      if (is_echo("set_warmup")) return()
      v <- input$set_warmup
      if (!is.numeric(v) || length(v) != 1L) return()
      if (shows(v, model()$settings$warmup %||% 0)) return()
      change_settings(warmup = v)
    }, ignoreInit = TRUE)
    shiny::observeEvent(input$set_patients, {
      if (is_echo("set_patients")) return()
      if (shows(input$set_patients, model()$settings$patients)) return()
      change_settings(patients = input$set_patients)
    }, ignoreInit = TRUE)
    shiny::observeEvent(input$set_simulation_seed, {
      if (is_echo("set_simulation_seed")) return()
      if (shows(input$set_simulation_seed, model()$settings$simulation_seed)) return()
      change_settings(simulation_seed = input$set_simulation_seed)
    }, ignoreInit = TRUE)
    shiny::observeEvent(input$set_arrival, {
      if (is_echo("set_arrival")) return()
      a <- trimws(input$set_arrival %||% "")
      change_settings(arrival = if (nzchar(a)) a else NA_character_)
    }, ignoreInit = TRUE)
    shiny::observeEvent(input$set_accumulate, {
      if (is_echo("set_accumulate")) return()
      change_settings(accumulate = input$set_accumulate)
    }, ignoreInit = TRUE)
    shiny::observeEvent(input$set_constrained, {
      if (is_echo("set_constrained")) return()
      change_settings(constrained = isTRUE(input$set_constrained))
    }, ignoreInit = TRUE)
    shiny::observeEvent(input$set_patient_rows, {
      if (is_echo("set_patient_rows")) return()
      change_settings(patient_rows = input$set_patient_rows)
    }, ignoreInit = TRUE)
    shiny::observeEvent(input$set_patient_weight, {
      if (is_echo("set_patient_weight")) return()
      w <- input$set_patient_weight
      change_settings(patient_weight = if (nzchar(w)) w else NA_character_)
    }, ignoreInit = TRUE)
    # The weight box offers the variables of the patient data. It is sent
    # again when they change, when it does not show the model's weight (after
    # undo or another model), and while the browser may not have applied the
    # values the app put there: the input then lags behind the box (D118).
    weight_choices <- NULL
    shiny::observe({
      m <- model()
      w <- m$settings$patient_weight
      choices <- .pex_weight_choices(m$patient_data, w)
      selected <- if (is.na(w)) "" else w
      if (identical(choices, weight_choices) && is.null(echoes[["set_patient_weight"]]) &&
          identical(shiny::isolate(input$set_patient_weight), selected)) return()
      weight_choices <<- choices
      expect_echo("set_patient_weight", selected)
      shiny::updateSelectizeInput(session, "set_patient_weight", choices = choices,
                                  selected = selected)
    })
    shiny::observeEvent(input$set_state_item, {
      if (is_echo("set_state_item")) return()
      w <- input$set_state_item
      change_settings(state_item = if (nzchar(w)) w else NA_character_)
    }, ignoreInit = TRUE)
    # The general population's risk of death as the lowest (D225): the box
    # offers the model's lookup tables.
    shiny::observeEvent(input$set_mortality_table, {
      if (is_echo("set_mortality_table")) return()
      w <- input$set_mortality_table
      change_settings(mortality_table = if (nzchar(w)) w else NA_character_)
    }, ignoreInit = TRUE)
    shiny::observeEvent(input$set_start_age, {
      if (is_echo("set_start_age")) return()
      change_settings(start_age = input$set_start_age)
    }, ignoreInit = TRUE)
    # Utilities that fall with age as the general population's (D226).
    shiny::observeEvent(input$set_utility_norms, {
      if (is_echo("set_utility_norms")) return()
      w <- input$set_utility_norms
      change_settings(utility_norms = if (nzchar(w)) w else NA_character_)
    }, ignoreInit = TRUE)
    # Both boxes offer the model's lookup tables.
    offer_tables <- function(id, setting) {
      offered <- NULL
      shiny::observe({
        m <- model()
        w <- m$settings[[setting]]
        if (length(w) != 1L) w <- NA_character_
        choices <- c("None" = "", unique(c(m$tables$name, if (!is.na(w)) w)))
        selected <- if (is.na(w)) "" else w
        if (identical(choices, offered) && is.null(echoes[[id]]) &&
            identical(shiny::isolate(input[[id]]), selected)) return()
        offered <<- choices
        expect_echo(id, selected)
        shiny::updateSelectizeInput(session, id, choices = choices, selected = selected)
      })
    }
    offer_tables("set_mortality_table", "mortality_table")
    offer_tables("set_utility_norms", "utility_norms")
    # The box of the health state's item offers the items of each patient,
    # sent again as the weight box is (D118).
    state_choices <- NULL
    shiny::observe({
      m <- model()
      w <- m$settings$state_item
      if (is.null(w)) w <- NA_character_
      choices <- .pex_state_item_choices(m, w)
      selected <- if (is.na(w)) "" else w
      if (identical(choices, state_choices) && is.null(echoes[["set_state_item"]]) &&
          identical(shiny::isolate(input$set_state_item), selected)) return()
      state_choices <<- choices
      expect_echo("set_state_item", selected)
      shiny::updateSelectizeInput(session, "set_state_item", choices = choices,
                                  selected = selected)
    })
    shiny::observeEvent(input$set_comparator, {
      if (is_echo("set_comparator")) return()
      comp <- input$set_comparator
      if (nzchar(comp) && !identical(comp, .pex_comparator(model()))) {
        change_settings(comparator = comp)
        update_strategy_inputs(force = TRUE)
      }
    }, ignoreInit = TRUE)
    output$horizon_note <- shiny::renderText({
      s <- model()$settings
      len <- s$cycle_length * .pex_unit_per_year[[s$cycle_unit]]
      if (!is.finite(s$n_cycles) || !is.finite(len)) return("")
      unit <- if (len == 1) sub("s$", "", s$cycle_unit) else s$cycle_unit
      if (.pex_varying_cycles(s)) {
        # Cycles that change length (item 137).
        horizon <- tryCatch(.pex_horizon_years(s), error = \(e) NA_real_)
        return(paste0(s$n_cycles, " cycles: ", signif(len, 4), " ", unit, " at first, ",
                      "changing at ", paste(signif(s$cycle_after, 4), collapse = ", "),
                      " years (", signif(horizon, 4), " years in all)."))
      }
      paste0(s$n_cycles, if (s$n_cycles == 1) " cycle" else " cycles", " of ",
             signif(len, 4), " ", unit, " (", signif(s$n_cycles * s$cycle_length, 4),
             " years).")
    })

    # Analysis settings (D83): each change of their inputs is stored at once,
    # without an undo step. An input that reports a value the app put there
    # (is_echo()), or shows the saved value, is not stored again.
    store_analysis <- function(field, value) {
      a <- shiny::isolate(analysis())
      a[field] <- list(value)
      a <- tryCatch(do.call(pex_analysis_settings, a), error = function(e) NULL)
      if (!is.null(a)) analysis(a)
    }
    # A threshold set in the app that the acceptability curves stop short of
    # raises their highest threshold (.pex_curves_max()); a model opened
    # keeps its own.
    cover_threshold <- function() {
      a <- shiny::isolate(analysis())
      hi <- .pex_curves_max(shiny::isolate(model())$settings$wtp, a$wtp_max)
      if (identical(hi, a$wtp_max)) return(invisible())
      store_analysis("wtp_max", hi)
      expect_echo("psa_wtp_max", hi)
      shiny::updateNumericInput(session, "psa_wtp_max", value = hi)
    }
    lapply(names(analysis_numbers), function(id) {
      field <- analysis_numbers[[id]]
      scale <- if (id %in% names(number_scale)) number_scale[[id]] else 1
      shiny::observeEvent(input[[id]], {
        if (is_echo(id)) return()
        v <- input[[id]]
        if (!is.numeric(v) || length(v) != 1L) v <- NA_real_
        saved <- scale * analysis()[[field]]
        if (if (is.na(saved)) is.na(v) else isTRUE(v == signif(saved, 10))) return()
        store_analysis(field, v / scale)
      }, ignoreInit = TRUE)
    })
    lapply(names(analysis_selects), function(id) {
      shiny::observeEvent(input[[id]], {
        if (is_echo(id)) return()
        v <- input[[id]]
        store_analysis(analysis_selects[[id]],
                       if (length(v) == 1L && nzchar(v)) v else NA_character_)
      }, ignoreInit = TRUE)
    })
    shiny::observeEvent(input$psa_sampling, {
      if (is_echo("psa_sampling")) return()
      store_analysis("psa_sampling", input$psa_sampling)
    }, ignoreInit = TRUE)
    # The decimal mark (item 135): the grids are shown again with it.
    shiny::observeEvent(input$decimal_mark, {
      if (is_echo("decimal_mark")) return()
      if (!isTRUE(input$decimal_mark %in% c(".", ","))) return()
      if (identical(input$decimal_mark, shiny::isolate(analysis())$decimal_mark)) return()
      store_analysis("decimal_mark", input$decimal_mark)
      for (section in grid_sections) try(push_grid(section), silent = TRUE)
    }, ignoreInit = TRUE)
    shiny::observeEvent(input$tw_n, {
      if (is_echo("tw_n")) return()
      n <- suppressWarnings(as.numeric(input$tw_n))
      store_analysis("twoway_grid", if (length(n) == 1L && is.finite(n)) n else NA_real_)
    }, ignoreInit = TRUE)
    # Every box ticked is saved as NULL (all categories), so that a category
    # added later is included; no box ticked is character(0).
    shiny::observeEvent(input$budget_categories, {
      if (is_echo("budget_categories")) return()
      v <- as.character(input$budget_categories)
      store_analysis("budget_categories",
                     if (!setequal(v, model()$cost_categories$name)) v)
    }, ignoreNULL = FALSE, ignoreInit = TRUE)
    # The numbers of patients of repeated runs: blank text is the model's
    # number (NULL); text that is not numbers of patients is not stored, and
    # the run says why.
    shiny::observeEvent(input$rep_patients, {
      if (is_echo("rep_patients")) return()
      patients <- tryCatch(.pex_parse_patients(input$rep_patients, NULL), error = \(e) FALSE)
      if (!isFALSE(patients)) store_analysis("replicate_patients", patients)
    }, ignoreInit = TRUE)
    # Start: examples, new model, open file
    shiny::observeEvent(input$load_example, replace_model(pex_example(input$example)))
    # Exercises for courses (D310): the exercise, its step and the last check.
    ex <- shiny::reactiveVal(NULL)
    ex_k <- shiny::reactiveVal(1L)
    ex_result <- shiny::reactiveVal(NULL)
    start_exercise <- function(x) {
      if (nzchar(x$example)) replace_model(pex_example(x$example))
      ex(x)
      ex_k(1L)
      ex_result(NULL)
    }
    shiny::observeEvent(input$ex_start, start_exercise(pex_exercise(input$ex_pick)))
    shiny::observeEvent(input$ex_file, {
      x <- tryCatch(pex_exercise(file = input$ex_file$datapath),
                    error = function(e) conditionMessage(e))
      if (is.character(x)) {
        shiny::showNotification(x, type = "error", duration = 10)
      } else {
        start_exercise(x)
      }
    })
    shiny::observeEvent(input$ex_check, {
      x <- ex()
      if (is.null(x)) return()
      ex_result(tryCatch(pex_check_step(full_model(), x, ex_k(), input$ex_answer),
                         error = function(e) list(pass = FALSE, feedback = conditionMessage(e))))
    })
    shiny::observeEvent(input$ex_next, {
      ex_k(min(ex_k() + 1L, length(ex()$steps)))
      ex_result(NULL)
    })
    output$ex_step <- shiny::renderUI({
      x <- ex()
      if (is.null(x)) return(NULL)
      k <- ex_k()
      s <- x$steps[[k]]
      shiny::tagList(
        shiny::h6(paste0(x$title, ": step ", k, " of ", length(x$steps))),
        if (k == 1L && nzchar(x$intro)) shiny::p(x$intro),
        shiny::p(s$text),
        if (identical(s$check$type, "answer")) {
          shiny::numericInput("ex_answer", "Your answer", NA, width = "14rem")
        },
        shiny::actionButton("ex_check", "Check", class = "btn-primary mb-2"))
    })
    output$ex_feedback <- shiny::renderUI({
      r <- ex_result()
      if (is.null(r)) return(NULL)
      last <- ex_k() == length(ex()$steps)
      shiny::tagList(
        shiny::div(class = if (r$pass) "pex-ex-pass" else "pex-ex-fail", role = "status",
                   r$feedback),
        if (r$pass && !last) shiny::actionButton("ex_next", "Next step", class = "mt-2"),
        if (r$pass && last) shiny::p(class = "mt-2", shiny::strong("Exercise complete.")))
    })
    # Start a new model: a dialogue asks for the type, states, strategies and
    # time settings (D64).
    nm_states_default <- c(markov = "Healthy\nSick\nDead",
                           psm = "Progression-free\nProgressed\nDead",
                           decision_tree = "Treatment\nResponse\nNo response",
                           des = "start\ndeath")
    nm_states_label <- c(
      markov = "Health states, one per line, in order (the last one is death)",
      psm = "Health states, one per line, in order (the last one is death)",
      decision_tree = paste("Nodes, one per line (the first is where everyone starts; the",
                            "others are its branches)"),
      des = "Events, one per line (the first happens at the start; the last one is death)")
    nm_error <- shiny::reactiveVal(NULL)
    shiny::observeEvent(input$new_model, {
      nm_error(NULL)
      shiny::showModal(shiny::modalDialog(
        title = "Start a new model",
        shiny::textInput("nm_name", "Name", "New model", width = "100%"),
        shiny::radioButtons(
          "nm_type", "Model type", width = "100%",
          choiceNames = c(
            list("Markov: people move between health states each cycle, with probabilities you enter",
                 paste("Partitioned survival: survival curves give the share of people in each",
                       "state (common in cancer)"),
                 paste("Decision tree: people go once through chance events, each path with its",
                       "probability, costs and effects"),
                 paste("Patient-level simulation: simulated patients go through events at the",
                       "times the model draws"))),
          choiceValues = list("markov", "psm", "decision_tree", "des")),
        shiny::textAreaInput("nm_states", nm_states_label[["markov"]],
                             nm_states_default[["markov"]], rows = 4, width = "100%"),
        shiny::textAreaInput("nm_strategies",
                             "Strategies to compare, one per line (the first is the comparator)",
                             "Current care\nNew treatment", rows = 3, width = "100%"),
        shiny::conditionalPanel(
          "input.nm_type == 'markov' || input.nm_type == 'psm'",
          shiny::div(class = "pex-inline",
                     shiny::numericInput("nm_cycle_length", "Cycle length", 1, min = 0,
                                         width = "9rem"),
                     shiny::selectInput("nm_cycle_unit", "Unit", .pex_choices$cycle_unit,
                                        width = "9rem"),
                     shiny::numericInput("nm_horizon", "Time horizon (years)", 20, min = 0,
                                         width = "11rem")),
          shiny::p(class = "text-muted",
                   "You enter the parameters, the transitions or survival curves, and the",
                   "costs and utilities in the next steps.")),
        shiny::conditionalPanel(
          "input.nm_type == 'decision_tree'",
          shiny::p(class = "text-muted",
                   "You enter the rest of the tree, the parameters, the probabilities of the",
                   "branches and the costs and effects in the next steps.")),
        shiny::conditionalPanel(
          "input.nm_type == 'des'",
          shiny::numericInput("nm_patients", "Patients", 1000, min = 1,
                              max = .pex_des_max_patients, step = 100, width = "11rem"),
          shiny::p(class = "text-muted",
                   "You enter the parameters, the items (such as the times of the events,",
                   "the utility and the cost) and the reactions to each event in the next",
                   "steps.")),
        shiny::uiOutput("nm_error"),
        shiny::hr(),
        shiny::selectInput(
          "nm_template_kind",
          "Or open a template of a common decision problem, with illustrative values to replace",
          c(.pex_templates,
            # Templates of the user's own, kept in this browser (item 130).
            if (length(kept_templates()) > 0L) {
              list(`Your templates` = stats::setNames(paste0("own:", names(kept_templates())),
                                                      names(kept_templates())))
            }), width = "100%"),
        footer = shiny::tagList(
          shiny::actionButton("nm_template", "Open the template"),
          shiny::modalButton("Cancel"),
          shiny::actionButton("nm_create", "Create", class = "btn-primary"))))
    })
    # The default states or events follow the type until they are edited.
    shiny::observeEvent(input$nm_type, {
      type <- input$nm_type
      unedited <- isTRUE(input$nm_states %in% nm_states_default)
      shiny::updateTextAreaInput(session, "nm_states", label = nm_states_label[[type]],
                                 value = if (unedited) nm_states_default[[type]])
    }, ignoreInit = TRUE)
    output$nm_error <- shiny::renderUI({
      if (!is.null(nm_error())) shiny::div(class = "alert alert-danger py-2", nm_error())
    })
    shiny::observeEvent(input$nm_create, {
      m <- tryCatch(
        if (identical(input$nm_type, "des")) {
          .pex_skeleton_des(input$nm_name, .pex_lines(input$nm_states),
                            .pex_lines(input$nm_strategies), input$nm_patients)
        } else if (identical(input$nm_type, "decision_tree")) {
          .pex_skeleton_tree(input$nm_name, .pex_lines(input$nm_states),
                             .pex_lines(input$nm_strategies))
        } else {
          .pex_skeleton_model(input$nm_name, input$nm_type, .pex_lines(input$nm_states),
                              .pex_lines(input$nm_strategies), input$nm_cycle_length,
                              input$nm_cycle_unit, input$nm_horizon)
        },
        error = function(e) {
          nm_error(conditionMessage(e))
          NULL
        })
      if (!is.null(m)) replace_model(m)
    })
    shiny::observeEvent(input$nm_template, {
      kind <- input$nm_template_kind
      if (isTRUE(startsWith(kind, "own:"))) {
        own <- kept_templates()[[substring(kind, 5L)]]
        if (!is.null(own)) replace_model(own)
        return()
      }
      replace_model(if (is.null(kind) || kind == "chronic") {
        .pex_new_model()
      } else if (kind == "sequences") {
        .pex_sequence_example()
      } else {
        pex_example(kind)
      })
    })
    # Build treatment sequences (D230): lines of treatment one after another.
    seq_error <- shiny::reactiveVal(NULL)
    shiny::observeEvent(input$seq_open, {
      seq_error(NULL)
      shiny::showModal(.pex_sequence_dialog())
    })
    output$seq_error <- shiny::renderUI({
      if (!is.null(seq_error())) shiny::div(class = "alert alert-danger py-2", seq_error())
    })
    shiny::observeEvent(input$seq_create, {
      m <- tryCatch(.pex_sequence_from_dialog(input), error = function(e) {
        msg <- sub("^[a-z_]+\\(\\): ", "", conditionMessage(e))
        seq_error(paste0(toupper(substr(msg, 1L, 1L)), substring(msg, 2L)))
        NULL
      })
      if (!is.null(m)) replace_model(m)
    })
    # Diagnostic test strategies (D290).
    dx_error <- shiny::reactiveVal(NULL)
    shiny::observeEvent(input$dx_open, {
      dx_error(NULL)
      shiny::showModal(.pex_diagnostic_dialog())
    })
    output$dx_error <- shiny::renderUI({
      if (!is.null(dx_error())) shiny::div(class = "alert alert-danger py-2", dx_error())
    })
    shiny::observeEvent(input$dx_create, {
      m <- tryCatch(.pex_diagnostic_from_dialog(input), error = function(e) {
        dx_error(sub("^[a-z_.]+\\(\\): ", "", conditionMessage(e)))
        NULL
      })
      if (!is.null(m)) {
        shiny::removeModal()
        replace_model(m)
      }
    })
    # Build a model step by step: a Markov model or a patient-level simulation
    # from questions in plain words (D124, D162).
    wizard_engine <- if (web) list(info = \() engine_info(), ready = \() engine_ready())
    wizard <- .pex_wizard_server(input, output, session, replace_model, wizard_engine)
    # Sets of samples for the PSA (D127).
    .pex_samples_server(input, output, session, model, set_model, push_grid)
    # Standard errors and correlations from a pasted matrix (D65).
    mx_error <- shiny::reactiveVal(NULL)
    shiny::observeEvent(input$mx_open, {
      mx_error(NULL)
      shiny::showModal(shiny::modalDialog(
        title = "Paste a covariance or correlation matrix",
        shiny::p("Paste the matrix with the parameter names in its first row and first",
                 "column: copied from a spreadsheet, a CSV file or R (for example",
                 shiny::code("vcov(fit)", .noWS = "after"),
                 "). Names that are not those of the parameters table, such as",
                 "flexsurv's shape and scale, are matched to parameters below. A lognormal",
                 "parameter's row is of its logarithm, as flexsurv gives the shape and",
                 "scale of a curve."),
        shiny::textAreaInput("mx_text", NULL, "", rows = 8, width = "100%",
                             placeholder = paste0("           shape    scale\n",
                                                  "shape     0.0049  -0.0013\n",
                                                  "scale    -0.0013   0.0036")),
        shiny::uiOutput("mx_map"),
        shiny::radioButtons(
          "mx_type", NULL, width = "100%",
          choiceNames = list("Covariance matrix: sets the standard errors and the correlations",
                             "Correlation matrix: sets the correlations only"),
          choiceValues = list("covariance", "correlation")),
        shiny::p(class = "text-muted",
                 "One triangle of the matrix is enough, as papers often print it.",
                 "The pairs of these parameters replace the ones in the table, except",
                 "correlations of exactly 0, which are left out."),
        shiny::uiOutput("mx_error"),
        footer = shiny::tagList(
          shiny::modalButton("Cancel"),
          shiny::actionButton("mx_apply", "Apply", class = "btn-primary"))))
    })
    output$mx_error <- shiny::renderUI({
      if (!is.null(mx_error())) shiny::div(class = "alert alert-danger py-2", mx_error())
    })
    # The names of the pasted matrix that are not parameters of the model,
    # each with a list to choose the parameter it stands for (D244).
    mx_names <- shiny::debounce(shiny::reactive({
      text <- input$mx_text
      if (is.null(text) || !nzchar(trimws(text))) return(NULL)
      x <- tryCatch(.pex_parse_matrix(text), error = function(e) NULL)
      if (is.null(x)) NULL else rownames(x)
    }), 500)
    output$mx_map <- shiny::renderUI({
      pars <- model()$parameters$name
      unknown <- setdiff(mx_names(), pars)
      if (length(unknown) == 0L) return(NULL)
      guess <- .pex_matrix_guess(unknown, pars)
      shiny::tagList(
        shiny::p(paste("These names are not parameters of the model: choose the parameter",
                       "each one stands for.")),
        lapply(seq_along(unknown), function(i) {
          shiny::selectInput(.pex_matrix_map_id(unknown[i]), paste(unknown[i], "is"),
                             c("Choose a parameter" = "", pars), selected = guess[[i]],
                             width = "22rem")
        }))
    })
    shiny::observeEvent(input$mx_apply, {
      m <- tryCatch({
        x <- .pex_parse_matrix(input$mx_text)
        mapped <- rownames(x)
        for (nm in setdiff(mapped, model()$parameters$name)) {
          to <- input[[.pex_matrix_map_id(nm)]]
          if (is.null(to) || !nzchar(to)) {
            stop("Choose the parameter that ", .pex_q(nm), " stands for.", call. = FALSE)
          }
          mapped[mapped == nm] <- to
        }
        if (anyDuplicated(mapped)) {
          stop("Two names of the matrix stand for the same parameter, ",
               .pex_q(mapped[duplicated(mapped)][1L]), ".", call. = FALSE)
        }
        pex_set_covariance(model(), x, parameters = mapped, type = input$mx_type)
      }, error = function(e) {
        mx_error(conditionMessage(e))
        NULL
      })
      if (is.null(m)) return()
      shiny::removeModal()
      set_model(m)
      push_grid("parameters")
      push_grid("correlations")
    })
    # A saved model, or NULL after saying why the file could not be read.
    read_model_file <- function(path) {
      read <- function() {
        withCallingHandlers(pex_read_json(path), pex_unknown_names = function(w) {
          shiny::showNotification(paste0("This file has names that PExEasy does not use, ",
                                         "so they were left out: ",
                                         paste(w$names, collapse = "; "), "."),
                                  type = "warning", duration = 15)
          invokeRestart("muffleWarning")
        })
      }
      tryCatch(read(), error = function(e) {
        shiny::showNotification(paste("This file could not be opened:",
                                      sub("^pex_read_json\\(\\): ", "", conditionMessage(e))),
                                type = "error", duration = 10)
        NULL
      })
    }
    # The app's part of a saved file (D83), or NULL: the file was read as a
    # model, so its JSON is valid.
    read_app_part <- function(path) {
      tryCatch({
        lines <- readLines(path, warn = FALSE, encoding = "UTF-8")
        .pex_session_from_json(.pex_drop_bom(paste(lines, collapse = "\n")))
      }, error = \(e) NULL)
    }
    shiny::observeEvent(input$open_file, {
      path <- input$open_file$datapath
      # A file locked with a password (item 251): the browser asks for it
      # and opens the file, then sends its text (unlocked_json).
      text <- tryCatch(.pex_drop_bom(paste(readLines(path, warn = FALSE, encoding = "UTF-8"),
                                           collapse = "\n")), error = \(e) "")
      if (.pex_is_locked(text)) {
        session$sendCustomMessage("pex-unlock", text)
        shiny::showModal(shiny::modalDialog(
          title = "This model file is locked",
          shiny::p("Type its password. This browser opens the file; the password is sent",
                   "nowhere."),
          shiny::tags$input(type = "password", class = "form-control pex-unlock-password",
                            autocomplete = "current-password", `aria-label` = "Password"),
          shiny::div(class = "small mt-2 pex-unlock-error", role = "status"),
          footer = shiny::tagList(
            shiny::modalButton("Cancel"),
            shiny::tags$button(type = "button", class = "btn btn-primary pex-unlock-go",
                               "Open")),
          easyClose = FALSE))
        return()
      }
      m <- read_model_file(path)
      if (!is.null(m)) replace_model(m, read_app_part(path))
    })
    shiny::observeEvent(input$unlocked_json, {
      json <- input$unlocked_json
      if (!is.character(json) || length(json) != 1L) return()
      m <- tryCatch(withCallingHandlers(
        .pex_model_from_json(json, "pex_read_json"), pex_unknown_names = function(w) {
          shiny::showNotification(paste0("This file has names that PExEasy does not use, ",
                                         "so they were left out: ",
                                         paste(w$names, collapse = "; "), "."),
                                  type = "warning", duration = 15)
          invokeRestart("muffleWarning")
        }), error = function(e) {
          shiny::showNotification(paste("This file could not be opened:",
                                        sub("^pex_read_json\\(\\): ", "", conditionMessage(e))),
                                  type = "error", duration = 10)
          NULL
        })
      shiny::removeModal()
      if (is.null(m)) return()
      # The browser keeps no copy of a locked model, nor its versions, for the
      # rest of the visit.
      keep_copy <<- FALSE
      kept(NULL)
      session$sendCustomMessage("pex-keep", "")
      replace_model(m, tryCatch(.pex_session_from_json(json), error = \(e) NULL))
      shiny::showNotification(paste("The locked file is open. This browser keeps no copy of",
                                    "it, nor of its versions, for the rest of this visit."),
                              type = "message", duration = 10)
    })
    # A model imported from files (D322), with what did not carry over.
    shiny::observeEvent(input$import_files, {
      f <- input$import_files
      out <- tryCatch(.pex_import_files(f$datapath, f$name), error = function(e) e)
      if (inherits(out, "error")) {
        shiny::showNotification(paste("These files could not be imported:",
                                      sub("^import\\(\\): ", "", conditionMessage(out))),
                                type = "error", duration = 15)
        return()
      }
      # replace_model() asks first when the model has unsaved changes: the notes
      # then wait in a notification rather than replace its question.
      asks <- shiny::isolate(unsaved())
      replace_model(out$model)
      notes <- c(out$notes, if (isTRUE(out$heemod)) .pex_heemod_note)
      if (length(notes) == 0L) {
        if (!asks) shiny::showNotification("The model is imported.", type = "message")
        return()
      }
      if (asks) {
        shiny::showNotification(shiny::tagList(shiny::strong("Once the model is imported:"),
                                               shiny::tags$ul(lapply(notes, shiny::tags$li))),
                                type = "warning", duration = NULL)
        return()
      }
      shiny::showModal(shiny::modalDialog(
        title = "The model is imported",
        shiny::p("Check these points; the model's checks (Build > 8. Check) show what is still",
                 "missing."),
        shiny::tags$ul(lapply(notes, shiny::tags$li)),
        easyClose = TRUE, footer = shiny::modalButton("Close")))
    })
    output$dl_template <- shiny::downloadHandler(
      filename = function() paste0(file_stub(), "_template.xlsx"),
      content = function(file) pex_write_xlsx(model(), file, template = TRUE))
    shiny::observeEvent(input$fill_dsa, {
      set_model(pex_dsa_fill_ranges(model()))
      push_grid("parameters")
    })
    ci <- shiny::reactive({
      p <- model()$parameters
      j <- if (length(input$ci_param) == 1L) match(input$ci_param, p$name) else NA
      number <- function(x) length(x) == 1L && is.numeric(x) && is.finite(x)
      if (is.na(j) || !number(input$ci_lower) || !number(input$ci_upper) ||
          !number(input$ci_level)) {
        return(NULL)
      }
      c(list(j = j), .pex_ci_note(p[j, ], input$ci_lower, input$ci_upper, input$ci_level / 100,
                                  input$ci_method %||% "fit"))
    })
    output$ci_note <- shiny::renderUI({
      x <- ci()
      if (!is.null(x)) shiny::p(x$text)
    })
    # The converter (D258): each kind's boxes, labelled as its function names
    # them, and its result with the formula that gives it.
    cv_labels <- list(rate_to_prob = c("Rate (per year)", "Over a time of (years)"),
                      prob_to_rate = c("Probability", "Over a time of (years)"),
                      rescale_prob = c("Probability", "Over a period of (years)"),
                      apply_hr = c("Probability", "Hazard ratio"),
                      apply_rr = c("Probability", "Relative risk"),
                      apply_or = c("Probability", "Odds ratio"),
                      median_to_rate = c("Median time (years)", ""),
                      odds_to_prob = c("Odds", ""), prob_to_odds = c("Probability", ""))
    shiny::observeEvent(input$cv_kind, {
      lab <- cv_labels[[input$cv_kind]]
      if (is.null(lab)) return()
      shiny::updateNumericInput(session, "cv_a", label = lab[1L])
      if (nzchar(lab[2L])) shiny::updateNumericInput(session, "cv_b", label = lab[2L])
    })
    # Utilities from EQ-5D answers (D287).
    output$eq_result <- shiny::renderUI({
      st <- strsplit(trimws(input$eq_states %||% ""), "[ ,;]+")[[1L]]
      st <- st[nzchar(st)]
      if (length(st) == 0L) return(NULL)
      u <- tryCatch(pex_eq5d(st, input$eq_set %||% "uk_3l"),
                    error = function(e) sub("^pex_eq5d\\(\\): ", "", conditionMessage(e)))
      if (is.character(u)) return(shiny::p(class = "text-danger", u))
      shiny::p(paste0(st, ": ", formatC(u, format = "f", digits = 3), collapse = "; "))
    })
    # Groups of another country for the distributional analysis (D283).
    eqg_note <- shiny::reactiveVal(NULL)
    shiny::observeEvent(input$eqg_fill, {
      lines <- trimws(strsplit(input$eqg_rows %||% "", "\n")[[1L]])
      parts <- lapply(strsplit(lines[nzchar(lines)], ";", fixed = TRUE), trimws)
      col_num <- \(i) suppressWarnings(as.numeric(vapply(parts, \(p) p[i] %||% "", "")))
      if (length(parts) < 2L || any(lengths(parts) != 4L) ||
          anyNA(c(col_num(2), col_num(3), col_num(4)))) {
        eqg_note("Write two or more lines as name; mortality ratio; utility ratio; people.")
        return()
      }
      norms <- input$eqg_norms %||% ""
      g <- tryCatch(pex_dcea_groups(input$eqg_country, vapply(parts, `[`, "", 1L), col_num(2),
                                    col_num(3), col_num(4),
                                    utility = if (nzchar(norms)) norms else 1),
                    error = function(e) sub("^pex_dcea_groups\\(\\): ", "",
                                            conditionMessage(e)))
      if (is.character(g)) {
        eqg_note(g)
        return()
      }
      shiny::updateTextAreaInput(session, "dcea_groups", value = .pex_dcea_text(g))
      eqg_note("Filled: the patients' and QALYs' shares follow the people; edit them above.")
    })
    output$eqg_note <- shiny::renderUI({
      n <- eqg_note()
      if (!is.null(n)) shiny::p(class = "text-muted", n)
    })
    # Subgroups from a mix of ages and sexes (D289).
    shiny::observe({
      p <- model()$parameters$name
      shiny::updateSelectInput(session, "mix_age", choices = p,
                               selected = intersect(shiny::isolate(input$mix_age), p))
      shiny::updateSelectInput(session, "mix_sex", choices = c("(none)" = "", p),
                               selected = intersect(shiny::isolate(input$mix_sex), p))
    })
    mix_note <- shiny::reactiveVal(NULL)
    shiny::observeEvent(input$mix_apply, {
      lines <- trimws(strsplit(input$mix_ages %||% "", "\n")[[1L]])
      parts <- lapply(strsplit(lines[nzchar(lines)], ";", fixed = TRUE), trimws)
      col_num <- \(i) suppressWarnings(as.numeric(vapply(parts, \(p) p[i] %||% "", "")))
      if (length(parts) == 0L || any(lengths(parts) != 2L) || anyNA(c(col_num(1), col_num(2)))) {
        mix_note("Write each line as age; share.")
        return()
      }
      sex <- input$mix_sex %||% ""
      male <- input$mix_male
      to <- input$mix_to
      m <- tryCatch(
        pex_cohort_mix(model(), col_num(1), col_num(2), age = input$mix_age %||% "",
                       male_share = if (nzchar(sex) && isTRUE(is.finite(male))) male,
                       sex = if (nzchar(sex)) sex else "male",
                       horizon_to = if (isTRUE(is.finite(to))) to else NA),
        error = function(e) sub("^pex_[a-z_]+\\(\\): ", "", conditionMessage(e)))
      if (is.character(m)) {
        mix_note(m)
        return()
      }
      set_model(m)
      for (sec in c("subgroups", "subgroup_values")) push_grid(sec)
      mix_note("Made: run the subgroups to see each and the population.")
    })
    output$mix_note <- shiny::renderUI({
      n <- mix_note()
      if (!is.null(n)) shiny::p(class = "text-muted", n)
    })
    # A decision tree before the Markov model (D288).
    jt_tree <- shiny::reactive({
      f <- input$jt_file
      if (is.null(f)) return(NULL)
      tryCatch(pex_read_json(f$datapath), error = function(e) conditionMessage(e))
    })
    shiny::observeEvent(jt_tree(), {
      tr <- jt_tree()
      if (!inherits(tr, "pex_model") || tr$type != "decision_tree") return()
      parts <- .pex_tree(tr$nodes)
      if (is.null(parts)) return()
      leaf <- tr$nodes$name[lengths(parts$children) == 0L]
      shiny::updateTextAreaInput(session, "jt_ends", value = paste0(leaf, "; ", collapse = "\n"))
    })
    jt_note <- shiny::reactiveVal(NULL)
    shiny::observeEvent(input$jt_apply, {
      tr <- jt_tree()
      if (!inherits(tr, "pex_model")) {
        jt_note(if (is.character(tr)) tr else "Choose the tree's model file first.")
        return()
      }
      lines <- trimws(strsplit(input$jt_ends %||% "", "\n")[[1L]])
      parts <- lapply(strsplit(lines[nzchar(lines)], ";", fixed = TRUE), trimws)
      if (length(parts) == 0L || any(lengths(parts) != 2L)) {
        jt_note("Write each line as end node; state.")
        return()
      }
      ends <- stats::setNames(vapply(parts, `[`, "", 2L), vapply(parts, `[`, "", 1L))
      m <- tryCatch(pex_join_tree(tr, model(), ends),
                    error = function(e) sub("^pex_join_tree\\(\\): ", "", conditionMessage(e)))
      if (is.character(m)) {
        jt_note(m)
        return()
      }
      set_model(m)
      for (sec in c("parameters", "calculations", "tables", "cost_categories",
                    "initial_shares", "start_values")) {
        push_grid(sec)
      }
      jt_note("Done: see the starting shares and the values at the start.")
    })
    output$jt_note <- shiny::renderUI({
      n <- jt_note()
      if (!is.null(n)) shiny::p(class = "text-muted", n)
    })
    # DALYs (D279).
    daly_note <- shiny::reactiveVal(NULL)
    shiny::observeEvent(input$daly_add, {
      lines <- trimws(strsplit(input$daly_rows %||% "", "\n")[[1L]])
      parts <- lapply(strsplit(lines[nzchar(lines)], ";", fixed = TRUE), trimws)
      w <- suppressWarnings(as.numeric(vapply(parts, \(p) p[2L] %||% "", "")))
      if (any(lengths(parts) != 2L) || anyNA(w)) {
        daly_note("Write each row as state; weight.")
        return()
      }
      m <- tryCatch(pex_add_dalys(model(), stats::setNames(w, vapply(parts, `[`, "", 1L))),
                    error = function(e) sub("^pex_add_dalys\\(\\): ", "",
                                            conditionMessage(e)))
      if (is.character(m)) {
        daly_note(m)
        return()
      }
      set_model(m)
      for (sec in c("natural_outcomes", "state_values")) push_grid(sec)
      daly_note("Added: the results' outcomes give the cost of each DALY averted.")
    })
    output$daly_note <- shiny::renderUI({
      n <- daly_note()
      if (!is.null(n)) shiny::p(class = "text-muted", n)
    })
    # Price agreements and generic prices (D276).
    pt_note <- shiny::reactiveVal(NULL)
    shiny::observeEvent(input$pt_apply, {
      v <- function(id, default, scale = 1) {
        x <- input[[id]]
        if (is.numeric(x) && length(x) == 1L && is.finite(x)) x / scale else default
      }
      m <- tryCatch(
        pex_set_price_terms(model(), input$pt_param %||% "",
                            discount = v("pt_discount", 0, 100),
                            free_first = v("pt_free_first", 0),
                            free_after = v("pt_free_after", Inf),
                            refund = v("pt_refund", 0, 100),
                            refund_years = v("pt_refund_years", 0),
                            generic_year = v("pt_generic_year", Inf),
                            generic_drop = v("pt_generic_drop", 0, 100)),
        error = function(e) sub("^pex_set_price_terms\\(\\): ", "", conditionMessage(e)))
      if (is.character(m)) {
        pt_note(m)
        return()
      }
      set_model(m)
      for (sec in c("parameters", "calculations", "state_values")) push_grid(sec)
      pt_note("Set: see the new parameters and the rewritten formulas.")
    })
    output$pt_note <- shiny::renderUI({
      n <- pt_note()
      if (!is.null(n)) shiny::p(class = "text-muted", n)
    })
    # Costs from resource use (D275).
    shiny::observe({
      cats <- model()$cost_categories$name
      shiny::updateSelectInput(session, "ru_category", choices = cats,
                               selected = intersect(shiny::isolate(input$ru_category), cats))
    })
    ru_note <- shiny::reactiveVal(NULL)
    shiny::observeEvent(input$ru_apply, {
      lines <- trimws(strsplit(input$ru_rows %||% "", "\n")[[1L]])
      lines <- lines[nzchar(lines)]
      parts <- lapply(strsplit(lines, ";", fixed = TRUE), trimws)
      if (length(parts) == 0L || any(!lengths(parts) %in% 4:5)) {
        ru_note("Write each row as state; item; quantity; unit cost (; strategy).")
        return()
      }
      res <- data.frame(state = vapply(parts, `[`, "", 1L), item = vapply(parts, `[`, "", 2L),
                        quantity = vapply(parts, `[`, "", 3L),
                        unit_cost = vapply(parts, `[`, "", 4L),
                        strategy = vapply(parts, \(p) if (length(p) == 5L) p[5L] else "", ""))
      m <- tryCatch(pex_set_resource_costs(model(), res, input$ru_category),
                    error = function(e) sub("^pex_set_resource_costs\\(\\): ", "",
                                            conditionMessage(e)))
      if (is.character(m)) {
        ru_note(m)
        return()
      }
      attr(m, "breakdown") <- NULL
      set_model(m)
      push_grid("state_values")
      ru_note(paste0("Set from ", nrow(res), " rows."))
    })
    output$ru_note <- shiny::renderUI({
      n <- ru_note()
      if (!is.null(n)) shiny::p(class = "text-muted", n)
    })
    # The drug cost from dosing (D274): administrations per cycle from the
    # cycle length and the weeks between them.
    dg <- shiny::reactive({
      num <- function(id) {
        v <- input[[id]]
        if (is.numeric(v) && length(v) == 1L && is.finite(v)) v
      }
      vials <- .pex_number_list(input$dg_vials)
      prices <- .pex_number_list(input$dg_prices)
      every <- num("dg_every")
      if (is.null(num("dg_dose")) || length(vials) == 0L || is.null(every) || every <= 0) {
        return("Enter the dose, the vials and their prices, and the weeks between doses.")
      }
      per_cycle <- model()$settings$cycle_length * 365.25 / 7 / every
      tryCatch(pex_drug_cost(num("dg_dose"), input$dg_per, size_mean = num("dg_mean") %||% NA,
                             size_sd = num("dg_sd") %||% 0, vial_mg = vials,
                             vial_price = prices, sharing = isTRUE(input$dg_sharing),
                             intensity = num("dg_intensity") %||% 1, per_cycle = per_cycle,
                             admin_cost = num("dg_admin") %||% 0),
               error = function(e) sub("^pex_drug_cost\\(\\): ", "", conditionMessage(e)))
    })
    output$dg_result <- shiny::renderUI({
      x <- dg()
      if (is.character(x)) return(shiny::p(class = "text-muted", x))
      f <- \(v, k = 2) format(round(v, k), big.mark = ",", nsmall = k, trim = TRUE)
      shiny::p(shiny::strong(f(x$cost_per_cycle)), " per cycle; ", f(x$cost_per_administration),
               " per administration; ", f(x$mg_given, 1), " mg given and ", f(x$mg_wasted, 1),
               " mg wasted on average (", x$method, ").")
    })
    shiny::observeEvent(input$dg_add, {
      x <- dg()
      nm <- trimws(input$dg_name %||% "")
      if (is.character(x) || !grepl("^[A-Za-z][A-Za-z0-9_.]*$", nm)) {
        shiny::showNotification("Enter the dosing and a valid parameter name.", type = "warning")
        return()
      }
      m <- unclass(model())
      row <- .pex_df(list(name = nm, value = x$cost_per_cycle,
                          description = paste("Drug cost per cycle from dosing,", x$method)),
                     "parameters")
      k <- match(nm, m$parameters$name)
      if (is.na(k)) m$parameters <- rbind(m$parameters, row) else {
        m$parameters$value[k] <- x$cost_per_cycle
      }
      set_model(.pex_as_model(m))
      push_grid("parameters")
    })
    # The input map (D271): the inputs to choose from follow the model.
    shiny::observe({
      m <- model()
      inputs <- c(m$parameters$name, m$calculations$name, unique(m$tables$name))
      inputs <- inputs[nzchar(inputs)]
      shiny::updateSelectInput(session, "um_input", choices = inputs,
                               selected = intersect(shiny::isolate(input$um_input), inputs))
    })
    output$um_result <- shiny::renderUI({
      nm <- input$um_input %||% ""
      if (!nzchar(nm)) return(NULL)
      map <- tryCatch(pex_input_map(model()), error = function(e) NULL)
      if (is.null(map)) return(shiny::p(class = "text-muted", "The model cannot be read yet."))
      rows <- map[map$input == nm, , drop = FALSE]
      if (nrow(rows) == 0L) {
        return(shiny::p(class = "text-warning", .pex_q(nm), " is used by no formula, so it ",
                        "changes no result."))
      }
      shiny::HTML(.pex_html_table(
        data.frame(`Used in` = rows$used_in,
                   Through = ifelse(nzchar(rows$via), rows$via, "(directly)"),
                   Formula = rows$formula, check.names = FALSE), "lll"))
    })
    output$cv_result <- shiny::renderUI({
      kind <- input$cv_kind %||% "rate_to_prob"
      one_num <- \(v) if (is.numeric(v) && length(v) == 1L && is.finite(v)) v
      a <- one_num(input$cv_a)
      b <- one_num(input$cv_b)
      c3 <- one_num(input$cv_c)
      two <- kind %in% c("rate_to_prob", "prob_to_rate", "rescale_prob", "apply_hr", "apply_rr",
                         "apply_or")
      args <- c(a, if (two) b, if (kind == "rescale_prob") c3)
      need <- 1L + two + (kind == "rescale_prob")
      if (length(args) < need) return(shiny::p(class = "text-muted", "Enter the numbers."))
      out <- tryCatch(do.call(kind, as.list(args)), error = function(e) conditionMessage(e))
      if (is.character(out)) return(shiny::p(class = "text-danger", out))
      call <- paste0(kind, "(", paste(format(args, digits = 15), collapse = ", "), ")")
      shiny::tagList(shiny::p(shiny::strong(format(signif(out, 6), scientific = FALSE))),
                     shiny::p(class = "text-muted", "Formula: ", shiny::code(call)))
    })
    # The distribution calculator (D256): the distribution of the boxes shown,
    # or the reason there is none.
    dc <- shiny::reactive({
      num <- function(id) {
        v <- input[[id]]
        if (is.numeric(v) && length(v) == 1L && is.finite(v)) v
      }
      dist <- input$dc_dist %||% "normal"
      from <- input$dc_from %||% "se"
      # The chosen parameter's own beta or gamma distribution updated (D259).
      if (from == "update") {
        p <- model()$parameters
        j <- match(input$dc_param, p$name)
        if (is.na(j) || !p$dist[j] %in% c("beta", "gamma")) {
          return("Updating with new data needs a parameter with a beta or gamma distribution.")
        }
        prior <- tryCatch(pex_distribution(p$dist[j], value = p$value[j], se = p$se[j]),
                          error = function(e) NULL)
        if (is.null(prior)) return("Give the parameter its value and standard error first.")
        size <- num("dc_un")
        args <- list(prior = prior, events = num("dc_uevents"))
        args[[if (prior$dist == "beta") "n" else "time"]] <- size
        if (is.null(args$events) || is.null(size)) return("Enter the new data.")
        return(tryCatch(do.call(pex_distribution, c(list(prior$dist), args)),
                        error = function(e) sub("^pex_distribution\\(\\): ", "",
                                                conditionMessage(e))))
      }
      # Experts' judgements pooled (D260): lines "name: values" at the
      # percentiles given; the pool's distribution, with the whole elicitation
      # kept for the plot.
      if (from == "elicit") {
        if (!dist %in% c("normal", "lognormal", "beta", "gamma")) {
          return("Pooling experts needs a normal, lognormal, beta or gamma distribution.")
        }
        probs <- .pex_as_number(trimws(strsplit(input$dc_eprobs %||% "", ",")[[1L]])) / 100
        lines <- trimws(strsplit(input$dc_experts %||% "", "\n")[[1L]])
        lines <- lines[nzchar(lines)]
        if (length(lines) == 0L) return("Enter each expert's values.")
        if (length(probs) < 2L || anyNA(probs)) return("Enter two or more percentiles.")
        rows <- lapply(seq_along(lines), function(i) {
          parts <- strsplit(lines[i], ":", fixed = TRUE)[[1L]]
          name <- if (length(parts) > 1L) trimws(parts[1L]) else paste("Expert", i)
          vals <- .pex_as_number(trimws(strsplit(parts[length(parts)], ",")[[1L]]))
          if (length(vals) != length(probs) || anyNA(vals)) return(NULL)
          data.frame(expert = name, probability = probs, value = vals)
        })
        if (any(vapply(rows, is.null, TRUE))) {
          return(paste("Each line needs one value for each of the", length(probs), "percentiles."))
        }
        e <- tryCatch(pex_elicit(do.call(rbind, rows), dist),
                      error = function(e) sub("^pex_elicit\\(\\): ", "", conditionMessage(e)))
        if (is.character(e)) return(e)
        d <- e$pooled
        attr(d, "elicitation") <- e
        return(d)
      }
      # Sample data (item 121): the uncertainty of their mean, with the
      # families' fits to the values kept for the text.
      if (from == "data") {
        x <- .pex_as_number(strsplit(trimws(input$dc_data %||% ""), "[,;[:space:]]+")[[1L]])
        x <- x[!is.na(x)]
        if (length(x) < 3L) return("Paste three or more values.")
        if (!dist %in% c("normal", "lognormal", "beta", "gamma")) {
          return("Sample data give a normal, lognormal, beta or gamma distribution.")
        }
        d <- tryCatch(pex_distribution(dist, data = x),
                      error = function(e) sub("^pex_distribution\\(\\): ", "",
                                              conditionMessage(e)))
        if (is.character(d)) return(d)
        attr(d, "fits") <- tryCatch(pex_fit_distribution(x), error = function(e) NULL)
        return(d)
      }
      args <- switch(from,
        se = list(value = num("dc_value"), se = num("dc_se")),
        mean_sd = list(mean = num("dc_mean"), sd = num("dc_sd")),
        interval = list(value = num("dc_ivalue"), lower = num("dc_lower"),
                        upper = num("dc_upper"), level = (num("dc_level") %||% 95) / 100),
        iqr = list(median = num("dc_median"), q1 = num("dc_q1"), q3 = num("dc_q3")),
        events_n = list(events = num("dc_events"), n = num("dc_n")),
        events_time = list(events = num("dc_events2"), time = num("dc_time")),
        list(min = num("dc_min"), value = num("dc_mode"), max = num("dc_max")))
      if (dist %in% c("truncnormal", "truncgamma", "trunclognormal") && from != "range") {
        args <- c(args, list(min = num("dc_tmin"), max = num("dc_tmax")))
      }
      args <- args[!vapply(args, is.null, TRUE)]
      if (length(setdiff(names(args), "level")) == 0L) return("Enter what the source reports.")
      tryCatch(do.call(pex_distribution, c(list(dist), args)),
               error = function(e) sub("^pex_distribution\\(\\): ", "", conditionMessage(e)))
    })
    output$dc_text <- shiny::renderUI({
      d <- dc()
      if (is.character(d)) return(shiny::p(class = "text-muted", d))
      fits <- attr(d, "fits")
      shiny::tagList(shiny::p(.pex_dist_sentence(d)),
                     if (nzchar(d$note)) shiny::p(class = "text-muted", d$note),
                     if (!is.null(fits)) {
                       t <- fits$table
                       shiny::tagList(
                         shiny::p(class = "text-muted",
                                  "The families fitted to the values themselves (lowest AIC:",
                                  paste0(.pex_dist_labels[[fits$best]], ");"), "a simulation's",
                                  "patients can draw their own values with the formula:"),
                         shiny::renderTable(data.frame(
                           Distribution = .pex_dist_labels[t$distribution],
                           AIC = ifelse(is.finite(t$aic), format(round(t$aic, 1), nsmall = 1),
                                        t$note),
                           `KS distance` = ifelse(is.finite(t$ks), format(round(t$ks, 3)), ""),
                           Formula = t$formula, check.names = FALSE), align = "lrrl"))
                     })
    })
    .pex_readout_plot(input, output, "dc_plot", function() {
      d <- dc()
      shiny::validate(shiny::need(inherits(d, "pex_distribution"), if (is.character(d)) d))
      plot(attr(d, "elicitation") %||% d)
    })
    # A parameter chosen fills the boxes with its own distribution.
    shiny::observeEvent(input$dc_param, {
      p <- model()$parameters
      j <- match(input$dc_param, p$name)
      if (is.na(j) || !p$dist[j] %in% .pex_calc_dists) return()
      shiny::updateSelectInput(session, "dc_dist", selected = p$dist[j])
      if (p$dist[j] %in% c("uniform", "triangular", "pert")) {
        shiny::updateSelectInput(session, "dc_from", selected = "range")
        shiny::updateNumericInput(session, "dc_min", value = p$min[j])
        shiny::updateNumericInput(session, "dc_mode", value = p$value[j])
        shiny::updateNumericInput(session, "dc_max", value = p$max[j])
      } else {
        shiny::updateSelectInput(session, "dc_from", selected = "se")
        shiny::updateNumericInput(session, "dc_value", value = p$value[j])
        shiny::updateNumericInput(session, "dc_se", value = p$se[j])
        shiny::updateNumericInput(session, "dc_tmin", value = p$min[j])
        shiny::updateNumericInput(session, "dc_tmax", value = p$max[j])
      }
    }, ignoreInit = TRUE)
    shiny::observeEvent(input$dc_apply, {
      d <- dc()
      p <- input$dc_param
      if (!inherits(d, "pex_distribution") || !isTRUE(p %in% model()$parameters$name)) {
        shiny::showNotification(if (is.character(d)) d else "Choose a parameter.",
                                type = "warning")
        return()
      }
      set_model(pex_set_distribution(model(), p, d))
      push_grid("parameters")
    })
    shiny::observeEvent(input$ci_apply, {
      x <- ci()
      if (is.null(x) || is.na(x$se)) {
        shiny::showNotification(if (is.null(x)) {
          "Choose a parameter and enter the limits of its interval."
        } else {
          x$text
        }, type = "warning")
        return()
      }
      m <- model()
      m$parameters$se[x$j] <- x$se
      m$parameters$description[x$j] <- .pex_ci_description(
        m$parameters$description[x$j], input$ci_lower, input$ci_upper, input$ci_level / 100,
        m$parameters$dist[x$j], input$ci_method %||% "fit")
      if (isTRUE(input$ci_dsa)) {
        m$parameters$dsa_low[x$j] <- input$ci_lower
        m$parameters$dsa_high[x$j] <- input$ci_upper
      }
      set_model(m)
      push_grid("parameters")
    })
    # A cost from another year or country (D228). The country wanted is the
    # cost's own until one is chosen.
    cc <- shiny::reactive({
      p <- model()$parameters
      j <- if (length(input$cc_param) == 1L) match(input$cc_param, p$name) else NA
      year <- function(x) length(x) == 1L && is.numeric(x) && is.finite(x)
      from <- input$cc_from %||% ""
      to <- input$cc_to %||% ""
      if (!nzchar(to)) to <- from
      if (is.na(j) || !nzchar(from) || !year(input$cc_from_year) || !year(input$cc_to_year)) {
        return(NULL)
      }
      c(list(j = j), .pex_price_conversion(p[j, ], from, to, input$cc_from_year,
                                           input$cc_to_year, input$cc_method %||% "ppp",
                                           input$cc_measure %||% "deflator"))
    })
    output$cc_note <- shiny::renderUI({
      x <- cc()
      if (!is.null(x)) shiny::p(x$error %||% x$text)
    })
    shiny::observeEvent(input$cc_apply, {
      x <- cc()
      if (is.null(x) || !is.null(x$error)) {
        shiny::showNotification(if (is.null(x)) {
          "Choose a parameter, its year and country, and the year wanted."
        } else {
          x$error
        }, type = "warning")
        return()
      }
      m <- model()
      m$parameters <- .pex_convert_parameter(m$parameters, x$j, x$factor, x$note)
      set_model(m)
      push_grid("parameters")
    })
    shiny::observeEvent(input$copy_strategy, {
      m <- model()
      taken <- m$strategies$name
      from <- input$copy_from
      if (length(from) != 1L || !from %in% taken) {
        shiny::showNotification("Choose the strategy to copy.", type = "warning")
        return()
      }
      name <- if (length(input$copy_name) == 1L) trimws(input$copy_name) else ""
      if (!nzchar(name)) {
        candidates <- paste0(from, " (copy", c("", paste0(" ", 2:100)), ")")
        name <- candidates[!candidates %in% taken][1L]
      }
      problem <- if (is.na(name)) {
        "Give the copy a name."
      } else if (name %in% taken) {
        paste0("There is already a strategy called ", .pex_q(name), ".")
      } else if (nchar(name) > .pex_max_name_chars) {
        paste0("A strategy name can have up to ", .pex_max_name_chars, " characters.")
      }
      if (!is.null(problem)) {
        shiny::showNotification(problem, type = "warning")
        return()
      }
      set_model(.pex_copy_strategy(m, from, name))
      push_grid("strategies")
      push_grid("observed")
      push_grid("budget")
      push_grid("price_changes")
      push_grid("budget_scenarios")
      push_grid("budget_prevalent")
      push_grid("calibration_targets")
      update_strategy_inputs()
      shiny::updateTextInput(session, "copy_name", value = "")
    })

    # Base case. A cohort model runs after every change. A simulation, which
    # takes seconds, runs only when asked: by Run simulation, or by an
    # analysis or a download that needs it; in the web version, only once its
    # engine is installed (D181). Its run is kept in sim_res() with the inputs it depends on
    # (.pex_des_run_inputs()) and the seconds it took; while they stay the
    # same, the results are made from the same patients again when the
    # threshold, the currency or the comparator changes, and undo back to
    # them brings them back. `ran` says whether the run is of the current
    # model, `stale` whether there is only an older one.
    base_run <- shiny::reactive({
      # Strategies left out of the analyses are left out here too (item 126).
      m <- tryCatch(.pex_without_excluded(model(), "Strategies"), error = identity)
      if (inherits(m, "error")) {
        log <- .pex_new_log()
        log$add("error", "Strategies", "Left out of the analyses",
                sub("^Strategies\\(\\): ", "", conditionMessage(m)))
        return(list(checks = .pex_log_df(log), results = NULL))
      }
      if (m$type != "des") {
        # Run only by the button Run, for large models (item 197).
        if (isTRUE(input$run_on_demand)) {
          r <- cohort_res()
          if (is.null(r) || !identical(r$model, m)) {
            return(list(checks = .pex_check_structure(m), results = NULL, on_demand = TRUE,
                        stale = !is.null(r)))
          }
          chk <- r$chk
        } else {
          chk <- .pex_check_and_run(m)
        }
        ok <- !any(chk$checks$severity == "error")
        return(list(checks = chk$checks,
                    results = if (ok) .pex_make_results(m, chk$out, chk$checks)))
      }
      checks <- .pex_check_structure(m)
      r <- sim_res()
      ran <- !is.null(r) && identical(r$inputs, .pex_des_run_inputs(m))
      if (ran) checks <- .pex_join_checks(checks, r$run_checks)
      ok <- ran && !is.null(r$out) && !any(checks$severity == "error")
      list(checks = checks, results = if (ok) .pex_make_results(m, r$out, checks),
           ran = ran, stale = !is.null(r) && !ran)
    })
    shiny::observeEvent(input$run_cohort, {
      m <- tryCatch(.pex_without_excluded(model(), "Strategies"), error = function(e) NULL)
      if (is.null(m) || identical(m$type, "des")) return()
      chk <- shiny::withProgress(.pex_check_and_run(m), message = "Running the model")
      cohort_res(list(model = m, chk = chk))
    })
    # Runs the simulation of the current model unless it has run. TRUE when
    # the base case has results.
    simulate <- function() {
      b <- shiny::isolate(base_run())
      if (!isTRUE(b$ran) && !any(b$checks$severity == "error")) {
        m <- .pex_without_excluded(shiny::isolate(model()), "Strategies")
        start <- proc.time()[["elapsed"]]
        chk <- shiny::withProgress(.pex_check_and_run(m), message = "Running the simulation")
        sim_res(list(inputs = .pex_des_run_inputs(m), out = chk$out,
                     run_checks = chk$run_checks, seconds = proc.time()[["elapsed"]] - start))
        b <- shiny::isolate(base_run())
      }
      !is.null(b$results)
    }
    is_des <- function() identical(shiny::isolate(model())$type, "des")
    has_errors <- function() any(shiny::isolate(base_run())$checks$severity == "error")
    cannot_simulate <- function() {
      shiny::showNotification("The simulation cannot run: fix the errors in Build > 8. Check.",
                              type = "error", duration = 8)
    }
    # The web version's simulation engine (D181): the site's, read once
    # pex-web.js has said where the site is (NULL: the site has none, and on
    # the desktop), and whether it is installed, which the first simulation
    # of a visit does.
    engine_info <- shiny::reactive(if (web) .pex_web_engine_info(input$pex_engine_repo))
    engine_loaded <- shiny::reactiveVal(!web || isTRUE(getOption("pexeasy.web_engine")))
    # TRUE when a simulation can run in this R: on the desktop, or in the web
    # version once the engine is installed, which this does if the site has
    # one, saying how much it downloads.
    engine_ready <- function() {
      if (shiny::isolate(engine_loaded())) return(TRUE)
      info <- shiny::isolate(engine_info())
      if (is.null(info)) return(FALSE)
      failed <- shiny::withProgress(
        .pex_web_engine_install(info),
        message = paste0("Downloading the simulation engine (about ", info$size,
                         "), once per visit"))
      if (!is.null(failed)) {
        shiny::showNotification(failed, type = "error", duration = 10)
        return(FALSE)
      }
      engine_loaded(TRUE)
      TRUE
    }
    # Whether a simulation can run now. If not, it says why: the model's
    # errors, or, in the web version without its engine, how to run the
    # simulation in R on the user's computer (D146).
    can_simulate <- function() {
      if (has_errors()) {
        cannot_simulate()
        return(FALSE)
      }
      if (!engine_ready()) {
        shiny::showModal(.pex_run_elsewhere_dialog(file_stub()))
        return(FALSE)
      }
      TRUE
    }
    # What the web version writes in place of a simulation's results until
    # its engine is installed; NULL elsewhere, and for a model with errors,
    # which says so itself.
    web_note <- function() {
      if (is_des() && !has_errors() && !shiny::isolate(engine_loaded())) {
        .pex_web_sim_note(shiny::isolate(engine_info()))
      }
    }
    # On the website, a base case of more than five times
    # .pex_web_trial_patients first runs that many, timed, and asks before a
    # run estimated to take longer than .pex_long_run_seconds, offering R on
    # the user's computer, which runs it faster (D182). `then` runs it.
    pending_run <- shiny::reactiveVal(NULL)
    web_trial <- function(then) {
      m <- shiny::isolate(model())
      n <- m$settings$patients
      if (!web || isTRUE(shiny::isolate(base_run())$ran) ||
          n <= 5L * .pex_web_trial_patients) {
        return(then())
      }
      trial <- m
      trial$settings$patients <- .pex_web_trial_patients
      start <- proc.time()[["elapsed"]]
      shiny::withProgress(try(.pex_check_and_run(trial), silent = TRUE),
                          message = "Timing a short run of the simulation")
      seconds <- (proc.time()[["elapsed"]] - start) * n / .pex_web_trial_patients
      if (seconds <= .pex_long_run_seconds) return(then())
      pending_run(then)
      shiny::showModal(shiny::modalDialog(
        title = "This simulation may take a while",
        paste0("A short run of ", .pex_web_trial_patients, " patients says that its ",
               format(n, big.mark = ",", scientific = FALSE), " patients would take about ",
               .pex_duration(seconds), " in your browser, which waits until it ends. R on ",
               "your computer runs it faster. Fewer patients take less time."),
        footer = shiny::tagList(
          shiny::modalButton("Cancel"),
          shiny::actionButton("run_elsewhere", "Run it on your computer"),
          shiny::actionButton("confirm_run", "Run it here", class = "btn-primary"))))
    }
    shiny::observeEvent(input$confirm_run, {
      shiny::removeModal()
      run <- pending_run()
      pending_run(NULL)
      if (is.function(run)) run()
    })
    shiny::observeEvent(input$run_elsewhere, {
      pending_run(NULL)
      pending_analysis(NULL)
      shiny::showModal(.pex_run_elsewhere_dialog(file_stub(), paste(
        "This simulation would take a long time in your browser, and R on your computer",
        "runs it faster. Run it there in one of two ways.")))
    })
    shiny::observeEvent(input$run_sim, {
      if (!is_des() || !can_simulate()) return()
      already <- isTRUE(base_run()$ran)
      web_trial(function() {
        if (!simulate()) {
          cannot_simulate()
        } else if (already) {
          shiny::showNotification(paste("The results are up to date: the model has not",
                                        "changed since the simulation ran."), type = "message")
        }
      })
    })
    summary_run <- shiny::reactive({
      res <- base_run()$results
      if (is.null(res)) NULL else summary(res)
    })
    # The results of the base case, or the message that says why there are
    # none (worked out only then: the web version's reads the site's engine).
    need_results <- function() {
      b <- base_run()
      if (is.null(b$results)) {
        shiny::validate(if (any(b$checks$severity == "error")) {
          "The model has errors. Open Build > 8. Check to fix them."
        } else if (isTRUE(b$on_demand)) {
          paste0(if (isTRUE(b$stale)) "The model has changed since it ran. ",
                 "Press Run (in the Status panel) to see the results.")
        } else if (!engine_loaded()) {
          .pex_web_sim_note(engine_info())
        } else if (isTRUE(b$stale)) {
          paste("The model has changed since the simulation ran. Press Run simulation (in the",
                "Status panel) to update the results.")
        } else {
          "Press Run simulation (in the Status panel) to see the results."
        })
      }
      b$results
    }
    checklist <- shiny::reactive(pex_checklist(model(), base_run()$checks))
    task_class <- function(status) paste0("pex-task-", sub(" ", "", status, fixed = TRUE))

    output$status <- shiny::renderUI({
      b <- base_run()
      chk <- b$checks
      n_err <- sum(chk$severity == "error")
      n_warn <- sum(chk$severity == "warning")
      badge <- if (n_err > 0L) {
        shiny::div(class = "alert alert-danger py-2",
                   paste0(n_err, " error", if (n_err > 1L) "s", " to fix (see Build > 8. Check)"))
      } else if (is.null(b$results)) {
        # A simulation that has not run since the model changed, or one in
        # the web version before its engine is installed (D181).
        shiny::div(class = "alert alert-info py-2",
                   if (isTRUE(b$on_demand)) {
                     paste0(if (isTRUE(b$stale)) "The model has changed since it ran: ",
                            "press Run to see the results.")
                   } else if (!engine_loaded()) {
                     info <- engine_info()
                     if (is.null(info)) {
                       paste("In the web version, simulations run in R on your computer:",
                             "press Run simulation for the files and the steps.")
                     } else {
                       paste0("Press Run simulation to run the simulation in your browser (the ",
                              "first run of a visit downloads the simulation engine, about ",
                              info$size, ").")
                     }
                   } else if (isTRUE(b$stale)) {
                     paste("The model has changed since the simulation ran: press Run",
                           "simulation to update the results.")
                   } else {
                     "Press Run simulation to see the results."
                   },
                   if (n_warn > 0L) {
                     paste0(" ", n_warn, " warning", if (n_warn > 1L) "s",
                            " so far (see Build > 8. Check).")
                   })
      } else if (n_warn > 0L) {
        shiny::div(class = "alert alert-warning py-2",
                   paste0("Runs, with ", n_warn, " warning", if (n_warn > 1L) "s",
                          " (see Build > 8. Check)"))
      } else {
        shiny::div(class = "alert alert-success py-2", "No problems found")
      }
      # The tasks left, but the errors and warnings of step 8, which the badge counts.
      cl <- checklist()
      left <- which(cl$status != "done" & cl$step != "Build > 8. Check")
      next_steps <- if (length(left) > 0L) {
        shiny::tagList(
          shiny::p(class = "small text-muted mb-1", "Next steps"),
          shiny::tags$ul(class = "pex-next-steps", lapply(left, function(k) {
            shiny::tags$li(class = task_class(cl$status[k]),
                           shiny::tags$span(class = "pex-check-tag",
                                            if (cl$status[k] == "to do") "To do" else "Check"),
                           cl$item[k],
                           shiny::tags$span(class = "text-muted", paste0("(", cl$step[k], ")")))
          })))
      }
      used <- .pex_expert_options_used(full_model(), isTRUE(input$evppi_se))
      expert <- if (length(used) > 0L) {
        shiny::div(class = "pex-guided small",
                   paste0("This model uses options of the expert view: ",
                          paste(used, collapse = "; "), ". They work as in the expert view; ",
                          "switch views at the top of the page to see them."))
      }
      if (is.null(b$results)) return(shiny::tagList(badge, expert, next_steps))
      sm <- summary_run()
      cur <- model()$settings$currency
      s <- sm$results
      qaly <- .pex_fmt_small(s$qaly)
      tab <- shiny::tags$table(
        class = "table table-sm pex-status-table",
        shiny::tags$thead(shiny::tags$tr(shiny::tags$th("Strategy"),
                                         shiny::tags$th("Cost"), shiny::tags$th("QALYs"))),
        shiny::tags$tbody(lapply(seq_len(nrow(s)), function(k) {
          shiny::tags$tr(shiny::tags$td(s$strategy[k]),
                         shiny::tags$td(.pex_fmt(s$cost[k], .pex_cost_digits(s$cost))),
                         shiny::tags$td(qaly[k]))
        })))
      p <- sm$pairwise
      lines <- lapply(seq_len(nrow(p)), function(k) {
        val <- if (!is.na(p$icer[k])) {
          paste0("ICER ", .pex_money(p$icer[k], cur), " per QALY")
        } else {
          sub(" \\(.*", "", p$quadrant[k])
        }
        shiny::tags$li(shiny::tags$strong(paste0(p$strategy[k], ":")), val)
      })
      patients <- if (identical(b$results$model$type, "des")) {
        shiny::p(class = "small text-muted mb-1",
                 paste0("Means over ", format(b$results$model$settings$patients,
                                              big.mark = ","), " simulated patients"))
      }
      shiny::tagList(badge, expert, next_steps,
                     shiny::p(class = "small text-muted mb-1", "Base case (discounted)"),
                     tab, patients,
                     if (length(lines)) shiny::p(class = "small text-muted mb-1",
                                                 paste("Compared with", sm$comparator)),
                     shiny::tags$ul(class = "pex-status-list", lines))
    })

    output$checks <- shiny::renderUI({
      chk <- base_run()$checks
      if (nrow(chk) == 0L) {
        return(shiny::div(class = "alert alert-success", "No problems found."))
      }
      item <- function(k) {
        shiny::tags$li(class = paste0("pex-check pex-check-", chk$severity[k]),
                       shiny::tags$span(class = "pex-check-tag",
                                        if (chk$severity[k] == "error") "Error" else "Warning"),
                       shiny::tags$span(class = "pex-check-section", chk$section[k]),
                       chk$message[k])
      }
      ord <- order(chk$severity != "error")
      shiny::tagList(
        shiny::tags$ul(class = "pex-checks", lapply(ord, item)),
        if (any(chk$severity == "warning")) shiny::p(class = "small text-muted", .pex_warnings_note)
      )
    })
    output$checklist <- shiny::renderUI({
      cl <- checklist()
      tag <- c("to do" = "To do", check = "Check", done = "Done")
      shiny::tags$ul(class = "pex-checks", lapply(seq_len(nrow(cl)), function(k) {
        shiny::tags$li(class = paste("pex-check", task_class(cl$status[k])),
                       shiny::tags$span(class = "pex-check-tag", tag[[cl$status[k]]]),
                       shiny::tags$span(class = "pex-check-section", cl$item[k]),
                       cl$message[k],
                       shiny::tags$span(class = "text-muted", paste0("(", cl$step[k], ")")))
      }))
    })

    # The black-box checks, kept with the version of the results they are of
    # (D224).
    verify_res <- shiny::reactiveVal(NULL)
    shiny::observeEvent(input$vf_run, {
      v <- results_version()
      r <- tryCatch({
        effects <- .pex_parse_effects(input$vf_effects)
        country <- input$vf_country
        age <- input$vf_age
        compare <- length(country) == 1L && nzchar(country) && isTRUE(is.finite(age))
        p <- fresh(psa_res())
        shiny::withProgress(
          pex_verify(full_model(), effects = effects, country = if (compare) country,
                     age = if (compare) age, male_share = input$vf_male %||% 0.5,
                     psa = if (!is.null(p) && is.null(p$scenario)) p),
          message = "Running the checks")
      }, error = function(e) {
        msg <- sub("^[a-z_]+\\(\\): ", "", conditionMessage(e))
        list(error = paste0(toupper(substr(msg, 1L, 1L)), substring(msg, 2L)))
      })
      verify_res(if (inherits(r, "pex_verify")) list(version = v, res = r) else
        list(version = v, error = r$error))
    })
    output$verify <- shiny::renderUI({
      v <- verify_res()
      if (is.null(v) || !isTRUE(v$version == results_version())) return(NULL)
      if (!is.null(v$error)) return(shiny::div(class = "alert alert-danger mt-2", v$error))
      x <- v$res
      cls <- c(pass = "done", check = "check", fail = "todo", "not run" = "check")
      shiny::tags$ul(class = "pex-checks mt-2", lapply(seq_len(nrow(x)), function(k) {
        shiny::tags$li(class = paste0("pex-check pex-task-", cls[[x$status[k]]]),
                       shiny::tags$span(class = "pex-check-tag",
                                        .pex_verify_status[[x$status[k]]]),
                       shiny::tags$span(class = "pex-check-section", x$check[k]),
                       x$message[k])
      }))
    })

    # Who gains and who loses (D229): run on demand, shown while the results
    # it was run on are current.
    dcea_res <- shiny::reactiveVal(NULL)
    shiny::observeEvent(input$dcea_run, {
      if (is_des() && !can_simulate()) return()
      v <- results_version()
      threshold <- input$dcea_threshold
      r <- tryCatch({
        groups <- .pex_dcea_read(input$dcea_groups)
        shiny::withProgress(
          pex_dcea(full_model(), groups, intervention = input$dcea_strategy,
                   patients = input$dcea_patients,
                   threshold = if (isTRUE(is.finite(threshold))) threshold,
                   aversion = input$dcea_aversion, kolm = input$dcea_kolm,
                   use_subgroups = isTRUE(input$dcea_subgroups)),
          message = "Sharing the net health benefit")
      }, error = function(e) {
        msg <- sub("^[a-z_]+\\(\\): ", "", conditionMessage(e))
        list(error = paste0(toupper(substr(msg, 1L, 1L)), substring(msg, 2L)))
      })
      dcea_res(list(version = v, res = r))
    })
    dcea_current <- function() {
      x <- fresh(dcea_res())
      if (inherits(x, "pex_dcea")) x
    }
    output$dcea_psa <- shiny::renderUI({
      x <- dcea_current()
      psa <- fresh(psa_res())
      if (is.null(x) || !inherits(psa, "pex_psa")) return(NULL)
      threshold <- input$dcea_threshold
      d <- tryCatch(pex_dcea_psa(psa, .pex_dcea_read(input$dcea_groups),
                                 intervention = input$dcea_strategy,
                                 patients = input$dcea_patients,
                                 threshold = if (isTRUE(is.finite(threshold))) threshold,
                                 aversion = input$dcea_aversion, kolm = input$dcea_kolm),
                    error = function(e) NULL)
      if (is.null(d)) return(NULL)
      shiny::tagList(
        shiny::h6(class = "mt-3", paste("Over the", nrow(d$samples), "PSA samples")),
        shiny::renderTable(data.frame(
          Quadrant = d$quadrants$quadrant,
          `Share of samples` = sprintf("%.1f%%", 100 * d$quadrants$share),
          check.names = FALSE), align = "lr"),
        shiny::renderTable(data.frame(
          Measure = c("Net health benefit (QALYs)", "Welfare, Atkinson (QALYs)",
                      "Welfare, Kolm (QALYs)", "Reduction in the slope index")[
                        match(d$summary$measure, c("net_health", "welfare_atkinson",
                                                   "welfare_kolm", "sii_reduction"))],
          Mean = .pex_report_num(d$summary$mean),
          `95% interval` = paste0(.pex_report_num(d$summary$lower), " to ",
                                  .pex_report_num(d$summary$upper)),
          check.names = FALSE), align = "lrr"))
    })
    output$dcea_text <- shiny::renderUI({
      x <- fresh(dcea_res())
      if (is.null(x)) return(NULL)
      if (!is.null(x$error)) return(shiny::div(class = "alert alert-danger mt-2", x$error))
      shiny::p(class = "mt-2", .pex_dcea_sentence(x, x$summary$strategy[1L]))
    })
    .pex_readout_plot(input, output, "dcea_plane", function() {
      x <- dcea_current()
      shiny::validate(shiny::need(!is.null(x), "Share the net health benefit to see the plane."))
      pex_plot_dcea(x)
    })
    output$dcea_table <- shiny::renderTable({
      x <- dcea_current()
      if (!is.null(x)) .pex_dcea_groups_table(x, x$summary$strategy[1L])
    }, align = "lrrrrrrr")
    output$dcea_inequality <- shiny::renderTable({
      x <- dcea_current()
      if (!is.null(x)) .pex_dcea_inequality_table(x, x$summary$strategy[1L])
    }, align = "lrrr")

    output$diagram <- shiny::renderUI({
      .pex_diagram_html(pex_diagram_svg(model(), input$tr_strategy, interactive = TRUE))
    })
    # The model drawn with the mouse (D312): pex-app.js sends the clicks on
    # the transitions' diagram. A click on an arrow opens its probability; a
    # click on a state, then on another, opens the arrow between them.
    dg_from <- shiny::reactiveVal(NULL)
    dg_edge <- shiny::reactiveVal(NULL)
    dg_error <- shiny::reactiveVal(NULL)
    output$dg_error <- shiny::renderUI({
      e <- dg_error()
      if (!is.null(e)) shiny::div(class = "text-danger", role = "alert", e)
    })
    show_from <- function(state) {
      dg_from(state)
      session$sendCustomMessage("pex-diagram-from", if (is.null(state)) "" else state)
    }
    edge_dialog <- function(from, to) {
      m <- model()
      s <- input$tr_strategy
      if (is.null(s) || !s %in% m$strategies$name) s <- m$strategies$name[1L]
      tr <- m$transitions
      k <- which(tr$strategy == s & tr$from == from & tr$to == to)
      dg_edge(list(from = from, to = to, strategy = s))
      dg_error(NULL)
      shiny::showModal(shiny::modalDialog(
        title = paste(from, "to", to),
        shiny::p("The probability of moving from ", shiny::strong(from), " to ",
                 shiny::strong(to), " in each cycle, in the strategy ", shiny::strong(s),
                 ": a number, a parameter, a formula, or C for what the other moves leave."),
        shiny::textInput("dg_expr", "Probability", if (length(k)) tr$expression[k[1L]] else "",
                         width = "100%"),
        shiny::checkboxInput("dg_all", "The same in every strategy", FALSE),
        shiny::uiOutput("dg_error"),
        footer = shiny::tagList(shiny::modalButton("Cancel"),
                                shiny::actionButton("dg_remove", "Remove the arrow"),
                                shiny::actionButton("dg_save", "Save", class = "btn-primary")),
        easyClose = TRUE))
    }
    shiny::observeEvent(input$diagram_click, {
      m <- model()
      if (!identical(m$type, "markov")) return()
      cl <- input$diagram_click
      if (identical(cl$kind, "edge") && isTRUE(all(c(cl$from, cl$to) %in% m$states$name))) {
        show_from(NULL)
        return(edge_dialog(cl$from, cl$to))
      }
      if (!identical(cl$kind, "state") || !isTRUE(cl$state %in% m$states$name)) {
        return(show_from(NULL))
      }
      from <- dg_from()
      if (is.null(from)) return(show_from(cl$state))
      show_from(NULL)
      if (!identical(from, cl$state)) edge_dialog(from, cl$state)
    })
    set_edge <- function(expr) {
      e <- dg_edge()
      if (is.null(e)) return()
      expr <- trimws(expr %||% "")
      if (!nzchar(expr)) expr <- "0"
      probe <- .pex_formula_probe(model(), expr)
      if (!isTRUE(probe$ok)) return(dg_error(probe$message))
      strategies <- if (isTRUE(input$dg_all)) model()$strategies$name else e$strategy
      m <- tryCatch(.pex_set_transition(model(), e$from, e$to, strategies, expr),
                    error = function(err) conditionMessage(err))
      if (is.character(m)) return(dg_error(m))
      shiny::removeModal()
      set_model(m)
    }
    shiny::observeEvent(input$dg_save, set_edge(input$dg_expr))
    shiny::observeEvent(input$dg_remove, set_edge("0"))
    shiny::observeEvent(input$dg_add_state, {
      dg_error(NULL)
      shiny::showModal(shiny::modalDialog(
        title = "Add a state",
        shiny::textInput("dg_state_name", "Name of the state", "", width = "100%"),
        shiny::checkboxInput("dg_state_dead", "It is death", FALSE),
        shiny::uiOutput("dg_error"),
        footer = shiny::tagList(shiny::modalButton("Cancel"),
                                shiny::actionButton("dg_state_add", "Add", class = "btn-primary"))))
    })
    shiny::observeEvent(input$dg_state_add, {
      name <- trimws(input$dg_state_name %||% "")
      if (!nzchar(name)) return(dg_error("Give the state a name."))
      m <- tryCatch(.pex_add_state(model(), name, input$dg_state_dead),
                    error = function(err) conditionMessage(err))
      if (is.character(m)) return(dg_error(m))
      shiny::removeModal()
      set_model(m)
    })
    output$tree_diagram <- shiny::renderUI({
      .pex_diagram_html(pex_diagram_svg(model(), input$tree_strategy,
                                        values = isTRUE(input$tree_values),
                                        collapse = input$tree_collapse,
                                        reduce = isTRUE(input$tree_reduce),
                                        labels = input$tree_labels %||% "name"))
    })
    # The watch window (item 198): the chosen parameters' and calculations'
    # base values, and each strategy's cost and QALYs.
    shiny::observe({
      m <- model()
      ids <- c(m$parameters$name, m$calculations$name)
      shiny::updateSelectizeInput(session, "watch_items", choices = ids,
                                  selected = intersect(shiny::isolate(input$watch_items), ids))
    })
    output$watch_table <- shiny::renderTable({
      m <- model()
      items <- input$watch_items
      env <- if (length(items)) tryCatch(.pex_base_env(m), error = function(e) NULL)
      rows <- lapply(items, function(nm) {
        v <- if (is.null(env)) NULL else get0(nm, envir = env, inherits = FALSE)
        data.frame(Watch = nm, Value = if (is.numeric(v) && length(v)) {
          format(signif(v[1L], 5), big.mark = ",")
        } else "-")
      })
      res <- base_run()$results
      if (!is.null(res)) {
        sm <- res$summary
        rows <- c(rows, list(data.frame(
          Watch = c(paste("Cost,", sm$strategy), paste("QALYs,", sm$strategy)),
          Value = c(.pex_fmt_cost(sm$cost), .pex_fmt(sm$qaly, 3)))))
      }
      if (length(rows) == 0L) return(NULL)
      do.call(rbind, rows)
    }, spacing = "xs", width = "100%")
    # The cohort over the cycles (items 196, 200).
    shiny::observe({
      res <- base_run()$results
      if (is.null(res) || is.null(res$trace)) return()
      n <- nrow(res$trace[[1L]]) - 1L
      shiny::updateSliderInput(session, "anim_cycle", max = max(1L, n),
                               value = min(shiny::isolate(input$anim_cycle) %||% 0, n))
    })
    step_anim <- function(by) {
      res <- shiny::isolate(base_run()$results)
      if (is.null(res) || is.null(res$trace)) return()
      n <- nrow(res$trace[[1L]]) - 1L
      v <- (shiny::isolate(input$anim_cycle) %||% 0) + by
      shiny::updateSliderInput(session, "anim_cycle", value = max(0, min(n, v)))
    }
    shiny::observeEvent(input$anim_prev, step_anim(-1))
    shiny::observeEvent(input$anim_next, step_anim(1))
    # A simulation's patients over time on boxes of its states (item 240): the
    # slider runs over the times of the state trace.
    shiny::observe({
      res <- tryCatch(base_run()$results, error = function(e) NULL)
      tr <- res$state_trace
      if (is.null(tr)) return()
      n <- length(tr$time)
      shiny::updateSliderInput(session, "sim_anim_time", max = max(2L, n),
                               value = min(shiny::isolate(input$sim_anim_time) %||% 1, n))
    })
    step_sim_anim <- function(by) {
      tr <- shiny::isolate(base_run()$results)$state_trace
      if (is.null(tr)) return()
      v <- (shiny::isolate(input$sim_anim_time) %||% 1) + by
      shiny::updateSliderInput(session, "sim_anim_time", value = max(1, min(length(tr$time), v)))
    }
    shiny::observeEvent(input$sim_anim_prev, step_sim_anim(-1))
    shiny::observeEvent(input$sim_anim_next, step_sim_anim(1))
    output$sim_anim_diagram <- shiny::renderUI({
      res <- need_results()
      tr <- res$state_trace
      shiny::validate(shiny::need(!is.null(tr), "The trace of the health states is needed."))
      st <- input$res_state_trace_strategy
      shiny::validate(shiny::need(!is.null(st) && st %in% names(tr$shares), "Choose a strategy."))
      k <- min(length(tr$time), max(1L, round(input$sim_anim_time %||% 1)))
      sh <- tr$shares[[st]][k, ]
      .pex_diagram_html(.pex_state_shares_svg(sh / max(sum(sh), 1e-12), tr$time[k], st))
    })
    output$anim_diagram <- shiny::renderUI({
      res <- need_results()
      st <- input$anim_strategy
      shiny::validate(shiny::need(!is.null(st) && st %in% names(res$trace), "Choose a strategy."))
      tr <- res$trace[[st]]
      k <- min(nrow(tr), max(1L, round(input$anim_cycle %||% 0) + 1L))
      .pex_diagram_html(pex_diagram_svg(res$model, st, shares = tr[k, ] / sum(tr[k, ])))
    })
    # The chart builder (item 201): the table chosen, its columns offered.
    cb_data <- shiny::reactive({
      src <- input$cb_source %||% "cycles"
      if (identical(src, "psa")) {
        p <- psa_res()
        shiny::validate(shiny::need(!is.null(p), "Run the PSA first (Sensitivity > PSA)."))
        return(pex_chart_data(p$res, "psa"))
      }
      tryCatch(pex_chart_data(need_results(), src), error = function(e) {
        shiny::validate(sub("^pex_chart_data\\(\\): ", "", conditionMessage(e)))
      })
    })
    shiny::observe({
      d <- cb_data()
      num <- names(d)[vapply(d, is.numeric, TRUE)]
      all <- names(d)
      keep <- function(id, choices, default) {
        cur <- shiny::isolate(input[[id]])
        shiny::updateSelectInput(session, id, choices = choices,
                                 selected = if (isTRUE(cur %in% choices)) cur else default)
      }
      keep("cb_x", all, intersect(c("time", "cycle", "strategy", all[1L]), all)[1L])
      keep("cb_y", num, setdiff(num, c("time", "cycle", "sample"))[1L] %||% num[1L])
      keep("cb_group", c("(none)" = "", setdiff(all, num)),
           if ("strategy" %in% all) "strategy" else "")
    })
    .pex_readout_plot(input, output, "cb_plot", function() {
      d <- cb_data()
      shiny::validate(shiny::need(isTRUE(input$cb_x %in% names(d)) &&
                                    isTRUE(input$cb_y %in% names(d)), "Choose the columns."))
      g <- input$cb_group
      tryCatch(pex_chart(d, input$cb_x, input$cb_y,
                         group = if (isTRUE(nzchar(g)) && g %in% names(d)) g,
                         type = input$cb_type %||% "line"),
               error = function(e) shiny::validate(sub("^pex_chart\\(\\): ", "",
                                                       conditionMessage(e))))
    })
    # Text with the results (item 202).
    tpl_filled <- shiny::reactive({
      txt <- input$tpl_text %||% ""
      if (!nzchar(trimws(txt))) return(NULL)
      res <- base_run()$results
      if (is.null(res)) return(NULL)
      pex_fill_template(txt, res)
    })
    output$tpl_out <- shiny::renderUI({
      out <- tpl_filled()
      if (is.null(out)) return(NULL)
      unknown <- attr(out, "unknown")
      shiny::tagList(shiny::pre(class = "pex-template-out", as.character(out)),
                     if (length(unknown)) {
                       shiny::p(class = "text-warning small",
                                paste("Not filled:", paste(unknown, collapse = ", ")))
                     })
    })
    output$dl_tpl <- shiny::downloadHandler(
      filename = function() "pexeasy-text.md",
      content = function(file) {
        out <- tpl_filled()
        writeLines(enc2utf8(if (is.null(out)) "" else as.character(out)), file, useBytes = TRUE)
      })
    # Results for combinations of inputs (item 203).
    shiny::observe({
      ids <- model()$parameters$name
      shiny::updateSelectizeInput(session, "pc_params", choices = ids,
                                  selected = intersect(shiny::isolate(input$pc_params), ids))
    })
    output$dl_precomputed <- shiny::downloadHandler(
      filename = function() "pexeasy-precomputed.html",
      content = function(file) {
        params <- input$pc_params
        parts <- trimws(strsplit(input$pc_values %||% "", ";", fixed = TRUE)[[1L]])
        vals <- lapply(parts, function(x) .pex_as_number(trimws(strsplit(x, ",")[[1L]])))
        ok <- length(params) > 0L && length(vals) == length(params) &&
          all(vapply(vals, \(v) length(v) > 0L && all(is.finite(v)), TRUE))
        if (!ok) {
          writeLines(paste("Choose the parameters and give numbers for each, separated by",
                           "commas, and the parameters' values separated by ';'."), file)
          return()
        }
        names(vals) <- params
        msg <- tryCatch({
          pex_precompute(model(), vals, file = file)
          NULL
        }, error = function(e) conditionMessage(e))
        if (!is.null(msg)) writeLines(msg, file)
      })
    # A patient's events one at a time (item 200): Inf shows them all.
    follow_step <- shiny::reactiveVal(Inf)
    follow_n <- shiny::reactiveVal(0L)
    shiny::observeEvent(list(input$res_follow_patient, input$res_hist_strategy), {
      follow_step(Inf)
    }, ignoreInit = TRUE)
    shiny::observeEvent(input$res_follow_prev, {
      follow_step(max(1L, min(follow_step(), follow_n()) - 1L))
    })
    shiny::observeEvent(input$res_follow_next, {
      s <- follow_step()
      follow_step(if (is.infinite(s)) 1L else min(follow_n(), s + 1L))
    })
    shiny::observeEvent(input$res_follow_all, follow_step(Inf))
    # The base case run in steps (items 254, 258, 260): the run changes as it
    # runs, so a count of its changes makes its outputs show it again.
    step_run <- shiny::reactiveVal(NULL)
    step_tick <- shiny::reactiveVal(0L)
    step_show <- function(run) {
      step_run(run)
      step_tick(shiny::isolate(step_tick()) + 1L)
      m <- run$model
      shiny::updateSelectInput(session, "step_input",
                               choices = c(m$parameters$name, m$items$name))
    }
    step_do <- function(f) {
      run <- step_run()
      if (is.null(run)) {
        shiny::showNotification("Start the run first.", type = "warning")
        return(invisible(NULL))
      }
      out <- tryCatch(withCallingHandlers(f(run), warning = function(w) {
        shiny::showNotification(conditionMessage(w), type = "warning", duration = 10)
        invokeRestart("muffleWarning")
      }), error = function(e) conditionMessage(e))
      if (is.character(out)) shiny::showNotification(out, type = "error", duration = 10)
      step_tick(shiny::isolate(step_tick()) + 1L)
      invisible(out)
    }
    shiny::observeEvent(input$step_start, {
      m <- model()
      n <- input$step_patients
      run <- tryCatch(pex_simulation_start(m, clock = input$step_clock %||% "model",
                                           patients = if (isTRUE(is.finite(n))) round(n)),
                      error = function(e) conditionMessage(e))
      if (is.character(run)) {
        shiny::showNotification(sub("^pex_simulation_start\\(\\): ", "", run), type = "error",
                                duration = 10)
        return()
      }
      step_show(run)
    })
    shiny::observeEvent(input$step_1, step_do(\(r) pex_simulation_step(r, events = 1)))
    shiny::observeEvent(input$step_10, step_do(\(r) pex_simulation_step(r, events = 10)))
    shiny::observeEvent(input$step_100, step_do(\(r) pex_simulation_step(r, events = 100)))
    shiny::observeEvent(input$step_to_go, step_do(function(r) {
      to <- input$step_to
      if (!isTRUE(is.finite(to))) stop("Give a time (one clock) or a patient.", call. = FALSE)
      if (r$shared) pex_simulation_step(r, until = to) else pex_simulation_step(r, patient = to)
    }))
    shiny::observeEvent(input$step_end, step_do(pex_simulation_finish))
    shiny::observeEvent(input$step_change, step_do(function(r) {
      pex_simulation_change(r, input$step_input %||% "", input$step_value %||% "")
    }))
    shiny::observeEvent(input$step_keep, {
      run <- step_run()
      if (is.null(run) || nrow(run$changes) == 0L) {
        shiny::showNotification("The run has no changes to keep.", type = "warning")
        return()
      }
      m <- model()
      if (!identical(m$type, "des")) return()
      m$timed_changes <- rbind(m$timed_changes, run$changes)
      set_model(m)
      shiny::showNotification(paste0("The run's changes are now the model's changes at set ",
                                     "times; run the model to see them in every strategy."),
                              type = "message")
    })
    output$step_save <- shiny::downloadHandler(
      filename = function() "simulation-run.json",
      content = function(file) {
        run <- step_run()
        msg <- if (is.null(run)) "Start the run first." else tryCatch({
          pex_simulation_save(run, file)
          NULL
        }, error = function(e) conditionMessage(e))
        if (!is.null(msg)) writeLines(msg, file)
      })
    shiny::observeEvent(input$step_load, {
      f <- input$step_load
      run <- tryCatch(pex_simulation_load(f$datapath), error = function(e) conditionMessage(e))
      if (is.character(run)) {
        shiny::showNotification(sub("^pex_simulation_load\\(\\): ", "", run), type = "error",
                                duration = 10)
        return()
      }
      step_show(run)
      shiny::showNotification(paste0("Loaded a run of the model ", .pex_q(run$model$name), "."),
                              type = "message")
    })
    step_state <- shiny::reactive({
      step_tick()
      run <- step_run()
      if (is.null(run)) return(NULL)
      p <- input$step_patient
      tryCatch(pex_simulation_state(run, if (run$shared && isTRUE(is.finite(p))) round(p),
                                    n = 10), error = function(e) conditionMessage(e))
    })
    output$step_status <- shiny::renderUI({
      st <- step_state()
      if (is.null(st)) return(shiny::p(class = "text-muted", "Not started."))
      if (is.character(st)) return(shiny::p(class = "text-danger", st))
      s <- st$status
      run <- shiny::isolate(step_run())
      where <- if (s$finished) {
        "Finished."
      } else if (is.na(s$strategy) || is.na(s$time)) {
        "Between strategies."
      } else {
        paste0("Strategy ", s$strategy, " (", s$strategy_number, " of ", s$strategies,
               "), time ", format(s$time, digits = 5), ".")
      }
      res <- if (s$finished && !is.null(run$results)) {
        sm <- run$results$summary
        paste0(" Results: ", paste0(sm$strategy, " cost ", .pex_fmt_cost(sm$cost), ", QALYs ",
                                    .pex_fmt_small(sm$qaly), collapse = "; "), ".")
      }
      shiny::p(paste0(where, " ", s$events, " events run",
                      if (!is.na(s$patient)) paste0("; patient ", s$patient, " of ", s$patients),
                      ".", if (!is.na(s$error)) paste0(" Stopped by an error", s$error), res))
    })
    output$step_next <- shiny::renderTable({
      st <- step_state()
      if (is.list(st) && nrow(st$next_events) > 0L) {
        stats::setNames(st$next_events, c("Patient", "Next event", "Time"))
      }
    }, digits = 4)
    output$step_values <- shiny::renderTable({
      st <- step_state()
      if (is.list(st) && !is.null(st$patient)) {
        stats::setNames(as.data.frame(st$patient), c("Value", "Now"))
      }
    })
    output$step_resources <- shiny::renderTable({
      st <- step_state()
      r <- if (is.list(st)) st$resources
      if (is.null(r)) return(NULL)
      if (all(is.na(r$value))) r$value <- NULL
      stats::setNames(r, c("Resource", "Units", "In use", "Waiting", "Value")[seq_along(r)])
    })
    output$step_changes <- shiny::renderTable({
      st <- step_state()
      if (is.list(st) && nrow(st$changes) > 0L) {
        stats::setNames(st$changes, c("From time", "Changed", "To"))
      }
    }, digits = 4)
    # The nodes with branches can be collapsed (item 186).
    shiny::observe({
      m <- model()
      if (!identical(m$type, "decision_tree")) return()
      inner <- unique(m$nodes$parent[nzchar(m$nodes$parent)])
      shiny::updateSelectizeInput(session, "tree_collapse", choices = inner,
                                  selected = intersect(shiny::isolate(input$tree_collapse),
                                                       inner))
    })
    # Decision rules over the paths (item 184).
    dr_res <- shiny::eventReactive(input$dr_run, {
      tol <- input$dr_tolerance
      tryCatch(pex_decision_rules(model(), input$dr_outcome,
                                  risk_tolerance = if (isTRUE(tol > 0)) tol),
               error = function(e) conditionMessage(e))
    })
    output$dr_table <- shiny::renderTable({
      r <- dr_res()
      if (is.character(r)) return(NULL)
      names(r) <- c("Strategy", "Expected", "Worst", "Best", "Largest regret",
                    if (ncol(r) > 5L) "Certainty equivalent")
      r
    }, digits = 4)
    output$dr_text <- shiny::renderText({
      r <- dr_res()
      if (is.character(r)) return(r)
      ch <- attr(r, "choice")
      rule <- c(expected = "the expected value", maximin = "the best worst case (maximin)",
                maximax = "the best best case (maximax)",
                minimax_regret = "the smallest largest regret (minimax regret)",
                certainty_equivalent = "the certainty equivalent")
      paste(paste0(rule[names(ch)], " chooses ", ch), collapse = "; ")
    })
    output$np_diagram <- shiny::renderUI({
      .pex_diagram_html(pex_diagram_svg(model(), input$np_strategy))
    })
    output$event_diagram <- shiny::renderUI({
      .pex_diagram_html(pex_diagram_svg(model(), input$rx_strategy,
                                        rules = isTRUE(input$rx_rules)))
    })
    output$event_table <- shiny::renderTable({
      m <- model()
      shiny::validate(shiny::need(m$type == "des", "Only simulations have events."))
      .pex_event_summary(m, input$rx_strategy)
    }, align = "l")
    .pex_readout_plot(input, output, "cv_plot", \() pex_plot_survival(need_results()))

    # Results tab
    output$res_text <- shiny::renderUI({
      need_results()
      shiny::tagList(lapply(summary_run()$interpretation, shiny::p))
    })
    # A tree discounts nothing, so it has no columns without discounting.
    tree_shown <- shiny::reactive(identical(model()$type, "decision_tree"))
    output$res_summary <- shiny::renderTable({
      s <- need_results()$summary
      out <- data.frame(Strategy = s$strategy, Cost = .pex_fmt_cost(s$cost),
                        QALYs = .pex_fmt_small(s$qaly), `Life years` = .pex_fmt_small(s$ly),
                        `Cost (undiscounted)` = .pex_fmt_cost(s$cost_undisc),
                        `QALYs (undiscounted)` = .pex_fmt_small(s$qaly_undisc),
                        check.names = FALSE)
      if (tree_shown()) out[1:4] else out
    }, align = \() if (tree_shown()) "lrrr" else "lrrrrr")
    # Outcomes counted in their own units (D255): the cost-consequence table
    # and each outcome's incremental analysis.
    output$res_outcomes <- shiny::renderUI({
      res <- need_results()
      html <- .pex_report_outcomes(res)
      if (is.null(html)) {
        if (res$model$type == "des") {
          return(shiny::p(class = "text-muted",
                          "Compare outcomes such as events in their own units: give an outcome",
                          "of kind Other a Better (fewer or more) in the outcomes table, and",
                          "here are each strategy's count and the cost of each one avoided or",
                          "gained."))
        }
        return(shiny::p(class = "text-muted",
                        "Count outcomes such as strokes, hospital stays or cases detected in",
                        "Build > 7. Costs (Outcomes counted in their own units): here",
                        "each strategy's count and the cost of each one avoided or gained."))
      }
      shiny::HTML(paste(html[-1L], collapse = "\n"))
    })
    # The risk of the number needed to treat (D263): the dead states, another
    # state, or an outcome counted in its own units; a tree has only outcomes.
    shiny::observe({
      res <- need_results()
      m <- res$model
      tree <- m$type == "decision_tree"
      st <- if (tree) character(0) else m$states$name
      dead <- if (tree) character(0) else st[m$states$dead]
      outs <- res$natural_outcomes$outcome %||% character(0)
      choices <- c(if (length(dead)) stats::setNames("dead", "Dying (the dead states)"),
                   stats::setNames(paste0("state:", st), paste("Being in", st)),
                   stats::setNames(paste0("outcome:", unique(outs)), unique(outs)))
      shiny::updateSelectInput(session, "nnt_what", choices = choices,
                               selected = shiny::isolate(input$nnt_what) %||% choices[1L])
    })
    shiny::observe({
      cats <- model()$cost_categories$name
      shiny::updateSelectInput(session, "roi_invest", choices = cats,
                               selected = intersect(shiny::isolate(input$roi_invest), cats))
    })
    ms_res <- shiny::reactiveVal(NULL)
    shiny::observeEvent(input$ms_run, {
      n <- input$ms_n
      seed <- input$ms_seed
      r <- tryCatch(
        shiny::withProgress(
          pex_microsim(full_model(), n = if (isTRUE(is.finite(n))) round(n) else 1000L,
                       seed = if (isTRUE(is.finite(seed))) round(seed) else 1L),
          message = "Running person by person"),
        error = function(e) sub("^pex_microsim\\(\\): ", "", conditionMessage(e)))
      ms_res(list(version = results_version(), res = r))
    })
    output$res_microsim <- shiny::renderUI({
      x <- fresh(ms_res())
      if (is.null(x)) return(NULL)
      if (is.character(x)) return(shiny::p(class = "text-danger", x))
      s <- x$summary
      cur <- x$model$settings$currency
      shiny::renderTable(data.frame(
        Strategy = s$strategy, Cost = paste0(.pex_money(s$cost, cur), " (SE ",
                                             .pex_money(s$cost_se, cur), ")"),
        QALYs = paste0(.pex_report_num(s$qaly), " (SE ", .pex_report_num(s$qaly_se), ")"),
        `Life years` = .pex_report_num(s$ly), check.names = FALSE), align = "lrrr")
    })
    output$res_ecea <- shiny::renderUI({
      res <- need_results()
      lines <- trimws(strsplit(input$ec_groups %||% "", "\n")[[1L]])
      parts <- lapply(strsplit(lines[nzchar(lines)], ";", fixed = TRUE), trimws)
      if (length(parts) == 0L || length(res$model$strategies$name) < 2L) {
        return(shiny::p(class = "text-muted", "Give the income groups (two or more strategies)."))
      }
      col_num <- \(i) suppressWarnings(as.numeric(vapply(parts, \(p) p[i] %||% "", "")))
      if (any(lengths(parts) != 5L) || anyNA(c(col_num(2), col_num(3), col_num(4), col_num(5)))) {
        return(shiny::p(class = "text-danger",
                        "Write each line as name; patients; income; share now; share after."))
      }
      g <- data.frame(group = vapply(parts, `[`, "", 1L), patients = col_num(2), income = col_num(3),
                      oop_comparator = col_num(4), oop_strategy = col_num(5))
      sd <- input$ec_sd
      th <- input$ec_threshold
      tab <- tryCatch(pex_ecea(res, g, threshold = if (is.numeric(th) && is.finite(th)) th else 0.1,
                               income_sd = if (is.numeric(sd) && is.finite(sd)) sd),
                      error = function(e) sub("^pex_ecea\\(\\): ", "", conditionMessage(e)))
      if (is.character(tab)) return(shiny::p(class = "text-danger", tab))
      cur <- res$model$settings$currency
      st <- attr(tab, "strategies")
      shiny::tagList(
        shiny::p(paste0(st[["strategy"]], " against ", st[["comparator"]], ".")),
        shiny::renderTable(data.frame(
          Group = tab$group, Patients = format(round(tab$patients), big.mark = ","),
          `QALYs gained` = .pex_report_num(tab$qalys_gained),
          `Out of pocket averted` = .pex_money(tab$oop_averted, cur),
          `Catastrophic now` = formatC(tab$catastrophic_comparator, format = "f", digits = 1),
          `Catastrophic after` = formatC(tab$catastrophic_strategy, format = "f", digits = 1),
          `Cases averted` = formatC(tab$catastrophic_averted, format = "f", digits = 1),
          check.names = FALSE), align = "lrrrrrr"))
    })
    output$res_roi <- shiny::renderUI({
      res <- need_results()
      inv <- input$roi_invest
      if (length(inv) == 0L || length(res$model$strategies$name) < 2L) {
        return(shiny::p(class = "text-muted",
                        "Choose the cost categories of the programme (two or more strategies)."))
      }
      v <- input$roi_value
      tab <- tryCatch(pex_cost_benefit(res, inv, if (is.numeric(v) && is.finite(v)) v else 0),
                      error = function(e) conditionMessage(e))
      if (is.character(tab)) return(shiny::p(class = "text-danger", tab))
      cur <- res$model$settings$currency
      money <- \(x) .pex_money(x, cur)
      ratio <- \(x) ifelse(is.na(x), "", formatC(x, format = "f", digits = 2))
      shiny::renderTable(data.frame(
        Strategy = tab$strategy, `Against` = tab$compared_to, Investment = money(tab$investment),
        Savings = money(tab$savings), `Health in money` = money(tab$health_value),
        `Net benefit` = money(tab$net_benefit), `Benefit-cost ratio` = ratio(tab$bcr),
        `Return` = ratio(tab$roi),
        `Payback (years)` = ifelse(is.na(tab$payback_year), "never",
                                   format(tab$payback_year, trim = TRUE)),
        check.names = FALSE), align = "llrrrrrrr")
    })
    output$res_perspectives <- shiny::renderUI({
      r <- base_run()$results
      if (is.null(r) || length(.pex_societal_costs(r$model)) == 0L) return(NULL)
      tab <- pex_perspectives(r)
      cur <- r$model$settings$currency
      bslib::card(bslib::card_header("Costs from the payer's and society's perspectives"),
                  shiny::renderTable(data.frame(
                    Strategy = tab$strategy, `Payer's costs` = .pex_fmt_cost(tab$cost_payer),
                    `Society's costs` = .pex_fmt_cost(tab$cost_societal),
                    `ICER (payer)` = ifelse(is.na(tab$icer_payer), "",
                                            .pex_money(tab$icer_payer, cur)),
                    `ICER (society)` = ifelse(is.na(tab$icer_societal), "",
                                              .pex_money(tab$icer_societal, cur)),
                    check.names = FALSE), align = "lrrrr"))
    })
    output$res_nnt <- shiny::renderUI({
      res <- need_results()
      what <- input$nnt_what %||% ""
      if (!nzchar(what) || length(res$model$strategies$name) < 2L) {
        return(shiny::p(class = "text-muted", "Compares two or more strategies."))
      }
      parts <- trimws(strsplit(input$nnt_years %||% "", ",", fixed = TRUE)[[1L]])
      years <- if (all(!nzchar(parts))) NULL else .pex_as_number(parts[nzchar(parts)])
      args <- list(res, years = years)
      if (startsWith(what, "state:")) args$states <- sub("^state:", "", what)
      if (startsWith(what, "outcome:")) args <- list(res, outcome = sub("^outcome:", "", what))
      tab <- tryCatch(do.call(pex_nnt, args),
                      error = function(e) sub("^pex_nnt\\(\\): ", "", conditionMessage(e)))
      if (is.character(tab)) return(shiny::p(class = "text-danger", tab))
      shiny::HTML(.pex_html_table(.pex_nnt_table(tab), "lrrrrr",
                                  caption = paste("Against", .pex_comparator(res$model))))
    })
    # The value of implementation (D266): the PSA's means and EVPI once a PSA
    # has run, else the base case. NULL without shares; a message when they
    # cannot be read.
    implementation <- shiny::reactive({
      res <- need_results()
      pairs <- trimws(strsplit(input$vi_shares %||% "", ",", fixed = TRUE)[[1L]])
      pairs <- pairs[nzchar(pairs)]
      if (length(pairs) == 0L) return(NULL)
      kv <- strsplit(pairs, "=", fixed = TRUE)
      if (any(lengths(kv) != 2L)) return("Write the shares as name = share.")
      shares <- stats::setNames(.pex_as_number(trimws(vapply(kv, `[`, "", 2L))),
                                trimws(vapply(kv, `[`, "", 1L)))
      p <- fresh(psa_res())
      x <- if (inherits(p, "pex_psa")) p else res
      pop <- input$vi_population
      tryCatch(pex_implementation(x, shares, population = if (is.numeric(pop) &&
                                                              is.finite(pop)) pop else 1),
               error = function(e) sub("^pex_implementation\\(\\): ", "", conditionMessage(e)))
    })
    output$vi_result <- shiny::renderUI({
      v <- implementation()
      if (is.null(v)) {
        return(shiny::p(class = "text-muted", "Enter the shares of the strategies in use now."))
      }
      if (is.character(v)) return(shiny::p(class = "text-danger", v))
      whole <- \(z) ifelse(is.na(z), "", format(round(z), big.mark = ",", trim = TRUE))
      shiny::HTML(.pex_html_table(
        data.frame(`Per QALY` = whole(v$wtp), `Best on average` = v$optimal,
                   `Its share now` = paste0(round(100 * v$share_optimal, 1), "%"),
                   `Value of perfect implementation` = whole(v$implementation),
                   `Value of perfect information` = whole(v$evpi), check.names = FALSE),
        "rlrrr"))
    })
    # Headroom (D265): best values written as "name = value" pairs; the result
    # goes with the model's results version, for the report (fresh()).
    hr_res <- shiny::reactiveVal(NULL)
    shiny::observeEvent(input$hr_run, {
      pairs <- trimws(strsplit(input$hr_best %||% "", ",", fixed = TRUE)[[1L]])
      pairs <- pairs[nzchar(pairs)]
      best <- NULL
      value <- NULL
      if (length(pairs)) {
        kv <- strsplit(pairs, "=", fixed = TRUE)
        if (any(lengths(kv) != 2L)) {
          value <- "Write the best values as name = value, separated by commas."
        } else {
          best <- stats::setNames(.pex_as_number(trimws(vapply(kv, `[`, "", 2L))),
                                  trimws(vapply(kv, `[`, "", 1L)))
        }
      }
      if (is.null(value)) {
        parts <- trimws(strsplit(input$hr_wtp %||% "", ",", fixed = TRUE)[[1L]])
        wtp <- if (all(!nzchar(parts))) NULL else .pex_as_number(parts[nzchar(parts)])
        value <- tryCatch(pex_headroom(model(), input$hr_param, best = best, wtp = wtp),
                          error = function(e) sub("^pex_headroom\\(\\): ", "",
                                                  conditionMessage(e)))
      }
      hr_res(list(version = results_version(), res = value))
    })
    output$hr_result <- shiny::renderUI({
      h <- hr_res()$res
      if (is.null(h)) return(NULL)
      if (is.character(h)) return(shiny::p(class = "text-danger", h))
      sig6 <- \(v) ifelse(is.na(v), "", format(signif(v, 6), big.mark = ",", scientific = FALSE,
                                           trim = TRUE))
      shiny::HTML(.pex_html_table(
        data.frame(`Per QALY` = sig6(h$wtp), `Value-based price` = sig6(h$value_based_price),
                   Headroom = sig6(h$headroom), `QALYs gained` = sig6(h$qaly_gain),
                   `QALYs gained at best` = sig6(h$qaly_gain_best), check.names = FALSE),
        "rrrrr"))
    })
    risk_profile <- shiny::reactive({
      res <- need_results()
      shiny::validate(shiny::need(!is.null(res$paths), "Only decision trees have paths."))
      out <- tryCatch(pex_risk_profile(model(), input$res_risk_outcome %||% "qaly"),
                      error = function(e) conditionMessage(e))
      shiny::validate(shiny::need(!is.character(out), sub("^pex_risk_profile\\(\\): ", "",
                                                          out)))
      out
    })
    .pex_readout_plot(input, output, "res_risk", function() plot(risk_profile()))
    output$res_risk_summary <- shiny::renderTable({
      s <- attr(risk_profile(), "summary")
      data.frame(Strategy = s$strategy, Mean = signif(s$mean, 6),
                 `Standard deviation` = signif(s$sd, 6), Lowest = signif(s$min, 6),
                 Highest = signif(s$max, 6), check.names = FALSE)
    }, align = "lrrrr")
    output$res_paths <- shiny::renderTable({
      res <- need_results()
      shiny::validate(shiny::need(!is.null(res$paths), "Only decision trees have paths."))
      .pex_paths_table(res, input$res_paths_strategy)
    }, align = "lrrrr")
    output$res_incremental <- shiny::renderTable({
      need_results()
      i <- summary_run()$incremental
      data.frame(Strategy = i$strategy, Status = i$status,
                 `Compared with` = ifelse(is.na(i$compared_to), "", i$compared_to),
                 `Inc. cost` = .pex_fmt_cost(i$inc_cost),
                 `Inc. QALYs` = .pex_fmt_small(i$inc_effect),
                 ICER = .pex_fmt(i$icer, 0), check.names = FALSE)
    }, align = "lllrrr", caption = "Efficiency frontier (all strategies)",
    caption.placement = "top")
    output$res_pairwise <- shiny::renderTable({
      need_results()
      sm <- summary_run()
      p <- sm$pairwise
      shiny::validate(shiny::need(nrow(p) > 0L, "Add a second strategy to compare."))
      data.frame(Strategy = p$strategy, `Inc. cost` = .pex_fmt_cost(p$inc_cost),
                 `Inc. QALYs` = .pex_fmt_small(p$inc_effect), ICER = .pex_fmt(p$icer, 0),
                 `Net monetary benefit` = .pex_fmt(p$inmb, 0), check.names = FALSE)
    }, align = "lrrrr", caption = "Compared with the comparator", caption.placement = "top")
    .pex_readout_plot(input, output, "res_frontier", function() {
      res <- need_results()
      shiny::validate(shiny::need(nrow(res$summary) > 1L, "Add a second strategy to compare."))
      pex_plot_frontier(res)
    })
    .pex_readout_plot(input, output, "res_trace", function() {
      res <- need_results()
      st <- input$res_trace_strategy
      shiny::validate(shiny::need(!is.null(st) && st %in% names(res$trace), "Choose a strategy."))
      pex_plot_trace(res, st)
    })
    .pex_readout_plot(input, output, "res_state_trace", function() {
      res <- need_results()
      shiny::validate(shiny::need(
        !is.null(res$state_trace),
        paste("Choose the item that holds each patient's health state in Build > 2. Settings",
              "(Simulation), then run the simulation again. If it is chosen, Build > 8. Check",
              "says why there is no trace of the health states.")))
      st <- input$res_state_trace_strategy
      shiny::validate(shiny::need(!is.null(st) && st %in% names(res$state_trace$shares),
                                  "Choose a strategy."))
      pex_plot_trace(res, st)
    })
    .pex_readout_plot(input, output, "res_survival", \() pex_plot_survival(need_results()))
    # A simulation's table has no share at the end (D168).
    survival_table <- shiny::reactive(.pex_survival_table(pex_survival_summary(need_results())))
    output$res_survival_table <- shiny::renderTable(
      survival_table(), align = \() paste0("ll", strrep("r", ncol(survival_table()) - 2L)))
    output$res_observed <- shiny::renderTable({
      cmp <- pex_compare_observed(need_results())
      if (nrow(cmp) > 0L) .pex_observed_table(cmp)
    }, align = "llrrrr")

    # Calibration (D101). The base case is compared with the targets that can
    # be used. A calibration stays current while the model differs from the
    # one it ran on at most in the calibrated values and in what changes no
    # result, and while its targets and parameters to calibrate are as they
    # were.
    targets_cmp <- shiny::reactive({
      cmp <- pex_compare_targets(need_results())
      if (nrow(cmp) > 0L) cmp
    })
    targets_table <- shiny::reactive({
      cmp <- targets_cmp()
      if (!is.null(cmp)) .pex_targets_table(cmp)
    })
    output$res_targets <- shiny::renderTable(targets_table(), align = function() {
      tab <- tryCatch(targets_table(), error = \(e) NULL)
      if (is.null(tab)) "l" else paste0("ll", strrep("r", ncol(tab) - 2L))
    })
    output$res_targets_sum <- shiny::renderUI({
      cmp <- targets_cmp()
      if (!is.null(cmp)) shiny::p(.pex_targets_sum(cmp))
    })
    # Whether the calibration ran on this version of the model (D101).
    cal_current <- shiny::reactive({
      r <- cal_res()
      !is.null(r) && .pex_calibration_matches(r$res, model())
    })
    output$cal_can_use <- function(...) {
      isTRUE(cal_current()) && !.pex_uses_calibration(cal_res()$res, model())
    }
    shiny::outputOptions(output, "cal_can_use", suspendWhenHidden = FALSE)
    # A Bayesian calibration's priors and posteriors (D207).
    output$cal_is_bayesian <- function(...) {
      isTRUE(cal_current()) && isTRUE(cal_res()$res$method %in% .pex_bayes_methods)
    }
    shiny::outputOptions(output, "cal_is_bayesian", suspendWhenHidden = FALSE)
    .pex_readout_plot(input, output, "res_cal_posteriors", function() {
      shiny::req(isTRUE(cal_current()))
      pex_plot_calibration(cal_res()$res, show = "parameters")
    })
    .pex_readout_plot(input, output, "res_cal_plot", function() {
      r <- cal_res()
      if (isTRUE(cal_current())) return(pex_plot_calibration(r$res))
      shiny::validate(shiny::need(!is.null(targets_cmp()), paste(
        "Enter calibration targets that the model can be compared with to see its shares",
        "over time.")))
      pex_plot_calibration(need_results())
    })
    shiny::observeEvent(input$run_cal, {
      m <- model()
      method <- input$cal_method
      if (length(method) != 1L || identical(method, "auto")) method <- NULL
      control <- list()
      if (isTRUE(method %in% .pex_bayes_methods)) {
        n <- input$cal_n_sim
        if (!(is.numeric(n) && length(n) == 1L && is.finite(n) && n >= 1 && n <= 1e6 &&
              n == round(n))) {
          shiny::showNotification(paste("The number of prior samples must be a whole number",
                                        "from 1 to 1,000,000."), type = "error")
          return()
        }
        control <- list(n_sim = n)
      }
      # The warnings of pex_calibrate() come back in its result.
      out <- tryCatch(
        withCallingHandlers(
          shiny::withProgress(pex_calibrate(m, method = method, control = control),
                              message = "Calibrating"),
          warning = function(w) {
            if (startsWith(conditionMessage(w), "pex_calibrate(): ")) {
              invokeRestart("muffleWarning")
            }
          }),
        error = function(e) {
          msg <- sub("^pex_calibrate\\(\\): ", "", conditionMessage(e))
          shiny::showNotification(paste0(toupper(substr(msg, 1L, 1L)), substring(msg, 2L)),
                                  type = "error", duration = 15)
          NULL
        })
      if (!is.null(out)) cal_res(list(res = out))
    })
    output$cal_text <- shiny::renderUI({
      r <- cal_res()
      if (is.null(r)) return(NULL)
      current <- isTRUE(cal_current())
      warnings <- r$res$warnings
      shiny::tagList(
        if (!current) {
          shiny::div(class = "alert alert-warning py-2", paste(
            "The model has changed since this calibration was run. Run it again to update",
            "it."))
        },
        shiny::p(.pex_calibration_sentence(r$res)),
        if (length(warnings) > 0L) {
          shiny::div(class = "alert alert-warning py-2", shiny::tags$ul(
            class = "mb-0", lapply(warnings, function(w) {
              shiny::tags$li(paste0(toupper(substr(w, 1L, 1L)), substring(w, 2L)))
            })))
        },
        if (current && .pex_uses_calibration(r$res, model())) {
          shiny::p(.pex_calibration_use_sentence(r$res, model()))
        } else if (current && isTRUE(r$res$method %in% .pex_bayes_methods)) {
          shiny::p(class = "text-muted", paste(
            "Using the calibrated values also puts the posterior samples into the model as a",
            "set of samples, from which the PSA draws the calibrated parameters together."))
        })
    })
    cal_tables <- shiny::reactive({
      r <- cal_res()
      if (!is.null(r)) .pex_calibration_tables(r$res)
    })
    cal_table_output <- function(table) {
      shiny::renderTable(cal_tables()[[table]], align = function() {
        tab <- cal_tables()[[table]]
        if (is.null(tab)) "l" else .pex_calibration_align(tab, table)
      })
    }
    output$res_cal_parameters <- cal_table_output("parameters")
    output$res_cal_targets <- cal_table_output("targets")
    output$res_cal_searches <- cal_table_output("searches")
    # The calibrated values become the base case in one step, with a Bayesian
    # calibration's posterior as a set of samples (D205); the calibration
    # stays current.
    shiny::observeEvent(input$cal_use, {
      if (!isTRUE(cal_current())) return()
      cal <- cal_res()$res
      set_model(.pex_use_calibration(cal, model()))
      push_grid("parameters")
      if (isTRUE(cal$method %in% .pex_bayes_methods)) push_grid("correlations")
    })
    res_horizon <- shiny::reactive(pex_horizon(need_results()))
    .pex_readout_plot(input, output, "res_horizon", function() {
      pex_plot_horizon(res_horizon(), input$res_horizon_outcome %||% "inmb",
                       currency = model()$settings$currency)
    })
    output$res_horizon_note <- shiny::renderUI({
      h <- res_horizon()
      if (length(attr(h, "strategies")) < 2L) return(NULL)
      shiny::p(.pex_horizon_sentence(h, model()$settings$currency))
    })
    # The category boxes show only when there is a choice. An output function
    # takes `...`, as Shiny passes it `name` and `shinysession`.
    output$budget_several_categories <- function(...) length(.pex_cost_names(model())) > 1L
    shiny::outputOptions(output, "budget_several_categories", suspendWhenHidden = FALSE)
    budget_run <- shiny::reactive({
      res <- need_results()
      shiny::validate(shiny::need(nrow(res$model$budget) > 0L, paste(
        "Enter the number of people who start each strategy in each year to see the",
        "budget impact.")))
      all_categories <- .pex_cost_names(res$model)
      cats <- .pex_budget_choice(analysis()$budget_categories, all_categories)
      shiny::validate(shiny::need(length(cats) > 0L || length(all_categories) == 0L,
                                  "Tick at least one cost category."))
      tryCatch(pex_budget_impact(res, categories = if (length(cats) > 0L) cats),
               error = function(e) {
                 msg <- sub("^pex_budget_impact\\(\\): ", "", conditionMessage(e))
                 shiny::validate(paste0(toupper(substr(msg, 1L, 1L)), substring(msg, 2L)))
               })
    })
    output$res_budget <- shiny::renderTable(.pex_budget_table(budget_run()), align = "rrrrr")
    output$res_budget_displaced <- shiny::renderUI({
      b <- budget_run()
      k <- input$bi_k
      d <- tryCatch(pex_health_displaced(b, if (is.numeric(k) && is.finite(k)) k),
                    error = function(e) sub("^pex_health_displaced\\(\\): ", "",
                                            conditionMessage(e)))
      if (is.character(d)) return(shiny::p(class = "text-muted", d))
      shiny::tagList(shiny::p(.pex_displaced_text(d, attr(b, "currency"))),
                     shiny::HTML(.pex_html_table(.pex_displaced_table(d), "rrrrr")))
    })
    .pex_readout_plot(input, output, "res_budget_plot", \() pex_plot_budget_impact(budget_run()))
    output$res_budget_strategy <- shiny::renderTable(.pex_budget_strategy_table(budget_run()),
                                                     align = "rlrrrr")
    output$res_budget_outcomes <- shiny::renderTable(.pex_budget_outcomes_table(budget_run()),
                                                     align = "rrrrrrr")
    budget_table_scenarios <- shiny::reactive({
      bia <- budget_run()
      shiny::validate(shiny::need(!is.null(bia$scenarios), paste(
        "Give a scenario's rows above to see its budget impact.")))
      bia$scenarios
    })
    output$res_budget_scenarios <- shiny::renderTable(
      .pex_budget_scenarios_table(budget_table_scenarios()),
      align = \() paste0("l", strrep("r", 2L + max(budget_table_scenarios()$years$year))))
    output$res_budget_scenarios_notes <- shiny::renderUI({
      notes <- .pex_budget_scenarios_notes(budget_table_scenarios())
      if (length(notes) > 0L) shiny::p(class = "text-muted", paste(notes, collapse = " "))
    })
    .pex_readout_plot(
      input, output, "res_budget_scenarios_plot",
      \() pex_plot_budget_impact(budget_table_scenarios()),
      height = function() {
        runs <- 1L + length(unique(model()$budget_scenarios$scenario))
        round(96 * min(8, 1.6 + 0.45 * runs))
      })
    output$res_budget_prevalent <- shiny::renderTable({
      bia <- budget_run()
      shiny::validate(shiny::need(!is.null(bia$prevalent), paste(
        "Give the people already in a state at the start to see the part of each year's costs",
        "that is theirs.")))
      .pex_budget_prevalent_table(bia)
    }, align = "rrrr")
    # The severity of the condition (D223).
    severity_run <- shiny::reactive({
      res <- need_results()
      g <- analysis()$general_qalys
      shiny::validate(shiny::need(is.finite(g) && g > 0, paste(
        "Give the expected QALYs of the general population of the same age and sex to see",
        "the QALY shortfall and the weight.")))
      rule <- input$sev_rule %||% "nice"
      suppressWarnings(pex_severity(res, general_qalys = g,
                                    weights = if (rule == "nice") NULL else rule))
    })
    output$res_severity <- shiny::renderTable(.pex_severity_table(severity_run()), align = "lr")
    output$res_severity_comparison <- shiny::renderTable({
      sev <- severity_run()
      shiny::validate(shiny::need(nrow(sev$comparison) > 0L,
                                  "Add a strategy to compare with current care."))
      .pex_severity_comparison_table(sev)
    }, align = "lrrrrrr")
    sev_error <- shiny::reactiveVal(NULL)
    output$sev_error <- shiny::renderUI({
      if (!is.null(sev_error())) shiny::div(class = "alert alert-danger py-2", sev_error())
    })
    shiny::observeEvent(input$sev_compute, {
      s <- model()$settings
      g <- tryCatch({
        if (!nzchar(input$sev_country)) stop("Choose a country.", call. = FALSE)
        pex_general_qalys(input$sev_country, input$sev_age,
                          if (identical(input$sev_norms, "own")) {
                            .pex_parse_utilities(input$sev_utility)
                          } else {
                            input$sev_norms
                          },
                          male_share = input$sev_male, discount = s$discount_effects,
                          timing = s$discount_timing)
      }, error = function(e) {
        msg <- sub("^pex_general_qalys\\(\\): ", "", conditionMessage(e))
        sev_error(paste0(toupper(substr(msg, 1L, 1L)), substring(msg, 2L)))
        NULL
      })
      if (is.null(g)) return()
      sev_error(NULL)
      g <- signif(g, 10)
      store_analysis("general_qalys", g)
      expect_echo("sev_general", g)
      shiny::updateNumericInput(session, "sev_general", value = g)
    })
    output$res_budget_states <- shiny::renderTable({
      bia <- budget_run()
      shiny::validate(shiny::need(!is.null(bia$states), paste(
        "The people in each state are given for Markov and partitioned survival models, whose",
        "cohort moves between the states.")))
      .pex_budget_states_table(bia)
    }, align = "rlrrr")
    # The budget table filled from the eligible people and market shares
    # (D206), each box a number for every year or one for each year.
    shiny::observeEvent(input$budget_shares, {
      strategies <- model()$strategies$name
      row <- function(i) {
        shiny::tags$tr(
          shiny::tags$td(strategies[i]),
          shiny::tags$td(shiny::textInput(paste0("bs_current_", i), NULL, width = "100%")),
          shiny::tags$td(shiny::textInput(paste0("bs_new_", i), NULL, width = "100%")))
      }
      shiny::showModal(shiny::modalDialog(
        title = "Fill the budget table from market shares",
        shiny::p(paste(
          "Give the people eligible to start a strategy in each year, counting people already",
          "treated in year 1, and each strategy's share of them without the new technology",
          "(current mix) and with it (new mix). A box takes one number for every year, or one",
          "for each year separated by spaces, such as 10 20 30 for years 1 to 3. Each year's",
          "shares add up to 100% in each mix, and a blank share is 0. The rows replace the",
          "budget table, or, with a scenario's name, that scenario's rows.")),
        shiny::textInput("bs_scenario", "Scenario of the budget table (blank: the table itself)",
                         width = "100%"),
        shiny::textInput("bs_eligible", "People eligible each year", width = "100%"),
        # The eligible people from a funnel (D268).
        shiny::div(class = "pex-inline",
                   shiny::textInput("bs_pop", "Or from a population", width = "9rem"),
                   shiny::textInput("bs_frac", "times fractions (%, such as 1 60 80)",
                                    width = "13rem"),
                   shiny::textInput("bs_growth", "growing (% a year)", "0", width = "9rem"),
                   shiny::textInput("bs_years", "for years", "5", width = "6rem"),
                   shiny::actionButton("bs_fill_eligible", "Fill", class = "mt-4")),
        shiny::tags$table(
          class = "table table-sm",
          shiny::tags$thead(shiny::tags$tr(shiny::tags$th("Strategy"),
                                           shiny::tags$th("Current mix (%)"),
                                           shiny::tags$th("New mix (%)"))),
          shiny::tags$tbody(lapply(seq_along(strategies), row))),
        # The new mix from the new technology's uptake (D268).
        shiny::div(class = "pex-inline",
                   shiny::selectInput("bs_up_strategy", "Or the new mix: the uptake of",
                                      strategies, width = "12rem"),
                   shiny::textInput("bs_up_peak", "peak (%)", width = "6rem"),
                   shiny::textInput("bs_up_years", "after years", width = "6rem"),
                   shiny::selectInput("bs_up_shape", "shape",
                                      c("S-shaped" = "s", "Straight line" = "linear",
                                        "At the peak at once" = "constant"), width = "10rem"),
                   shiny::actionButton("bs_fill_uptake", "Fill", class = "mt-4")),
        footer = shiny::tagList(shiny::modalButton("Cancel"),
                                shiny::actionButton("bs_fill", "Fill the table",
                                                    class = "btn-primary")),
        easyClose = TRUE))
    })
    # The funnel and the uptake fill the dialogue's boxes (D268).
    shiny::observeEvent(input$bs_fill_eligible, {
      num <- \(id) .pex_number_list(input[[id]])
      e <- tryCatch(pex_eligible(num("bs_pop"), num("bs_frac") / 100, years = num("bs_years"),
                                 growth = (num("bs_growth") %||% 0) / 100),
                    error = function(e) sub("^pex_eligible\\(\\): ", "", conditionMessage(e)))
      if (is.character(e)) return(shiny::showNotification(e, type = "warning"))
      shiny::updateTextInput(session, "bs_eligible", value = paste(round(e), collapse = " "))
    })
    shiny::observeEvent(input$bs_fill_uptake, {
      strategies <- model()$strategies$name
      years <- max(1L, length(.pex_number_list(input$bs_eligible)),
                   .pex_number_list(input$bs_years) %||% 1L)
      peak <- .pex_number_list(input$bs_up_peak)
      ttp <- .pex_number_list(input$bs_up_years) %||% years
      u <- tryCatch(pex_uptake(years, peak / 100, ttp, input$bs_up_shape),
                    error = function(e) sub("^pex_uptake\\(\\): ", "", conditionMessage(e)))
      if (is.character(u)) return(shiny::showNotification(u, type = "warning"))
      cur <- vapply(seq_along(strategies), function(i) {
        v <- .pex_number_list(input[[paste0("bs_current_", i)]])
        if (length(v) == 0L) rep(0, years) else rep_len(v, years)
      }, numeric(years))
      cur <- matrix(cur, nrow = years)
      j <- match(input$bs_up_strategy, strategies)
      new <- cur * (1 - u)
      new[, j] <- new[, j] + 100 * u
      for (i in seq_along(strategies)) {
        shiny::updateTextInput(session, paste0("bs_new_", i),
                               value = paste(signif(new[, i], 6), collapse = " "))
      }
    })
    shiny::observeEvent(input$bs_fill, {
      m <- model()
      strategies <- m$strategies$name
      eligible <- .pex_number_list(input$bs_eligible)
      shares <- lapply(c(current = "bs_current_", new = "bs_new_"), function(prefix) {
        lapply(seq_along(strategies), \(i) .pex_number_list(input[[paste0(prefix, i)]]))
      })
      typed <- c(list(eligible), unlist(shares, recursive = FALSE))
      Y <- max(lengths(typed))
      problem <- if (length(eligible) == 0L) {
        "Give the people eligible to start a strategy in each year."
      } else if (anyNA(unlist(typed))) {
        paste("Write each number in decimal notation without thousands separators, and",
              "separate the years' numbers with spaces.")
      } else if (any(!lengths(typed) %in% c(0L, 1L, Y))) {
        paste0("Each box takes one number for every year or one for each of the ", Y,
               " years.")
      } else if (any(!is.finite(eligible)) || any(eligible < 0)) {
        "The people eligible must be numbers of people, 0 or more."
      } else if (any(unlist(shares) < 0 | unlist(shares) > 100)) {
        "The shares must be percentages from 0 to 100."
      }
      mixes <- lapply(shares, function(s) {
        x <- matrix(0, Y, length(strategies), dimnames = list(NULL, strategies))
        for (i in seq_along(s)) if (length(s[[i]]) > 0L) x[, i] <- rep_len(s[[i]], Y)
        x
      })
      if (is.null(problem)) {
        for (w in names(mixes)) {
          sums <- rowSums(mixes[[w]])
          bad <- which(abs(sums - 100) > 0.1)
          if (length(bad) > 0L) {
            problem <- paste0("The shares of the ", w, " mix add up to ",
                              format(sums[bad[1L]], digits = 4), "%",
                              if (Y > 1L) paste(" in year", bad[1L]), " rather than 100%.")
            break
          }
        }
      }
      scenario <- trimws(.pex_text(input$bs_scenario))
      scenario <- if (length(scenario) == 1L && nzchar(scenario)) scenario
      if (is.null(problem)) {
        res <- tryCatch(pex_set_budget(m, eligible, mixes$current / 100, mixes$new / 100,
                                       scenario = scenario),
                        error = \(e) e)
        if (inherits(res, "error")) {
          problem <- sub("^pex_set_budget\\(\\): ", "", conditionMessage(res))
        }
      }
      if (!is.null(problem)) {
        shiny::showNotification(problem, type = "warning")
        return()
      }
      set_model(res)
      push_grid(if (is.null(scenario)) "budget" else "budget_scenarios")
      shiny::removeModal()
    })
    output$res_budget_category <- shiny::renderTable(.pex_budget_category_table(budget_run()),
                                                     align = "rlrrr")
    # Simulated patients
    output$res_des_note <- shiny::renderUI({
      s <- need_results()$model$settings
      shiny::p(paste0(
        "Means over ", format(s$patients, big.mark = ","), " simulated patients, the same ",
        "patients in each strategy (seed ", s$simulation_seed, "); the simulation took ",
        format(round(sim_res()$seconds, 1), nsmall = 1), " seconds. Their Monte Carlo ",
        "standard errors shrink as patients are added: halving them takes four times as ",
        "many. Differences from the comparator are usually more precise than the totals, ",
        "as each patient goes through every strategy."))
    })
    output$res_des_mc <- shiny::renderTable({
      need_results()
      se <- summary_run()$mc_se
      digits <- c(cost = 0, qaly = 3, ly = 3)[se$measure]
      set <- ifelse(se$measure == "cost", NA, se$measure)
      fmt_measure <- \(x, extra = 0) .pex_fmt_rows(x, digits + extra, set)
      data.frame(Strategy = se$strategy,
                 Outcome = unname(c(cost = "Cost", qaly = "QALYs", ly = "Life years")[se$measure]),
                 Mean = fmt_measure(se$mean), `Standard error` = fmt_measure(se$se, 1),
                 `Difference from the comparator` = fmt_measure(se$difference),
                 `Its standard error` = fmt_measure(se$se_difference, 1), check.names = FALSE)
    }, align = "llrrrr", caption = "Monte Carlo standard errors (discounted)",
    caption.placement = "top")
    output$res_des_spread <- shiny::renderTable({
      sp <- pex_patient_spread(need_results())
      label <- c(cost = "Cost", qaly = "QALYs", ly = "Life years")
      fmt <- function(v, o) if (o == "cost") .pex_fmt_cost(v) else .pex_fmt(v, 3)
      data.frame(Strategy = ifelse(duplicated(sp$strategy), "", sp$strategy),
                 Outcome = unname(label[sp$outcome]),
                 Mean = mapply(fmt, sp$mean, sp$outcome),
                 `2.5%` = mapply(fmt, sp$p2.5, sp$outcome),
                 Median = mapply(fmt, sp$p50, sp$outcome),
                 `97.5%` = mapply(fmt, sp$p97.5, sp$outcome), check.names = FALSE)
    }, align = "llrrrr", caption = "The spread of each patient's outcomes (discounted)",
    caption.placement = "top")
    shiny::observe({
      shiny::updateSelectInput(session, "res_hist_strategy",
                               choices = model()$strategies$name)
    })
    .pex_readout_plot(input, output, "res_des_histories", function() {
      r <- need_results()
      shiny::validate(shiny::need(is.data.frame(r$histories), "Run the simulation."))
      pex_plot_histories(r, strategy = if (isTRUE(input$res_hist_strategy %in%
                                                   r$histories$strategy)) {
        input$res_hist_strategy
      }, n = 20)
    })
    output$res_des_resources <- shiny::renderTable({
      r <- need_results()$resources
      if (is.null(r)) return(NULL)
      .pex_res_table(r)
    }, align = paste0("ll", strrep("r", 9L)), caption = "Shared resources",
    caption.placement = "top")
    output$res_des_resources_note <- shiny::renderUI({
      if (is.null(need_results()$resources)) return(NULL)
      shiny::p(class = "text-muted", .pex_res_note)
    })
    output$res_follow <- shiny::renderTable({
      r <- need_results()
      shiny::validate(shiny::need(is.data.frame(r$histories), "Run the simulation."))
      st <- input$res_hist_strategy
      if (!isTRUE(st %in% r$model$strategies$name)) st <- NULL
      p <- input$res_follow_patient
      d <- tryCatch(pex_patient_history(r, st, if (isTRUE(is.finite(p))) round(p) else 1L),
                    error = function(e) conditionMessage(e))
      shiny::validate(shiny::need(!is.character(d), sub("^pex_patient_history\\(\\): ", "", d)))
      oc <- unique(r$outcomes[c("variable", "kind")])
      backward <- isTRUE(attr(d, "backward"))
      out <- data.frame(Event = d$event, Time = .pex_fmt(d$time, 2), check.names = FALSE)
      if (backward) out$`Previous event at` <- .pex_fmt(d$from, 2) else
        out$`Next event at` <- .pex_fmt(d$until, 2)
      out$`Life years` <- .pex_fmt(d$life_years, 3)
      for (v in intersect(oc$variable, names(d))) {
        out[[v]] <- if (oc$kind[oc$variable == v][1L] == "cost") .pex_fmt_cost(d[[v]]) else
          .pex_fmt(d[[v]], 3)
      }
      out$`Cost so far` <- .pex_fmt_cost(d$cost_so_far)
      out$`QALYs so far` <- .pex_fmt(d$qaly_so_far, 3)
      out$`Life years so far` <- .pex_fmt(d$ly_so_far, 3)
      follow_n(nrow(out))
      step <- follow_step()
      if (is.finite(step)) out <- out[seq_len(min(step, nrow(out))), , drop = FALSE]
      out
    }, caption = paste("One patient, step by step: discounted values over each row's time,",
                       "to the next event or, when outcomes accumulate backward, from the",
                       "previous one"),
    caption.placement = "top")
    output$res_des_events <- shiny::renderTable({
      ev <- need_results()$events
      tab <- data.frame(Event = unique(ev$event))
      for (s in unique(ev$strategy)) tab[[s]] <- .pex_fmt(ev$per_patient[ev$strategy == s], 3)
      tab
    }, align = function() paste0("l", strrep("r", nrow(model()$strategies))),
    caption = "Events per patient",
    caption.placement = "top")
    output$res_des_outcomes <- shiny::renderTable({
      oc <- need_results()$outcomes
      digits <- ifelse(oc$kind == "cost", 0, 3)
      set <- ifelse(oc$kind == "cost", NA, oc$variable)
      fmt_rows <- \(x) .pex_fmt_rows(x, digits, set)
      data.frame(Strategy = oc$strategy, Item = oc$variable,
                 Kind = unname(c(cost = "Cost", qaly = "QALYs", other = "Other")[oc$kind]),
                 Counted = unname(c(ongoing = "Over time", instant = "At events",
                                    cycle = "Per cycle")[oc$accrual]),
                 Discounted = fmt_rows(oc$value), Undiscounted = fmt_rows(oc$value_undisc),
                 check.names = FALSE)
    }, align = "llllrr", caption = "Outcomes per patient", caption.placement = "top")
    output$res_bycat <- shiny::renderTable({
      b <- need_results()$costs_by_category
      data.frame(Strategy = b$strategy, Category = b$category, Cost = .pex_fmt_cost(b$cost),
                 `Cost (undiscounted)` = .pex_fmt_cost(b$cost_undisc), check.names = FALSE)
    }, align = "llrr")
    output$res_by_state <- shiny::renderTable({
      outcome <- input$res_state_outcome %||% "qaly"
      res <- need_results()
      shiny::validate(shiny::need(
        !is.null(res$by_state),
        paste("Choose the item that holds each patient's health state in Build > 2. Settings",
              "(Simulation), then run the simulation again. If it is chosen, Build > 8. Check",
              "says why there are no results by health state.")))
      tab <- pex_by_state(res, outcome, discounted = !isFALSE(input$res_state_discounted),
                          shares = isTRUE(input$res_state_shares))
      .pex_by_state_text(tab, outcome)
    }, align = function() {
      n <- nrow(model()$strategies)
      paste0("l", strrep("r", 2L * n - 1L + if (isTRUE(input$res_state_shares)) n - 1L else 0L))
    })
    output$res_cycles <- shiny::renderTable({
      res <- need_results()
      st <- input$res_cycles_strategy
      shiny::validate(shiny::need(!is.null(st) && st %in% names(res$trace), "Choose a strategy."))
      if (isTRUE(input$res_cycles_by_year)) {
        y <- pex_by_year(res)
        y <- y[y$strategy == st, , drop = FALSE]
        states <- colnames(res$trace[[st]])
        out <- data.frame(Year = y$year, Cost = .pex_fmt(y$cost, 2),
                          QALYs = .pex_fmt_small(y$qaly, 4),
                          `Discounted cost` = .pex_fmt(y$cost_disc, 2),
                          `Discounted QALYs` = .pex_fmt_small(y$qaly_disc, 4),
                          check.names = FALSE)
        # The date each year starts (item 221).
        if (!is.null(y$date)) out <- cbind(out[1L], `Starts on` = y$date, out[-1L])
        return(cbind(out, as.data.frame(lapply(y[states], function(v) .pex_fmt(v, 4)),
                                        check.names = FALSE)))
      }
      d <- res$cycles[[st]]
      tr <- res$trace[[st]][-1L, , drop = FALSE]
      out <- data.frame(Cycle = d$cycle, `Start (years)` = signif(d$time, 6),
                        Cost = .pex_fmt(d$cost, 2), QALYs = .pex_fmt_small(d$qaly, 4),
                        `Discounted cost` = .pex_fmt(d$cost_disc, 2),
                        `Discounted QALYs` = .pex_fmt_small(d$qaly_disc, 4), check.names = FALSE)
      cbind(out, as.data.frame(lapply(as.data.frame(tr), function(v) .pex_fmt(v, 4)),
                               check.names = FALSE))
    })
    # A simulation's years (D168), with its share in each health state at
    # the end of each year, or just before the last simulation ends (D177).
    output$res_years <- shiny::renderTable({
      res <- need_results()
      st <- input$res_years_strategy
      shiny::validate(shiny::need(!is.null(st) && st %in% names(res$cycles), "Choose a strategy."))
      d <- res$cycles[[st]]
      out <- data.frame(Year = d$cycle, `Start (years)` = d$time,
                        `Life years` = .pex_fmt_small(d$ly, 4), Cost = .pex_fmt(d$cost, 2),
                        QALYs = .pex_fmt_small(d$qaly, 4),
                        `Discounted cost` = .pex_fmt(d$cost_disc, 2),
                        `Discounted QALYs` = .pex_fmt_small(d$qaly_disc, 4), check.names = FALSE)
      # The date each year starts (item 221).
      start <- res$model$settings$start_date
      if (!is.null(start) && !is.na(start)) {
        out <- cbind(out[1:2], `Starts on` = .pex_date_at(start, d$time), out[-(1:2)])
      }
      tr <- res$state_trace
      if (is.null(tr)) return(out)
      at <- pmax(findInterval(d$cycle, tr$time), 1L)
      cbind(out, as.data.frame(lapply(as.data.frame(tr$shares[[st]][at, , drop = FALSE]),
                                      function(v) .pex_fmt(v, 4)), check.names = FALSE))
    })

    # DSA
    # A PSA made elsewhere has version NA: of no version of the model, it is
    # never stale nor current.
    stale_note <- function(res) {
      if (!is.null(res) && isTRUE(res$version != results_version())) {
        shiny::div(class = "alert alert-warning py-2",
                   "The model has changed since this analysis was run. Run it again to update it.")
      }
    }
    # An analysis of a simulation first runs the base case (on the website
    # after its timed short run, D182), which times a run, and asks before it
    # starts when its `runs` (runs of the simulation
    # other than the base case, which is kept) would take longer than
    # .pex_long_run_seconds; `size` is their mean number of patients over the
    # base case's; `about`: `runs` is an estimate. `run` runs the analysis.
    # The web version without its engine gives the files that run the
    # simulation on the user's computer instead (D146, D181).
    start_analysis <- function(runs, run, size = 1, cores = 1L, about = FALSE) {
      if (!is_des()) return(run())
      if (!can_simulate()) return()
      web_trial(\() ask_analysis(runs, run, size, cores, about))
    }
    ask_analysis <- function(runs, run, size, cores, about) {
      if (!simulate()) return(cannot_simulate())
      seconds <- runs * size * shiny::isolate(sim_res())$seconds / cores
      if (seconds <= .pex_long_run_seconds) return(run())
      pending_analysis(run)
      patients <- if (size != 1) {
        total <- round(runs * size * shiny::isolate(model())$settings$patients)
        paste0(", ", format(total, big.mark = ",", scientific = FALSE), " patients in all")
      }
      shiny::showModal(shiny::modalDialog(
        title = "This analysis may take a while",
        paste0("It runs the simulation ", if (about) "about ", format(runs, big.mark = ","),
               " times", patients,
               ", which would take about ", .pex_duration(seconds), " at the speed of the base ",
               "case", if (cores > 1L) paste0(" on ", cores, " cores"),
               ". The app waits until it ends. Fewer patients or samples take less time."),
        footer = shiny::tagList(
          shiny::modalButton("Cancel"),
          if (web) shiny::actionButton("run_elsewhere", "Run it on your computer"),
          shiny::actionButton("confirm_analysis", "Run it", class = "btn-primary"))))
    }
    shiny::observeEvent(input$confirm_analysis, {
      shiny::removeModal()
      run <- pending_analysis()
      pending_analysis(NULL)
      if (is.function(run)) run()
    })
    analysis_error <- function(e) {
      shiny::showNotification(conditionMessage(e), type = "error", duration = 10)
      NULL
    }
    # The Cores box of a simulation's PSA or repeated runs: 1 when there is
    # none (the web version), NULL after saying what is wrong with it.
    chosen_cores <- function(value) {
      if (is.null(value)) return(1L)
      most <- .pex_cores_available()
      if (!is.numeric(value) || !is.finite(value) || value < 1 || value > most ||
          value != round(value)) {
        shiny::showNotification(paste0("Choose a whole number of cores from 1 to ", most, "."),
                                type = "error")
        return(NULL)
      }
      as.integer(value)
    }
    shiny::observeEvent(input$run_dsa, {
      m <- model()
      p <- m$parameters
      text <- trimws(input$dsa_linked %||% "")
      linked <- if (nzchar(text)) {
        groups <- strsplit(strsplit(text, ";", fixed = TRUE)[[1L]], ",")
        lapply(groups, \(g) trimws(g[nzchar(trimws(g))]))
      }
      linked <- Filter(\(g) length(g) > 0L, linked %||% list())
      # Tables in a low and a high version (item 215): "name low high; ...".
      tab_text <- trimws(strsplit(trimws(input$dsa_tables %||% ""), ";", fixed = TRUE)[[1L]])
      tabs <- list()
      for (piece in tab_text[nzchar(tab_text)]) {
        w <- strsplit(piece, "[[:space:],]+")[[1L]]
        f <- suppressWarnings(as.numeric(w[-1L]))
        if (length(w) == 3L && all(is.finite(f))) {
          tabs[[w[1L]]] <- f
        } else {
          shiny::showNotification(paste0("Write each table as its name and two factors, such ",
                                         "as life_table 0.8 1.2: ", piece), type = "error")
          return(NULL)
        }
      }
      start_analysis(2L * sum(is.finite(p$dsa_low) & is.finite(p$dsa_high)), function() {
        out <- tryCatch(shiny::withProgress(pex_run_dsa(m, linked = if (length(linked)) linked,
                                                        tables = if (length(tabs)) tabs),
                                            message = "Running the DSA"),
                        error = analysis_error)
        if (!is.null(out)) dsa_res(list(res = out, version = results_version()))
      })
    })
    # The outcomes counted in their own units join the DSA's outcomes (L34),
    # as "inc_outcome:<name>" and "cost_per_outcome:<name>".
    shiny::observe({
      no <- model()$natural_outcomes
      base <- c("Incremental net monetary benefit" = "inmb", "ICER" = "icer",
                "Incremental cost" = "inc_cost", "Incremental QALYs" = "inc_qaly")
      extra <- if (!is.null(no) && nrow(no) > 0L && model()$type != "des") {
        per <- ifelse(no$better == "more", " gained", " avoided")
        c(stats::setNames(paste0("inc_outcome:", no$name), paste("Difference in", no$name)),
          stats::setNames(paste0("cost_per_outcome:", no$name),
                          paste0("Incremental cost per ", no$name, per)))
      }
      choices <- c(base, extra)
      now <- shiny::isolate(input$dsa_outcome)
      shiny::updateSelectInput(session, "dsa_outcome", choices = choices,
                               selected = if (isTRUE(now %in% choices)) now else "inmb")
    })
    dsa_tornado <- shiny::reactive({
      r <- dsa_res()
      shiny::validate(shiny::need(!is.null(r), "Press Run DSA."))
      iv <- input$dsa_intervention
      comp <- .pex_comparator(r$res$model)
      shiny::validate(shiny::need(!is.null(iv) && iv %in% r$res$model$strategies$name &&
                                    iv != comp, "Choose a strategy to compare with the comparator."))
      what <- strsplit(input$dsa_outcome %||% "inmb", ":", fixed = TRUE)[[1L]]
      shiny::validate(shiny::need(
        length(what) == 1L || what[2L] %in% colnames(r$res$outcomes),
        "Run the DSA again to see this outcome."))
      pex_tornado(r$res, iv, outcome = what[1L],
                  natural = if (length(what) > 1L) paste(what[-1L], collapse = ":"))
    })
    output$dsa_note <- shiny::renderUI(stale_note(dsa_res()))
    .pex_readout_plot(input, output, "dsa_plot", function() {
      pex_plot_tornado(dsa_tornado(), currency = dsa_res()$res$model$settings$currency)
    })
    output$dsa_table <- shiny::renderTable({
      t <- dsa_tornado()
      # Incremental QALYs take the decimals of the three results together (D120).
      d <- if (attr(t, "outcome") == "inc_qaly") {
        .pex_small_digits(c(t$low_result, t$high_result, t$base_result), 4)
      } else {
        0
      }
      data.frame(Parameter = t$parameter, Description = t$description,
                 Low = .pex_num_label(t$low_value, 4), High = .pex_num_label(t$high_value, 4),
                 `Result at low` = .pex_fmt(t$low_result, d),
                 `Result at high` = .pex_fmt(t$high_result, d),
                 `Base case` = .pex_fmt(t$base_result, d), check.names = FALSE)
    }, align = "llrrrrr")

    # Threshold: blank ends of the range take the parameter's DSA values.
    shiny::observeEvent(input$run_th, {
      m <- model()
      p <- m$parameters
      j <- if (length(input$th_parameter) == 1L) match(input$th_parameter, p$name) else NA
      iv <- input$th_intervention
      blank <- function(v) length(v) == 0L || is.na(v)
      range <- if (!is.na(j)) {
        c(if (blank(input$th_low)) p$dsa_low[j] else input$th_low,
          if (blank(input$th_high)) p$dsa_high[j] else input$th_high)
      }
      problem <- if (is.na(j)) {
        "Choose a parameter."
      } else if (length(iv) != 1L || !iv %in% setdiff(m$strategies$name, .pex_comparator(m))) {
        "Choose a strategy to compare with the comparator."
      } else if (anyNA(range)) {
        paste0("Give the lowest and highest values to search, or fill the DSA low and ",
               "high values of ", .pex_q(p$name[j]), " (Build > Parameters).")
      } else if (range[1L] >= range[2L]) {
        "The lowest value to search must be below the highest."
      }
      if (!is.null(problem)) {
        shiny::showNotification(problem, type = "error", duration = 10)
        return()
      }
      # A simulation runs at the n values, the base case twice and about 15
      # steps of the search.
      n <- 50L
      start_analysis(n + 17L, function() {
        out <- tryCatch(shiny::withProgress(pex_threshold(m, p$name[j], iv, range = range, n = n),
                                            message = "Finding the threshold"),
                        error = analysis_error)
        if (!is.null(out)) th_res(list(res = out, version = results_version()))
      }, about = TRUE)
    })
    # A simulation's runs all had the same patients (D169).
    same_patients <- function(res) {
      note <- .pex_same_patients_note(res)
      if (!is.null(note)) shiny::p(class = "text-muted small", note)
    }
    output$th_text <- shiny::renderUI({
      r <- th_res()
      if (!is.null(r)) {
        shiny::tagList(stale_note(r), shiny::p(.pex_threshold_sentence(r$res)),
                       same_patients(r$res))
      }
    })
    .pex_readout_plot(input, output, "th_plot", function() {
      r <- th_res()
      shiny::validate(shiny::need(!is.null(r), "Press Find threshold."))
      pex_plot_threshold(r$res)
    })

    # The optimal strategy over the DSA range of each parameter that has one.
    shiny::observeEvent(input$run_ow, {
      m <- model()
      p <- m$parameters
      ranged <- p$name[is.finite(p$dsa_low) & is.finite(p$dsa_high)]
      problem <- if (nrow(m$strategies) < 2L) {
        "The model needs at least two strategies to compare."
      } else if (length(ranged) == 0L) {
        "Fill the DSA low and high values of the parameters to vary (Build > Parameters)."
      }
      if (!is.null(problem)) {
        shiny::showNotification(problem, type = "error", duration = 10)
        return()
      }
      # A simulation runs at the n values of each parameter, the base case and
      # about 15 steps of the search at each change.
      n <- 50L
      start_analysis(n * length(ranged) + 1L, function() {
        out <- tryCatch(shiny::withProgress(pex_oneway(m, ranged, n = n),
                                            message = "Running every strategy over each range"),
                        error = analysis_error)
        if (is.null(out)) return()
        ow_res(list(res = out, version = results_version()))
        choices <- c("Every parameter" = "*", "Spider diagram" = "~spider",
                     stats::setNames(ranged, ranged))
        keep <- isTRUE(input$ow_show %in% c("~spider", ranged))
        shiny::updateSelectInput(session, "ow_show", choices = choices,
                                 selected = if (keep) input$ow_show else "*")
      }, about = TRUE)
    })
    output$ow_text <- shiny::renderUI({
      r <- ow_res()
      if (is.null(r)) return(NULL)
      s <- .pex_oneway_sentences(r$res)
      pars <- r$res$parameters$parameter
      one <- isTRUE(input$ow_show %in% pars)
      shiny::tagList(stale_note(r), shiny::p(s[1L]),
                     if (one) shiny::p(s[match(input$ow_show, pars) + 1L]),
                     same_patients(r$res))
    })
    .pex_readout_plot(input, output, "ow_plot", function() {
      r <- ow_res()
      shiny::validate(shiny::need(!is.null(r), "Press Run."))
      pars <- r$res$parameters$parameter
      # The spider diagram (item 97): the INMB of the first strategy other than
      # the comparator, as each parameter moves from its base case value.
      if (identical(input$ow_show, "~spider")) return(pex_plot_spider(r$res))
      pex_plot_oneway(r$res, if (isTRUE(input$ow_show %in% pars)) input$ow_show)
    })

    # Two-way: blank ends of the ranges take the parameters' DSA values.
    shiny::observeEvent(input$run_tw, {
      m <- model()
      p <- m$parameters
      blank <- function(v) length(v) == 0L || is.na(v)
      axis <- function(id) {
        j <- if (length(input[[id]]) == 1L) match(input[[id]], p$name) else NA
        if (is.na(j)) return(list(j = NA))
        lo <- input[[paste0(id, "_low")]]
        hi <- input[[paste0(id, "_high")]]
        list(j = j, range = c(if (blank(lo)) p$dsa_low[j] else lo,
                              if (blank(hi)) p$dsa_high[j] else hi))
      }
      ax <- list(axis("tw_x"), axis("tw_y"))
      problem <- if (is.na(ax[[1L]]$j) || is.na(ax[[2L]]$j)) {
        "Choose two parameters."
      } else if (ax[[1L]]$j == ax[[2L]]$j) {
        "Choose two different parameters."
      } else {
        bad <- Find(function(a) anyNA(a$range) || a$range[1L] >= a$range[2L], ax)
        if (!is.null(bad)) {
          paste0("Give a lowest value below the highest for ", .pex_q(p$name[bad$j]),
                 ", or fill its DSA low and high values (Build > Parameters).")
        }
      }
      if (!is.null(problem)) {
        shiny::showNotification(problem, type = "error", duration = 10)
        return()
      }
      # A grid size the box does not offer is the default.
      n <- if (isTRUE(input$tw_n %in% c("11", "21", "31", "51"))) as.integer(input$tw_n) else 31L
      # A two-way PSA (D203), with the PSA page's seed and sampling; a
      # simulation, whose box is hidden, has none.
      n_sim <- 0L
      if (m$type != "des" && isTRUE(input$tw_samples %in% c("100", "500", "1000"))) {
        n_sim <- as.integer(input$tw_samples)
      }
      runs <- n_sim * (n * n + 1)
      if (runs > .pex_twoway_psa_runs) {
        shiny::showNotification(
          paste0("A grid of ", n, " x ", n, " with ", format(n_sim, big.mark = ","),
                 " samples at each point is ", format(runs, big.mark = ","), " runs, more ",
                 "than the app's ", format(.pex_twoway_psa_runs, big.mark = ",",
                                          scientific = FALSE),
                 ": choose a smaller grid or fewer samples."),
          type = "error", duration = 10)
        return()
      }
      seed <- if (n_sim > 0L) {
        tryCatch(.pex_psa_seed(input$psa_seed), error = function(e) {
          shiny::showNotification(conditionMessage(e), type = "error")
          FALSE
        })
      }
      if (isFALSE(seed)) return()
      sampling <- if (isTRUE(input$psa_sampling %in% c("latin", "sobol", "antithetic"))) {
        input$psa_sampling
      } else {
        "random"
      }
      # A simulation runs at the n^2 combinations and the base case twice.
      start_analysis(n * n + 2L, function() {
        out <- tryCatch(shiny::withProgress(
          pex_twoway(m, p$name[ax[[1L]]$j], p$name[ax[[2L]]$j], x_range = ax[[1L]]$range,
                     y_range = ax[[2L]]$range, n = n, n_sim = n_sim, seed = seed,
                     sampling = sampling,
                     progress = function(done, total) shiny::setProgress(done / total)),
          message = "Running the two-way analysis", value = 0), error = analysis_error)
        if (!is.null(out)) tw_res(list(res = out, version = results_version()))
      })
    })
    # Multi-way (item 96): each parameter over its DSA range.
    shiny::observeEvent(input$run_mw, {
      m <- model()
      pars <- intersect(input$mw_params, m$parameters$name)
      if (length(pars) < 2L) {
        shiny::showNotification("Choose two to four parameters.", type = "error")
        return()
      }
      n <- if (isTRUE(input$mw_n %in% c("3", "5", "7"))) as.integer(input$mw_n) else 5L
      start_analysis(n^length(pars) + 1L, function() {
        out <- tryCatch(shiny::withProgress(
          pex_multiway(m, pars, n = n,
                       progress = function(done, total) shiny::setProgress(done / total)),
          message = "Running the multi-way analysis", value = 0), error = analysis_error)
        if (!is.null(out)) mw_res(list(res = out, version = results_version()))
      })
    })
    output$mw_text <- shiny::renderUI({
      r <- mw_res()
      if (!is.null(r)) shiny::tagList(stale_note(r), shiny::p(.pex_multiway_sentence(r$res)))
    })
    .pex_readout_plot(input, output, "mw_plot", function() {
      r <- mw_res()
      shiny::validate(shiny::need(!is.null(r), "Press Run multi-way."))
      pex_plot_multiway(r$res)
    })
    output$tw_text <- shiny::renderUI({
      r <- tw_res()
      if (!is.null(r)) {
        shiny::tagList(stale_note(r), shiny::p(.pex_twoway_sentence(r$res)),
                       same_patients(r$res))
      }
    })
    .pex_readout_plot(input, output, "tw_plot", function() {
      r <- tw_res()
      shiny::validate(shiny::need(!is.null(r), "Press Run two-way."))
      show <- if (isTRUE(input$tw_show %in% c("inmb", "probability"))) input$tw_show else "optimal"
      shiny::validate(shiny::need(
        show != "probability" || isTRUE(r$res$n_sim > 0L),
        if (r$res$model$type == "des") {
          "A simulation has no two-way PSA, so no map of the probability."
        } else {
          "Run the two-way analysis with samples at each point to see this map."
        }))
      # The strategy box follows the current model: another strategy, or the
      # comparator, is the default.
      strategy <- input$tw_strategy
      others <- setdiff(r$res$model$strategies$name, .pex_comparator(r$res$model))
      if (!isTRUE(strategy %in% others)) strategy <- NULL
      pex_plot_twoway(r$res, show, strategy)
    })

    # Scenarios
    # A body's discount rates, currency and threshold (D190).
    # The boxes of the branch to copy follow the tree's nodes (item 105).
    shiny::observe({
      m <- model()
      if (!identical(m$type, "decision_tree")) return()
      nodes <- m$nodes$name
      for (id in c("tree_copy_node", "tree_copy_under", "tree_decisions", "tree_insert_node")) {
        keep <- shiny::isolate(input[[id]])
        shiny::updateSelectInput(session, id, choices = nodes,
                                 selected = if (isTRUE(keep %in% nodes)) keep)
      }
    })
    # A formula over time (D342): a calculation picked fills the formula.
    shiny::observe({
      calcs <- model()$calculations$name
      shiny::updateSelectInput(session, "ft_calc", choices = c("Choose one" = "", calcs),
                               selected = intersect(shiny::isolate(input$ft_calc), calcs))
    })
    shiny::observeEvent(input$ft_calc, {
      if (nzchar(input$ft_calc)) shiny::updateTextInput(session, "ft_formula",
                                                        value = input$ft_calc)
    }, ignoreInit = TRUE)
    .pex_readout_plot(input, output, "ft_plot", function() {
      f <- input$ft_formula %||% ""
      shiny::validate(shiny::need(nzchar(trimws(f)), "Type a formula to plot."))
      psa <- if (isTRUE(input$ft_band)) fresh(psa_res())
      shiny::validate(shiny::need(!isTRUE(input$ft_band) || !is.null(psa),
                                  "Run the PSA to see the formula's interval."))
      out <- tryCatch(pex_plot_formula(model(), f, psa = psa),
                      error = function(e) conditionMessage(e))
      shiny::validate(shiny::need(!is.character(out),
                                  sub("^pex_formula_over_time\\(\\): ", "", out)))
    })
    # The formula's parts at one cycle (item 244).
    output$ft_parts <- shiny::renderTable({
      f <- input$ft_formula %||% ""
      if (!nzchar(trimws(f))) return(NULL)
      cyc <- input$ft_cycle
      ins <- input$ft_in_state
      if (!is.numeric(cyc) || length(cyc) != 1L || is.na(cyc)) cyc <- 1
      ins <- if (is.numeric(ins) && length(ins) == 1L && !is.na(ins)) ins else cyc
      out <- tryCatch(pex_formula_parts(model(), f, cyc, ins),
                      error = function(e) conditionMessage(e))
      if (is.character(out)) {
        return(data.frame(Note = sub("^pex_formula_parts\\(\\): ", "", out)))
      }
      data.frame(Part = paste0(strrep("\u00a0\u00a0", out$depth), out$part),
                 Value = out$shown, check.names = FALSE)
    }, caption = "Each part of the formula", caption.placement = "top")
    # Each cycle's matrix (item 128), computed when the model changes.
    cycle_mats <- shiny::reactive({
      m <- model()
      if (m$type != "markov") return(NULL)
      tryCatch(pex_cycle_matrices(m), error = function(e) conditionMessage(e))
    })
    shiny::observe({
      s <- model()$strategies$name
      shiny::updateSelectInput(session, "cm_strategy", choices = s,
                               selected = intersect(shiny::isolate(input$cm_strategy), s)[1L])
    })
    output$cm_table <- shiny::renderUI({
      cm <- cycle_mats()
      if (is.null(cm)) return(NULL)
      if (is.character(cm)) return(shiny::p(class = "text-danger", cm))
      s <- input$cm_strategy
      if (!isTRUE(s %in% names(cm$matrices))) return(NULL)
      n <- dim(cm$matrices[[s]])[3L]
      t <- suppressWarnings(as.integer(input$cm_cycle))
      if (length(t) != 1L || is.na(t) || t < 1L || t > n) {
        return(shiny::p(class = "text-muted", paste0("Choose a cycle from 1 to ", n, ".")))
      }
      P <- cm$matrices[[s]][, , t]
      states <- rownames(P)
      tab <- data.frame(From = states, check.names = FALSE)
      for (j in seq_along(states)) tab[[states[j]]] <- format(signif(P[, j], 6))
      tr <- cm$trace[[s]]
      shares <- data.frame(State = states, Start = format(signif(tr[t, ], 6)),
                           End = format(signif(tr[t + 1L, ], 6)), check.names = FALSE)
      calc <- cm$calculations[t, -(1:2), drop = FALSE]
      shiny::tagList(
        shiny::div(class = "pex-table", shiny::HTML(paste(
          .pex_html_table(tab, paste(c("l", rep("r", length(states))), collapse = "")),
          collapse = "\n"))),
        shiny::div(class = "pex-table mt-2", shiny::HTML(paste(
          .pex_html_table(shares, "lrr"), collapse = "\n"))),
        if (ncol(calc) > 0L) {
          calc_tab <- data.frame(Calculation = names(calc),
                                 Value = format(signif(unlist(calc), 6)), check.names = FALSE)
          shiny::div(class = "pex-table mt-2", shiny::HTML(paste(
            .pex_html_table(calc_tab, "lr"), collapse = "\n")))
        },
        shiny::p(class = "text-muted small",
                 paste0("Cycle ", t, " of ", n, ", years ",
                        format(signif(cm$calculations$time[t], 6)), " to ",
                        format(signif(.pex_cycle_times(model()$settings)[t + 1L], 6)), ".")))
    })
    # Find and replace in every formula (D341): the dialogue lists what would
    # change as the text is typed; Replace changes it in one step that Undo
    # takes back.
    shiny::observeEvent(input$fr_open, {
      shiny::showModal(shiny::modalDialog(
        title = "Find and replace in the formulas",
        shiny::p(class = "text-muted",
                 "Replaces text in every formula of the model at once. A name or a number",
                 "matches only as a whole: p_d does not change p_death, nor 0.03 change 0.035.",
                 "Undo takes the replacement back."),
        shiny::div(class = "pex-inline",
                   shiny::textInput("fr_find", "Find", width = "16rem"),
                   shiny::textInput("fr_replace", "Replace with", width = "16rem")),
        shiny::checkboxInput("fr_whole", "Whole names and numbers only", TRUE),
        shiny::uiOutput("fr_preview"),
        footer = shiny::tagList(shiny::modalButton("Close"),
                                shiny::actionButton("fr_apply", "Replace", class = "btn-primary")),
        size = "l", easyClose = TRUE))
    })
    fr_changes <- shiny::reactive({
      find <- input$fr_find %||% ""
      if (!nzchar(find)) return(NULL)
      .pex_formula_replacements(model(), find, input$fr_replace %||% "",
                                !isFALSE(input$fr_whole))
    })
    output$fr_preview <- shiny::renderUI({
      ch <- fr_changes()
      if (is.null(ch)) return(shiny::p(class = "text-muted", "Type the text to find."))
      if (nrow(ch) == 0L) return(shiny::p("No formula has this text."))
      bad <- sum(!ch$readable)
      sections <- .pex_change_sections[ch$section]
      tab <- data.frame(Table = ifelse(is.na(sections), ch$section, sections), Row = ch$where,
                        Before = ch$before, After = ch$after, check.names = FALSE)
      shown <- utils::head(tab, 200L)
      shiny::tagList(
        shiny::p(paste0(nrow(ch), if (nrow(ch) == 1L) " formula changes." else
                          " formulas change."),
                 if (bad > 0L) shiny::span(class = "text-danger", paste0(
                   bad, " would then be a formula that cannot be read: change the text."))),
        shiny::div(class = "pex-table",
                   shiny::HTML(paste(.pex_html_table(shown, "llll", code = 3:4),
                                     collapse = "\n"))),
        if (nrow(tab) > nrow(shown)) shiny::p(class = "text-muted", "The first 200 are shown."))
    })
    shiny::observeEvent(input$fr_apply, {
      out <- tryCatch(pex_replace_in_formulas(model(), input$fr_find %||% "",
                                              input$fr_replace %||% "",
                                              !isFALSE(input$fr_whole)),
                      error = function(e) conditionMessage(e))
      if (is.character(out)) {
        shiny::showNotification(sub("^pex_replace_in_formulas\\(\\): ", "", out),
                                type = "error", duration = 10)
        return()
      }
      n <- nrow(attr(out, "replacements"))
      if (n == 0L) {
        shiny::showNotification("No formula has this text.", type = "warning")
        return()
      }
      attr(out, "replacements") <- NULL
      set_model(out)
      for (sec in grid_sections) push_grid(sec)
      shiny::removeModal()
      shiny::showNotification(paste0("Replaced in ", n, if (n == 1L) " formula." else
                                       " formulas.", " Undo takes it back."), type = "message")
    })
    # Ready-made pieces (D345): the dialogue is made from the model as it is
    # when opened; the strategies it asks about must still be the model's.
    pc_strategies <- character(0)
    shiny::observeEvent(input$pc_open, {
      m <- model()
      if (!m$type %in% c("markov", "psm")) {
        shiny::showModal(shiny::modalDialog(
          title = "Ready-made pieces",
          "Pieces are for Markov and partitioned survival models.", easyClose = TRUE))
        return()
      }
      pc_strategies <<- m$strategies$name
      # A default state for a choice, within the model's states.
      nth_state <- \(k) m$states$name[min(k, nrow(m$states))]
      shares <- lapply(seq_along(pc_strategies), function(k) {
        shiny::numericInput(paste0("pc_ae_p_", k), paste("Share with it:", pc_strategies[k]),
                            0, min = 0, max = 1, step = 0.01, width = "13rem")
      })
      shiny::showModal(shiny::modalDialog(
        title = "Add a ready-made piece",
        shiny::radioButtons("pc_kind", NULL,
                            c("An adverse event at the start" = "ae",
                              "A treatment effect that wanes" = "waning",
                              "Death from other causes (a life table)" = "death",
                              "A screening programme (Markov)" = "screen",
                              "A treatment stopping rule" = "stop",
                              "A state left after some cycles, a tunnel (Markov)" = "tunnel")),
        shiny::conditionalPanel(
          "input.pc_kind == 'ae'",
          shiny::p(class = "text-muted",
                   "Some patients of each strategy have the event at the start: its cost,",
                   "and the QALYs lost (the drop in utility times the weeks it lasts), are",
                   "counted once at the start, in the cost category adverse_events."),
          shiny::textInput("pc_ae_event", "Adverse event", "", placeholder = "nausea",
                           width = "16rem"),
          shiny::div(class = "pex-inline", shares),
          shiny::div(class = "pex-inline",
                     shiny::numericInput("pc_ae_cost", "Cost of one", 0, min = 0,
                                         width = "10rem"),
                     shiny::numericInput("pc_ae_drop", "Drop in utility", 0, min = 0,
                                         step = 0.01, width = "10rem"),
                     shiny::numericInput("pc_ae_weeks", "Weeks it lasts", 0, min = 0,
                                         width = "10rem"))),
        shiny::conditionalPanel(
          "input.pc_kind == 'waning'",
          shiny::p(class = "text-muted",
                   "The hazard ratio keeps its value until the year given, then moves to 1",
                   "over the years given; the waned ratio is a new calculation."),
          shiny::div(class = "pex-inline",
                     shiny::selectInput("pc_wn_hr", "Hazard ratio",
                                        c(m$parameters$name, m$calculations$name),
                                        width = "14rem"),
                     shiny::numericInput("pc_wn_start", "Wanes from year", 0, min = 0,
                                         width = "10rem"),
                     shiny::numericInput("pc_wn_years", "Over years", 1, min = 0,
                                         width = "8rem"),
                     shiny::selectInput("pc_wn_type", "How",
                                        c("Linearly" = "linear", "Exponentially" = "exponential",
                                          "At once" = "instant"), width = "10rem")),
          if (m$type == "markov") {
            shiny::checkboxInput("pc_wn_use", paste("Use the waned ratio in every formula that",
                                                    "uses the ratio"), TRUE)
          } else {
            shiny::p(class = "text-muted",
                     "A partitioned survival model's curve takes a ratio that changes over",
                     "time only cycle by cycle: use the waned ratio in a curve written with",
                     shiny::code("surv_from_tp()", .noWS = "after"), ".")
          }),
        shiny::conditionalPanel(
          "input.pc_kind == 'death'",
          shiny::p(class = "text-muted",
                   "A country's life table, from the United Nations' World Population",
                   "Prospects 2024, as the least risk of death at each age."),
          shiny::div(class = "pex-inline",
                     shiny::selectizeInput("pc_dt_country", "Life table of",
                                           .pex_life_table_choices(), width = "15rem"),
                     shiny::selectInput("pc_dt_sex", "For",
                                        c("Men and women" = "both", "Men" = "male",
                                          "Women" = "female"), width = "10rem"),
                     shiny::numericInput("pc_dt_age", "Age at the start", 50, min = 0,
                                         max = 100, width = "9rem"))),
        # More pieces (item 237).
        shiny::conditionalPanel(
          "input.pc_kind == 'screen'",
          shiny::p(class = "text-muted",
                   "The screened strategies' patients with the disease start in the state",
                   "of those it finds (prevalence times sensitivity) or of those it misses;",
                   "the other strategies' all start as missed. Each screened person's test,",
                   "and a false positive's cost for the healthy, are counted at the start in",
                   "the cost category screening. Every strategy's starting shares are set."),
          shiny::selectizeInput("pc_sc_strategies", "Strategies that screen", pc_strategies,
                                multiple = TRUE, width = "24rem"),
          shiny::div(class = "pex-inline",
                     shiny::selectInput("pc_sc_healthy", "The healthy start in",
                                        m$states$name, width = "11rem"),
                     shiny::selectInput("pc_sc_missed", "Disease missed", m$states$name,
                                        selected = nth_state(2L), width = "11rem"),
                     shiny::selectInput("pc_sc_detected", "Disease found", m$states$name,
                                        selected = nth_state(3L), width = "11rem")),
          shiny::div(class = "pex-inline",
                     shiny::numericInput("pc_sc_prev", "Prevalence", 0.1, min = 0, max = 1,
                                         step = 0.01, width = "8rem"),
                     shiny::numericInput("pc_sc_sens", "Sensitivity", 0.8, min = 0, max = 1,
                                         step = 0.01, width = "8rem"),
                     shiny::numericInput("pc_sc_spec", "Specificity", 0.9, min = 0, max = 1,
                                         step = 0.01, width = "8rem"),
                     shiny::numericInput("pc_sc_cost", "Cost of a test", 0, min = 0,
                                         width = "9rem"),
                     shiny::numericInput("pc_sc_fp", "Cost of a false positive", 0, min = 0,
                                         width = "11rem"))),
        shiny::conditionalPanel(
          "input.pc_kind == 'stop'",
          shiny::p(class = "text-muted",
                   "The strategy's treatment stops at the year given for all but the share",
                   "who continue: its values in the cost categories chosen are multiplied",
                   "by the share still treated, and a hazard ratio, if chosen, acts only in",
                   "them (the cohort's average ratio)."),
          shiny::div(class = "pex-inline",
                     shiny::selectInput("pc_st_strategy", "Strategy", pc_strategies,
                                        selected = utils::tail(pc_strategies, 1L),
                                        width = "13rem"),
                     shiny::numericInput("pc_st_at", "Stops at year", 2, min = 0,
                                         width = "9rem"),
                     shiny::numericInput("pc_st_continue", "Share who continue", 0, min = 0,
                                         max = 1, step = 0.05, width = "10rem")),
          shiny::div(class = "pex-inline",
                     shiny::selectizeInput("pc_st_categories", "Cost categories that stop",
                                           m$cost_categories$name, multiple = TRUE,
                                           width = "18rem"),
                     if (m$type == "markov") {
                       shiny::selectInput("pc_st_hr", "Hazard ratio of the treatment",
                                          c("None" = "", m$parameters$name,
                                            m$calculations$name), width = "14rem")
                     })),
        shiny::conditionalPanel(
          "input.pc_kind == 'tunnel'",
          shiny::p(class = "text-muted",
                   "Patients stay in the state at most the cycles given: in the last of",
                   "them, all who have not left otherwise move to the state chosen. The",
                   "transitions out of the state are written with cycle_in_state."),
          shiny::div(class = "pex-inline",
                     shiny::selectInput("pc_tn_state", "State", m$states$name,
                                        width = "12rem"),
                     shiny::numericInput("pc_tn_cycles", "At most cycles", 2, min = 1,
                                         step = 1, width = "9rem"),
                     shiny::selectInput("pc_tn_to", "Then move to", m$states$name,
                                        selected = nth_state(2L), width = "12rem"))),
        footer = shiny::tagList(shiny::modalButton("Close"),
                                shiny::actionButton("pc_apply", "Add", class = "btn-primary")),
        size = "l", easyClose = TRUE))
    })
    shiny::observeEvent(input$pc_apply, {
      m <- model()
      kind <- input$pc_kind %||% "ae"
      num <- \(id) if (is.numeric(input[[id]]) && length(input[[id]]) == 1L) input[[id]] else
        NA_real_
      use <- m$type == "markov" && !isFALSE(input$pc_wn_use)
      out <- tryCatch(switch(
        kind,
        ae = {
          if (!identical(m$strategies$name, pc_strategies)) {
            stop("the strategies have changed: open the dialogue again.", call. = FALSE)
          }
          p <- vapply(seq_along(pc_strategies), \(k) num(paste0("pc_ae_p_", k)), numeric(1))
          pex_add_adverse_event(m, input$pc_ae_event %||% "", stats::setNames(p, pc_strategies),
                                num("pc_ae_cost"), num("pc_ae_drop"), num("pc_ae_weeks"))
        },
        waning = pex_add_waning(m, input$pc_wn_hr %||% "", num("pc_wn_start"),
                                num("pc_wn_years"), input$pc_wn_type %||% "linear", use),
        death = pex_add_background_mortality(m, input$pc_dt_country %||% "", num("pc_dt_age"),
                                             input$pc_dt_sex %||% "both"),
        screen = pex_add_screening(m, as.character(input$pc_sc_strategies %||% character(0)),
                                   input$pc_sc_healthy %||% "", input$pc_sc_missed %||% "",
                                   input$pc_sc_detected %||% "", num("pc_sc_prev"),
                                   num("pc_sc_sens"), num("pc_sc_spec"), num("pc_sc_cost"),
                                   num("pc_sc_fp")),
        stop = pex_add_stopping_rule(
          m, input$pc_st_strategy %||% "", num("pc_st_at"), num("pc_st_continue"),
          as.character(input$pc_st_categories %||% character(0)),
          if (nzchar(input$pc_st_hr %||% "")) input$pc_st_hr),
        tunnel = pex_add_tunnel(m, input$pc_tn_state %||% "", num("pc_tn_cycles"),
                                input$pc_tn_to %||% "")),
        error = function(e) conditionMessage(e))
      if (is.character(out)) {
        shiny::showNotification(sub("^pex_[a-z_]+\\(\\): ", "", out), type = "warning",
                                duration = 12)
        return()
      }
      note <- switch(
        kind,
        ae = paste("The adverse event's parameters are on the Parameters page and its values",
                   "at the start on the Costs and utilities page; give the parameters",
                   "distributions for the PSA."),
        waning = {
          hr <- input$pc_wn_hr
          n <- if (use) nrow(.pex_formula_replacements(m, hr, paste0(hr, "_waned"), TRUE)) else 0L
          paste0(hr, "_waned is a new calculation", if (use) paste0(
            ", now in ", n, if (n == 1L) " formula" else " formulas", " in place of ", hr),
            "; its parameters are ", hr, "_wane_start and ", hr, "_wane_years.")
        },
        death = paste("The life table life_table is now the least risk of death at each age",
                      "(Settings)."),
        screen = paste("The screening parameters are on the Parameters page, the starting",
                       "shares on the Transitions page and the test costs at the start on the",
                       "Costs and utilities page."),
        stop = paste0("on_", .pex_wizard_key(input$pc_st_strategy, "strategy"), " is the share",
                      " still treated; its parameters are on the Parameters page."),
        tunnel = paste("The transitions out of", input$pc_tn_state, "now use cycle_in_state."))
      set_model(out)
      for (sec in grid_sections) push_grid(sec)
      if (kind == "death") update_setting_inputs()
      shiny::removeModal()
      shiny::showNotification(paste("Added.", note, "Undo takes it back."), duration = 15)
    })
    # Sealed parts (item 236).
    shiny::observe({
      m <- model()
      parts <- c(setdiff(.pex_sections, .pex_seal_never), "settings")
      has <- vapply(parts, \(p) p == "settings" || NROW(m[[p]]) > 0L, logical(1))
      parts <- parts[has]
      lab <- unname(.pex_change_sections[parts])
      lab[is.na(lab)] <- "Settings"
      keep <- shiny::isolate(input$seal_section)
      shiny::updateSelectInput(session, "seal_section", choices = stats::setNames(parts, lab),
                               selected = if (isTRUE(keep %in% parts)) keep else "parameters")
    })
    shiny::observe({
      sec <- input$seal_section %||% ""
      m <- model()
      key <- if (sec %in% names(.pex_seal_keys)) .pex_seal_keys[[sec]]
      nm <- if (!is.null(key)) unique(m[[sec]][[key]]) else character(0)
      shiny::updateSelectizeInput(session, "seal_names", choices = nm,
                                  selected = intersect(shiny::isolate(input$seal_names), nm))
    })
    shiny::observeEvent(input$seal_add, {
      chosen <- as.character(input$seal_names %||% character(0))
      out <- tryCatch(pex_seal(model(), input$seal_section %||% "",
                               if (length(chosen) > 0L) chosen,
                               trimws(input$seal_by %||% ""), trimws(input$seal_note %||% "")),
                      error = function(e) conditionMessage(e))
      if (is.character(out)) {
        return(shiny::showNotification(sub("^pex_seal\\(\\): ", "", out), type = "warning"))
      }
      set_model(out)
      shiny::showNotification("Sealed; Undo takes the seal back.", type = "message")
    })
    shiny::observeEvent(input$seal_remove, {
      chosen <- as.character(input$seal_names %||% character(0))
      m <- model()
      out <- pex_unseal(m, input$seal_section %||% "", if (length(chosen) > 0L) chosen)
      if (identical(out$sealed, m$sealed)) {
        return(shiny::showNotification("Nothing chosen is sealed.", type = "warning"))
      }
      set_model(out)
      shiny::showNotification("Unsealed.", type = "message")
    })
    output$seal_table <- shiny::renderTable({
      st <- pex_seal_status(model())
      if (nrow(st) == 0L) return(NULL)
      data.frame(Sealed = .pex_seal_label(st$section, st$name), By = st$by, Note = st$note,
                 Now = st$status, check.names = FALSE)
    })
    shiny::observeEvent(input$tree_copy, {
      out <- tryCatch(pex_copy_subtree(model(), input$tree_copy_node, input$tree_copy_under,
                                       input$tree_copy_suffix),
                      error = function(e) conditionMessage(e))
      if (is.character(out)) {
        shiny::showNotification(sub("^pex_copy_subtree\\(\\): ", "", out), type = "error",
                                duration = 10)
        return()
      }
      set_model(out)
      push_grid("nodes")
    })
    shiny::observeEvent(input$tree_insert, {
      out <- tryCatch(pex_insert_node(model(), input$tree_insert_node,
                                      input$tree_insert_name %||% ""),
                      error = function(e) conditionMessage(e))
      if (is.character(out)) {
        shiny::showNotification(sub("^pex_insert_node\\(\\): ", "", out), type = "error",
                                duration = 10)
        return()
      }
      set_model(out)
      push_grid("nodes")
    })
    shiny::observeEvent(input$tree_policies, {
      out <- tryCatch(pex_tree_policies(model(), input$tree_decisions %||% character(0)),
                      error = function(e) conditionMessage(e))
      if (is.character(out)) {
        shiny::showNotification(sub("^pex_tree_policies\\(\\): ", "", out), type = "error",
                                duration = 10)
        return()
      }
      set_model(out)
      for (sec in grid_sections) push_grid(sec)
      shiny::showNotification(paste0("The tree now compares ", nrow(out$strategies),
                                     " strategies. Undo takes it back."), type = "message")
    })
    shiny::observeEvent(input$apply_preset, {
      presets <- .pex_hta_presets
      id <- input$set_preset
      if (length(id) != 1L || !id %in% presets$preset) {
        shiny::showNotification("Choose an HTA body first.", type = "warning")
        return()
      }
      row <- presets[presets$preset == id, ]
      set_model(pex_apply_preset(model(), id))
      update_setting_inputs()
      rates <- row$scenario_rates[[1L]]
      if (length(rates)) {
        shiny::updateTextInput(session, "disc_rates",
                               value = paste(signif(100 * rates, 6), collapse = ", "))
      }
      shiny::showNotification(
        paste0("The settings of ", row$body, ". ", row$source,
               if (is.na(row$wtp)) " The willingness to pay is as it was: check it.",
               if (length(rates)) " Scenarios > Add discounting scenarios has its rates."),
        duration = 20)
    })

    # A country's life table as a lookup table (D191).
    shiny::observeEvent(input$add_life_table, {
      if (!nzchar(input$lt_country %||% "")) {
        shiny::showNotification("Choose a country first.", type = "warning")
        return()
      }
      name <- trimws(input$lt_name %||% "")
      new <- tryCatch(
        pex_add_life_table(model(), input$lt_country, input$lt_sex,
                           male_share = input$lt_male_share %||% 0.5,
                           start_age = input$lt_start_age, name = name,
                           cause_share = if (isTRUE(input$lt_cause > 0)) input$lt_cause),
        error = function(e) {
          shiny::showNotification(sub("^pex_[a-z_]+\\(\\): ", "", conditionMessage(e)),
                                  type = "warning")
          NULL
        })
      if (is.null(new)) return()
      set_model(new)
      push_grid("tables")
      shiny::showNotification(
        paste0("Table ", name, " holds the yearly probabilities of death from age ",
               input$lt_start_age, " to 100. In a formula, rescale_prob(lookup(", name,
               ", age), 1, cycle_length) is a cycle's probability at the age 'age'."),
        duration = 15)
    })

    # The general population's utilities by age as a lookup table (D226).
    shiny::observeEvent(input$add_utility_norms, {
      name <- trimws(input$un_name %||% "")
      new <- tryCatch(
        pex_add_utility_norms(model(), input$un_source, input$un_sex,
                              male_share = input$un_male_share %||% 0.5, name = name),
        error = function(e) {
          shiny::showNotification(sub("^pex_[a-z_]+\\(\\): ", "", conditionMessage(e)),
                                  type = "warning")
          NULL
        })
      if (is.null(new)) return()
      set_model(new)
      push_grid("tables")
      shiny::showNotification(
        paste0("Table ", name, " holds the general population's utilities from age 0 to 100. ",
               "Choose it under Settings (Time) for utilities that fall with age."),
        duration = 15)
    })

    # One scenario per rate, costs and effects discounted alike (D188).
    shiny::observeEvent(input$add_disc_scen, {
      text <- if (length(input$disc_rates) == 1L) input$disc_rates else ""
      text <- strsplit(trimws(text), "[,; ]+")[[1L]]
      rates <- .pex_as_number(text) / 100
      if (!length(rates) || anyNA(rates) || any(rates < 0 | rates >= 1)) {
        shiny::showNotification(paste("Give the discount rates in per cent a year, from 0 to",
                                      "below 100, separated by commas, such as 1.5, 0."),
                                type = "warning")
        return()
      }
      m <- model()
      out <- pex_add_discount_scenarios(m, rates)
      if (identical(out$scenarios, m$scenarios)) {
        shiny::showNotification("The model has these scenarios already, or uses these rates.",
                                type = "message")
        return()
      }
      set_model(out)
      push_grid("scenarios")
    })

    shiny::observeEvent(input$run_scen, {
      m <- model()
      start_analysis(length(unique(m$scenarios$scenario)), function() {
        out <- tryCatch(shiny::withProgress(pex_run_scenarios(m),
                                            message = "Running the scenarios"),
                        error = analysis_error)
        if (!is.null(out)) scen_res(list(res = out, version = results_version()))
      })
    })
    scen_compare <- shiny::reactive({
      r <- scen_res()
      shiny::validate(shiny::need(!is.null(r), "Press Run scenarios."))
      iv <- input$scen_intervention
      comp <- .pex_comparator(r$res$model)
      shiny::validate(shiny::need(!is.null(iv) && iv %in% r$res$model$strategies$name &&
                                    iv != comp, "Choose a strategy to compare with the comparator."))
      pex_compare_scenarios(r$res, iv)
    })
    output$scen_note <- shiny::renderUI({
      r <- scen_res()
      ch <- if (!is.null(r)) .pex_scenario_checks_shown(r$res$checks)
      shiny::tagList(
        stale_note(r),
        if (length(ch) && nrow(ch) > 0L) {
          shiny::div(class = "alert alert-light py-2", "Warnings from the scenarios:",
                     shiny::tags$ul(lapply(paste0("Scenario ", .pex_q(ch$scenario), ": ",
                                                  ch$message), shiny::tags$li)))
        })
    })
    .pex_readout_plot(input, output, "scen_plot", function() {
      pex_plot_scenarios(scen_compare(), outcome = input$scen_outcome,
                         currency = scen_res()$res$model$settings$currency)
    })
    output$scen_table <- shiny::renderTable({
      t <- scen_compare()
      out <- data.frame(Scenario = t$scenario, `Inc. cost` = .pex_fmt_cost(t$inc_cost),
                        `Inc. QALYs` = .pex_fmt_small(t$inc_qaly), ICER = .pex_fmt(t$icer, 0),
                        INMB = .pex_fmt(t$inmb, 0), `Change in INMB` = .pex_fmt(t$inmb_change, 0),
                        Quadrant = t$quadrant, check.names = FALSE)
      # Each outcome counted in its own units: its difference and the cost of
      # each one avoided or gained (L34).
      r <- scen_res()
      no <- r$res$model$natural_outcomes
      if (!is.null(r$res$outcomes) && !is.null(no) && nrow(no) > 0L) {
        for (k in seq_len(nrow(no))) {
          o <- pex_compare_scenarios(r$res, input$scen_intervention, natural = no$name[k])
          per <- if (no$better[k] == "more") " gained" else " avoided"
          out[[paste("Difference in", no$name[k])]] <- .pex_fmt_small(o$inc_outcome)
          out[[paste0("Cost per ", no$name[k], per)]] <- .pex_fmt(o$cost_per_outcome, 0)
        }
      }
      out
    }, align = \() {
      r <- scen_res()
      n_out <- if (is.null(r$res$outcomes)) 0L else NCOL(r$res$outcomes)
      paste0("lrrrrrl", strrep("rr", n_out))
    })
    # The budget impact of each scenario, with the budget table and the cost
    # categories as they are now: they change no result, so they may have
    # changed since the scenarios ran (D95).
    output$scen_has_budget <- function(...) {
      r <- scen_res()
      !is.null(r) && r$res$model$type != "des" && model()$type != "des" &&
        nrow(model()$budget) > 0L
    }
    shiny::outputOptions(output, "scen_has_budget", suspendWhenHidden = FALSE)
    scen_budget <- shiny::reactive({
      r <- scen_res()
      shiny::req(!is.null(r))
      all_categories <- r$res$model$cost_categories$name
      cats <- .pex_budget_choice(analysis()$budget_categories, all_categories)
      shiny::validate(shiny::need(length(cats) > 0L || length(all_categories) == 0L,
                                  "Tick at least one cost category."))
      out <- .pex_analysis_budget(r$res, model(), if (length(cats) > 0L) cats)
      shiny::req(!is.null(out))
      if (is.character(out)) shiny::validate(out)
      out
    })
    output$scen_budget <- shiny::renderTable(
      .pex_budget_scenarios_table(scen_budget()),
      align = \() paste0("l", strrep("r", 2L + max(scen_budget()$years$year))))
    output$scen_budget_notes <- shiny::renderUI({
      notes <- .pex_budget_scenarios_notes(scen_budget())
      if (length(notes) > 0L) {
        shiny::div(class = "alert alert-light py-2", "Not computed:",
                   shiny::tags$ul(lapply(notes, shiny::tags$li)))
      }
    })
    # As tall as the report's plot: a bar for each run.
    .pex_readout_plot(
      input, output, "scen_budget_plot", \() pex_plot_budget_impact(scen_budget()),
      height = function() {
        r <- scen_res()
        runs <- if (is.null(r)) 4L else length(unique(r$res$runs$scenario))
        round(96 * min(8, 1.6 + 0.45 * runs))
      })

    # Subgroups (D87): a pasted table replaces them in one step.
    sg_error <- shiny::reactiveVal(NULL)
    shiny::observeEvent(input$sg_paste, {
      sg_error(NULL)
      shiny::showModal(shiny::modalDialog(
        title = "Paste a table of subgroups",
        shiny::p("Paste a table with a header row and a row per subgroup, copied from a",
                 "spreadsheet, or typed with its cells separated by semicolons or commas.",
                 "Name a column after each parameter or calculation the subgroups change;",
                 "columns named name, weight (each subgroup's share of the population, in",
                 "any unit) and description are optional. The table replaces the subgroups",
                 "of the model."),
        shiny::textAreaInput("sg_text", NULL, "", rows = 8, width = "100%",
                             placeholder = paste0("name; weight; age_init; sex\n",
                                                  "Women 50; 10; 50; 0\n",
                                                  "Men 50; 8; 50; 1")),
        shiny::uiOutput("sg_error"),
        footer = shiny::tagList(
          shiny::modalButton("Cancel"),
          shiny::actionButton("sg_apply", "Apply", class = "btn-primary"))))
    })
    output$sg_error <- shiny::renderUI({
      if (!is.null(sg_error())) {
        shiny::div(class = "alert alert-danger py-2", style = "white-space: pre-line;",
                   sg_error())
      }
    })
    shiny::observeEvent(input$sg_apply, {
      m <- model()
      new <- tryCatch({
        x <- .pex_read_subgroups(input$sg_text, c(m$parameters$name, m$calculations$name))
        pex_set_subgroups(m, x$data, x$names, x$weights, x$descriptions)
      }, error = function(e) {
        # Without the function's name, which means nothing in the app.
        sg_error(sub("^pex_set_subgroups\\(\\): (.)", "\\U\\1", conditionMessage(e),
                     perl = TRUE))
        NULL
      })
      if (is.null(new)) return()
      shiny::removeModal()
      set_model(new)
      push_grid("subgroups")
      push_grid("subgroup_values")
    })
    shiny::observeEvent(input$run_sg, {
      m <- model()
      # The base case runs again; a subgroup that changes nothing does not.
      runs <- 1L + length(intersect(m$subgroups$name, m$subgroup_values$subgroup))
      start_analysis(runs, function() {
        out <- tryCatch(shiny::withProgress(pex_run_subgroups(m),
                                            message = "Running the subgroups"),
                        error = analysis_error)
        if (!is.null(out)) sg_res(list(res = out, version = results_version()))
      })
    })
    sg_compare <- shiny::reactive({
      r <- sg_res()
      shiny::validate(shiny::need(!is.null(r), "Press Run subgroups."))
      shiny::validate(shiny::need(nrow(r$res$model$strategies) > 1L,
                                  paste("With one strategy there is nothing to compare: the",
                                        "table below gives the results per person.")))
      iv <- input$sg_intervention
      comp <- .pex_comparator(r$res$model)
      shiny::validate(shiny::need(!is.null(iv) && iv %in% r$res$model$strategies$name &&
                                    iv != comp, "Choose a strategy to compare with the comparator."))
      pex_compare_subgroups(r$res, iv)
    })
    output$sg_note <- shiny::renderUI({
      r <- sg_res()
      ch <- if (!is.null(r)) r$res$checks
      # Many subgroups can share a warning: the first ten are listed.
      k <- seq_len(min(NROW(ch), 10L))
      shiny::tagList(
        stale_note(r),
        if (length(k) > 0L) {
          shiny::div(class = "alert alert-light py-2", "Warnings from the subgroups:",
                     shiny::tags$ul(lapply(c(paste0("Subgroup ", .pex_q(ch$subgroup[k]), ": ",
                                                    ch$message[k]),
                                             if (nrow(ch) > 10L) {
                                               paste0("... and ", nrow(ch) - 10L, " more.")
                                             }), shiny::tags$li)))
        })
    })
    # A bar per subgroup and the population, or a histogram above 30 subgroups.
    sg_plot_height <- function() {
      r <- sg_res()
      n <- if (is.null(r)) 0L else nrow(r$res$model$subgroups)
      if (n > 30L) 460 else max(400, 140 + 26 * (n + 1))
    }
    .pex_readout_plot(input, output, "sg_plot", function() {
      pex_plot_subgroups(sg_compare(), outcome = input$sg_outcome,
                         currency = sg_res()$res$model$settings$currency)
    }, height = sg_plot_height)
    output$sg_table <- shiny::renderTable(.pex_subgroup_table(sg_compare()), align = "llrrrrl")
    # Item 127: what choosing each subgroup's best strategy is worth.
    output$sg_evic <- shiny::renderUI({
      r <- sg_res()
      shiny::req(!is.null(r), nrow(r$res$model$subgroups) >= 2L,
                 nrow(r$res$model$strategies) >= 2L)
      e <- tryCatch(pex_evic(r$res), error = function(e) NULL)
      shiny::req(!is.null(e))
      cur <- r$res$model$settings$currency
      shiny::p(class = "text-muted",
               "Choosing each subgroup's best strategy instead of", shiny::strong(e$best_for_all),
               "for everyone is worth", shiny::strong(paste(cur, format(signif(e$evic, 4),
                                                                      big.mark = ","))),
               "per person at the threshold (the expected value of individualised care).")
    })
    output$sg_runs <- shiny::renderTable({
      r <- sg_res()
      shiny::req(!is.null(r), nrow(r$res$model$strategies) == 1L)
      .pex_subgroup_runs_table(r$res$runs)
    }, align = "llrrr")

    # PSA
    # The PSA's number of samples, cores and seed (NULL for a blank box), or
    # NULL after a message.
    psa_settings <- function(m) {
      n <- input$psa_n
      if (!is.numeric(n) || !is.finite(n) || n < 10 || n > 20000) {
        shiny::showNotification("Choose between 10 and 20,000 samples.", type = "error")
        return(NULL)
      }
      cores <- if (m$type == "des") chosen_cores(input$psa_cores) else 1L
      if (is.null(cores)) return(NULL)
      seed <- tryCatch(.pex_psa_seed(input$psa_seed), error = function(e) {
        shiny::showNotification(conditionMessage(e), type = "error")
        FALSE
      })
      if (isFALSE(seed)) return(NULL)
      sampling <- if (isTRUE(input$psa_sampling %in% c("latin", "sobol", "antithetic"))) {
        input$psa_sampling
      } else {
        "random"
      }
      target <- input$psa_target_se
      target <- if (is.numeric(target) && length(target) == 1L && is.finite(target) &&
                    target > 0) target
      list(n = round(n), cores = cores, seed = seed, sampling = sampling, target = target)
    }
    run_psa_here <- function(m, s, scenario) {
      out <- tryCatch(
        shiny::withProgress(message = "Running the PSA", value = 0, {
          pex_run_psa(m, n_sim = s$n, seed = s$seed,
                      chunk_size = max(100L, ceiling(s$n / 20)),
                      progress = function(done, total) shiny::setProgress(done / total),
                      cores = s$cores, scenario = scenario, sampling = s$sampling,
                      target_se = s$target, max_sim = max(s$n, 20000L))
        }),
        error = analysis_error)
      if (!is.null(out)) psa_res(list(res = out, version = results_version()))
    }
    # A simulation's PSA on the website in several browser workers (D331):
    # each a webR of its own with the engine, given some of the samples, which
    # keep their random numbers, so the results are those of one run. As many
    # as pex-web.js offers (the browser's cores less one, at most 4, and one
    # on a device of little memory), with 10 samples each at least, and one
    # for a PSA that would take less than 15 seconds at the base case's speed
    # (`seconds`, when known), as starting the workers takes a few, or once a
    # run of them has failed in this visit.
    pool_failed <- shiny::reactiveVal(FALSE)
    psa_pool_job <- shiny::reactiveVal(NULL)
    pool_workers <- function(n, seconds = NULL) {
      size <- input$pex_pool_size
      if (!web || pool_failed() || !isTRUE(engine_loaded()) || is.null(engine_info()) ||
          !is.numeric(size) || length(size) != 1L || !is.finite(size) ||
          (is.numeric(seconds) && length(seconds) == 1L && n * seconds < 15)) {
        return(1L)
      }
      as.integer(max(1, min(size, 4, n %/% 10L)))
    }
    run_psa_pool <- function(m, s, scenario, workers) {
      start <- tryCatch(shiny::withProgress(
        message = "Preparing the PSA", value = 0,
        .pex_psa_start(m, .pex_psa_begin(m, scenario), s$n, s$seed, s$sampling)),
        error = analysis_error)
      if (is.null(start)) return()
      n <- start$n_sim
      rows <- unname(split(seq_len(n), cut(seq_len(n), workers, labels = FALSE)))
      id <- paste0("psa-", format(as.numeric(Sys.time()) * 1000, scientific = FALSE))
      psa_pool_job(list(id = id, start = start, version = results_version(), m = m, s = s,
                        scenario = scenario))
      session$sendCustomMessage("pex-pool-run", list(
        id = id, repo = engine_info()$repo, rows = rows,
        job = jsonlite::base64_enc(serialize(list(prep = start$prep, pm = start$pm), NULL))))
      shiny::showNotification(
        paste0("The PSA runs in ", workers, " browser workers; its results appear when ",
               "they end. Starting them takes a few seconds."),
        id = "pex_pool_note", duration = NULL)
    }
    shiny::observeEvent(input$pex_pool_result, {
      job <- psa_pool_job()
      r <- input$pex_pool_result
      if (is.null(job) || !identical(r$id, job$id)) return()
      psa_pool_job(NULL)
      shiny::removeNotification("pex_pool_note")
      failed <- function(e) {
        r$error <<- conditionMessage(e)
        NULL
      }
      results <- if (is.null(r$error)) {
        tryCatch(lapply(r$results, \(b) unserialize(jsonlite::base64_dec(b))), error = failed)
      }
      # The simulation's own error, as a run in one worker would give it.
      stopped <- Find(\(x) !is.null(x$error), results)
      if (!is.null(stopped)) return(invisible(analysis_error(simpleError(stopped$error))))
      out <- if (!is.null(results)) {
        tryCatch({
          st <- job$start
          .pex_psa_end(st, list(.pex_des_merge_jobs(results, st$n_sim, st$prep$strategies)))
        }, error = failed)
      }
      if (!is.null(out)) {
        psa_res(list(res = out, version = job$version))
        return()
      }
      # Run it here instead, and in one worker for the rest of the visit.
      pool_failed(TRUE)
      why <- sub("^Error in `[^`]*`: ", "", r$error)
      shiny::showNotification(paste0("The browser's workers could not run the PSA (", why,
                                     "), so it runs in one."), type = "warning", duration = 10)
      run_psa_here(job$m, job$s, job$scenario)
    })
    # The inputs the PSA can sample alone (item 124), offered as the model's
    # parameters with a distribution change; those chosen are kept.
    shiny::observe({
      p <- model()$parameters
      pars <- p$name[p$dist != "fixed"]
      kept <- intersect(shiny::isolate(input$psa_only) %||% character(0), pars)
      shiny::updateSelectizeInput(session, "psa_only", choices = pars, selected = kept)
    })
    shiny::observeEvent(input$run_psa, {
      m <- model()
      only <- input$psa_only %||% character(0)
      if (length(only) > 0L) {
        m <- tryCatch(.pex_psa_only(m, only, "PSA"), error = function(e) {
          shiny::showNotification(sub("^PSA\\(\\): ", "", conditionMessage(e)), type = "error")
          NULL
        })
        if (is.null(m)) return()
      }
      s <- psa_settings(m)
      if (is.null(s)) return()
      # The base case is the empty choice (D92).
      scenario <- input$psa_scenario
      if (!(length(scenario) == 1L && !is.na(scenario) && nzchar(scenario))) scenario <- NULL
      des <- m$type == "des"
      # The workers are counted once the base case has run, whose speed says
      # whether they are worth starting.
      start_analysis(s$n, function() {
        # A target standard error runs again with more samples, here only.
        workers <- if (des && is.null(s$target)) {
          pool_workers(s$n, shiny::isolate(sim_res())$seconds)
        } else {
          1L
        }
        if (workers > 1L) run_psa_pool(m, s, scenario, workers) else run_psa_here(m, s, scenario)
      }, cores = if (des && web) pool_workers(s$n) else s$cores)
    })
    # The PSA of every scenario (D185), with the PSA's settings: one PSA for
    # the base case and one for each scenario.
    shiny::observeEvent(input$run_psa_all, {
      m <- model()
      s <- psa_settings(m)
      if (is.null(s)) return()
      start_analysis(s$n * length(.pex_psa_scenario_choices(m)), function() {
        out <- tryCatch(
          shiny::withProgress(message = "Running the PSA of every scenario", value = 0, {
            pex_run_psa_scenarios(m, n_sim = s$n, seed = s$seed,
                                  chunk_size = max(100L, ceiling(s$n / 20)),
                                  progress = function(done, total) {
                                    shiny::setProgress(done / total)
                                  },
                                  cores = s$cores, sampling = s$sampling)
          }),
          error = analysis_error)
        if (!is.null(out)) psa_all_res(list(res = out, version = results_version()))
      }, cores = s$cores)
    })
    # The PSA of every subgroup and of their population (D187), as above.
    shiny::observeEvent(input$run_psa_sub, {
      m <- model()
      s <- psa_settings(m)
      if (is.null(s)) return()
      start_analysis(s$n * (nrow(m$subgroups) + 1L), function() {
        out <- tryCatch(
          shiny::withProgress(message = "Running the PSA of every subgroup", value = 0, {
            pex_run_psa_subgroups(m, n_sim = s$n, seed = s$seed,
                                  chunk_size = max(100L, ceiling(s$n / 20)),
                                  progress = function(done, total) {
                                    shiny::setProgress(done / total)
                                  },
                                  cores = s$cores, sampling = s$sampling)
          }),
          error = analysis_error)
        if (!is.null(out)) psa_sub_res(list(res = out, version = results_version()))
      }, cores = s$cores)
    })
    output$psa_has_scenarios <- function(...) length(.pex_psa_scenario_choices(model())) > 1L
    shiny::outputOptions(output, "psa_has_scenarios", suspendWhenHidden = FALSE)
    output$psa_has_subgroups <- function(...) nrow(model()$subgroups) > 0L
    shiny::outputOptions(output, "psa_has_subgroups", suspendWhenHidden = FALSE)
    # The warnings, the table at the PSA's threshold and the curves side by
    # side of the PSAs of every scenario (`id` "psa_all", D185) or subgroup
    # ("psa_sub", D187), whose runs are named in the column `key`.
    psa_runs_outputs <- function(id, res, key, press) {
      runs <- shiny::reactive({
        r <- res()
        shiny::validate(shiny::need(!is.null(r), press))
        r$res
      })
      output[[paste0(id, "_note")]] <- shiny::renderUI({
        r <- res()
        chk <- if (!is.null(r)) summary(r$res)$checks
        shiny::tagList(
          stale_note(r),
          if (!is.null(chk) && nrow(chk) > 0L) {
            shiny::div(class = "alert alert-light py-2",
                       paste0("Warnings of the ", key, "s' models and samples:"),
                       shiny::tags$ul(lapply(paste0(chk[[key]], ": ", chk$message),
                                             shiny::tags$li)))
          })
      })
      output[[paste0(id, "_summary")]] <- shiny::renderTable({
        t <- summary(runs())$table
        inmb <- .pex_fmt_cost(t$inmb_mean)
        inmb[is.na(t$inmb_mean)] <- "Comparator"
        named <- data.frame(ifelse(duplicated(t[[key]]), "", t[[key]]))
        names(named) <- paste0(toupper(substring(key, 1L, 1L)), substring(key, 2L))
        cbind(named, data.frame(Strategy = t$strategy, `Cost, mean` = .pex_fmt_cost(t$cost_mean),
                                `QALYs, mean` = .pex_fmt_small(t$qaly_mean),
                                `Net benefit against the comparator` = inmb,
                                `Probability most cost-effective` =
                                  .pex_fmt(t$prob_cost_effective, 3),
                                check.names = FALSE))
      }, caption = "At the PSA's willingness-to-pay threshold", caption.placement = "top")
      # The value of information of each scenario or subgroup (D295).
      output[[paste0(id, "_voi")]] <- shiny::renderTable({
        x <- runs()
        v <- pex_voi_by(x, population = voi_population())
        named <- data.frame(v$run)
        names(named) <- paste0(toupper(substring(key, 1L, 1L)), substring(key, 2L))
        cbind(named, data.frame(EVPI = .pex_fmt_cost(v$evpi), check.names = FALSE))
      }, caption = "The value of perfect information of each, for the population of the VOI",
      caption.placement = "top")
      .pex_readout_plot(input, output, paste0(id, "_ceac"), function() {
        p <- runs()
        pex_plot_ceac(pex_ceac(p, wtp_grid()), currency = p$model$settings$currency)
      })
    }
    psa_runs_outputs("psa_all", psa_all_res, "scenario", "Press Run every scenario.")
    # The scenarios averaged as model structures (D297).
    struct_res <- shiny::reactiveVal(NULL)
    shiny::observeEvent(input$struct_run, {
      r <- psa_all_res()
      if (is.null(r)) {
        shiny::showNotification("Press Run every scenario first.", type = "error", duration = 10)
        return()
      }
      lines <- trimws(strsplit(input$struct_weights %||% "", "\n")[[1L]])
      lines <- lines[nzchar(lines)]
      weights <- if (length(lines) > 0L) {
        parts <- regmatches(lines, regexpr("=(?=[^=]*$)", lines, perl = TRUE), invert = TRUE)
        stats::setNames(vapply(parts, \(p) .pex_as_number(trimws(p[2L])), 0),
                        vapply(parts, \(p) trimws(p[1L]), ""))
      }
      out <- tryCatch(pex_structural_psa(r$res, weights),
                      error = \(e) sub("^pex_structural_psa\\(\\): ", "", conditionMessage(e)))
      struct_res(out)
    })
    output$struct_result <- shiny::renderUI({
      s <- struct_res()
      if (is.null(s)) return(NULL)
      if (is.character(s)) return(shiny::p(class = "text-danger", s))
      sm <- summary(s)$results
      value <- attr(s, "structure_value")
      shiny::tagList(
        shiny::renderTable(data.frame(Structure = attr(s, "structures")$structure,
                                      Weight = .pex_fmt(attr(s, "structures")$weight, 3)),
                           align = "lr"),
        shiny::renderTable(data.frame(Strategy = sm$strategy,
                                      `Cost, mean` = .pex_fmt_cost(sm$cost_mean),
                                      `QALYs, mean` = .pex_fmt_small(sm$qaly_mean),
                                      check.names = FALSE), align = "lrr"),
        shiny::p(paste0("The value of knowing which structure is right: ",
                        .pex_fmt_cost(value$value[1L]), " per person at ",
                        .pex_fmt_cost(value$wtp[1L]), " per QALY; the EVPI with the ",
                        "structures averaged: ", .pex_fmt_cost(pex_evpi(s, value$wtp[1L])$evpi),
                        " per person.")))
    })
    psa_runs_outputs("psa_sub", psa_sub_res, "subgroup", "Press Run every subgroup.")
    psa <- shiny::reactive({
      r <- psa_res()
      shiny::validate(shiny::need(!is.null(r), "Press Run PSA."))
      r$res
    })
    # The scenario box follows the names of the model's scenarios
    # (update_psa_scenario()).
    shiny::observe({
      model()
      update_psa_scenario()
    })
    # The CE plane's box offers the strategies of the PSA shown, else the
    # model's, but for the comparator: a PSA made elsewhere has its own, and a
    # model's PSA keeps those it was run with, as its other cards do.
    psa_plane_choices <- NULL
    shiny::observe({
      r <- psa_res()
      m <- if (is.null(r)) model() else r$res$model
      choices <- setdiff(m$strategies$name, .pex_comparator(m))
      if (identical(choices, psa_plane_choices)) return()
      psa_plane_choices <<- choices
      current <- shiny::isolate(input$psa_intervention)
      shiny::updateSelectInput(session, "psa_intervention", choices = choices,
                               selected = if (isTRUE(current %in% choices)) {
                                 current
                               } else {
                                 utils::head(choices, 1L)
                               })
    })
    .pex_external_server(input, output, session, psa_res)
    .pex_priority_server(input, output, session)
    # Bayesian networks and influence diagrams (item 144).
    .pex_network_server(input, output, session)
    .pex_sd_server(input, output, session)
    .pex_access_server(input, output, session)
    .pex_data_server(input, output, session, model, set_model, push_grid)

    # Repeated runs of a simulation (Results > Repeated runs)
    shiny::observeEvent(input$run_rep, {
      m <- model()
      if (m$type != "des") return()
      n <- input$rep_n
      if (!is.numeric(n) || !is.finite(n) || n < 2 || n > 10000) {
        shiny::showNotification("Choose between 2 and 10,000 runs.", type = "error")
        return()
      }
      n <- round(n)
      patients <- tryCatch(.pex_parse_patients(input$rep_patients, m$settings$patients),
                           error = analysis_error)
      if (is.null(patients)) return()
      cores <- chosen_cores(input$rep_cores)
      if (is.null(cores)) return()
      start_analysis(n * length(patients), function() {
        out <- tryCatch(shiny::withProgress(pex_replicate(m, n, patients, cores = cores),
                                            message = "Running the repeated runs"),
                        error = analysis_error)
        if (!is.null(out)) rep_res(list(res = out, version = results_version()))
      }, size = mean(patients) / m$settings$patients, cores = cores)
    })
    replicate_run <- shiny::reactive({
      r <- rep_res()
      shiny::validate(shiny::need(!is.null(r), "Press Run repeated runs."))
      r$res
    })
    output$rep_note <- shiny::renderUI(stale_note(rep_res()))
    output$res_rep_table <- shiny::renderTable(.pex_replicate_table(summary(replicate_run())),
                                               align = "lllrrr")
    .pex_readout_plot(input, output, "res_rep_plot", function() {
      r <- replicate_run()
      strategy <- input$rep_strategy
      outcome <- input$rep_outcome
      shiny::validate(shiny::need(isTRUE(strategy %in% r$model$strategies$name) &&
                                    isTRUE(outcome %in% names(.pex_replicate_measures)),
                                  "Choose a result and a strategy."))
      comparator <- .pex_comparator(r$model)
      shiny::validate(shiny::need(
        strategy != comparator || outcome %in% c("cost", "qaly", "ly"),
        paste0("The comparator, ", comparator, ", has no incremental results: choose another ",
               "strategy, or its cost, QALYs or life years.")))
      pex_plot_replicate(r, outcome, strategy)
    })
    wtp_grid <- shiny::reactive({
      hi <- input$psa_wtp_max
      if (!is.numeric(hi) || !is.finite(hi) || hi <= 0) hi <- 100000
      seq(0, hi, length.out = 101)
    })
    # The scenario's warnings, then the sets of samples smaller than the PSA
    # (D127), of the base case or a scenario.
    output$psa_note <- shiny::renderUI({
      r <- psa_res()
      p <- if (!is.null(r)) r$res
      chk <- p$checks
      sets <- chk$section == "Samples"
      shiny::tagList(
        stale_note(r),
        if (!is.null(p) && .pex_psa_from_samples(p)) {
          shiny::div(class = "alert alert-light py-2", .pex_external_psa_note(r$files))
        },
        if (!is.null(p$scenario)) {
          shiny::div(class = "alert alert-light py-2",
                     paste0("This PSA is of the scenario ", p$scenario, ": the base case with ",
                            "its changes (Sensitivity > Scenarios)."),
                     if (any(!sets)) {
                       shiny::tagList("Warnings of the scenario's model:",
                                      shiny::tags$ul(lapply(chk$message[!sets], shiny::tags$li)))
                     })
        },
        if (any(sets)) {
          shiny::div(class = "alert alert-light py-2", "Samples for the PSA:",
                     shiny::tags$ul(lapply(chk$message[sets], shiny::tags$li)))
        },
        if (!is.null(pc <- attr(p, "precision"))) {
          cur <- p$model$settings$currency
          shiny::div(class = "alert alert-light py-2", paste0(
            "The PSA took ", pc$n_sim, " samples for a standard error of the mean INMB of ",
            .pex_money(pc$se, cur, 2), if (pc$reached) {
              paste0(" (target ", .pex_money(pc$target_se, cur, 2), ").")
            } else {
              paste0(", above the target of ", .pex_money(pc$target_se, cur, 2),
                     " at the most samples allowed.")
            }))
        })
    })
    output$psa_drivers <- shiny::renderUI({
      p <- psa()
      d <- tryCatch(pex_psa_drivers(p, strategy = input$psa_intervention,
                                    outcome = input$drv_outcome %||% "inmb"),
                    error = function(e) sub("^pex_psa_drivers\\(\\): ", "",
                                            conditionMessage(e)))
      if (is.character(d)) return(shiny::p(class = "text-muted", d))
      st <- attr(d, "strategies")
      r2 <- attr(d, "r2")
      d <- utils::head(d, 10L)
      shiny::tagList(
        shiny::p(paste0(st[1L], " against ", st[2L], ": the parameters explain ",
                        sprintf("%.0f%%", 100 * r2), " of the variance together.")),
        shiny::renderTable(data.frame(
          Parameter = d$parameter, `Standardized coefficient` = sprintf("%.3f", d$coefficient),
          `Variance explained alone` = sprintf("%.1f%%", 100 * d$r2_alone),
          `Lost without it` = sprintf("%.1f%%", 100 * d$r2_partial), check.names = FALSE),
          align = "lrrr"))
    })
    output$psa_summary <- shiny::renderTable({
      sm <- summary(psa())
      r <- sm$results
      pr <- sm$prob_cost_effective
      data.frame(Strategy = r$strategy,
                 `Cost, mean (95% interval)` = .pex_fmt_interval(r$cost_mean, r$cost_lower,
                                                                 r$cost_upper, 0, cost = TRUE),
                 `QALYs, mean (95% interval)` = .pex_fmt_interval(r$qaly_mean, r$qaly_lower,
                                                                  r$qaly_upper, 3, small = TRUE),
                 `Probability most cost-effective` = .pex_fmt(pr$prob, 3),
                 check.names = FALSE)
    }, caption = "At the PSA's willingness-to-pay threshold", caption.placement = "top")
    .pex_readout_plot(input, output, "psa_ce", function() {
      p <- psa()
      iv <- input$psa_intervention
      comp <- .pex_comparator(p$model)
      shiny::validate(shiny::need(!is.null(iv) && iv %in% p$strategies && iv != comp,
                                  "Choose a strategy to compare with the comparator."))
      pex_plot_ce_plane(p, iv)
    })
    # Curves with their PSA interval (item 118), computed on request: the
    # samples run again with each cycle's shares kept.
    psa_curves <- shiny::reactiveVal(NULL)
    shiny::observe({
      m <- model()
      choices <- if (m$type %in% c("markov", "psm")) c(m$states$name, "Alive") else character(0)
      keep <- intersect(shiny::isolate(input$psa_curve_which), choices)
      if (length(keep) == 0L && length(choices) > 0L) keep <- unique(c(choices[1L], "Alive"))
      shiny::updateSelectInput(session, "psa_curve_which", choices = choices, selected = keep)
    })
    shiny::observeEvent(input$psa_curves_run, {
      psa <- fresh(psa_res())
      if (is.null(psa)) {
        shiny::showNotification("Run the PSA first.", type = "warning")
        return()
      }
      out <- tryCatch(shiny::withProgress(message = "Running the samples again", value = 0.5,
                                          pex_psa_curves(psa)),
                      error = function(e) conditionMessage(e))
      psa_curves(list(res = out, version = results_version()))
    })
    .pex_readout_plot(input, output, "psa_curves", function() {
      cv <- fresh(psa_curves())
      shiny::validate(shiny::need(!is.null(cv), "Run the PSA, then draw the curves."),
                      shiny::need(!is.character(cv), if (is.character(cv)) cv))
      which <- intersect(input$psa_curve_which, unique(cv$curve))
      pex_plot_psa_curves(cv, if (length(which) > 0L) which)
    })
    .pex_readout_plot(input, output, "psa_ceac", function() {
      p <- psa()
      pex_plot_ceac(pex_ceac(p, wtp_grid()), currency = p$model$settings$currency)
    })
    shiny::observe({
      r <- psa_res()
      pars <- if (is.null(r)) character(0) else colnames(r$res$params) %||% character(0)
      current <- shiny::isolate(input$psa_more_param)
      shiny::updateSelectInput(session, "psa_more_param", choices = pars,
                               selected = if (isTRUE(current %in% pars)) current else
                                 utils::head(pars, 1L))
    })
    .pex_readout_plot(input, output, "psa_more", function() {
      p <- psa()
      kind <- input$psa_more_kind %||% "inmb"
      if (kind == "nb") return(pex_plot_net_benefit(p))
      if (kind %in% c("cost", "qaly")) return(pex_plot_psa_distribution(p, kind))
      iv <- input$psa_intervention
      shiny::validate(shiny::need(!is.null(iv) && iv %in% p$strategies &&
                                    iv != .pex_comparator(p$model),
                                  "Choose a strategy on the plane's card."))
      if (kind == "scatter") {
        par <- input$psa_more_param
        shiny::validate(shiny::need(isTRUE(par %in% colnames(p$params)),
                                    "This PSA has no sampled input to show."))
        return(pex_plot_psa_scatter(p, par, "inmb", iv))
      }
      if (startsWith(kind, "extreme")) {
        share <- input$psa_extreme_share
        shiny::validate(shiny::need(is.numeric(share) && isTRUE(share > 0 && share <= 0.5),
                                    "Choose a share of the samples above 0 and at most 0.5."))
        ex <- tryCatch(pex_psa_extremes(p, "inmb", iv, share = share,
                                        side = sub("^extreme_", "", kind)),
                       error = function(e) conditionMessage(e))
        shiny::validate(shiny::need(!is.character(ex), sub("^pex_[a-z_]+\\(\\): ", "", ex)))
        return(graphics::plot(ex))
      }
      pex_plot_psa_distribution(p, kind, iv)
    })
    .pex_readout_plot(input, output, "psa_onepage", function() {
      p <- psa()
      iv <- input$psa_intervention
      shiny::validate(shiny::need(!is.null(iv) && iv %in% p$strategies &&
                                    iv != .pex_comparator(p$model),
                                  "Choose a strategy on the plane's card."))
      d <- dsa_res()
      dsa <- if (!is.null(d) && identical(d$version, results_version())) d$res
      pex_plot_summary(p, dsa, intervention = iv)
    }, height = 860)
    # Prices (D264), for the PSA as it ran: computed on the button, cleared
    # by a new PSA.
    price_res <- shiny::reactiveVal(NULL)
    shiny::observeEvent(psa_res(), price_res(NULL), ignoreNULL = FALSE)
    shiny::observeEvent(input$price_run, {
      p <- psa()
      parts <- trimws(strsplit(input$price_wtp %||% "", ",", fixed = TRUE)[[1L]])
      wtp <- if (all(!nzchar(parts))) NULL else .pex_as_number(parts[nzchar(parts)])
      price_res(tryCatch(pex_price_curve(p, input$price_param, wtp = wtp),
                         error = function(e) sub("^pex_price_curve\\(\\): ", "",
                                                 conditionMessage(e))))
    })
    output$price_text <- shiny::renderUI({
      x <- price_res()
      if (is.null(x)) return(NULL)
      if (is.character(x)) return(shiny::p(class = "text-danger", x))
      shiny::tags$pre(paste(utils::capture.output(print(x)), collapse = "\n"))
    })
    .pex_readout_plot(input, output, "price_plot", function() {
      x <- price_res()
      shiny::validate(shiny::need(inherits(x, "pex_price_curve"),
                                  "Choose the price and press Show the prices."))
      plot(x)
    })
    # The budget impact of the samples, with the budget table and the cost
    # categories as they are now: they change no result, so they may have
    # changed since the PSA ran (D94).
    output$psa_has_budget <- function(...) {
      r <- psa_res()
      !is.null(r) && !.pex_psa_from_samples(r$res) && r$res$model$type != "des" &&
        model()$type != "des" && nrow(model()$budget) > 0L
    }
    shiny::outputOptions(output, "psa_has_budget", suspendWhenHidden = FALSE)
    psa_budget <- shiny::reactive({
      p <- psa()
      all_categories <- p$model$cost_categories$name
      cats <- .pex_budget_choice(analysis()$budget_categories, all_categories)
      shiny::validate(shiny::need(length(cats) > 0L || length(all_categories) == 0L,
                                  "Tick at least one cost category."))
      out <- .pex_analysis_budget(p, model(), if (length(cats) > 0L) cats)
      shiny::req(!is.null(out))
      if (is.character(out)) shiny::validate(out)
      out
    })
    output$psa_budget <- shiny::renderTable(.pex_budget_psa_table(psa_budget()),
                                            align = "rrrrrr")
    .pex_readout_plot(input, output, "psa_budget_plot", \() pex_plot_budget_impact(psa_budget()))
    # Value of information for the people the decision affects (D56). A blank
    # number of people gives values per person.
    voi <- shiny::reactive({
      people <- input$voi_people
      if (!isTRUE(is.finite(people))) {
        return(list(population = 1, note = paste(
          "Values are per person. Enter the people treated each year to see them for",
          "everyone the decision affects.")))
      }
      years <- input$voi_years
      rate <- input$voi_discount
      own_rate <- isTRUE(is.finite(rate))
      # The default is the rate for costs of the model the PSA ran: a
      # scenario's when the PSA is of a scenario (D92), and none for a PSA
      # made elsewhere, which has no model.
      scenario <- psa_res()$res$scenario
      elsewhere <- !is.null(psa_res()) && .pex_psa_from_samples(psa_res()$res)
      rate <- if (own_rate) {
        rate / 100
      } else if (elsewhere) {
        0
      } else if (is.null(scenario)) {
        model()$settings$discount_costs
      } else {
        pex_apply_scenario(psa_res()$res$model, scenario)$settings$discount_costs
      }
      problems <- c(
        if (people < 0) "the people treated each year must be 0 or more",
        if (!isTRUE(is.finite(years) && years >= 1 && years <= 1000 &&
                    years == round(years))) {
          "the years must be a whole number from 1 to 1,000"
        },
        if (!isTRUE(rate >= 0)) "the discount rate must be 0% or more")
      if (length(problems) > 0L) {
        return(list(population = 1, problems = problems, note = paste0(
          "Values are per person: ", paste(problems, collapse = "; "), ".")))
      }
      pop <- pex_population(people, years, rate)
      list(population = pop, note = paste0(
        "Population: ", .pex_fmt(pop, 0), " people (", .pex_num_label(people, 6),
        " a year for ", years, if (years == 1) " year" else " years", ", discounted at ",
        .pex_num_label(100 * rate, 4), "% a year",
        if (own_rate) {
          NULL
        } else if (elsewhere) {
          ": a PSA made elsewhere has no rate for costs, so give one under Discount rate"
        } else {
          paste0(", the ", if (is.null(scenario)) "model" else "scenario", "'s rate for costs")
        }, ")."))
    })
    voi_population <- shiny::reactive(voi()$population)
    output$voi_note <- shiny::renderUI({
      v <- voi()
      r <- psa_res()
      evpi <- NULL
      if (!is.null(r)) {
        st <- r$res$model$settings
        e <- pex_evpi(r$res, st$wtp)$evpi
        evpi <- paste0(" EVPI at ", .pex_money(st$wtp, st$currency), " per QALY: ",
                       .pex_money(e, st$currency, 2), " per person",
                       if (v$population != 1) {
                         paste0(", ", .pex_money(e * v$population, st$currency),
                                " for the population")
                       }, ".")
      }
      shiny::p(v$note, evpi)
    })
    .pex_readout_plot(input, output, "psa_evpi", function() {
      p <- psa()
      pex_plot_evpi(pex_evpi(p, wtp_grid(), voi_population()),
                    currency = p$model$settings$currency)
    })
    .pex_readout_plot(input, output, "psa_loss", function() {
      p <- psa()
      pex_plot_expected_loss(pex_expected_loss(p, wtp_grid(), voi_population()),
                             currency = p$model$settings$currency)
    })
    # The groups come from the current model, so editing them keeps the PSA;
    # a PSA of an earlier version of the model keeps its own parameters and
    # groups.
    evppi_targets <- shiny::reactive({
      p <- psa()
      current <- isTRUE(psa_res()$version == results_version())
      .pex_evppi_targets(if (current) model() else p$model, p$n_sim)
    })
    # With standard errors when the box is ticked (D108), which take longer.
    psa_evppi <- shiny::reactive({
      p <- psa()
      targets <- evppi_targets()$targets
      method <- if (isTRUE(input$evppi_method %in% c("linear", "binning", "mars", "bart",
                                                     "inla"))) {
        input$evppi_method
      } else {
        "regression"
      }
      if (method != "regression") {
        # Binning is for single parameters: groups are left out.
        if (method == "binning") targets <- Filter(\(g) length(g) == 1L, targets)
        return(pex_evppi(p, parameters = targets, method = method))
      }
      if (!isTRUE(input$evppi_se)) return(pex_evppi(p, parameters = targets))
      shiny::withProgress(pex_evppi(p, parameters = targets, se = TRUE),
                          message = "Estimating the standard errors")
    })
    output$psa_evppi_note <- shiny::renderUI({
      ev <- psa_evppi()
      note <- c(.pex_evppi_note(evppi_targets()$left_out, psa()$n_sim, ev),
                if (!is.null(ev[["se"]])) {
                  paste("The lines across the bars span 1.96 standard errors either side of",
                        "each estimate: how precisely the samples determine it, not how far it",
                        "may be from the true value.")
                },
                if (any(is.na(ev[["se"]]))) {
                  paste("A group of five or more parameters, estimated by Gaussian process",
                        "regression, has no standard error.")
                })
      if (length(note) > 0L) shiny::p(class = "text-muted", paste(note, collapse = " "))
    })
    voi_evppi <- shiny::reactive(.pex_voi_population(psa_evppi(), "evppi", voi_population()))
    .pex_readout_plot(input, output, "psa_evppi", function() {
      pex_plot_evppi(voi_evppi(), currency = psa()$model$settings$currency)
    })
    output$evppi_table <- shiny::renderTable(
      .pex_evppi_table(voi_evppi()),
      align = function() if (is.null(psa_evppi()[["se"]])) "llr" else "llrr")
    # The value of a study (D106). The parameters offered follow the PSA and
    # the design; a choice still offered is kept.
    shown_evsi_choices <- NULL
    shiny::observe({
      r <- psa_res()
      design <- input$evsi_design %||% "binary"
      choices <- if (is.null(r)) character(0) else .pex_evsi_choices(r$res, design)
      if (identical(choices, shown_evsi_choices)) return()
      shown_evsi_choices <<- choices
      first <- shiny::isolate(input$evsi_parameter)
      if (!isTRUE(first %in% choices)) first <- utils::head(choices, 1L)
      second <- shiny::isolate(input$evsi_parameter2)
      if (!isTRUE(second %in% choices) || identical(second, first)) {
        second <- utils::head(c(setdiff(choices, first), choices), 1L)
      }
      shiny::updateSelectInput(session, "evsi_parameter", choices = choices,
                               selected = if (length(first) > 0L) first else character(0))
      shiny::updateSelectInput(session, "evsi_parameter2", choices = choices,
                               selected = if (length(second) > 0L) second else character(0))
    })
    # The EVSI per person of the PSA shown, estimated on request: a study
    # needs all its choices first.
    shiny::observeEvent(input$run_evsi, {
      r <- psa_res()
      if (is.null(r)) {
        shiny::showNotification("Run the PSA first.", type = "error", duration = 10)
        return()
      }
      design <- input$evsi_design %||% "binary"
      one <- \(v) length(v) == 1L && !is.na(v) && nzchar(v)
      groups <- .pex_evsi_groups[[design]]
      pars <- c(input$evsi_parameter, if (groups == 2L) input$evsi_parameter2)
      n <- tryCatch(.pex_parse_patients(input$evsi_n, eval(formals(pex_evsi)$n), "people", 1e6),
                    error = \(e) conditionMessage(e))
      sd <- if (design %in% .pex_evsi_sd_designs) input$evsi_sd
      followup <- if (design %in% .pex_evsi_followup_designs) input$evsi_followup
      rate <- if (design == "trial_survival") input$evsi_rate
      problem <- if (!all(vapply(pars, one, logical(1))) || length(pars) != groups) {
        "Choose the parameters of the study."
      } else if (design %in% .pex_evsi_sd_designs && !isTRUE(sd > 0)) {
        "Give the standard deviation of one measurement, a number above 0."
      } else if (design %in% .pex_evsi_followup_designs && !isTRUE(followup > 0)) {
        "Give the years each person is followed, a number above 0."
      } else if (design == "trial_survival" && !isTRUE(rate > 0)) {
        "Give the comparator group's event rate per year, a number above 0."
      } else if (is.character(n)) {
        n
      } else if (length(n) > 20L) {
        "Give at most 20 numbers of people."
      }
      if (!is.null(problem)) {
        shiny::showNotification(problem, type = "error", duration = 10)
        return()
      }
      out <- tryCatch(
        shiny::withProgress(pex_evsi(r$res, pars, design, n, sd = sd,
                                     se = isTRUE(input$evsi_se) &&
                                       identical(input$evsi_method %||% "regression",
                                                 "regression"),
                                     followup = followup, rate = rate,
                                     method = input$evsi_method %||% "regression"),
                            message = "Estimating the value of the study"),
        error = function(e) {
          shiny::showNotification(conditionMessage(e), type = "error", duration = 10)
          NULL
        })
      if (!is.null(out)) evsi_res(list(res = out, psa = r))
    })
    output$evsi_check <- shiny::renderPlot({
      p <- psa()
      par <- input$evsi_parameter
      shiny::validate(shiny::need(isTRUE(par %in% colnames(p$params)),
                                  "Choose the study's parameter."))
      chk <- tryCatch(pex_voi_check(p, par), error = function(e) conditionMessage(e))
      shiny::validate(shiny::need(!is.character(chk), sub("^pex_[a-z_]+\\(\\): ", "", chk)))
      plot(chk)
    }, height = 520)
    # Shown while the PSA it was estimated from is the one shown.
    evsi_current <- shiny::reactive({
      e <- evsi_res()
      if (!is.null(e) && identical(e$psa, psa_res())) e$res
    })
    voi_evsi <- shiny::reactive({
      psa()
      e <- evsi_current()
      shiny::validate(shiny::need(!is.null(e), "Press Estimate."))
      .pex_voi_population(e, "evsi", voi_population())
    })
    output$evsi_note <- shiny::renderUI({
      e <- evsi_current()
      if (is.null(e)) return(NULL)
      e <- voi_evsi()
      population <- attr(e, "population")
      note <- c(.pex_evsi_note(e),
                if (!is.null(e[["se"]])) {
                  paste("The band around the line spans 1.96 standard errors either side of",
                        "each estimate: how precisely the samples determine it, not how far it",
                        "may be from the true value.")
                })
      cur <- psa()$model$settings$currency
      shiny::tagList(
        shiny::p(paste0("EVSI at ", .pex_money(attr(e, "wtp"), cur), " per QALY of a study of ",
                        .pex_evsi_study(e), ". The EVPPI of its ",
                        if (length(attr(e, "parameters")) == 1L) "parameter" else "parameters",
                        ": ", .pex_money(attr(e, "evppi"), cur, if (population == 1) 2 else 0),
                        if (population == 1) " per person" else " for the population", ".")),
        if (length(note) > 0L) shiny::p(class = "text-muted", paste(note, collapse = " ")))
    })
    .pex_readout_plot(input, output, "psa_evsi", function() {
      pex_plot_evsi(voi_evsi(), currency = psa()$model$settings$currency)
    })
    output$evsi_table <- shiny::renderTable(
      .pex_evsi_table(voi_evsi()),
      align = function() if (is.null(voi_evsi()[["se"]])) "rrr" else "rrrr")
    # The 95% interval of a cost from its two boxes (D109): NULL when both are
    # blank, NA when only one is given, else the two ends.
    cost_interval <- function(low, high) {
      given <- c(isTRUE(is.finite(low)), isTRUE(is.finite(high)))
      if (!any(given)) NULL else if (!all(given)) NA else c(low, high)
    }
    # The net benefit of the study shown (D107), for the population under Value
    # of information: the result, or what it still needs.
    enbs_state <- shiny::reactive({
      e <- evsi_current()
      population <- voi_population()
      setup <- input$enbs_setup
      per_person <- input$enbs_per_person
      setup_range <- cost_interval(input$enbs_setup_low, input$enbs_setup_high)
      per_person_range <- cost_interval(input$enbs_per_person_low, input$enbs_per_person_high)
      problem <- if (is.null(e)) {
        "Estimate the value of a study first (Value of a study)."
      } else if (length(voi()$problems) > 0L) {
        paste0("Under Value of information, ", paste(voi()$problems, collapse = "; "), ".")
      } else if (population == 1) {
        paste("Give the people treated a year under Value of information: a study's cost is",
              "weighed against its value for everyone the decision affects.")
      } else if (population == 0) {
        paste("With a population of 0 under Value of information, no study is worth more",
              "than its cost.")
      } else if (!isTRUE(is.finite(setup)) || !isTRUE(is.finite(per_person))) {
        "Give the study's costs: to set it up and per person."
      } else if (setup < 0 || per_person < 0) {
        "The costs must be 0 or more."
      } else if (identical(setup_range, NA)) {
        "Give both ends of the 95% interval of the setup cost, or neither."
      } else if (!is.null(setup_range) && !.pex_cost_range_ok(setup_range, setup)) {
        paste("The 95% interval of the setup cost must run from a cost of 0 or more to one at",
              "least as high, and hold the setup cost.")
      } else if (identical(per_person_range, NA)) {
        "Give both ends of the 95% interval of the cost per person, or neither."
      } else if (!is.null(per_person_range) &&
                 !.pex_cost_range_ok(per_person_range, per_person)) {
        paste("The 95% interval of the cost per person must run from a cost of 0 or more to",
              "one at least as high, and hold the cost per person.")
      } else if (isTRUE(input$enbs_smooth) && length(unique(e$n)) < 4L) {
        paste("Smoothing the ENBS needs four sizes or more: give more numbers of people under",
              "Value of a study, or untick Smooth.")
      }
      if (!is.null(problem)) return(list(problem = problem))
      list(res = pex_enbs(e, setup, per_person, population, setup_cost_range = setup_range,
                          cost_per_person_range = per_person_range,
                          smooth = isTRUE(input$enbs_smooth)))
    })
    enbs_shown <- shiny::reactive({
      psa()
      s <- enbs_state()
      shiny::validate(shiny::need(is.null(s$problem), s$problem))
      s$res
    })
    output$enbs_note <- shiny::renderUI({
      en <- enbs_state()$res
      if (is.null(en)) return(NULL)
      cur <- psa()$model$settings$currency
      note <- c(.pex_evsi_note(en),
                if (!is.null(en[["enbs_sd"]])) {
                  paste("The bands span 1.96 standard deviations either side of the cost and of",
                        "the ENBS, from the costs' intervals and the population EVSI's standard",
                        "errors when given; the probability that a size is worth its cost is that",
                        "of an ENBS above 0 under a normal distribution.")
                } else if (!is.null(en[["se"]])) {
                  paste("The band around the ENBS spans 1.96 standard errors of the population",
                        "EVSI either side (the costs are known).")
                },
                if (!is.null(attr(en, "smooth"))) {
                  paste("The line is the ENBS smoothed over the sizes, and the dots the ENBS of",
                        "each size estimated; the best size is read off the line.")
                })
      shiny::tagList(
        shiny::p(paste0("ENBS at ", .pex_money(attr(en, "wtp"), cur), " per QALY of a study of ",
                        .pex_evsi_study(en), ", for a population of ",
                        .pex_fmt(attr(en, "population"), 0), " people. ",
                        .pex_enbs_costs_text(en, \(v) .pex_cost_text(v, cur)))),
        shiny::p(paste(.pex_enbs_best_text(en, \(v) .pex_money(v, cur)), collapse = " ")),
        if (length(note) > 0L) shiny::p(class = "text-muted", paste(note, collapse = " ")))
    })
    .pex_readout_plot(input, output, "psa_enbs", function() {
      pex_plot_enbs(enbs_shown(), currency = psa()$model$settings$currency)
    })
    output$enbs_table <- shiny::renderTable(.pex_enbs_table(enbs_shown()), align = "r")
    psa_conv <- shiny::reactive(pex_convergence(psa()))
    .pex_readout_plot(input, output, "psa_conv", function() {
      pex_plot_convergence(psa_conv(), currency = psa()$model$settings$currency)
    })
    output$psa_conv_note <- shiny::renderUI({
      conv <- psa_conv()
      if (nrow(conv) == 0L) return(NULL)
      cur <- psa()$model$settings$currency
      last <- conv[conv$n == max(conv$n), , drop = FALSE]
      interval <- ifelse(is.na(last$lower), "", paste0(
        " (", .pex_fmt(last$lower, 0), " to ", .pex_fmt(last$upper, 0), ")"))
      shiny::p(paste0("Mean INMB against ", attr(conv, "comparator"), " at ",
                      .pex_money(attr(conv, "wtp"), cur), " per QALY after ",
                      format(max(conv$n), big.mark = ","), " samples, with 95% Monte ",
                      "Carlo ", if (nrow(last) == 1L) "interval: " else "intervals: ",
                      paste0(last$strategy, " ", .pex_money(last$inmb, cur), interval,
                             collapse = "; "), "."))
    })

    # Downloads
    file_stub <- function() {
      nm <- gsub("[^A-Za-z0-9_-]+", "_", model()$name)
      if (!nzchar(gsub("_", "", nm))) "pexeasy_model" else nm
    }
    # Confidential values (D277) are left out of saved files and scripts when
    # asked; otherwise a note says the file holds them.
    shared_model <- function(m) {
      n <- sum(m$parameters$confidential %in% TRUE)
      if (n == 0L) return(m)
      if (isTRUE(input$hide_confidential)) return(pex_redact(m))
      shiny::showNotification(paste0(
        "This file holds ", n, " confidential ", if (n == 1L) "value" else "values",
        ": tick 'Leave confidential values out' on the Save page before sharing it."),
        type = "warning", duration = 12, session = session)
      m
    }
    # Save model, the Save button of the navigation bar and the web version's
    # dialogue for running a simulation (D146) save the same file, which is
    # then the model as last saved.
    # The file also keeps the display choices and page 6a's data and choices
    # (D83, D77), and says when it holds patient data; links leave them out.
    # The saved file's text, and a note when it holds page 6a's patient data.
    file_text <- function(m) {
      app <- list(inputs = .pex_input_values(input, .pex_session_inputs),
                  survival = fit_page$session_part(),
                  results = if (!isFALSE(input$keep_results)) kept_results_part(m))
      app <- app[!vapply(app, is.null, logical(1))]
      d <- app$survival$file
      if (!is.null(d)) {
        shiny::showNotification(paste0(
          "This file also holds the patient data of page 6a (",
          format(nrow(d), big.mark = ","), if (nrow(d) == 1L) " row" else " rows", " of ",
          app$survival$file_name, "): share it only where those data may go. Links ",
          "leave them out."), type = "warning", duration = 15, session = session)
      }
      .pex_session_json(shared_model(m), app)
    }
    for (id in c("dl_json", "dl_json_nav", "dl_json_run")) {
      output[[id]] <- shiny::downloadHandler(
        filename = function() paste0(file_stub(), ".json"),
        content = function(file) {
          m <- full_model()
          writeLines(enc2utf8(file_text(m)), file, useBytes = TRUE)
          saved_model(m)
        })
    }
    # A file locked with a password (item 251): the browser locks the text
    # and saves the file, then says so (lock_saved).
    locking <- NULL
    shiny::observeEvent(input$lock_save, {
      locking <<- full_model()
      session$sendCustomMessage("pex-lock-save", list(json = file_text(locking),
                                                      name = paste0(file_stub(), ".json")))
    })
    shiny::observeEvent(input$lock_saved, {
      if (!is.null(locking)) saved_model(locking)
      locking <<- NULL
      shiny::showNotification("The locked file is saved. Keep its password safe.",
                              type = "message")
    })
    # The script of a simulation with errors cannot be written: the file
    # says why.
    for (id in c("dl_r", "dl_r_run", "dl_r_all")) {
      local({
        all <- id == "dl_r_all"
        output[[id]] <- shiny::downloadHandler(
          filename = function() paste0(file_stub(), if (all) "_all", ".R"),
          content = function(file) {
            tryCatch(pex_to_r_script(shared_model(full_model()), path = file, all = all),
                     error = function(e) failed_download(file, "R script", e, "text"))
          })
      })
    }
    # What the model gives for each item of CHEERS 2022 (D189).
    # The summary in plain words (D320), from the base case and the PSA.
    lay_blocks <- shiny::reactive({
      Filter(Negate(is.null), .pex_lay_blocks(model(), need_results(), fresh(psa_res())))
    })
    output$lay_preview <- shiny::renderUI({
      shiny::div(class = "pex-lay", shiny::HTML(.pex_doc_html_body(lay_blocks()[-1L])))
    })
    lay_download <- function(format, extension) {
      shiny::downloadHandler(
        filename = function() paste0(file_stub(), "_plain_summary.", extension),
        content = function(file) {
          pex_lay_summary(model(), results = base_run()$results, psa = fresh(psa_res()),
                          file = file, format = format)
        })
    }
    output$dl_lay_docx <- lay_download("docx", "docx")
    output$dl_lay_html <- lay_download("html", "html")
    output$dl_lay_md <- lay_download("markdown", "md")
    # The submission tables (D321), with the analyses that have run.
    sub_download <- function(format, extension) {
      shiny::downloadHandler(
        filename = function() paste0(file_stub(), "_submission_tables.", extension),
        content = function(file) {
          pex_submission_tables(model(), results = base_run()$results, psa = fresh(psa_res()),
                                dsa = fresh(dsa_res()), scenarios = fresh(scen_res()),
                                file = file, format = format)
        })
    }
    output$dl_sub_docx <- sub_download("docx", "docx")
    output$dl_sub_html <- sub_download("html", "html")
    output$dl_sub_md <- sub_download("markdown", "md")
    # The expected results (item 128), checked against the base case.
    expected_now <- shiny::reactive({
      m <- model()
      r <- base_run()$results
      if (nrow(m$expected) == 0L || is.null(r)) return(NULL)
      tryCatch(pex_check_expected(m, r), error = \(e) NULL)
    })
    output$expected_title <- shiny::renderText({
      n <- nrow(model()$expected)
      x <- expected_now()
      paste0("Expected results (", n,
             if (!is.null(x)) paste0(", ", sum(x$holds), " hold"), ")")
    })
    output$expected_check <- shiny::renderUI({
      x <- expected_now()
      if (is.null(x)) return(NULL)
      bad <- which(!x$holds)
      if (length(bad) == 0L) {
        return(shiny::p(class = "text-success small",
                        paste0("All ", nrow(x), " expected results hold.")))
      }
      shiny::div(class = "alert alert-warning small py-2",
                 shiny::strong(paste0(length(bad), " of ", nrow(x),
                                      " expected results do not hold:")),
                 shiny::tags$ul(lapply(bad, function(k) {
                   shiny::tags$li(paste0(x$outcome[k], " of ", x$strategy[k], ": expected ",
                                         format(signif(x$expected[k], 8)), ", now ",
                                         if (is.finite(x$result[k])) {
                                           format(signif(x$result[k], 8))
                                         } else {
                                           "not computed"
                                         }))
                 })))
    })
    shiny::observeEvent(input$expected_keep, {
      r <- shiny::isolate(base_run())$results
      if (is.null(r)) {
        shiny::showNotification("Run the base case first; it has no results now.",
                                type = "warning")
        return()
      }
      m <- tryCatch(pex_set_expected(shiny::isolate(model()), r), error = identity)
      if (inherits(m, "error")) {
        shiny::showNotification(conditionMessage(m), type = "error")
        return()
      }
      set_model(m)
    })
    output$review_title <- shiny::renderText({
      n <- model()$review_notes
      open <- sum(n$status == "open")
      paste0("Review notes (", nrow(n), if (nrow(n)) paste0(", ", open, " open"), ")")
    })
    output$dl_slides <- shiny::downloadHandler(
      filename = function() paste0(file_stub(), "_slides.pptx"),
      content = function(file) {
        pex_slides(model(), file, results = base_run()$results, psa = fresh(psa_res()),
                   dsa = fresh(dsa_res()), scenarios = fresh(scen_res()))
      })
    # The checklist chosen (D319): CHEERS 2022, Philips or AdViSHE.
    cheers <- shiny::reactive({
      switch(input$chk_which %||% "cheers", philips = pex_philips(model()),
             advishe = pex_advishe(model()), pex_cheers(model()))
    })
    output$cheers_table <- shiny::renderTable({
      x <- cheers()
      label <- c(model = "Model", partly = "Partly", results = "Results", authors = "Authors")
      data.frame(Item = x$item, Topic = x$topic, Source = unname(label[x$source]),
                 Note = x$note, check.names = FALSE)
    }, align = "rlll")
    output$dl_cheers <- shiny::downloadHandler(
      filename = function() paste0(file_stub(), "_", input$chk_which %||% "cheers", ".csv"),
      content = function(file) .pex_write_csv(as.data.frame(unclass(cheers())), file))

    output$dl_results <- shiny::downloadHandler(
      filename = function() paste0(file_stub(), "_results.csv"),
      content = function(file) {
        note <- web_note()
        if (!is.null(note)) return(writeLines(note, file))
        if (is_des()) simulate()
        res <- base_run()$results
        if (is.null(res)) {
          writeLines("The model has errors; fix them to export results.", file)
        } else {
          .pex_write_csv(res$summary, file)
        }
      })
    # Each sample's parameters and results, for the PSA of this version of
    # the model only.
    output$dl_psa_samples <- shiny::downloadHandler(
      filename = function() {
        r <- psa_res()
        if (!is.null(r) && .pex_psa_from_samples(r$res)) return("psa_made_elsewhere_samples.csv")
        .pex_psa_samples_file(file_stub(), r$res$scenario)
      },
      content = function(file) {
        r <- psa_res()
        if (is.null(r)) {
          writeLines("Run the PSA first to download its samples.", file)
        } else if (isTRUE(r$version != results_version())) {
          writeLines(paste("The model has changed since the PSA was run. Run it again to",
                           "download its samples."), file)
        } else {
          # A PSA made elsewhere may have a parameter with the name of another
          # column, which as.data.frame() refuses.
          out <- tryCatch(as.data.frame(r$res), error = conditionMessage)
          if (is.character(out)) writeLines(out, file) else .pex_write_csv(out, file)
        }
      })
    output$dl_patients <- shiny::downloadHandler(
      filename = function() paste0(file_stub(), "_patients.csv"),
      content = function(file) {
        note <- web_note()
        if (!is.null(note)) return(writeLines(note, file))
        res <- if (is_des() && simulate()) base_run()$results
        if (is.null(res)) {
          writeLines("The simulation has errors; fix them to export the patient data.", file)
        } else {
          .pex_write_csv(res$patients, file)
        }
      })
    # Only analyses of the current version of the model go in the report and
    # the methods.
    fresh <- function(r) if (!is.null(r) && isTRUE(r$version == results_version())) r$res
    # The analyses kept in a saved file while they are current (item 140): the
    # PSA, DSA, scenarios and a simulation's base case.
    kept_results_part <- function(m) {
      r <- sim_res()
      sim <- if (!is.null(r) && !is.null(r$out) && identical(r$inputs, .pex_des_run_inputs(
        .pex_without_excluded(model(), "Strategies")))) {
        list(out = r$out, run_checks = r$run_checks, seconds = r$seconds)
      }
      tryCatch(.pex_results_part(m, list(psa = fresh(psa_res()), dsa = fresh(dsa_res()),
                                         scenarios = fresh(scen_res()), simulation = sim)),
               error = \(e) NULL)
    }
    # The value of a study and its net benefit go with their PSA, while that
    # is current.
    current_evsi <- \() if (!is.null(fresh(psa_res()))) evsi_current()
    current_enbs <- \() if (!is.null(fresh(psa_res()))) enbs_state()$res
    # A calibration goes in while it is current (cal_current()).
    current_calibration <- function() if (isTRUE(cal_current())) cal_res()$res
    # Prices go with their PSA while it is current, the headroom with the
    # model's results, and the value of implementation is worked out from the
    # shares entered (D235).
    current_price <- function() {
      x <- price_res()
      if (!is.null(fresh(psa_res())) && inherits(x, "pex_price_curve")) x
    }
    current_headroom <- function() {
      x <- fresh(hr_res())
      if (is.data.frame(x)) x
    }
    current_implementation <- function() {
      x <- tryCatch(implementation(), error = function(e) NULL)
      if (is.data.frame(x)) x
    }
    # The workbook (D227) holds the inputs whatever their state; the results
    # when the model has them, and else says why on its About sheet.
    output$dl_xlsx <- shiny::downloadHandler(
      filename = function() paste0(file_stub(), ".xlsx"),
      content = function(file) {
        tryCatch({
          note <- web_note()
          res <- NULL
          if (is.null(note)) {
            if (is_des()) simulate()
            res <- base_run()$results
            if (is.null(res)) note <- "The model has errors; fix them to export results."
          }
          writeBin(.pex_xlsx_workbook(full_model(), res, dsa = fresh(dsa_res()),
                                      scenarios = fresh(scen_res()), psa = fresh(psa_res()),
                                      note = note,
                                      extra = list(psa_scenarios = fresh(psa_all_res()),
                                                   psa_subgroups = fresh(psa_sub_res()),
                                                   subgroups = fresh(sg_res()),
                                                   dcea = fresh(dcea_res()),
                                                   price_curve = current_price(),
                                                   headroom = current_headroom(),
                                                   implementation = current_implementation(),
                                                   mdp = mdp_now())),
                 file)
        }, error = function(e) {
          shiny::showNotification(conditionMessage(e), type = "error", duration = 10)
          writeBin(.pex_xlsx(list(About = data.frame(
            Item = "Not written", Value = conditionMessage(e)))), file)
        })
      })
    # The live workbook (D384): the same workbook with sheets of Excel formulas
    # that compute the base case, and the DSA and PSA run here re-run by data
    # tables. A model it cannot write gets the message. A workbook with macro
    # functions is an .xlsm, so it is built when its name is asked for.
    live_workbook <- function() {
      tryCatch({
        note <- web_note()
        if (!is.null(note)) stop(note, call. = FALSE)
        res <- base_run()$results
        if (is.null(res)) stop("The model has errors; fix them to write the live workbook.",
                               call. = FALSE)
        .pex_xlsx_workbook(full_model(), res, dsa = fresh(dsa_res()),
                           scenarios = fresh(scen_res()), psa = fresh(psa_res()),
                           extra = list(dcea = fresh(dcea_res()), mdp = mdp_now(),
                                        evsi = evsi_current(), twoway = fresh(tw_res()),
                                        threshold = fresh(th_res()),
                                        subgroups = fresh(sg_res())),
                           live = TRUE)
      }, error = function(e) {
        shiny::showNotification(conditionMessage(e), type = "error", duration = 10)
        .pex_xlsx(list(About = data.frame(Item = "Not written", Value = conditionMessage(e))))
      })
    }
    live_cache <- new.env(parent = emptyenv())
    output$dl_xlsx_live <- shiny::downloadHandler(
      filename = function() {
        live_cache$bytes <- live_workbook()
        paste0(file_stub(), "-live",
               if (isTRUE(attr(live_cache$bytes, "macros"))) ".xlsm" else ".xlsx")
      },
      content = function(file) {
        bytes <- live_cache$bytes %||% live_workbook()
        live_cache$bytes <- NULL
        writeBin(as.vector(bytes), file)
      })
    # The workbook's tables as JSON (item 235).
    output$dl_results_json <- shiny::downloadHandler(
      filename = function() paste0(file_stub(), "-results.json"),
      content = function(file) {
        tryCatch({
          note <- web_note()
          res <- NULL
          if (is.null(note)) {
            if (is_des()) simulate()
            res <- base_run()$results
            if (is.null(res)) note <- "The model has errors; fix them to export results."
          }
          writeLines(.pex_results_json(full_model(), res, fresh(dsa_res()), fresh(scen_res()),
                                       fresh(psa_res()), note,
                                       list(psa_scenarios = fresh(psa_all_res()),
                                            psa_subgroups = fresh(psa_sub_res()),
                                            dcea = fresh(dcea_res()),
                                            price_curve = current_price(),
                                            headroom = current_headroom(),
                                            implementation = current_implementation())),
                     file, useBytes = TRUE)
        }, error = function(e) {
          shiny::showNotification(conditionMessage(e), type = "error", duration = 10)
          writeLines(paste0("{\"error\": ", jsonlite::toJSON(conditionMessage(e),
                                                              auto_unbox = TRUE), "}"), file)
        })
      })
    # When a report or the methods cannot be written, the file says why, as
    # the notification does.
    # What could not be written, in a file of the format asked for ("html",
    # "docx", or else text).
    failed_download <- function(file, what, e, format = "html") {
      shiny::showNotification(conditionMessage(e), type = "error", duration = 10)
      if (format == "docx") {
        page <- c(paste0("<p>The ", what, " could not be written:</p>"),
                  paste0("<p>", .pex_xml(conditionMessage(e)), "</p>"))
        return(writeBin(.pex_docx(page, paste("No", what)), file))
      }
      text <- if (format == "html") {
        c("<!DOCTYPE html>", "<meta charset=\"utf-8\">", paste0("<title>No ", what, "</title>"),
          paste0("<p>The ", what, " could not be written:</p>"),
          paste0("<pre>", .pex_xml(conditionMessage(e)), "</pre>"))
      } else {
        c(paste0("The ", what, " could not be written:"), "", conditionMessage(e))
      }
      writeLines(enc2utf8(text), file, useBytes = TRUE)
    }
    report_download <- function(short, format = "html") {
      what <- if (short) "summary" else "report"
      shiny::downloadHandler(
        filename = function() paste0(file_stub(), "_", what, ".", format),
        content = function(file) {
          note <- web_note()
          if (!is.null(note)) return(failed_download(file, what, simpleError(note), format))
          # It runs the model again: a simulation can take a while.
          tryCatch(
            shiny::withProgress(
              pex_report(full_model(), file, dsa = fresh(dsa_res()),
                         scenarios = fresh(scen_res()), psa = fresh(psa_res()), wtp = wtp_grid(),
                         threshold = fresh(th_res()), twoway = fresh(tw_res()),
                         oneway = fresh(ow_res()),
                         population = voi_population(), replicate = fresh(rep_res()),
                         subgroups = fresh(sg_res()), calibration = current_calibration(),
                         evsi = current_evsi(), enbs = current_enbs(),
                         evppi_se = isTRUE(input$evppi_se), short = short, format = format,
                         verify = if (!short) fresh(verify_res()),
                         psa_scenarios = fresh(psa_all_res()),
                         psa_subgroups = fresh(psa_sub_res()), dcea = fresh(dcea_res()),
                         price_curve = current_price(), headroom = current_headroom(),
                         implementation = current_implementation()),
              message = paste("Writing the", what)),
            error = function(e) failed_download(file, what, e, format))
        })
    }
    output$dl_report <- report_download(FALSE)
    output$dl_report_short <- report_download(TRUE)
    output$dl_report_docx <- report_download(FALSE, "docx")
    output$dl_report_short_docx <- report_download(TRUE, "docx")
    methods_download <- function(format, extension) {
      shiny::downloadHandler(
        filename = function() paste0(file_stub(), "_methods.", extension),
        content = function(file) {
          note <- web_note()
          if (!is.null(note)) {
            return(failed_download(file, "methods", simpleError(note), format))
          }
          tryCatch(
            shiny::withProgress(
              pex_methods(full_model(), file, dsa = fresh(dsa_res()),
                          scenarios = fresh(scen_res()), psa = fresh(psa_res()),
                          wtp = wtp_grid(), threshold = fresh(th_res()),
                          twoway = fresh(tw_res()), oneway = fresh(ow_res()),
                          population = voi_population(),
                          format = format, replicate = fresh(rep_res()),
                          subgroups = fresh(sg_res()), calibration = current_calibration(),
                          evsi = current_evsi(), enbs = current_enbs(),
                          evppi_se = isTRUE(input$evppi_se), verify = fresh(verify_res()),
                          psa_scenarios = fresh(psa_all_res()),
                          psa_subgroups = fresh(psa_sub_res()), dcea = fresh(dcea_res()),
                          price_curve = current_price(), headroom = current_headroom(),
                          implementation = current_implementation()),
              message = "Writing the methods"),
            error = function(e) failed_download(file, "methods", e, format))
        })
    }
    output$dl_methods_html <- methods_download("html", "html")
    output$dl_methods_md <- methods_download("markdown", "md")
    output$dl_methods_docx <- methods_download("docx", "docx")

    # Changes (D80): from the model as opened, or from a saved file chosen in
    # the card until the user goes back or opens another model.
    shiny::observeEvent(input$chg_file, {
      m <- read_model_file(input$chg_file$datapath)
      if (!is.null(m)) chg_file_model(list(model = m, name = input$chg_file$name))
    })
    shiny::observeEvent(input$chg_opened, chg_file_model(NULL))
    # Named versions (D307): kept in the session; comparing with one makes it
    # the reference of the changes and puts both versions' results side by
    # side; going back is an edit that can be undone.
    kept_versions <- shiny::reactiveVal(list())
    # Who kept each version, and when (item 245).
    version_info <- shiny::reactiveVal(list())
    ver_compared <- shiny::reactiveVal(NULL)
    shiny::observeEvent(input$ver_save, {
      name <- trimws(input$ver_name %||% "")
      author <- trimws(input$ver_author %||% "")
      v <- kept_versions()
      if (!nzchar(name)) {
        k <- 1L
        while (paste("Version", k) %in% names(v)) k <- k + 1L
        name <- paste("Version", k)
      }
      v[[name]] <- full_model()
      info <- version_info()
      info[[name]] <- list(author = author, time = format(Sys.time(), "%Y-%m-%d %H:%M"))
      version_info(info)
      kept_versions(v)
      shiny::updateSelectInput(session, "ver_pick", choices = names(v), selected = name)
      shiny::updateTextInput(session, "ver_name", value = "")
      # Also kept in this browser (D344), unless the user asked it to keep nothing.
      if (keep_copy) {
        session$sendCustomMessage("pex-versions", list(op = "save", name = name,
                                                       json = pex_to_json(v[[name]], FALSE),
                                                       author = author))
      }
      shiny::showNotification(paste0("Kept as '", name, "'."), type = "message")
    })
    # Templates of the user's own (item 130): kept in this browser, offered
    # when a new model is started.
    kept_templates <- shiny::reactiveVal(list())
    shiny::observeEvent(input$tpl_save, {
      name <- trimws(input$tpl_name %||% "")
      if (!nzchar(name)) name <- model()$name
      t <- kept_templates()
      t[[name]] <- full_model()
      kept_templates(t)
      shiny::updateTextInput(session, "tpl_name", value = "")
      if (keep_copy) {
        session$sendCustomMessage("pex-templates", list(op = "save", name = name,
                                                        json = pex_to_json(t[[name]], FALSE)))
      }
      shiny::showNotification(paste0("Kept as the template '", name, "': Start a new model ",
                                     "offers it."), type = "message")
    })
    shiny::observeEvent(input$stored_templates, once = TRUE, {
      x <- input$stored_templates
      x <- if (is.list(x)) x$items
      if (!is.list(x)) return()
      t <- kept_templates()
      for (item in x) {
        if (!is.list(item) || !is.character(item$name) || length(item$name) != 1L ||
            !is.character(item$json) || item$name %in% names(t)) next
        m <- tryCatch(suppressWarnings(pex_from_json(item$json)), error = \(e) NULL)
        if (!is.null(m)) t[[item$name]] <- m
      }
      kept_templates(t)
    })
    shiny::observeEvent(input$tpl_forget, {
      name <- trimws(input$tpl_name %||% "")
      t <- kept_templates()
      if (!name %in% names(t)) {
        return(shiny::showNotification("Write the name of a template you kept.",
                                       type = "warning"))
      }
      t[[name]] <- NULL
      kept_templates(t)
      session$sendCustomMessage("pex-templates", list(op = "forget", name = name))
      shiny::showNotification(paste0("The template '", name, "' is forgotten."),
                              type = "message")
    })
    # Inputs imported from another model (item 130): a file, or a template or
    # version kept in this browser.
    imp_source <- shiny::reactiveVal(NULL)
    shiny::observeEvent(input$imp_open, {
      own <- c(names(kept_templates()), names(kept_versions()))
      shiny::showModal(shiny::modalDialog(
        title = "Import inputs from another model",
        shiny::p(class = "text-muted",
                 "Parameters, calculations and tables of another model replace those of",
                 "the same names here, and the others are added. Undo takes the import back."),
        shiny::fileInput("imp_file", "A model file (.json)", accept = ".json"),
        if (length(own) > 0L) {
          shiny::selectInput("imp_kept", "Or a template or version kept in this browser",
                             c("Choose one" = "", own))
        },
        shiny::uiOutput("imp_choices"),
        footer = shiny::tagList(shiny::modalButton("Cancel"),
                                shiny::actionButton("imp_apply", "Import",
                                                    class = "btn-primary")),
        size = "l", easyClose = TRUE))
    })
    shiny::observeEvent(input$imp_file, {
      imp_source(read_model_file(input$imp_file$datapath))
    })
    shiny::observeEvent(input$imp_kept, {
      nm <- input$imp_kept %||% ""
      if (!nzchar(nm)) return()
      imp_source(kept_templates()[[nm]] %||% kept_versions()[[nm]])
    })
    output$imp_choices <- shiny::renderUI({
      src <- imp_source()
      if (is.null(src)) return(shiny::p(class = "text-muted", "Choose the model first."))
      shiny::tagList(
        shiny::checkboxGroupInput("imp_parameters", "Parameters", src$parameters$name,
                                  selected = src$parameters$name, inline = TRUE),
        if (nrow(src$calculations) > 0L) {
          shiny::checkboxGroupInput("imp_calculations", "Calculations", src$calculations$name,
                                    inline = TRUE)
        },
        if (nrow(src$tables) > 0L) {
          shiny::checkboxGroupInput("imp_tables", "Tables", unique(src$tables$name),
                                    inline = TRUE)
        })
    })
    shiny::observeEvent(input$imp_apply, {
      src <- imp_source()
      if (is.null(src)) return(shiny::showNotification("Choose the model first.",
                                                       type = "warning"))
      out <- tryCatch(pex_import_inputs(model(), src,
                                        parameters = input$imp_parameters %||% character(0),
                                        calculations = input$imp_calculations %||% character(0),
                                        tables = input$imp_tables %||% character(0)),
                      error = function(e) conditionMessage(e))
      if (is.character(out)) {
        return(shiny::showNotification(sub("^pex_import_inputs\\(\\): ", "", out),
                                       type = "error", duration = 10))
      }
      n <- lengths(attr(out, "imported"))
      attr(out, "imported") <- NULL
      shiny::removeModal()
      set_model(out)
      for (sec in c("parameters", "calculations", "tables")) push_grid(sec)
      shiny::showNotification(paste0("Imported ", n[["parameters"]], " parameters, ",
                                     n[["calculations"]], " calculations and ", n[["tables"]],
                                     " tables."), type = "message")
    })
    .pex_present_server(input, output, session, model, set_model, push_grid)
    # The best value of a decision variable (item 139).
    opt_res <- shiny::reactiveVal(NULL)
    shiny::observe({
      m <- model()
      shiny::updateSelectizeInput(session, "opt_params", choices = m$parameters$name,
                                  selected = intersect(shiny::isolate(input$opt_params),
                                                       m$parameters$name))
      s <- m$strategies$name
      shiny::updateSelectInput(session, "opt_strategy", choices = s,
                               selected = intersect(shiny::isolate(input$opt_strategy), s)[1L])
    })
    shiny::observeEvent(input$opt_run, {
      nums <- function(text) .pex_as_number(trimws(strsplit(text %||% "", ",")[[1L]]))
      budget <- input$opt_budget
      out <- tryCatch(shiny::withProgress(pex_optimize(
        model(), input$opt_params %||% character(0), nums(input$opt_lower),
        nums(input$opt_upper), strategy = input$opt_strategy, objective = input$opt_objective,
        wtp = model()$settings$wtp,
        max_cost = if (is.numeric(budget) && length(budget) == 1L && is.finite(budget)) budget
                   else Inf), message = "Searching"),
        error = function(e) conditionMessage(e))
      opt_res(list(res = out, version = results_version()))
    })
    # The stress test (item 175), kept with the version it ran on.
    st_res <- shiny::reactiveVal(NULL)
    shiny::observe({
      s <- model()$strategies$name
      kept <- intersect(shiny::isolate(input$st_strategy), s)
      shiny::updateSelectInput(session, "st_strategy", choices = s,
                               selected = if (length(kept) > 0L) kept[1L] else
                                 s[min(2L, length(s))])
    })
    shiny::observeEvent(input$st_run, {
      pct <- suppressWarnings(as.numeric(input$st_percentile))
      out <- tryCatch(shiny::withProgress(pex_stress_test(
        model(), percentile = pct, strategy = input$st_strategy,
        wtp = model()$settings$wtp), message = "Running the stress test"),
        error = function(e) conditionMessage(e))
      st_res(list(res = out, version = results_version()))
    })
    output$st_text <- shiny::renderPrint({
      r <- fresh(st_res())
      shiny::validate(shiny::need(!is.null(r), "Choose a strategy and run the stress test."))
      if (is.character(r)) cat(sub("^pex_stress_test\\(\\): ", "", r)) else print(r)
    })
    output$opt_text <- shiny::renderPrint({
      r <- fresh(opt_res())
      shiny::validate(shiny::need(!is.null(r), "Choose the parameters and their limits."))
      if (is.character(r)) cat(sub("^pex_optimize\\(\\): ", "", r)) else print(r)
    })
    .pex_readout_plot(input, output, "opt_plot", function() {
      r <- fresh(opt_res())
      shiny::validate(shiny::need(inherits(r, "pex_optimum"), ""))
      plot(r)
    })
    # The best policy of a Markov model (item 146), kept with the version it
    # ran on.
    mdp_res <- shiny::reactiveVal(NULL)
    # The policy for the workbooks, when the last run found one (not a
    # message): a best policy, one by what is seen or one learned.
    mdp_now <- function() {
      r <- fresh(mdp_res())
      if (inherits(r, c("pex_mdp", "pex_pomdp", "pex_rl"))) r
    }
    shiny::observe({
      s <- model()$strategies$name
      kept <- intersect(shiny::isolate(input$mdp_strategies), s)
      shiny::updateSelectizeInput(session, "mdp_strategies", choices = s,
                                  selected = if (length(kept) > 0L) kept else s)
      kd <- intersect(shiny::isolate(input$mdp_default), s)
      shiny::updateSelectInput(session, "mdp_default", choices = s,
                               selected = if (length(kd) > 0L) kd else s[1L])
    })
    # A starting table of test results: each living state seen as itself.
    shiny::observeEvent(input$mdp_seen, {
      if (!identical(input$mdp_seen, "tests") || nzchar(trimws(input$mdp_observe %||% ""))) {
        return()
      }
      m <- model()
      living <- m$states$name[!.pex_prepare(m)$dead]
      rows <- vapply(seq_along(living), function(i) {
        paste(c(living[i], as.integer(seq_along(living) == i)), collapse = ",")
      }, "")
      shiny::updateTextAreaInput(session, "mdp_observe",
                                 value = paste(c(paste(c("state", living), collapse = ","), rows),
                                               collapse = "\n"))
    }, ignoreInit = TRUE)
    shiny::observeEvent(input$mdp_run, {
      tests <- identical(input$mdp_seen, "tests")
      out <- tryCatch({
        if (tests) {
          seen <- .pex_read_observe_csv(input$mdp_observe)
          shiny::withProgress(pex_pomdp(
            model(), seen, wtp = model()$settings$wtp, strategies = input$mdp_strategies,
            default = input$mdp_default, beliefs = input$mdp_beliefs %||% 300),
            message = "Finding the best policy by what is seen")
        } else {
          shiny::withProgress(pex_mdp(
            model(), wtp = model()$settings$wtp, strategies = input$mdp_strategies,
            default = input$mdp_default), message = "Finding the best policy")
        }
      }, error = function(e) conditionMessage(e))
      mdp_res(list(res = out, version = results_version()))
    })
    shiny::observeEvent(input$mdp_learn, {
      out <- tryCatch(shiny::withProgress(pex_rl(
        model(), wtp = model()$settings$wtp, episodes = input$mdp_episodes %||% 20000,
        strategies = input$mdp_strategies, default = input$mdp_default),
        message = "Learning the policy by simulation"),
        error = function(e) conditionMessage(e))
      mdp_res(list(res = out, version = results_version()))
    })
    output$mdp_text <- shiny::renderPrint({
      r <- fresh(mdp_res())
      shiny::validate(shiny::need(!is.null(r), "Choose the strategies and find the best policy."))
      if (is.character(r)) cat(sub("^pex_(mdp|pomdp|rl)\\(\\): ", "", r)) else print(r)
    })
    .pex_readout_plot(input, output, "mdp_plot", function() {
      r <- fresh(mdp_res())
      shiny::validate(shiny::need(inherits(r, c("pex_mdp", "pex_pomdp", "pex_rl")), ""))
      plot(r)
    })
    output$dl_mdp <- shiny::downloadHandler("best_policy.csv", function(file) {
      r <- fresh(mdp_res())
      shiny::req(inherits(r, c("pex_mdp", "pex_pomdp", "pex_rl")))
      utils::write.csv(if (inherits(r, "pex_pomdp")) r$shares else r$policy, file,
                       row.names = FALSE)
    })
    # The versions this browser kept in earlier visits (D344), once; a name
    # kept in this visit already stays as it is.
    shiny::observeEvent(input$stored_versions, once = TRUE, {
      x <- input$stored_versions
      x <- if (is.list(x)) x$items
      if (!is.list(x)) return()
      v <- kept_versions()
      info <- version_info()
      text1 <- \(t) if (is.character(t) && length(t) == 1L && !is.na(t)) t else ""
      for (item in x) {
        if (!is.list(item) || !is.character(item$name) || length(item$name) != 1L ||
            !is.character(item$json) || item$name %in% names(v)) next
        m <- tryCatch(suppressWarnings(pex_from_json(item$json)), error = \(e) NULL)
        if (!is.null(m)) {
          v[[item$name]] <- m
          info[[item$name]] <- list(author = text1(item$author), time = text1(item$time))
        }
      }
      version_info(info)
      kept_versions(v)
      sel <- shiny::isolate(input$ver_pick)
      if (!isTRUE(sel %in% names(v))) sel <- names(v)[1L]
      shiny::updateSelectInput(session, "ver_pick", choices = names(v), selected = sel)
    })
    shiny::observeEvent(input$versions_full, {
      shiny::showNotification(paste("This browser's storage is full: the version is kept for",
                                    "this visit only. Save the model as a file to keep it."),
                              type = "warning", duration = 10)
    })
    shiny::observeEvent(input$ver_forget, {
      name <- input$ver_pick %||% ""
      v <- kept_versions()
      if (!name %in% names(v)) return(shiny::showNotification("Choose a version first.",
                                                               type = "warning"))
      v[[name]] <- NULL
      kept_versions(v)
      info <- version_info()
      info[[name]] <- NULL
      version_info(info)
      shiny::updateSelectInput(session, "ver_pick", choices = names(v) %||% character(0))
      session$sendCustomMessage("pex-versions", list(op = "forget", name = name))
      shiny::showNotification(paste0("'", name, "' is forgotten."), type = "message")
    })
    shiny::observeEvent(input$ver_compare, {
      v <- kept_versions()[[input$ver_pick %||% ""]]
      if (is.null(v)) return(shiny::showNotification("Keep a version first.", type = "warning"))
      who <- version_info()[[input$ver_pick]]
      kept_by <- if (nzchar(who$author %||% "")) paste0(" (kept by ", who$author, ")") else ""
      chg_file_model(list(model = v, name = paste0("the version '", input$ver_pick, "'",
                                                   kept_by)))
      out <- tryCatch(pex_compare_versions(v, full_model(), c(input$ver_pick, "Now")),
                      error = function(e) conditionMessage(e))
      ver_compared(out)
    })
    shiny::observeEvent(input$ver_restore, {
      v <- kept_versions()[[input$ver_pick %||% ""]]
      if (is.null(v)) return(shiny::showNotification("Keep a version first.", type = "warning"))
      set_model(v)
      shiny::showNotification(paste0("Back to '", input$ver_pick, "'; Undo returns."),
                              type = "message")
    })
    # The kept versions, who kept each and how many rows changed from the one
    # kept before (item 245).
    output$ver_list <- shiny::renderTable({
      v <- kept_versions()
      if (length(v) == 0L) return(NULL)
      info <- version_info()
      n <- vapply(seq_along(v), function(k) {
        if (k == 1L) return("")
        ch <- tryCatch(pex_changes(v[[k - 1L]], v[[k]]), error = function(e) NULL)
        if (is.null(ch)) "" else format(nrow(ch))
      }, character(1))
      data.frame(Version = names(v),
                 `Kept by` = vapply(names(v), \(k) info[[k]]$author %||% "", character(1)),
                 Kept = vapply(names(v), \(k) info[[k]]$time %||% "", character(1)),
                 `Changes from the one before` = n, check.names = FALSE)
    }, caption = "Kept versions", caption.placement = "top")
    output$ver_results <- shiny::renderTable({
      x <- ver_compared()
      if (is.null(x)) return(NULL)
      if (is.character(x)) return(data.frame(Note = x))
      lb <- attr(x, "labels")
      data.frame(Strategy = x$strategy,
                 `Cost, then` = .pex_fmt_cost(x[[paste0("cost_", lb[1L])]]),
                 `Cost, now` = .pex_fmt_cost(x[[paste0("cost_", lb[2L])]]),
                 `QALYs, then` = .pex_fmt_small(x[[paste0("qaly_", lb[1L])]]),
                 `QALYs, now` = .pex_fmt_small(x[[paste0("qaly_", lb[2L])]]),
                 `Net benefit change` = .pex_fmt_cost(x$nmb_change), check.names = FALSE)
    }, align = "lrrrrr", caption = "The kept version's results and the current model's",
    caption.placement = "top")
    changes <- shiny::reactive({
      ref <- chg_file_model()
      if (is.null(ref)) ref <- list(model = opened_model(), name = "the model as opened")
      list(changes = pex_changes(ref$model, full_model()), from = ref$name)
    })
    output$chg_note <- shiny::renderUI({
      n <- nrow(changes()$changes)
      shiny::p(paste0(if (n == 0L) "No changes" else
        paste(format(n, big.mark = ","), if (n == 1L) "change" else "changes"),
        " from ", changes()$from, "."))
    })
    output$chg_table <- shiny::renderTable({
      ch <- changes()$changes
      if (nrow(ch) == 0L) return(NULL)
      data.frame(Section = ch$section, Item = ch$item, Change = ch$change, Field = ch$field,
                 Was = ch$old, Now = ch$new)
    })

    # Formula help while typing (D308): the grid sends a formula cell's text
    # as it changes (pex-grid.js) and shows the answer under the cell; the
    # names it suggests come with each change of the model's names.
    shiny::observeEvent(input$pex_formula_probe, {
      q <- input$pex_formula_probe
      text <- q$text
      if (!is.character(text) || length(text) != 1L || is.na(text) ||
          nchar(text) > .pex_max_formula_chars) {
        return()
      }
      ans <- .pex_formula_probe(model(), text, identical(q$section, "curves"))
      session$sendCustomMessage("pex-formula-probe", c(ans, list(nonce = q$nonce)))
    })
    shown_names <- NULL
    shiny::observe({
      m <- model()
      names <- list(names = unique(c(m$parameters$name, m$calculations$name,
                                     unique(m$tables$name))),
                    functions = .pex_formula_functions())
      if (identical(names, shown_names)) return()
      shown_names <<- names
      session$sendCustomMessage("pex-formula-names", names)
    })

    # The page marks the Save button and asks before it is closed while the
    # model has changes that are not saved (pex-app.js).
    shown_unsaved <- NULL
    shiny::observe({
      u <- unsaved()
      if (identical(u, shown_unsaved)) return()
      shown_unsaved <<- u
      session$sendCustomMessage("pex-unsaved", u)
    })

    # Links (web version, D73). The page adds the payload to its own address.
    # A link shows only the model it was made from: any change removes it.
    share_payload <- shiny::reactiveVal(NULL)
    show_link <- function(payload) {
      share_payload(payload)
      session$sendCustomMessage("pex-share-link", if (is.null(payload)) "" else payload)
    }
    shiny::observeEvent(input$share_create, {
      payload <- tryCatch(.pex_link_payload(pex_redact(full_model())), error = function(e) {
        shiny::showNotification(paste("The link could not be made:", conditionMessage(e)),
                                type = "error", duration = 10)
        NULL
      })
      if (!is.null(payload) && nchar(payload) > .pex_link_max) {
        shiny::showNotification(
          paste0("This model is too large for a link (", format(nchar(payload), big.mark = ","),
                 " characters; a link holds at most ", format(.pex_link_max, big.mark = ","),
                 "). Share the model file instead (Save model)."),
          type = "error", duration = 15)
        payload <- NULL
      }
      show_link(payload)
    })
    shiny::observeEvent(list(model(), analysis()),
                        if (!is.null(share_payload())) show_link(NULL), ignoreInit = TRUE)
    output$share_note <- shiny::renderUI({
      payload <- share_payload()
      if (is.null(payload) || nchar(payload) <= .pex_link_long) return(NULL)
      shiny::p(class = "text-muted",
               paste0("This link is long (", format(nchar(payload), big.mark = ","),
                      " characters). Some email and chat programs cut long links; if it ",
                      "does not open, share the model file instead."))
    })
    # pex-web.js sends the name after "#example=" in the page's address once,
    # when the app starts: a link from the website's examples.
    shiny::observeEvent(input$example_link, once = TRUE, {
      id <- input$example_link
      known <- c(eval(formals(pex_example)$name), names(.pex_example_aliases))
      if (!(is.character(id) && length(id) == 1L && id %in% known)) {
        shiny::showNotification("The example in this link is not one of PExEasy's examples.",
                                type = "error", duration = 10)
        return()
      }
      m <- pex_example(id)
      replace_model(m)
      if (id %in% names(.pex_example_aliases)) id <- .pex_example_aliases[[id]]
      shiny::updateSelectInput(session, "example", selected = id)
      shiny::showNotification(paste0("Opened the example: ", m$name, "."), type = "message",
                              duration = 8)
    })
    # A link to the Present page alone (item 218): its model opened there,
    # the build, results, sensitivity and export pages hidden.
    shiny::observeEvent(input$present_model, once = TRUE, {
      m <- tryCatch(pex_from_link(input$present_model), error = function(e) {
        shiny::showNotification(paste("The model in this link could not be opened:",
                                      sub("^pex_from_link\\(\\): ", "", conditionMessage(e))),
                                type = "error", duration = 15)
        NULL
      })
      if (is.null(m)) return()
      replace_model(m)
      bslib::nav_select("main_nav", "Present")
      for (page in c("Build", "Results", "Sensitivity", "Save and export")) {
        bslib::nav_hide("main_nav", page)
      }
    })
    # pex-web.js sends the part of the page's address after "#model=" once,
    # when the app starts.
    shiny::observeEvent(input$shared_model, once = TRUE, {
      read_link <- function(link) {
        withCallingHandlers(pex_from_link(link), pex_unknown_names = function(w) {
          shiny::showNotification(paste0("This link has names that PExEasy does not use, ",
                                         "so they were left out: ",
                                         paste(w$names, collapse = "; "), "."),
                                  type = "warning", duration = 15)
          invokeRestart("muffleWarning")
        })
      }
      m <- tryCatch(read_link(input$shared_model), error = function(e) {
        shiny::showNotification(paste("The model in this link could not be opened:",
                                      sub("^pex_from_link\\(\\): ", "", conditionMessage(e))),
                                type = "error", duration = 15)
        NULL
      })
      if (is.null(m)) return()
      replace_model(m)
      shiny::showNotification(paste0("Opened the model in the link: ", m$name, "."),
                              type = "message", duration = 8)
    })
  }
}
