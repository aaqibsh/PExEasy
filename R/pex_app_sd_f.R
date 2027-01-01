# The app's pages of system dynamics models and of access to care (item 145,
# its parts outside transmission models): each model written as tables
# (comma-separated text), run, plotted and compared, with its PSA; and travel
# times to facilities, their capacities, the best sites and a map.

.pex_sd_ui <- function() {
  area <- function(id, label, rows, placeholder) {
    shiny::textAreaInput(id, label, "", width = "100%", rows = rows,
                         placeholder = placeholder, resize = "vertical")
  }
  shiny::tagList(
    shiny::p(class = "text-muted",
             "A system dynamics model follows stocks, such as people waiting or living with a",
             "disease, that flows fill and empty at rates per year, solved in continuous time.",
             "Formulas can use delay1(), delay3(), smooth(), smooth3(), step(), ramp(),",
             "pulse(), lookup tables and total() of a stratified value. Write each table as",
             "comma-separated text with its column names on the first line, or start from an",
             "example."),
    shiny::div(class = "pex-inline",
               shiny::selectInput("sd_example", "Example",
                                  c("Waiting list for surgery" = "waiting_list",
                                    "Chronic disease by sex, with screening" = "chronic"),
                                  width = "18rem"),
               shiny::actionButton("sd_load", "Fill in", class = "pex-btn-inline"),
               shiny::numericInput("sd_horizon", "Years", 10, min = 0.1, width = "7rem"),
               shiny::numericInput("sd_dt", "Time step", 0.125, min = 0.001, width = "7rem"),
               shiny::selectInput("sd_method", "Solver", c("Runge-Kutta 4" = "rk4",
                                                           "Euler" = "euler"), width = "9rem"),
               shiny::numericInput("sd_discount", "Discount rate", 0.035, min = 0, step = 0.005,
                                   width = "8rem"),
               shiny::numericInput("sd_wtp", "Willingness to pay", 20000, min = 0,
                                   width = "10rem"),
               shiny::actionButton("sd_run", "Run", class = "btn-primary pex-btn-inline")),
    bslib::layout_columns(
      col_widths = c(6, 6),
      area("sd_stocks", "Stocks: name, initial (formula), dims", 4,
           "name,initial\nwaiting,4000"),
      area("sd_flows", "Flows: name, from, to (blank: outside), rate, dims", 4,
           "name,from,to,rate\nreferrals,,waiting,5000"),
      area("sd_parameters", "Parameters: name, value, at, dist, se", 5,
           "name,value,dist,se\ncapacity,4800,gamma,200"),
      area("sd_variables", "Variables: name, formula, dims", 5, "name,formula\nload,waiting / 100"),
      area("sd_outcomes", "Outcomes: name, kind (cost or effect), rate", 3,
           "name,kind,rate\ncost,cost,6000 * surgery"),
      area("sd_strategies", "Strategies: strategy, parameter, value", 3,
           "strategy,parameter,value\nMore theatres,capacity,5600"),
      area("sd_dimensions", "Dimensions: name, levels", 2, "name,levels\nsex,\"female, male\""),
      area("sd_tables", "Lookup tables: name, x, y", 2, "name,x,y\neffect,0,1")),
    shiny::verbatimTextOutput("sd_info"),
    .pex_table_div("sd_summary"),
    shiny::div(class = "pex-inline",
               shiny::selectInput("sd_plot_name", "Plot", character(0), width = "16rem"),
               shiny::downloadButton("sd_download", "Values over time (CSV)",
                                     class = "pex-btn-inline"),
               shiny::downloadButton("sd_live", "Live workbook (.xlsx)",
                                     class = "pex-btn-inline")),
    shiny::p(class = "text-muted small", "The live workbook solves the model with Excel",
             "formulas, step by step as here: change a parameter, a strategy's value or a",
             "table in it and the results follow."),
    .pex_plot_output("sd_plot", 360),
    bslib::card(
      bslib::card_header("PSA"),
      shiny::p(class = "text-muted", "Draws the parameters with a dist and se, runs every",
               "strategy with each sample and compares them."),
      shiny::div(class = "pex-inline",
                 shiny::numericInput("sd_psa_n", "Samples", 200, min = 2, width = "8rem"),
                 shiny::actionButton("sd_psa", "Run the PSA", class = "pex-btn-inline")),
      shiny::verbatimTextOutput("sd_psa_info"),
      .pex_plot_output("sd_ceac", 320)))
}

