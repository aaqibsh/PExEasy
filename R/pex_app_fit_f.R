# A page of the app to fit survival curves (D77) ----------------------------------------

# Two columns pasted as text: the points read off a Kaplan-Meier curve (`what =
# "points"`: time and survival) or the numbers at risk printed under it
# (`"at_risk"`: time and number). The two values of a line are separated by a
# tab, a semicolon, a comma or spaces: the first of these that splits every
# line in two, else the first one present, to name the line at fault. Blank
# lines are skipped, a first line with no number in it is a header, and quotes
# around values and empty values at the end of a line are dropped. Returns a
# data frame whose attribute "lines" gives the line of each row as pasted.
.pex_read_pasted <- function(text, what) {
  label <- c(points = "points", at_risk = "numbers at risk")[[what]]
  pair <- c(points = "the time and the survival", at_risk = "the time and the number")[[what]]
  columns <- list(points = c("time", "survival"), at_risk = c("time", "n"))[[what]]
  refuse <- function(...) stop(..., call. = FALSE)
  lines <- strsplit(gsub("\r", "", paste(text, collapse = "\n"), fixed = TRUE), "\n",
                    fixed = TRUE)[[1L]]
  line_no <- which(grepl("[^[:space:]]", lines))
  lines <- lines[line_no]
  split <- function(sep) {
    parts <- if (sep == " ") {
      strsplit(trimws(lines), "[[:space:]]+")
    } else {
      strsplit(lines, sep, fixed = TRUE)
    }
    lapply(parts, function(x) {
      x <- gsub("^[[:space:]\"]+|[[:space:]\"]+$", "", x)
      x[seq_len(max(0L, which(nzchar(x))))]
    })
  }
  seps <- c("\t", ";", ",")
  seps <- c(seps[vapply(seps, \(s) any(grepl(s, lines, fixed = TRUE)), logical(1))], " ")
  for (sep in seps) {
    cells <- split(sep)
    if (all(lengths(cells) == 2L)) break
  }
  if (!all(lengths(cells) == 2L)) cells <- split(seps[1L])
  is_number <- function(x) is.finite(suppressWarnings(as.numeric(x)))
  if (length(cells) > 0L && !any(is_number(cells[[1L]]))) {
    cells <- cells[-1L]
    line_no <- line_no[-1L]
  }
  if (length(cells) == 0L) refuse("Paste the ", label, ": one per line, ", pair, ".")
  for (i in seq_along(cells)) {
    k <- length(cells[[i]])
    if (k != 2L) {
      refuse("Line ", line_no[i], " of the ", label, " has ", k,
             if (k == 1L) " value" else " values", ": give two, ", pair, ".")
    }
    bad <- which(!is_number(cells[[i]]))
    if (length(bad) > 0L) {
      refuse("Line ", line_no[i], " of the ", label, ": ", .pex_q(cells[[i]][bad[1L]]),
             " is not a number. Write numbers with a decimal point and no thousands separators.")
    }
  }
  values <- matrix(as.numeric(unlist(cells)), ncol = 2L, byrow = TRUE)
  out <- stats::setNames(data.frame(values[, 1L], values[, 2L]), columns)
  attr(out, "lines") <- line_no
  out
}

# The lines of a text file in UTF-8. The byte-order mark that starts a file
# saved as "CSV UTF-8" is removed (by its bytes, so in any locale), and a line
# that is not UTF-8 is read as Latin-1 (a spreadsheet's Windows code page).
.pex_file_lines <- function(path) {
  lines <- readLines(path, warn = FALSE, encoding = "UTF-8")
  if (length(lines) > 0L) lines[1L] <- sub("^\xef\xbb\xbf", "", lines[1L], useBytes = TRUE)
  latin1 <- !validUTF8(lines)
  lines[latin1] <- iconv(lines[latin1], "latin1", "UTF-8")
  Encoding(lines) <- "UTF-8"
  lines
}

