# The app's page of Bayesian networks and influence diagrams (item 144): the
# network written as tables (comma-separated text), its probabilities given
# evidence, evidence cases from a file, an influence diagram solved and its
# PSA, and a network learned from a data file.

.pex_network_ui <- function() {
  area <- function(id, label, rows, placeholder) {
    shiny::textAreaInput(id, label, "", width = "100%", rows = rows,
                         placeholder = placeholder, resize = "vertical")
  }
  shiny::tagList(
    shiny::p(class = "text-muted",
             "A Bayesian network is a set of chance nodes, each with the probability of its",
             "states given the states of its parents; evidence, such as a test result, gives",
             "the probabilities of the others. With decisions and values of costs and effects",
             "it is an influence diagram, whose best policy is found for a willingness to pay.",
             "Write each table as comma-separated text with its column names on the first",
             "line, or start from an example."),
    shiny::div(class = "pex-inline",
               shiny::selectInput("net_example", "Example",
                                  c("Diagnosis (Bayesian network)" = "diagnosis",
                                    "Test and treat (influence diagram)" = "test_treat"),
                                  width = "18rem"),
               shiny::actionButton("net_load", "Fill in", class = "pex-btn-inline"),
               shiny::actionButton("net_check", "Check the network",
                                   class = "btn-primary pex-btn-inline")),
    bslib::layout_columns(
      col_widths = c(6, 6),
      area("net_nodes", "Nodes: name, kind, states, parents (model, reveals, n)", 6,
           "name,kind,states,parents\nDisease,chance,\"absent, present\",\nTest,chance,..."),
      area("net_probs", "Probabilities: node, parents, state, probability", 6,
           "node,parents,state,probability\nDisease,,present,0.1"),
      area("net_values", "Values (influence diagrams): node, parents, value, se", 4,
           "node,parents,value,se\nCost,Treat = yes,5000,500"),
      area("net_restrictions", "Options that cannot be chosen: decision, option, when", 4,
           "decision,option,when\nTreat,surgery,Test = no test")),
    # Shared rows and number ranges (survey A18).
    shiny::p(class = "small text-muted",
             "In a row's parents, a parent left out or written * holds for each of its states;",
             "several states are written with |, such as", shiny::code("Severity = mild|moderate"),
             ", and for a parent whose states are numbers a range, such as",
             shiny::code("Age >= 65"), "or", shiny::code("Age = 40..64"), ". The rows naming",
             "the most parents win, then the row with the fewest of their states, so a row",
             "can make an exception to a wider one."),
    shiny::verbatimTextOutput("net_info"),
    shiny::div(class = "pex-inline",
               shiny::downloadButton("net_live", "Live workbook (.xlsx)",
                                     class = "pex-btn-inline"),
               shiny::p(class = "text-muted small mb-0",
                        "The network with Excel formulas: its probabilities, the query with",
                        "the evidence below as likelihoods, or an influence diagram's",
                        "decision tree and policy at the willingness to pay below.")),
    bslib::card(
      bslib::card_header("Probabilities given evidence"),
      shiny::div(class = "pex-inline",
                 shiny::textInput("net_evidence", "Evidence", "", width = "24rem",
                                  placeholder = "Test = positive, Smoker = yes"),
                 shiny::actionButton("net_query", "Compute", class = "pex-btn-inline")),
      .pex_table_div("net_query_table"),
      shiny::fileInput("net_cases_file", "Evidence cases (a CSV file: a row per case)",
                       accept = ".csv", width = "24rem"),
      .pex_table_div("net_cases_table")),
    bslib::card(
      bslib::card_header("Influence diagram: the best policy"),
      shiny::div(class = "pex-inline",
                 shiny::numericInput("net_wtp", "Willingness to pay", 20000, min = 0,
                                     width = "12rem"),
                 shiny::actionButton("net_solve", "Solve", class = "pex-btn-inline"),
                 shiny::numericInput("net_psa_n", "PSA samples", 1000, min = 2, width = "10rem"),
                 shiny::actionButton("net_psa", "Run the PSA", class = "pex-btn-inline")),
      shiny::verbatimTextOutput("net_solution"),
      .pex_table_div("net_policy"),
      .pex_table_div("net_strategies"),
      .pex_plot_output("net_ceac", 320)),
    bslib::card(
      bslib::card_header("Learn a network from data"),
      shiny::p(class = "text-muted",
               "A CSV file with a row per patient and a column per variable. Numbers with",
               "many values are cut into groups; rows with a missing value are left out.",
               "The learned network fills the tables above."),
      shiny::div(class = "pex-inline",
                 shiny::fileInput("net_data", "Data (CSV)", accept = ".csv", width = "18rem"),
                 shiny::selectInput("net_score", "Score", c("BIC" = "bic", "BDeu" = "bdeu"),
                                    width = "8rem"),
                 shiny::numericInput("net_max_parents", "Most parents", 3, min = 0, max = 6,
                                     width = "8rem"),
                 shiny::textInput("net_forbidden", "Forbidden links", "", width = "14rem",
                                  placeholder = "A -> B, C -> D"),
                 shiny::textInput("net_required", "Required links", "", width = "14rem",
                                  placeholder = "Age -> Disease"),
                 shiny::actionButton("net_learn", "Learn", class = "pex-btn-inline")),
      shiny::verbatimTextOutput("net_learned")))
}

