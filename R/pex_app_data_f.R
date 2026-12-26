# The app's panel for a table of data (items 214, 228): each column's summary,
# correlations, a test of one or two columns, and a regression whose
# coefficients become parameters. The data stay in the session.

.pex_data_tests <- c("Chosen from the columns" = "auto", "t-test (two groups)" = "t",
                     "Rank-sum test (two groups)" = "wilcoxon",
                     "Analysis of variance" = "anova", "Kruskal-Wallis test" = "kruskal",
                     "Chi-squared test" = "chisq", "Fisher's exact test" = "fisher",
                     "Pearson's correlation" = "pearson", "Spearman's correlation" = "spearman",
                     "Shapiro-Wilk test of normality" = "shapiro",
                     "Mean and its confidence interval" = "one_t")

.pex_data_panel <- function() {
  bslib::accordion_panel(
    "A table of data: statistics, tests and regressions",
    shiny::p(class = "text-muted",
             "A table of patients' data, from a CSV file or pasted with the columns' names in",
             "its first line: each column's summary, the correlations of the columns of",
             "numbers, a test of one or two columns, and a regression whose coefficients",
             "become parameters and whose prediction becomes a calculation, such as a risk",
             "equation. The data stay in this session; the model keeps only what is added to",
             "it. A file, when given, is used before pasted text."),
    shiny::div(class = "pex-inline",
               shiny::fileInput("ds_file", "A CSV file", accept = c(".csv", ".txt", "text/csv"),
                                width = "18rem"),
               shiny::textAreaInput("ds_text", "Or paste the table", "", width = "28rem",
                                    rows = 3, placeholder = "age, sex, event\n64, F, 0\n71, M, 1")),
    shiny::uiOutput("ds_note"),
    shiny::div(class = "pex-scroll", shiny::tableOutput("ds_summary")),
    shiny::div(class = "pex-scroll", shiny::tableOutput("ds_cor")),
    shiny::h6(class = "mt-3", "A test"),
    shiny::div(class = "pex-inline",
               shiny::selectInput("ds_x", "Column", character(0), width = "12rem"),
               shiny::selectInput("ds_y", "Against (optional)", character(0), width = "12rem"),
               shiny::selectInput("ds_test", "Test", .pex_data_tests, width = "17rem"),
               shiny::actionButton("ds_run_test", "Run the test", class = "pex-btn-inline")),
    shiny::uiOutput("ds_test_result"),
    shiny::h6(class = "mt-3", "A regression"),
    shiny::div(class = "pex-inline",
               shiny::selectInput("ds_outcome", "Outcome", character(0), width = "12rem"),
               shiny::selectizeInput("ds_covariates", "Covariates", character(0), multiple = TRUE,
                                     width = "18rem"),
               shiny::selectInput("ds_family", "Regression",
                                  c("Linear" = "linear",
                                    "Logistic (an outcome of 0 and 1)" = "logistic",
                                    "Poisson (counts)" = "poisson"), width = "16rem"),
               shiny::conditionalPanel(
                 "input.ds_family == 'poisson'",
                 shiny::selectInput("ds_exposure", "Time at risk (optional)", character(0),
                                    width = "12rem")),
               shiny::actionButton("ds_fit", "Fit", class = "pex-btn-inline")),
    shiny::uiOutput("ds_fit_note"),
    shiny::div(class = "pex-scroll", shiny::tableOutput("ds_fit_table")),
    shiny::div(class = "pex-inline",
               shiny::textInput("ds_name", "Name of the prediction", "p_event", width = "12rem"),
               shiny::actionButton("ds_add", "Add its parameters and calculation",
                                   class = "pex-btn-inline")),
    shiny::p(class = "small text-muted",
             "The cohort's characteristics start at the data's means (and most common values);",
             "change them in the parameters named x_ and the prediction's name."))
}

