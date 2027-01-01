# The app's server: downloads, files, changes and links ------------------------

# Downloads, saved files and reports, the changes between versions, formula
# help, the unsaved-changes mark and links. A part of the function of each
# session that .pex_server() returns (item 88, D388): its code runs in that
# function's own environment, `server_env`, by with(), so it sees and defines
# the same names as if it stood there, and the parts run in the order of
# their calls.
.pex_server_files <- function(server_env) with(server_env, {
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
      # Results made with confidential values would show them (their own copy
      # of the model, a PSA's samples), so a file that leaves those values out
      # leaves the results out too (D417).
      hiding <- isTRUE(input$hide_confidential) && any(m$parameters$confidential %in% TRUE)
      app <- list(inputs = .pex_input_values(input, .pex_session_inputs),
                  survival = fit_page$session_part(),
                  results = if (!isFALSE(input$keep_results) && !hiding) kept_results_part(m))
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
      show_model()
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
    # The value dossier (item 256, D402), with the analyses that have run; a
    # link that is not a web address is left out.
    output$dl_dossier <- shiny::downloadHandler(
      filename = function() paste0(file_stub(), "_dossier.html"),
      content = function(file) {
        link <- trimws(input$dossier_link %||% "")
        pex_dossier(model(), file, dsa = fresh(dsa_res()), scenarios = fresh(scen_res()),
                    psa = fresh(psa_res()),
                    link = if (grepl("^https?://[^[:space:]]+$", link)) link)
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
    # The EVPPI across thresholds (D246) goes with its PSA too.
    current_evppi_curve <- function() {
      x <- evppi_curve_res()
      if (!is.null(fresh(psa_res())) && inherits(x, "pex_evppi_curve")) x
    }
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
                         implementation = current_implementation(),
                         evppi_curve = current_evppi_curve()),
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
                          implementation = current_implementation(),
                          evppi_curve = current_evppi_curve()),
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
    # A decision tree put in front of the Markov model (item 248, survey L13):
    # its file, then the state each of its end nodes leads to.
    front_tree <- shiny::reactiveVal(NULL)
    front_note <- shiny::reactiveVal(NULL)
    shiny::observeEvent(input$front_file, {
      front_note(NULL)
      tree <- read_model_file(input$front_file$datapath)
      if (is.null(tree)) return(front_tree(NULL))
      nodes <- if (identical(tree$type, "decision_tree")) {
        tryCatch(.pex_tree_expand(tree)$nodes, error = function(e) NULL)
      }
      if (is.null(nodes)) {
        front_tree(NULL)
        return(front_note(shiny::p(class = "text-danger",
                                   "This file is not a decision tree that runs.")))
      }
      front_tree(list(tree = tree, ends = setdiff(nodes$name, nodes$parent)))
    })
    output$front_leaves <- shiny::renderUI({
      ft <- front_tree()
      if (is.null(ft)) return(NULL)
      states <- model()$states$name
      picks <- lapply(seq_along(ft$ends), function(k) {
        shiny::selectInput(paste0("front_leaf_", k), ft$ends[k], states,
                           selected = states[min(k, length(states))])
      })
      shiny::tagList(
        shiny::p(class = "small", "Where each end node of the tree leads:"),
        do.call(bslib::layout_column_wrap, c(list(width = "14rem", fill = FALSE), picks)))
    })
    shiny::observeEvent(input$front_join, {
      ft <- front_tree()
      if (is.null(ft)) {
        return(front_note(shiny::p(class = "text-danger", "Give the tree's file first.")))
      }
      ends <- ft$ends
      leaves <- stats::setNames(vapply(seq_along(ends), function(k) {
        input[[paste0("front_leaf_", k)]] %||% ""
      }, ""), ends)
      joined <- tryCatch(pex_tree_front(full_model(), ft$tree, leaves),
                         error = function(e) sub("^pex_tree_front\\(\\): ", "",
                                                 conditionMessage(e)))
      if (is.character(joined)) return(front_note(shiny::p(class = "text-danger", joined)))
      set_full_model(joined)
      show_model()
      front_note(shiny::p(paste0("The tree is in front: ", length(ends), " end nodes lead to ",
                                 length(unique(leaves)), " states. The starting shares are ",
                                 "the chances of reaching them.")))
    })
    output$front_note <- shiny::renderUI(front_note())
    # Two edited copies merged (survey M29, D405): the current model is mine.
    mrg_note <- shiny::reactiveVal(NULL)
    shiny::observeEvent(input$mrg_go, {
      if (is.null(input$mrg_base) || is.null(input$mrg_theirs)) {
        mrg_note(shiny::p(class = "text-danger", "Give the original and their copy."))
        return()
      }
      base <- read_model_file(input$mrg_base$datapath)
      theirs <- read_model_file(input$mrg_theirs$datapath)
      if (is.null(base) || is.null(theirs)) return()
      mine <- full_model()
      merged <- tryCatch(pex_merge(base, mine, theirs),
                         error = function(e) sub("^pex_merge\\(\\): ", "", conditionMessage(e)))
      if (is.character(merged)) {
        mrg_note(shiny::p(class = "text-danger", merged))
        return()
      }
      cf <- attr(merged, "conflicts")
      attr(merged, "conflicts") <- NULL
      n <- nrow(pex_changes(mine, merged))
      set_full_model(merged)
      show_model()
      mrg_note(shiny::tagList(
        shiny::p(paste0(n, if (n == 1L) " change" else " changes", " from their copy; ",
                        nrow(cf), if (nrow(cf) == 1L) " conflict" else " conflicts",
                        if (nrow(cf) > 0L) ", where this model's value is kept:" else ".")),
        if (nrow(cf) > 0L) {
          shiny::renderTable(data.frame(Section = cf$section, Item = cf$item, Field = cf$field,
                                        Original = cf$base, Kept = cf$mine,
                                        Theirs = cf$theirs))
        }))
    })
    output$mrg_note <- shiny::renderUI(mrg_note())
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
      show_model()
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
    # A simulation's decisions learned (survey F08).
    rl_res <- shiny::reactiveVal(NULL)
    shiny::observeEvent(input$rl_run, {
      out <- tryCatch(shiny::withProgress(pex_rl(
        model(), wtp = model()$settings$wtp, episodes = input$rl_episodes %||% 5000,
        batch = min(input$rl_batch %||% 1000, input$rl_episodes %||% 5000),
        check = input$rl_check %||% 1000),
        message = "Learning the decisions by simulation"),
        error = function(e) conditionMessage(e))
      rl_res(list(res = out, version = results_version()))
    })
    output$rl_text <- shiny::renderPrint({
      r <- fresh(rl_res())
      shiny::validate(shiny::need(!is.null(r), "Write decide() in a reaction, then learn."))
      if (is.character(r)) cat(sub("^pex_rl\\(\\): ", "", r)) else print(r)
    })
    .pex_readout_plot(input, output, "rl_plot", function() {
      r <- fresh(rl_res())
      shiny::validate(shiny::need(inherits(r, "pex_rl_sim"), ""))
      plot(r)
    })
    output$dl_rl <- shiny::downloadHandler("learned_policy.csv", function(file) {
      r <- fresh(rl_res())
      shiny::req(inherits(r, "pex_rl_sim"))
      # Text that begins as a formula is kept as text (D417).
      .pex_write_csv(as.data.frame(r$table), file)
    })
    output$dl_mdp <- shiny::downloadHandler("best_policy.csv", function(file) {
      r <- fresh(mdp_res())
      shiny::req(inherits(r, c("pex_mdp", "pex_pomdp", "pex_rl")))
      .pex_write_csv(as.data.frame(if (inherits(r, "pex_pomdp")) r$shares else r$policy), file)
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
      show_model()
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
})