.pex_sd_server <- function(input, output, session) {
  result <- shiny::reactiveVal(NULL)
  psa <- shiny::reactiveVal(NULL)
  message <- shiny::reactiveVal("No model run yet: fill in an example or write the tables.")
  note <- function(msg) shiny::showNotification(msg, type = "error", duration = 10)
  clean <- function(msg) sub("^pex_sd_[a-z]+\\(\\): ", "", msg)
  shiny::observeEvent(input$sd_load, {
    m <- pex_sd_example(input$sd_example)
    put <- function(id, df) shiny::updateTextAreaInput(session, id, value = .pex_net_csv(df))
    put("sd_stocks", m$stocks)
    put("sd_flows", m$flows)
    put("sd_variables", m$variables)
    put("sd_parameters", m$parameters)
    put("sd_outcomes", m$outcomes)
    put("sd_strategies", m$strategies)
    put("sd_dimensions", m$dimensions)
    put("sd_tables", m$tables)
    shiny::updateNumericInput(session, "sd_horizon", value = m$horizon)
    shiny::updateNumericInput(session, "sd_dt", value = m$dt)
    shiny::updateNumericInput(session, "sd_discount", value = m$discount)
    result(NULL)
    psa(NULL)
    message("The example is filled in: press Run.")
  })
  build <- function() {
    tryCatch(pex_sd_model(
      stocks = .pex_net_read(input$sd_stocks, "stocks"),
      flows = .pex_net_read(input$sd_flows, "flows"),
      variables = .pex_net_read(input$sd_variables, "variables"),
      parameters = .pex_net_read(input$sd_parameters, "parameters"),
      tables = .pex_net_read(input$sd_tables, "lookup tables"),
      dimensions = .pex_net_read(input$sd_dimensions, "dimensions"),
      outcomes = .pex_net_read(input$sd_outcomes, "outcomes"),
      strategies = .pex_net_read(input$sd_strategies, "strategies"),
      horizon = input$sd_horizon %||% 10, dt = input$sd_dt %||% 0.125,
      method = input$sd_method %||% "rk4", discount = input$sd_discount %||% 0.035),
      error = function(e) clean(conditionMessage(e)))
  }
  shiny::observeEvent(input$sd_run, {
    m <- build()
    if (is.character(m)) {
      note(m)
      return()
    }
    r <- tryCatch(pex_sd_run(m, wtp = input$sd_wtp %||% 20000),
                  error = function(e) clean(conditionMessage(e)))
    if (is.character(r)) {
      note(r)
      return()
    }
    result(r)
    psa(NULL)
    choices <- unique(r$trajectory$name)
    shiny::updateSelectInput(session, "sd_plot_name", choices = choices,
                             selected = choices[1L])
    message(paste(c(paste0("Ran ", length(unique(r$summary$strategy)), " strateg",
                           if (length(unique(r$summary$strategy)) == 1L) "y" else "ies",
                           " over ", m$horizon, " years."),
                    if (length(r$warnings)) paste("Warning:", r$warnings)), collapse = "\n"))
  })
  output$sd_info <- shiny::renderText(message())
  output$sd_summary <- shiny::renderTable({
    r <- result()
    if (!is.null(r)) r$summary
  }, digits = 2)
  output$sd_plot <- shiny::renderPlot({
    r <- result()
    if (is.null(r) || !nzchar(input$sd_plot_name %||% "")) return(NULL)
    if (input$sd_plot_name %in% r$trajectory$name) plot(r, input$sd_plot_name)
  })
  output$sd_download <- shiny::downloadHandler(
    filename = "system_dynamics_values.csv",
    content = function(file) {
      r <- result()
      utils::write.csv(if (is.null(r)) data.frame() else r$trajectory, file, row.names = FALSE)
    })
  # The live workbook (D384) of the tables as they are on the page.
  output$sd_live <- shiny::downloadHandler(
    filename = "system_dynamics_live.xlsx",
    content = function(file) {
      m <- build()
      out <- if (is.character(m)) m else {
        tryCatch(.pex_sd_xlsx(m, live = TRUE, wtp = input$sd_wtp %||% 20000),
                 error = function(e) clean(sub("^pex_write_xlsx\\(live = TRUE\\): ", "",
                                              conditionMessage(e))))
      }
      if (is.character(out)) {
        note(out)
        out <- .pex_xlsx(list(About = data.frame(Item = "Not written", Value = out)))
      }
      writeBin(out, file)
    })
  shiny::observeEvent(input$sd_psa, {
    m <- build()
    if (is.character(m)) {
      note(m)
      return()
    }
    p <- tryCatch(pex_sd_psa(m, n_samples = input$sd_psa_n %||% 200,
                             wtp = input$sd_wtp %||% 20000),
                  error = function(e) clean(conditionMessage(e)))
    if (is.character(p)) note(p) else psa(p)
  })
  output$sd_psa_info <- shiny::renderPrint({
    p <- psa()
    if (is.null(p)) return(cat("No PSA yet."))
    nmb <- (input$sd_wtp %||% 20000) * p$qaly - p$cost
    best <- table(factor(colnames(nmb)[max.col(nmb, ties.method = "first")],
                         levels = colnames(nmb)))
    cat("Samples:", nrow(p$cost), "\nShare of samples in which each strategy is best:\n")
    print(round(best / sum(best), 3))
  })
  output$sd_ceac <- shiny::renderPlot({
    p <- psa()
    if (!is.null(p)) pex_plot_ceac(pex_ceac(p))
  })
}