# A file with one row per person and the column names in its first line. The
# columns are separated by tabs, semicolons or commas, whichever the first line
# has outside quotes, in that order, else by spaces. Read with R's own reader:
# quoted text, blank or NA values as missing. Blank lines are skipped, so row k
# of the data is line `which(grepl("[^[:space:]]", .pex_file_lines(path)))[k +
# 1]` of the file. An unnamed column at the end with no values (from
# separators at the ends of the lines) is dropped.
.pex_read_data_file <- function(path) {
  refuse <- function(...) stop(..., call. = FALSE)
  lines <- .pex_file_lines(path)
  filled <- which(grepl("[^[:space:]]", lines))
  if (length(filled) == 0L) refuse("The file is empty.")
  first <- filled[1L]
  if (length(filled) == 1L) refuse("The file has no rows below its first line.")
  names_line <- gsub("\"[^\"]*\"", "", lines[first])
  sep <- ""
  for (s in c("\t", ";", ",")) {
    if (grepl(s, names_line, fixed = TRUE)) {
      sep <- s
      break
    }
  }
  con <- textConnection(lines[filled], encoding = "UTF-8")
  fields <- tryCatch(utils::count.fields(con, sep = sep, quote = "\"", blank.lines.skip = FALSE,
                                         comment.char = ""),
                     finally = close(con))
  fields <- fields[seq_along(filled)]
  bad <- which(is.na(fields) | fields != fields[1L])[1L]
  if (!is.na(bad)) {
    if (is.na(fields[bad])) {
      refuse("Line ", filled[bad], " of the file has a quote that does not close on the same line.")
    }
    refuse("Line ", filled[bad], " of the file has ", fields[bad],
           if (fields[bad] == 1L) " value" else " values", ", but its first line names ",
           fields[1L], " columns.")
  }
  x <- utils::read.table(text = lines[filled], header = TRUE, sep = sep, quote = "\"", dec = ".",
                         na.strings = c("", "NA"), comment.char = "", check.names = FALSE,
                         stringsAsFactors = FALSE, strip.white = TRUE)
  # The names are checked before the columns are taken: `[` would make
  # repeated names unique.
  keep <- nzchar(names(x)) | !vapply(x, \(v) all(is.na(v)), logical(1))
  if (sum(keep) < 2L) {
    refuse("The file has only one column: separate the columns with commas, semicolons or tabs.")
  }
  if (!all(nzchar(names(x)[keep])) || anyDuplicated(names(x)[keep])) {
    refuse("Every column needs a name of its own in the first line of the file.")
  }
  x[keep]
}

# Puts `expression` into strategy `strategy` of the model: as the curve of
# alive state `state` of a partitioned survival model, or as the transition
# probability from `from` to `to` of a Markov model. A formula already there
# is replaced in place.
.pex_place_formula <- function(model, strategy, expression, state = NULL, from = NULL,
                               to = NULL) {
  refuse <- function(...) stop(..., call. = FALSE)
  chosen <- function(x) length(x) == 1L && !is.na(x) && nzchar(x)
  if (!chosen(strategy)) refuse("Choose the strategy.")
  if (!strategy %in% model$strategies$name) refuse("There is no strategy ", .pex_q(strategy), ".")
  x <- unclass(model)
  if (model$type == "psm") {
    if (!chosen(state)) refuse("Choose the state of the curve.")
    if (!state %in% model$states$name[!model$states$dead]) {
      refuse(.pex_q(state), " is not an alive state of the model.")
    }
    k <- which(x$curves$strategy == strategy & x$curves$state == state)
    if (length(k) > 0L) {
      x$curves$expression[k] <- expression
    } else {
      x$curves <- rbind(x$curves, data.frame(strategy = strategy, state = state,
                                             expression = expression))
    }
  } else {
    if (!chosen(from) || !chosen(to)) refuse("Choose the states the transition goes from and to.")
    unknown <- setdiff(c(from, to), model$states$name)
    if (length(unknown) > 0L) refuse(.pex_q(unknown[1L]), " is not a state of the model.")
    k <- which(x$transitions$strategy == strategy & x$transitions$from == from &
                 x$transitions$to == to)
    if (length(k) > 0L) {
      x$transitions$expression[k] <- expression
    } else {
      x$transitions <- rbind(x$transitions, data.frame(strategy = strategy, from = from, to = to,
                                                       expression = expression))
    }
  }
  .pex_as_model(x)
}

# A message of pex_fit_survival() or pex_add_survival_fit() as the page shows
# it: without the function's name, and a row of the data as its line in the
# file (`lines` holds the line of each row the function was given).
.pex_fit_message <- function(msg, lines = NULL) {
  msg <- sub("^[a-z_]+\\(\\): ", "", msg)
  row <- regmatches(msg, regexec("^row ([0-9]+) of ", msg))[[1L]]
  if (length(row) > 0L && !is.null(lines)) {
    msg <- sub(row[1L], paste0("line ", lines[as.integer(row[2L])], " of the file: "), msg,
               fixed = TRUE)
  }
  paste0(toupper(substr(msg, 1L, 1L)), substring(msg, 2L))
}

