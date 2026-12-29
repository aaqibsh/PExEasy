# Inputs from another model, templates of one's own, a presenter view (items 129, 130) --

#' Import inputs from another model
#'
#' Copies chosen parameters, calculations and lookup tables of another model
#' into a model (item 130), so that models that share inputs can take them
#' from one source. A parameter, calculation or table of the same name is
#' replaced (or, with `replace = FALSE`, kept); the others are added at the
#' end. A name that is a parameter in one model and a calculation or table in
#' the other is refused. The formulas that use what is imported are not
#' checked here: [pex_validate()] points out names that are missing.
#'
#' @param model A `pex_model`.
#' @param from The model to take the inputs from: a `pex_model`, or the path
#'   of a model file ([pex_read_json()]).
#' @param parameters,calculations,tables The names to import: by default every
#'   parameter of `from`, and no calculations or tables.
#' @param replace `TRUE` to replace the model's inputs of the same names,
#'   `FALSE` to keep them.
#'
#' @return The model with the inputs, with the attribute `imported`: the names
#'   imported (added or replaced) of each kind.
#' @export
#' @examples
#' m <- pex_example("hiv")
#' other <- m
#' other$parameters$value[other$parameters$name == "rr_comb"] <- 0.45
#' m2 <- pex_import_inputs(m, other, parameters = "rr_comb")
#' m2$parameters$value[m2$parameters$name == "rr_comb"]
pex_import_inputs <- function(model, from, parameters = NULL, calculations = character(0),
                              tables = character(0), replace = TRUE) {
  fn <- "pex_import_inputs(): "
  model <- .pex_read_model(model, "pex_import_inputs")
  if (is.character(from) && length(from) == 1L) from <- pex_read_json(from)
  from <- .pex_read_model(from, "pex_import_inputs")
  if (!isTRUE(replace) && !isFALSE(replace)) stop(fn, "'replace' must be TRUE or FALSE.",
                                                  call. = FALSE)
  parameters <- parameters %||% from$parameters$name
  pick <- function(x, known, what) {
    if (!is.character(x) || anyNA(x)) stop(fn, "'", what, "' must be names, as text.",
                                           call. = FALSE)
    bad <- setdiff(x, known)
    if (length(bad) > 0L) {
      stop(fn, .pex_q(bad[1L]), " is not among the ", what, " of the model to import from.",
           call. = FALSE)
    }
    unique(x)
  }
  parameters <- pick(parameters, from$parameters$name, "parameters")
  calculations <- pick(calculations, from$calculations$name, "calculations")
  tables <- pick(tables, unique(from$tables$name), "tables")
  kinds <- list(parameters = c(model$parameters$name), calculations = model$calculations$name,
                tables = unique(model$tables$name))
  wanted <- list(parameters = parameters, calculations = calculations, tables = tables)
  for (k in names(wanted)) {
    other <- unlist(kinds[setdiff(names(kinds), k)])
    clash <- intersect(wanted[[k]], other)
    if (length(clash) > 0L) {
      stop(fn, .pex_q(clash[1L]), " is a ", sub("s$", "", k), " in the model to import from ",
           "and of another kind in this model.", call. = FALSE)
    }
  }
  x <- unclass(model)
  done <- list(parameters = character(0), calculations = character(0), tables = character(0))
  for (k in c("parameters", "calculations")) {
    rows <- from[[k]][from[[k]]$name %in% wanted[[k]], , drop = FALSE]
    have <- x[[k]]$name
    if (!replace) rows <- rows[!rows$name %in% have, , drop = FALSE]
    if (nrow(rows) == 0L) next
    rows <- rows[, intersect(names(x[[k]]), names(rows)), drop = FALSE]
    for (j in seq_len(nrow(rows))) {
      at <- match(rows$name[j], x[[k]]$name)
      if (is.na(at)) {
        x[[k]] <- rbind(x[[k]], .pex_fill_row(rows[j, , drop = FALSE], x[[k]]))
      } else {
        for (col in names(rows)) x[[k]][[col]][at] <- rows[[col]][j]
      }
    }
    done[[k]] <- rows$name
  }
  tb <- from$tables[from$tables$name %in% tables, , drop = FALSE]
  if (!replace) tb <- tb[!tb$name %in% x$tables$name, , drop = FALSE]
  if (nrow(tb) > 0L) {
    x$tables <- rbind(x$tables[!x$tables$name %in% tb$name, , drop = FALSE],
                      tb[, names(x$tables), drop = FALSE])
    done$tables <- unique(tb$name)
  }
  # The seals of the rows imported come with them (item 236).
  fs <- from$sealed
  carry <- fs[(fs$section == "parameters" & fs$name %in% done$parameters) |
                (fs$section == "calculations" & fs$name %in% done$calculations) |
                (fs$section == "tables" & fs$name %in% done$tables), , drop = FALSE]
  if (nrow(carry) > 0L) {
    key <- \(d) paste(d$section, d$name, sep = "\r")
    x$sealed <- rbind(x$sealed[!key(x$sealed) %in% key(carry), , drop = FALSE], carry)
    rownames(x$sealed) <- NULL
  }
  out <- .pex_as_model(x)
  attr(out, "imported") <- done
  out
}

