# Check the web version of PExEasy in a headless browser (D117).
#
# Usage, from the root of the package:
#   Rscript tools/check_pexeasy_web.R [appdir] [--browsers=chromium,firefox,webkit]
# Without appdir, the web version is first built into a temporary folder
# (tools/build_pexeasy_web.R); with it, the app built there is checked, for
# example docs/app. --browsers= names the browser engines to check in,
# separated by commas: chromium (of Chrome and Edge; the default), firefox
# and webkit (of Safari).
#
# R computes, from the same sources, what the app should show: the ICERs and
# PSA samples of two examples, the line under the first's tornado diagram
# with the pointer on its bars, the ICERs, paths and one-way analysis of a
# decision tree, a PSA's summary with the app's seed and the line under its
# acceptability curves with the pointer on them, the first line of the
# methods, the analysis settings of the model saved after the PSA, a survival
# curve made from its parameters, the points read off a Kaplan-Meier figure,
# the curve traced on another by its colour, a set of samples read from a file
# with the PSA that draws it, a PSA made elsewhere read from files, the model
# file and R script that Run simulation gives for a simulation opened from a
# file (D146), or its ICERs where the app has the site's simulation engine
# (D181), the note shown with a link (D73), and the paragraphs of the
# welcome and of the Help page's card About PExEasy (D152).
# tools/check_pexeasy_web.js then serves the app on this computer, drives it
# in each engine in turn, headless, and compares; each engine is checked even
# when an earlier one failed. The exit status is 0 when every check passes in
# every engine, 1 otherwise. The website's workflow
# (.github/workflows/pkgdown.yaml) runs this check on docs/app in the three
# engines on pull requests and before each deployment (D117, D147).
#
# Needs pkgload (installed with devtools), the R packages of the build when
# building, and Node.js 18 or later with its Playwright package and each
# engine to check in:
#   npm install -g playwright
#   npx playwright install chromium firefox webkit

# An image (rows, columns, red, green and blue from 0 to 255) as a BMP file of
# 24 bits a pixel, its rows from the bottom up, each padded to 4 bytes.
write_bmp <- function(image, file) {
  h <- dim(image)[1L]
  w <- dim(image)[2L]
  pad <- (4L - (3L * w) %% 4L) %% 4L
  size <- (3L * w + pad) * h
  con <- file(file, "wb")
  on.exit(close(con))
  writeBin(charToRaw("BM"), con)
  writeBin(c(54L + size, 0L, 54L, 40L, w, h), con, size = 4L, endian = "little")
  writeBin(c(1L, 24L), con, size = 2L, endian = "little")
  writeBin(c(0L, size, 2835L, 2835L, 0L, 0L), con, size = 4L, endian = "little")
  for (r in h:1L) {
    writeBin(as.raw(c(rbind(image[r, , 3L], image[r, , 2L], image[r, , 1L]), integer(pad))), con)
  }
}