# A table written as comma-separated text, and back (blank text: no rows).
.pex_net_csv <- function(df) {
  if (is.null(df) || nrow(df) == 0L) return("")
  keep <- vapply(df, \(col) any(!is.na(col) & nzchar(as.character(col))), logical(1))
  con <- textConnection("out", "w", local = TRUE)
  on.exit(close(con))
  utils::write.csv(df[keep], con, row.names = FALSE, na = "")
  paste(out, collapse = "\n")
}

.pex_net_read <- function(text, what) {
  if (is.null(text) || !nzchar(trimws(text))) return(NULL)
  tryCatch(utils::read.csv(text = text, colClasses = "character", check.names = FALSE,
                           strip.white = TRUE, na.strings = character(0)),
           error = function(e) stop("The ", what, " table cannot be read: ",
                                    conditionMessage(e), call. = FALSE))
}

# Links written "A -> B, C -> D" as a two-column matrix.
.pex_net_links <- function(text) {
  parts <- .pex_net_split(text)
  if (length(parts) == 0L) return(NULL)
  ends <- lapply(parts, \(p) trimws(strsplit(p, "->", fixed = TRUE)[[1L]]))
  if (any(lengths(ends) != 2L)) stop("Write links as \"A -> B\", separated by commas.",
                                     call. = FALSE)
  do.call(rbind, ends)
}