# A row of another section's columns filled out with the columns of `like`
# that it lacks, at their defaults.
.pex_fill_row <- function(row, like) {
  for (col in setdiff(names(like), names(row))) {
    proto <- like[[col]]
    row[[col]] <- if (is.character(proto)) "" else if (is.logical(proto)) FALSE else NA_real_
  }
  row[, names(like), drop = FALSE]
}

# The presenter view (item 129) -------------------------------------------------------
#
# Chosen parameters as sliders, the results computed again as they move: the
# model keeps its values until "Keep these values" puts them in (one step that
# Undo takes back). For Markov and partitioned survival models and trees,
# which run in a moment; a simulation runs on demand elsewhere.

# The most sliders shown at once.
.pex_present_max <- 8L

# A slider's range for a parameter: its DSA range, else half to one and a
# half times its value (0 to 1 for 0), kept within 0 and 1 for a probability
# (beta), at least 0 for a gamma or lognormal value; with a step of a
# hundredth of the range.
.pex_present_range <- function(p) {
  v <- p$value
  lo <- p$dsa_low
  hi <- p$dsa_high
  if (!(is.finite(lo) && is.finite(hi) && lo < hi)) {
    lo <- if (v == 0) 0 else min(v * 0.5, v * 1.5)
    hi <- if (v == 0) 1 else max(v * 0.5, v * 1.5)
  }
  lo <- min(lo, v)
  hi <- max(hi, v)
  if (identical(p$dist, "beta")) {
    lo <- max(lo, 0)
    hi <- min(hi, 1)
  }
  if (p$dist %in% c("gamma", "lognormal")) lo <- max(lo, 0)
  step <- signif((hi - lo) / 100, 2)
  if (!is.finite(step) || step <= 0) step <- NULL
  list(min = lo, max = hi, step = step)
}

