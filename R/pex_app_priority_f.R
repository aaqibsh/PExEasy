# The app's panel for choices across programmes (D315, D316): a league table
# and expansion path under a budget, and a multi-criteria decision analysis,
# each from a table pasted or typed in. They need no model.

# A table typed or pasted as lines of values separated by commas, tabs or
# semicolons, with names in its first line; numbers are read in decimal
# notation only.
.pex_read_table_text <- function(text) {
  lines <- trimws(strsplit(text %||% "", "\n", fixed = TRUE)[[1L]])
  lines <- lines[nzchar(lines)]
  if (length(lines) < 2L) stop("Give a line of names and then a row per line.", call. = FALSE)
  cells <- lapply(strsplit(lines, "[,\t;]"), trimws)
  width <- length(cells[[1L]])
  if (any(lengths(cells) != width)) {
    stop("Every line must have as many values as the first (", width, ").", call. = FALSE)
  }
  m <- do.call(rbind, cells[-1L])
  out <- as.data.frame(m, stringsAsFactors = FALSE)
  names(out) <- cells[[1L]]
  for (j in seq_along(out)) {
    num <- .pex_as_number(out[[j]])
    if (j > 1L && !anyNA(num)) out[[j]] <- num
  }
  out
}

.pex_priority_panel <- function() {
  bslib::accordion(
    open = FALSE,
    bslib::accordion_panel(
      "Programmes under a budget (league table)",
      shiny::p(class = "text-muted",
               "Programmes in the order in which a growing budget buys them, WHO-CHOICE's",
               "expansion path: each step buys the programme, or the upgrade among",
               "alternatives of one group, with the lowest cost per unit of health gained.",
               "One line of names (intervention, cost, effect and, if alternatives exist,",
               "group), then a line per programme, its total cost and health gain against",
               "doing nothing."),
      shiny::textAreaInput("lg_text", "Programmes", width = "100%", rows = 6,
                           value = paste("intervention, cost, effect, group",
                                         "Screening, 100, 10, Screening",
                                         "Vaccine, 300, 15, Vaccine",
                                         "Treatment basic, 200, 10, Treatment",
                                         "Treatment full, 500, 20, Treatment", sep = "\n")),
      shiny::div(class = "pex-inline",
                 shiny::numericInput("lg_budget", "Budget (empty for none)", NA, width = "14rem"),
                 shiny::actionButton("lg_run", "Rank the programmes", class = "pex-btn-inline")),
      shiny::uiOutput("lg_note"),
      .pex_table_div("lg_table")),
    bslib::accordion_panel(
      "Several criteria (multi-criteria decision analysis)",
      shiny::p(class = "text-muted",
               "Options scored on several criteria and weighed into one value: each",
               "criterion runs from 0 (its worst option) to 100 (its best), and the",
               "weights add up to 1. One line of names (option, then the criteria), then",
               "a line per option."),
      shiny::textAreaInput("mc_text", "Performance of the options", width = "100%", rows = 5,
                           value = paste("option, efficacy, cost, safety",
                                         "Drug X, 0.8, 10, 3", "Drug Y, 0.9, 20, 4",
                                         "Drug Z, 0.7, 8, 5", sep = "\n")),
      shiny::textInput("mc_weights", "Weights, in the order of the criteria", "0.5, 0.3, 0.2",
                       width = "100%"),
      shiny::textInput("mc_direction",
                       "Better when the value is higher or lower, for each criterion",
                       "higher, lower, higher", width = "100%"),
      shiny::actionButton("mc_run", "Score the options", class = "mb-2 align-self-start"),
      shiny::uiOutput("mc_note"),
      .pex_table_div("mc_table"),
      .pex_table_div("mc_ranges"),
      # Uncertain weights (item 234): stochastic multicriteria acceptability.
      shiny::h6(class = "mt-3", "With uncertain weights (SMAA)"),
      shiny::p(class = "text-muted",
               "When the weights are not known, or known only in part, many sets of weights",
               "drawn among those allowed show each option's chance of each rank."),
      shiny::div(class = "pex-inline",
                 shiny::selectInput("sm_weights", "Weights",
                                    c("Any weights" = "any",
                                      "In the order of the weights above" = "order",
                                      "Within a range of the weights above" = "range"),
                                    width = "18rem"),
                 shiny::conditionalPanel(
                   "input.sm_weights == 'range'",
                   shiny::numericInput("sm_spread", "Each weight within (%)", 50, min = 1,
                                       max = 100, width = "11rem")),
                 shiny::actionButton("sm_run", "Rank with uncertain weights",
                                     class = "pex-btn-inline")),
      shiny::uiOutput("sm_note"),
      .pex_table_div("sm_table"),
      .pex_plot_output("sm_plot", 260, readout = TRUE)))
}