.pex_access_ui <- function() {
  area <- function(id, label, rows, placeholder) {
    shiny::textAreaInput(id, label, "", width = "100%", rows = rows,
                         placeholder = placeholder, resize = "vertical")
  }
  shiny::tagList(
    shiny::p(class = "text-muted",
             "Travel times from where people live to the places that treat them, along roads",
             "or straight lines; each area's facility (the nearest, or within capacities); the",
             "people within a travel time by region; and the sites that would serve people",
             "best. Places have x and y in km, or lon and lat in degrees."),
    shiny::div(class = "pex-inline",
               shiny::actionButton("acc_load", "Fill in an example", class = "pex-btn-inline"),
               shiny::numericInput("acc_speed", "Speed off the roads (km/h)", 50, min = 1,
                                   width = "11rem"),
               shiny::numericInput("acc_detour", "Detour", 1.3, min = 1, step = 0.1,
                                   width = "7rem"),
               shiny::numericInput("acc_threshold", "Within (minutes)", 30, min = 0,
                                   width = "9rem"),
               shiny::checkboxInput("acc_capacity", "Within capacities", FALSE),
               shiny::actionButton("acc_run", "Compute", class = "btn-primary pex-btn-inline")),
    bslib::layout_columns(
      col_widths = c(6, 6),
      area("acc_people", "Areas: id, x, y (or lon, lat), people, region", 6,
           "id,x,y,people,region\nA1,2.5,2.5,1200,West"),
      area("acc_facilities", "Facilities: id, x, y, capacity, candidate", 6,
           "id,x,y,capacity,candidate\nHospital,15,20,60000,FALSE"),
      area("acc_edges", "Roads (optional): from, to, minutes or km, speed, two_way", 4,
           "from,to,km,speed\nN0_0,N1_0,10,50"),
      area("acc_nodes", "Road nodes: id, x, y", 4, "id,x,y\nN0_0,0,0")),
    shiny::verbatimTextOutput("acc_info"),
    .pex_table_div("acc_regions"),
    shiny::div(class = "pex-inline",
               shiny::downloadButton("acc_download", "Patient data for a simulation (CSV)",
                                     class = "pex-btn-inline"),
               shiny::actionButton("acc_to_table", "Facilities' travel times as table travel",
                                   class = "pex-btn-inline"),
               shiny::downloadButton("acc_xlsx", "Results (.xlsx)", class = "pex-btn-inline"),
               shiny::downloadButton("acc_xlsx_live", "Live workbook", class = "pex-btn-inline")),
    .pex_plot_output("acc_map", 520),
    bslib::card(
      bslib::card_header("Sites that serve people best"),
      shiny::p(class = "text-muted",
               "Chooses among the facilities marked candidate, with the others open already."),
      shiny::div(class = "pex-inline",
                 shiny::numericInput("acc_p", "Sites to open", 1, min = 1, width = "8rem"),
                 shiny::selectInput("acc_objective", "Aim",
                                    c("Least mean travel time" = "time",
                                      "Most people within the minutes" = "coverage"),
                                    width = "16rem"),
                 shiny::actionButton("acc_locate", "Choose", class = "pex-btn-inline")),
      shiny::verbatimTextOutput("acc_sites")))
}