# A message of pex_reconstruct_ipd() in the page's words: its arguments as the
# boxes of the page, and a row of a table as the line pasted.
.pex_rebuild_message <- function(msg, points_lines = NULL, at_risk_lines = NULL) {
  msg <- sub("^pex_reconstruct_ipd\\(\\): ", "", msg)
  row <- regmatches(msg, regexec("\\brow ([0-9]+)", msg, perl = TRUE))[[1L]]
  lines <- if (grepl("at.risk", msg)) at_risk_lines else points_lines
  if (length(row) > 0L && !is.null(lines)) {
    msg <- sub(row[1L], paste("line", lines[as.integer(row[2L])]), msg, fixed = TRUE)
  }
  words <- c("'curve' needs" = "the points need", "'curve'" = "the points",
             "'at_risk'" = "the numbers at risk", "'events'" = "the total number of events",
             ", or NULL." = ".",
             "(divide percentages by 100)" = "(tick Percentages for readings from 0 to 100)")
  for (w in names(words)) msg <- gsub(w, words[[w]], msg, fixed = TRUE)
  paste0(toupper(substr(msg, 1L, 1L)), substring(msg, 2L))
}

# A note under one of the page's buttons: what was done, then any warnings, or
# the error that stopped it.
.pex_fit_note <- function(done = NULL, warnings = character(0), error = NULL) {
  item <- function(severity, text) {
    shiny::tags$li(class = paste0("pex-check pex-check-", severity),
                   shiny::tags$span(class = "pex-check-tag",
                                    if (severity == "error") "Error" else "Warning"),
                   text)
  }
  shiny::tagList(
    if (!is.null(done)) shiny::p(done),
    if (!is.null(error) || length(warnings) > 0L) {
      shiny::tags$ul(class = "pex-checks", if (!is.null(error)) item("error", error),
                     lapply(warnings, \(w) item("warning", w)))
    })
}

