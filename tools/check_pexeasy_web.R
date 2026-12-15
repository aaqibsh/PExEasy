# Check the web version of PEx Easy in a headless browser (D117).
#
# Usage, from the root of the package:
#   Rscript tools/check_pexeasy_web.R [appdir]
# Without appdir, the web version is first built into a temporary folder
# (tools/build_pexeasy_web.R); with it, the app built there is checked, for
# example docs/app.
#
# R computes, from the same sources, what the app should show: the ICERs and
# PSA samples of two examples, the line under the first's tornado diagram
# with the pointer on its bars, the ICERs, paths and one-way analysis of a
# decision tree, a PSA's summary with the app's seed and the line under its
# acceptability curves with the pointer on them, the first line of the
# methods, the analysis settings of the model saved after the PSA, a survival
# curve made from its parameters, the points read off a Kaplan-Meier figure, a
# set of samples read from a file with the PSA that draws it, and the refusal
# of a simulation file.
# tools/check_pexeasy_web.js then serves the app on this computer, drives it
# in headless Chromium and compares. The exit status is 0 when every check
# passes, 1 otherwise.
#
# Needs pkgload (installed with devtools), the R packages of the build when
# building, and Node.js 18 or later with its Playwright package and Chromium:
#   npm install -g playwright
#   npx playwright install chromium

main <- function(args) {
  if (!file.exists("DESCRIPTION") || !file.exists(file.path("tools", "check_pexeasy_web.js"))) {
    stop("Run this script from the root of the package.", call. = FALSE)
  }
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
  sm <- summary(psa)
  r <- sm$results
  rows <- Map(c, r$strategy, .pex_fmt_interval(r$cost_mean, r$cost_lower, r$cost_upper, 0),
              .pex_fmt_interval(r$qaly_mean, r$qaly_lower, r$qaly_upper, 3, small = TRUE),
              .pex_fmt(sm$prob_cost_effective$prob, 3))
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
  expected$psa <- list(n = n, seed = seed, rows = unname(rows), readouts = readouts,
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
  x <- .pex_read_data_file(samples_file, min_columns = 1L)
  lines <- which(grepl("[^[:space:]]", .pex_file_lines(samples_file)))[-1L]
  cols <- .pex_samples_columns(x, lines, thr$parameters$name)
  with_set <- pex_set_samples(thr, cols$samples, "utilities", "mean")
  st <- .pex_samples_summary(with_set)
  num <- \(v) .pex_num_label(v, 4)
  a <- thr$analysis_settings
  stopifnot(isTRUE(is.finite(a$psa_seed)))
  set_psa <- pex_run_psa(with_set, n_sim = a$psa_samples, seed = a$psa_seed,
                         chunk_size = max(100L, ceiling(a$psa_samples / 20)))
  sm <- summary(set_psa)
  r <- sm$results
  expected$samples <- list(
    file = normalizePath(samples_file),
    file_note = .pex_samples_file_note(x, lines, basename(samples_file), thr$parameters$name),
    added = .pex_samples_added("utilities", colnames(cols$samples), k, "mean", FALSE),
    table = unname(Map(c, st$set, st$parameter, formatC(st$n, format = "d", big.mark = ","),
                       num(st$mean), num(st$lower), num(st$upper))),
    psa_rows = unname(Map(c, r$strategy,
                          .pex_fmt_interval(r$cost_mean, r$cost_lower, r$cost_upper, 0),
                          .pex_fmt_interval(r$qaly_mean, r$qaly_lower, r$qaly_upper, 3,
                                            small = TRUE),
                          .pex_fmt(sm$prob_cost_effective$prob, 3))),
    psa_note = I(set_psa$checks$message[set_psa$checks$section == "Samples"]))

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

  simulation_file <- file.path(work, "simulation.json")
  pex_write_json(pex_example("warden_ssd"), simulation_file)
  expected$simulation_file <- normalizePath(simulation_file)
  expected$refusal <- .pex_des_web_refusal
  expected_file <- file.path(work, "expected.json")
  jsonlite::write_json(expected, expected_file, auto_unbox = TRUE, pretty = TRUE)

  system2(node, c(shQuote(file.path("tools", "check_pexeasy_web.js")), shQuote(appdir),
                  shQuote(expected_file)))
}

quit(status = main(commandArgs(trailingOnly = TRUE)))
