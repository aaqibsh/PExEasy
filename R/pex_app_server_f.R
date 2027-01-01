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
                     "expected", "present", "dossier", "cell_links")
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
    # The session's own environment. The other parts of the server, in the
    # files R/pex_app_server_*_f.R (item 88, D388), run in it by with(): their
    # code sees and defines the same names as if it stood here.
    server_env <- environment()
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
    # The website's PSA running in browser workers (D331), and the structural
    # PSA and the headroom, results too, all dropped when another model opens.
    psa_pool_job <- shiny::reactiveVal(NULL)
    struct_res <- shiny::reactiveVal(NULL)
    hr_res <- shiny::reactiveVal(NULL)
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
          # The tables and the settings' boxes show the model again (D417).
          show_model()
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
                    },
                    set_population_shares = if (length(s$population_shares) == 1L &&
                                                !is.na(s$population_shares)) {
                      gsub("[\r\n]", "", s$population_shares)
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
      expect_echo("set_event_streams", isTRUE(s$event_streams))
      shiny::updateCheckboxInput(session, "set_event_streams", value = isTRUE(s$event_streams))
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
      psa_pool_job(NULL)
      struct_res(NULL)
      hr_res(NULL)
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
    shiny::observeEvent(input$set_event_streams, {
      if (is_echo("set_event_streams")) return()
      change_settings(event_streams = isTRUE(input$set_event_streams))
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
    # The cohort's shares in a table's second key at the start (D393).
    shiny::observeEvent(input$set_population_shares, {
      if (is_echo("set_population_shares")) return()
      change_settings(population_shares = input$set_population_shares)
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

    # The other parts of the server, in this order (item 88, D388).
    .pex_server_tools(server_env)
    .pex_server_results(server_env)
    .pex_server_dsa(server_env)
    .pex_server_psa(server_env)
    .pex_server_files(server_env)
  }
}
