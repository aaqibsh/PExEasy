# PExEasy app (shiny) -------------------------------------------------------------------

#' Open the PExEasy app
#'
#' PExEasy is a point-and-click builder for cost-effectiveness models:
#' Markov cohort models, partitioned survival models, decision trees and
#' patient-level simulations (the web version builds simulations, which then
#' run in R). It runs in the browser:
#' build the model step by step, see the results update as you edit, run
#' deterministic and probabilistic sensitivity analyses, and save the model
#' with its analysis settings as a JSON file to open again later, or export it
#' as an R script. The page of the probabilistic sensitivity analysis (PSA)
#' can also show a PSA made elsewhere, in a spreadsheet, in TreeAge or with
#' another R package, read from files of its samples (see [pex_psa()]).
#'
#' `run_pexeasy()` starts the app locally. `pexeasy_app()` returns the app
#' object, for example to deploy it with `inst/pexeasy/app.R`.
#'
#' The app has two views of the same pages, chosen on the first visit and
#' switched at the top of the page. The expert view shows every option. The
#' guided view adds notes on what to do at each step and how to read the
#' results, and hides a few advanced options: correlations between parameters,
#' the expected loss and value of information analyses, the R script and, in
#' patient-level simulations, values that accrue over time counted backward.
#' Both views build the same models and give the same results: a model that
#' uses a hidden option keeps it, and the Status panel says so.
#'
#' @param model A `pex_model` to open; by default a simple starter model.
#' @param ... Passed to [shiny::runApp()], e.g. `port` or
#'   `launch.browser`.
#'
#' @return `pexeasy_app()` returns a shiny app object; `run_pexeasy()` runs
#'   the app until it is closed.
#' @export
#'
#' @examples
#' if (interactive()) {
#'   run_pexeasy(pex_example("hiv"))
#' }
run_pexeasy <- function(model = NULL, ...) {
  .pex_need("shiny", "run_pexeasy")
  shiny::runApp(pexeasy_app(model), ...)
}

#' @rdname run_pexeasy
#' @export
pexeasy_app <- function(model = NULL) {
  for (pkg in c("shiny", "bslib", "jsonlite")) .pex_need(pkg, "pexeasy_app")
  if (utils::packageVersion("shiny") < "1.11.0") {
    stop("pexeasy_app() needs shiny 1.11.0 or later. Update it with ",
         "install.packages(\"shiny\").", call. = FALSE)
  }
  if (!is.null(model)) model <- .pex_read_model(model, "pexeasy_app")
  shiny::addResourcePath("pexeasy", system.file("pexeasy", "www", package = utils::packageName()))
  shiny::shinyApp(.pex_ui(), .pex_server(model), onStart = .pex_app_start)
}

# What both builds do as the app starts: uploads of up to 50 MB, such as the
# NICE DSU's EQ-5D-5L mapping table of 22 MB (D401), where shiny takes 5 MB;
# the user's own setting comes back when the app stops.
.pex_app_start <- function() {
  old <- options(shiny.maxRequestSize = max(getOption("shiny.maxRequestSize", 0), 50 * 1024^2))
  invisible(shiny::onStop(function() options(old)))
}

# The GitHub repository that PExEasy installs from, and the website, both
# in DESCRIPTION's URL, and the project's address, DESCRIPTION's maintainer's
# (tests keep them the same; the web version cannot read DESCRIPTION).
.pex_github_repo <- "aaqibsh/PExEasy"
.pex_site_url <- "https://pexeasy.ipen.page/"
.pex_contact <- "support@ipen.page"
# R-universe builds the packages of the repository's owner at this address.
.pex_universe_url <- paste0("https://", tolower(sub("/.*", "", .pex_github_repo)),
                            ".r-universe.dev")

# What the web version shows where a simulation's results would be when the
# site has no simulation engine (D181): it builds, checks and saves
# simulations, which run in R on the user's computer (D146).
.pex_web_run_note <- paste(
  "In the web version, a simulation runs in R on your computer: press Run simulation",
  "(in the Status panel) for the files and the steps.")

# What the web version says with each link it makes, before the link can be
# copied (D73).
.pex_share_warning <- paste(
  "Anyone who has this link can open the model, with all its inputs, including any",
  "patient data. The link has no password and does not expire, and it stays in browser",
  "histories and in the emails and chats it is sent in. Share it only with people who",
  "may see the model.")

