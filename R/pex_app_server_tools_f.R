# The app's server: analysis settings and the Build pages' tools ---------------

# The analysis settings, exercises, the new-model dialogue, the builders,
# pasted matrices, opened files, converters and the other tools of the Build
# pages. A part of the function of each session that .pex_server() returns
# (item 88, D388): its code runs in that function's own environment,
# `server_env`, by with(), so it sees and defines the same names as if it
# stood there, and the parts run in the order of their calls.
.pex_server_tools <- function(server_env) with(server_env, {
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
      # Before its box has a choice, the kind is NULL: the new model.
      if (is.character(kind) && isTRUE(startsWith(kind, "own:"))) {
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
    wizard <- .pex_wizard_server(input, output, session, replace_model, wizard_engine,
                                 fitted = function() fit_page$chosen())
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
    # Parameters updated from the cells of a workbook (survey D19, D403).
    cells_note <- shiny::reactiveVal(NULL)
    shiny::observeEvent(input$cells_file, {
      f <- input$cells_file
      m <- tryCatch(suppressWarnings(pex_update_from_xlsx(model(), f$datapath)),
                    error = function(e) sub("^pex_update_from_xlsx\\(\\): ", "",
                                            conditionMessage(e)))
      if (is.character(m)) {
        cells_note(shiny::p(class = "text-danger", m))
        return()
      }
      u <- attr(m, "updated")
      attr(m, "updated") <- NULL
      set_model(m)
      push_grid("parameters")
      changed <- u$old %in% NA | u$old != u$new
      cells_note(shiny::tagList(
        shiny::p(paste0("Read ", nrow(u), " cell", if (nrow(u) != 1L) "s", " of ", f$name,
                        "; ", sum(changed), " changed a parameter.")),
        shiny::renderTable(data.frame(Parameter = u$parameter, Field = u$field, Cell = u$cell,
                                      Before = u$old, Now = u$new), digits = 6)))
    })
    output$cells_result <- shiny::renderUI(cells_note())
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
    # Utilities from EQ-5D answers (D287), or mapped between the EQ-5D-3L and
    # 5L by the NICE DSU's tables (D401).
    output$eq_result <- shiny::renderUI({
      st <- strsplit(trimws(input$eq_states %||% ""), "[ ,;]+")[[1L]]
      st <- st[nzchar(st)]
      from <- input$eq_map_from %||% ""
      if (from %in% c("3L", "5L")) {
        mean_value <- input$eq_map_mean
        has_mean <- length(mean_value) == 1L && is.finite(mean_value)
        if (length(st) == 0L && !has_mean) return(NULL)
        u <- tryCatch(
          if (length(st)) {
            pex_eq5d_map(st, input$eq_map_age, input$eq_map_sex, from)
          } else {
            pex_eq5d_map(mean_value, input$eq_map_age, input$eq_map_sex, from, bwidth = "default")
          },
          error = function(e) sub("^pex_eq5d_map\\(\\): ", "", conditionMessage(e)))
        if (is.character(u)) return(shiny::p(class = "text-danger", u))
        to <- if (from == "3L") "UK EQ-5D-5L" else "UK EQ-5D-3L"
        if (length(st)) {
          return(shiny::p(paste0("On the ", to, " value set: ",
                                 paste0(st, ": ", formatC(u, format = "f", digits = 3),
                                        collapse = "; "))))
        }
        return(shiny::p(paste0("The mean ", mean_value, " maps to ",
                               formatC(u, format = "f", digits = 3), " on the ", to,
                               " value set.")))
      }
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
})
