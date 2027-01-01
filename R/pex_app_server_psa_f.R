# The app's server: subgroups, the PSA and the value of information ------------

# Subgroups, the PSA, repeated runs of a simulation, prices and the value of
# information. A part of the function of each session that .pex_server()
# returns (item 88, D388): its code runs in that function's own environment,
# `server_env`, by with(), so it sees and defines the same names as if it
# stood there, and the parts run in the order of their calls.
.pex_server_psa <- function(server_env) with(server_env, {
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
    # `version`: the results' version of the model run, that of the click.
    run_psa_here <- function(m, s, scenario, version = results_version()) {
      out <- tryCatch(
        shiny::withProgress(message = "Running the PSA", value = 0, {
          pex_run_psa(m, n_sim = s$n, seed = s$seed,
                      chunk_size = max(100L, ceiling(s$n / 20)),
                      progress = function(done, total) shiny::setProgress(done / total),
                      cores = s$cores, scenario = scenario, sampling = s$sampling,
                      target_se = s$target, max_sim = max(s$n, 20000L))
        }),
        error = analysis_error)
      if (!is.null(out)) psa_res(list(res = out, version = version))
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
      run_psa_here(job$m, job$s, job$scenario, job$version)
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
      # With the version of the scenarios' PSA it averages (D417).
      struct_res(list(version = r$version, res = out))
    })
    output$struct_result <- shiny::renderUI({
      kept <- struct_res()
      s <- kept$res
      if (is.null(s)) return(NULL)
      if (is.character(s)) return(shiny::p(class = "text-danger", s))
      sm <- summary(s)$results
      value <- attr(s, "structure_value")
      shiny::tagList(
        stale_note(kept),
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
    .pex_access_server(input, output, session, model, set_model, push_grid)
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
    # The EVPPI across thresholds (D246), per person for the PSA as it ran and
    # the parameters and groups above: computed on the button, cleared by a
    # new PSA, shown for the population of the values of information.
    evppi_curve_res <- shiny::reactiveVal(NULL)
    shiny::observeEvent(psa_res(), evppi_curve_res(NULL), ignoreNULL = FALSE)
    shiny::observeEvent(input$evppi_curve_run, {
      p <- psa()
      n <- input$evppi_curve_n
      n <- if (is.numeric(n) && length(n) == 1L && is.finite(n)) min(max(round(n), 3), 41) else 11
      wtp <- seq(0, max(wtp_grid()), length.out = n)
      evppi_curve_res(tryCatch(
        shiny::withProgress(pex_evppi_curve(p, wtp, evppi_targets()$targets),
                            message = "Estimating the EVPPI at each threshold"),
        error = function(e) sub("^pex_evppi(_curve)?\\(\\): ", "", conditionMessage(e))))
    })
    output$evppi_curve_note <- shiny::renderUI({
      x <- evppi_curve_res()
      if (is.character(x)) shiny::p(class = "text-danger", x)
    })
    .pex_readout_plot(input, output, "psa_evppi_curve", function() {
      x <- evppi_curve_res()
      shiny::validate(shiny::need(inherits(x, "pex_evppi_curve"),
                                  "Press Show the EVPPI across thresholds."))
      pex_plot_evppi_curve(.pex_voi_population(x, "evppi", voi_population()),
                           currency = psa()$model$settings$currency)
    })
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
})