.pex_present_ui <- function() {
  shiny::tagList(
    shiny::conditionalPanel(
      "!output.pr_designed",
      shiny::p(class = "text-muted",
               "For a meeting: choose the inputs to show as sliders, and the results change as",
               "they move. The model keeps its values until you keep these. Markov models,",
               "partitioned survival models and decision trees; a simulation runs on its own",
               "page. The page can also be designed for the model, in its part Present page",
               "(Build > 8. Check), with words, inputs, buttons and questions.")),
    bslib::layout_columns(
      col_widths = c(4, 8),
      shiny::div(
        # The page as the modeller designed it (items 218, 238, 239).
        shiny::conditionalPanel(
          "output.pr_designed",
          bslib::card(
            bslib::card_header("Inputs"),
            shiny::uiOutput("pr_design_ui"),
            shiny::div(class = "pex-actions",
                       shiny::actionButton("pr_keep_d", "Keep these values",
                                           class = "btn-primary")))),
        shiny::conditionalPanel(
          "!output.pr_designed",
          bslib::card(
            bslib::card_header("Inputs"),
            shiny::selectizeInput("pr_params", "Inputs to show", character(0), multiple = TRUE,
                                  options = list(maxItems = .pex_present_max)),
            shiny::uiOutput("pr_sliders"),
            shiny::div(class = "pex-actions",
                       shiny::actionButton("pr_keep", "Keep these values", class = "btn-primary"),
                       shiny::actionButton("pr_reset", "Back to the model's values",
                                           class = "btn-outline-secondary"))))),
      bslib::card(
        bslib::card_header("Results"),
        shiny::uiOutput("pr_text"),
        .pex_table_div("pr_table"),
        .pex_plot_output("pr_plot", 360, readout = TRUE),
        # A PSA started by a button of the designed page (item 238).
        shiny::uiOutput("pr_psa_text"),
        shiny::conditionalPanel("output.pr_has_psa",
                                .pex_plot_output("pr_psa_plot", 320, readout = TRUE)))))
}

# The design of the Present page (items 218, 238, 239): the rows of the
# model's part `present`.
.pex_present_design <- function(model) {
  pr <- model$present
  if (is.null(pr)) pr <- .pex_df(list(), "present")
  pr
}

# The element of a row of the designed page: a paragraph, a slider of a
# parameter, a button or a question.
.pex_present_element <- function(row, k, model) {
  label <- if (nzchar(trimws(row$label))) row$label else row$name
  switch(row$kind,
    text = shiny::p(row$label),
    input = {
      j <- match(row$name, model$parameters$name)
      if (is.na(j)) return(NULL)
      r <- .pex_present_range(model$parameters[j, ])
      lo <- if (is.finite(row$min)) row$min else r$min
      hi <- if (is.finite(row$max)) row$max else r$max
      v <- min(max(model$parameters$value[j], lo), hi)
      step <- if (is.finite(row$step)) row$step else r$step
      shiny::sliderInput(paste0("pr_d_", k), label, min = signif(lo, 6), max = signif(hi, 6),
                         value = v, step = step, width = "100%")
    },
    button = shiny::actionButton(paste0("pr_b_", k), label, class = "btn-outline-primary mb-2"),
    question = {
      choices <- trimws(strsplit(row$choices, ";", fixed = TRUE)[[1L]])
      choices <- choices[nzchar(choices)]
      if (length(choices)) {
        shiny::radioButtons(paste0("pr_q_", k), label, choices, selected = character(0))
      } else {
        shiny::textAreaInput(paste0("pr_q_", k), label, "", rows = 2, width = "100%")
      }
    },
    NULL)
}