# The Help page's card About PExEasy: what it is, how data is handled, what
# the results may be used for, where to report problems, and the licence
# notice that GPL 3 asks an interactive program to show. Every link opens in
# a new tab, the email address's too, so that the app never leaves its page.
.pex_about_card <- function() {
  # No space after a link, so that a full stop or comma can follow it.
  link <- function(href, text) {
    shiny::tags$a(href = href, target = "_blank", rel = "noopener", text, .noWS = "after")
  }
  data <- if (isTRUE(getOption("pexeasy.web"))) {
    shiny::p("This version runs in your browser: R and the app run inside this page. The",
             "models, files and figures you open are read here and sent nowhere, and a link",
             "keeps its model after the # sign, which browsers do not send to the website.",
             "Cloudflare, which serves the website, sees the IP address of each visit and",
             "counts visits without keeping anything in your browser. The app keeps one",
             "cookie, pexeasy_view, for your choice of view. Nothing else is kept when you",
             "close the page, so save your model first.")
  } else {
    shiny::p("This version runs in R on this computer, or on the server of whoever hosts",
             "it: the models, files and figures you open stay there.")
  }
  bslib::card(
    bslib::card_header("About PExEasy"),
    shiny::p(paste0("PExEasy ", .pex_version(), " builds,"), "checks and analyses health",
             "economic models without code: the decision models that health technology",
             "assessment needs (Markov models, partitioned survival models, decision trees",
             "and patient-level simulations), free, with every result reproducible in R. It",
             "was made by Claude, under the ideas of the Lab of Pharmacoeconomics (Dr.",
             "Pradeep Dwivedi), Department of Pharmacology, All India Institute of Medical",
             "Sciences, Jodhpur."),
    shiny::h6("Your data"),
    data,
    shiny::h6("Using the results"),
    shiny::p("PExEasy comes with no warranty. Its results are only as good as the model and",
             "its inputs: have them checked by someone who knows the methods before they",
             "inform a decision. The",
             link(paste0(.pex_site_url, "articles/pexeasy_validation.html"),
                  "validation article"),
             " shows what has been checked against published models and other R packages."),
    shiny::h6("Report a problem"),
    shiny::p("In", link(paste0("https://github.com/", .pex_github_repo, "/issues"),
                        "GitHub's Issues"),
             ", which anyone can read: never post patient data, confidential prices or",
             "confidential models there. For anything private, write to",
             link(paste0("mailto:", .pex_contact), .pex_contact), "."),
    shiny::h6("Licence"),
    shiny::p("Copyright (C) 2026 the PExEasy authors. PExEasy's simulation engine is adapted",
             "from WARDEN 2.0.6, copyright (C) Javier Sanchez Alvarez, with contributions",
             "from Gabriel Lemyre and Valerie Aponte Ribero. PExEasy is free",
             "software: you can share it and change it under the terms of the",
             link("https://www.gnu.org/licenses/gpl-3.0.html",
                  "GNU General Public License, version 3 or later"),
             ". It comes with no warranty, to the extent permitted by law."))
}

# The web version's dialogue for running a simulation in R on the user's
# computer (D146), where the site has no simulation engine or it could not be
# installed (D181): the model file opened in PExEasy, for every result and
# analysis, or the R script of its base case, both run by PExEasy (D174).
# `stub` is the name of both files without its extension; `why`, the first
# paragraph, if not that the site cannot run simulations (D182).
.pex_run_elsewhere_dialog <- function(stub, why = NULL) {
  code <- \(...) shiny::tags$pre(paste(c(...), collapse = "\n"))
  shiny::modalDialog(
    title = "Run this simulation on your computer", size = "l", easyClose = TRUE,
    shiny::p(if (is.null(why)) {
      paste("This copy of the web version cannot run simulations in your browser: it has",
            "no simulation engine, or could not install it. Run this one in R on your",
            "computer, in one of two ways.")
    } else why),
    shiny::h5("In PExEasy, with every result and analysis"),
    shiny::p("Download the model file, then run these lines in R. The first two install",
             "PExEasy once, a ready-made copy from R-universe, with the packages its app",
             "needs. Where R-universe has no ready-made copy (an older version of R, or",
             "Linux), R builds PExEasy, which needs Rtools on Windows or the Xcode command",
             "line tools on a Mac."),
    shiny::downloadButton("dl_json_run", "Download the model file (.json)", class = "mb-2"),
    code("install.packages(c(\"PExEasy\", \"shiny\", \"bslib\", \"jsonlite\"), repos = c(",
         paste0("  \"", .pex_universe_url, "\", \"https://cloud.r-project.org\"))"),
         "library(PExEasy)",
         paste0("run_pexeasy(pex_read_json(\"", stub, ".json\"))")),
    shiny::p(class = "small text-muted",
             paste0("PExEasy also installs from GitHub, built on your computer, with ",
                    "the package remotes: remotes::install_github(\"", .pex_github_repo,
                    "\").")),
    shiny::h5("The base case only, as an R script"),
    shiny::p("Or download the R script, which runs the base case with PExEasy (installed",
             "as above) and prints each strategy's mean discounted costs, QALYs and life",
             "years per patient, then run this line in R."),
    shiny::downloadButton("dl_r_run", "Download the R script (.R)", class = "mb-2"),
    code(paste0("source(\"", stub, ".R\")")),
    shiny::p(class = "small text-muted",
             "The script also runs with WARDEN from CRAN, from which PExEasy's simulation",
             "engine is adapted, with library(WARDEN) in place of its library(PExEasy).",
             "WARDEN draws other random numbers, so its results differ from PExEasy's, and",
             "it refuses large seeds (above 6,135 for 1,000 patients); the script's first",
             "lines say so when it would."),
    shiny::p(class = "small text-muted",
             "R reads the files from its working directory, which getwd() shows: move them",
             "there, or give their full path in the lines. If your browser renamed a file,",
             "use its new name."),
    footer = shiny::modalButton("Close"))
}

# Starter model -------------------------------------------------------------------------