.pex_data_server <- function(input, output, session, model, set_model, push_grid) {
  failed <- function(e) shiny::div(class = "text-danger", role = "alert", conditionMessage(e))
  data <- shiny::reactive({
    f <- input$ds_file
    text <- input$ds_text %||% ""
    tryCatch({
      if (!is.null(f)) {
        .pex_read_data_file(f$datapath, min_columns = 1L)
      } else if (nzchar(trimws(text))) {
        path <- tempfile(fileext = ".csv")
        on.exit(unlink(path), add = TRUE)
        writeLines(enc2utf8(text), path, useBytes = TRUE)
        .pex_read_data_file(path, min_columns = 1L)
      }
    }, error = function(e) e)
  })
  shiny::observe({
    d <- data()
    ok <- is.data.frame(d)
    cols <- if (ok) names(d) else character(0)
    nums <- if (ok) cols[vapply(d, is.numeric, logical(1))] else character(0)
    shiny::updateSelectInput(session, "ds_x", choices = cols)
    shiny::updateSelectInput(session, "ds_y", choices = c("(none)" = "", cols))
    shiny::updateSelectInput(session, "ds_outcome", choices = nums)
    shiny::updateSelectizeInput(session, "ds_covariates", choices = cols, selected = character(0))
    shiny::updateSelectInput(session, "ds_exposure", choices = c("(none)" = "", nums))
  })
  output$ds_note <- shiny::renderUI({
    d <- data()
    if (inherits(d, "error")) return(failed(d))
    if (is.data.frame(d)) {
      shiny::p(class = "small text-muted", format(nrow(d), big.mark = ","), " rows and ",
               ncol(d), if (ncol(d) == 1L) " column." else " columns.")
    }
  })
  output$ds_summary <- shiny::renderTable({
    d <- data()
    if (!is.data.frame(d)) return(NULL)
    s <- pex_describe_data(d)
    data.frame(Column = s$column, Type = s$type, N = s$n, Missing = s$missing,
               Mean = signif(s$mean, 4), SD = signif(s$sd, 4), Minimum = signif(s$min, 4),
               Median = signif(s$median, 4), Maximum = signif(s$max, 4), Distinct = s$distinct,
               `Most common` = s$most_common, check.names = FALSE)
  }, na = "")
  output$ds_cor <- shiny::renderTable({
    d <- data()
    if (!is.data.frame(d)) return(NULL)
    r <- attr(pex_describe_data(d), "correlations")
    if (is.null(r)) return(NULL)
    round(r, 3)
  }, rownames = TRUE, caption = "Correlations of the columns of numbers",
  caption.placement = "top")
  tested <- shiny::eventReactive(input$ds_run_test, {
    d <- data()
    if (!is.data.frame(d)) return(simpleError("Give a table of data first."))
    y <- input$ds_y %||% ""
    tryCatch(pex_test_data(d, input$ds_x, if (nzchar(y)) y, input$ds_test %||% "auto"),
             error = function(e) simpleError(sub("^pex_test_data\\(\\): ", "",
                                                 conditionMessage(e))))
  })
  output$ds_test_result <- shiny::renderUI({
    r <- tested()
    if (inherits(r, "error")) return(failed(r))
    num <- \(v) format(signif(v, 4), big.mark = ",")
    shiny::p(shiny::strong(r$test), ": ",
             if (is.finite(r$statistic)) paste0("statistic ", num(r$statistic),
                                                if (is.finite(r$df)) paste0(" (", num(r$df),
                                                  if (is.finite(r$df2)) paste0(" and ", num(r$df2)),
                                                  " degrees of freedom)"), "; "),
             "p = ", format.pval(r$p_value, digits = 3),
             if (is.finite(r$estimate)) paste0("; ", r$estimate_of, " ", num(r$estimate)),
             if (is.finite(r$lower)) paste0(" (95% CI ", num(r$lower), " to ", num(r$upper), ")"),
             "; ", format(r$n, big.mark = ","), " rows.")
  })
  fitted <- shiny::eventReactive(input$ds_fit, {
    d <- data()
    if (!is.data.frame(d)) return(simpleError("Give a table of data first."))
    outcome <- input$ds_outcome %||% ""
    covs <- setdiff(input$ds_covariates %||% character(0), outcome)
    if (!nzchar(outcome)) return(simpleError("Choose the outcome, a column of numbers."))
    # The formula is built from the columns' names, never read from text.
    rhs <- if (length(covs)) Reduce(\(a, b) call("+", a, b), lapply(covs, as.name)) else 1
    f <- stats::as.formula(call("~", as.name(outcome), rhs), env = baseenv())
    family <- input$ds_family %||% "linear"
    exposure <- input$ds_exposure %||% ""
    tryCatch(pex_fit_regression(d, f, family,
                                exposure = if (family == "poisson" && nzchar(exposure)) exposure),
             error = function(e) simpleError(sub("^pex_fit_regression\\(\\): ", "",
                                                 conditionMessage(e))))
  })
  output$ds_fit_note <- shiny::renderUI({
    fit <- fitted()
    if (inherits(fit, "error")) return(failed(fit))
    shiny::p(class = "small text-muted", fit$formula, ": ", format(fit$n, big.mark = ","),
             " rows; AIC ", format(round(fit$aic, 2)),
             if (is.finite(fit$sigma)) {
               paste0("; residual standard deviation ", signif(fit$sigma, 4))
             })
  })
  output$ds_fit_table <- shiny::renderTable({
    fit <- fitted()
    if (inherits(fit, "error")) return(NULL)
    t <- .pex_regression_table(fit)
    names(t) <- c("Term", "Estimate", "SE", "Lower 95%", "Upper 95%", "p", "Ratio")[seq_along(t)]
    t
  }, digits = 4)
  shiny::observeEvent(input$ds_add, {
    fit <- tryCatch(fitted(), error = function(e) e)
    if (!inherits(fit, "pex_regression")) {
      shiny::showNotification("Fit a regression first.", type = "warning")
      return()
    }
    d <- data()
    # The cohort's profile: each column's mean, or its most common value.
    cols <- unique(unlist(lapply(rownames(attr(fit$terms, "factors")) %||% character(0),
                                 \(e) all.vars(str2lang(e)))))
    profile <- lapply(cols, function(cl) {
      v <- d[[cl]][!is.na(d[[cl]])]
      if (is.numeric(v)) mean(v) else names(sort(table(as.character(v)), decreasing = TRUE))[1L]
    })
    names(profile) <- cols
    m <- tryCatch(pex_add_regression(model(), fit, trimws(input$ds_name %||% ""), profile),
                  error = function(e) {
                    shiny::showNotification(sub("^pex_add_regression\\(\\): ", "",
                                                conditionMessage(e)), type = "error")
                    NULL
                  })
    if (is.null(m)) return()
    set_model(m)
    for (sec in c("parameters", "correlations", "calculations")) push_grid(sec)
    shiny::showNotification("Added the regression's parameters and calculation.",
                            type = "message")
  })
}