.pex_priority_server <- function(input, output, session) {
  failed <- function(e) shiny::div(class = "text-danger", role = "alert", conditionMessage(e))
  league <- shiny::eventReactive(input$lg_run, {
    tryCatch({
      d <- .pex_read_table_text(input$lg_text)
      budget <- input$lg_budget
      pex_league_table(d, group = if ("group" %in% names(d)) "group",
                       budget = if (is.numeric(budget) && is.finite(budget)) budget)
    }, error = function(e) e)
  })
  output$lg_note <- shiny::renderUI({
    x <- league()
    if (inherits(x, "error")) return(failed(x))
    left <- attr(x, "left_out")
    shiny::p(if (length(left)) {
      paste0("Never bought (dominated): ", paste(left, collapse = ", "), ". ")
    }, if (!is.null(attr(x, "budget"))) {
      paste0("Bought within the budget: ", paste(attr(x, "chosen"), collapse = ", "), ".")
    })
  })
  output$lg_table <- shiny::renderTable({
    x <- league()
    if (inherits(x, "error") || nrow(x) == 0L) return(NULL)
    out <- data.frame(Step = x$step, Programme = x$intervention, Replaces = x$replaces,
                      `Added cost` = .pex_fmt_cost(x$cost), `Added effect` = signif(x$effect, 4),
                      `Cost per unit of effect` = .pex_fmt_cost(x$icer),
                      `Total cost` = .pex_fmt_cost(x$cumulative_cost),
                      `Total effect` = signif(x$cumulative_effect, 4), check.names = FALSE)
    if (!is.null(x$within_budget)) out$`Within the budget` <- ifelse(x$within_budget, "yes", "no")
    out
  })
  mcda <- shiny::eventReactive(input$mc_run, {
    tryCatch({
      d <- .pex_read_table_text(input$mc_text)
      w <- .pex_as_number(trimws(strsplit(input$mc_weights %||% "", ",")[[1L]]))
      dir <- tolower(trimws(strsplit(input$mc_direction %||% "", ",")[[1L]]))
      pex_mcda(d, w, direction = if (length(dir) && any(nzchar(dir))) dir)
    }, error = function(e) e)
  })
  output$mc_note <- shiny::renderUI({
    x <- mcda()
    if (inherits(x, "error")) return(failed(x))
    shiny::p(paste0("Best: ", x$option[which.min(x$rank)], "."))
  })
  output$mc_table <- shiny::renderTable({
    x <- mcda()
    if (inherits(x, "error")) return(NULL)
    names(x) <- sub("^value_", "Value: ", names(x))
    names(x)[names(x) == "option"] <- "Option"
    names(x)[names(x) == "total"] <- "Total"
    names(x)[names(x) == "rank"] <- "Rank"
    x[order(x$Rank), , drop = FALSE]
  }, digits = 1)
  smaa <- shiny::eventReactive(input$sm_run, {
    tryCatch({
      d <- .pex_read_table_text(input$mc_text)
      crit <- names(d)[-1L]
      w <- .pex_as_number(trimws(strsplit(input$mc_weights %||% "", ",")[[1L]]))
      dir <- tolower(trimws(strsplit(input$mc_direction %||% "", ",")[[1L]]))
      dir <- if (length(dir) && any(nzchar(dir))) dir
      kind <- input$sm_weights %||% "any"
      if (kind != "any" && (length(w) != length(crit) || anyNA(w) || sum(w) <= 0)) {
        stop("Give a weight for each criterion above.", call. = FALSE)
      }
      w <- w / sum(w)
      order <- if (kind == "order") crit[order(-w)]
      limits <- if (kind == "range") {
        spread <- (input$sm_spread %||% 50) / 100
        stats::setNames(lapply(w, \(v) c(max(0, v * (1 - spread)), min(1, v * (1 + spread)))),
                        crit)
      }
      pex_smaa(d, weights = limits, direction = dir, weight_order = order)
    }, error = function(e) simpleError(sub("^pex_smaa\\(\\): ", "", conditionMessage(e))))
  })
  output$sm_note <- shiny::renderUI({
    x <- smaa()
    if (inherits(x, "error")) return(failed(x))
    a <- x$acceptability
    shiny::p(paste0("First most often: ", rownames(a)[which.max(a[, 1L])], ", in ",
                    round(100 * max(a[, 1L]), 1), "% of ", format(x$n, big.mark = ","),
                    " sets of weights."))
  })
  output$sm_table <- shiny::renderTable({
    x <- smaa()
    if (inherits(x, "error")) return(NULL)
    a <- round(100 * x$acceptability, 1)
    colnames(a) <- paste0("Rank ", colnames(a), " (%)")
    cw <- round(x$central_weights, 3)
    colnames(cw) <- paste("Central weight:", colnames(cw))
    data.frame(Option = rownames(a), a, cw,
               `Confidence (%)` = round(100 * x$confidence, 1), check.names = FALSE)
  }, na = "")
  .pex_readout_plot(input, output, "sm_plot", function() {
    x <- smaa()
    shiny::validate(shiny::need(inherits(x, "pex_smaa"), "Press Rank with uncertain weights."))
    plot(x)
  })
  output$mc_ranges <- shiny::renderTable({
    x <- mcda()
    if (inherits(x, "error")) return(NULL)
    r <- attr(x, "weight_ranges")
    data.frame(Criterion = r$criterion, Weight = r$weight,
               `The best stays best from` = r$lower, to = r$upper, check.names = FALSE)
  }, digits = 2, caption = "Each weight's range over which the best option stays best",
  caption.placement = "top")
}