# The templates by decision problem of the Start a new model dialogue (D210):
# the starter model or an illustrative example.
.pex_templates <- c(
  "Chronic disease: a treatment that prevents it (Markov)" = "chronic",
  "Screening: a test that finds a disease early (decision tree)" = "screening_tree",
  "Vaccination: protection that wanes (Markov)" = "vaccination",
  "Cancer drug: progression-free and overall survival (partitioned survival)" = "cancer_psm",
  "Treatment sequences: lines of treatment in different orders (Markov)" = "sequences",
  "Chronic disease, person by person: age, smoking and hospital stays (simulation)" =
    "chronic_sim")

.pex_new_model <- function() {
  pex_model(
    name = "New model",
    description = paste(
      "A simple starting point: people are Healthy, can become Sick and can",
      "die. A preventive treatment lowers the risk of becoming Sick. Replace",
      "the states, strategies and values with those of your own question."),
    settings = pex_settings(cycle_length = 1, n_cycles = 60, wtp = 20000,
                            currency = "GBP", comparator = "Current care"),
    states = data.frame(
      name = c("Healthy", "Sick", "Dead"),
      description = c("Free of the disease", "Living with the disease", "Death"),
      initial = c(1, 0, 0), dead = c(FALSE, FALSE, TRUE)),
    strategies = data.frame(
      name = c("Current care", "New treatment"),
      description = c("What is done today", "Preventive treatment for healthy people")),
    parameters = data.frame(
      name = c("age_start", "mort_a", "mort_b", "hr_sick_death", "p_sick",
               "hr_treatment", "c_healthy", "c_sick", "c_treatment", "u_healthy",
               "u_sick"),
      description = c(
        "Age at the start (years)",
        "Background mortality: Gompertz scale (illustrative)",
        "Background mortality: Gompertz shape (illustrative)",
        "Hazard ratio of death when Sick versus Healthy",
        "Annual probability of becoming Sick",
        "Hazard ratio of becoming Sick with the new treatment",
        "Annual health care cost when Healthy",
        "Annual health care cost when Sick",
        "Annual cost of the new treatment",
        "Utility when Healthy", "Utility when Sick"),
      value = c(50, 0.00003, 0.095, 3, 0.05, 0.7, 300, 4000, 1200, 0.85, 0.6),
      dist = c("fixed", "fixed", "fixed", "lognormal", "beta", "lognormal",
               "gamma", "gamma", "fixed", "beta", "beta"),
      se = c(NA, NA, NA, 0.15, 0.01, 0.1, 60, 800, NA, 0.03, 0.05)),
    calculations = data.frame(
      name = c("age", "mort_rate", "p_death", "p_death_sick", "p_sick_treated"),
      description = c("Age at the start of the cycle", "Background death rate at this age",
                      "Annual probability of death when Healthy",
                      "Annual probability of death when Sick",
                      "Annual probability of becoming Sick with the new treatment"),
      expression = c("age_start + time", "mort_a * exp(mort_b * age)",
                     "rate_to_prob(mort_rate)",
                     "rate_to_prob(mort_rate * hr_sick_death)",
                     "apply_hr(p_sick, hr_treatment)")),
    transitions = data.frame(
      strategy = c(NA, "Current care", "New treatment", NA, NA, NA, NA),
      from = c("Healthy", "Healthy", "Healthy", "Healthy", "Sick", "Sick", "Dead"),
      to = c("Healthy", "Sick", "Sick", "Dead", "Sick", "Dead", "Dead"),
      expression = c("C", "p_sick", "p_sick_treated", "p_death", "C", "p_death_sick",
                     "1")),
    state_values = data.frame(
      strategy = c(NA, NA, "Current care", "New treatment", NA),
      state = c("Healthy", "Sick", "Healthy", "Healthy", "Sick"),
      value = c("utility", "utility", "cost", "cost", "cost"),
      expression = c("u_healthy", "u_sick", "c_healthy", "c_healthy + c_treatment",
                     "c_sick"))
  )
}

# New model from the answers of the Start a new model dialogue (D64) ---------------------

# The names in a text box, one per line.
.pex_lines <- function(text) {
  if (is.null(text)) return(character(0))
  x <- trimws(strsplit(text, "\n", fixed = TRUE)[[1L]])
  x[nzchar(x)]
}

