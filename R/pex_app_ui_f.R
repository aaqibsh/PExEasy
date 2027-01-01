# The app's pages (the user interface) -----------------------------------------

.pex_ui <- function() {
  # The function's own environment, in which its parts in the files
  # R/pex_app_ui_*_f.R run (item 88, D388).
  ui_env <- environment()
  # The web version runs simulations in the browser once it has installed its
  # engine (D181), or in R on the user's computer (D146), so it says where
  # they run and has no cores to choose.
  web <- isTRUE(getOption("pexeasy.web"))
  # The examples by type, in the order of D174.
  ex_choices <- list(
    "Markov models" = c(
      "Prosthetic heart valve (Sonnenberg and Beck 1993)" = "heart_valve",
      "HIV: combination versus monotherapy (Chancellor et al. 1997)" = "hiv",
      "Hip replacement: NP1 versus standard (Briggs et al. 2006)" = "thr",
      "Knee replacement: computer-assisted surgery (Dong and Buxton 2006)" = "tkr",
      "Sick-Sicker: four strategies (Alarid-Escudero et al. 2023)" = "sick_sicker",
      "Sick-Sicker: progression depends on time spent Sick" = "sick_sicker_time",
      "Vaccination: protection that wanes (illustrative)" = "vaccination"),
    "Partitioned survival" = c(
      "Advanced cancer (illustrative)" = "cancer_psm",
      "Advanced cancer: severity weight and distributional analysis" = "cancer_severity",
      "Two lines of cancer treatment, three patients (hesim)" = "lines_psm"),
    "Decision trees" = c(
      "Diet or exercise: a first decision tree" = "diet_tree",
      "Migraine: sumatriptan or caffeine/ergotamine (Evans et al. 1997)" = "migraine_tree",
      "Tegaderm dressings for catheters (Jenks et al. 2016)" = "tegaderm_tree",
      "Screening: a test that finds a disease early (illustrative)" = "screening_tree"),
    "Patient-level simulations" = c(
      "Sick-Sicker-Dead simulation" = "ssd_sim",
      "Sick-Sicker microsimulation (Krijkamp et al. 2018)" = "sick_sicker_microsim",
      "A Markov model run as a simulation" = "markov_sim",
      "Hip replacement: NP1 versus standard, patient by patient" = "thr_sim",
      "Cancer: stable disease, progression and death (Incerti and Jansen 2021)" = "cancer_sim",
      "Exacerbations: recurring events (illustrative)" = "exacerbations",
      "Kidney disease: eGFR that falls continuously (illustrative)" = "ckd_sim",
      "Dementia: people and their carers, linked (illustrative)" = "carers_sim",
      "Chronic disease, person by person (illustrative)" = "chronic_sim",
      "Early breast cancer" = "ebc_sim",
      "Patients drawn from trial data" = "ipd_sim",
      "Colon cancer (Degeling et al. 2025)" = "colon_sim",
      "Colon cancer (Degeling et al. 2025): costs per cycle and PSA" = "colon_cycles_sim",
      "Scottish cardiovascular disease (Lin and Briggs 2026)" = "scotcvd_sim",
      "Rates that change over time: with yearly cycles" = "cycles_sim",
      "Rates that change over time: without cycles" = "no_cycles_sim",
      "One-way ranges and scenarios in a simulation" = "ranges_sim",
      "Sick-Sicker-Dead with random number streams" = "ssd_streams_sim",
      "Early breast cancer: repeated runs and PSA" = "ebc_psa_sim",
      "Shared beds: patients wait for a resource" = "beds_sim",
      "Clinic patient flow: doctors, waits and nurse triage" = "clinic_sim"))
  type_choices <- c("Markov (transition probabilities)" = "markov",
                    "Partitioned survival (survival curves)" = "psm",
                    "Decision tree (chance events and their paths)" = "decision_tree",
                    "Patient-level simulation (events and reactions)" = "des")
  # Parts shown only for some types: cohort models (not simulations), models
  # with cycles (Markov and partitioned survival), decision trees, models
  # that are not trees, and simulations. type_text() is text within a line
  # (a panel is a block).
  cycles <- "input.set_type == 'markov' || input.set_type == 'psm'"
  tree <- "input.set_type == 'decision_tree'"
  des <- "input.set_type == 'des'"
  not_tree <- "input.set_type != 'decision_tree'"
  cycles_only <- function(...) shiny::conditionalPanel(cycles, ...)
  tree_only <- function(...) shiny::conditionalPanel(tree, ...)
  not_tree_only <- function(...) shiny::conditionalPanel(not_tree, ...)
  des_only <- function(...) shiny::conditionalPanel(des, ...)
  # Cohort models and trees: not simulations (item 139's optimiser).
  cycles_or_tree <- function(...) shiny::conditionalPanel("input.set_type != 'des'", ...)
  type_text <- \(cond, text) shiny::span(`data-display-if` = cond, `data-ns-prefix` = "", text)
  build <- .pex_ui_build(ui_env)

  outcomes <- c("Incremental net monetary benefit" = "inmb", "ICER" = "icer",
                "Incremental cost" = "inc_cost", "Incremental QALYs" = "inc_qaly")
  results <- .pex_ui_results(ui_env)

  sensitivity <- .pex_ui_sensitivity(ui_env)

  # Only the web version can make links that open the model (D73).
  share <- if (isTRUE(getOption("pexeasy.web"))) list(
    bslib::card(bslib::card_header("Share as a link"),
                shiny::p("A link that opens this model in PExEasy on the web. The model",
                         "is stored in the link itself, not on a server. Make a new link",
                         "after changing the model."),
                shiny::actionButton("share_create", "Create link", class = "btn-primary"),
                # pex-web.js shows the link here, with the note on who can open it,
                # which screen readers also read at the link; the link and its button
                # have no id, so they are not Shiny inputs.
                shiny::div(class = "pex-share", hidden = NA,
                           shiny::div(id = "pex-share-warning",
                                      class = "alert alert-warning py-2 mb-2 pex-share-warning",
                                      .pex_share_warning),
                           shiny::div(class = "pex-share-row",
                                      shiny::tags$input(type = "text", readonly = NA,
                                                        class = "form-control pex-share-url",
                                                        `aria-label` = "Link to this model",
                                                        `aria-describedby` = "pex-share-warning"),
                                      shiny::tags$button(
                                        type = "button",
                                        class = "btn btn-outline-secondary pex-share-copy",
                                        "Copy link")),
                           # The Present page alone, without the build pages
                           # (item 218).
                           shiny::p(class = "small text-muted mt-2 mb-1",
                                    "A link that opens the Present page alone:"),
                           shiny::div(class = "pex-share-row",
                                      shiny::tags$input(type = "text", readonly = NA,
                                                        class = "form-control pex-share-present-url",
                                                        `aria-label` = "Link to the Present page"),
                                      shiny::tags$button(
                                        type = "button",
                                        class = "btn btn-outline-secondary pex-share-copy",
                                        "Copy link"))),
                shiny::uiOutput("share_note")))
  export <- shiny::tagList(
    .pex_guided("export"),
    bslib::layout_columns(
      col_widths = 6,
      bslib::card(bslib::card_header("Save the model"),
                  shiny::p("A JSON file you can open again in PExEasy (Build > Start),",
                           "with the analysis settings: the same file as Save at the top."),
                  shiny::downloadButton("dl_json", "Save model (.json)", class = "pex-save"),
                  # Confidential values (D277): links always leave them out.
                  shiny::checkboxInput("hide_confidential",
                                       paste("Leave confidential values out of the saved file",
                                             "and the R script"), FALSE),
                  # Results kept in the file (item 140).
                  shiny::checkboxInput("keep_results",
                                       paste("Keep the current PSA, DSA, scenarios and",
                                             "simulation in the file, to show them again",
                                             "when it is opened"), TRUE),
                  # A file locked with a password (item 251). The boxes have
                  # no id, so Shiny never sends the password to R: the
                  # browser locks the file (pex-app.js).
                  shiny::h6(class = "mt-3", "Lock the file with a password"),
                  shiny::div(class = "pex-inline",
                             shiny::tags$input(type = "password",
                                               class = "form-control pex-lock-password",
                                               placeholder = "Password", style = "width: 13rem;",
                                               autocomplete = "new-password",
                                               `aria-label` = "Password of the locked file"),
                             shiny::tags$input(type = "password",
                                               class = "form-control pex-lock-confirm",
                                               placeholder = "The password again",
                                               style = "width: 13rem;",
                                               autocomplete = "new-password",
                                               `aria-label` = "The password again"),
                             shiny::actionButton("lock_save", "Save locked (.json)",
                                                 class = "pex-btn-inline")),
                  shiny::p(class = "small text-muted",
                           "A locked file opens only with its password: in PExEasy, or in R",
                           "with pex_read_json(password = ). This browser locks it (AES-256",
                           "with a key from the password); the password is sent nowhere and",
                           "cannot be recovered, so keep it safe."),
                  shiny::p(class = "small text-muted mt-3",
                           "This browser also keeps a copy of the model you work on, without",
                           "page 6a's data, and offers it when the app opens again, and the",
                           "versions you keep on the Changes card. On a shared computer,",
                           "forget them before you leave."),
                  shiny::actionButton("keep_forget", "Forget what this browser keeps",
                                      class = "btn-sm btn-outline-secondary")),
      !!!share,
      .pex_expert(bslib::card(
        bslib::card_header("R script"),
        shiny::p("R code that rebuilds and runs this model with the PExEasy package,",
                 "for review, version control or further work in R."),
        shiny::downloadButton("dl_r", "Download R script"),
        # One script that regenerates every result (item 128).
        shiny::p(class = "small text-muted mt-2 mb-1",
                 "Or one script that runs every analysis and writes their figures, the",
                 "report, the methods and the workbook into a folder:"),
        shiny::downloadButton("dl_r_all", "Download the script of every result",
                              class = "btn-sm")), "r_script"),
      bslib::card(bslib::card_header("Results"),
                  shiny::p("Base-case costs, QALYs and life years by strategy (CSV)."),
                  shiny::downloadButton("dl_results", "Download results (.csv)")),
      bslib::card(bslib::card_header("Workbook"),
                  shiny::p("The inputs and results in one Excel workbook: the settings, a",
                           "sheet for each part of the inputs, the base case (results,",
                           "costs by category, results by state, the cohort trace and each",
                           "cycle) and the DSA, scenarios and PSA samples while they are up",
                           "to date."),
                  shiny::downloadButton("dl_xlsx", "Download workbook (.xlsx)"),
                  # The live workbook (D384).
                  shiny::p(class = "small text-muted mt-2 mb-1",
                           "Or the workbook with live sheets that compute the base case with",
                           "Excel formulas, as PExEasy does: change an input and the results",
                           "follow (Markov, partitioned survival and decision tree models, with",
                           "the budget impact, severity weights and distributional analysis; a",
                           "system dynamics model's is on its own page). The DSA and PSA run",
                           "here are re-run by Excel's data tables (F9). A simulation gets an",
                           ".xlsm whose macro runs it again from its inputs, replaying",
                           "PExEasy's random numbers; a model that uses the non-central beta",
                           "gets an .xlsm whose macro functions compute it:"),
                  shiny::downloadButton("dl_xlsx_live", "Download live workbook",
                                        class = "btn-sm"),
                  # Every table of results for other software (item 235).
                  shiny::p(class = "small text-muted mt-2 mb-1",
                           "Or the same tables in one JSON file, for dashboards and scripts:"),
                  shiny::downloadButton("dl_results_json", "Download results (.json)",
                                        class = "btn-sm")),
      bslib::card(bslib::card_header("Report"),
                  shiny::p("A web page that describes the model, its inputs, checks and results,",
                           "with the sensitivity analyses that are up to date. Open it in a",
                           "browser to read it or to print it as a PDF; the Word document is",
                           "the same report, to edit. The short summary, for decision",
                           "makers, has the key points and the results only."),
                  shiny::div(
                    class = "d-flex flex-wrap gap-2",
                    shiny::downloadButton("dl_report", "Download report (.html)"),
                    shiny::downloadButton("dl_report_docx", "Download report (.docx)"),
                    shiny::downloadButton("dl_report_short", "Download short summary (.html)",
                                          class = "btn-outline-secondary"),
                    shiny::downloadButton("dl_report_short_docx",
                                          "Download short summary (.docx)",
                                          class = "btn-outline-secondary"))),
      bslib::card(bslib::card_header("Methods"),
                  shiny::p("The methods in fixed sentences and equations, to adapt for a paper,",
                           "a protocol or a submission: the structure, the equations, the inputs",
                           "and the sensitivity analyses that are up to date. The Word",
                           "document opens in a word processor and the web page pastes into",
                           "one; the Markdown file, with LaTeX equations, is for Quarto,",
                           "R Markdown or pandoc."),
                  shiny::div(class = "d-flex flex-wrap gap-2",
                             shiny::downloadButton("dl_methods_docx", "Download methods (.docx)"),
                             shiny::downloadButton("dl_methods_html", "Download methods (.html)"),
                             shiny::downloadButton("dl_methods_md", "Download methods (.md)")))),
    # Text of your own with the results (item 202).
    bslib::card(bslib::card_header("Text with the results"),
                shiny::p(class = "text-muted",
                         "Write text with placeholders in braces, and the app fills them",
                         "with the results: {cost:Strategy}, {qaly:Strategy},",
                         "{ly:Strategy}, {icer:Strategy}, {inmb:Strategy}, {param:name},",
                         "{model}, {wtp}, {currency} and {horizon}."),
                shiny::textAreaInput("tpl_text", NULL, width = "100%", rows = 5,
                                     placeholder = paste(
                                       "Compared with the comparator, {icer:Strategy} per",
                                       "QALY gained at a threshold of {wtp}.")),
                shiny::uiOutput("tpl_out"),
                shiny::downloadButton("dl_tpl", "Download the text (.md)",
                                      class = "align-self-start")),
    # Results for combinations of inputs, for others (item 203).
    bslib::card(bslib::card_header("Results for combinations of inputs"),
                shiny::p(class = "text-muted",
                         "Results at every combination of values of up to three",
                         "parameters, in a web page anyone can open, with no program."),
                shiny::selectizeInput("pc_params", "Parameters", character(0),
                                      multiple = TRUE, options = list(maxItems = 3)),
                shiny::textInput("pc_values", "Values of each, separated by ';'",
                                 placeholder = "2000, 2300, 2600; 0.4, 0.5, 0.6"),
                shiny::downloadButton("dl_precomputed", "Make the page (.html)",
                                      class = "align-self-start")),
    # Slides of the key results (D323).
    bslib::card(bslib::card_header("Slides of the key results"),
                shiny::p("A PowerPoint file: the model in brief, the base-case table, what it",
                         "means, the efficiency frontier, and the PSA's, the one-way",
                         "analysis's and the scenarios' results where they have run."),
                shiny::downloadButton("dl_slides", "Download (.pptx)")),
    # A value dossier for payers (item 256, D402).
    bslib::card(bslib::card_header("Value dossier"),
                shiny::p("One web page for payers, without scripts, so that it opens in any",
                         "browser, offline, even where scripts are blocked, and can be sent by",
                         "email as it is: your text (the Dossier rows, on page 8) around the",
                         "model, its results, the analyses that have run and the budget impact,",
                         "with buttons that switch the results between its inputs' values."),
                shiny::textInput("dossier_link", "Link to run the model again (optional)",
                                 placeholder = "the Present page's link, from Share"),
                shiny::downloadButton("dl_dossier", "Download (.html)",
                                      class = "align-self-start")),
    # Results laid out as in NICE's template for company submissions (D321).
    bslib::card(bslib::card_header("Submission tables"),
                shiny::p("The base-case, pairwise and net health benefit tables, the PSA's,",
                         "the one-way analysis's and the scenarios' where they have run, and",
                         "the summary of the variables, laid out as in NICE's template for",
                         "company submissions. Check them against the template's current",
                         "version."),
                shiny::div(class = "d-flex flex-wrap gap-2",
                           shiny::downloadButton("dl_sub_docx", "Download (.docx)"),
                           shiny::downloadButton("dl_sub_html", "Download (.html)"),
                           shiny::downloadButton("dl_sub_md", "Download (.md)"))),
    # A summary for patients and the public (D320).
    bslib::card(bslib::card_header("A summary in plain words"),
                shiny::p("What the model compared and found, in short sentences without",
                         "technical terms, for patients and the public: a first draft to edit.",
                         "It uses the PSA where one has run."),
                shiny::div(class = "d-flex flex-wrap gap-2 mb-2",
                           shiny::downloadButton("dl_lay_docx", "Download (.docx)"),
                           shiny::downloadButton("dl_lay_html", "Download (.html)"),
                           shiny::downloadButton("dl_lay_md", "Download (.md)")),
                shiny::uiOutput("lay_preview")),
    bslib::card(bslib::card_header("Checklists"),
                shiny::p("Each item of a checklist with what this model gives for it and what",
                         "the authors add: the CHEERS 2022 reporting checklist (Husereau et al.,",
                         "2022), with which the methods file ends; the Philips framework for",
                         "the quality of decision models (Philips et al., 2006); and AdViSHE's",
                         "questions on how a model was validated (Vemer et al., 2016)."),
                shiny::div(class = "pex-inline",
                           shiny::selectInput("chk_which", "Checklist",
                                              c("CHEERS 2022" = "cheers", "Philips" = "philips",
                                                "AdViSHE" = "advishe"), width = "14rem"),
                           shiny::downloadButton("dl_cheers", "Download checklist (.csv)",
                                                 class = "mb-3 align-self-end")),
                shiny::div(class = "pex-table pex-scroll", shiny::tableOutput("cheers_table"))),
    # Two edited copies merged (survey M29, D405).
    bslib::card(bslib::card_header("Merge two edited copies"),
                shiny::p("Merge another person's copy of this model into it: give the original",
                         "that both copies started from and their copy. A change made in one",
                         "copy is taken, and the same change made in both once; where both",
                         "changed one value differently, this model's is kept and listed.",
                         "Undo takes the merge back."),
                shiny::fileInput("mrg_base", "The original (.json)", accept = ".json"),
                shiny::fileInput("mrg_theirs", "Their copy (.json)", accept = ".json"),
                shiny::actionButton("mrg_go", "Merge into this model",
                                    class = "mb-2 align-self-start"),
                shiny::uiOutput("mrg_note")),
    bslib::card(bslib::card_header("Changes"),
                shiny::p("What the current model changes from the model as it was opened",
                         "(the example, file or link you opened, or the model you started),",
                         "or from a saved model: each setting and analysis setting, and each",
                         "row added, removed or changed."),
                shiny::fileInput("chg_file", "Compare with a saved model (.json)",
                                 accept = ".json"),
                shiny::actionButton("chg_opened", "Compare with the model as opened",
                                    class = "mb-3 align-self-start"),
                # Templates of one's own, kept in this browser (item 130).
                shiny::div(class = "pex-inline",
                           shiny::textInput("tpl_name", "Keep this model as a template named",
                                            "", width = "16rem"),
                           shiny::actionButton("tpl_save", "Keep as a template",
                                               class = "pex-btn-inline"),
                           shiny::actionButton("tpl_forget", "Forget the template",
                                               class = "pex-btn-inline btn-outline-secondary")),
                # Versions kept under names (D307), also in this browser (D344).
                shiny::div(class = "pex-inline",
                           shiny::textInput("ver_name", "Keep this version as", "",
                                            width = "14rem", placeholder = "Version 1"),
                           # Who kept it (item 245), remembered by this browser.
                           shiny::textInput("ver_author", "Your name", "", width = "12rem"),
                           shiny::actionButton("ver_save", "Keep", class = "pex-btn-inline")),
                shiny::div(class = "pex-inline",
                           shiny::selectInput("ver_pick", "Kept versions", character(0),
                                              width = "14rem"),
                           shiny::actionButton("ver_compare", "Compare with it",
                                               class = "pex-btn-inline"),
                           shiny::actionButton("ver_restore", "Go back to it",
                                               class = "pex-btn-inline"),
                           shiny::actionButton("ver_forget", "Forget it",
                                               class = "pex-btn-inline btn-outline-secondary")),
                shiny::p(class = "small text-muted",
                         "Kept versions stay in this browser for your next visits to the",
                         "website; save the model as a file to keep it elsewhere."),
                .pex_table_div("ver_results"),
                shiny::div(class = "pex-table", shiny::tableOutput("ver_list")),
                shiny::uiOutput("chg_note"),
                shiny::div(class = "pex-table pex-scroll", shiny::tableOutput("chg_table"))))

  glossary <- .pex_glossary
  glossary[["Monte Carlo error"]] <- paste(
    glossary[["Monte Carlo error"]], "The results of a patient-level simulation have one",
    "too, from the limited number of patients: Results > Simulated patients and Repeated",
    "runs show it.")
  glossary <- c(glossary, .pex_des_glossary)
  help <- bslib::layout_columns(
    col_widths = c(6, 6),
    bslib::card(bslib::card_header("Glossary"),
                shiny::tags$dl(class = "pex-glossary",
                               lapply(names(glossary), function(term) {
                                 shiny::tagList(shiny::tags$dt(term),
                                                shiny::tags$dd(glossary[[term]], " ",
                                                               .pex_term_source(term)))
                               }))),
    shiny::div(
      bslib::card(bslib::card_header("Writing formulas"),
                  shiny::p("Formulas use R syntax. Every name must be a parameter, a",
                           "calculation, a table (inside lookup) or one of the time",
                           "variables."),
                  .pex_formula_help()),
      bslib::card(bslib::card_header("Formulas of a patient-level simulation"),
                  shiny::p("Calculations are computed once per run, with the functions",
                           "above. The formulas of items and reactions are computed",
                           "for one patient at a time, by PExEasy's simulation engine",
                           "(adapted from WARDEN), and can use these:"),
                  .pex_des_formula_help()),
      .pex_about_card()))

  page <- bslib::page_navbar(
    title = "PExEasy",
    id = "main_nav",
    fillable = FALSE,
    lang = "en",
    theme = bslib::bs_theme(
      version = 5, primary = "#257de0",
      base_font = bslib::font_collection("system-ui", "-apple-system", "Segoe UI",
                                         "Roboto", "sans-serif")),
    header = shiny::tags$head(
      shiny::tags$link(rel = "stylesheet", href = "pexeasy/pex.css"),
      shiny::tags$script(src = "pexeasy/pex-grid.js"),
      shiny::tags$script(src = "pexeasy/pex-app.js"),
      shiny::tags$script(src = "pexeasy/pex-digitize.js"),
      # The web version (tools/build_pexeasy_web.R) sets this option.
      if (isTRUE(getOption("pexeasy.web"))) shiny::tags$script(src = "pexeasy/pex-web.js")),
    sidebar = bslib::sidebar(
      title = "Status", width = 300, open = "desktop",
      des_only(shiny::actionButton("run_sim", "Run simulation",
                                   class = "btn-primary w-100 mb-3")),
      # The base case run by a button, for large models (item 197).
      shiny::conditionalPanel(
        "input.set_type != 'des'",
        shiny::checkboxInput("run_on_demand", "Run the model only when I press Run", FALSE),
        shiny::conditionalPanel("input.run_on_demand",
                                shiny::actionButton("run_cohort", "Run",
                                                    class = "btn-primary w-100 mb-3"))),
      shiny::uiOutput("status"),
      # Values kept in view while editing (item 198).
      shiny::div(class = "pex-watch",
                 shiny::selectizeInput("watch_items", "Watch", character(0), multiple = TRUE,
                                       options = list(placeholder = "Parameters to keep in view")),
                 shiny::tableOutput("watch_table"))),
    footer = .pex_welcome(),
    bslib::nav_panel("Build", build),
    bslib::nav_panel("Results", results),
    # A presenter view for meetings (item 129).
    bslib::nav_panel("Present", .pex_present_ui()),
    bslib::nav_panel("Sensitivity", sensitivity),
    # Bayesian networks and influence diagrams (item 144).
    bslib::nav_menu(
      "More models",
      bslib::nav_panel("Networks and influence diagrams", value = "Networks", .pex_network_ui()),
      bslib::nav_panel("System dynamics", .pex_sd_ui()),
      bslib::nav_panel("Access to care", .pex_access_ui())),
    bslib::nav_panel("Save and export", export),
    bslib::nav_panel("Help", help),
    bslib::nav_spacer(),
    bslib::nav_item(.pex_view_switch()),
    # Light or dark (D311): it starts light; plots and diagrams keep a white
    # background, so their colours and downloads are the same in both.
    bslib::nav_item(bslib::input_dark_mode(id = "dark_mode", mode = "light")),
    bslib::nav_item(shiny::div(
      class = "pex-history",
      # pex-app.js presses them for Ctrl+Z and Ctrl+Y outside the tables' cells.
      shiny::actionButton("undo", "Undo", class = "btn-outline-secondary btn-sm",
                          disabled = TRUE, title = "Undo the last change (Ctrl+Z)"),
      shiny::actionButton("redo", "Redo", class = "btn-outline-secondary btn-sm",
                          disabled = TRUE, title = "Redo the change undone (Ctrl+Y)"),
      # Find and replace in every formula at once (D341).
      shiny::actionButton("fr_open", "Replace", class = "btn-outline-secondary btn-sm",
                          title = "Find and replace in every formula of the model"),
      # Ready-made pieces of a model (D345).
      shiny::actionButton("pc_open", "Pieces", class = "btn-outline-secondary btn-sm",
                          title = paste("Add a ready-made piece: an adverse event, a waning",
                                        "effect or death from other causes")),
      # pex-app.js marks it while the model has unsaved changes.
      shiny::downloadButton("dl_json_nav", "Save", icon = NULL,
                            class = "btn-outline-primary btn-sm pex-save"))),
    # The web version runs on the package website, next to the guide. The
    # website has the app page at app/ and Shinylive runs the app in a frame
    # at app/app_<id>/; pex-web.js resolves data-pex-site against app/.
    if (isTRUE(getOption("pexeasy.web"))) {
      bslib::nav_item(shiny::tags$a(
        "Guide", class = "nav-link", href = "../../articles/pexeasy.html",
        target = "_blank", rel = "noopener", `data-pex-site` = "../articles/pexeasy.html"))
    }
  )
  # Accordions and their panels numbered again, so that no two share an id.
  .pex_unique_accordion_ids(page)
}