.pex_fit_ui <- function() {
  dists <- names(.pex_mle_dists)
  dist_choices <- stats::setNames(dists, .pex_fit_labels[dists])
  bslib::nav_panel(
    "6a. Fit survival curves", value = "fit",
    .pex_intro(shiny::p(
      "Fit parametric survival curves to patient data, or to patient data rebuilt from a",
      "published Kaplan-Meier curve, and put the curve you choose into the model. Its",
      "parameters keep their uncertainty, as standard errors and correlations, for the",
      "probabilistic analysis.")),
    .pex_guided("fit"),
    bslib::card(
      bslib::card_header("Data"),
      shiny::div(class = "pex-inline",
                 shiny::radioButtons("fit_source", NULL,
                                     c("Patient data from a file" = "file",
                                       "A published Kaplan-Meier curve" = "published"),
                                     inline = TRUE),
                 shiny::selectInput("fit_unit", "Unit of the times",
                                    c("Choose the unit" = "", "years", "months", "weeks", "days"),
                                    width = "12rem")),
      shiny::conditionalPanel(
        "input.fit_source == 'file'",
        shiny::p(class = "text-muted",
                 "A CSV or tab-separated file with one row per person and the names of the",
                 "columns in its first line: the time of each person's event or censoring,",
                 "whether it is an event (1) or a censoring (0), and optionally a group such",
                 "as the arm. Write numbers with a decimal point."),
        shiny::fileInput("fit_file", "File", accept = c(".csv", ".txt", ".tsv"), width = "24rem"),
        shiny::uiOutput("fit_file_note"),
        shiny::div(class = "pex-inline",
                   shiny::selectInput("fit_time", "Time column", character(0), width = "14rem"),
                   shiny::selectInput("fit_event", "Event column (1 or 0)", character(0),
                                      width = "14rem"),
                   shiny::selectInput("fit_group", "Group column (optional)", character(0),
                                      width = "14rem"))),
      shiny::conditionalPanel(
        "input.fit_source == 'published'",
        shiny::p(class = "text-muted",
                 "Read the curve with a digitizer such as WebPlotDigitizer, clicking both ends",
                 "of each drop, and paste the points: time, then survival, one per line. Type",
                 "the numbers at risk printed under the figure, from time 0, and the total",
                 "number of events if the paper gives it. Rebuild each curve of the figure under",
                 "its own name."),
        shiny::textInput("rb_name", "Name of the curve (for example the arm)", "",
                         width = "24rem"),
        bslib::layout_columns(
          col_widths = c(6, 6),
          shiny::textAreaInput("rb_points", "Points read off the curve: time and survival",
                               "", rows = 10, width = "100%"),
          shiny::textAreaInput("rb_at_risk", "Numbers at risk: time and number", "", rows = 10,
                               width = "100%")),
        shiny::div(class = "pex-inline",
                   shiny::checkboxInput("rb_percent", "Percentages (readings from 0 to 100)",
                                        FALSE),
                   shiny::numericInput("rb_events", "Total events (if published)", NULL, min = 0,
                                       step = 1, width = "14rem"),
                   shiny::actionButton("rb_add", "Rebuild the patient data",
                                       class = "btn-primary pex-btn-inline")),
        shiny::uiOutput("rb_note"),
        .pex_table_div("rb_table"),
        shiny::div(class = "pex-actions",
                   shiny::actionButton("rb_clear", "Remove the rebuilt curves")))),
    bslib::card(
      bslib::card_header("Fit"),
      shiny::div(class = "pex-inline",
                 shiny::textInput("fit_name", "Name of the parameters", "os", width = "12rem"),
                 shiny::selectInput("fit_cure", "Cure fraction",
                                    c("None" = "none", "Mixture cure model" = "mixture",
                                      "Non-mixture cure model" = "non_mixture"),
                                    width = "14rem"),
                 shiny::conditionalPanel(
                   "input.set_type == 'markov'",
                   shiny::selectInput("fit_clock", "Time in the formulas",
                                      c("Since the start of the model" = "time",
                                        "Since entering the state" = "time_in_state"),
                                      width = "16rem"))),
      shiny::conditionalPanel(
        "input.fit_source == 'published' || !!input.fit_group",
        shiny::checkboxGroupInput("fit_groups", "Groups to fit", character(0), inline = TRUE),
        shiny::p(class = "text-muted",
                 "Several groups get one curve with a group effect on its location parameter",
                 "(and, in a cure model, on its cure fraction), so they share its shape; for",
                 "separate curves, fit one group at a time under different names.")),
      shiny::checkboxGroupInput("fit_dists", "Distributions", dist_choices, selected = dists,
                                inline = TRUE),
      # Spline curves have no cure model (D112).
      shiny::conditionalPanel(
        "input.fit_cure == 'none'",
        shiny::div(class = "pex-inline",
                   shiny::checkboxGroupInput("fit_spline_scales", "Spline curves",
                                             c("Hazard scale" = "spline",
                                               "Odds scale" = "spline_odds",
                                               "Normal scale" = "spline_normal"),
                                             inline = TRUE),
                   shiny::checkboxGroupInput("fit_spline_knots", "Internal knots",
                                             as.character(1:5), selected = c("1", "2"),
                                             inline = TRUE))),
      shiny::div(class = "pex-actions",
                 shiny::actionButton("fit_run", "Fit the curves", class = "btn-primary")),
      shiny::uiOutput("fit_note"),
      .pex_table_div("fit_table"),
      shiny::selectInput("fit_plot_type", "Plot",
                         c("Survival" = "survival", "Hazard" = "hazard",
                           "Log cumulative hazard" = "cloglog"), width = "14rem"),
      shiny::conditionalPanel(
        "input.fit_plot_type != 'cloglog'",
        shiny::checkboxGroupInput("fit_show", "Curves in the plot", character(0), inline = TRUE)),
      .pex_plot_output("fit_plot", 420),
      shiny::p(class = "text-muted",
               "The curves run to the end of the model's time horizon. The hazard is the risk",
               "of the event at each time among those still at risk: in the data, the events",
               "divided by the time at risk in intervals with equal numbers of events; in each",
               "curve, a shape that carries on beyond the data and decides the extrapolation.",
               "On the log cumulative hazard plot, parallel lines suggest that one curve with",
               "a group effect suits the groups, and straight lines suggest a Weibull curve.",
               "Choose a curve by how closely it follows the data and by whether its",
               "extrapolation is plausible, not by AIC alone. A cure model's curve levels off",
               "at its cure fraction, the share of people who never have the event; the table",
               "under Add to the model gives each group's cure fraction with its 95% interval.",
               "A spline curve bends at its knots, placed at quantiles of the event times, to",
               "follow the data more closely; beyond the last event it carries on as a",
               "Weibull (hazard scale), log-logistic (odds scale) or lognormal (normal scale)",
               "curve. The data are not saved with the model; the parameters you add are.")),
    bslib::card(
      bslib::card_header("Add to the model"),
      shiny::p(class = "text-muted",
               "Add a curve's parameters to use them in your own formulas, for example with a",
               "hazard ratio, or put its formula straight into the model. Undo takes back",
               "either."),
      shiny::div(class = "pex-inline",
                 shiny::selectInput("fit_use", "Curve", character(0), width = "14rem"),
                 shiny::selectInput("fit_pattern", "Group", character(0), width = "14rem")),
      .pex_table_div("fit_params"),
      .pex_table_div("fit_formulas"),
      shiny::div(class = "pex-actions",
                 shiny::actionButton("fit_add", "Add the parameters to the model")),
      shiny::div(class = "pex-inline",
                 shiny::selectInput("fit_strategy", "Strategy", character(0), width = "14rem"),
                 shiny::conditionalPanel(
                   "input.set_type == 'psm'",
                   shiny::selectInput("fit_state", "Curve of the state", character(0),
                                      width = "14rem")),
                 shiny::conditionalPanel(
                   "input.set_type == 'markov'",
                   shiny::div(class = "pex-inline",
                              shiny::selectInput("fit_from", "Transition from", character(0),
                                                 width = "12rem"),
                              shiny::selectInput("fit_to", "to", character(0),
                                                 width = "12rem"))),
                 shiny::actionButton("fit_place", "Add the parameters and use the formula",
                                     class = "btn-primary pex-btn-inline")),
      shiny::uiOutput("fit_add_note")))
}