# A model with these states, strategies and time settings and nothing else:
# everyone starts in the first state, the last state is death and, in a
# Markov model, people stay in their state until transitions are entered.
# Stops with a message for the dialogue when an answer cannot be used.
.pex_skeleton_model <- function(name, type, states, strategies, cycle_length,
                                cycle_unit, horizon) {
  repeated <- .pex_stop_repeated
  if (length(states) < 2L) {
    stop("Enter at least two health states, one per line; the last one is death.",
         call. = FALSE)
  }
  repeated(states, "health state")
  if (length(strategies) < 1L) stop("Enter at least one strategy, one per line.", call. = FALSE)
  repeated(strategies, "strategy")
  positive <- function(x) is.numeric(x) && length(x) == 1L && is.finite(x) && x > 0
  if (!positive(cycle_length)) stop("The cycle length must be a number above 0.", call. = FALSE)
  if (!positive(horizon)) {
    stop("The time horizon must be a number of years above 0.", call. = FALSE)
  }
  cl <- cycle_length / .pex_unit_per_year[[cycle_unit]]
  n <- round(horizon / cl)
  if (n < 1) stop("The time horizon must be at least one cycle long.", call. = FALSE)
  if (n > .pex_max_cycles) {
    stop("With these answers the model would have ", format(n, big.mark = ","),
         " cycles; the most is ", format(.pex_max_cycles, big.mark = ","),
         ". Use longer cycles or a shorter time horizon.", call. = FALSE)
  }
  n_alive <- length(states) - 1L
  name <- trimws(name)
  pex_model(
    name = if (nzchar(name)) name else "New model", type = type,
    description = paste0(
      "Next: the parameters (5), ",
      if (type == "psm") "the survival curves (6)" else "the transition probabilities (6)",
      " and the costs and utilities (7) of each strategy. 8. Check lists what is missing."),
    settings = pex_settings(cycle_length = cl, n_cycles = n, cycle_unit = cycle_unit,
                            comparator = strategies[1L]),
    states = data.frame(name = states, initial = c(1, rep(0, n_alive)),
                        dead = c(rep(FALSE, n_alive), TRUE)),
    strategies = strategies,
    transitions = if (type == "markov") {
      data.frame(from = states, to = states, expression = c(rep("C", n_alive), "1"))
    })
}

# Stops when a name of the dialogue is used more than once.
.pex_stop_repeated <- function(x, what) {
  d <- x[duplicated(x)]
  if (length(d) > 0L) {
    stop("Each ", what, " needs its own name: ", .pex_q(d[1L]), " is used more than once.",
         call. = FALSE)
  }
}

# A decision tree with these nodes and strategies (D119): the first node is
# where everyone starts and the others are its branches. The last branch has
# the probability C in every strategy, and the checks point out the others,
# which have none yet. Stops with a message for the dialogue when an answer
# cannot be used.
.pex_skeleton_tree <- function(name, nodes, strategies) {
  if (length(nodes) < 2L) {
    stop("Enter at least two nodes, one per line: the first is where everyone starts and the ",
         "others are its branches.", call. = FALSE)
  }
  .pex_stop_repeated(nodes, "node")
  if (length(strategies) < 1L) stop("Enter at least one strategy, one per line.", call. = FALSE)
  .pex_stop_repeated(strategies, "strategy")
  name <- trimws(name)
  pex_model(
    name = if (nzchar(name)) name else "New tree", type = "decision_tree",
    description = paste0(
      "Next: the rest of the tree (3. Tree), the parameters (5), the probabilities of the ",
      "branches (6) and the costs and effects (7) of each strategy. 8. Check lists what is ",
      "missing."),
    settings = pex_settings(comparator = strategies[1L]),
    strategies = strategies,
    nodes = data.frame(name = nodes, parent = c("", rep(nodes[1L], length(nodes) - 1L))),
    node_values = data.frame(node = nodes[length(nodes)], value = "probability",
                             expression = "C"))
}

# A simulation with these events, strategies and patients, and the outline
# of its reactions (D86): each patient starts with the first event at time 0
# and the last one, death, at a time to enter, and their simulation ends at
# death; a utility and a cost, to give formulas, are its outcomes. Stops with
# a message for the dialogue when an answer cannot be used.
.pex_skeleton_des <- function(name, events, strategies, patients) {
  if (length(events) < 2L) {
    stop("Enter at least two events, one per line: the first happens at the start and the ",
         "last one is death.", call. = FALSE)
  }
  # The outline's items are named utility and cost.
  suffix <- vapply(events, \(e) any(endsWith(e, .pex_warden_suffixes)), logical(1))
  bad <- events[!grepl("^[A-Za-z][A-Za-z0-9_.]*$", events) | suffix |
                  nchar(events) > .pex_max_name_chars |
                  events %in% c(.pex_des_reserved(), "utility", "cost")]
  if (length(bad) > 0L) {
    stop("The event ", .pex_q(bad[1L]), " needs another name: formulas use event names, so ",
         "they start with a letter, have at most ", .pex_max_name_chars, " letters, numbers, ",
         "'_' or '.', and are not names that PExEasy uses (nor utility or cost, ",
         "the names of the new simulation's items).", call. = FALSE)
  }
  .pex_stop_repeated(events, "event")
  if (length(strategies) < 1L) stop("Enter at least one strategy, one per line.", call. = FALSE)
  .pex_stop_repeated(strategies, "strategy")
  if (!(is.numeric(patients) && length(patients) == 1L && is.finite(patients) &&
        patients == round(patients) && patients >= 1 && patients <= .pex_des_max_patients)) {
    stop("The number of patients must be a whole number from 1 to ",
         format(.pex_des_max_patients, big.mark = ",", scientific = FALSE), ".", call. = FALSE)
  }
  first <- events[1L]
  death <- events[length(events)]
  name <- trimws(name)
  pex_model(
    name = if (nzchar(name)) name else "New simulation", type = "des",
    description = paste0(
      "Next: the parameters (5), the items (6), such as the time to death, and the reactions ",
      "(7): the time of death at the start and what changes at each event. 8. Check lists ",
      "what is missing."),
    settings = pex_settings(patients = patients, comparator = strategies[1L]),
    strategies = strategies,
    events = events,
    items = data.frame(name = c("utility", "cost"),
                       description = c("Utility of the patient's current state",
                                       "Annual cost of the patient's current state"),
                       level = "patient_strategy", expression = ""),
    reactions = data.frame(event = c("", "", death), action = c("schedule", "schedule", "end"),
                           target = c(first, death, ""), expression = c("0", "", "")),
    outcomes = data.frame(variable = c("utility", "cost"), kind = c("qaly", "cost"),
                          accrual = "ongoing"))
}

