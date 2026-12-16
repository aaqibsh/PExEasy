# PEx Easy app: a PSA made elsewhere (D137) ---------------------------------------------

# A file of a PSA made elsewhere, read by .pex_samples_file() with the rows'
# names left out: its values (`values`, a matrix of doubles with the columns'
# names) and what was left out (`left`): NA for the rows' names, and the name
# of a first column that numbers the samples from 1 or 0 in order, as TreeAge
# and spreadsheets number iterations, when the file has another column and
# two or more rows. A value that is not a finite number stops with its column
# and line.
.pex_external_file <- function(path) {
  x <- .pex_samples_file(path, row_names = TRUE)
  lines <- attr(x, "lines")
  left <- if (isTRUE(attr(x, "row_names"))) NA_character_ else character(0)
  n <- nrow(x)
  first <- x[[1L]]
  if (ncol(x) > 1L && n > 1L && is.numeric(first) &&
      (isTRUE(all(first == seq_len(n))) || isTRUE(all(first == seq_len(n) - 1L)))) {
    left <- c(left, names(x)[1L])
    x <- x[-1L]
  }
  list(values = .pex_samples_columns(x, lines, names(x))$samples, left = left)
}

# Names in a note: the first ten, then how many more.
.pex_external_names <- function(x) {
  .pex_and(c(utils::head(x, 10L), if (length(x) > 10L) paste(length(x) - 10L, "more")))
}

# The note on a file of a PSA made elsewhere: what it gives and what was left
# out. `file` holds `values`, `left` and the file's `name`.
.pex_external_file_note <- function(file, role) {
  v <- file$values
  count <- function(k, one, many) {
    paste(formatC(k, format = "d", big.mark = ","), if (k == 1L) one else many)
  }
  left <- c(if (anyNA(file$left)) "the first column, without a name (the rows' names)",
            if (!all(is.na(file$left))) {
              paste(.pex_q(file$left[!is.na(file$left)]), "(the samples' numbers)")
            })
  paste0(role, ": ", count(nrow(v), "sample (row)", "samples (rows)"), " and ",
         count(ncol(v), "column", "columns"), " read from ", file$name, ": ",
         .pex_external_names(colnames(v)), ".",
         if (length(left) > 0L) paste0(" Left out: ", .pex_and(left), "."))
}

# A message of pex_psa() in the panel's words: its arguments are the files
# and the boxes of the panel.
.pex_external_message <- function(msg) {
  msg <- sub("^pex_psa\\(\\): ", "", msg)
  files <- c(cost = "costs", effect = "effects", parameters = "parameters")
  for (arg in names(files)) {
    msg <- gsub(paste0("(^|of |as |; )'", arg, "'"), paste0("\\1the file of ", files[[arg]]), msg)
  }
  msg <- sub("^'strategies' must name", "Names of the strategies must give", msg)
  msg <- sub("the order of 'strategies'", "the order of the names under Names of the strategies",
             msg, fixed = TRUE)
  msg <- sub("in 'strategies'", "under Names of the strategies", msg, fixed = TRUE)
  msg <- sub("^'wtp' ", "the willingness to pay ", msg)
  msg <- sub("^'currency' ", "the currency ", msg)
  msg <- sub("^'seed' must be NULL", "the random seed must be blank", msg)
  paste0(toupper(substr(msg, 1L, 1L)), substring(msg, 2L))
}

# The note of Use these samples: the PSA that the cards now show.
.pex_external_note <- function(psa) {
  p <- psa$model$parameters
  k <- nrow(p)
  fixed <- sum(p$dist == "fixed")
  parameters <- if (k == 0L) {
    "no parameters"
  } else {
    paste0(k, if (k == 1L) " parameter" else " parameters",
           if (fixed == k) {
             if (k == 1L) ", fixed" else ", all fixed"
           } else if (fixed > 0L) {
             paste0(", ", fixed, " of them fixed")
           }, if (fixed > 0L) " (one value in every sample)")
  }
  settings <- psa$model$settings
  paste0("A PSA of ", formatC(psa$n_sim, format = "d", big.mark = ","), " samples of ",
         length(psa$strategies), " strategies (", .pex_external_names(psa$strategies), ") and ",
         parameters, ", at ", .pex_money(settings$wtp, settings$currency),
         " per QALY: its results are below.")
}

# The PSA's note on a PSA made elsewhere, read from the files named.
.pex_external_psa_note <- function(files) {
  paste0("This PSA was made elsewhere: its samples were read from ", .pex_and(files),
         " (A PSA made elsewhere). The report and the methods describe the model, so they ",
         "leave it out.")
}

# The panel of the PSA's page that reads a PSA made elsewhere from files, in
# both views. The file boxes are drawn by the server, so that Clear the files
# can empty them.
.pex_external_panel <- function() {
  bslib::accordion(
    open = FALSE,
    bslib::accordion_panel(
      "A PSA made elsewhere",
      shiny::p(class = "text-muted",
               "The cards below can show a PSA made in a spreadsheet, in TreeAge or with",
               "another R package, from its samples. Each file is a CSV, tab-separated or",
               "text file with a row per sample and names in its first line: the costs and",
               "the effects (QALYs) have a column per strategy, in the same order, and the",
               "parameters, needed only for the value of information of parameters, a",
               "column per parameter. A first column of the rows' names or of the samples'",
               "numbers is left out. The PSA made elsewhere is shown until Run PSA runs the",
               "model's or another model is opened. The report and the methods describe the",
               "model, so they leave it out."),
      shiny::uiOutput("ext_files"),
      shiny::uiOutput("ext_files_note"),
      shiny::div(class = "pex-inline",
                 shiny::textAreaInput("ext_strategies", "Names of the strategies", "",
                                      width = "16rem", rows = 3, updateOn = "blur",
                                      placeholder = "One per line; blank: the columns' names"),
                 shiny::selectInput("ext_comparator", "Comparator", character(0),
                                    width = "14rem"),
                 shiny::numericInput("ext_wtp", "Willingness to pay per QALY", 20000, min = 0,
                                     step = 1000, width = "14rem", updateOn = "blur"),
                 shiny::textInput("ext_currency", "Currency", "GBP", width = "8rem",
                                  updateOn = "blur")),
      shiny::p(class = "text-muted",
               "The Random seed above is the seed of the standard errors of the value of",
               "information and of the study's data in the EVSI. If the samples were drawn in",
               "R, give it a value other than the seed that drew them before clicking Use these",
               "samples: with the same seed, these draws could reuse the samples' random",
               "numbers."),
      shiny::div(class = "pex-actions",
                 shiny::actionButton("ext_use", "Use these samples", class = "btn-primary"),
                 shiny::actionButton("ext_clear", "Clear the files")),
      shiny::uiOutput("ext_note")))
}