.pex_network_server <- function(input, output, session) {
  net_now <- shiny::reactiveVal(NULL)
  solution <- shiny::reactiveVal(NULL)
  psa_now <- shiny::reactiveVal(NULL)
  note <- function(msg, type = "error") shiny::showNotification(msg, type = type, duration = 10)
  fill <- function(net) {
    nd <- net$nodes
    nd <- nd[c("name", "kind", "states", "parents", "model", "reveals", "n", "description")]
    nd$model[nd$model == "table"] <- ""
    nd$kind[nd$kind == "chance"] <- ""
    shiny::updateTextAreaInput(session, "net_nodes", value = .pex_net_csv(nd))
    shiny::updateTextAreaInput(session, "net_probs", value = .pex_net_csv(net$probabilities))
    shiny::updateTextAreaInput(session, "net_values", value = .pex_net_csv(net$values))
    shiny::updateTextAreaInput(session, "net_restrictions",
                               value = .pex_net_csv(net$restrictions))
    net_now(net)
  }
  build <- function() {
    tryCatch(pex_network(.pex_net_read(input$net_nodes, "nodes"),
                         .pex_net_read(input$net_probs, "probabilities"),
                         .pex_net_read(input$net_values, "values"),
                         .pex_net_read(input$net_restrictions, "restrictions")),
             error = function(e) conditionMessage(e))
  }
  shiny::observeEvent(input$net_load, fill(pex_network_example(input$net_example)))
  shiny::observeEvent(input$net_check, {
    net <- build()
    if (is.character(net)) note(sub("^pex_network\\(\\): ", "", net)) else net_now(net)
  })
  output$net_info <- shiny::renderPrint({
    net <- net_now()
    if (is.null(net)) cat("No network yet: fill in an example or write the tables.") else
      print(net)
  })
  current <- function() {
    net <- build()
    if (is.character(net)) {
      note(sub("^pex_network\\(\\): ", "", net))
      return(NULL)
    }
    net_now(net)
    net
  }
  query <- shiny::eventReactive(input$net_query, {
    net <- current()
    if (is.null(net)) return(NULL)
    tryCatch({
      ev <- .pex_net_config(input$net_evidence %||% "", names(net$kind)[net$kind %in%
                              c("chance", "decision")], net$states, "Evidence", "evidence")
      pex_network_query(net, as.list(ev))
    }, error = function(e) {
      note(sub("^[a-z_]+\\(\\): ", "", conditionMessage(e)))
      NULL
    })
  })
  output$net_query_table <- shiny::renderTable({
    q <- query()
    if (!is.null(q)) stats::setNames(q, c("Node", "State", "Before", "After the evidence"))
  }, digits = 4)
  output$net_cases_table <- shiny::renderTable({
    f <- input$net_cases_file
    if (is.null(f)) return(NULL)
    net <- shiny::isolate(current())
    if (is.null(net)) return(NULL)
    tryCatch(pex_network_cases(net, f$datapath), error = function(e) {
      note(sub("^pex_network_cases\\(\\): ", "", conditionMessage(e)))
      NULL
    })
  }, digits = 4)
  # The live workbook (D384) of the tables as they are on the page.
  output$net_live <- shiny::downloadHandler(
    filename = "network_live.xlsx",
    content = function(file) {
      net <- build()
      out <- if (is.character(net)) sub("^pex_network\\(\\): ", "", net) else {
        tryCatch({
          ev <- .pex_net_config(input$net_evidence %||% "",
                                names(net$kind)[net$kind %in% c("chance", "decision")],
                                net$states, "Evidence", "evidence")
          .pex_net_xlsx(net, live = TRUE, wtp = input$net_wtp %||% 20000,
                        evidence = if (any(net$kind == "decision")) NULL else as.list(ev))
        }, error = function(e) sub("^[a-z_]+\\([a-z =A-Z]*\\): ", "", conditionMessage(e)))
      }
      if (is.character(out)) {
        note(out)
        out <- .pex_xlsx(list(About = data.frame(Item = "Not written", Value = out)))
      }
      writeBin(out, file)
    })
  shiny::observeEvent(input$net_solve, {
    net <- current()
    if (is.null(net)) return()
    s <- tryCatch(pex_network_solve(net, input$net_wtp %||% 20000),
                  error = function(e) conditionMessage(e))
    if (is.character(s)) note(sub("^pex_network_solve\\(\\): ", "", s)) else solution(s)
  })
  output$net_solution <- shiny::renderPrint({
    s <- solution()
    if (is.null(s)) return(cat("Not solved yet."))
    cat("Best policy at a willingness to pay of ", format(s$wtp, big.mark = ","), ": cost ",
        format(s$value$cost, digits = 6), ", effect ", format(s$value$effect, digits = 6),
        ", net benefit ", format(s$value$nmb, digits = 6), "\n", sep = "")
    if (length(s$order) > 1L) cat("Decisions in order:", paste(s$order, collapse = ", "), "\n")
  })
  output$net_policy <- shiny::renderTable({
    s <- solution()
    if (!is.null(s) && !is.null(s$policy)) {
      stats::setNames(s$policy[c("decision", "known", "choose")],
                      c("Decision", "Known when it is made", "Best option"))
    }
  })
  output$net_strategies <- shiny::renderTable({
    s <- solution()
    if (!is.null(s) && !is.null(s$strategies)) {
      st <- s$strategies
      data.frame(Strategy = st$strategy, Cost = st$cost, Effect = st$effect,
                 Status = st$status, ICER = st$icer, `Net benefit` = st$nmb,
                 check.names = FALSE)
    }
  }, digits = 4)
  shiny::observeEvent(input$net_psa, {
    net <- current()
    if (is.null(net)) return()
    n <- input$net_psa_n
    p <- tryCatch(pex_network_psa(net, if (isTRUE(is.finite(n))) round(n) else 1000,
                                  input$net_wtp %||% 20000),
                  error = function(e) conditionMessage(e))
    if (is.character(p)) note(sub("^pex_network_[a-z]+\\(\\): ", "", p)) else psa_now(p)
  })
  output$net_ceac <- shiny::renderPlot({
    p <- psa_now()
    if (is.null(p)) return(invisible(NULL))
    w <- input$net_wtp %||% 20000
    pex_plot_ceac(pex_ceac(p, seq(0, max(2 * w, 1), length.out = 101)))
  })
  shiny::observeEvent(input$net_learn, {
    f <- input$net_data
    if (is.null(f)) {
      note("Choose a data file first.", "warning")
      return()
    }
    net <- tryCatch(pex_network_learn(f$datapath, forbidden = .pex_net_links(input$net_forbidden),
                                      required = .pex_net_links(input$net_required),
                                      max_parents = input$net_max_parents %||% 3,
                                      score = input$net_score %||% "bic"),
                    error = function(e) conditionMessage(e))
    if (is.character(net)) {
      note(sub("^pex_network_learn\\(\\): ", "", net))
      return()
    }
    fill(net)
    L <- attr(net, "learning")
    output$net_learned <- shiny::renderPrint({
      cat("Learned from ", L$rows, " rows (", L$dropped, " left out for a missing value); ",
          toupper(L$score), " ", format(L$value, digits = 7), "\n", sep = "")
      if (!is.null(L$links)) {
        cat("Links:", paste(L$links$from, "->", L$links$to, collapse = ", "), "\n")
      } else {
        cat("No links: the variables look independent.\n")
      }
    })
  })
  invisible(NULL)
}