# A pasted covariance or correlation matrix (D65) -------------------------------------

# The parameter that each name of a pasted matrix that is not a parameter
# probably stands for (D244): the one parameter of that name in other letter
# cases, or whose name ends in "_" and that name, as "os_weibull_shape" for
# flexsurv's "shape", else "".
.pex_matrix_guess <- function(unknown, pars) {
  low <- tolower(pars)
  vapply(unknown, function(nm) {
    hit <- pars[low == tolower(nm)]
    if (length(hit) != 1L) hit <- pars[endsWith(low, paste0("_", tolower(nm)))]
    if (length(hit) == 1L) hit else ""
  }, "", USE.NAMES = FALSE)
}

# The input of the list that maps a name of a pasted matrix to a parameter.
.pex_matrix_map_id <- function(name) paste0("mx_map_", gsub("[^A-Za-z0-9_]", "_", name))

# The matrix in pasted text, with the parameter names in its first row and
# first column. Cells are separated by tabs (as copied from a spreadsheet), or
# else by semicolons, commas or spaces (as R prints a matrix); a label or an
# empty cell in the top-left corner is ignored, as are quotes around cells and
# empty cells at the end of a row. The rows are put in the order of the
# columns. A cell left empty, or missing at the end of a row, is taken from
# the other side of the diagonal, so one triangle of the matrix is enough
# (D208); with cells separated by spaces, that is the lower triangle.
.pex_parse_matrix <- function(text) {
  lines <- strsplit(gsub("\r", "", paste(text, collapse = "\n"), fixed = TRUE), "\n",
                    fixed = TRUE)[[1L]]
  lines <- lines[grepl("[^[:space:]]", lines)]
  if (length(lines) < 2L) {
    stop("Paste the matrix with the parameter names in its first row and first column.",
         call. = FALSE)
  }
  sep <- if (any(grepl("\t", lines, fixed = TRUE))) {
    "\t"
  } else if (any(grepl(";", lines, fixed = TRUE))) {
    ";"
  } else if (any(grepl(",", lines, fixed = TRUE))) {
    ","
  } else {
    lines <- trimws(lines)
    "[[:space:]]+"
  }
  cells <- lapply(strsplit(lines, sep), function(x) {
    x <- gsub("^[[:space:]\"']+|[[:space:]\"']+$", "", x)
    x[seq_len(max(0L, which(nzchar(x))))]
  })
  header <- cells[[1L]]
  rows <- cells[-1L]
  n <- length(rows)
  if (!nzchar(header[1L]) || length(header) == n + 1L) header <- header[-1L]
  if (length(header) != n) {
    stop("The first row names ", length(header), " column", if (length(header) != 1L) "s",
         " but there ", if (n == 1L) "is 1 row" else paste("are", n, "rows"), " below it: a ",
         "covariance or correlation matrix has a row for each column.", call. = FALSE)
  }
  row_names <- vapply(rows, function(x) x[1L], "")
  values <- vapply(seq_len(n), function(i) {
    v <- rows[[i]][-1L]
    if (length(v) > n) {
      stop("The row of ", .pex_q(row_names[i]), " has ", length(v), " numbers, but there ",
           if (n == 1L) "is 1 row" else paste("are", n, "rows"), ": a square matrix has as ",
           "many numbers in each row as there are rows.", call. = FALSE)
    }
    v <- c(v, rep("", n - length(v)))
    x <- .pex_as_number(v)
    bad <- match(TRUE, nzchar(v) & !is.finite(x))
    if (!is.na(bad)) {
      stop(.pex_q(v[bad]), " in the row of ", .pex_q(row_names[i]), " is not a number. ",
           "Give every cell of the matrix as a number, with a decimal point and no ",
           "thousands separators.", call. = FALSE)
    }
    x
  }, numeric(n))
  if (anyDuplicated(header) || anyDuplicated(row_names) || !setequal(header, row_names)) {
    stop("The rows and the columns must name the same parameters, each once.",
         call. = FALSE)
  }
  # vapply() gives each row's numbers as a column (or one number if n is 1).
  x <- matrix(t(values)[match(header, row_names), , drop = FALSE], n, n,
              dimnames = list(header, header))
  empty <- is.na(x)
  x[empty] <- t(x)[empty]
  if (anyNA(x)) {
    k <- which(is.na(x), arr.ind = TRUE)[1L, ]
    stop("The cell in the row of ", .pex_q(header[k[1L]]), " and the column of ",
         .pex_q(header[k[2L]]), " is empty",
         if (k[1L] != k[2L]) ", and so is the one across the diagonal",
         ". Give every cell of the matrix, or of one of its triangles, as a number.",
         call. = FALSE)
  }
  x
}

