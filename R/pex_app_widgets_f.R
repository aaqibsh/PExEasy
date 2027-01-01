# Pieces of the app's pages: plots with their downloads and readouts, choices ---

# UI ------------------------------------------------------------------------------------

.pex_grid_div <- function(id) shiny::div(id = id, class = "pex-grid")

# The box under a strategy's select that makes the edits of its grids in
# every strategy (D217): each cell changed in the strategy shown is set the
# same in the others.
.pex_spread_box <- function(id) {
  shiny::checkboxInput(id, "Make my edits in every strategy", FALSE)
}

.pex_intro <- function(...) shiny::div(class = "pex-intro", ...)

# Plots keep their height (in pixels, or "auto" for one the server gives): in
# a fillable card they would shrink to fit. A plot with a readout (D123)
# reports the pointer's position (`<id>_hover`, at most every 100 ms, NULL
# once the pointer leaves it) and has a line under it for the values pointed
# at (`<id>_readout`, filled by .pex_readout_plot()).
.pex_plot_output <- function(id, height, readout = FALSE) {
  hover <- if (readout) shiny::hoverOpts(paste0(id, "_hover"), delay = 100, delayType = "throttle")
  # Drag over a plot to zoom into the box, double-click to see all of it
  # again (item 204).
  brush <- if (readout) shiny::brushOpts(paste0(id, "_brush"), resetOnNew = TRUE, delay = 400)
  plot <- shiny::plotOutput(id, height = if (is.numeric(height)) paste0(height, "px") else height,
                            fill = FALSE, hover = hover, brush = brush,
                            dblclick = if (readout) paste0(id, "_dblclick"))
  if (!readout) return(plot)
  shiny::tagList(plot, shiny::textOutput(paste0(id, "_readout"), container = function(...) {
    shiny::div(class = "pex-readout", ...)
  }), .pex_plot_downloads(id))
}

# The links that download a plot (D257): PNG, SVG where R can write it
# (cairo), and PDF. .pex_readout_plot() serves them as `<id>_png` and so on.
.pex_plot_downloads <- function(id) {
  link <- function(ext, label) {
    shiny::downloadLink(paste0(id, "_", ext), label, class = "pex-dl",
                        `aria-label` = paste("Download the plot as", label))
  }
  shiny::div(class = "pex-plot-downloads", "Download the plot:", link("png", "PNG"),
             if (.pex_cairo()) link("svg", "SVG"), link("pdf", "PDF"))
}

# Whether R's cairo graphics, which svg() and cairo_pdf() need, loads: R has
# it built in on every system, but on macOS it loads only with XQuartz
# installed, where capabilities("cairo") is TRUE all the same. Worked out once
# a session.
.pex_cairo_state <- new.env(parent = emptyenv())
.pex_cairo <- function() {
  if (is.null(.pex_cairo_state$loads)) {
    .pex_cairo_state$loads <- isTRUE(capabilities("cairo")) &&
      nzchar(suppressWarnings(tryCatch(grDevices::grSoftVersion()[["cairo"]],
                                       error = \(e) "")))
  }
  .pex_cairo_state$loads
}

# Draws a plot (`draw`) into `file` as PNG at 300 dots per inch, SVG or PDF,
# at `width` x `height` pixels of the screen (96 per inch), so that it looks as
# it does in the app (D257). A plot that cannot be drawn gives its reason on
# the page. Without cairo graphics (.pex_cairo()), a PDF is R's pdf() and SVG,
# whose link the app then leaves out, is refused.
.pex_plot_file <- function(draw, file, ext, width, height) {
  run <- function() {
    tryCatch(draw(), error = function(e) {
      graphics::plot.new()
      graphics::text(0.5, 0.5, paste(strwrap(conditionMessage(e), 60), collapse = "\n"))
    })
  }
  if (ext == "png") {
    return(shiny::plotPNG(run, filename = file, width = width * 300 / 96,
                          height = height * 300 / 96, res = 300))
  }
  cairo <- .pex_cairo()
  if (ext == "svg" && !cairo) {
    stop("SVG files need R's cairo graphics, which do not load on this computer (on macOS, ",
         "XQuartz installs them); PNG and PDF files work.", call. = FALSE)
  }
  if (ext == "svg") {
    grDevices::svg(file, width = width / 96, height = height / 96)
  } else if (cairo) {
    grDevices::cairo_pdf(file, width = width / 96, height = height / 96)
  } else {
    grDevices::pdf(file, width = width / 96, height = height / 96)
  }
  on.exit(grDevices::dev.off())
  run()
  invisible(file)
}

