# PEx Easy app: sets of samples for the PSA (D127) --------------------------------------

# The panel of 5. Parameters that adds and removes sets of samples. The guided
# view hides it with the correlations: both say how the PSA draws parameters
# together.
.pex_samples_panel <- function() {
  .pex_expert(bslib::accordion_panel(
    "Samples for the PSA (for example of a network meta-analysis)",
    shiny::p(class = "text-muted",
             "Some evidence comes as samples, such as the posterior samples of a network",
             "meta-analysis or the bootstrap samples of a regression. A set of samples has a",
             "row per sample and a column per parameter. In each sample of the PSA, the",
             "parameters of a set take the values of one of its samples together, which",
             "keeps their correlations. A set with as many samples as the PSA gives each",
             "sample of the PSA the sample with the same number, a larger one samples drawn",
             "at random, and a smaller one samples drawn with replacement. The parameters",
             "of a set take the distribution \"samples\" and lose their correlations above; the",
             "base case and the one-way analyses use their values and DSA ranges in the",
             "table."),
    shiny::uiOutput("smp_table"),
    shiny::conditionalPanel(
      "output.smp_has_sets",
      shiny::div(class = "pex-inline",
                 shiny::selectInput("smp_remove_set", "Set", character(0), width = "14rem"),
                 shiny::actionButton("smp_remove", "Remove the set", class = "pex-btn-inline"))),
    shiny::h6("Add a set"),
    shiny::p(class = "text-muted",
             "A CSV, tab-separated or text file with a row per sample and a column per",
             "parameter, named after the parameter in the first line; other columns are left",
             "out. Write numbers with a decimal point. A set with the name of one in the",
             "table replaces it."),
    shiny::fileInput("smp_file", "File of samples", accept = c(".csv", ".txt", ".tsv"),
                     width = "24rem"),
    shiny::uiOutput("smp_file_note"),
    shiny::textInput("smp_set", "Name of the set", "", width = "24rem",
                     placeholder = "Blank: the file's name"),
    shiny::radioButtons("smp_value", "Values of its parameters in the base case", width = "100%",
                        choiceNames = list("Keep their values in the table",
                                           "The means of their samples",
                                           "The medians of their samples"),
                        choiceValues = list("keep", "mean", "median")),
    shiny::actionButton("smp_add", "Add the set"),
    shiny::uiOutput("smp_note")), "correlations")
}

# A file of samples, read by .pex_read_data_file() with one column allowed,
# with the line of the file of each row as attribute `lines`. The reader skips
# blank lines, but in a file of one column a blank line between values is a
# sample without a value.
.pex_samples_file <- function(path, row_names = FALSE) {
  x <- .pex_read_data_file(path, min_columns = 1L, row_names = row_names)
  filled <- which(grepl("[^[:space:]]", .pex_file_lines(path)))
  if (ncol(x) == 1L && is.null(attr(x, "row_names"))) {
    gap <- setdiff(seq(filled[1L], max(filled)), filled)
    if (length(gap) > 0L) {
      stop("Column ", .pex_q(names(x)), " of the file has no value on line ", gap[1L], ".",
           call. = FALSE)
    }
  }
  attr(x, "lines") <- filled[-1L]
  x
}

# The columns of a file of samples that are named after parameters, as a
# matrix (`samples`), and the names of the others (`left_out`). `x` is the
# file's data from .pex_read_data_file(), `lines` the line of the file of each
# row, and `parameters` the model's names. A value that is not a finite number
# stops with its line, the first one of the first column with one.
.pex_samples_columns <- function(x, lines, parameters) {
  refuse <- function(...) stop(..., call. = FALSE)
  taken <- names(x) %in% parameters
  if (!any(taken)) {
    refuse("No column of the file is named after a parameter of the model: ",
           if (length(parameters) == 0L) {
             "the model has no parameters yet."
           } else {
             paste0("name the columns after the parameters in the table above, such as ",
                    .pex_q(parameters[1L]), ".")
           })
  }
  for (j in which(taken)) {
    v <- x[[j]]
    # read.table() makes a column with text character, and one of TRUE and
    # FALSE logical: neither holds numbers.
    num <- if (is.numeric(v)) {
      as.numeric(v)
    } else if (is.character(v)) {
      .pex_as_number(v)
    } else {
      rep(NA_real_, length(v))
    }
    i <- match(FALSE, is.finite(num))
    if (is.na(i)) next
    has <- paste0("Column ", .pex_q(names(x)[j]), " of the file has ")
    at <- paste0(" on line ", lines[i])
    if (is.na(v[i]) && !(is.numeric(v) && is.nan(v[i]))) refuse(has, "no value", at, ".")
    cell <- if (is.numeric(v)) format(v[i]) else as.character(v[i])
    if (is.numeric(v) || !is.na(num[i]) || is.nan(num[i])) {
      refuse(has, .pex_q(cell), at, ", which is not a finite number.")
    }
    refuse(has, .pex_q(cell), at, ", which is not a number: write numbers with a point for ",
           "decimals, such as 0.85.")
  }
  values <- unlist(lapply(x[taken], as.numeric), use.names = FALSE)
  list(samples = matrix(values, nrow(x), dimnames = list(NULL, names(x)[taken])),
       left_out = names(x)[!taken])
}