.pex_present_server <- function(input, output, session, model, set_model, push_grid) {
  # The page as the modeller designed it (items 218, 238, 239).
  output$pr_designed <- shiny::reactive(nrow(.pex_present_design(model())) > 0L)
  shiny::outputOptions(output, "pr_designed", suspendWhenHidden = FALSE)
  scenario_on <- shiny::reactiveVal(NULL)
  pr_psa <- shiny::reactiveVal(NULL)
  output$pr_design_ui <- shiny::renderUI({
    m <- model()
    pr <- .pex_present_design(m)
    if (nrow(pr) == 0L) return(NULL)
    if (m$type == "des") {
      return(shiny::p(class = "text-muted", "A simulation runs on demand, on its own page."))
    }
    shiny::tagList(lapply(seq_len(nrow(pr)), \(k) .pex_present_element(pr[k, ], k, m)),
                   if (any(pr$kind == "question")) {
                     shiny::downloadButton("pr_answers", "Save the answers", class = "btn-sm mt-2")
                   })
  })
  # A button: the PSA, or a scenario switched on and off (item 238).
  pressed <- new.env(parent = emptyenv())
  shiny::observe({
    pr <- .pex_present_design(model())
    for (k in which(pr$kind == "button")) {
      id <- paste0("pr_b_", k)
      v <- input[[id]] %||% 0
      if (v > (pressed[[id]] %||% 0)) {
        pressed[[id]] <- v
        row <- pr[k, ]
        shiny::isolate({
          if (identical(row$name, "psa")) {
            n <- if (is.finite(row$max) && row$max >= 10) as.integer(row$max) else 500L
            res <- tryCatch(shiny::withProgress(pex_run_psa(shown(), n_sim = n, seed = 1),
                                                message = "Running the PSA"),
                            error = function(e) {
                              shiny::showNotification(conditionMessage(e), type = "error")
                              NULL
                            })
            pr_psa(res)
          } else {
            on <- if (identical(scenario_on(), row$name)) NULL else row$name
            scenario_on(on)
            shiny::showNotification(if (is.null(on)) "Back to the base case." else
              paste0("Scenario: ", on, "."), type = "message")
          }
        })
      }
    }
  })
  output$pr_answers <- shiny::downloadHandler(
    filename = function() "answers.csv",
    content = function(file) {
      pr <- .pex_present_design(shiny::isolate(model()))
      ks <- which(pr$kind == "question")
      answers <- vapply(ks, function(k) {
        a <- shiny::isolate(input[[paste0("pr_q_", k)]])
        if (is.null(a) || length(a) == 0L) "" else paste(a, collapse = "; ")
      }, character(1))
      utils::write.csv(data.frame(question = pr$label[ks], answer = answers,
                                  model = shiny::isolate(model())$name,
                                  saved = format(Sys.time(), "%Y-%m-%d %H:%M")),
                       file, row.names = FALSE, fileEncoding = "UTF-8")
    })
  output$pr_has_psa <- shiny::reactive(!is.null(pr_psa()))
  shiny::outputOptions(output, "pr_has_psa", suspendWhenHidden = FALSE)
  output$pr_psa_text <- shiny::renderUI({
    p <- pr_psa()
    if (is.null(p)) return(NULL)
    shiny::p(class = "small text-muted", "The PSA of ", format(nrow(p$params), big.mark = ","),
             " samples, with the values shown.")
  })
  .pex_readout_plot(input, output, "pr_psa_plot", function() {
    p <- pr_psa()
    shiny::validate(shiny::need(!is.null(p), "Press the PSA's button."))
    pex_plot_ceac(p)
  })
  # The sliders' parameters, kept while the model has them.
  shiny::observe({
    m <- model()
    shiny::updateSelectizeInput(session, "pr_params", choices = m$parameters$name,
                                selected = intersect(shiny::isolate(input$pr_params),
                                                     m$parameters$name))
  })
  slider_id <- function(k) paste0("pr_s_", k)
  output$pr_sliders <- shiny::renderUI({
    chosen <- input$pr_params %||% character(0)
    m <- shiny::isolate(model())
    if (m$type == "des") {
      return(shiny::p(class = "text-muted", "A simulation runs on demand, on its own page."))
    }
    p <- m$parameters
    shiny::tagList(lapply(seq_along(chosen), function(k) {
      j <- match(chosen[k], p$name)
      if (is.na(j)) return(NULL)
      r <- .pex_present_range(p[j, ])
      shiny::sliderInput(slider_id(k), chosen[k], min = signif(r$min, 6), max = signif(r$max, 6),
                         value = p$value[j], step = r$step, width = "100%")
    }))
  })
  # The model with the sliders' values, a moment after they stop moving.
  shown <- shiny::reactive({
    m <- model()
    pr <- .pex_present_design(m)
    if (nrow(pr) > 0L) {
      # The designed page's sliders, and the scenario switched on (item 238).
      for (k in which(pr$kind == "input")) {
        v <- input[[paste0("pr_d_", k)]]
        j <- match(pr$name[k], m$parameters$name)
        if (!is.na(j) && is.numeric(v) && length(v) == 1L && is.finite(v)) {
          m$parameters$value[j] <- v
        }
      }
      sc <- scenario_on()
      if (!is.null(sc) && sc %in% m$scenarios$scenario) {
        m <- .pex_apply_changes(m, .pex_scenario_rows(m, sc, "present"))
      }
      return(m)
    }
    chosen <- input$pr_params %||% character(0)
    for (k in seq_along(chosen)) {
      v <- input[[slider_id(k)]]
      j <- match(chosen[k], m$parameters$name)
      if (!is.na(j) && is.numeric(v) && length(v) == 1L && is.finite(v)) {
        m$parameters$value[j] <- v
      }
    }
    m
  }) |> shiny::debounce(250)
  run <- shiny::reactive({
    m <- shown()
    shiny::validate(shiny::need(m$type != "des", "The presenter view is not for simulations."))
    chk <- .pex_check_and_run(m)
    err <- chk$checks$message[chk$checks$severity == "error"]
    shiny::validate(shiny::need(length(err) == 0L, paste("The model has errors:", err[1L])))
    .pex_make_results(m, chk$out, chk$checks)
  })
  output$pr_text <- shiny::renderUI({
    shiny::tagList(lapply(summary(run())$interpretation, shiny::p))
  })
  output$pr_table <- shiny::renderTable({
    r <- run()
    s <- r$summary
    inc <- summary(r)$incremental
    out <- data.frame(Strategy = s$strategy, Cost = .pex_fmt_cost(s$cost),
                      QALYs = .pex_fmt_small(s$qaly), check.names = FALSE)
    if (!is.null(inc) && "icer" %in% names(inc)) {
      out$ICER <- ifelse(is.finite(inc$icer[match(s$strategy, inc$strategy)]),
                         .pex_fmt(inc$icer[match(s$strategy, inc$strategy)], 0),
                         inc$status[match(s$strategy, inc$strategy)] %||% "")
    }
    out
  }, align = "lrrr")
  .pex_readout_plot(input, output, "pr_plot", function() {
    r <- run()
    shiny::validate(shiny::need(nrow(r$summary) > 1L, "Add a second strategy to compare."))
    pex_plot_frontier(r)
  })
  # The designed page's values kept in the model (not the scenario's).
  shiny::observeEvent(input$pr_keep_d, {
    m <- shiny::isolate(model())
    pr <- .pex_present_design(m)
    for (k in which(pr$kind == "input")) {
      v <- input[[paste0("pr_d_", k)]]
      j <- match(pr$name[k], m$parameters$name)
      if (!is.na(j) && is.numeric(v) && length(v) == 1L && is.finite(v)) {
        m$parameters$value[j] <- v
      }
    }
    if (identical(m$parameters, shiny::isolate(model())$parameters)) {
      return(shiny::showNotification("The model already has these values.", type = "message"))
    }
    set_model(m)
    push_grid("parameters")
    shiny::showNotification("The model now has these values; Undo takes them back.",
                            type = "message")
  })
  shiny::observeEvent(input$pr_keep, {
    m <- shiny::isolate(shown())
    if (identical(m$parameters, shiny::isolate(model())$parameters)) {
      return(shiny::showNotification("The model already has these values.", type = "message"))
    }
    set_model(m)
    push_grid("parameters")
    shiny::showNotification("The model now has these values; Undo takes them back.",
                            type = "message")
  })
  shiny::observeEvent(input$pr_reset, {
    m <- shiny::isolate(model())
    chosen <- input$pr_params %||% character(0)
    for (k in seq_along(chosen)) {
      j <- match(chosen[k], m$parameters$name)
      if (!is.na(j)) shiny::updateSliderInput(session, slider_id(k), value = m$parameters$value[j])
    }
  })
}