# Draws a plot with a readout (D123) into output[[id]] with `draw`, keeping the
# panels its plot functions record for the line under it, which reads them at
# each report of the pointer's position. A resized plot is drawn again rather
# than replayed, so that its panels match the image. Its image has the text of
# .pex_plot_alt (D240) for screen readers. Other arguments (`...`, such as a
# height) go to renderPlot().
.pex_readout_plot <- function(input, output, id, draw, res = 96, ...) {
  panels <- shiny::reactiveVal(NULL)
  # The box dragged over the plot (item 204): its axis ranges, NULL for all.
  zoom <- shiny::reactiveVal(NULL)
  shiny::observeEvent(input[[paste0(id, "_brush")]], {
    b <- input[[paste0(id, "_brush")]]
    if (!is.null(b) && all(is.finite(c(b$xmin, b$xmax, b$ymin, b$ymax))) &&
        b$xmax > b$xmin && b$ymax > b$ymin) {
      zoom(list(xlim = c(b$xmin, b$xmax), ylim = c(b$ymin, b$ymax)))
    }
  })
  shiny::observeEvent(input[[paste0(id, "_dblclick")]], zoom(NULL))
  # The plot in the colours of the setting Plot colours (D306), set for its
  # drawing only, as R's options are shared by every session of the process.
  plain <- draw
  draw <- function() {
    old <- options(pexeasy.palette = .pex_palettes[[input$plot_palette %||% "default"]] %||%
                     .pex_pal)
    on.exit(options(old), add = TRUE)
    z <- zoom()
    if (!is.null(z)) {
      frame <- do.call(pex_plot_frame, z)
      on.exit(do.call(pex_plot_frame, frame), add = TRUE)
    }
    plain()
  }
  alt <- .pex_plot_alt[[id]]
  if (is.null(alt)) alt <- "A plot of the results"
  output[[id]] <- shiny::renderPlot({
    panels(NULL)
    panels(.pex_record_readout(draw))
  }, res = res, execOnResize = TRUE,
  alt = paste0(alt, ". Point at it to read its values in the line under it; the report ",
               "gives its numbers in tables."), ...)
  output[[paste0(id, "_readout")]] <- shiny::renderText(
    .pex_readout_text(panels(), input[[paste0(id, "_hover")]]))
  # Its downloads, at its size on the screen (720 x 450 when it is hidden).
  for (ext in c("png", "svg", "pdf")) {
    local({
      kind <- ext
      output[[paste0(id, "_", kind)]] <- shiny::downloadHandler(
        filename = function() paste0("pexeasy-", gsub("_", "-", id), ".", kind),
        content = function(file) {
          cd <- shiny::getDefaultReactiveDomain()$clientData
          size <- shiny::isolate(c(cd[[paste0("output_", id, "_width")]],
                                   cd[[paste0("output_", id, "_height")]]))
          if (length(size) != 2L || any(!is.finite(size) | size <= 0)) size <- c(720, 450)
          # The title and axis ranges of the setting Downloaded plots (L45); a
          # range needs both ends, from lower to upper.
          own <- shiny::isolate({
            range <- function(a, b) {
              v <- c(input[[a]], input[[b]])
              if (length(v) == 2L && all(is.finite(v)) && v[1L] < v[2L]) v
            }
            title <- trimws(input$dl_title %||% "")
            list(title = if (nzchar(title)) title, xlim = range("dl_xmin", "dl_xmax"),
                 ylim = range("dl_ymin", "dl_ymax"))
          })
          old <- do.call(pex_plot_frame, own)
          on.exit(do.call(pex_plot_frame, old), add = TRUE)
          shiny::isolate(.pex_plot_file(draw, file, kind, size[1L], size[2L]))
        })
    })
  }
}

.pex_table_div <- function(id) shiny::div(class = "pex-table", shiny::tableOutput(id))