# What a file of samples gives, or the reason it gives nothing.
.pex_samples_file_note <- function(x, lines, file_name, parameters) {
  cols <- .pex_samples_columns(x, lines, parameters)
  n <- nrow(x)
  taken <- colnames(cols$samples)
  out <- cols$left_out
  paste0(formatC(n, format = "d", big.mark = ","),
         if (n == 1L) " sample (row) and " else " samples (rows) and ", ncol(x),
         if (ncol(x) == 1L) " column" else " columns", " read from ", file_name, ". Column",
         if (length(taken) > 1L) "s", " taken: ", .pex_and(taken), ".",
         if (length(out) > 0L) {
           paste0(" Left out, as no parameter has ",
                  if (length(out) == 1L) "this name: " else "these names: ", .pex_and(out), ".")
         })
}

# The name of a set from the name of its file: without its extension.
.pex_samples_set_name <- function(file_name) {
  name <- trimws(sub("[.][^.]*$", "", file_name))
  if (nzchar(name)) name else "Samples"
}

# What adding a set did. `fixed` names the parameters of the set it replaced
# that it does not have, which are now fixed.
.pex_samples_added <- function(set, parameters, n, value, replaced, fixed = character(0)) {
  one <- length(parameters) == 1L
  paste0("Set ", .pex_q(set), if (replaced) " replaced: " else " added: ", length(parameters),
         if (one) " parameter (" else " parameters (", .pex_and(parameters), "), ",
         formatC(n, format = "d", big.mark = ","), if (n == 1L) " sample. " else " samples. ",
         if (one) "Its distribution is now samples" else "Their distribution is now samples",
         if (value != "keep") {
           paste0(", and ", if (one) "its value the " else "their values the ", value,
                  if (!one) "s", if (one) " of its samples" else " of their samples")
         }, ".",
         if (length(fixed) > 0L) {
           paste0(" The set no longer has ", .pex_and(fixed),
                  if (length(fixed) == 1L) ", which is now fixed." else ", which are now fixed.")
         })
}