# A Kaplan-Meier figure of two arms drawn pixel by pixel in three colours,
# written to `file`, and what the app shows when the arm drawn first, under
# the other, is traced from a click on it (Trace a curve): the other arm
# crosses it on top, at its drops and its flats, and two marks of censoring
# stand on it. The colours are crisp, so the browser reads the traced arm's
# pixels as R draws them, and R checks that a click landing within 2 pixels
# of its place traces the same.
trace_figure <- function(file) {
  x_at <- \(time) 70 + 9 * time
  y_at <- \(survival) 370 - 320 * survival
  paint <- function(image, rows, cols, color) {
    for (k in 1:3) image[rows + 1L, cols + 1L, k] <- color[k]
    image
  }
  # A line 2 pixels wide: each flat on the 2 rows above its survival's
  # pixel edge, each drop on the 2 columns before its time's.
  arm <- function(image, drops, levels, color, marks = numeric(0)) {
    times <- c(0, drops, 60)
    rows <- \(survival) floor(y_at(survival)) - 1:0
    for (i in seq_along(levels)) {
      cols <- floor(x_at(times[i])):(floor(x_at(times[i + 1L])) - 1)
      image <- paint(image, rows(levels[i]), cols, color)
    }
    for (i in seq_along(drops)) {
      rows_down <- min(rows(levels[i])):max(rows(levels[i + 1L]))
      image <- paint(image, rows_down, floor(x_at(drops[i])) - 1:0, color)
    }
    for (time in marks) {
      row <- floor(y_at(levels[findInterval(time, times)]))
      image <- paint(image, row + -6:5, floor(x_at(time)) + 0:1, color)
    }
    image
  }
  red <- c(214L, 39L, 40L)
  image <- array(255L, c(420L, 640L, 3L))
  image <- paint(image, 40:381, 60L, c(0L, 0L, 0L))
  image <- paint(image, 381L, 60:620, c(0L, 0L, 0L))
  image <- arm(image, c(5, 12, 20, 33, 47), c(1, 0.9, 0.75, 0.6, 0.42, 0.3), red, c(28, 52))
  image <- arm(image, c(3, 10, 25, 40), c(1, 0.95, 0.85, 0.5, 0.35), c(31L, 119L, 180L))
  write_bmp(image, file)

  axes <- rbind(c(x_at(0), 381.5), c(x_at(60), 381.5), c(60.5, y_at(0)), c(60.5, y_at(1)))
  map <- .pex_dg_map(axes, list("0", "60", "0", "1"))
  region <- .pex_dg_region(map, axes, dim(image)[2:1])
  is_red <- image[, , 1L] == red[1L] & image[, , 2L] == red[2L] & image[, , 3L] == red[3L]
  runs <- lapply(region[1L]:region[3L], function(col) {
    rows <- which(is_red[region[2L]:region[4L] + 1L, col + 1L]) + region[2L] - 1L
    if (length(rows) == 0L) return(integer(0))
    breaks <- diff(rows) > 1L
    as.vector(rbind(rows[c(TRUE, breaks)], rows[c(breaks, TRUE)]))
  })
  click <- c(x_at(8) + 0.5, y_at(0.9))
  trace <- .pex_dg_trace(runs, region, click)
  for (dx in -2:2) for (dy in -2:2) {
    if (!identical(.pex_dg_trace(runs, region, click + c(dx, dy)), trace)) {
      stop("The trace of the BMP figure changes with where its click lands.", call. = FALSE)
    }
  }
  # The points added as the app adds them: those within a pixel of a point
  # added before are left out.
  traced <- .pex_dg_steps_points(trace$steps, map)
  points <- traced[0L, , drop = FALSE]
  for (i in seq_len(nrow(traced))) {
    reach <- (points[, 1L] - traced[i, 1L])^2 + (points[, 2L] - traced[i, 2L])^2
    if (length(reach) == 0L || min(reach) > 1) points <- rbind(points, traced[i, ])
  }
  box <- .pex_dg_box(points, map)
  list(file = normalizePath(file), boxes = list(dg_t2 = "60"),
       axes = lapply(1:4, \(i) axes[i, ]), region = region, click = click, runs = runs,
       note = .pex_dg_trace_note(traced, nrow(points), trace$stopped, map),
       prompt = paste0("Click a curve to trace it: ", nrow(points), " points."),
       points = nrow(points), box = box$text, percent = box$percent,
       put_note = .pex_dg_put_note(box))
}

