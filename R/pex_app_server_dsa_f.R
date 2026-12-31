# The app's server: the DSA, threshold and two-way analyses, scenarios ---------

# The DSA, the threshold, one-way and two-way analyses, scenarios, and the
# tables and discounting scenarios added from the Scenarios card. A part of
# the function of each session that .pex_server() returns (item 88, D388):
# its code runs in that function's own environment, `server_env`, by with(),
# so it sees and defines the same names as if it stood there, and the parts
# run in the order of their calls.
.pex_server_dsa <- function(server_env) with(server_env, {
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
    # as "inc_outcome:<name>" and "cost_per_outcome:<name>"; a simulation's
    # are its outcomes of kind Other with a Better.
    shiny::observe({
      no <- .pex_natural_list(model())
      base <- c("Incremental net monetary benefit" = "inmb", "ICER" = "icer",
                "Incremental cost" = "inc_cost", "Incremental QALYs" = "inc_qaly")
      extra <- if (nrow(no) > 0L) {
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
      no <- .pex_natural_list(r$res$model)
      if (!is.null(r$res$outcomes) && nrow(no) > 0L) {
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
})