# The panel's server: a file read on upload, a set added or removed with one
# change each (Undo takes it back). The note of the last Add or Remove shows
# while the model is the one it left.
.pex_samples_server <- function(input, output, session, model, set_model, push_grid) {
  upload <- shiny::reactiveVal(NULL)
  outcome <- shiny::reactiveVal(NULL)
  done <- function(text = NULL, error = NULL) {
    outcome(list(model = shiny::isolate(model()), note = .pex_fit_note(text, error = error)))
  }
  # A file that cannot be read also removes the one read before.
  shiny::observeEvent(input$smp_file, {
    f <- input$smp_file
    outcome(NULL)
    x <- tryCatch(.pex_samples_file(f$datapath), error = \(e) conditionMessage(e))
    upload(if (is.character(x)) {
      list(error = x, name = f$name)
    } else {
      list(data = x, lines = attr(x, "lines"), name = f$name)
    })
  })
  # The samples and the parameters' names, which change less often than the
  # model: a set can have a million rows, so the table of the sets and the
  # file's note follow them only.
  samples <- shiny::reactiveVal(shiny::isolate(model()$samples))
  shiny::observe(samples(model()$samples))
  parameter_names <- shiny::reactiveVal(shiny::isolate(model()$parameters$name))
  shiny::observe(parameter_names(model()$parameters$name))
  output$smp_file_note <- shiny::renderUI({
    f <- upload()
    if (is.null(f)) return(NULL)
    if (!is.null(f$error)) return(.pex_fit_note(error = f$error))
    tryCatch(.pex_fit_note(.pex_samples_file_note(f$data, f$lines, f$name, parameter_names())),
             error = \(e) .pex_fit_note(error = conditionMessage(e)))
  })
  shiny::observeEvent(input$smp_add, {
    m <- model()
    f <- upload()
    if (is.null(f)) return(done(error = "Choose a file of samples first."))
    if (!is.null(f$error)) return(done(error = f$error))
    set <- trimws(input$smp_set %||% "")
    if (!nzchar(set)) set <- .pex_samples_set_name(f$name)
    value <- input$smp_value %||% "keep"
    cols <- tryCatch(.pex_samples_columns(f$data, f$lines, m$parameters$name),
                     error = \(e) conditionMessage(e))
    if (is.character(cols)) return(done(error = cols))
    new <- tryCatch(pex_set_samples(m, cols$samples, set, value),
                    error = \(e) conditionMessage(e))
    if (is.character(new)) return(done(error = new))
    # The parameters of the set replaced that the file does not have, which
    # pex_set_samples() makes fixed.
    p <- m$parameters
    fixed <- setdiff(intersect(unique(m$samples$parameter[m$samples$set == set]),
                               p$name[p$dist == "samples"]), colnames(cols$samples))
    set_model(new)
    push_grid("parameters")
    push_grid("correlations")
    done(.pex_samples_added(set, colnames(cols$samples), nrow(cols$samples), value,
                            set %in% m$samples$set, fixed))
  })
  shiny::observeEvent(input$smp_remove, {
    m <- model()
    set <- input$smp_remove_set
    if (!isTRUE(set %in% m$samples$set)) return(done(error = "Choose a set."))
    p <- m$parameters
    fixed <- intersect(unique(m$samples$parameter[m$samples$set == set]),
                       p$name[p$dist == "samples"])
    set_model(pex_set_samples(m, NULL, set))
    push_grid("parameters")
    push_grid("correlations")
    done(paste0("Set ", .pex_q(set), " removed",
                if (length(fixed) == 1L) paste0(": its parameter (", fixed, ") is now fixed"),
                if (length(fixed) > 1L) {
                  paste0(": its parameters (", .pex_and(fixed), ") are now fixed")
                }, "."))
  })
  output$smp_note <- shiny::renderUI({
    o <- outcome()
    if (!is.null(o) && identical(o$model, model())) o$note
  })
  # The sets to remove, sent only when they change; the choice stays while it
  # is one of them.
  shown <- NULL
  shiny::observe({
    sets <- unique(samples()$set)
    if (identical(sets, shown)) return()
    shown <<- sets
    selected <- shiny::isolate(input$smp_remove_set)
    if (!isTRUE(selected %in% sets)) selected <- utils::head(sets, 1L)
    shiny::updateSelectInput(session, "smp_remove_set", choices = sets, selected = selected)
  })
  output$smp_has_sets <- function(...) nrow(samples()) > 0L
  shiny::outputOptions(output, "smp_has_sets", suspendWhenHidden = FALSE)
  # The sets as the report shows them, with fewer digits.
  output$smp_table <- shiny::renderUI({
    s <- samples()
    if (nrow(s) == 0L) {
      return(shiny::p(class = "text-muted", "The model has no sets of samples."))
    }
    st <- .pex_samples_summary(list(samples = s))
    num <- \(x) ifelse(is.finite(x), .pex_num_label(x, 4), "")
    cells <- list(st$set, st$parameter, formatC(st$n, format = "d", big.mark = ","),
                  num(st$mean), num(st$lower), num(st$upper))
    right <- c(FALSE, FALSE, TRUE, TRUE, TRUE, TRUE)
    cell <- \(tag, x, j) tag(class = if (right[j]) "text-end", x)
    heads <- c("Set", "Parameter", "Samples", "Mean", "2.5%", "97.5%")
    head_row <- lapply(seq_along(heads), \(j) cell(shiny::tags$th, heads[j], j))
    shiny::tags$table(
      class = "table table-sm w-auto",
      shiny::tags$thead(shiny::tags$tr(head_row)),
      shiny::tags$tbody(lapply(seq_len(nrow(st)), function(k) {
        shiny::tags$tr(lapply(seq_along(cells), \(j) cell(shiny::tags$td, cells[[j]][k], j)))
      })))
  })
  invisible(NULL)
}