main <- function(args) {
  if (!file.exists("DESCRIPTION") || !file.exists(file.path("tools", "check_pexeasy_web.js"))) {
    stop("Run this script from the root of the package.", call. = FALSE)
  }
  engines <- "chromium"
  for (option in args[startsWith(args, "--")]) {
    if (!startsWith(option, "--browsers=")) {
      stop("Unknown option ", option, ": the one option is --browsers=.", call. = FALSE)
    }
    engines <- unique(trimws(strsplit(substring(option, 12L), ",", fixed = TRUE)[[1L]]))
  }
  if (length(engines) == 0L || !all(engines %in% c("chromium", "firefox", "webkit"))) {
    stop("--browsers= takes chromium, firefox and webkit, separated by commas.", call. = FALSE)
  }
  args <- args[!startsWith(args, "--")]
  node <- Sys.which("node")
  if (!nzchar(node)) stop("Install Node.js first (https://nodejs.org).", call. = FALSE)
  for (pkg in c("pkgload", "jsonlite")) {
    if (!requireNamespace(pkg, quietly = TRUE)) {
      stop("Install the '", pkg, "' package first.", call. = FALSE)
    }
  }
  work <- tempfile("pexeasy-web-check-")
  dir.create(work)
  on.exit(unlink(work, recursive = TRUE))
  if (length(args) >= 1L) {
    appdir <- args[[1L]]
  } else {
    appdir <- file.path(work, "app")
    built <- system2(file.path(R.home("bin"), "Rscript"),
                     c(shQuote(file.path("tools", "build_pexeasy_web.R")), shQuote(appdir)))
    if (built != 0L) stop("The web version could not be built.", call. = FALSE)
  }

  suppressMessages(pkgload::load_all(quiet = TRUE))
  # Each row's strategy and ICER in the incremental table, as the app shows
  # them (Results), and the PSA samples of the analysis settings.
  base_case <- function(m) {
    inc <- summary(pex_run(m))$incremental
    list(name = m$name, name_html = .pex_xml(m$name),
         icer = unname(Map(c, inc$strategy, .pex_fmt(inc$icer, 0))),
         psa_samples = m$analysis_settings$psa_samples)
  }
  hiv <- pex_example("hiv")
  expected <- list(hiv = base_case(hiv), thr = base_case(pex_example("thr")))
  # The decision tree's paths of its first strategy, which the Paths card
  # shows first (Results), and the parameters of its one-way analysis. I()
  # keeps a single parameter a list in the file.
  tree <- pex_example("migraine_tree")
  expected$tree <- base_case(tree)
  paths <- .pex_paths_table(pex_run(tree), tree$strategies$name[1L])
  expected$tree$paths <- lapply(seq_len(nrow(paths)), \(i) unname(unlist(paths[i, ])))
  p <- tree$parameters
  expected$tree$dsa_parameters <- I(p$name[is.finite(p$dsa_low) & is.finite(p$dsa_high)])
  methods_file <- file.path(work, "methods.md")
  pex_methods(hiv, methods_file, format = "markdown")
  expected$hiv$methods_title <- readLines(methods_file, n = 1L, encoding = "UTF-8")
  # The line under the tornado diagram of the app's first one-way analysis
  # (D123), of the first strategy other than the comparator and the net
  # monetary benefit (the first choices of input$dsa_intervention and
  # input$dsa_outcome in R/pex_app_f.R), with the pointer on each bar from the
  # top, and away from them. I() keeps a single bar a list in the file.
  tornado <- pex_tornado(pex_run_dsa(hiv), setdiff(hiv$strategies$name, .pex_comparator(hiv))[1L],
                         outcome = "inmb")
  grDevices::pdf(NULL)
  panels <- .pex_record_readout(function() {
    pex_plot_tornado(tornado, currency = hiv$settings$currency)
  })
  grDevices::dev.off()
  bars <- sort(panels[[1L]]$items$y, decreasing = TRUE)
  read <- \(y) .pex_readout_text(panels, .pex_readout_position(panels[[1L]], y = y))
  expected$hiv$tornado <- list(readouts = I(vapply(bars, read, character(1))),
                               idle = .pex_readout_idle)

  # The app's PSA of 200 samples, with the seed in the example's analysis
  # settings, and its summary as the app shows it (the Run PSA button and
  # output$psa_summary in R/pex_app_f.R).
  n <- 200L
  seed <- hiv$analysis_settings$psa_seed
  stopifnot(isTRUE(is.finite(seed)))
  psa <- pex_run_psa(hiv, n_sim = n, seed = seed, chunk_size = max(100L, ceiling(n / 20)))
  # A PSA's summary as the app shows it, a row per strategy.
  summary_rows <- function(p) {
    sm <- summary(p)
    r <- sm$results
    unname(Map(c, r$strategy, .pex_fmt_interval(r$cost_mean, r$cost_lower, r$cost_upper, 0),
               .pex_fmt_interval(r$qaly_mean, r$qaly_lower, r$qaly_upper, 3, small = TRUE),
               .pex_fmt(sm$prob_cost_effective$prob, 3)))
  }
  rows <- summary_rows(psa)
  # The line under its acceptability curves (D123) with the pointer at each
  # willingness to pay of the curves (wtp_grid() in R/pex_app_f.R, up to the
  # highest threshold of the example's analysis settings), and away from them.
  wtp <- seq(0, hiv$analysis_settings$wtp_max, length.out = 101)
  grDevices::pdf(NULL)
  panels <- .pex_record_readout(function() {
    pex_plot_ceac(pex_ceac(psa, wtp), currency = hiv$settings$currency)
  })
  grDevices::dev.off()
  readouts <- vapply(wtp, \(w) .pex_readout_text(panels, .pex_readout_position(panels[[1L]], w)),
                     character(1))
  expected$psa <- list(n = n, seed = seed, rows = rows, readouts = readouts,
                       idle = .pex_readout_idle)
  # The model saved after the PSA: the example with the PSA's number of
  # samples in its analysis settings, stored as the app stores them.
  a <- hiv$analysis_settings
  a$psa_samples <- n
  saved <- hiv
  saved$analysis_settings <- do.call(pex_analysis_settings, a)
  saved_file <- file.path(work, "saved.json")
  pex_write_json(saved, saved_file)
  expected$hiv$saved_file <- normalizePath(saved_file)
  # The note shown with a link, before it can be copied (D73).
  expected$link_note <- .pex_share_warning
  # The paragraphs of the welcome and of the Help page's card About PExEasy
  # as the web version writes them, the card's with the version (D152): the
  # text of each <p>, without its tags and with runs of spaces made one.
  web_paragraphs <- function(tag) {
    old <- options(pexeasy.web = TRUE)
    on.exit(options(old))
    html <- as.character(tag())
    p <- regmatches(html, gregexpr("(?s)<p( [^>]*)?>.*?</p>", html, perl = TRUE))[[1L]]
    p <- gsub("<[^>]+>", "", p)
    p <- gsub("&lt;", "<", gsub("&gt;", ">", p, fixed = TRUE), fixed = TRUE)
    trimws(gsub("\\s+", " ", gsub("&amp;", "&", p, fixed = TRUE)))
  }
  expected$about <- list(welcome = web_paragraphs(.pex_welcome),
                         card = web_paragraphs(.pex_about_card))

  # A Weibull curve made on page 6a (A curve from its parameters) while the
  # THR model is open, with the card's other choices as the page first shows
  # them: the card's note, each parameter's PSA distribution, the formula and
  # what adding the parameters says (output$pc_note, output$fit_params,
  # output$fit_formulas and the fit_add button in R/pex_app_fit_f.R).
  thr <- pex_example("thr")
  cov_text <- "shape scale\nshape 0.004 -0.001\nscale -0.001 0.006"
  curve <- pex_survival_curve("os", "weibull", shape = 1.2, scale = 60, unit = "months",
                              cov = .pex_parse_matrix(cov_text))
  p <- curve$parameters
  expected$curve <- list(
    unit = "months",
    boxes = list(pc_weibull_shape = "1.2", pc_weibull_scale = "60", pc_cov = cov_text),
    note = .pex_curve_made_text(curve, thr$settings$n_cycles * thr$settings$cycle_length),
    parameters = unname(Map(c, p$name, p$dist)), formula = curve$formulas$probability,
    added = paste0("The model now has the curve's ", nrow(p), " parameters (",
                   paste(p$name, collapse = ", "), ") and their correlation."))

  # A set of THR's utilities read from a file on 5. Parameters (Samples for
  # the PSA) while the THR model is open, with the base case at the means of
  # the samples, then the PSA with the example's analysis settings: the
  # file's note, the note of the set added, the table of the sets, the PSA's
  # summary and its note on the set (R/pex_app_samples_f.R, and
  # output$psa_summary and output$psa_note in R/pex_app_f.R).
  set.seed(1)
  k <- 300L
  samples_file <- file.path(work, "utilities.csv")
  utils::write.csv(data.frame(draw = seq_len(k), u_successP = stats::rbeta(k, 120, 21),
                              u_successR = stats::rbeta(k, 87, 29)),
                   samples_file, row.names = FALSE)
  x <- .pex_samples_file(samples_file)
  lines <- attr(x, "lines")
  cols <- .pex_samples_columns(x, lines, thr$parameters$name)
  with_set <- pex_set_samples(thr, cols$samples, "utilities", "mean")
  st <- .pex_samples_summary(with_set)
  num <- \(v) .pex_num_label(v, 4)
  a <- thr$analysis_settings
  stopifnot(isTRUE(is.finite(a$psa_seed)))
  set_psa <- pex_run_psa(with_set, n_sim = a$psa_samples, seed = a$psa_seed,
                         chunk_size = max(100L, ceiling(a$psa_samples / 20)))
  expected$samples <- list(
    file = normalizePath(samples_file),
    file_note = .pex_samples_file_note(x, lines, basename(samples_file), thr$parameters$name),
    added = .pex_samples_added("utilities", colnames(cols$samples), k, "mean", FALSE),
    table = unname(Map(c, st$set, st$parameter, formatC(st$n, format = "d", big.mark = ","),
                       num(st$mean), num(st$lower), num(st$upper))),
    psa_rows = summary_rows(set_psa),
    psa_note = I(set_psa$checks$message[set_psa$checks$section == "Samples"]))

  # A PSA made elsewhere read from files on the PSA's page (A PSA made
  # elsewhere) while the THR model is open, with the panel's first choices:
  # the costs and QALYs of the HIV example's PSA above written by write.csv()
  # with row names, and its parameters by write.table() with tabs. The files'
  # notes, the note of Use these samples, the summary and the PSA's note
  # (R/pex_app_external_f.R, and output$psa_summary and output$psa_note in
  # R/pex_app_f.R).
  ext_files <- file.path(work, c("costs.csv", "effects.csv", "parameters.txt"))
  utils::write.csv(psa$cost, ext_files[1L])
  utils::write.csv(psa$qaly, ext_files[2L])
  utils::write.table(psa$params, ext_files[3L], sep = "\t")
  read <- lapply(ext_files, .pex_external_file)
  made <- pex_psa(read[[1L]]$values, read[[2L]]$values, read[[3L]]$values,
                  comparator = colnames(read[[1L]]$values)[1L])
  notes <- Map(\(f, name, role) .pex_external_file_note(c(f, list(name = name)), role), read,
               basename(ext_files), c("Costs", "Effects", "Parameters"))
  expected$external <- list(files = normalizePath(ext_files), files_notes = unname(notes),
                            note = .pex_external_note(made), rows = summary_rows(made),
                            psa_note = .pex_external_psa_note(basename(ext_files)))

  # A Kaplan-Meier figure drawn by R and read on page 6a (Read the curve off
  # its figure, R/pex_app_digitize_f.R): the axes and points clicked where R
  # drew them, one point just above the survival axis and one twice, then
  # put in the box: the box's text, Percentages and the note (input$dg_put).
  # Pixels are rounded to 2 decimals, as the file keeps them. R's axes lie 4%
  # of each range outside it.
  if (!capabilities("png")) stop("This R cannot draw PNG files.", call. = FALSE)
  figure_file <- file.path(work, "km.png")
  grDevices::png(figure_file, width = 800, height = 560)
  graphics::plot(NA, xlim = c(0, 60), ylim = c(0, 1), xlab = "Months", ylab = "Survival",
                 las = 1)
  graphics::lines(c(0, rep(c(5, 12, 20, 33, 47), each = 2), 60),
                  rep(c(1, 0.9, 0.75, 0.6, 0.42, 0.3), each = 2), lwd = 2)
  pixels <- \(time, survival) round(cbind(graphics::grconvertX(time, "user", "device"),
                                          graphics::grconvertY(survival, "user", "device")), 2)
  axes <- pixels(c(0, 60, -2.4, -2.4), c(-0.04, -0.04, 0, 1))
  points <- pixels(c(0, 2.5, 5, 5, 5, 12, 12), c(1, 1.008, 1, 0.9, 0.9, 0.9, 0.75))
  pointer <- pixels(30, 0.5)
  grDevices::dev.off()
  map <- .pex_dg_map(axes, list("0", "60", "0", "1"))
  box <- .pex_dg_box(points, map)
  rows <- \(m) lapply(seq_len(nrow(m)), \(i) m[i, ])
  expected$figure <- list(
    file = normalizePath(figure_file), prompt = paste0("Click ", .pex_dg_clicks[1L], "."),
    boxes = list(dg_t2 = "60"), axes = rows(axes), points = rows(points),
    pointer = pointer[1L, ], digits = map$digits, box = box$text, percent = box$percent,
    note = .pex_dg_put_note(box))
  expected$traced <- trace_figure(file.path(work, "km.bmp"))

  # So few patients that the website runs them without its timed short run
  # (D182).
  simulation <- pex_example("ssd_sim")
  simulation$settings$patients <- 200L
  simulation_file <- file.path(work, "simulation.json")
  pex_write_json(simulation, simulation_file)
  expected$simulation <- list(
    file = normalizePath(simulation_file), name = simulation$name,
    json = pex_to_json(simulation), script = pex_to_r_script(simulation),
    title = "Run this simulation on your computer", icer = base_case(simulation)$icer)
  expected_file <- file.path(work, "expected.json")
  jsonlite::write_json(expected, expected_file, auto_unbox = TRUE, pretty = TRUE)

  status <- vapply(engines, function(engine) {
    as.integer(system2(node, c(shQuote(file.path("tools", "check_pexeasy_web.js")),
                               shQuote(appdir), shQuote(expected_file), engine)))
  }, integer(1))
  if (length(engines) > 1L) {
    cat("\nWeb check: ", paste0(engines, ifelse(status == 0L, " passed", " FAILED"),
                                collapse = ", "), ".\n", sep = "")
  }
  as.integer(any(status != 0L))
}

quit(status = main(commandArgs(trailingOnly = TRUE)))