# The panel's server. A file is read when it is chosen. Use these samples
# makes the PSA with pex_psa() and shows it in the PSA's cards, with version
# NA in `psa_res()`: it is of no version of the model. Its note shows while
# the PSA shown is the one it made, until a file is chosen.
.pex_external_server <- function(input, output, session, psa_res) {
  ids <- c(cost = "ext_cost", effect = "ext_effect", parameters = "ext_parameters")
  roles <- c(cost = "Costs", effect = "Effects", parameters = "Parameters")
  files <- shiny::reactiveValues(cost = NULL, effect = NULL, parameters = NULL)
  drawn <- shiny::reactiveVal(0L)
  outcome <- shiny::reactiveVal(NULL)
  lapply(names(ids), function(role) {
    shiny::observeEvent(input[[ids[[role]]]], {
      f <- input[[ids[[role]]]]
      # The note of the last Use these samples was about the files before.
      outcome(NULL)
      files[[role]] <- tryCatch(c(.pex_external_file(f$datapath), list(name = f$name)),
                                error = \(e) list(error = conditionMessage(e), name = f$name))
    })
  })
  types <- c(".csv", ".txt", ".tsv")
  output$ext_files <- shiny::renderUI({
    drawn()
    shiny::div(class = "pex-inline",
               shiny::fileInput("ext_cost", "Costs", accept = types, width = "16rem"),
               shiny::fileInput("ext_effect", "Effects (QALYs)", accept = types, width = "16rem"),
               shiny::fileInput("ext_parameters", "Parameters (optional)", accept = types,
                                width = "16rem"))
  })
  output$ext_files_note <- shiny::renderUI({
    shiny::tagList(lapply(names(ids), function(role) {
      f <- files[[role]]
      if (is.null(f)) return(NULL)
      if (!is.null(f$error)) return(.pex_fit_note(error = paste0(roles[[role]], ": ", f$error)))
      .pex_fit_note(.pex_external_file_note(f, roles[[role]]))
    }))
  })
  # The strategies: the names given, else the columns of the costs, else
  # those of the effects, as pex_psa() takes them.
  strategy_names <- shiny::reactive({
    given <- .pex_lines(input$ext_strategies)
    if (length(given) > 0L) return(given)
    for (role in c("cost", "effect")) {
      v <- files[[role]]$values
      if (!is.null(v)) return(colnames(v))
    }
    character(0)
  })
  shiny::observe({
    choices <- strategy_names()
    current <- shiny::isolate(input$ext_comparator)
    shiny::updateSelectInput(session, "ext_comparator", choices = choices,
                             selected = if (isTRUE(current %in% choices)) {
                               current
                             } else {
                               utils::head(choices, 1L)
                             })
  })
  shiny::observeEvent(input$ext_use, {
    fail <- \(text) outcome(list(error = text))
    if (is.null(files$cost) || is.null(files$effect)) {
      return(fail("Choose the file of costs and the file of effects first."))
    }
    for (role in names(ids)) {
      error <- files[[role]]$error
      if (!is.null(error)) return(fail(paste0(roles[[role]], ": ", error)))
    }
    seed <- tryCatch(.pex_psa_seed(input$psa_seed), error = conditionMessage)
    if (is.character(seed)) return(fail(seed))
    strategies <- .pex_lines(input$ext_strategies)
    # A comparator that is not one of the strategies is a choice the box has
    # not yet replaced after the names changed: the box shows the first.
    comparator <- input$ext_comparator
    if (!isTRUE(comparator %in% strategy_names())) comparator <- NA
    psa <- tryCatch(pex_psa(files$cost$values, files$effect$values, files$parameters$values,
                            strategies = if (length(strategies) > 0L) strategies,
                            wtp = input$ext_wtp, comparator = comparator,
                            currency = input$ext_currency, seed = seed),
                    error = \(e) .pex_external_message(conditionMessage(e)))
    if (is.character(psa)) return(fail(psa))
    used <- Filter(Negate(is.null), list(files$cost, files$effect, files$parameters))
    psa_res(list(res = psa, version = NA_integer_, files = vapply(used, \(f) f$name, "")))
    outcome(list(psa = psa, note = .pex_external_note(psa)))
  })
  shiny::observeEvent(input$ext_clear, {
    for (role in names(ids)) files[[role]] <- NULL
    drawn(drawn() + 1L)
    outcome(NULL)
  })
  output$ext_note <- shiny::renderUI({
    o <- outcome()
    if (is.null(o)) return(NULL)
    if (!is.null(o$error)) return(.pex_fit_note(error = o$error))
    if (identical(psa_res()$res, o$psa)) .pex_fit_note(o$note)
  })
}