# The general population's utilities pasted on the Severity card (D223): a
# row for each age with one utility, or with the utilities of men and of
# women, separated by tabs, commas, semicolons or spaces. A first row of names
# is left out.
.pex_parse_utilities <- function(text) {
  lines <- trimws(strsplit(text, "\r\n|\n|\r")[[1L]])
  lines <- lines[nzchar(lines)]
  rows <- lapply(strsplit(lines, "[\t,; ]+"), .pex_as_number)
  if (length(rows) > 0L && all(is.na(rows[[1L]]))) rows <- rows[-1L]
  n <- lengths(rows)
  if (length(rows) == 0L || any(n != n[1L]) || !n[1L] %in% c(2L, 3L) ||
      anyNA(unlist(rows))) {
    stop("Paste a row for each age with an age and one utility, or an age and the ",
         "utilities of men and of women, as numbers.", call. = FALSE)
  }
  m <- matrix(unlist(rows), ncol = n[1L], byrow = TRUE)
  if (n[1L] == 2L) return(data.frame(age = m[, 1L], utility = m[, 2L]))
  data.frame(age = m[, 1L], male = m[, 2L], female = m[, 3L])
}

# A pasted table of subgroups (D87) ----------------------------------------------------

# The cells of one line of a pasted table, separated by `sep`. A cell that
# starts with a double quote is quoted, as in a CSV file: it ends at the next
# single double quote and may hold the separator, and two double quotes in it
# stand for one. Quotes inside other cells are kept, as in has_event("death").
.pex_table_cells <- function(line, sep) {
  if (!grepl("\"", line, fixed = TRUE)) {
    # A sentinel keeps an empty last cell.
    return(trimws(utils::head(strsplit(paste0(line, sep, "."), sep, fixed = TRUE)[[1L]], -1L)))
  }
  chars <- strsplit(line, "", fixed = TRUE)[[1L]]
  cells <- character(0)
  cell <- ""
  quoted <- FALSE
  i <- 1L
  while (i <= length(chars)) {
    ch <- chars[i]
    if (quoted) {
      if (ch != "\"") {
        cell <- paste0(cell, ch)
      } else if (i < length(chars) && chars[i + 1L] == "\"") {
        cell <- paste0(cell, ch)
        i <- i + 1L
      } else {
        quoted <- FALSE
      }
    } else if (ch == sep) {
      cells <- c(cells, trimws(cell))
      cell <- ""
    } else if (ch == "\"" && !nzchar(trimws(cell))) {
      quoted <- TRUE
      cell <- ""
    } else {
      cell <- paste0(cell, ch)
    }
    i <- i + 1L
  }
  c(cells, trimws(cell))
}

# A table of subgroups in pasted text: a header row and a row per subgroup,
# its cells separated by tabs (as copied from a spreadsheet) when a line has a
# tab, else by semicolons when one has a semicolon, else by commas (outside
# quoted cells, which may hold them). A column
# named after one of the model's `inputs` holds its values; otherwise columns
# named name or subgroup, weight or share, and description (in any letter
# case) give the subgroups' names, weights and descriptions, a blank first
# header cell (as write.csv() writes for row names) marks the names, and every
# other column is an input. The arguments of pex_set_subgroups(), which
# checks the names and values.
.pex_read_subgroups <- function(text, inputs = character(0)) {
  lines <- strsplit(gsub("\r", "", paste(text, collapse = "\n"), fixed = TRUE), "\n",
                    fixed = TRUE)[[1L]]
  line_no <- which(grepl("[^[:space:]]", lines))
  if (length(line_no) < 2L) {
    stop("Paste a table with a header row and a row per subgroup.", call. = FALSE)
  }
  lines <- lines[line_no]
  bare <- gsub("\"[^\"]*\"", "", lines)
  sep <- if (any(grepl("\t", bare, fixed = TRUE))) {
    "\t"
  } else if (any(grepl(";", bare, fixed = TRUE))) {
    ";"
  } else {
    ","
  }
  cells <- lapply(lines, .pex_table_cells, sep = sep)
  header <- cells[[1L]]
  n_cells <- lengths(cells)
  bad <- match(TRUE, n_cells != length(header))
  if (!is.na(bad)) {
    stop("Line ", line_no[bad], " has ", n_cells[bad], " value", if (n_cells[bad] != 1L) "s",
         ", but the header row has ", length(header), ".", call. = FALSE)
  }
  roles <- c(name = "names", subgroup = "names", weight = "weights", share = "weights",
             description = "descriptions")
  role <- unname(roles[tolower(header)])
  role[is.na(role) | header %in% inputs] <- "input"
  if (!nzchar(header[1L])) role[1L] <- "names"
  for (r in c("names", "weights", "descriptions")) {
    if (sum(role == r) > 1L) {
      named <- header[role == r]
      stop("Two columns give the subgroups' ", r, " (",
           paste(ifelse(nzchar(named), named, "the first column"), collapse = " and "),
           "): keep one.", call. = FALSE)
    }
  }
  blank <- match(TRUE, role == "input" & !nzchar(header))
  if (!is.na(blank)) {
    stop("Column ", blank, " has no name in the header row: name it after the parameter or ",
         "calculation it changes.", call. = FALSE)
  }
  if (!any(role == "input")) {
    stop("The table has no column of inputs: add a column named after each parameter or ",
         "calculation the subgroups change.", call. = FALSE)
  }
  values <- matrix(unlist(cells[-1L]), ncol = length(header), byrow = TRUE)
  column <- function(r) if (any(role == r)) values[, role == r]
  unnamed <- match("", column("names"))
  if (!is.na(unnamed)) {
    stop("Line ", line_no[unnamed + 1L], ": give the subgroup a name.", call. = FALSE)
  }
  weights <- column("weights")
  if (!is.null(weights)) {
    w <- .pex_number(weights)
    bad <- match(TRUE, nzchar(weights) & is.na(w))
    if (!is.na(bad)) {
      stop("Line ", line_no[bad + 1L], ": the weight ", .pex_q(weights[bad]), " is not a ",
           "number. Give weights as numbers with a decimal point, such as 25 or 0.25.",
           call. = FALSE)
    }
    weights <- w
  }
  data <- as.data.frame(values[, role == "input", drop = FALSE], stringsAsFactors = FALSE)
  names(data) <- header[role == "input"]
  list(data = data, names = column("names"), weights = weights,
       descriptions = column("descriptions"))
}