# What the tints of the tables mean (item 199).
.pex_color_key <- function() {
  shiny::p(class = "pex-color-key small text-muted", "Tints:",
           shiny::span(class = "pex-key-formula", "formulas"),
           shiny::span(class = "pex-key-uncertain", "uncertain inputs (with a distribution)"),
           shiny::span(class = "pex-key-result", "results"))
}

# What each of the app's plots shows, for screen readers (D240).
.pex_plot_alt <- list(
  cv_plot = "The PSA's mean results against the number of samples (convergence)",
  dc_plot = "The distribution a parameter's values are drawn from in the probabilistic analysis",
  dcea_plane = "The equity-efficiency impact plane of the distributional analysis",
  dsa_plot = "Tornado diagram of the one-way sensitivity analysis",
  pr_plot = "The probability of being cost-effective at each price of a strategy",
  fit_plot = "Fitted survival curves over the Kaplan-Meier curve",
  ow_plot = "Each strategy's net benefit over one parameter's range",
  pc_plot = "The parameters' values in the PSA's samples",
  psa_budget_plot = "The budget impact of each year in the PSA's samples",
  psa_ce = "Cost-effectiveness plane of the PSA's samples",
  psa_ceac = "Cost-effectiveness acceptability curves",
  psa_conv = "The PSA's mean results against the number of samples (convergence)",
  psa_enbs = "Expected net benefit of sampling against the study's size",
  psa_evpi = "Expected value of perfect information against the threshold",
  psa_evppi = "Expected value of partial perfect information of each parameter group",
  psa_evppi_curve = "Expected value of partial perfect information against the threshold",
  psa_evsi = "Expected value of sample information against the study's size",
  psa_loss = "Expected loss curves of the strategies",
  res_budget_plot = "The budget impact of each year",
  res_cal_plot = "The calibrated model's outputs against the targets",
  res_cal_posteriors = "The calibrated parameters' prior and posterior distributions",
  res_frontier = "Cost-effectiveness frontier of the strategies",
  res_horizon = "The results by time horizon",
  res_rep_plot = "The results of repeated runs against the number of patients",
  res_state_trace = "The share of the people in each health state over time",
  res_survival = "Survival over time",
  res_trace = "The cohort trace: the share of the cohort in each health state over time",
  scen_plot = "The results of each scenario",
  sg_plot = "The results of each subgroup",
  th_plot = "The threshold analysis: the net benefit over a parameter's range",
  tw_plot = "The two-way sensitivity analysis",
  mw_plot = "The multi-way sensitivity analysis",
  ft_plot = "A formula's value in each cycle of the model"
)

# A diagram between 80% and 125% of its natural size, the `width` of its SVG
# (D96): a narrower card scrolls sideways rather than shrink its text more.
.pex_diagram_html <- function(svg) {
  w <- suppressWarnings(as.numeric(sub("^<svg[^>]* width=\"([0-9.]+)\".*$", "\\1", svg)))
  if (is.na(w)) return(shiny::HTML(svg))
  shiny::div(class = "pex-diagram-box",
             style = sprintf("min-width:%dpx;max-width:%dpx", round(0.8 * w), round(1.25 * w)),
             shiny::HTML(svg))
}

# The box for the number of cores of a simulation's PSA or repeated runs, up
# to the cores available; none in the web version, which runs on one core.
.pex_cores_input <- function(id) {
  if (isTRUE(getOption("pexeasy.web"))) return(NULL)
  shiny::numericInput(id, "Cores", 1, min = 1, max = .pex_cores_available(),
                      step = 1, width = "7rem", updateOn = "blur")
}

# The choices of the weight of each patient in a draw from the patient data:
# equal weights or one of its variables (a row still without a variable
# offers none). A weight the settings name that is not one of them stays a
# choice, so the box shows the model as it is and the check reports it.
.pex_weight_choices <- function(patient_data, weight = NA_character_) {
  vars <- unique(c(patient_data$variable, if (!is.na(weight)) weight))
  vars <- vars[!is.na(vars) & nzchar(vars)]
  c("Equal weights" = "", stats::setNames(vars, vars))
}

