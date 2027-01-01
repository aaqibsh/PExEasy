# The app's server: the base case and its results ------------------------------

# The base case, the checks, the distributional analysis, the Results tab and
# calibration. A part of the function of each session that .pex_server()
# returns (item 88, D388): its code runs in that function's own environment,
# `server_env`, by with(), so it sees and defines the same names as if it
# stood there, and the parts run in the order of their calls.
.pex_server_results <- function(server_env) with(server_env, {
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
      .pex_diagram_html(pex_diagram_svg(model(), input$tr_strategy, interactive = TRUE,
                                        front = isTRUE(input$dg_front)))
    })
    # A model with a tree in front (survey L13) can draw it with its states;
    # the states alone are drawn to be edited with the mouse.
    output$dg_front_choice <- shiny::renderUI({
      if (NROW(model()$front) > 0L) {
        shiny::checkboxInput("dg_front", "Draw the tree in front of the states", FALSE)
      }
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
      show_model()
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
      show_model()
    })
    output$tree_diagram <- shiny::renderUI({
      .pex_diagram_html(pex_diagram_svg(model(), input$tree_strategy,
                                        values = isTRUE(input$tree_values),
                                        collapse = input$tree_collapse,
                                        reduce = isTRUE(input$tree_reduce),
                                        labels = input$tree_labels %||% "name",
                                        open = as.numeric(input$tree_open %||% "Inf")))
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
    # Breakpoints (survey M14, D404): an event, a formula or both.
    shiny::observe({
      m <- model()
      if (!identical(m$type, "des")) return()
      shiny::updateSelectizeInput(session, "step_at", choices = m$events$name,
                                  selected = shiny::isolate(input$step_at))
    })
    shiny::observeEvent(input$step_break, step_do(function(r) {
      at <- input$step_at
      when <- trimws(input$step_when %||% "")
      if (length(at) == 0L && !nzchar(when)) {
        stop("Choose an event or write a formula to stop at.", call. = FALSE)
      }
      pex_simulation_step(r, at = if (length(at) > 0L) at, when = if (nzchar(when)) when)
      if (!isTRUE(r$breakpoint)) {
        shiny::showNotification("The run reached its end before the breakpoint.",
                                type = "message")
      }
      r
    }))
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
      show_model()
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
    # The nodes with branches can be collapsed (item 186), those of the linked
    # subtrees opened among them (survey L13).
    shiny::observe({
      m <- model()
      if (!identical(m$type, "decision_tree")) return()
      open <- as.numeric(input$tree_open %||% "Inf")
      shown <- tryCatch(.pex_tree_expand(m, levels = open)$nodes, error = function(e) m$nodes)
      inner <- unique(shown$parent[nzchar(shown$parent)])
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
      shiny::tagList(stale_note(hr_res()), shiny::HTML(.pex_html_table(
        data.frame(`Per QALY` = sig6(h$wtp), `Value-based price` = sig6(h$value_based_price),
                   Headroom = sig6(h$headroom), `QALYs gained` = sig6(h$qaly_gain),
                   `QALYs gained at best` = sig6(h$qaly_gain_best), check.names = FALSE),
        "rrrrr")))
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
})