# bslib (0.12) gives each accordion and each of its panels a random id of four
# digits, so a page of many panels sometimes has two with one id, and one
# panel's header then opens the other. The page's accordions and panels are
# numbered again, each panel's header and body together and each panel's
# accordion with it; an id given by the app is kept.
.pex_unique_accordion_ids <- function(page) {
  n_acc <- 0L
  n_panel <- 0L
  random <- \(id, what) is.character(id) && length(id) == 1L &&
    grepl(paste0("^bslib-accordion", what, "-[0-9]+$"), id)
  has_class <- function(x, cl) {
    any(grepl(paste0("(^| )", cl, "( |$)"), unlist(x$attribs[names(x$attribs) == "class"])))
  }
  is_tag <- \(x) inherits(x, "shiny.tag")
  walk <- function(x, acc = NULL) {
    if (is_tag(x)) {
      if (has_class(x, "accordion") && random(x$attribs$id, "")) {
        n_acc <<- n_acc + 1L
        acc <- list(old = x$attribs$id, new = paste0("pex-accordion-", n_acc))
        x$attribs$id <- acc$new
      } else if (has_class(x, "accordion-item")) {
        return(item(x, acc))
      }
      if (length(x$children)) x$children <- lapply(x$children, walk, acc = acc)
      return(x)
    }
    if (is.list(x) && length(x) && !inherits(x, "html_dependency")) x[] <- lapply(x, walk, acc = acc)
    x
  }
  item <- function(x, acc) {
    kids <- x$children
    head <- which(vapply(kids, \(k) is_tag(k) && has_class(k, "accordion-header"), TRUE))
    body <- which(vapply(kids, \(k) is_tag(k) && has_class(k, "accordion-collapse"), TRUE))
    if (length(head) != 1L || length(body) != 1L || !random(kids[[body]]$attribs$id, "-panel")) {
      if (length(kids)) x$children <- lapply(kids, walk, acc = acc)
      return(x)
    }
    old <- kids[[body]]$attribs$id
    n_panel <<- n_panel + 1L
    new <- paste0("pex-accordion-panel-", n_panel)
    kids[[head]]$children <- lapply(kids[[head]]$children, function(b) {
      if (!is_tag(b)) return(b)
      if (identical(b$attribs[["data-bs-target"]], paste0("#", old))) {
        b$attribs[["data-bs-target"]] <- paste0("#", new)
      }
      if (identical(b$attribs[["aria-controls"]], old)) b$attribs[["aria-controls"]] <- new
      b
    })
    kids[[body]]$attribs$id <- new
    if (!is.null(acc) && identical(kids[[body]]$attribs[["data-bs-parent"]], paste0("#", acc$old))) {
      kids[[body]]$attribs[["data-bs-parent"]] <- paste0("#", acc$new)
    }
    # An accordion inside a panel numbers its own.
    if (length(kids[[body]]$children)) {
      kids[[body]]$children <- lapply(kids[[body]]$children, walk, acc = NULL)
    }
    x$children <- kids
    x
  }
  walk(page)
}