# Standard error from a confidence interval (D60) ---------------------------------------

# The standard error a confidence interval gives the distribution of the
# parameter `par` (a row of the parameters table), NA when the distribution
# cannot take it, with a sentence that gives the interval the distribution
# then has, or why there is none. For a beta or gamma distribution, `method`
# "fit" takes the standard error fitted to both limits and "width" the normal
# approximation, and the sentence gives the other too (D60).
.pex_ci_note <- function(par, lower, upper, level, method = "width") {
  # A shifted distribution's interval and value are those of the distribution
  # before the move to min (item 230).
  if (par$dist %in% c("shiftedgamma", "shiftedlognormal") && is.finite(par$min)) {
    lower <- lower - par$min
    upper <- upper - par$min
    par$value <- par$value - par$min
  }
  # A truncated distribution's standard error is the one before it is cut.
  d <- c(truncnormal = "normal", truncgamma = "gamma", trunclognormal = "lognormal",
         shiftedgamma = "gamma", shiftedlognormal = "lognormal",
         stats::setNames(par$dist, par$dist))[[par$dist]]
  none <- function(...) list(se = NA_real_, text = paste0(...))
  if (!d %in% c("normal", "lognormal", "beta", "gamma")) {
    return(none("Give ", par$name, " a normal, beta, gamma or lognormal distribution in ",
                "the table first",
                if (d %in% c("uniform", "triangular", "pert")) {
                  ": a uniform, triangular or PERT one uses the minimum and maximum instead"
                } else if (d == "dirichlet") {
                  ": a Dirichlet one uses the counts of its group instead"
                }, "."))
  }
  if (!(lower < upper)) return(none("The lower limit must be below the upper limit."))
  if (!(level > 0 && level < 1)) {
    return(none("The confidence level must be between 0 and 100%."))
  }
  se <- tryCatch(pex_se_from_ci(lower, upper, d, level),
                 error = function(e) sub("^pex_se_from_ci\\(\\): ", "", conditionMessage(e)))
  if (is.character(se)) return(none(toupper(substr(se, 1, 1)), substring(se, 2)))
  v <- par$value
  pct <- paste0(.pex_num_label(100 * level, 3), "%")
  interval <- function(s) {
    q <- .pex_quantile(list(value = v, dist = d, se = s), c(1 - level, 1 + level) / 2)
    paste(.pex_num_label(q[1L], 3), "to", .pex_num_label(q[2L], 3))
  }
  text <- paste0("Standard error", if (d == "lognormal") " on the log scale", ": ",
                 .pex_num_label(se, 4), ".")
  valid <- switch(d, normal = is.finite(v), beta = is.finite(v) && v > 0 && v < 1,
                  is.finite(v) && v > 0)
  too_large <- valid && d == "beta" && se^2 >= v * (1 - v)
  if (!valid) {
    text <- paste0(text, " A ", d, " distribution cannot have the value of ", par$name, ".")
  } else if (too_large) {
    text <- paste0(text, " It is too large for a beta distribution with mean ",
                   .pex_num_label(v, 4), " (it must be below ",
                   .pex_num_label(sqrt(v * (1 - v)), 4), ").")
  } else {
    text <- paste0(text, " With it, the ", d, " distribution with ",
                   if (d == "lognormal") "median " else "mean ", .pex_num_label(v, 4),
                   " has a ", pct, " interval of ", interval(se), ".")
  }
  used <- if (too_large) NA_real_ else se
  if (valid && d %in% c("beta", "gamma")) {
    fit <- pex_se_from_ci(lower, upper, d, level, value = v)
    fitted <- paste0("Standard error fitted to both limits: ", .pex_num_label(fit, 4),
                     ". With it, the ", d, " distribution with mean ", .pex_num_label(v, 4),
                     " has a ", pct, " interval of ", interval(fit), ".")
    if (identical(method, "fit")) {
      text <- paste(fitted, sub("^Standard error: ", "From the interval's width alone: ",
                                text))
      used <- fit
    } else {
      text <- paste(text, fitted)
    }
  }
  if (is.finite(v) && (v < lower || v > upper)) {
    text <- paste0(text, " The value of ", par$name, ", ", .pex_num_label(v, 4),
                   ", is outside the interval: check that both are for the same quantity.")
  }
  list(se = used, text = text)
}