# The choices of the box of the item that holds each patient's health state
# (D176): none ("") and the items of each patient that are not outcomes, with
# the model's item kept, so that the box shows it and the checks say what is
# wrong with it.
.pex_state_item_choices <- function(model, state_item = NA_character_) {
  it <- .pex_norm_items(model$items)
  keep <- it$level %in% c("patient", "patient_strategy") &
    !it$name %in% .pex_norm_outcomes(model$outcomes)$variable
  vars <- unique(c(it$name[keep], if (!is.na(state_item)) state_item))
  vars <- vars[!is.na(vars) & nzchar(vars)]
  c("None" = "", stats::setNames(vars, vars))
}

# The choices of the PSA's scenario box (D92): the base case ("") and the
# names of the model's scenarios, in their order. A row without a name, or
# with the base case's, is a problem of the scenarios, not a choice.
.pex_psa_scenario_choices <- function(model) {
  s <- unique(model$scenarios$scenario)
  s <- s[!is.na(s) & nzchar(s) & tolower(s) != tolower(.pex_base_label)]
  c("Base case" = "", stats::setNames(s, s))
}

# The seed of the Random seed box of the PSA's page: NULL when the box is
# blank. A seed that is not a whole number would run, as set.seed() drops its
# decimals, but the standard errors of the value of information refuse it.
.pex_psa_seed <- function(x) {
  if (!isTRUE(is.finite(x))) return(NULL)
  if (x != round(x) || abs(x) > .Machine$integer.max) {
    stop("Choose a whole number for the random seed, or leave it empty.", call. = FALSE)
  }
  x
}

# The file name of the PSA's samples: the model's, then the scenario's when
# the PSA is of one (letters, digits, - and _ only; "scenario" when nothing
# is left of it).
.pex_psa_samples_file <- function(stub, scenario = NULL) {
  part <- NULL
  if (!is.null(scenario)) {
    part <- gsub("^_+|_+$", "", gsub("[^A-Za-z0-9_-]+", "_", scenario))
    if (!nzchar(part)) part <- "scenario"
  }
  paste0(stub, "_psa_samples", if (!is.null(part)) paste0("_", part), ".csv")
}

# The numbers of patients typed for repeated runs (or of people in a study,
# with `what` and `limit`, the largest number), separated by spaces,
# semicolons or a comma and a space; blank text gives `default`, and text of
# separators only is refused. A comma, a point or an apostrophe between
# digits is refused rather than read as a separator of thousands, of two
# numbers or of decimals (1.000 would be 1).
.pex_parse_patients <- function(text, default, what = "patients",
                                limit = .pex_des_max_patients) {
  text <- trimws(text %||% "")
  if (!nzchar(text)) return(default)
  if (grepl("[0-9][.,'][0-9]", text)) {
    stop("Numbers of ", what, ": write whole numbers without separators (1000, not 1,000 or ",
         "1.000), and separate them with spaces, semicolons or a comma and a space.",
         call. = FALSE)
  }
  parts <- strsplit(text, "[,;[:space:]]+")[[1L]]
  parts <- parts[nzchar(parts)]
  if (length(parts) == 0L) {
    stop("Numbers of ", what, ": write at least one number, or leave the box blank.",
         call. = FALSE)
  }
  x <- .pex_as_number(parts)
  if (anyNA(x)) {
    stop("Numbers of ", what, ": \"", parts[is.na(x)][1L], "\" is not a number.",
         call. = FALSE)
  }
  if (any(x < 1 | x > limit | x != round(x))) {
    stop("Numbers of ", what, ": each must be a whole number from 1 to ",
         format(limit, big.mark = ",", scientific = FALSE), ".", call. = FALSE)
  }
  x
}

# The parameters a study of the value of a study card can inform (D106, D247):
# those whose samples vary in the PSA, and of those, for a count of people
# only probabilities (all samples between 0 and 1), for events only rates (at
# least 0) and for a gamma mean only values above 0, in the PSA's order.
.pex_evsi_choices <- function(psa, design) {
  x <- psa$params
  varies <- apply(x, 2L, \(v) any(v != v[1L]))
  fits <- switch(design,
    binary = , trial_binary = \(v) all(v >= 0 & v <= 1),
    poisson = \(v) all(v >= 0),
    gamma_known = , survival = , trial_survival = \(v) all(v > 0),
    \(v) TRUE)
  colnames(x)[varies & apply(x, 2L, fits)]
}