# The page's logic. `model`, `set_model()` and `show_model()` are the app's:
# each change of the model is one set_model() step, after which show_model()
# shows the model again. Returns the page's state for tests: the file's data,
# the rebuilt curves and the fits.
.pex_fit_server <- function(input, output, session, model, set_model, show_model) {
  file_data <- shiny::reactiveVal(NULL)
  data_lines <- NULL
  rebuilt <- shiny::reactiveVal(list())
  fits <- shiny::reactiveVal(NULL)
  notes <- shiny::reactiveValues(file = NULL, rebuild = NULL, fit = NULL, add = NULL)
  chosen <- function(x) length(x) == 1L && !is.na(x) && nzchar(x)

  # A file that cannot be read also removes the one read before, so that no
  # fit uses it unnoticed.
  shiny::observeEvent(input$fit_file, {
    file <- input$fit_file
    x <- tryCatch(.pex_read_data_file(file$datapath), error = function(e) {
      notes$file <- .pex_fit_note(error = conditionMessage(e))
      NULL
    })
    file_data(x)
    data_lines <<- NULL
    if (!is.null(x)) {
      data_lines <<- which(grepl("[^[:space:]]", .pex_file_lines(file$datapath)))[-1L]
      shown <- utils::head(names(x), 8L)
      notes$file <- .pex_fit_note(paste0(
        format(nrow(x), big.mark = ","), if (nrow(x) == 1L) " row and " else " rows and ",
        ncol(x), " columns read from ", file$name, ": ", paste(shown, collapse = ", "),
        if (ncol(x) > length(shown)) ", ...", "."))
    }
    columns <- c("Choose a column" = "", names(x))
    shiny::updateSelectInput(session, "fit_time", choices = columns, selected = "")
    shiny::updateSelectInput(session, "fit_event", choices = columns, selected = "")
    shiny::updateSelectInput(session, "fit_group", choices = c("No groups" = "", names(x)),
                             selected = "")
  })
  output$fit_file_note <- shiny::renderUI(notes$file)

  # The groups that can be fitted: new ones are ticked, the others keep the
  # user's choice.
  shown_groups <- character(0)
  shiny::observe({
    groups <- if (identical(input$fit_source, "published")) {
      names(rebuilt())
    } else if (!is.null(file_data()) && chosen(input$fit_group) &&
               input$fit_group %in% names(file_data())) {
      g <- file_data()[[input$fit_group]]
      sort(unique(as.character(g[!is.na(g)])))
    } else {
      character(0)
    }
    if (identical(groups, shown_groups)) return()
    ticked <- intersect(shiny::isolate(input$fit_groups), groups)
    selected <- groups[groups %in% ticked | !groups %in% shown_groups]
    shown_groups <<- groups
    shiny::updateCheckboxGroupInput(session, "fit_groups", choices = groups, selected = selected,
                                    inline = TRUE)
  })

  shiny::observeEvent(input$rb_add, {
    pasted <- tryCatch(list(points = .pex_read_pasted(input$rb_points, "points"),
                            at_risk = .pex_read_pasted(input$rb_at_risk, "at_risk")),
                       error = function(e) {
                         notes$rebuild <- .pex_fit_note(error = conditionMessage(e))
                         NULL
                       })
    if (is.null(pasted)) return()
    points <- pasted$points
    point_lines <- attr(points, "lines")
    if (isTRUE(input$rb_percent)) {
      bad <- which(points$survival < 0 | points$survival > 100)
      if (length(bad) > 0L) {
        notes$rebuild <- .pex_fit_note(error = paste0(
          "With Percentages ticked, survival readings go from 0 to 100: line ",
          point_lines[bad[1L]], " has ", format(points$survival[bad[1L]]), "."))
        return()
      }
      if (all(points$survival <= 1)) {
        notes$rebuild <- .pex_fit_note(error = paste(
          "Percentages is ticked, but every survival reading is 1 or less: untick it for",
          "readings from 0 to 1."))
        return()
      }
      points$survival <- points$survival / 100
    }
    events <- input$rb_events
    if (length(events) != 1L || is.na(events)) events <- NULL
    caught <- character(0)
    ipd <- tryCatch(
      withCallingHandlers(
        pex_reconstruct_ipd(data.frame(time = points$time, survival = points$survival),
                            data.frame(time = pasted$at_risk$time, n = pasted$at_risk$n), events),
        warning = function(w) {
          caught <<- c(caught, .pex_rebuild_message(conditionMessage(w)))
          invokeRestart("muffleWarning")
        }),
      error = function(e) {
        notes$rebuild <- .pex_fit_note(error = .pex_rebuild_message(
          conditionMessage(e), point_lines, attr(pasted$at_risk, "lines")))
        NULL
      })
    if (is.null(ipd)) return()
    curves <- rebuilt()
    name <- trimws(if (is.null(input$rb_name)) "" else input$rb_name)
    if (!nzchar(name)) name <- paste("Curve", length(curves) + 1L)
    curves[[name]] <- ipd
    rebuilt(curves)
    notes$rebuild <- .pex_fit_note(
      paste0("Rebuilt ", format(nrow(ipd), big.mark = ","), " people, ",
             format(sum(ipd$event), big.mark = ","), " with an event, for ", .pex_q(name), "."),
      caught)
  })
  shiny::observeEvent(input$rb_clear, {
    rebuilt(list())
    notes$rebuild <- NULL
  })
  output$rb_note <- shiny::renderUI(notes$rebuild)
  output$rb_table <- shiny::renderTable({
    curves <- rebuilt()
    if (length(curves) == 0L) return(NULL)
    at_risk <- vapply(curves, function(x) {
      ar <- attr(x, "at_risk")
      differ <- ar$rebuilt != ar$published
      if (!any(differ)) return("as published")
      paste(ar$rebuilt[differ], "instead of", ar$published[differ], "at time",
            format(ar$time[differ]), collapse = "; ")
    }, "")
    data.frame(Curve = names(curves), People = vapply(curves, nrow, 1L),
               Events = vapply(curves, \(x) sum(x$event), 1), "Numbers at risk" = at_risk,
               check.names = FALSE)
  }, digits = 0)

  shiny::observeEvent(input$fit_run, {
    fail <- function(msg) notes$fit <- .pex_fit_note(error = msg)
    if (!chosen(input$fit_unit)) return(fail("Choose the unit of the times."))
    lines <- NULL
    if (identical(input$fit_source, "published")) {
      curves <- rebuilt()
      if (length(curves) == 0L) return(fail("Rebuild at least one published curve first."))
      curves <- curves[names(curves) %in% input$fit_groups]
      if (length(curves) == 0L) return(fail("Choose at least one group to fit."))
      d <- do.call(rbind, lapply(names(curves), function(nm) {
        data.frame(time = curves[[nm]]$time, event = curves[[nm]]$event, arm = nm)
      }))
      time <- "time"
      event <- "event"
      group <- if (length(curves) > 1L) "arm"
      what <- paste0("the rebuilt ", if (length(curves) > 1L) "curves " else "curve ",
                     paste(.pex_q(names(curves)), collapse = ", "))
    } else {
      d <- file_data()
      if (is.null(d)) return(fail("Choose a file with one row per person."))
      time <- input$fit_time
      event <- input$fit_event
      if (!chosen(time) || !time %in% names(d)) return(fail("Choose the column with the times."))
      if (!chosen(event) || !event %in% names(d)) return(fail("Choose the column with the events."))
      lines <- data_lines
      # R reads numbers written with commas as text, of which the fit would
      # only say that the column must hold numbers.
      for (column in c(time, event)) {
        v <- d[[column]]
        given <- !is.na(v)
        comma <- given & grepl(",", v, fixed = TRUE)
        if (is.character(v) && any(comma) && all(grepl("^[-+]?[0-9][0-9.,]*$", v[given]))) {
          k <- which(comma)[1L]
          return(fail(paste0("The column ", .pex_q(column), " has numbers written with commas ",
                             "(line ", lines[k], " has ", .pex_q(v[k]), "): write numbers with a ",
                             "decimal point and no thousands separators.")))
        }
      }
      group <- NULL
      what <- "the file"
      if (chosen(input$fit_group) && input$fit_group %in% names(d)) {
        g <- d[[input$fit_group]]
        missing <- which(is.na(g))
        if (length(missing) > 0L) {
          return(fail(paste0("Line ", lines[missing[1L]], " of the file has no group in ",
                             .pex_q(input$fit_group), ": give everyone a group, or choose no ",
                             "group column.")))
        }
        keep <- as.character(g) %in% input$fit_groups
        groups <- unique(as.character(g[keep]))
        if (length(groups) == 0L) return(fail("Choose at least one group to fit."))
        d <- d[keep, , drop = FALSE]
        lines <- lines[keep]
        if (length(groups) > 1L) group <- input$fit_group
        what <- paste0(if (length(groups) > 1L) "the groups " else "the group ",
                       paste(.pex_q(sort(groups)), collapse = ", "), " of the file")
      }
    }
    name <- if (is.null(input$fit_name)) "" else trimws(input$fit_name)
    if (!nzchar(name)) return(fail("Name the parameters, for example os for overall survival."))
    cure <- if (chosen(input$fit_cure)) input$fit_cure else "none"
    # Each spline scale ticked, with each number of knots ticked; none with a
    # cure model, whose page hides them.
    splines <- character(0)
    if (cure == "none" && length(input$fit_spline_scales) > 0L) {
      if (length(input$fit_spline_knots) == 0L) {
        return(fail("Choose the number of internal knots of the spline curves."))
      }
      splines <- as.vector(outer(input$fit_spline_scales, input$fit_spline_knots, paste,
                                 sep = "_"))
    }
    distributions <- c(input$fit_dists, splines)
    if (length(distributions) == 0L) return(fail("Choose at least one distribution."))
    clock <- if (model()$type == "psm" || !chosen(input$fit_clock)) "time" else input$fit_clock
    f <- tryCatch(
      shiny::withProgress(message = "Fitting the curves", value = 0.5, {
        pex_fit_survival(d, time, event, name, group = group, distributions = distributions,
                         unit = input$fit_unit, clock = clock, cure = cure)
      }),
      error = function(e) {
        fail(.pex_fit_message(conditionMessage(e), lines))
        NULL
      })
    if (is.null(f)) return()
    fits(f)
    notes$add <- NULL
    tab <- attr(f, "table")
    failed <- tab[!tab$converged, , drop = FALSE]
    notes$fit <- .pex_fit_note(
      paste0("Fitted to ", format(nrow(d), big.mark = ","), " people from ", what, ", with ",
             format(sum(d[[event]] == 1), big.mark = ","), " events; times in ",
             input$fit_unit, "."),
      paste0("The ", failed$label, " curve ", failed$note, ".", recycle0 = TRUE))
    ok <- tab[tab$converged, , drop = FALSE]
    ok <- ok[order(ok$aic), , drop = FALSE]
    choices <- stats::setNames(ok$distribution, ok$label)
    shiny::updateSelectInput(session, "fit_use", choices = choices, selected = choices[1L])
    shiny::updateCheckboxGroupInput(session, "fit_show", choices = choices, selected = choices,
                                    inline = TRUE)
    levels <- attr(f, "data")$levels
    shiny::updateSelectInput(session, "fit_pattern",
                             choices = if (is.null(levels)) c("All the data" = "") else levels)
  })
  output$fit_note <- shiny::renderUI(notes$fit)
  output$fit_table <- shiny::renderTable({
    f <- fits()
    if (is.null(f)) return(NULL)
    tab <- attr(f, "table")
    tab <- tab[order(!tab$converged, tab$aic), , drop = FALSE]
    best <- if (any(tab$converged)) min(tab$aic[tab$converged]) else NA_real_
    out <- data.frame(Distribution = tab$label, Parameters = as.integer(tab$parameters),
                      "Log-likelihood" = tab$log_likelihood, AIC = tab$aic, BIC = tab$bic,
                      "AIC difference" = tab$aic - best, check.names = FALSE)
    if (any(nzchar(tab$note))) out$Note <- tab$note
    out
  }, digits = 2, na = "")
  output$fit_plot <- shiny::renderPlot({
    f <- fits()
    shiny::req(length(f) > 0L)
    shown <- intersect(input$fit_show, names(f))
    if (length(shown) == 0L) shown <- names(f)
    s <- model()$settings
    horizon <- s$n_cycles * s$cycle_length * .pex_unit_per_year[[attr(f, "data")$unit]]
    type <- if (chosen(input$fit_plot_type)) input$fit_plot_type else "survival"
    plot(f, distributions = shown, max_time = max(horizon, attr(f, "data")$time), type = type)
  })

  # The curve chosen to add, or NULL with a note.
  chosen_curve <- function() {
    f <- fits()
    if (is.null(f)) {
      notes$add <- .pex_fit_note(error = "Fit the curves first.")
      return(NULL)
    }
    if (!chosen(input$fit_use) || !input$fit_use %in% names(f)) {
      notes$add <- .pex_fit_note(error = "Choose a fitted curve.")
      return(NULL)
    }
    f[[input$fit_use]]
  }
  added_text <- function(curve) {
    p <- curve$parameters$name
    k <- nrow(curve$correlations)
    paste0("The model now has the curve's ", length(p),
           if (length(p) == 1L) " parameter (" else " parameters (", paste(p, collapse = ", "), ")",
           if (k == 1L) " and their correlation",
           if (k > 1L) paste(" and their", k, "correlations"),
           ".")
  }
  shiny::observeEvent(input$fit_add, {
    curve <- chosen_curve()
    if (is.null(curve)) return()
    m <- tryCatch(pex_add_survival_fit(model(), curve), error = function(e) {
      notes$add <- .pex_fit_note(error = .pex_fit_message(conditionMessage(e)))
      NULL
    })
    if (is.null(m)) return()
    set_model(m)
    show_model()
    notes$add <- .pex_fit_note(added_text(curve))
  })
  shiny::observeEvent(input$fit_place, {
    curve <- chosen_curve()
    if (is.null(curve)) return()
    psm <- model()$type == "psm"
    if (psm && curve$curve$clock != "time") {
      notes$add <- .pex_fit_note(error = paste(
        "This curve uses the time since entering a state, which the curves of a partitioned",
        "survival model cannot: fit it again."))
      return()
    }
    fm <- curve$formulas
    label <- setdiff(names(fm), c("survival", "probability", "cure_fraction"))
    k <- if (length(label) == 0L) 1L else match(input$fit_pattern, as.character(fm[[label[1L]]]))
    if (length(k) != 1L || is.na(k)) {
      notes$add <- .pex_fit_note(error = "Choose the group of the formula.")
      return()
    }
    formula <- if (psm) fm$survival[k] else fm$probability[k]
    m <- tryCatch(.pex_place_formula(pex_add_survival_fit(model(), curve), input$fit_strategy,
                                     formula, state = input$fit_state, from = input$fit_from,
                                     to = input$fit_to),
                  error = function(e) {
                    notes$add <- .pex_fit_note(error = .pex_fit_message(conditionMessage(e)))
                    NULL
                  })
    if (is.null(m)) return()
    set_model(m)
    show_model()
    where <- if (psm) {
      paste("The curve of", .pex_q(input$fit_state), "for", .pex_q(input$fit_strategy))
    } else {
      paste("The transition from", .pex_q(input$fit_from), "to", .pex_q(input$fit_to), "for",
            .pex_q(input$fit_strategy))
    }
    notes$add <- .pex_fit_note(paste0(added_text(curve), " ", where, " is now ", formula, "."))
  })
  output$fit_add_note <- shiny::renderUI(notes$add)
  output$fit_params <- shiny::renderTable({
    f <- fits()
    if (is.null(f) || !chosen(input$fit_use) || !input$fit_use %in% names(f)) return(NULL)
    p <- f[[input$fit_use]]$parameters
    data.frame(Parameter = p$name, Value = format(signif(p$value, 6)),
               SE = format(signif(p$se, 4)), "PSA distribution" = p$dist, check.names = FALSE)
  })
  output$fit_formulas <- shiny::renderTable({
    f <- fits()
    if (is.null(f) || !chosen(input$fit_use) || !input$fit_use %in% names(f)) return(NULL)
    fm <- f[[input$fit_use]]$formulas
    out <- fm[setdiff(names(fm), c("survival", "probability", "cure_fraction"))]
    out$Formula <- if (model()$type == "psm") fm$survival else fm$probability
    cf <- f[[input$fit_use]]$cure_fraction
    if (!is.null(cf)) {
      num <- \(v) formatC(v, digits = 3, format = "fg", flag = "#")
      out[["Cure fraction (95% interval)"]] <- paste0(num(cf$estimate), " (", num(cf$lower),
                                                      " to ", num(cf$upper), ")")
    }
    out
  })

  # The strategies and states to put a formula in, kept in step with the model.
  shown_targets <- NULL
  shiny::observe({
    m <- model()
    targets <- list(m$strategies$name, m$states$name, m$states$dead)
    if (identical(targets, shown_targets)) return()
    shown_targets <<- targets
    keep <- function(id, choices) {
      current <- shiny::isolate(input[[id]])
      if (chosen(current) && current %in% choices) current else choices[1L]
    }
    alive <- m$states$name[!m$states$dead]
    shiny::updateSelectInput(session, "fit_strategy", choices = m$strategies$name,
                             selected = keep("fit_strategy", m$strategies$name))
    shiny::updateSelectInput(session, "fit_state", choices = alive,
                             selected = keep("fit_state", alive))
    shiny::updateSelectInput(session, "fit_from", choices = m$states$name,
                             selected = keep("fit_from", m$states$name))
    shiny::updateSelectInput(session, "fit_to", choices = m$states$name,
                             selected = keep("fit_to", m$states$name))
  })

  list(data = file_data, rebuilt = rebuilt, fits = fits)
}