# The interval as a parameter's description keeps it (D60): its level and
# limits, and for a beta or gamma distribution how its standard error was
# found. A description that already holds it is kept as it is.
.pex_ci_description <- function(description, lower, upper, level, dist, method) {
  note <- paste0(.pex_num_label(100 * level, 3), "% CI ", format(lower, digits = 15), " to ",
                 format(upper, digits = 15),
                 if (dist %in% c("beta", "gamma")) {
                   if (identical(method, "fit")) ", standard error fitted to both limits" else
                     ", standard error from its width"
                 })
  description <- if (is.na(description)) "" else trimws(description)
  if (grepl(note, description, fixed = TRUE)) return(description)
  if (nzchar(description)) paste0(description, "; ", note) else note
}

# The choices of the app that a saved file keeps besides the model (D83), by
# kind: what each table, plot and analysis shows, the calibration's method,
# the Value of a study card's boxes and the standard errors of the value of
# information.
.pex_session_inputs <- c(
  tr_strategy = "select", sv_strategy = "select", start_strategy = "select",
  rx_strategy = "select", rx_rules = "checkbox", np_strategy = "select", nv_strategy = "select",
  tree_strategy = "select", tree_collapse = "multi", tree_labels = "select",
  tree_reduce = "checkbox", dr_outcome = "select", dr_tolerance = "numeric",
  run_on_demand = "checkbox", watch_items = "multi", anim_strategy = "select",
  cb_source = "select", cb_x = "select", cb_y = "select", cb_group = "select",
  cb_type = "select", tpl_text = "text", pc_params = "multi", pc_values = "text",
  res_trace_strategy = "select", res_cycles_strategy = "select",
  res_years_strategy = "select", res_paths_strategy = "select",
  res_horizon_outcome = "select", res_state_outcome = "select",
  res_state_trace_strategy = "select", res_state_discounted = "checkbox",
  res_state_shares = "checkbox",
  dsa_intervention = "select", dsa_outcome = "select", dsa_linked = "text",
  dsa_tables = "text",
  psa_intervention = "select", psa_more_kind = "select", psa_more_param = "select",
  psa_extreme_share = "numeric", psa_only = "multi",
  scen_intervention = "select", scen_outcome = "select", sg_intervention = "select",
  sg_outcome = "select", cv_strategy = "select", rep_strategy = "select",
  rep_outcome = "select", ev_strategy = "select", cal_method = "select", cal_n_sim = "numeric",
  evppi_se = "checkbox", evsi_design = "select", evsi_parameter = "select",
  evsi_parameter2 = "select", evsi_n = "text", evsi_sd = "numeric", evsi_se = "checkbox",
  evsi_method = "select",
  evsi_followup = "numeric", evsi_rate = "numeric", plot_palette = "select",
  dl_title = "text", dl_xmin = "numeric", dl_xmax = "numeric", dl_ymin = "numeric",
  dl_ymax = "numeric",
  enbs_per_person = "numeric", enbs_per_person_low = "numeric",
  enbs_per_person_high = "numeric", enbs_setup = "numeric", enbs_setup_low = "numeric",
  enbs_setup_high = "numeric", enbs_smooth = "checkbox")

# The values of the inputs that `kinds` names, by id, for a saved file. A
# group of boxes with none ticked, which Shiny gives as NULL, is no names;
# other inputs not shown yet are left out.
.pex_input_values <- function(input, kinds) {
  values <- lapply(names(kinds), function(id) {
    v <- input[[id]]
    if (is.null(v) && kinds[[id]] %in% c("group", "multi")) character(0) else v
  })
  names(values) <- names(kinds)
  values[!vapply(values, is.null, logical(1))]
}

# Puts a saved file's values in the inputs (D83): `values` by id, `kinds`
# the inputs that may be restored, by kind. Values of other inputs, and of
# another type than the input's, are left out; a choice that a list does not
# have is left to the browser, which keeps its own.
.pex_restore_inputs <- function(session, values, kinds) {
  one_text <- \(v) is.character(v) && length(v) == 1L && !is.na(v)
  for (id in intersect(names(values), names(kinds))) {
    v <- values[[id]]
    switch(kinds[[id]],
           select = if (one_text(v)) shiny::updateSelectInput(session, id, selected = v),
           radio = if (one_text(v)) shiny::updateRadioButtons(session, id, selected = v),
           # A select of several values (D300).
           multi = if (length(v) == 0L || is.character(v)) {
             shiny::updateSelectInput(session, id, selected = as.character(unlist(v)))
           },
           group = if (length(v) == 0L || is.character(v)) {
             shiny::updateCheckboxGroupInput(session, id, selected = as.character(unlist(v)))
           },
           checkbox = if (is.logical(v) && length(v) == 1L && !is.na(v)) {
             shiny::updateCheckboxInput(session, id, value = v)
           },
           numeric = if (length(v) == 1L && (is.numeric(v) || is.na(v))) {
             shiny::updateNumericInput(session, id, value = as.numeric(v))
           },
           text = if (one_text(v)) shiny::updateTextInput(session, id, value = v),
           textarea = if (one_text(v)) shiny::updateTextAreaInput(session, id, value = v))
  }
}