.pex_access_server <- function(input, output, session, model, set_model, push_grid) {
  result <- shiny::reactiveVal(NULL)
  chosen <- shiny::reactiveVal(NULL)
  note <- function(msg) shiny::showNotification(msg, type = "error", duration = 10)
  clean <- function(msg) sub("^pex_[a-z_]+\\(\\): ", "", msg)
  shiny::observeEvent(input$acc_load, {
    ex <- pex_access_example()
    put <- function(id, df) shiny::updateTextAreaInput(session, id, value = .pex_net_csv(df))
    put("acc_people", ex$people)
    put("acc_facilities", ex$facilities)
    put("acc_edges", ex$edges)
    put("acc_nodes", ex$nodes)
    result(NULL)
    chosen(NULL)
  })
  inputs <- function() {
    tryCatch({
      people <- .pex_net_read(input$acc_people, "areas")
      fac <- .pex_net_read(input$acc_facilities, "facilities")
      edges <- .pex_net_read(input$acc_edges, "roads")
      net <- if (!is.null(edges)) {
        pex_road_network(edges, .pex_net_read(input$acc_nodes, "road nodes"))
      }
      list(people = people, facilities = fac, network = net)
    }, error = function(e) clean(conditionMessage(e)))
  }
  compute <- function(fac_rows = NULL) {
    x <- inputs()
    if (is.character(x)) return(x)
    if (is.null(x$people) || is.null(x$facilities)) {
      return("Write the areas and the facilities first.")
    }
    fac <- x$facilities
    if (!is.null(fac_rows)) fac <- fac[fac_rows, , drop = FALSE]
    tryCatch(pex_access(x$people, fac, network = x$network, speed = input$acc_speed %||% 50,
                        detour = input$acc_detour %||% 1.3,
                        threshold = input$acc_threshold %||% 30,
                        capacity = isTRUE(input$acc_capacity)),
             error = function(e) clean(conditionMessage(e)))
  }
  open_rows <- function(fac) {
    if (!"candidate" %in% names(fac)) return(seq_len(nrow(fac)))
    which(!.pex_sp_flag(fac$candidate, FALSE, "candidate", "facilities"))
  }
  shiny::observeEvent(input$acc_run, {
    x <- inputs()
    if (is.character(x)) return(note(x))
    rows <- if (!is.null(x$facilities)) {
      tryCatch(open_rows(x$facilities), error = function(e) clean(conditionMessage(e)))
    }
    if (is.character(rows)) return(note(rows))
    a <- compute(rows)
    if (is.character(a)) note(a) else {
      result(a)
      chosen(NULL)
    }
  })
  output$acc_info <- shiny::renderPrint({
    a <- result()
    if (is.null(a)) return(cat("Not computed yet: fill in the example or write the tables."))
    o <- a$overall
    cat(sprintf("%s people; mean travel time %.1f minutes; %.1f%% within %g minutes%s\n",
                format(round(o$people), big.mark = ","), o$mean_minutes, 100 * o$within,
                a$threshold, if (o$unserved > 0) sprintf("; %s without a facility",
                                                         format(round(o$unserved),
                                                                big.mark = ",")) else ""))
  })
  output$acc_regions <- shiny::renderTable({
    a <- result()
    if (!is.null(a) && !is.null(a$by_region)) {
      stats::setNames(a$by_region, c("Region", "People", "Mean minutes", "90% within",
                                     "Share within", "Without a facility"))
    }
  }, digits = 2)
  output$acc_map <- shiny::renderPlot({
    a <- result()
    if (!is.null(a)) plot(a, sites = chosen())
  })
  output$acc_xlsx <- shiny::downloadHandler(
    filename = "access_to_care.xlsx",
    content = function(file) {
      a <- result()
      writeBin(if (is.null(a)) .pex_xlsx(list(About = data.frame(
        Item = "Not written", Value = "Compute the access first."))) else .pex_access_xlsx(a),
        file)
    })
  # The live workbook (D384, stage 10a): Excel formulas that compute the
  # access again; with roads or capacities an .xlsm with its macro, so it is
  # built when its name is asked for.
  acc_live <- new.env(parent = emptyenv())
  acc_live_bytes <- function() {
    a <- result()
    if (is.null(a)) {
      return(.pex_xlsx(list(About = data.frame(Item = "Not written",
                                                Value = "Compute the access first."))))
    }
    tryCatch(.pex_access_xlsx(a, live = TRUE), error = function(e) {
      .pex_xlsx(list(About = data.frame(Item = "Not written", Value = conditionMessage(e))))
    })
  }
  output$acc_xlsx_live <- shiny::downloadHandler(
    filename = function() {
      acc_live$bytes <- acc_live_bytes()
      paste0("access_to_care-live",
             if (isTRUE(attr(acc_live$bytes, "macros"))) ".xlsm" else ".xlsx")
    },
    content = function(file) {
      bytes <- acc_live$bytes %||% acc_live_bytes()
      acc_live$bytes <- NULL
      writeBin(as.vector(bytes), file)
    })
  # The facilities' travel times as the model's table travel (survey C38),
  # for patients who move between them during a simulation.
  shiny::observeEvent(input$acc_to_table, {
    x <- inputs()
    if (is.character(x)) return(note(x))
    if (is.null(x$facilities)) return(note("Write the facilities first."))
    fac <- x$facilities
    tab <- tryCatch(pex_travel_table(pex_travel_times(fac, fac, x$network,
                                                      speed = input$acc_speed %||% 50,
                                                      detour = input$acc_detour %||% 1.3)),
                    error = function(e) clean(conditionMessage(e)))
    if (is.character(tab)) return(note(tab))
    places <- attr(tab, "places")
    m <- model()
    cols <- c("name", "x", "y", "by")
    old <- m$tables
    old <- if (NROW(old) > 0L) old[old$name != "travel", cols, drop = FALSE]
    m$tables <- rbind(old, as.data.frame(tab)[, cols])
    rownames(m$tables) <- NULL
    set_model(m)
    push_grid("tables")
    shiny::showNotification(paste0(
      "Table travel holds the minutes between the facilities, numbered ",
      paste0(places$number, " ", places$id, collapse = ", "),
      ": lookup(travel, from, to)."), type = "message", duration = 20)
  })
  output$acc_download <- shiny::downloadHandler(
    filename = "patient_data_travel.csv",
    content = function(file) {
      a <- result()
      utils::write.csv(if (is.null(a)) data.frame() else a$patient_data, file,
                       row.names = FALSE)
    })
  shiny::observeEvent(input$acc_locate, {
    x <- inputs()
    if (is.character(x)) return(note(x))
    if (is.null(x$people) || is.null(x$facilities)) {
      return(note("Write the areas and the facilities first."))
    }
    a <- compute()
    if (is.character(a)) return(note(a))
    fac <- x$facilities
    fixed <- tryCatch(open_rows(fac), error = function(e) clean(conditionMessage(e)))
    if (is.character(fixed)) return(note(fixed))
    w <- if ("people" %in% names(a$people)) as.numeric(a$people$people) else NULL
    # The threshold the sites are chosen with, which their sentence gives
    # whatever the box says later (D417).
    minutes <- input$acc_threshold %||% 30
    loc <- tryCatch(pex_locate_facilities(a$times, demand = w, p = input$acc_p %||% 1,
                                          objective = input$acc_objective %||% "time",
                                          threshold = minutes,
                                          open = if (length(fixed) < nrow(fac)) fixed),
                    error = function(e) clean(conditionMessage(e)))
    if (is.character(loc)) return(note(loc))
    keep <- c(if (length(fixed) < nrow(fac)) fixed, match(loc$sites, fac$id))
    b <- compute(sort(unique(keep)))
    if (is.character(b)) return(note(b))
    result(b)
    chosen(loc$sites)
    output$acc_sites <- shiny::renderPrint({
      cat("Sites to open:", paste(loc$sites, collapse = ", "), "\n")
      cat(sprintf("Mean travel time %.1f minutes; %.1f%% within %g minutes%s\n",
                  loc$mean_minutes, 100 * loc$covered, minutes,
                  if (loc$exact) " (every set of sites tried)" else
                    " (improved by swaps; not every set tried)"))
    })
  })
}
